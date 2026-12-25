"""Weapons and shields as they lie in the hand, for the game."""
from gods import *
import gods, items, sets
from sets import wear, handle
L = [('w_%s_%s' % (f, t), '%s_%s' % (f, t), 'weapon', 0.) for f in ('sword', 'dagger', 'staff', 'great') for t in 'crln'] + [('w_shield_' + t, 'shield_' + t, 'shield', 0. if t == 'r' else .045) for t in 'crlnz'] + [('w_' + n, n, 'weapon', 0.) for n in ('spear_z', 'trident', 'khopesh', 'gungnir', 'hammer', 'scythe', 'ravenfly', 'souling')]
gods_ = dict(ravenfly=gods.ravenfly, souling=gods.souling)
for k, v in gods_.items(): setattr(items, k, v)
if __name__ == '__main__':
    for n, src, bone, dz in L:
        m, F = new(); wear(F, m, src, bone, dz)
        if bone == 'shield' and dz: handle(F)
        m.bake(rays=28, dist=.05 if bone == 'weapon' else .10, skip=()); m.save('bin/%s.bin' % n, {'sh': .2, 'fa': .3}); print('ok', n)
