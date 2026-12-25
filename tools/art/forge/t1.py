from human import *;from pack import *
h=make(macro(muscle=.8));m=Model(h)
P,Q,U,W,w=skin_part(h,None);m.add('skin',P,Q,U,W,weld=w);m.save('bin/t.bin',{'sh':h.sh,'fa':h.fa_len})
