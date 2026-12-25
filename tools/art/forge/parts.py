"""Pieces the game puts together: outfits without a head for two bodies, persons (head, hair, neck) with sliders, crowns, wings, arms, souls.
python3 parts.py o:m:tank:c  p:aria  x:crown:zeus ..."""
import sys, os, pickle, warnings; warnings.filterwarnings('ignore')
import gods, persona
from gods import *
from persona import P, var, mixr, lr, hair, stubble, KEEP
import human, skin, tank, others, sets
from pack import skin_part
import copy, beauty
NEUT = {'chin/chin-width-decr': .2}
P['base_m'] = dict(P['kael'], face=dict(NEUT)); P['base_f'] = dict(P['lyra'], face={**NEUT, 'breast/breast-point-decr': 1.})
GR = ((.0152,), (.0152,))
OC = '/tmp/ocache.pkl'
def body_of(pid, curl=GR, extra=None):
    p = P[pid]; mo = mixr(p['sex'], *p['morph'][:3]); mo = mixr(p['sex'], p['morph'][0], p['morph'][1], p['morph'][2]); mo.update(lr(p['face']))
    for k, v in lr(extra or {}).items(): mo[k] = mo.get(k, 0) + v
    h = human.make(mo, curl=curl)
    return beauty.warp(h, {**(beauty.M_ if p['sex'] == 'male' else beauty.F_), **p.get('warp', {})}) if pid in WARPED else h
WARPED = [k for k in P if not k.startswith('base')]
_o = {}
def marks(pid, h):
    """where eyes and mouth are; painting is only done once"""
    if pid in _o: return _o[pid]
    if pid in WARPED: _o[pid] = beauty.paint(h, 'p-' + pid, **P[pid]['paint'], man=P[pid]['sex'] == 'male'); return _o[pid]
    f = '/tmp/o_%s.pkl' % pid
    if os.path.exists(f): _o[pid] = pickle.load(open(f, 'rb'))
    else:
        a = dict(P[pid]['paint']); _o[pid] = skin.paint(h, 'p-' + pid, **a); pickle.dump(_o[pid], open(f, 'wb'))
    return _o[pid]
def nothing(*a): pass
def head_sea(F, m, h, o):
    m.tag = 'keep'; a, p, d = headband(F, o, 24, 8, .024)
    with At(F, 'head'):
        F.tube('gold', p, .0050, F.W(I), closed=True, sides=8); F.tube('sea', p + [0, .009, 0], .0042, F.W(I), closed=True, sides=7)
        for i in range(0, 60, 4):
            n = nrm(d[i] * [1, 0, 1]); f = max(np.cos(a[i]), 0); L = .050 + .060 * f ** 2; hull(F, 'gold', [p[i] + [0, .006, 0] + v for v in ([.007 * n[2], 0, -.007 * n[0]], [-.007 * n[2], 0, .007 * n[0]], n * .006, -n * .004, np.array([0, L, 0]) + n * .012)]); ball(F, 'pearl', p[i] + [0, L + .008, 0] + n * .012, .0062, 9, 7)
        gemset(F, 'aqua_gem', 'gold', p[0] + [0, .012, -.008], face((0, .2, -1)), .017, cl=4, n=9)
        for g in (1, -1):
            e = np.array([g * .108, o.ey + .040, o.ez + .070])
            for ly, (L, n, mt) in enumerate(((.250, 7, 'sea'), (.170, 6, 'gold'))):
                for i in range(n): k = i / (n - 1); an = np.deg2rad(lerp(10, 120, k)); feather(F, mt, e + [g * .006 * ly, 0, .010 * k], (g * .22, np.cos(an), np.sin(an) * .95), (g * 1., .1, -.2), L * (1 - .30 * abs(k - .4)), .022, bend=.10 * g, n=11)
    m.tag = ''
def head_storm(F, m, h, o):
    m.tag = 'keep'; a, p, d = headband(F, o, 23, 7, .024)
    with At(F, 'head'):
        F.tube('stormiron', p, .0105, F.W(I), closed=True, sides=8); F.tube('gold', p + [0, .013, 0], .0045, F.W(I), closed=True, sides=7); F.tube('gold', p - [0, .012, 0], .0045, F.W(I), closed=True, sides=7); gemset(F, 'crystal_star', 'gold', p[0] + [0, .004, -.010], face((0, .15, -1)), .019, cl=4, n=9)
        for i in range(3, 58, 6): n = nrm(d[i] * [1, 0, 1]); hull(F, 'gold', [p[i] + n * .009 + v for v in ([0, .012, 0], [0, -.012, 0], [.010 * n[2], 0, -.010 * n[0]], [-.010 * n[2], 0, .010 * n[0]], n * .008)])
        for g in (1, -1):
            e = np.array([g * .108, o.ey + .066, o.ez + .070])
            for an, L in ((18, .27), (46, .22), (76, .16)): q = np.deg2rad(an); dd = np.array([g * (.25 + .35 * np.sin(q)), np.cos(q), .85 * np.sin(q)]); jag(F, 'gold', zigpath(e, dd, (0, -np.sin(q), np.cos(q)), L, 6, .022), np.array([.016, .021, .019, .015, .010, .0006]), (g, 0, -.2), .007); jag(F, 'glow_bolt', zigpath(e + [g * .003, 0, 0], dd, (0, -np.sin(q), np.cos(q)), L, 6, .022), np.array([.008, .011, .010, .008, .005, .0004]), (g, 0, -.2), .009)
    m.tag = ''
def back_sea(F, m, h, o):
    with At(F, 'chest'):
        c = F.world('chest', np.array([0, .30, .165]))
        for g in (1, -1):
            for ly, (n, L, w, mt) in enumerate(((9, .86, .050, 'sea'), (8, .60, .046, 'glow_tide'), (7, .40, .040, 'gold'))):
                for i in range(n): k = i / (n - 1); an = np.deg2rad(lerp(14, 118, k)); feather(F, mt, c + [g * .05, .02 - .02 * k, .012 - .010 * ly], (g * np.sin(an), np.cos(an), .24), (g * .05, .1, -1), L * (1 - .35 * abs(k - .35)), w * (.6 if mt == 'glow_tide' else 1), bend=.22 * g, n=13)
        items.lathe(F, 'gold', [(.074, -.016), (.078, 0), (.066, .012), (.044, .018), (.001, .020)], at=c, R=face((0, 0, 1)), nu=30)
def back_storm(F, m, h, o):
    with At(F, 'chest'):
        c = F.world('chest', np.array([0, .31, .165]))
        for g in (1, -1):
            for i, (an, L, w) in enumerate(((24, .92, .040), (52, .98, .042), (82, .84, .036), (112, .60, .030))):
                q = np.deg2rad(an); dd = np.array([g * np.sin(q), np.cos(q), .20]); s = c + np.array([g * .055, .02 - .020 * i, .010 * i]); p = zigpath(s, dd, (g * np.cos(q), -np.sin(q), 0), L, 8, .060); k = np.array([.30, .75, 1., .95, .80, .60, .40, .02]) * w; jag(F, 'stormiron', p, k, (0, .05, 1), .012); jag(F, 'glow_bolt', p, k * .42, (0, .05, 1), .016)
        for i in range(3): torus(F, 'gold', c + [0, 0, .012], .060 + .022 * i, .0055, R=rot((1, 0, 0), .0), nu=40)
def great_t(F, m, h, o, head=head_storm, back=back_storm):
    great_g(F, m, h, o, head=head, back=back)
    for s, sg in both(h):
        cc = h.B['ua_' + s][:3, 3] + [sg * .060, .080, 0]
        with At(F, F.W({'ua_' + s: .55, 'chest': .45})):
            for z, L, up in ((-.050, .18, .7), (0, .26, 1.), (.055, .19, .8)): jag(F, 'gold', zigpath(cc + [0, 0, z], (sg * .75, up, z * 3), (0, 0, 1), L, 5, .018), np.array([.020, .026, .022, .015, .0006]), (sg * -.6, .8, 0), .009)
sets.great_t = great_t; sets.tank_s = lambda F, m, h, o, head=head_sea, back=back_sea: tank_g(F, m, h, o, head=head, back=back)
GOD = {'zeus': ('tank', 'g'), 'sea': ('tank', 's'), 'anubis': ('swift', 'g'), 'odin': ('great', 'g'), 'storm': ('great', 't'), 'necro': ('mage', 'g')}
CROWN = {'zeus': head_zeus, 'ra': head_ra, 'anubis': head_anubis, 'odin': head_odin, 'skull': head_necro, 'sea': head_sea, 'storm': head_storm}
BACK = {'zeus': back_zeus, 'isis': back_isis, 'raven': back_raven, 'bone': back_bone, 'sea': back_sea, 'storm': back_storm}
def outfit(sex, a, b=None):
    pid = 'base_' + sex; cls, tier = (a, b) if b else GOD[a]; name = 'o_%s_%s' % (sex, a if not b else a + '_' + b); box = {}
    def mk(_m, curl=None, **k): box['h'] = body_of(pid); return box['h']
    def pt(h, _n, **k): return marks(pid, h)
    for M in (tank, others, persona): M.make = mk; M.paint = pt
    def hk(F, m, h, o):
        fn = getattr(sets, cls + '_' + tier)
        if b: fn(F, m, h, o)
        elif a == 'necro': fn(F, m, h, o, head=nothing, back=nothing, extra=None)
        else: fn(F, m, h, o, head=nothing, back=nothing)
        hy = h.B['head'][1, 3]
        for k in list(m.parts):
            if k in ('head', 'eye'): del m.parts[k]; continue
            if k == 'body':
                for q in m.parts[k]:
                    c = q[0][q[5]].mean(1); arm = q[4][q[5]][:, :, [3, 4, 5, 6, 13, 14]].sum(2).mean(1); q[5] = q[5][(c[:, 1] < hy - .065) | (arm > .3)]
                continue
            m.parts[k] = [q for q in m.parts[k] if not ((q[4][:, 2].mean() > .6 and q[6] != 'keep') or (k == 'hair' or k == 'hair_solid' or k == 'hair_plume'))]
            if not m.parts[k]: del m.parts[k]
        h.look = None
    {'tank': lambda: tank.build('tank', hk, name), 'swift': lambda: others.swift('swift', hk, name), 'mage': lambda: others.mage('mage', hk, name), 'great': lambda: others.great('great', hk, name)}[cls]()
SL = {'eye': ('eyes/r-eye-scale-incr', 'eyes/r-eye-scale-decr', 1.), 'tilt': ('eyes/r-eye-corner1-up', 'eyes/r-eye-corner1-down', 1.), 'brow': ('eyebrows/eyebrows-trans-up', 'eyebrows/eyebrows-trans-down', 1.), 'nose': ('nose/nose-scale-horiz-incr', 'nose/nose-scale-horiz-decr', 1.), 'bridge': ('nose/nose-hump-incr', 'nose/nose-hump-decr', 1.), 'mouth': ('mouth/mouth-scale-horiz-incr', 'mouth/mouth-scale-horiz-decr', 1.), 'jaw': ('chin/chin-width-incr', 'chin/chin-width-decr', 1.)}
def headpart(m, h):
    beauty.add_head(m, h)
def person(pid):
    p = P[pid]; h = body_of(pid); o = marks(pid, h); m = Model(h); F = Forge(m); headpart(m, h); hy = h.B['head'][1, 3]
    c = h.V[h.F['body'][:, :, 0]].mean(1); k = h.W[h.F['body'][:, :, 0]].mean(1); arm = k[:, [3, 4, 5, 6, 13, 14]].sum(1); Q, U, _, w, wl = None, None, None, None, None
    pr = skin_part(h, (c[:, 1] > hy - .13) & (arm < .2) & (np.abs(c[:, 0]) < .115) & ~head_faces(h)); m.add('body', pr[0], pr[1], pr[2], pr[3], weld=pr[4]); q = m.parts['body'][0]; q[0] = q[0] - q[1] * .0012 * (q[0][:, 1:2] < hy - .03)
    m.tag = 'keep'; hair(F, o, h, p['hair'])
    if pid in persona.FRINGE: persona.fringe(F, o, h)
    beauty.lashes(F, m, h, man=p['sex'] == 'male')
    ref = np.concatenate([m.parts['head'][0][0]] + [e[0] for e in m.parts['eye']]); D = {}
    for s, (a, b, w_) in SL.items():
        for tag, t in (('+', a), ('-', b)):
            h2 = body_of(pid, extra={t: w_}); m2 = Model(h2); headpart(m2, h2); D[s + tag] = np.concatenate([m2.parts['head'][0][0]] + [e[0] for e in m2.parts['eye']]) - ref - (h2.B['head'][:3, 3] - h.B['head'][:3, 3])
    np.savez('bin/p_%s_d.npz' % pid, P=ref, **D); m.bake(); m.save('bin/p_%s.bin' % pid, {'sh': h.sh, 'fa': h.fa_len, 'blade': .9, 'scale': 1.0})
def extra(kind, n):
    h = body_of('base_m'); o = marks('base_m', h); m = Model(h); F = Forge(m)
    if kind == 'crown': o2 = copy.copy(o); CROWN[n](F, m, h, o2)
    elif kind == 'back': BACK[n](F, m, h, o)
    elif kind == 'arms': arms_hermes(F, m, h, o, wide=.022, big=1.45, legs=False)
    elif kind == 'souls': souls(F, m, h, o)
    m.bake(rays=28); m.save('bin/x_%s_%s.bin' % (kind, n), {'sh': h.sh, 'fa': h.fa_len, 'blade': .9, 'scale': 1.0})
if __name__ == '__main__':
    import traceback
    for a in sys.argv[1:]:
        q = a.split(':')
        try: {'o': lambda: outfit(*q[1:]), 'p': lambda: person(q[1]), 'x': lambda: extra(q[1], q[2])}[q[0]](); print('ok', a, flush=True)
        except Exception: print('FAIL', a); traceback.print_exc(limit=-4)
