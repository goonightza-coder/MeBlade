import sys;sys.path.insert(0,'/home/claude/anime')
from vland import *
import cv2
def raster(uv,val,tri,S):
    o=np.zeros((S,S,val.shape[1]),np.float32);m=np.zeros((S,S),bool)
    P=uv*S-.5
    for t in tri:
        a,b,c=P[t];x0,y0=np.floor(np.min([a,b,c],0)).astype(int);x1,y1=np.ceil(np.max([a,b,c],0)).astype(int)
        x0,y0=max(x0,0),max(y0,0);x1,y1=min(x1,S-1),min(y1,S-1)
        if x1<x0 or y1<y0:continue
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1));d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d)<1e-9:continue
        v=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d;w=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d;u=1-v-w
        k=(u>-.02)&(v>-.02)&(w>-.02)
        o[Y[k],X[k]]=u[k][:,None]*val[t[0]]+v[k][:,None]*val[t[1]]+w[k][:,None]*val[t[2]];m[Y[k],X[k]]=1
    return o,m
def parts(v):
    F=next(m for m in v.j['meshes'] if m['name'].startswith('Face'));r=[]
    for p in F['primitives']:
        a=p['attributes'];r.append((v.j['materials'][p['material']]['name'],v.acc(a['POSITION']).astype(float),v.acc(a['NORMAL']).astype(float),v.acc(a['TEXCOORD_0']).astype(float),v.acc(p['indices']).reshape(-1,3).astype(int)))
    return r
if __name__=='__main__':
    for f in sys.argv[1:]:
        v=V('view/m/%s.glb'%f)
        for n,p,nn,uv,t in parts(v):
            if 'Face_00_SKIN' in n:
                o,m=raster(uv,p.astype(np.float32),t,512)
                for k,(x,y) in dict(mouth=(256,386),nose=(256,338),eyeR=(178,284),eyeL=(334,284),brow=(178,240),chin=(256,430),fore=(256,120)).items(): print(f,k,o[y,x].round(4),m[y,x])
                print(uv.min(0),uv.max(0),len(t)); break
