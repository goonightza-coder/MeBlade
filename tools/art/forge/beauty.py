"""Second look at the faces: proportions pushed towards beauty, clean skin, real brows, liner and lashes, finer hair."""
import numpy as np, cv2, copy
import skin, human
from skin import *
EYE = .77
def S(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
F_ = dict(eye=1.24, eyh=1.13, open=.0008, tilt=.0020, jaw=.155, cheek=.035, chin=.004, nosew=.80, nosel=.0026, lipc=1., lipv=.80, mouth=.80, brow=.0010, soft=30, flat=.0018, short=.105)
M_ = dict(eye=1.18, eyh=1.05, open=.0012, tilt=.0016, jaw=.10, cheek=.035, chin=.002, nosew=.82, nosel=.0014, lipc=1., lipv=.86, mouth=.90, brow=-.0004, soft=14, flat=.0006, short=.050)
_lm = []
def _lips():
    if not _lm: _lm.append(cv2.imread(D + 'textures/mpfb_lips.jpg', 0).astype(np.float32) / 255)
    return _lm[0]
def marks_of(h):
    e = h.V[np.unique(h.F['helper-r-eye'][:, :, 0])].mean(0); ex, ey, ez = abs(e[0]), e[1], e[2]
    f = np.unique(h.F['body'][head_faces(h)][:, :, 0]); V = h.V[f]; c = V[np.abs(V[:, 0]) < .004]; c = c[c[:, 2] < ez + .02]
    b = c[(c[:, 1] < ey - .010) & (c[:, 1] > ey - .070)]; nose = b[b[:, 2].argmin()]
    i = _lips(); q = h.F['body'][head_faces(h)]; iv = q[:, :, 0].ravel(); it = h.T[q[:, :, 1].ravel()]; n_ = i.shape[0]; on = i[np.clip(((1 - it[:, 1]) * n_).astype(int), 0, n_ - 1), np.clip((it[:, 0] * n_).astype(int), 0, n_ - 1)] > .5
    lv = h.V[np.unique(iv[on])]; m0 = lv[:, 1].mean(); d = lv[(np.abs(lv[:, 0]) < .005) & (np.abs(lv[:, 1] - m0) < .0055)]; my = d[d[:, 2].argmax()][1] if len(d) else m0
    ch = c[c[:, 1] < my - .02]; chin = ch[ch[:, 2].argmin()]
    return ex, ey, ez, nose, my, chin
def warp(h, k):
    ex, ey, ez, nose, my, chin = marks_of(h); V = h.V; hd = np.zeros(len(V), bool)
    for g, f in h.F.items():
        if 'eye' in g and g.startswith('helper'): hd[np.unique(f[:, :, 0])] = True
    hd |= h.W[:, 2] > .02; ball = np.zeros(len(V), bool)
    for s in 'rl': ball[np.unique(h.F['helper-%s-eye' % s][:, :, 0])] = True
    X = V.copy(); fr = S(ez + .055, ez + .015, V[:, 2])
    # narrower towards the chin
    ax = np.abs(X[:, 0]); y = X[:, 1]; low = S(ey - .004, chin[1] + .012, y); q = 1 - (k['jaw'] * low ** 1.3 * S(chin[1] - .055, chin[1] - .020, y) + k['cheek'] * np.exp(-((y - (ey - .040)) / .022) ** 2)) * S(ez + .105, ez + .055, X[:, 2])
    X[:, 0] *= q; X[:, 1] += k['chin'] * S(my - .010, chin[1], y) * S(chin[1] - .05, chin[1] - .01, y) * fr
    # nose: slimmer wings, a finer tip that looks up a little
    nz = np.exp(-((y - (nose[1] + .001)) / .013) ** 2) * S(.026, .014, ax) * S(ez + .004, ez - .008, V[:, 2]); br = np.exp(-((y - (ey - .012)) / .022) ** 2) * S(.020, .008, ax) * fr
    X[:, 0] *= 1 - (1 - k['nosew']) * nz - (1 - k['nosew']) * .55 * br; X[:, 1] += k['nosel'] * nz; X[:, 2] += .0016 * nz * S(.012, .0, ax) + k['flat'] * (np.exp(-((y - (ey - .020)) / .020) ** 2) * S(.018, .004, ax) * fr * .8 + nz * .9)
    # lips meet, and keep their shape
    lm = S(.032, .020, ax) * S(ez + .01, ez - .006, V[:, 2]); lo = lm * (y < my + .0004) * np.exp(-((y - my) / .0075) ** 2) * (1 + .25 * S(.008, .020, ax)); up = lm * (y >= my + .0004) * np.exp(-((y - my) / .0075) ** 2)
    X[:, 1] += k['lipc'] * (.0015 * lo - .0008 * up); X[:, 1] = np.where(lm * np.exp(-((y - my) / .014) ** 4) > .05, X[:, 1] + (X[:, 1] - my) * (k['lipv'] - 1) * lm, X[:, 1])
    X[:, 0] *= 1 - (1 - k['mouth']) * S(.045, .028, ax) * np.exp(-((y - my) / .016) ** 4) * S(ez + .02, ez, V[:, 2])
    X[:, 1] += .0021 * lm * S(.014, .026, ax) * np.exp(-((y - my) / .010) ** 2) # corners up
    # eyes: ball, lids and lashes grow together
    for sg in (1, -1):
        c = np.array([sg * ex, ey, ez]); d = V - c; o_ = d[:, 0] * sg; r = np.sqrt((d[:, 0] / 1.25) ** 2 + d[:, 1] ** 2 + (np.minimum(d[:, 2] + .018, 0) * .5) ** 2); w = S(.043, .0165, r) * (V[:, 0] * sg > 0) * S(ez + .030, ez + .010, V[:, 2]); w = np.where(ball & (V[:, 0] * sg > 0), 1., w)
        g = (d * [k['eye'] - 1, k['eye'] * k['eyh'] - 1, k['eye'] - 1]); g[:, 2] = np.where(ball, d[:, 2] * (k['eye'] - 1), g[:, 2]); g[ball] = d[ball] * (k['eye'] - 1); g[:, 0] = np.where(ball, g[:, 0], np.where(o_ < 0, g[:, 0] * S(.001, .017, np.abs(V[:, 0])), g[:, 0])); X += g * w[:, None]
        skin_ = ~ball & (V[:, 0] * sg > 0); o = d[:, 0] * sg # outwards
        lid = np.exp(-((d[:, 1] - .0075) / .0062) ** 2) * S(.0205, .008, np.abs(o + .001)) * S(ez + .004, ez - .006, V[:, 2]); X[:, 1] += np.where(skin_, lid * k['open'], 0)
        X[:, 1] += np.where(skin_, k['tilt'] * S(.004, .020, o) * S(.036, .020, np.abs(o)) * np.exp(-(d[:, 1] / .012) ** 2) * fr, 0)
        X[:, 1] += np.where(skin_, k['brow'] * np.exp(-((d[:, 1] - .022) / .010) ** 2) * fr, 0)
    # a shorter middle of the face
    sh_ = lambda q: k['short'] * np.clip(np.minimum(ey - .014 - q, ey - .014 - chin[1]), 0, 1)
    yy = X[:, 1]; X[:, 1] = yy + sh_(yy) * S(chin[1] - .075, chin[1] - .005, yy) * S(ez + .10, ez + .05, X[:, 2]); my = my + sh_(my); nose = nose + np.array([0, sh_(nose[1]), 0])
    # the skin between the features is drawn smooth, as on a doll: no folds, no hard planes
    f = h.F['body'][head_faces(h)][:, :, 0]; e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 3]], f[:, [3, 0]]]); e = e[e[:, 0] != e[:, 1]]; e = np.concatenate([e, e[:, ::-1]]); cnt = np.maximum(np.bincount(e[:, 0], minlength=len(X)), 1)[:, None]
    ax = np.abs(X[:, 0]); yy = X[:, 1]; er = np.sqrt(((ax - ex) / 1.9) ** 2 + (yy - ey) ** 2); m = S(ez + .060, ez + .030, X[:, 2]) * np.where(yy < ey, S(.0116, .0185, er), S(.0128, .0205, er)) * (1 - S(.032, .021, ax) * np.exp(-((yy - my) / .012) ** 4)) * (1 - .75 * np.exp(-((yy - nose[1]) / .012) ** 2) * S(.020, .012, ax)) * (yy > chin[1] - .02); m = (m * hd * np.isin(np.arange(len(X)), np.unique(f)))[:, None]
    for _ in range(int(k['soft'])):
        a = np.stack([np.bincount(e[:, 0], X[e[:, 1], c_], minlength=len(X)) for c_ in range(3)], 1) / cnt; X = X + (a - X) * m * .5
    h.V = np.where(hd[:, None], X, V); return h
# the front of the face gets most of the picture
from scipy.interpolate import PchipInterpolator as PI
UX = PI([0, .30, .42, .80, 1.], [0, .10, .20, .90, 1.]); UY = PI([0, .30, .70, 1.], [0, .10, .90, 1.])
def spread(U): return np.stack([UX(np.clip(U[:, 0], 0, 1)), UY(np.clip(U[:, 1], 0, 1))], 1)
def add_head(m, h, mask=None):
    from pack import skin_part
    k = head_faces(h); P, Q, U, W, w = skin_part(h, k); U = np.stack([(U[:, 0] - BOX[0]) / (BOX[2] - BOX[0]), (U[:, 1] - BOX[1]) / (BOX[3] - BOX[1])], 1); m.add('head', P, Q, spread(U), W, weld=w)
    for s in 'rl':
        f = h.F['helper-%s-eye' % s]; P, Q, U, W, w = skin_part(h, None, 'helper-%s-eye' % s); c = P.mean(0); d = P - c; R = np.linalg.norm(d, axis=1).max(); Wh = np.zeros((len(P), 17)); Wh[:, 2] = 1; m.add('eye', P, Q, np.stack([d[:, 0] / R, -d[:, 1] / R], 1) * EYE, Wh, weld=w)
def edge_of(h, s, part, n=15):
    ex, ey, ez, *_ = marks_of(h); sg = 1 if s == 'r' else -1; f = h.F['helper-%s-eyelashes-%d' % (s, part)]; V = h.V[np.unique(f[:, :, 0])]; c = np.array([sg * ex, ey, ez]); R = np.linalg.norm(V - c, axis=1); o = (V[:, 0] - c[0]) * sg
    b = np.linspace(o.min() + .0005, o.max() - .001, n); root = []
    for i in range(n - 1):
        q = (o >= b[i] - .0008) & (o <= b[i + 1] + .0008)
        if q.any(): root.append(V[q][R[q].argmin()])
    root = np.array(root); return root[np.argsort((root[:, 0] - c[0]) * sg)], c, sg
def lashes(F, m, h, man=False, big=1.):
    """single lashes along the guides of the base mesh, thicker and longer outwards"""
    r = np.random.default_rng(3); ex, ey, ez, *_ = marks_of(h)
    for s, sg in (('r', 1), ('l', -1)):
        for part, n, L, w0 in ((2, 30 if not man else 22, (.0070 if not man else .0040) * big, .00170 if not man else .0009), (1, 16, .0030 * big, .0006)):
            if part == 1: continue
            f = h.F['helper-%s-eyelashes-%d' % (s, part)]; ids = np.unique(f[:, :, 0]); V = h.V[ids]; c = np.array([sg * ex, ey, ez]); R = np.linalg.norm(V - c, axis=1); o = (V[:, 0] - c[0]) * sg
            # root: the points of the guide closest to the ball, ordered from the nose outwards
            b = np.linspace(o.min() + .0005, o.max() - .001, 15); root = []
            for i in range(14):
                q = (o >= b[i] - .0008) & (o <= b[i + 1] + .0008)
                if q.any(): root.append(V[q][R[q].argmin()])
            root = np.array(root); root = root[np.argsort((root[:, 0] - c[0]) * sg)]; tt = np.linspace(0, 1, len(root)); Rt = lambda t: np.stack([np.interp(t, tt, gaussian_filter1d(root[:, i], 1., mode='nearest')) for i in range(3)], -1)
            up = 1 if part == 2 else -1; P = []; Q = []; k = 0
            for j in range(n):
                t = (j + .5) / n; p = Rt(t); e = Rt(min(t + .03, 1)) - Rt(max(t - .03, 0)); e /= np.linalg.norm(e) + 1e-9; ln = L * (.45 + .75 * S(.0, .75, t) - .15 * S(.92, 1., t)) * r.uniform(.85, 1.12); out = np.array([sg * (-.35 + 1.25 * t), up * .55, -.95 + .35 * t]); out /= np.linalg.norm(out)
                cl = np.array([0, up * 1., 0]); w = w0 * (1.15 if part == 2 else 1); a = p + np.array([0, -up * .0003, -.0003]); pts = [a, a + out * ln * .5 + cl * ln * .10, a + out * ln * .88 + cl * ln * .42]
                P += [pts[0] - e * w, pts[0] + e * w, pts[1] - e * w * .55, pts[1] + e * w * .55, pts[2]]; Q += [[k, k + 1, k + 3, k + 2], [k + 2, k + 3, k + 4, k + 4]]; k += 5
            if part == 2: # the liner itself: a thin dark band on the edge of the lid, ending in a wing
                u = np.linspace(.02, 1, 26); a = Rt(u); th = (.0011 + .0009 * u) * (1 - .75 * S(.80, 1., u)) * (1. if not man else .45) * big; a2 = a + np.stack([sg * .0012 * u ** 4, th, .0002 + 0 * u], -1); base = k
                for i in range(26): P += [a[i] + [0, -.0003, -.0005], a2[i] + [0, 0, -.0006]]
                Q += [[base + 2 * i, base + 2 * i + 1, base + 2 * i + 3, base + 2 * i + 2] for i in range(25)]
                if not man:
                    i = len(P); e = a[-1]; P += [e + [0, -.0004, -.0004], a2[-1] + [0, 0, -.0004], e + [sg * .0022, .0014, .0012]]; Q += [[i, i + 1, i + 2, i + 2]]
            P = np.array(P); W = np.zeros((len(P), 17)); W[:, 2] = 1; N = P - c; N /= np.linalg.norm(N, axis=1, keepdims=True); C = np.ones((len(P), 4)); C[:, 1] = 0
            m.add('lash', P, np.array(Q), np.zeros((len(P), 2)) + .5, W, N=N, C=C)
from scipy.ndimage import gaussian_filter1d
def paint(h, name, tone=(.84, .66, .57), lip=(.78, .36, .38), brow=(.13, .09, .07), seed=1, man=False, shadow=(.62, .36, .34), blush=(.93, .47, .45), liner=1., scalpcol=(.12, .08, .06), beard=0., beardcol=(.1, .07, .06), browth=1., arch=1., freck=0., gloss=1., **_):
    f = h.F['body'][head_faces(h)]; g = copy.copy(h); g.T = h.T.copy(); u = (h.T[:, 0] - BOX[0]) / (BOX[2] - BOX[0]); v = ((1 - h.T[:, 1]) - BOX[1]) / (BOX[3] - BOX[1]); uv_ = spread(np.stack([u, v], 1)); g.T[:, 0] = uv_[:, 0] * .5; g.T[:, 1] = 1 - uv_[:, 1]
    from pack import normals, tris; N = normals(h.V, tris(h.F['body'][:, :, 0])); A, M = raster(g, f, TH, np.concatenate([h.V, N, h.T], 1) if False else np.concatenate([h.V, N], 1)); A = A[:, :TW]; M = M[:, :TW]; bad = M == 0
    ix = cv2.distanceTransformWithLabels(bad.astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)[1]; lab = np.zeros(ix.max() + 1, int); yy, xx = np.nonzero(~bad); lab[ix[yy, xx]] = yy * TW + xx; A = A.reshape(-1, 6)[lab[ix]]; P = A[..., :3]; Nn = A[..., 3:]
    # masks of the base texture, looked up through the same spreading
    gx = np.interp(np.linspace(0, 1, TW), UX(np.linspace(0, 1, 2001)), np.linspace(0, 1, 2001)); gy = np.interp(np.linspace(0, 1, TH), UY(np.linspace(0, 1, 2001)), np.linspace(0, 1, 2001))
    def mask(n):
        i = cv2.imread(D + 'textures/mpfb_%s.jpg' % n, 0).astype(np.float32) / 255; s = i.shape[0]; c = i[int(BOX[1] * s):int(BOX[3] * s), int(BOX[0] * s):]; H_, W_ = c.shape; mx, my_ = np.meshgrid(gx * (W_ - 1), gy * (H_ - 1)); return np.clip(cv2.GaussianBlur(cv2.remap(c, mx.astype(np.float32), my_.astype(np.float32), cv2.INTER_CUBIC), (0, 0), 1.6), 0, 1)
    lips, ears = mask('lips'), mask('ears'); ex, ey, ez, nose, my, chin = marks_of(h); X = P[..., 0]; x = np.abs(X); y = P[..., 1]; z = P[..., 2]; fr = S(.35, -.05, Nn[..., 2]); front = S(ez + .03, ez + .005, z)
    def no(b, lo, hi, s): return np.tile(n2(1024, b, lo, hi, s), (2, 1))
    big, fine = no(2.2, 2, 10, seed), no(.6, 80, 400, seed + 2)
    def B(px, py, sx, sy): return np.exp(-((x - px) / sx) ** 2 - ((y - py) / sy) ** 2) * fr
    C = np.ones((TH, TW, 3)) * srgb(tone); C *= (1 + .005 * big + .004 * fine)[..., None]
    def tint(k, col, a): 
        nonlocal C; k = np.clip(k * a, 0, 1)[..., None]; C = C * (1 - k) + C * srgb(col) / max(srgb(tone).max(), .2) * k
    def cover(k, col): 
        nonlocal C; k = np.clip(k, 0, 1)[..., None]; C = C * (1 - k) + srgb(col) * k
    # light and shade the way a brush would put them
    tint(B(.052, (ey + my) / 2 - .012, .016, .020) + B(.060, my - .010, .016, .022) * .8, (.80, .60, .52), (.16 if not man else .24) * (1. if tone[0] > .6 else .0)) # below the cheekbone
    tint(S(ey + .045, ey + .075, y) * fr * .6 + B(.056, ey + .040, .014, .03), (.86, .68, .60), .30 if tone[0] > .6 else .06); tint(B(.0095, ey - .012, .0035, .020), (.82, .62, .55), .30); tint(B(0, nose[1] - .010, .012, .004), (.74, .52, .46), .35)
    hi = B(0, ey - .012, .0030, .022) * .9 + B(.036, ey - .024, .012, .007) * .8 + B(0, my + .0135, .0045, .0028) + B(0, ey + .035, .022, .016) * .5 + B(ex + .008, ey + .0135, .010, .003) * .5; C *= 1 + (hi * .060)[..., None]
    tint(B(.043, (ey + my) / 2 + .001, .017, .013), blush, (.22 if not man else .08) * (1. if tone[0] > .6 else .2)); tint(B(0, nose[1] + .002, .010, .008), blush, .16); tint(ears, blush, .22 if tone[0] > .6 else .05); tint(B(0, chin[1] + .008, .012, .007), blush, .10)
    if freck: p_ = np.clip(no(.1, 60, 130, seed + 9) - 1.35, 0, 1); cover(p_ * (B(.032, ey - .026, .022, .012) + B(0, ey - .022, .02, .010)) * freck, srgb(tone) * [.72, .55, .48])
    # eyes: the shape of the open lid, measured from the ball
    dx = x - ex; dy = y - ey; edge = .0125 * (1 - .10 * np.clip(dx / .02, -1, 1)); lidc = np.clip(1 - (dx / .0215) ** 2, 0, 1) ** .55; e2, c2, _ = edge_of(h, 'r', 2); e1, _, _ = edge_of(h, 'r', 1); gs = lambda e: (e[:, 0] - c2[0], gaussian_filter1d(e[:, 1] - c2[1], .8, mode='nearest')); top = np.interp(dx, *gs(e2)); bot = np.interp(dx, *gs(e1)); x0, x1 = e2[0, 0] - c2[0], e2[-1, 0] - c2[0]; inx = S(x0 - .003, x0 + .004, dx) * S(x1 + .005, x1 - .001, dx) * front; top = top + np.clip(dx - x1, 0, 1) * .55
    sh = np.exp(-(np.clip(dy - top, 0, 1) / .0062) ** 2) * S(-.002, .0005, dy - top) * inx * (.45 + .65 * S(-.004, .014, dx)); tint(sh, shadow, .40 * (1 if not man else .5)); tint(np.exp(-((dy - top - .0044) / .0010) ** 2) * inx, (.62, .42, .38), .34 if not man else .22) # crease of the lid
    cover(np.exp(-np.clip(np.abs(dy - top) - .0004, 0, 1) ** 2 / (.0011 if not man else .0008) ** 2) * inx * .95 * liner * (1 if not man else .7), (.09, .045, .045)); tint(np.exp(-((dy - bot) / .0011) ** 2) * inx, (.50, .32, .31), .55 if not man else .3); C *= 1 + (np.exp(-((dy - bot + .0030) / .0016) ** 2) * S(.016, .010, np.abs(dx)) * front * .05)[..., None]
    tint(np.exp(-((dx + .0195) / .0035) ** 2 - ((dy + .001) / .003) ** 2) * front, (.90, .50, .46), .5 if not man else .18)
    # mouth
    lp = np.clip(lips * 1.25 - .08, 0, 1); LC = srgb(lip) * (1 + .03 * fine)[..., None]; dl = (y - my); LC = LC * (1 - (.30 * np.exp(-(dl / .0032) ** 2))[..., None] * np.array([.7, 1, .9])) * (1 + (.16 * np.exp(-((dl + .0062) / .0028) ** 2) * S(.014, .004, x))[..., None]); a = lp * (.72 if not man else .48); C = C * (1 - a[..., None]) + LC * a[..., None]
    cover(np.exp(-(dl / .00075) ** 2) * S(.0225, .017, x) * lp * .80, srgb(lip) * [.34, .20, .22]); tint(B(0, my - .0145, .012, .0035), (.76, .54, .48), .40)
    # brows: a clean shape first, a few hairs over it
    H = fine * .05 - np.clip(no(.1, 170, 340, seed + 6) - 1.1, 0, 2) * .30 * fr; t = np.clip((x - .0125) / .0395, 0, 1); base = ey + (.0292 if not man else .0232)
    bc = base + arch * (.0040 * np.sin(np.clip(t / .72, 0, 1) * np.pi / 2) - .0075 * S(.66, 1., t) ** 1.2) * (1 if not man else .55); th = (.0021 if not man else .0034) * browth * (1 - .80 * S(.45, 1., t)) * (.75 + .25 * S(0, .2, t)); k = S(th * 1.25, th * .55, np.abs(y - bc)) * S(.0095, .0160, x) * S(.0535, .0495, x) * front; k = k * (.45 + .55 * S(.0, .28, t))
    cover(cv2.GaussianBlur(k.astype(np.float32), (0, 0), 2.2) * .62, brow); r = np.random.default_rng(seed); L = np.zeros((TH, TW), np.float32); from scipy.spatial import cKDTree
    fm = (M > 0) & (Nn[..., 2] < .2) & (z < ez + .02); PF = P[fm]; UVF = np.stack(np.nonzero(fm)[::-1], 1); kd = cKDTree(PF[:, :2]); n = 420; tt = r.random(n); sg = np.where(r.random(n) < .5, -1, 1); bx = .0125 + .0395 * tt; by = np.interp(tt, np.linspace(0, 1, 200), base + arch * (.0040 * np.sin(np.clip(np.linspace(0, 1, 200) / .72, 0, 1) * np.pi / 2) - .0075 * S(.66, 1., np.linspace(0, 1, 200)) ** 1.2) * (1 if not man else .55)); hh = (.0021 if not man else .0034) * browth * (1 - .80 * S(.45, 1., tt)); by = by + r.uniform(-.75, .55, n) * hh
    an = np.deg2rad(70 - 78 * np.clip(tt * 1.5, 0, 1) + r.normal(0, 8, n)); ln = r.uniform(.0035, .0060, n) * (1 - .35 * tt); q0 = np.stack([bx * sg, by], 1); q1 = np.stack([(bx + np.cos(an) * ln) * sg, by + np.sin(an) * ln * .7], 1); u0 = UVF[kd.query(q0)[1]]; u1 = UVF[kd.query(q1)[1]]
    for a0, a1, al in zip(u0, u1, r.uniform(.35, .8, n)):
        if np.linalg.norm(a0 - a1) < 90: cv2.line(L, (int(a0[0] * 16), int(a0[1] * 16)), (int(a1[0] * 16), int(a1[1] * 16)), float(al), 1, cv2.LINE_AA, 4)
    cover(L * .85, srgb(brow) * .85); H += L * .5
    if beard > 0:
        jw = S(my + .010, my - .012, y) * S(chin[1] - .055, chin[1] - .025, y) + S(.0085, .004, np.abs(y - (my + .0150))) * S(.028, .018, x); jw = np.clip(jw, 0, 1) * S(.055, .02, z - ez) * (1 - lp) * (1 - ears) * S(.0, .012, np.abs(np.where(x < .003, (y - (my - .0130)) * 2.6, 9))); cover(jw * (.60 + .16 * fine) * min(beard, 1.6), srgb(beardcol)); H += jw * no(.4, 150, 400, seed + 11) * .3
    # hairline: lower, and it fades into the skin
    ht = y + .6 * np.clip(z - ez - .02, -.02, .05) + .0011 * big + .0006 * fine; hl = S(ey + (.0545 if man else .0500), ey + (.0690 if man else .0600), ht); hl = np.maximum(hl, S(ez + .070, ez + .092, z) * S(ey - .055, ey - .035, y)) * (1 - ears); cover(hl * .92 * (1 + .10 * fine), scalpcol)
    rough = .62 + .02 * fine - .10 * np.clip(B(0, ey - .012, .006, .025) + B(.036, ey - .024, .014, .010) + B(0, ey + .035, .03, .02), 0, 1) - .20 * lp * gloss + (jw * .40 if beard > 0 else 0); C = np.clip(C, 0, 1); H = H + lp * np.sin(X * 2300) * .10
    q = 1.25; gx_ = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / 2 * q; gy_ = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) / 2 * q; Nm = np.stack([-gx_, gy_, np.ones_like(H)], 2); Nm /= np.linalg.norm(Nm, axis=2, keepdims=True); C[:40, :40] = srgb(tone) * .98; Nm[:40, :40] = (0, 0, 1); rough[:40, :40] = .56
    cv2.imwrite('tex/head_%s.png' % name, (C[..., ::-1] * 255).astype(np.uint8)); cv2.imwrite('tex/head_%s_n.png' % name, (np.stack([np.clip(rough, 0, 1), Nm[..., 1] * .5 + .5, Nm[..., 0] * .5 + .5], 2) * 255).astype(np.uint8))
    o = Head(); m_ = lips > .5; o.ey, o.ex, o.ez, o.mouth, o.nose = ey, ex, ez, np.array([0, my, P[m_][:, 2].min() if m_.any() else ez]), nose; return o
