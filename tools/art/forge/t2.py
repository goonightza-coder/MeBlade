import sys
from human import *;from pack import *;from skin import *
h=make(macro(muscle=.6));o=paint(h,'t',beard=.7,scalp=.8);m=Model(h);add_head(m,h);
k=~head_faces(h);P,Q,U,W,w=skin_part(h,k);m.add('body',P,Q,U,W,weld=w);m.bake(24);m.save('bin/t.bin',{'sh':h.sh,'fa':h.fa_len})
