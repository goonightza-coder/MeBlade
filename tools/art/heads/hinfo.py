import sys;sys.path.insert(0,'/home/claude/anime')
from vland import *
import cv2
for f in sys.argv[1:]:
    v=V('view/m/%s.glb'%f);print('##',f)
    for m in v.j['meshes']:
        if not m['name'].startswith('Hair'):continue
        for k,p in enumerate(m['primitives']):
            ix=v.acc(p['indices']).ravel();q=v.acc(p['attributes']['POSITION'])[np.unique(ix)];print(k,v.j['materials'][p['material']]['name'][-8:],len(ix)//3,q.min(0).round(2).tolist(),q.max(0).round(2).tolist())
