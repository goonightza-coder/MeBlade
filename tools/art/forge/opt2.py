"""0.6: outfits, persons, crowns, wings and held things for the phone. Reads bin/, writes mid/."""
import sys, glob, os, json, struct, numpy as np
import opt
from opt import *
PEOPLE = ['aria', 'a2', 'lyra', 'a3', 'a4', 'kael', 'b2', 'b3', 'dorn', 'b4']
GPAL = {'zeus': 'tank_g', 'sea': 'tank_s', 'anubis': 'swift_g', 'odin': 'great_g', 'storm': 'great_t', 'necro': 'mage_g'}
XPAL = {'crown_zeus': 'tank_g', 'crown_ra': 'swift_g', 'crown_anubis': 'swift_g', 'crown_odin': 'great_g', 'crown_skull': 'mage_g', 'crown_sea': 'tank_s', 'crown_storm': 'great_t', 'back_zeus': 'tank_g', 'back_isis': 'swift_g', 'back_raven': 'great_g', 'back_bone': 'mage_g', 'back_sea': 'tank_s', 'back_storm': 'great_t', 'arms_hermes': 'tank_g', 'souls_necro': 'mage_g'}
SKIN = [LAY['skin'], 24., [1, 1, 1, -1., .2, .15, .12, .5, 1, 1, 1, 0., 0, 0, 0, 0, 0, 0, 0, 0., .30, .6, .08, 0., LAY['skin'], 0., 0., 0.]]
CAP = [LAY['leather'], 9., [1, 1, 1, -2., .02, .016, .012, .85, 1, 1, 1, 0., 0, 0, 0, 0, 0, 0, 0, 0., .5, .75, .4, 0., LAY['leather'], 0., 0., 0.]]
LASH = [LAY['leather'], 9., [  .005, .003, .003, 0., .004, .003, .003, 1., .006, .004, .004, 0., 0, 0, 0, 0, 0, 0, 0, 0., .1, .2, .1, 0., LAY['leather'], 0., 0., 0.]]
def near(L, r):
    """rows that nobody could tell apart are one row: the table holds 250"""
    r = [round(float(x), 5) for x in r]
    if r in L: return L.index(r)
    if L is ROW and r[3] >= 0:
        a = np.array(r)
        for i, q in enumerate(L):
            q = np.array(q)
            if q[24] == a[24] and q[3] >= 0 and (np.abs(q[16:20] - a[16:20]) < .02).all() and (np.abs(q[:3] - a[:3]) < .012 + .06 * a[:3]).all() and (np.abs(q[4:7] - a[4:7]) < .04).all() and np.abs(q[3] - a[3]) < .11 and np.abs(q[7] - a[7]) < .05 and (np.abs(q[8:12] - a[8:12]) < .14).all() and (np.abs(q[12:16] - a[12:16]) < .02).all() and np.abs(q[20] - a[20]) < .3: return i
    L.append(r); assert len(L) <= 250, len(L); return L.index(r)
opt.idx = near; idx = near
who = None; old = opt.resolve
def resolve(n, k):
    if n.replace('i:', '') in ('fur_red', 'fur_white'): l, sc, r = stuff_row(PAL['item'][n.replace('i:', '')]); return 'stuff', sc, idx(ROW, r)
    if n == 'body' and (k not in FOES): return 'stuff', SKIN[1], idx(ROW, SKIN[2])
    if who is not None:
        if n == 'cap': return 'stuff', CAP[1], idx(ROW, CAP[2])
        if n in ('hair', 'hair_solid'): return 'hair', 1., idx(HAIR, [0, 0, 0, 2., 0, 0, 0, 0])
        if n == 'lash': return 'stuff', LASH[1], idx(ROW, LASH[2])
        if n == 'eye': return 'small', 1., idx(SMALL, [0, 0, 0, -1., 0, 1, 0, 0])
        if n == 'head': return 'head', 1., 4 + PEOPLE.index(who)
    bs = k.split('_')[0]
    if not n.startswith('i:') and n not in GEM and n not in ('head', 'eye') and not (PAL.get(k, {}).get(n) or PAL.get(bs, {}).get(n) or PAL.get(BASE_.get(bs, ''), {}).get(n) or PAL['all'].get(n)): k = 'item'
    return old(n, k)
opt.resolve = resolve
CAPS = {}
TOPN = {'aria': 18000, 'a3': 20000, 'b3': 18000, 'a2': 15000}
def two(G):
    """the face keeps its own share, or the hair eats everything; at first no strand is dropped, only straightened"""
    a, e, c = finish({g: q for g, q in G.items() if g != 'hair'}, (6000, 3000, 1400, 550))
    h = G['hair']; lo, hi = 2e-5, .05; beard = None
    if False: # the beard sits on the face, where nothing may be clumsy
        eye = G['small']['P'].mean(0); q = h['P'][h['T']].mean(1); sg = np.sign(eye[2] - G['head']['P'][:, 2].mean()); b_ = (q[:, 1] < eye[1] - .012) & (q[:, 2] * sg > eye[2] * sg - .075)
        beard = opt.simp(h, h['T'][b_], .0009, prune=False)[0]; print('   beard', b_.sum(), len(beard)); h = dict(h); h['T'] = h['T'][~b_]
    for _ in range(12):
        m = (lo * hi) ** .5; t = opt.simp(h, h['T'], m, prune=False)[0]
        if len(t) > TOPN.get(who, 13000) - (0 if beard is None else min(5000, len(beard))): lo = m
        else: hi = m; best = t, m
    T = best[0] if beard is None else np.concatenate([best[0], beard]); b = compact(h, T); n = len(b['T'])
    cp = a['stuff']; cp_ = cp['C'][:, 3] > .5 / 255; from scipy.spatial import cKDTree; w = np.round(cp['C'][:, 3] * 255).astype(int); row = [i for i, r in enumerate(ROW) if r[3] < -1.5]; w = np.isin(w, row)
    d_, i_ = cKDTree(cp['P'][w]).query(b['P']); up = np.clip((.022 - d_) / .012, 0, 1)[:, None] * .0042; b['P'] = b['P'] + cp['N'][w][i_] * up # strands lie on the scalp, not in it
    f, x, d = finish({'hair': b}, (n, min(7000, int(n * .5)), 2600, 1000)); print('   hair', len(h['T']), n, round(best[1] * 1000, 2), 'mm', [(round(q[0] * 1000, 1), len(q[1])) for q in f['hair']['L']])
    return {**a, **f}, e, c + d
def rigged(n, k, lods, strip=True, tail=None):
    h, S = load(n); B = h['bones']; out = []
    for s in S:
        keep = np.ones(len(s['T']), bool)
        if strip:
            keep = ~(tri_bone(s, B.index('weapon')) | tri_bone(s, B.index('shield')))
            if s['m'].startswith('i:'): keep[:] = False
        if not s['m'].startswith(('hair', 'fur')) and s['m'] != 'eye': keep &= ~hidden(s)
        if keep.any(): t = compact(s, s['T'][keep]); t['m'] = s['m']; out.append(t)
    for t in out:
        if t['m'] == 'sash': t['P'] = t['P'] + t['N'] * .007
    G = {g: weld(q) for g, q in group([q for q in out if q['m'] != 'lash'], k).items()}; La = {g: weld(q) for g, q in group([q for q in out if q['m'] == 'lash'], k).items()}; raw = sum(len(q['T']) for q in G.values()); G, e, c = two(G) if who else finish(G, lods)
    if La:
        a, b = G['stuff'], La['stuff']; n0 = len(a['P']); G['stuff'] = {**a, **{c: np.concatenate([a[c], b[c]]) for c in 'PNAUCIW'}, 'T': np.concatenate([a['T'], b['T'] + n0]), 'L': [(e_, np.concatenate([t_, b['T'] + n0]) if j_ < 1 else t_) for j_, (e_, t_) in enumerate(a['L'])]}
    write(tail or n, G, {a: h[a] for a in ('bones', 'bind', 'flags', 'wr', 'sh', 'fa', 'blade', 'scale')} | {'two': False}); print(n, 'raw', raw, '->', c, {g: len(q['T']) for g, q in G.items()}, flush=True); return G
def held(n, lods):
    h, S = load(n); G = {g: weld(q) for g, q in group([dict(s) for s in S], 'item').items()}; G, e, c = finish(G, lods); P = np.concatenate([q['P'] for q in G.values()]); write(n, G, {'lo': P.min(0).tolist(), 'hi': P.max(0).tolist()}); print(n, c, flush=True)
def person(p):
    global who; who = p; G = rigged('p_' + p, 'p', (11000, 5200, 2400, 1100), strip=False); who = None
    from scipy.spatial import cKDTree
    z = np.load('bin/p_%s_d.npz' % p); kd = cKDTree(z['P']); names = list(G); D = {}
    for s in z.files:
        if s == 'P': continue
        L = []
        for g in ('head', 'small'):
            d, i = kd.query(G[g]['P']); v = z[s][i]; v[d > .0006] = 0; ix = np.nonzero(np.linalg.norm(v, axis=1) > 2e-5)[0]; L.append([names.index(g), ix.tolist(), v[ix].round(6).reshape(-1).tolist()])
        D[s] = L
    json.dump(D, open('mid/p_%s.json' % p, 'w')); print('  sliders', {k: [len(x[1]) for x in v] for k, v in D.items()})
if __name__ == '__main__':
    for f in glob.glob('mid/*'): os.path.isfile(f) and f.endswith('.bin') and open(f, 'wb').close()
    for n in FOES: body(n, (24000, 11500, 5200, 2200))
    rigged('skel', 'skel', (9000, 4200, 1900, 800), strip=False)
    for s in 'mf':
        for c in ('tank', 'swift', 'mage', 'great'):
            for t in 'crln': rigged('o_%s_%s_%s' % (s, c, t), c + '_' + t, (17000, 8200, 3900, 1700) if t in 'cr' else (20000, 9200, 4300, 1800))
        for g, k in GPAL.items(): rigged('o_%s_%s' % (s, g), k, (22000, 10000, 4600, 1900))
    for p in PEOPLE: person(p)
    for x, k in XPAL.items(): rigged('x_' + x, k, (5200, 2400, 1100, 450), strip=False)
    import held as hd
    for n, *_ in hd.L: held(n, (4600, 2100, 950, 380) if n.endswith(('_c', '_r')) else (6500, 2800, 1200, 450))
    print('rows', len(ROW), 'small', len(SMALL), 'hair', len(HAIR)); json.dump({'stuff': ROW, 'small': SMALL, 'hair': HAIR}, open('mid/pal.json', 'w'))
