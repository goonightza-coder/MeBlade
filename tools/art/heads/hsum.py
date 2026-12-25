import sys;sys.path.insert(0,'/home/claude/anime')
from vland import *
for f in sys.argv[1:]:
    v=V('view/m/%s.glb'%f);hd=v.at(v.node('J_Bip_C_Head'));print('##',f,'head',hd.round(3))
    for m in v.j['meshes']:
        if not m['name'].startswith('Hair'):continue
        o=[]
        for k,p in enumerate(m['primitives']):
            ix=np.unique(v.acc(p['indices']));q=v.acc(p['attributes']['POSITION'])[ix]-hd;t=q[q[:,1].argmin()];o.append('%d:%s n%d top%.2f tip(%.2f,%.2f,%.2f) w%.2f'%(k,v.j['materials'][p['material']]['name'][-2:],len(v.acc(p['indices']))//3,q[:,1].max(),*t,np.ptp(q[:,0])))
        for i in range(0,len(o),3):print(' | '.join(o[i:i+3]))
