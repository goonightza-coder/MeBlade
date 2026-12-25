"""Things that belonged to gods: weapons, jewels and the bodies they turn the wearer into. All designs are our own."""
import sys, warnings; warnings.filterwarnings('ignore')
from sets import *
from sets import face, chestpt, At, wear, handle, rays
from items import *
from items2 import star, scalebody, dragonhead
import items, sets
FR_ = rot((1, 0, 0), -np.pi / 2)
nrm = lambda v: np.array(v, float) / np.linalg.norm(v)
def both(h): return (('r', 1), ('l', -1))
# ------------------------------------------------------------------ building blocks
def loft(F, mat, c, w, h, x=(1, 0, 0), sq=2., nu=16, tint=1.):
    """a smooth body along a path: half-widths w, half-heights h"""
    c = np.asarray(c, float); T = np.gradient(c, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); X = np.tile(nrm(x), (len(c), 1)); X -= T * (X * T).sum(1, keepdims=True); X /= np.linalg.norm(X, axis=1, keepdims=True); U = np.cross(X, T)
    a = np.arange(nu) * TAU / nu; s, k = np.sin(a), np.cos(a); q = (np.abs(s) ** sq + np.abs(k) ** sq) ** (-1 / sq); w = np.broadcast_to(w, len(c)); h = np.broadcast_to(h, len(c))
    F.grid(mat, c[:, None] + X[:, None] * (s * q)[None, :, None] * w[:, None, None] + U[:, None] * (k * q)[None, :, None] * h[:, None, None], F.W(I), closed=True, tint=tint)
    return U
def jag(F, mat, p, w, n, th):
    """a bolt: straight pieces with a ridge, laid out by hand"""
    p = np.asarray(p, float); n = nrm(n); w = np.broadcast_to(w, len(p)); T = np.gradient(p, axis=0); S = np.cross(T, n); S /= np.maximum(np.linalg.norm(S, axis=1, keepdims=True), 1e-9)
    for i in range(len(p) - 1):
        a, b = p[i], p[i + 1]; k0, k1 = w[i], w[i + 1]
        hull(F, mat, [a + S[i] * k0, a - S[i] * k0, b + S[i + 1] * k1, b - S[i + 1] * k1] + [a + n * th * s * (k0 / w.max() * .8 + .2) for s in (1, -1)] + [b + n * th * s * (k1 / w.max() * .8 + .2) for s in (1, -1)])
def zigpath(a, d, x, L, n, amp, grow=0.):
    d = nrm(d); x = np.array(x, float); x -= d * x.dot(d); x = nrm(x); t = np.linspace(0, 1, n); s = np.array([0] + [(1 if i % 2 else -1) for i in range(1, n - 1)] + [0]) * amp * (1 - t * .6)
    return np.array(a, float) + d * (t * L + s * .35)[:, None] + x * (s + grow * L * t ** 2)[:, None]
def sickle(F, p, w, t, out=1, mat='blade', edge='blade_edge', rune=None, rk=(.1, .85)):
    """a flat curved blade: thick back, thin edge on the side `out`"""
    p = np.asarray(p, float); T = np.gradient(p, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); N = np.stack([T[:, 1], -T[:, 0]], 1) * out; w = np.maximum(w, .0004)[:, None]
    for sz in (1, -1):
        q = lambda a, b: np.concatenate([p + N * w * a, np.full((len(p), 1), sz * t / 2 * b) * np.clip(w / w.max() * 1.4, .1, 1)], 1)
        for a, b, m in (((-1, 0), (-1, .9), mat), ((-1, .9), (-.72, 1.), mat), ((-.72, 1.), (-.62, .70), mat), ((-.62, .70), (.35, .62), mat), ((.35, .62), (1., 0), edge)): F.grid(m, np.stack([q(*a), q(*b)], 1), F.W(I), ref=np.concatenate([p, 0 * p[:, :1]], 1)[:, None])
        if rune:
            k = np.linspace(0, 1, len(p)); m_ = (k > rk[0]) & (k < rk[1]); F.tube(rune, q(-.10, .74)[m_], .0019, F.W(I), sides=5)
            for j in np.nonzero(m_)[0][2::6]: F.tube(rune, np.array([q(-.10, .74)[j], q(-.44, .76)[min(j + 1, len(p) - 1)]]), .0014, F.W(I), sides=4)
def skull(F, at, R, s, bone='bone', eye='glow_soul', jaw=True, horn_=0):
    """looks along -z"""
    P = lambda *q: place(np.array(q, float) * s, at, R)
    ball(F, bone, P(0, .16, .16), s, 20, 13, (.80, .82, .98), R); ball(F, bone, P(0, -.10, -.42), s, 16, 9, (.58, .50, .42), R)
    for g in (1, -1):
        ball(F, 'void', P(g * .33, -.02, -.74), s * .27, 12, 9, (1., .95, .6), R); ball(F, eye, P(g * .33, -.03, -.86), s * .115, 8, 6, R=R)
        F.tube(bone, np.stack([P(g * x, y, z) for x, y, z in ((.06, .20, -.86), (.30, .30, -.86), (.56, .22, -.66), (.68, .02, -.44))]), s * .095, F.W(I), sides=7)
        F.tube(bone, np.stack([P(g * x, y, z) for x, y, z in ((.22, -.36, -.84), (.46, -.32, -.72), (.66, -.22, -.42), (.74, -.10, -.02))]), s * .085, F.W(I), sides=7)
    hull(F, 'void', [P(0, -.12, -.93), P(.09, -.32, -.90), P(-.09, -.32, -.90), P(0, -.30, -.80), P(0, -.14, -.80)])
    hull(F, bone, [P(x, y, z) for x in (.32, -.32) for y, z in ((-.34, -.84), (-.54, -.86), (-.34, -.30), (-.56, -.36))])
    for i in range(7): x = (i - 3) * .088; z = -.90 + .9 * x * x; F.tube('ivory_enamel', np.stack([P(x, -.50, z), P(x, -.68, z + .01)]), s * .042, F.W(I), sides=6)
    if jaw:
        for i in range(6): x = (i - 2.5) * .088; z = -.86 + .9 * x * x; F.tube('ivory_enamel', np.stack([P(x, -.90, z), P(x, -.75, z - .01)]), s * .040, F.W(I), sides=6)
        F.tube(bone, np.stack([P(x, y, z) for x, y, z in ((-.68, -.30, -.02), (-.58, -.82, -.26), (-.26, -1.04, -.78), (0, -1.08, -.86), (.26, -1.04, -.78), (.58, -.82, -.26), (.68, -.30, -.02))]), s * .115, F.W(I), sides=8)
def raven(F, at, R, s, spread=0.):
    P = lambda *q: place(np.array(q, float) * s, at, R); V = lambda *q: np.asarray(R) @ np.array(q, float)
    t = np.linspace(0, 1, 16); c = np.stack([0 * t, .95 - 1.05 * t + .25 * np.sin(t * 3.14), -.42 + 1.25 * t], -1); loft(F, 'raven', [P(*q) for q in c], s * .34 * np.sin(np.clip(t * .96 + .03, 0, 1) * np.pi) ** .55, s * .36 * np.sin(np.clip(t * .96 + .03, 0, 1) * np.pi) ** .55, V(1, 0, 0))
    ball(F, 'raven', P(0, 1.06, -.46), s * .27, 14, 9, (.85, .9, 1.05), R); q = np.linspace(0, 1, 8); loft(F, 'jet', [P(0, 1.06 - .10 * k - .10 * k ** 2, -.66 - .46 * k) for k in q], s * .10 * (1 - q) ** .7 + .0004, s * .115 * (1 - q) ** .6 + .0004, V(1, 0, 0), nu=10)
    for g in (1, -1):
        ball(F, 'rune_teal', P(g * .20, 1.12, -.58), s * .055, 8, 6)
        for i in range(7): k = i / 6; feather(F, 'raven', P(g * .30, .78 - .30 * k, -.20 + .30 * k), V(g * (.30 + spread * (1 - .3 * k)), -.55 + spread * (1.3 - k), 1.), V(g * 1., .4, 0), s * (1.45 - .35 * k), s * .15, bend=.05 * g, n=9)
        for i in range(3): F.tube('jet', np.stack([P(g * .14, .02, .10), P(g * .15, -.22, .02), P(g * .15 + (i - 1) * .08, -.30, -.20)]), s * .032, F.W(I), sides=5)
    for i in range(5): feather(F, 'raven', P((i - 2) * .06, .02, .72), V((i - 2) * .16, -.45, 1.), V(0, 1, .3), s * .95, s * .13, n=9)
def eagle(F, c, s, z, mat='gold', m2='ivory'):
    """spread wings, seen from the front, lying in the plane"""
    V = lambda x, y, d=0.: np.array(c, float) + np.array([x * s, y * s, d * s])
    for g in (1, -1):
        for ly, (L, n, w) in enumerate(((1.10, 9, .085), (.74, 7, .080), (.44, 5, .075))):
            for i in range(n):
                k = i / (n - 1); a = np.deg2rad(lerp(24, 128, k)); r = V(g * (.16 + .34 * (1 - k)), .30 + .22 * (1 - k), -.05 - .035 * ly); feather(F, m2 if ly == 1 else mat, r, (g * np.sin(a), np.cos(a), .02), z, s * L * (1 - .42 * k), s * w, bend=.18 * g, n=10)
    t = np.linspace(0, 1, 14); loft(F, mat, [V(0, .55 - 1.0 * q, -.16 - .06 * np.sin(q * 3.1)) for q in t], s * .17 * np.sin(np.clip(t * .9 + .08, 0, 1) * np.pi) ** .6, s * .12 * np.sin(np.clip(t * .9 + .08, 0, 1) * np.pi) ** .6, (1, 0, 0))
    ball(F, m2, V(0, .64, -.20), s * .125, 12, 8); hull(F, mat, [V(-.10, .70, -.24), V(-.10, .56, -.24), V(-.31, .56, -.25), V(-.27, .67, -.25), V(-.12, .63, -.32), V(-.12, .63, -.17)]); ball(F, 'glow_zeus', V(-.05, .68, -.315), s * .026, 7, 5)
    for i in range(5): feather(F, mat, V((i - 2) * .05, -.38, -.12), ((i - 2) * .22, -1, 0), z, s * .52, s * .08, n=9)
def runes(F, mat, pts, R_, s, r=.0016, seed=0):
    """our own row of carved signs: a stave with one or two twigs"""
    g = np.random.default_rng(seed)
    for p, (x, y) in zip(pts, R_):
        x, y = np.array(x, float), np.array(y, float); F.tube(mat, np.stack([p - y * s, p + y * s]), r, F.W(I), sides=5)
        for _ in range(g.integers(1, 3)): a = g.uniform(-.7, .6); sd = g.choice([-1, 1]); F.tube(mat, np.stack([p + y * s * a, p + y * s * (a + g.choice([.45, -.45])) + x * sd * s * .62]), r * .9, F.W(I), sides=5)
def sundisc(F, c, R, r, glow='glow_sun', cnt=24):
    """a disc of beaten gold with rays"""
    P = lambda q: place(np.asarray(q, float), c, R); a = np.linspace(0, TAU, 72, endpoint=False)
    for q, w, m in ((1., .034, 'gold'), (.80, .018, 'gold'), (.72, .012, glow)): F.tube(m, P(np.stack([r * q * np.cos(a), 0 * a, r * q * np.sin(a)], -1)), r * w, F.W(I), closed=True, sides=9)
    for i in range(cnt):
        b = i * TAU / cnt; d = np.array([np.cos(b), 0, np.sin(b)]); x = np.array([-d[2], 0, d[0]]); L = (1.34, 1.16)[i % 2]; hull(F, 'gold' if i % 2 == 0 else 'lapis', P([d * r * 1.02 + x * r * .045, d * r * 1.02 - x * r * .045, d * r * L, d * r * 1.05 + [0, r * .03, 0], d * r * 1.05 - [0, r * .03, 0]]))
        hull(F, 'lapis' if i % 2 else 'carnelian', P([d * r * .83 + x * r * .055 + [0, r * .012, 0], d * r * .83 - x * r * .055 + [0, r * .012, 0], d * r * .97 + x * r * .07 + [0, r * .012, 0], d * r * .97 - x * r * .07 + [0, r * .012, 0], d * r * .90 + [0, -r * .012, 0]]))
def horuseye(F, c, s, z=-1.):
    """the painted eye, our own drawing of an old sign"""
    V = lambda x, y, d=0.: np.array(c, float) + np.array([x, y, d * z]) * s
    t = np.linspace(0, 1, 26); top = np.stack([lerp(-.98, 1.02, t), .52 * np.sin(np.pi * t) ** .8, .10 + .06 * np.sin(t * 3.1)], -1); bot = np.stack([lerp(-.98, 1.02, t), -.40 * np.sin(np.pi * t) ** .9, .10 + .06 * np.sin(t * 3.1)], -1)
    for q, r in ((top, .085), (bot, .070)): F.tube('gold', np.array([V(*p) for p in q]), s * r, F.W(I), sides=8)
    b = np.stack([lerp(-1.05, 1.25, t), .30 + .56 * np.sin(np.pi * t * .92) ** .8, 0 * t + .10], -1); F.tube('lapis', np.array([V(*p) for p in b]), s * .105 * np.sin(np.clip(t * .9 + .08, 0, 1) * np.pi) ** .5 + .0004, F.W(I), sides=8)
    F.tube('gold', np.array([V(1.0, 0, .1), V(1.28, -.04, .1), V(1.62, .02, .1)]), s * np.array([.07, .055, .01]), F.W(I), sides=7)
    F.tube('gold', np.array([V(-.20, -.38, .1), V(-.24, -.72, .1), V(-.30, -1.06, .1)]), s * np.array([.075, .06, .035]), F.W(I), sides=7)
    u = np.linspace(0, 1, 40); an = u * 7.0; rr = .34 * (1 - .74 * u); q = np.stack([.18 + u ** .5 * .62 - .0 + rr * np.sin(an) * .7, -.42 - .62 * np.clip(u * 1.6, 0, 1) - rr * (1 - np.cos(an)) * .30, 0 * u + .1], -1); F.tube('gold', np.array([V(*p) for p in q]), s * .062 * (1 - .4 * u), F.W(I), sides=7)
    gemset(F, 'sunstone', 'gold', V(.02, .05, .12), FR_, s * .34, cl=0, n=10)
def soul(F, at, s, d, seed=0):
    """a small ghost: skull of light and a tail"""
    d = nrm(d); R = face(-d) @ rot((1, 0, 0), np.pi / 2) if False else np.eye(3); at = np.array(at, float); skull(F, at, R, s, bone='soulbone', eye='glow_soul', jaw=False)
    t = np.linspace(0, 1, 18); sd = nrm(np.cross(d, [0, 0, 1.]) + 1e-6)
    for k in (-1, 0, 1): F.tube('glow_soul', at + d * (s * .4 + s * 4.6 * t)[:, None] + sd * (s * (.34 * k + .5 * np.sin(t * 6 + seed + k))[:, None] * t[:, None] ** .6) if False else at + d * ((s * .4 + s * 4.6 * t))[:, None] + sd * (s * (.34 * k * (1 - t) + .55 * np.sin(t * 6 + seed) * t))[:, None], s * .24 * (1 - t) ** 1.1 + .0003, F.W(I), sides=7)
# ------------------------------------------------------------------ weapons
def spear_z(F):
    """Zeus"""
    shaft(F, -.78, .40, .0135, tw=0., knots=False, mat='ivory')
    for i in range(3):
        a = i * TAU / 3 + np.linspace(-.74, -.16, 60) * 11; F.tube('gold', np.stack([.0165 * np.cos(a), np.linspace(-.74, -.16, 60), .0165 * np.sin(a)], -1), .0030, F.W(I), sides=6)
    p = np.array([[0, .44, 0], [.050, .60, 0], [-.034, .63, 0], [.046, .80, 0], [-.030, .83, 0], [.030, 1.00, 0], [-.006, 1.02, 0], [.0, 1.24, 0]]); w = np.array([.030, .044, .040, .038, .034, .028, .024, .0008])
    jag(F, 'gold', p, w, (0, 0, 1), .0095); jag(F, 'glow_zeus', p * [1, 1, 1], w * .50, (0, 0, 1), .0135)
    for g in (1, -1):
        for k, (r, L) in enumerate(((.115, .36), (.075, .25))):
            t = np.linspace(0, 1, 34); q = np.stack([g * (.012 + r * np.sin(t * 2.75) ** .9), .40 + L * t, 0 * t], -1); F.tube('gold' if k == 0 else 'ivory', q, .0105 * np.sin(np.clip(t * .92 + .08, 0, 1) * np.pi) ** .5 + .0006, F.W(I), sides=9, flat=.6)
        jag(F, 'glow_zeus', [[g * .10, .50, 0], [g * .165, .585, 0], [g * .135, .600, 0], [g * .215, .735, 0]], [.012, .013, .011, .0006], (0, 0, 1), .006)
        for i in range(4): k = i / 3; a = np.deg2rad(lerp(35, 120, k)); feather(F, 'gold', (g * .010, .395, -.004 * (i % 2)), (g * np.sin(a), np.cos(a), 0), (0, 0, -1), .125 * (1 - .35 * k), .0150, bend=-.25 * g, n=10)
    for sz in (1, -1): gemset(F, 'sunstone', 'gold', (0, .425, sz * .020), rot((1, 0, 0), sz * np.pi / 2), .020, cl=4, n=9)
    for y in (.37, .10, -.16): lathe(F, 'gold', [(.015, 0), (.0215, .006), (.0195, .018), (.0215, .030), (.015, .036)], at=(0, y - .018, 0), nu=22)
    grip(F, -.135, .085, .0158, 'white_leather', 'gold', turn=17, sz=1.); jag(F, 'gold', [[0, -.78, 0], [.022, -.86, 0], [-.014, -.88, 0], [0, -.99, 0]], [.016, .018, .014, .0006], (0, 0, 1), .009)
def shield_z(F):
    """a round shield with the eagle"""
    R0 = .41; c0 = np.array([0, -.05, 0]); z = lambda r: -.120 * (1 - (r / R0) ** 2) ** .7 - .012
    def dish(k0, k1, dz, mat, nr=20, uvs=None):
        a, k = np.meshgrid(np.linspace(0, TAU, 96, endpoint=False), np.linspace(k0, k1, nr)); r = k * R0; F.grid(mat, np.stack([r * np.sin(a), r * np.cos(a), z(np.minimum(r, R0 * .9999)) - dz], -1) + c0, F.W(I), closed=True, ref=np.array([[[0, -.05, .6]]]), uv=uvs)
    dish(.02, .83, .0, 'ivory'); dish(.83, .985, .005, 'goldwork', 5, np.stack(np.meshgrid(np.linspace(0, 14, 97), np.linspace(.02, .23, 5)), -1)); a = np.linspace(0, TAU, 110, endpoint=False)
    for k, dz, r in ((.83, .008, .0062), (.99, .006, .0105)): F.tube('gold', c0 + np.stack([k * R0 * np.sin(a), k * R0 * np.cos(a), 0 * a + z(k * R0) - dz], -1), r, F.W(I), closed=True, sides=8)
    for i in range(24):
        b = i * TAU / 24; d = np.array([np.sin(b), np.cos(b), 0]); x = np.array([d[1], -d[0], 0]); r = R0 * .79; L = .135 if i % 2 == 0 else .085; q = lambda rr, xx, dz: c0 + d * rr + x * xx + [0, 0, z(rr) - dz]; hull(F, 'gold', [q(r, .012, .001), q(r, -.012, .001), q(r - L, 0, .001), q(r - .015, 0, .009), q(r - .01, 0, -.004)])
    eagle(F, c0 + [0, -.015, z(.10) + .004], .205, (0, 0, -1)); jag(F, 'glow_zeus', c0 + np.array([[-.185, -.165, -.115], [-.06, -.120, -.138], [-.075, -.150, -.138], [.075, -.115, -.138], [.06, -.146, -.138], [.185, -.095, -.115]]), [.001, .014, .014, .014, .014, .001], (0, 0, 1), .008)
    F.grid('wood', np.stack([np.stack([r * R0 * np.sin(a), r * R0 * np.cos(a), 0 * a + z(r * R0 * .999) + .016], -1) + c0 for r in (.02, .4, .7, .97)]), F.W(I), closed=True, ref=np.array([[[0, -.05, -.9]]]))
def trident(F):
    """Poseidon"""
    shaft(F, -.95, .42, .0145, tw=0., knots=False, mat='deepwood'); t = np.linspace(0, 1, 110); a = t * 26
    F.tube('sea', np.stack([.0190 * np.cos(a), lerp(-.90, .40, t), .0190 * np.sin(a)], -1), .0042, F.W(I), sides=7)
    def prong(x, y0, y1, w): hull(F, 'pearlblade', [(x - w, y0 + .05, 0), (x + w, y0 + .05, 0), (x, y1, 0), (x, y0 + .05, .012), (x, y0 + .05, -.012), (x - w * 2.0, y0 + .105, 0), (x - w * .5, y0 + .13, 0)]); hull(F, 'pearlblade', [(x + w, y0 + .05, 0), (x + w * 2.0, y0 + .105, 0), (x + w * .5, y0 + .13, 0), (x, y0 + .07, .010), (x, y0 + .07, -.010)])
    F.tube('gold', np.array([[0, .40, 0], [0, .60, 0], [0, .80, 0]]), [.018, .013, .010], F.W(I), sides=10); prong(0, .74, 1.06, .019)
    for g in (1, -1):
        q = np.linspace(0, 1, 40); p = np.stack([g * .150 * np.sin(np.clip(q * 1.5, 0, 1) * np.pi / 2), .47 + .06 * q - .035 * np.sin(q * 3.1) + .20 * q ** 2.2, 0 * q], -1); F.tube('gold', p, .0135 - .004 * q, F.W(I), sides=10); prong(g * .150, .67, .96, .015)
        b = np.linspace(0, 1, 46); an = b * 9.0; rr = .052 * (1 - .82 * b); F.tube('gold', np.stack([g * (.068 + rr * np.cos(an)), .615 + rr * np.sin(an), 0 * b], -1), .0070 * (1 - .5 * b), F.W(I), sides=8)
        for i in range(4): k = i / 3; an = np.deg2rad(lerp(60, 150, k)); feather(F, 'sea', (g * .014, .455, -.004 * i), (g * np.sin(an), np.cos(an), 0), (0, 0, -1), .150 * (1 - .3 * k), .019, bend=.35 * g, n=11)
    for sz in (1, -1): gemset(F, 'aqua_gem', 'gold', (0, .500, sz * .024), rot((1, 0, 0), sz * np.pi / 2), .030, cl=6, n=10)
    for y in (.40, .15, -.16, -.93): lathe(F, 'gold', [(.017, 0), (.0245, .007), (.0215, .020), (.0245, .033), (.017, .040)], at=(0, y - .02, 0), nu=24)
    grip(F, -.145, .135, .0178, 'sea_leather', 'gold', turn=16, sz=1.); hull(F, 'aqua_gem', np.concatenate([ringpts(.014, 0, 6), [[0, -.060, 0], [0, .02, 0]]]), (0, -.965, 0))
def khopesh(F):
    """Anubis: the sickle sword"""
    t = np.linspace(0, 1, 70); p = np.stack([np.interp(t, [0, .30, .45, .62, .80, .93, 1], [0, .0, .030, .108, .100, .030, -.010]), np.interp(t, [0, .30, .45, .62, .80, .93, 1], [.055, .235, .315, .420, .545, .625, .655])], -1)
    p = gaussian_filter1d(p, 3., axis=0, mode='nearest'); w = curve([(0, .013), (.28, .013), (.42, .017), (.62, .031), (.82, .027), (.94, .014), (1, .001)], t); sickle(F, p, w, .0105, 1, 'jetblade', 'gold', 'glow_sun', (.20, .92))
    for sz in (1, -1):
        for i in range(9): q = p[9 + i * 2]; hull(F, 'gold' if i % 2 else 'lapis', [(q[0] + x, q[1] + y, sz * .0068) for x, y in ((-.010, -.0035), (.010, -.0035), (.010, .0035), (-.010, .0035))] + [(q[0], q[1], sz * .0090)])
    for g in (1, -1):   # a small jackal looks out on both sides of the guard
        q = np.linspace(0, 1, 9); loft(F, 'jet', np.stack([g * (.010 + .062 * q), .058 + .010 * np.sin(q * 3) - .004 * q, 0 * q], -1), .0125 * (1 - .60 * q), .0145 * (1 - .62 * q), (0, 0, 1), nu=12)
        for s in (1, -1): hull(F, 'jet', [(g * .014, .066, s * .009), (g * .026, .066, s * .009), (g * .018, .067, s * .002), (g * .010, .108, s * .010)]); ball(F, 'glow_sun', (g * .038, .064, s * .0088), .0026, 7, 5)
    grip(F, -.092, .046, .0128, 'lapis_leather', 'gold', turn=12)
    for y in (.040, -.098): lathe(F, 'gold', [(.014, 0), (.0182, .005), (.014, .010)], at=(0, y, 0), nu=20)
    a = np.linspace(0, TAU, 30, endpoint=False); F.tube('gold', np.stack([.0165 * np.sin(a) * (1 - .25 * np.cos(a)), -.150 + .026 * np.cos(a), 0 * a], -1), .0048, F.W(I), closed=True, sides=8); F.tube('gold', np.array([[0, -.098, 0], [0, -.128, 0]]), .0060, F.W(I), sides=8); F.tube('gold', np.array([[-.022, -.118, 0], [.022, -.118, 0]]), .0056, F.W(I), sides=8)
def gungnir(F):
    """Odin"""
    shaft(F, -.70, .78, .0165, tw=0., knots=False, mat='ashwood')
    pr = lambda k: .060 * (.30 + 1.1 * np.exp(-((k - .30) / .20) ** 2)) * np.clip((1 - k) / .60, 0, 1) ** .85 * np.clip(k / .06 + .3, 0, 1); bladeshape(F, pr, .86, 1.42, .020, mat='runeblade', edge='blade_edge', full=1., core='rune_teal', corew=.045, bevel=.66, n=80)
    for sz in (1, -1): runes(F, 'rune_teal', [np.array([g * .020, .97 + .052 * i, sz * .0088]) for i in range(4) for g in (1, -1)], [((1, 0, 0), (0, 1, 0))] * 8, .015, .0014, 5)
    for g in (1, -1):   # wings of the socket: raven feathers
        for ly, (L, n) in enumerate(((.230, 6), (.150, 5))):
            for i in range(n): k = i / (n - 1); a = np.deg2rad(lerp(22, 118, k)); feather(F, 'silver' if ly == 0 else 'raven', (g * .014, .800, -.010 * ly - .002 * i), (g * np.sin(a), np.cos(a), 0), (0, 0, -1), L * (1 - .42 * k), .0185, bend=-.22 * g, n=12); feather(F, 'silver' if ly == 0 else 'raven', (g * .014, .800, .010 * ly + .002 * i), (g * np.sin(a), np.cos(a), 0), (0, 0, 1), L * (1 - .42 * k), .0185, bend=.22 * g, n=12)
    for sz in (1, -1): gemset(F, 'ice', 'silver', (0, .815, sz * .024), rot((1, 0, 0), sz * np.pi / 2), .022, cl=4, n=9)
    t = np.linspace(0, 1, 200)
    for k in (0, 1): a = t * 30 + k * np.pi; F.tube('silver', np.stack([(.0185 + .0012 * np.cos(2 * a)) * np.cos(a), lerp(.14, .74, t), .0185 * np.sin(a)], -1), .0030, F.W(I), sides=6)
    for y in (.755, .125, -.430, -.66): lathe(F, 'silver', [(.018, 0), (.0255, .007), (.0225, .022), (.0255, .037), (.018, .044)], at=(0, y - .02, 0), nu=24)
    grip(F, -.400, .095, .0192, 'raven_leather', 'silver', turn=30, sz=1.); hull(F, 'silver', np.concatenate([ringpts(.017, 0, 6), [[0, -.12, 0], [0, .02, 0]]]), (0, -.70, 0))
def hammer(F):
    """Thor: a square-shouldered head of dark iron with knots"""
    c = np.array([0, .62, 0]); t = np.linspace(-1, 1, 25); a = np.abs(t); w = .098 * (1 + .16 * sst(.55, .80, a) - .16 * sst(.90, 1., a)); loft(F, 'stormiron', c + np.stack([.215 * t, 0 * t, 0 * t], -1), w * .92, w * 1.08, (0, 0, 1), sq=7., nu=32)
    for g in (1, -1):
        hull(F, 'stormiron', [c + [g * .214, y * .088, z * .075] for y in (1, -1) for z in (1, -1)] + [c + [g * .246, 0, 0], c + [g * .232, .05, 0], c + [g * .232, -.05, 0]])
        for x in (.120, .176): q = np.linspace(0, TAU, 60, endpoint=False); sq = (np.abs(np.sin(q)) ** 7 + np.abs(np.cos(q)) ** 7) ** (-1 / 7); k = 1.10 if x > .15 else 1.03; F.tube('gold', c + np.stack([0 * q + g * x, np.cos(q) * sq * .1062 * k, np.sin(q) * sq * .0906 * k], -1), .0068, F.W(I), closed=True, sides=8)
    for sz in (1, -1):
        for j in range(3): q = np.linspace(0, TAU, 90, endpoint=False) + j * TAU / 3; r = .052 + .020 * np.cos(3 * q); F.tube('gold', c + np.stack([r * np.cos(q * 1.) * 1.25, r * np.sin(q) * 1.12, sz * (.0935 + .004 * np.cos(q * 6 + j * 2))], -1), .0046, F.W(I), closed=True, sides=7)
        gemset(F, 'crystal_star', 'gold', c + [0, 0, sz * .098], rot((1, 0, 0), sz * np.pi / 2), .025, cl=4, n=8)
        for g in (1, -1): jag(F, 'glow_bolt', c + np.array([[g * .125, .060, sz * .0935], [g * .160, .010, sz * .096], [g * .132, .004, sz * .096], [g * .165, -.066, sz * .0935]]), [.004, .007, .006, .001], (0, 0, 1), .004)
    lathe(F, 'gold', [(.022, 0), (.040, .012), (.034, .030), (.050, .050)], at=(0, .468, 0), nu=26); lathe(F, 'gold', [(.046, 0), (.030, .016), (.020, .030), (.001, .046)], at=(0, .725, 0), nu=26); shaft(F, -.16, .48, .0175, tw=0., knots=False, mat='ashwood'); grip(F, -.150, .300, .0205, 'storm_leather', 'gold', turn=26, sz=1.)
    lathe(F, 'gold', [(.001, -.045), (.020, -.040), (.030, -.020), (.024, 0), (.018, .012)], at=(0, -.165, 0), nu=24); q = np.linspace(0, TAU, 30, endpoint=False); F.tube('storm_leather', np.stack([.040 * np.sin(q) * np.sin(q / 2), -.300 + .085 * np.cos(q), 0 * q], -1), .0050, F.W(I), closed=True, sides=7)
def scythe(F):
    """the reaper of souls"""
    y = np.linspace(-.95, .92, 120); sw = lambda y: np.stack([.022 * np.sin(y * 2.6), y, .010 * np.cos(y * 3.)], -1); F.tube('nightwood', sw(y), .0128, F.W(I), sides=10)
    for i in range(26):   # a spine is bound round it
        yy = .17 + i * .0275; c = sw(np.array(yy)); s = 1 + .012 * i; lathe(F, 'bone', [(.0135, -.009), (.0205, -.006), (.0180, 0), (.0205, .006), (.0135, .009)], at=c, nu=12)
        hull(F, 'bone', [c + [-.012, .006, 0], c + [-.012, -.007, 0], c + [-.044 * s, -.014, 0], c + [-.015, 0, .007], c + [-.015, 0, -.007]])
        for g in (1, -1): hull(F, 'bone', [c + [.006, .004, g * .012], c + [.006, -.005, g * .012], c + [.012, -.003, g * .031], c + [-.004, 0, g * .013]])
    j = sw(np.array(.90)); t = np.linspace(0, 1, 90); a = lerp(.02, 1.72, t); p = np.stack([j[0] + .02 - .0 + .80 * np.sin(a) * .92, j[1] - .02 + .30 * np.sin(a * 1.15 + .25) - .10 - .44 * t ** 2.4], -1); w = curve([(0, .030), (.10, .050), (.35, .056), (.70, .038), (.92, .014), (1, .0006)], t); sickle(F, p, w, .0135, 1, 'jetblade', 'soul_edge', 'glow_soul', (.10, .93))
    for i in range(7): k = 8 + i * 11; T = nrm(p[k + 1] - p[k - 1]); N = np.array([-T[1], T[0]]); q = np.array([*p[k], 0]); hull(F, 'bone', [q + [*(N * w[k] * .8 + T * .016), 0], q + [*(N * w[k] * .8 - T * .016), 0], q + [*(N * (w[k] + .050 * (1 - i / 9)) - T * .030), 0], q + [*(N * w[k] * .9), .008], q + [*(N * w[k] * .9), -.008]])
    skull(F, j + [.012, .015, 0], rot((0, 1, 0), 0.), .066); skull(F, j + [.012, .015, 0], rot((0, 1, 0), np.pi), .064)
    for g in (1, -1):
        q = np.linspace(0, 1, 24); F.tube('horn', j + np.stack([g * (.045 + .100 * np.sin(q * 2.2)), .060 + .150 * q, .0 * q], -1), .0150 * (1 - q) ** .7 + .0006, F.W(I), sides=9)
    for y0 in (.145, -.16): lathe(F, 'silver_dark', [(.0145, 0), (.0225, .006), (.0195, .016), (.0225, .026), (.0145, .032)], at=sw(np.array(y0)) - [0, .016, 0], nu=22)
    grip(F, -.140, .130, .0178, 'black_leather', 'silver_dark', turn=15, sz=1.); hull(F, 'bone', np.concatenate([ringpts(.016, 0, 6), [[0, -.11, 0], [0, .02, 0]]]), sw(np.array(-.95)))
# ------------------------------------------------------------------ jewels
def neck_ra(F):
    h = hang(); chain(F, 'gold', h, .0165, .0036); bail(F, 'gold', -.012, .018, .0048); c = np.array([0, -.150, 0]); sundisc(F, c, FR, .100, cnt=20)
    horuseye(F, c + [-.010, .004, -.004], .056)
    for g in (1, -1):   # falcon wings hold the disc
        for ly, (L, n, m) in enumerate(((.245, 8, 'gold'), (.175, 7, 'lapis'), (.115, 6, 'turq'))):
            for i in range(n): k = i / (n - 1); a = np.deg2rad(lerp(58, 158, k)); feather(F, m, c + [g * .105, .012 - .030 * k, .012 - .006 * ly], (g * np.sin(a), np.cos(a), 0), (0, 0, -1), L * (1 - .30 * k), .0165, bend=-.28 * g, n=11)
    for q, m in ((.20, 'carnelian'), (.28, 'turq'), (.36, 'lapis'), (.44, 'carnelian'), (.52, 'turq')):
        for g in (1, -1): lathe(F, m, [(.004, -.018), (.013, -.012), (.015, 0), (.013, .012), (.004, .018)], at=h[int((g * q + 1) / 2 * 159)], R=rot((0, 0, 1), -g * .5), nu=16)
def ring_scarab(F):
    band(F, 'gold', lambda a: dprof(.030, .013)); band(F, 'lapis', lambda a: [(p * 1.05 + .001, q * .40) for p, q in dprof(.030, .013)]); c = np.array([0, RR + .040, 0]); Rm = np.eye(3)
    t = np.linspace(-1, 1, 20); loft(F, 'turq', c + np.stack([0 * t, .020 + 0 * t, .066 * t + .012], -1), .056 * (1 - t ** 2) ** .45 + .001, .042 * (1 - t ** 2) ** .45 + .001, (1, 0, 0), nu=22); loft(F, 'lapis', c + np.stack([0 * t, .018 + 0 * t, .026 * t - .058], -1), .044 * (1 - t ** 2) ** .45 + .001, .030 * (1 - t ** 2) ** .45 + .001, (1, 0, 0), nu=20)
    F.tube('gold', c + np.stack([0 * t, .064 * (1 - (t * .9) ** 2) ** .5, .066 * t + .012], -1), .0034, F.W(I), sides=7); a = np.linspace(-1.35, 1.35, 24); F.tube('gold', c + np.stack([.050 * np.sin(a), .022 + .038 * np.cos(a), 0 * a - .030], -1), .0038, F.W(I), sides=7)
    for g in (1, -1):
        for i, (z0, z1, z2) in enumerate(((-.060, -.095, -.120), (.0, -.01, -.03), (.045, .075, .115))): F.tube('gold', c + np.array([[g * .038, .016, z0], [g * .078, .020, z1], [g * .070, .004, z2]]), .0050, F.W(I), sides=7)
        for i in range(5): k = i / 4; an = np.deg2rad(lerp(78, 128, k)); feather(F, 'gold' if i % 2 == 0 else 'lapis', c + [g * .040, .012 - .010 * k, -.008 * i + .020], (g * np.sin(an), np.cos(an) * .9, .0), (0, .3, -1), .120 * (1 - .22 * k), .0135, bend=-.10 * g, n=9)
    gemset(F, 'sunstone', 'gold', c + [0, .030, -.100], rot((1, 0, 0), -1.05), .024, cl=4, n=9)
def ring_raven(F):
    band(F, 'silver', lambda a: dprof(.024, .012)); raven(F, (0, RR + .006, .012), rot((0, 1, 0), -.75), .092, spread=.75); t = np.linspace(-2.5, 2.5, 9)[1:-1]
    q = [(np.array([np.sin(a) * (RR + .0135), -np.cos(a) * (RR + .0135) * 1., -.0215])) for a in np.linspace(-1.9, 1.9, 13)]; runes(F, 'rune_teal', q, [(nrm([-p[1], p[0], 0]), (nrm([p[0], p[1], 0]))) for p in q], .0095, .0013, 3)
    for g in (1, -1): F.tube('silver', np.stack([g * np.array([.055, .085, .098]), np.array([RR - .012, RR + .010, RR - .035]), np.zeros(3) - .004], -1), [.011, .009, .002], F.W(I), sides=8); gemset(F, 'ice', 'silver', (g * .098, RR - .030, -.016), FR, .015, cl=0)
def brace_hermes(F):
    R0 = .165; band(F, 'gold', lambda t: dprof(.050, .012), R0=R0); band(F, 'ivory', lambda a: [(p * 1.06 + .001, q * .55) for p, q in dprof(.050, .012)], R0=R0); a = np.linspace(0, TAU, 220, endpoint=False)
    for z_ in (.046, -.046): F.tube('gold', np.stack([(R0 + .008) * np.sin(a), (R0 + .008) * np.cos(a), z_ + .005 * np.sin(a * 18)], -1), .0055, F.W(I), closed=True, sides=7)
    for g in (1, -1):
        for ly, (L, n, m) in enumerate(((.340, 8, 'gold'), (.245, 7, 'ivory'), (.155, 5, 'gold'))):
            for i in range(n): k = i / (n - 1); an = np.deg2rad(lerp(4, 84, k)); feather(F, m, (g * (.105 + .040 * k), .150 - .085 * k, -.048 - .007 * ly), (g * np.sin(an), np.cos(an), 0), (0, 0, -1), L * (1 - .45 * k), .0205, bend=.20 * g, n=12)
        gemset(F, 'cloudstone', 'gold', (g * .108, .130, -.070), FR, .021, cl=4)
    gemset(F, 'sunstone', 'gold', (0, R0 - .008, -.064), FR, .030, cl=6, n=10)
def ear_soul(F):
    for s in (1, -1):   # a caged soul in a little lantern
        x = s * .13; t = np.linspace(0, 1, 26); F.tube('silver_dark', np.stack([x - s * .026 * np.sin(t * 4.2), .330 + .030 * np.cos(t * 4.2), 0 * t], -1), .0044, F.W(I), sides=7); chain(F, 'silver_dark', np.stack([np.full(8, x), np.linspace(.300, .235, 8), 0 * np.arange(8)], -1), .0105, .0022); c = np.array([x, .110, 0])
        lathe(F, 'silver_dark', [(.001, .125), (.014, .108), (.020, .092), (.052, .078), (.056, .068), (.044, .066)], at=c, nu=8); lathe(F, 'silver_dark', [(.044, -.066), (.056, -.070), (.050, -.082), (.018, -.096), (.001, -.130)], at=c, nu=8)
        for i in range(8): a = i * TAU / 8; u = np.linspace(0, 1, 9); r = .046 + .014 * np.sin(u * np.pi); F.tube('bone', c + np.stack([r * np.cos(a), lerp(-.070, .070, u), r * np.sin(a)], -1), .0040, F.W(I), sides=6)
        skull(F, c + [0, .010, 0], np.eye(3), .036, bone='soulbone');
        for k in (-1, 0, 1): u = np.linspace(0, 1, 12); F.tube('glow_soul', c + np.stack([.014 * k + .006 * np.sin(u * 6 + k), -.022 - .040 * u, 0 * u], -1), .0060 * (1 - u) + .0004, F.W(I), sides=6)
        for dx, l in ((-.030, .06), (0, .10), (.030, .06)): chain(F, 'silver_dark', np.stack([np.full(8, x + dx), np.linspace(.020 - abs(dx), .020 - abs(dx) - l, 8), 0 * np.arange(8)], -1), .0070, .0014); hull(F, 'bone', np.concatenate([ringpts(.0065, 0, 5), [[0, -.040, 0], [0, .010, 0]]]), (x + dx, .012 - abs(dx) - l, 0))
def neck_skull(F):
    h = hang(); chain(F, 'silver_dark', h, .0165, .0036); skull(F, (0, -.135, 0), np.eye(3), .105)
    for g in (1, -1):
        q = np.linspace(0, 1, 34); F.tube('horn', np.stack([g * (.066 + .115 * np.sin(q * 2.35)), -.095 + .190 * q - .02 * np.sin(q * 3), .010 + .02 * q], -1), .0245 * (1 - q) ** .75 * (1 + .07 * np.sin(q * 70)) + .0006, F.W(I), sides=11)
        for k, x in enumerate((.16, .235, .31, .385, .46)): p = h[int((g * x + 1) / 2 * 159)]; hull(F, 'bone', np.concatenate([ringpts(.0085, 0, 6), [[g * .006, -.085 + .010 * k, -.012], [0, .012, 0]]]), p + [0, -.012, -.004])
    c = np.array([0, -.035, -.075]); gemset(F, 'emerald_glow', 'silver_dark', c, face((0, .5, -1)), .024, cl=4, n=8); F.tube('silver_dark', np.stack([np.linspace(-.075, .075, 15), -.045 + .012 * np.cos(np.linspace(-1.5, 1.5, 15)), -.040 - .034 * np.cos(np.linspace(-1.5, 1.5, 15))], -1), .0062, F.W(I), sides=8)
ALLG = ['spear_z', 'shield_z', 'trident', 'khopesh', 'gungnir', 'hammer', 'scythe', 'neck_ra', 'ring_scarab', 'ring_raven', 'brace_hermes', 'ear_soul', 'neck_skull']
for k in ALLG: setattr(items, k, globals()[k])
# ------------------------------------------------------------------ parts of a god's body
def headband(F, o, el0=26, lift=6, off=.022, n=60):
    c0 = np.array([0, o.ey + .004, o.ez + .078]); a = np.linspace(0, TAU, n, endpoint=False); el = np.deg2rad(el0 + lift * np.cos(a)); r_, d = F.sph(c0, np.stack([a] * 5), np.stack([el] * 5), smooth=2.); r_ = np.maximum(r_[2], .082) + off; return a, c0 + d[2] * r_[:, None], d[2]
def head_zeus(F, m, h, o):
    m.tag = 'keep'; a, p, d = headband(F, o, 24, 8, .020)
    with At(F, 'head'):
        F.tube('gold', p, .0036, F.W(I), closed=True, sides=7)
        for i in range(2, 59):   # laurel
            if abs(((i + 30) % 60) - 30) < 3: continue
            g = 1 if i < 30 else -1; T = nrm(np.cross([0, 1, 0], d[i])) * -g; n = d[i] * [1, .2, 1]
            for k in (-1, 1): feather(F, 'gold', p[i] + n * .003 + [0, .004 * k, 0], T * 1. + np.array([0, .75 * k, 0]) + n * .35, n, .040, .0105, bend=0, n=8)
        c = np.array([0, o.ey + .050, o.ez + .150])
        for i in range(11):   # a crown of bolts behind the head
            q = np.deg2rad(lerp(-112, 112, i / 10)); dd = np.array([np.sin(q), np.cos(q), 0]); L = (.165 if i % 2 == 0 else .110) * (1 + .22 * np.cos(q)); pp = zigpath(c + dd * .175, dd, (dd[1], -dd[0], 0), L, 5, .015); jag(F, 'gold', pp, np.array([.012, .017, .015, .011, .0006]), (0, 0, 1), .006); jag(F, 'glow_zeus', pp - [0, 0, .003], np.array([.006, .009, .008, .005, .0004]), (0, 0, 1), .007)
        b = np.linspace(-2.05, 2.05, 80); F.tube('gold', c + np.stack([.172 * np.sin(b), .172 * np.cos(b), 0 * b], -1), .0062 * np.cos(b / 2.05 * np.pi / 2) ** .4 + .0005, F.W(I), sides=9)
    m.tag = ''
def head_ra(F, m, h, o):
    m.tag = 'keep'; a, p, d = headband(F, o, 24, 7, .021)
    with At(F, 'head'):
        F.tube('gold', p, .0062, F.W(I), closed=True, sides=8); F.tube('lapis', p + [0, .010, 0], .0045, F.W(I), closed=True, sides=7); F.tube('gold', p + [0, .019, 0], .0050, F.W(I), closed=True, sides=8)
        for i in range(3, 58, 3): gemset(F, 'carnelian' if i % 2 else 'turq', 'gold', p[i] + d[i] * .005 + [0, .010, 0], face(d[i]), .0062, cl=0)
        q = p[0]; t = np.linspace(0, 1, 24); s = np.stack([.004 * np.sin(t * 8), .072 * t, -.012 - .030 * np.sin(t * 2.6)], -1) + q; scalebody(F, 'gold', s, .0070 + .0050 * np.exp(-((t - .72) / .18) ** 2), 10, 300); ball(F, 'gold', s[-1] + [0, .003, -.008], .0085, 10, 7, (.9, .8, 1.3)); [ball(F, 'glow_sun', s[-1] + [g * .006, .006, -.012], .0024, 6, 5) for g in (1, -1)]
        c = np.array([0, o.ey + .205, o.ez + .135]); sundisc(F, c, FR_, .125, cnt=28); hull(F, 'sunstone', cut('round', 12) * .080 * np.array([1, .35, 1]), c, FR_)
        for g in (1, -1):
            t = np.linspace(0, 1, 40); F.tube('gold', c + np.stack([g * (.035 + .180 * np.sin(t * 1.9)), -.120 + .330 * t ** 1.25, .006 + 0 * t], -1), .0145 * (1 - t) ** .7 + .0008, F.W(I), sides=11)
    m.tag = ''
def head_anubis(F, m, h, o):
    """striped cloth and a jackal resting on the brow; the face stays free"""
    m.tag = 'keep'; c = np.array([0, o.ey + .002, o.ez + .075]); el = lambda v: lerp(-46, 90, v ** .95); ao = lambda e: np.where(e > 36, 0, curve([(-50, 58), (-25, 60), (0, 58), (14, 50), (25, 34), (33, 14), (36, 0)], e)); wd = lambda A: np.rad2deg((A + np.pi) % (2 * np.pi) - np.pi)
    P = F.dome('nemes', c, lambda u, v: ao(el(v)) + u * (360 - 2 * ao(el(v))), lambda u, v: el(v), 57, 44, .018, smooth=4, rmin=.090, shape=lambda u, v, A, E: .030 * np.exp(-((np.abs(wd(A)) - 95) / 38) ** 2) * sst(.55, -.5, E) + .012 * sst(120, 180, np.abs(wd(A))) * sst(.3, -.6, E))
    for i in range(0, 41, 3): F.tube('gold', P[i] * 1. + (P[i] - c) * .012, .0036, F.W('head'), sides=5)
    k = np.nonzero(el(np.linspace(0, 1, 44)) < 35)[0]; F.tube('gold', np.concatenate([P[k, 0], P[k[::-1], -1]]), .0062, F.W('head'), sides=7)
    hy = h.B['head'][1, 3]; zf = chestpt(F, .30, 30, .055)[0][2]
    for g in (1, -1):   # the two falls of cloth on the breast
        t = np.linspace(0, 1, 30); y = lerp(o.ey - .045, o.ey - .345, t); x = g * lerp(.094, .100, t); z = lerp(o.ez + .040, zf, sst(0, .55, t)) ; w = lerp(.034, .043, t); q = np.stack([x, y, z], -1); Wt = np.stack([F.W({'head': a, 'chest': 1 - a}) for a in np.clip(1 - t * 2.2, 0, 1)])
        G = np.stack([q + np.stack([s * w, 0 * w, .012 * s * s * np.ones(30) + .0 * w], -1) for s in np.linspace(-1, 1, 7)], 1); F.grid('nemes', G, np.repeat(Wt[:, None], 7, 1), ref=G + [0, 0, .05]); F.grid('nemes', G + [0, 0, .004], np.repeat(Wt[:, None], 7, 1), ref=G - [0, 0, .05])
        for i in range(1, 30, 2): F.tube('gold', G[i] - [0, 0, .002], .0036, Wt[i], sides=5)
        for s in (0, -1): F.tube('gold', G[:, s], .0036, Wt, sides=5)
    with At(F, 'head'):
        hd = np.array([0, o.ey + .118, o.ez + .020]); t = np.linspace(0, 1, 26); path = hd + np.stack([0 * t, .030 - .010 * t - .050 * t ** 2 + .016 * np.sin(t * 3.14), .115 - .270 * t], -1)
        wj = curve([(0, .010), (.10, .050), (.30, .063), (.46, .052), (.62, .030), (.85, .022), (.96, .017), (1, .002)], t); hj = curve([(0, .008), (.10, .038), (.30, .052), (.46, .046), (.62, .027), (.85, .019), (.96, .015), (1, .002)], t); U = loft(F, 'jet', path, wj, hj, (1, 0, 0), sq=2.3, nu=24)
        ball(F, 'jet', path[-2] + [0, .008, -.002], .0125, 10, 7)
        for g in (1, -1):
            e = path[12] + [g * .040, .022, .002]; ball(F, 'glow_sun', e, .0085, 10, 7, (.7, .75, 1.5)); q = np.linspace(-1, 1, 16); F.tube('gold', e + np.stack([g * .003 - 0 * q, .011 * (1 - q ** 2) - .001, .024 * q], -1), .0026, F.W(I), sides=6); F.tube('gold', e + np.stack([g * .003 + g * .010 * np.clip(q, 0, 1), -.009 * (1 - q ** 2) - .003 * np.clip(q, 0, 1), .028 * q + .006], -1), .0024, F.W(I), sides=6)
            F.tube('gold', np.stack([path[i] + [g * wj[i] * .93, -hj[i] * .30, 0] for i in range(12, 25)]), .0022, F.W(I), sides=5)
            b = hd + [g * .040, .062, .050]; tip = b + [g * .040, .205, .010]; R_ = lambda s, r, z=0.: lerp(b, tip, s) + np.array([g * r * .85, -g * 0, z])
            hull(F, 'jet', [b + [g * .034, 0, .004], b + [-g * .022, -.004, .010], b + [g * .004, 0, .034], R_(.38, .034), R_(.38, -.022), R_(.38, .004, .026), R_(.75, .016), R_(.75, -.010), tip, b + [g * .006, -.004, -.014], R_(.4, .004, -.010)])
            hull(F, 'gold', [b + [g * .018, .014, -.015], b + [-g * .010, .012, -.013], R_(.40, .017, -.012), R_(.40, -.010, -.012), R_(.80, .003, -.004), R_(.4, .003, -.016)])
        for i in range(3): F.tube('gold', path[3 + i * 3] + np.stack([(wj[3 + i * 3] + .003) * np.sin(q_), (hj[3 + i * 3] + .003) * np.cos(q_), 0 * q_], -1) if (q_ := np.linspace(-1.7, 1.7, 24)) is not None else None, .0028, F.W(I), sides=6)
    m.tag = ''
def head_odin(F, m, h, o):
    m.tag = 'keep'; a, p, d = headband(F, o, 22, 7, .021)
    with At(F, 'head'):
        F.tube('silver', p, .0085, F.W(I), closed=True, sides=8); F.tube('silver', p + [0, .020, 0], .0062, F.W(I), closed=True, sides=8); F.tube('raven', p + [0, .010, 0], .0085, F.W(I), closed=True, sides=8)
        q = [p[i] + d[i] * .0095 + [0, .010, 0] for i in range(-10, 11, 2) if i]; runes(F, 'rune_teal', q, [(nrm(np.cross([0, 1, 0], d[i])), (0, 1, 0)) for i in range(-10, 11, 2) if i], .0070, .0012, 9); gemset(F, 'ice', 'silver', p[0] + [0, .012, -.008], face((0, .15, -1)), .017, cl=4, n=9)
        for g in (1, -1):
            e = np.array([g * .106, o.ey + .062, o.ez + .045])
            for ly, (L, n, w) in enumerate(((.36, 8, .025), (.25, 7, .023), (.15, 5, .020))):
                for i in range(n): k = i / (n - 1); an = np.deg2rad(lerp(4, 82, k)); feather(F, ('raven', 'silver', 'raven')[ly], e + [g * .006 * ly, -.016 * ly + .010 * k, .012 * k - .010 * ly], (g * (.18 + .55 * np.sin(an)), np.cos(an), .25 + .95 * np.sin(an)), (g * 1., .10, -.35), L * (1 - .40 * k), w, bend=.22 * g, n=12)
            gemset(F, 'ice', 'silver', e + [g * .016, -.012, -.010], face((g * 1., .1, -.4)), .018, cl=4)
            hull(F, 'silver', [p[(-g * 0 + (3 if g > 0 else 57))] + v for v in ([.010, .02, 0], [-.010, .02, 0], [0, .075, .012], [0, .02, -.007], [0, .02, .007])])
    m.tag = ''
def head_necro(F, m, h, o):
    m.tag = 'keep'; a, p, d = headband(F, o, 25, 8, .020)
    with At(F, 'head'):
        F.tube('bone', p, .0075, F.W(I), closed=True, sides=8)
        for i in range(0, 60, 4):
            n = d[i] * [1, 0, 1]; n = nrm(n); f = np.cos(a[i]); L = .055 + .075 * max(f, 0) ** 2 + .030 * (i % 8 == 0); q = np.linspace(0, 1, 9); F.tube('bone', p[i] + np.array([0, 1., 0]) * (L * q)[:, None] + n * (.030 * np.sin(q * 2.6))[:, None], .0078 * (1 - q) ** .8 + .0005, F.W(I), sides=7)
        skull(F, p[0] + [0, .020, -.012], rot((1, 0, 0), .15), .027)
        for g in (1, -1): horn(F, 'horn', p[7 if g > 0 else 53] + [0, .006, 0], (g * 1., .35, .1), (-g * .25, 1., -.25), .29, .017, 0)
        c = np.array([0, o.ey + .05, o.ez + .160]); b = np.linspace(-2.2, 2.2, 90); F.tube('glow_soul', c + np.stack([.215 * np.sin(b), .215 * np.cos(b), 0 * b], -1), .0040 * np.cos(b / 2.2 * np.pi / 2) ** .5 + .0004, F.W(I), sides=6)
        for i in range(9): q = np.deg2rad(lerp(-115, 115, i / 8)); dd = np.array([np.sin(q), np.cos(q), 0]); hull(F, 'bone', [c + dd * .222 + [dd[1] * .009, -dd[0] * .009, 0], c + dd * .222 - [dd[1] * .009, -dd[0] * .009, 0], c + dd * (.31 if i % 2 == 0 else .275), c + dd * .23 + [0, 0, .008], c + dd * .23 - [0, 0, .008]])
    m.tag = ''
def back_zeus(F, m, h, o):
    with At(F, 'chest'):
        c = F.world('chest', np.array([0, .30, .165]))
        for g in (1, -1):
            for i, (an, L, w) in enumerate(((16, .86, .030), (36, .98, .034), (58, .92, .032), (80, .74, .028), (104, .54, .024))):
                q = np.deg2rad(an); dd = np.array([g * np.sin(q), np.cos(q), .22]); s = c + np.array([g * .055, .02 - .020 * i, .010 * i]); p = zigpath(s, dd, (g * np.cos(q), -np.sin(q), 0), L, 7, .050, grow=.10 * g * 0); k = np.array([.35, .85, 1., .85, .70, .45, .02]) * w; jag(F, 'gold', p, k, (0, .05, 1), .010); jag(F, 'glow_zeus', p, k * .60, (0, .05, 1), .015)
        items.lathe(F, 'gold', [(.074, -.016), (.078, 0), (.066, .012), (.044, .018), (.001, .020)], at=c, R=face((0, 0, 1)), nu=30)
def back_raven(F, m, h, o, s=1.):
    with At(F, 'chest'):
        c = F.world('chest', np.array([0, .335, .150]))
        for g in (1, -1):
            t = np.linspace(0, 1, 30); arm = c + np.stack([g * (.05 + .52 * t), .02 + .34 * np.sin(t * 2.0) , .06 + .10 * t], -1) * [s, s, 1]; F.tube('raven', arm, .032 * (1 - .6 * t), F.W(I), sides=9)
            for ly, (n, L0, L1, w, mt) in enumerate(((13, .55, .98, .046, 'raven'), (12, .38, .62, .044, 'raven'), (11, .22, .34, .040, 'silver'))):
                for i in range(n):
                    k = i / (n - 1); j = int(lerp(2, 29, k)); an = np.deg2rad(lerp(172, 52, k ** 1.25)); feather(F, mt, arm[j] + [0, .006, -.012 * ly], (g * np.sin(an), np.cos(an), .10 - .10 * k), (g * .05, .1, -1), s * lerp(L0, L1, np.sin(k * 2.2) ** .9), s * w, bend=-.12 * g, n=13)
def back_isis(F, m, h, o):
    with At(F, 'chest'):
        c = F.world('chest', np.array([0, .300, .150]))
        for g in (1, -1):
            t = np.linspace(0, 1, 30); arm = c + np.stack([g * (.05 + .46 * t), .03 + .24 * np.sin(t * 2.3), .05 + .08 * t], -1); F.tube('gold', arm, .026 * (1 - .5 * t), F.W(I), sides=9)
            for ly, (n, L0, L1, w, mt) in enumerate(((14, .50, .90, .036, 'gold'), (13, .36, .64, .035, 'lapis'), (12, .24, .44, .033, 'turq'), (11, .13, .26, .030, 'gold'))):
                for i in range(n): k = i / (n - 1); j = int(lerp(2, 29, k)); an = np.deg2rad(lerp(168, 66, k)); feather(F, 'carnelian' if ly == 2 and i % 3 == 1 else mt, arm[j] + [0, .004, -.010 * ly], (g * np.sin(an), np.cos(an), .06), (g * .05, .1, -1), lerp(L0, L1, k ** .8), w, bend=.04 * g, n=12)
def back_bone(F, m, h, o):
    with At(F, 'chest'):
        c = F.world('chest', np.array([0, .32, .150]))
        for g in (1, -1):
            V = lambda x, y, z=0.: c + np.array([g * x, y, z]); el, wr = V(.30, .30, .10), V(.50, .56, .14); B = lambda a, b, r: F.tube('bone', np.stack([lerp(a, b, q) + np.array([0, .010 * np.sin(q * 3.14), 0]) for q in np.linspace(0, 1, 9)]), r * (1 + .55 * np.abs(np.linspace(-1, 1, 9)) ** 4), F.W(I), sides=8)
            B(V(.04, 0), el, .017); B(el, wr, .014); hull(F, 'bone', np.array([[0, 0, .012], [0, 0, -.012], [.012, 0, 0], [-.012, 0, 0], [g * .02, .13, 0]]) + wr)
            tips = [V(1.02, .62, .12), V(1.06, .18, .10), V(.86, -.26, .08), V(.52, -.46, .06), V(.16, -.40, .05)]; fg = []
            for i, tp in enumerate(tips):
                q = np.linspace(0, 1, 24); st = wr if i < 4 else V(.05, -.02, 0); mid = lerp(st, tp, .5) + nrm(np.cross(tp - st, [0, 0, 1.])) * (-g) * .10 * (1 if i < 4 else .3); p = np.stack([(1 - u) ** 2 * st + 2 * u * (1 - u) * mid + u * u * tp for u in q]); fg.append(p); F.tube('bone', p, (.0115 - .0075 * q) * (1 + .35 * (np.abs((q * 3) % 1 - .5) > .42)), F.W(I), sides=7)
            for i in range(4):
                u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(.10, 1, 20)); L = .97 - .30 * np.sin(np.pi * u) - .05 * np.sin(u * 40) ** 2; vv = v * L; ix = vv * 23; f = lambda P_: np.stack([np.interp(ix, np.arange(24), P_[:, k_]) for k_ in range(3)], -1); G = f(fg[i]) * (1 - u)[..., None] + f(fg[i + 1]) * u[..., None] + np.array([0, 0, 1.]) * (.05 * np.sin(np.pi * u) * v)[..., None]
                F.grid('shroud', G, F.W(I), ref=G + [0, 0, .3]); F.grid('shroud', G + [0, 0, .003], F.W(I), ref=G - [0, 0, .3])
                F.tube('glow_soul', G[-1], .0022, F.W(I), sides=5)
def arms_hermes(F, m, h, o, wide=0., big=1., legs=True):
    for s, g in both(h):
        for bn, y, L, z0 in (('fa_' + s, -.085, .30, .02), ('sn_' + s, -.335, .24, .03))[:2 if legs else 1]:
            B = h.B[bn]; r = F.radius(bn, [bn], np.full((5, 5), g * np.pi / 2), np.full((5, 5), y), smooth=1)[2, 2]
            with At(F, bn):
                a = np.linspace(0, TAU, 40, endpoint=False); rr = F.radius(bn, [bn], np.stack([a] * 5), np.full((5, 40), y), smooth=2)[2] + (.034 if bn[0] == 'f' else .030) + wide; L = L * big
                for dy in (-.022, .022): F.tube('gold', F.world(bn, np.stack([np.sin(a) * rr, y + dy + 0 * a, -np.cos(a) * rr], -1)), .0065, F.W(I), closed=True, sides=8)
                F.grid('ivory', np.stack([F.world(bn, np.stack([np.sin(a) * (rr + .001), y + dy + 0 * a, -np.cos(a) * (rr + .001)], -1)) for dy in (-.022, .022)]), F.W(I), closed=True)
                c = F.world(bn, np.array([g * (r + .040 + wide), y, z0]) if bn[0] != 'f' else np.array([0, y, -F.radius(bn, [bn], np.zeros((5, 5)), np.full((5, 5), y), smooth=1)[2, 2] - .040 - wide])); X = B[:3, :3] @ np.array([g, 0, 0]); Y = B[:3, :3] @ np.array([0, 1., 0]); Z = B[:3, :3] @ np.array([0, 0, 1.])
                if bn[0] == 'f': X, Z = -Z, X * .35
                for ly, (Lk, n, mt) in enumerate(((1., 7, 'gold'), (.70, 6, 'ivory'), (.45, 4, 'gold'))):
                    for i in range(n): k = i / (n - 1); an = np.deg2rad(lerp(10, 100, k)); feather(F, mt, c + X * .008 * ly, (X * .42 + Y * np.cos(an) + Z * np.sin(an) * 1.1) if not wide else (X * (.25 + .9 * np.sin(an)) + Y * np.cos(an) + Z * .25), (X * 1. - Y * .1) if not wide else (-Z + X * .1), L * Lk * (1 - .40 * k), .0200, bend=.18 * g, n=11)
                gemset(F, 'cloudstone', 'gold', c + X * .022, face(X), .016, cl=4)
def shoulder_skull(F, m, h, o):
    for s, g in both(h):
        c = h.B['ua_' + s][:3, 3] + [g * .035, .072, -.004]
        with At(F, F.W({'ua_' + s: .4, 'chest': .6})):
            skull(F, c, rot((0, 1, 0), -g * .62) @ rot((1, 0, 0), .10), .092, jaw=False)
            for i in range(4): k = i / 3; an = np.deg2rad(lerp(10, 82, k)); q = np.linspace(0, 1, 16); dd = np.array([g * np.sin(an), np.cos(an), .25 + .3 * k]); F.tube('bone', c + [g * .020, .02, .045] + nrm(dd) * ((.215 - .055 * k) * q)[:, None] + np.array([0, .055, 0]) * (q ** 2)[:, None], .0135 * (1 - q) ** .7 + .0006, F.W(I), sides=8)
def souls(F, m, h, o):
    with At(F, 'chest'):
        c = F.world('chest', np.array([0, .30, 0]))
        for i, (x, y, z, s) in enumerate(((.40, .40, .02, .046), (-.44, .30, -.06, .040), (.50, -.06, -.10, .034), (-.36, -.22, -.18, .030))): soul(F, c + [x, y, z], s, (.25 * np.sign(x), -.9, .45), i)
# ------------------------------------------------------------------ whole bodies
def tank_g(F, m, h, o, head=head_zeus, back=back_zeus):
    """Zeus: white and gold plate, a cloak over one shoulder, bolts for wings"""
    m.drop('arms_item', 'plume', 'neckguard', 'fan', 'helm', 'brow', 'plackart'); wear(F, m, 'spear_z', 'weapon'); wear(F, m, 'shield_z', 'shield', .045); handle(F)
    c, n = chestpt(F, .245, 0, .030)
    with At(F, 'chest'):
        eagle(F, c + [0, .006, .010], .098, (0, 0, -1)); gemset(F, 'sunstone', 'gold', chestpt(F, .345, 0, .030)[0], face((0, .3, -1)), .022, cl=6, n=9)
        for sg in (1, -1):   # muscles drawn in gold wire
            for y0, y1, a0, a1 in ((.150, .150, 6, 46), (.100, .100, 6, 40), (.052, .052, 6, 34)):
                t = np.linspace(0, 1, 22); F.tube('gold', np.array([chestpt(F, lerp(y0, y1, q) - .020 * np.sin(q * 3.14), sg * lerp(a0, a1, q), .0215)[0] for q in t]), .0026, F.W(I), sides=6)
    # white leather strips under the plates
    for k_ in range(18):
        a = 10 + k_ * 20.; sr = np.sin(np.deg2rad(a)); wt = {'pelvis': .42, ('th_r' if sr > 0 else 'th_l'): .58} if abs(sr) > .3 else {'pelvis': .5, 'th_r': .25, 'th_l': .25}
        F.plate('strip', 'pelvis', ['pelvis', 'th_r', 'th_l'], lambda u, v: a + (2 * u - 1) * 8.6, lambda u, v: lerp(-.275, .0, v) - .014 * (1 - np.abs(2 * u - 1)) * (v < .1), nu=5, nv=9, off=.040 + .004 * (k_ % 2), smooth=3, stiff=7, rim=('gold', .0030), rows=(1, 0, 1, 1), W=wt, shape=lambda u, v, A, Y: .030 * (1 - v) ** 1.2)
    # the cloak runs from the left shoulder across the breast
    t = np.linspace(0, 1, 46); Y = lerp(.400, .015, t); A = np.deg2rad(lerp(-40, 74, t)); r = F.radius('chest', ['chest', 'pelvis'], np.stack([A] * 5), np.stack([Y] * 5), smooth=2)[2] + .062; d = np.stack([np.sin(A), 0 * A, -np.cos(A)], -1); ctr = F.world('chest', d * r[:, None] + np.stack([0 * Y, Y, 0 * Y], -1)); T = np.gradient(ctr, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); S_ = np.cross(d, T); u = np.linspace(-1, 1, 19); wd_ = lerp(.050, .074, t)
    G = ctr[:, None] + S_[:, None] * (u[None, :, None] * wd_[:, None, None]) + d[:, None] * (.010 * np.sin(u * 15 + 1)[None] * (.6 + .4 * np.sin(t * 5)[:, None]) - .020 * np.abs(u)[None] ** 3)[..., None]; F.grid('toga', G, F.W('chest'), ref=G - d[:, None] * .1)
    for s in (0, -1): F.tube('gold', G[:, s], .0036, F.W('chest'), sides=6)
    gm = ctr[3] + d[3] * .022
    with At(F, 'chest'): sundisc(F, gm, face(d[3]), .030, 'glow_zeus', 12)
    for s, sg in both(h):   # eagle wings folded over the shoulders
        cc = h.B['ua_' + s][:3, 3] + [sg * .050, .070, 0]
        with At(F, F.W({'ua_' + s: .5, 'chest': .5})):
            for ly, (L, nn, w, mt) in enumerate(((.27, 7, .029, 'gold'), (.19, 6, .027, 'ivory'), (.12, 5, .024, 'gold'))):
                for i in range(nn): k = i / (nn - 1); a = np.deg2rad(lerp(48, -38, k)); feather(F, mt, cc + [sg * .012 * ly, -.006 * ly, lerp(-.055, .060, k)], (sg * np.cos(a), np.sin(a), lerp(-.35, .5, k)), (sg * .30, 1., -.35), L * (1 - .22 * k), w, bend=-.14 * sg, n=12)
            jag(F, 'glow_zeus', zigpath(cc + [sg * .02, .040, -.075], (sg * .9, .10, -.05), (0, 1, 0), .15, 5, .016), [.006, .009, .008, .006, .0004], (0, .3, -1), .006)
    for s, sg in both(h):
        kc = h.B['sn_' + s][:3, 3] + np.array([0, .004, -.098])
        with At(F, F.W({'sn_' + s: .55, 'th_' + s: .45})): gemset(F, 'sunstone', 'gold', kc, face((0, .1, -1)), .016, cl=0); [feather(F, 'gold', kc + [0, .012, .012], (q * .6, 1, .25), (0, 0, -1), .080 if q == 0 else .062, .015, bend=-.15 * q, n=9) for q in (-1, 0, 1)]
    head(F, m, h, o); back(F, m, h, o)
    m.flags = [['chest', [0, .375, .165, -7], .40, 1.00, 1.18, [.17, .012, .085], [.95, .66, .26], .055, .0]]
def swift_g(F, m, h, o, head=head_anubis, back=back_isis):
    """Anubis: black, gold and the blue of the Nile"""
    m.drop('arms_item', 'strap', 'mask', 'hood', 'fringe', 'shoulder'); wear(F, m, 'khopesh', 'weapon'); wear(F, m, 'khopesh', 'hd_l'); wd = lambda A: np.rad2deg((A + np.pi) % (2 * np.pi) - np.pi)
    mats_ = ('gold', 'turq', 'gold', 'carnelian', 'lapis', 'gold', 'turq')
    for i, mt in enumerate(mats_):   # the broad collar
        y1 = .452 - .021 * i; F.plate(mt, 'chest', ['chest', 'head'], lambda u, v: u * 360, lambda u, v: lerp(y1 - .023, y1, v) - .0125 * i * np.cos(np.deg2rad(u * 360)) * .55 - .010 * np.abs(np.sin(np.deg2rad(u * 360))) * i * .35, nu=88, nv=4, off=.018 + .0035 * i, closed=True, smooth=3.5, stiff=5, cz=.008, W={'chest': 1.}, rim=('gold', .0026), rows=(1, 0, 0, 0), shape=lambda u, v, A, Y: .010 * (1 - v) + .0035 * np.abs(np.sin(A * 22)) * (mt != 'gold'))
    c, n = chestpt(F, .215, 0, .050)
    with At(F, 'chest'):
        t = np.linspace(-1, 1, 20); loft(F, 'lapis', c + np.stack([0 * t, .040 * t, -.006 + 0 * t], -1), .031 * (1 - t ** 2) ** .45 + .001, .022 * (1 - t ** 2) ** .45 + .001, (1, 0, 0), nu=20); F.tube('gold', c + np.stack([0 * t, .040 * t, -.030 * (1 - t ** 2) ** .5 - .002], -1), .0024, F.W(I), sides=6); hull(F, 'sunstone', cut('round', 9) * .019, c + [0, .060, -.006], FR_); F.tube('gold', c + [0, .060, -.004] + np.stack([.021 * np.cos(np.linspace(0, TAU, 24, endpoint=False)), .021 * np.sin(np.linspace(0, TAU, 24, endpoint=False)), 0 * np.linspace(0, 1, 24)], -1), .0036, F.W(I), closed=True, sides=7)
        for sg in (1, -1):
            for ly, (L, nn, mt) in enumerate(((.150, 7, 'gold'), (.105, 6, 'lapis'), (.065, 5, 'turq'))):
                for i in range(nn): k = i / (nn - 1); a = np.deg2rad(lerp(48, 122, k)); feather(F, mt, c + [sg * .026, .006 - .018 * k, .004 - .004 * ly], (sg * np.sin(a), np.cos(a), .52), (0, .1, -1), L * (1 - .22 * k), .0125, bend=-.22 * sg, n=10)
    for s, sg in both(h):   # armlets and shoulder scales
        for i in range(3): F.plate('gold' if i % 2 == 0 else 'lapis', 'ua_' + s, ['ua_' + s, 'chest'], lambda u, v: sg * -90 * (-1 if s == 'l' and False else 1) + (2 * u - 1) * (104 - 8 * i) if s == 'r' else 90 + (2 * u - 1) * (104 - 8 * i), lambda u, v: lerp(-.050 - .038 * i, .070 - .070 * i if i == 0 else .004 - .038 * i, v) - .014 * (1 - np.abs(2 * u - 1)) * (v < .1), nu=25, nv=9 if i == 0 else 5, off=0, rad=lambda u, v, A, Y: (np.sqrt(np.clip(1 - np.clip((Y + .050) / .124, 0, 1) ** 2.3, 0, 1)) * .064 + .004 if i == 0 else .064 - .004 * i + 0 * u) + .010, rim=('gold', .0030), rows=(1, 0, .8, .8), W={'ua_' + s: .6 + .2 * i, 'chest': .4 - .2 * i}, shape=lambda u, v, A, Y: .007 * (1 - v) ** 2)
        with At(F, F.W({'ua_' + s: .6, 'chest': .4})): sundisc(F, h.B['ua_' + s][:3, 3] + [sg * .066, .022, -.040], face((sg * .75, .25, -.75)), .026, 'glow_sun', 12)
        for bn, y0, y1, a0 in (('fa_' + s, -.225, -.075, 180), ('sn_' + s, -.36, -.13, 0)):
            t = np.linspace(0, 1, 7); q = [F.world(bn, np.array([0, y, 0]) + np.array([np.sin(np.deg2rad(a0)), 0, -np.cos(np.deg2rad(a0))]) * (F.radius(bn, [bn], np.full((5, 5), np.deg2rad(a0)), np.full((5, 5), y), smooth=1)[2, 2] + .019)) for y in lerp(y0, y1, t)]
            with At(F, bn): dn = h.B[bn][:3, :3] @ np.array([np.sin(np.deg2rad(a0)), 0, -np.cos(np.deg2rad(a0))]); [gemset(F, ('turq', 'carnelian')[i % 2], 'gold', p, face(dn), .0095, cl=0) for i, p in enumerate(q)]
    head(F, m, h, o); back(F, m, h, o)
    m.flags = [['pelvis', [0, .025, -.165, 4], .14, .19, .64, [.030, .075, .23], [.95, .66, .26], .02, .0], ['pelvis', [0, .02, .135, -6], .24, .40, .70, [.030, .075, .23], [.95, .66, .26], .04, .0]]
def great_g(F, m, h, o, head=head_odin, back=back_raven):
    """Odin: grey steel, wolf fur, ravens and cold runes"""
    m.drop('arms_item', 'wheel'); wear(F, m, 'gungnir', 'weapon')
    for k in ('steel', 'steel2', 'bronze'):
        for p in [q for q in m.parts.get(k, []) if q[6] == 'shoulder']: m.parts[k].append([p[0] * [-1, 1, 1], p[1] * [-1, 1, 1], p[2], p[3].copy(), F.swap(p[4]), p[5][:, ::-1], 'shoulder'])
    c, n = chestpt(F, .255, 0, .045)
    with At(F, 'chest'):
        items.lathe(F, 'steel2', [(.084, -.020), (.088, -.004), (.078, .010), (.058, .014), (.050, .004)], at=c - n * .004, R=face(n), nu=40); gemset(F, 'ice', 'silver', c + n * .010, face(n), .036, cl=8, n=10, ph=.39); a = np.arange(10) * TAU / 10
        runes(F, 'rune_teal', [c + n * .014 + np.array([np.sin(q), np.cos(q), 0]) * .066 for q in a], [((np.cos(q), -np.sin(q), 0), (np.sin(q), np.cos(q), 0)) for q in a], .0105, .0017, 12)
        for sg in (1, -1):
            t = np.linspace(0, 1, 120); Y = lerp(.03, .36, t)
            for k in (0, 1): F.tube('silver', np.array([chestpt(F, y, sg * (33 + 5.5 * np.sin(y * 62 + k * np.pi)), .0205 + .003 * np.cos(y * 62 + k * np.pi))[0] for y in Y[::2]]), .0036, F.W(I), sides=6)
    c2 = h.B['ua_l'][:3, 3] + [-.075, .098, .0]
    with At(F, F.W({'ua_l': .45, 'chest': .55})): raven(F, c2, rot((0, 1, 0), .45), .125)
    for s, sg in both(h):
        with At(F, 'fa_' + s):
            q = [F.world('fa_' + s, np.array([0, y, F.radius('fa_' + s, ['fa_' + s], np.full((5, 5), np.pi), np.full((5, 5), y), smooth=1)[2, 2] + .020])) for y in np.linspace(-.215, -.085, 5)]; B = h.B['fa_' + s][:3, :3]; runes(F, 'rune_teal', q, [(B @ np.array([1., 0, 0]), B @ np.array([0, 1., 0]))] * 5, .0125, .0018, 20)
    head(F, m, h, o); back(F, m, h, o)
    m.flags = [['pelvis', [0, .03, -.225, 5], .18, .21, .60, [.030, .042, .070], [.60, .72, .82], .03, .1]]
def mage_g(F, m, h, o, head=head_necro, back=back_bone, sh=shoulder_skull, extra=souls):
    """the raiser of the dead"""
    m.drop('arms_item', 'circlet', 'book', 'clasp'); m.recolor('gold', 'darktrim'); m.recolor('goldwork', 'darktrim'); wear(F, m, 'scythe', 'weapon')
    with At(F, 'chest'):   # a cage of ribs worn outside
        st = np.array([chestpt(F, y, 0, .060)[0] for y in np.linspace(.03, .345, 14)])
        for i, p in enumerate(st): lathe(F, 'bone', [(.010, -.013), (.017, -.008), (.014, 0), (.017, .008), (.010, .013)], at=p, nu=10)
        for sg in (1, -1):
            for i in range(6):
                y = .330 - .050 * i; t = np.linspace(0, 1, 26); A = lerp(3, 100 - 5 * i, t); p = np.array([chestpt(F, y + .030 * np.sin(q * 1.6) - .065 * q ** 2, sg * a_, .062 - .010 * q)[0] for q, a_ in zip(t, A)]); p = gaussian_filter1d(p, 1.5, axis=0, mode='nearest'); F.tube('bone', p, .0098 * (1 - .55 * t), F.W(I), sides=8)
        cc, n = chestpt(F, .215, 0, .068); gemset(F, 'emerald_glow', 'silver_dark', cc + n * .006, face(n), .030, cl=6, n=9)
    sh(F, m, h, o)
    B = h.B['pelvis'][:3, 3]
    with At(F, 'pelvis'):
        r = F.radius('pelvis', ['pelvis', 'chest'], np.zeros((5, 5)), np.full((5, 5), .10), smooth=1)[2, 2]; skull(F, F.world('pelvis', np.array([0, .100, -r - .055])), np.eye(3), .040, jaw=False)
    head(F, m, h, o); back(F, m, h, o)
    if extra: extra(F, m, h, o)
def mage_x(F, m, h, o):
    """four gods at once: the scythe gives the body, the necklace the crown, the ring the wings, the bracelet the arms"""
    mage_g(F, m, h, o, head=head_ra, back=lambda *a: back_raven(*a, s=.92), extra=lambda *a: arms_hermes(*a, wide=.038, big=1.75, legs=False))
for k in ('tank_g', 'swift_g', 'great_g', 'mage_g', 'mage_x'): setattr(sets, k, globals()[k])
def ravenfly(F): 
    raven(F, (0, 0, 0), np.eye(3), .16)
    for g in (1, -1):
        for ly, (n, L, mt) in enumerate(((11, .46, 'raven'), (9, .27, 'raven'))):
            for i in range(n): k = i / (n - 1); an = np.deg2rad(lerp(78, 168, k)); feather(F, mt, (g * (.05 + .20 * (1 - k)), .11 + .10 * (1 - k) + .012 * ly, -.03 + .03 * k), (g * np.sin(an), .28 * np.sin(an), -np.cos(an) * .9), (0, 1, 0), L * (1 - .25 * k), .030, bend=.12 * g, n=10)
        F.tube('raven', np.array([[g * .03, .10, -.03], [g * .15, .17, -.05], [g * .27, .22, -.03]]), [.022, .018, .010], F.W(I), sides=7)
def souling(F): soul(F, (0, 0, 0), .16, (0, .35, 1.), 1)
def skeleton():
    """what the raiser raises"""
    import human, skin, others, persona
    h = human.make(persona.mixr('male', {'caucasian': 1.}, .2, -.2), curl=((.0145,), .30)); o = skin.paint(h, 'skel'); m = Model(h); F = Forge(m); J = lambda b: h.B[b][:3, 3]
    def B(bn, a, b, r, e=.8):
        q = np.linspace(0, 1, 15)[:, None]; a, b = np.array(a), np.array(b)
        with At(F, bn): F.tube('bone', a + (b - a) * q, r * (1 + e * np.abs(2 * q[:, 0] - 1) ** 5 - .15 * np.sin(q[:, 0] * 3.14)), F.W(I), sides=9)
    for s, g in both(h):
        wr = h.P['hand_' + s]; el = J('fa_' + s); kn, an = J('sn_' + s), J('ft_' + s); sh = J('ua_' + s); B('ua_' + s, sh, el, .0175); d = nrm(np.cross(wr - el, [0, 0, 1.])) * .011
        B('fa_' + s, el + d, wr + d, .0105); B('fa_' + s, el - d, wr - d, .0105); B('th_' + s, J('th_' + s), kn, .0230); B('sn_' + s, kn + [0, 0, -.012], an, .0185); B('sn_' + s, kn + [g * .026, -.02, .010], an + [g * .020, 0, .008], .0085); B('chest', sh, F.world('chest', np.array([g * .02, .40, -.10])), .0100)
        with At(F, 'sn_' + s): ball(F, 'bone', kn + [0, .005, -.040], .026, 12, 8, (1, 1.1, .6))
        with At(F, 'chest'): hull(F, 'bone', [sh + [-g * .02, .02, .05], sh + [-g * .10, .0, .075], sh + [-g * .055, -.16, .080], sh + [-g * .02, .0, .062], sh + [-g * .09, .01, .088]])
        for i in range(5): B('ft_' + s, an + [(i - 2) * .010, -.035, .0], [an[0] + (i - 2) * .018 + g * .008, .012, an[2] - .150 + .012 * abs(i - 1)], .0072)
        B('ft_' + s, an, an + [0, -.055, .045], .017)
        for f in ('thumb', 'index', 'middle', 'ring', 'pinky'):
            p = [h.fj['%s_0%d_%s' % (f, i, s)][0] for i in (1, 2, 3)]; p.append(p[2] + (p[2] - p[1]) * .9); B('hd_' + s, wr + (p[0] - wr) * .15, p[0], .0062)
            for i in range(3): B('hd_' + s, p[i], p[i + 1], .0062 - .0008 * i)
    c = J('pelvis')
    for i in range(17):
        k = i / 16; a = lerp(c + [0, .02, .055], np.array([0, h.B['head'][1, 3] + .02, h.B['head'][2, 3] + .03]), k); bn = 'pelvis' if k < .22 else ('chest' if k < .92 else 'head')
        with At(F, bn): lathe(F, 'bone', [(.014, -.014), (.026, -.008), (.022, 0), (.026, .008), (.014, .014)], at=a, nu=12); hull(F, 'bone', [a + [.006, 0, .02], a + [-.006, 0, .02], a + [0, -.018, .062], a + [0, .010, .02]])
    with At(F, 'chest'):
        for g in (1, -1):
            for i in range(9):
                y = .375 - .034 * i; W_ = .150 * np.sin(np.clip((i + 2.2) / 11, 0, 1) * np.pi) ** .55; D = .115; t = np.linspace(0, 1, 26); a = np.pi * (1 - t * (1. if i < 7 else .70)); F.tube('bone', F.world('chest', np.stack([g * W_ * np.sin(a), y - .070 * np.sin(t * 1.6) + 0 * t, -np.cos(a) * -1 * -D * (1.0) + .0 * t], -1)), .0082, F.W(I), sides=7)
        for i in range(8): ball(F, 'bone', F.world('chest', np.array([0, .33 - .030 * i, -.116])), .015, 10, 7, (1.1, 1.2, .6))
    with At(F, 'pelvis'):
        for g in (1, -1): t = np.linspace(0, 1, 20); F.tube('bone', c + np.stack([g * (.03 + .115 * np.sin(t * 2.6)), .085 - .19 * t, .060 - .13 * np.sin(t * 2.2)], -1), .021 * (1 - .4 * t), F.W(I), sides=9, flat=.6)
    with At(F, 'head'): skull(F, np.array([0, o.ey - .010, o.ez + .068]), np.eye(3), .098)
    wear(F, m, 'sword_c', 'weapon'); m.flags = [['pelvis', [0, .03, -.10, 4], .16, .20, .46, [.05, .055, .045], [.08, .09, .07], .03, .8], ['chest', [0, .33, .12, -8], .28, .42, .80, [.030, .045, .040], [.06, .08, .07], .06, .9]]
    m.bake(rays=24); m.save('bin/skel.bin', {'sh': h.sh, 'fa': h.fa_len, 'blade': .86, 'scale': 1.0})
if __name__ == '__main__':
    import traceback, persona
    for n in sys.argv[1:]:
        try:
            if n == 'skeleton': skeleton()
            elif ':' in n: p, c, t = n.split(':'); persona.dress(p, c, t, hat=(c == 'swift'))
            else: m, F = new(); globals()[n](F); m.bake(rays=28, dist=.05 if not n.startswith('shield') else .10, skip=()); m.save('bin/item_%s.bin' % n, {'sh': .2, 'fa': .3})
            print('ok', n)
        except Exception: print('FAIL', n); traceback.print_exc(limit=-4)
