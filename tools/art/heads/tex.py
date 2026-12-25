import sys;sys.path.insert(0,'/home/claude/anime')
from vland import *
import cv2,os
for f in sys.argv[1:]:
    v=V('view/m/%s.glb'%f);os.makedirs('tx/'+f,exist_ok=True)
    for i,x in enumerate(v.j['images']):
        b,_=v.bv(x['bufferView']);open('tx/%s/%02d_%s.png'%(f,i,x['name']),'wb').write(b)
