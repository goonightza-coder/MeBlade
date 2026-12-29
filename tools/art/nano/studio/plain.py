"""Plain, light stand-ins for the shadow and for ghosts: c_<kind> for the suit, d_<kind> for its wings, made from m_ and v_.
OUT=/tmp/nano/ python3 plain.py"""
import os,json,numpy as np,ctypes as ct
from meshoptimizer import simplifier as ms
OUT=os.environ.get('OUT','/tmp/nano/');SIZES=[('p',3),('n',3),('t',4),('c',4),('u',2),('v',2),('b',4),('w',4)]
SL=ms.lib.meshopt_simplifySloppy;SL.restype=ct.c_size_t;SL.argtypes=None
SI=ms.lib.meshopt_simplify;SI.restype=ct.c_size_t;SI.argtypes=None
ptr=lambda a,t:a.ctypes.data_as(ct.POINTER(t))
def load(n):
    h=json.load(open(OUT+n+'.json'));b=open(OUT+n+'.bin','rb').read();at=0;S=[]
    for _,nv,ni in h['surf']:
        d={}
        for k,w in SIZES:d[k]=np.frombuffer(b,np.int32 if k=='b' else np.float32,nv*w,at).reshape(nv,w);at+=nv*w*4
        d['i']=np.frombuffer(b,np.int32,ni,at);at+=ni*4;S.append(d)
    return S
def run(src,dst,want):
    S=load(src);o=0;I=[]
    for d in S:I.append(d['i']+o);o+=len(d['p'])
    A={k:np.concatenate([d[k] for d in S]) for k,_ in SIZES};I=np.concatenate(I)
    _,f,inv=np.unique(np.round(A['p']*2000).astype(int),axis=0,return_index=True,return_inverse=True);A={k:np.ascontiguousarray(v[f]) for k,v in A.items()};T=inv.ravel()[I].reshape(-1,3)
    T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])];P=A['p'].astype(np.float32)
    def go(I,fn,n,e,*x):
        I=np.ascontiguousarray(I.reshape(-1),np.uint32);r=np.zeros_like(I);er=np.zeros(1,np.float32);z=ct.c_size_t
        k=fn(ptr(r,ct.c_uint),ptr(I,ct.c_uint),z(len(I)),ptr(P,ct.c_float),z(len(P)),z(12),z(n*3),ct.c_float(e),*x,ptr(er,ct.c_float));return r[:k].reshape(-1,3),float(er[0])
    T1,e1=go(T,SI,want,.05,ct.c_uint(ms.SIMPLIFY_PRUNE))
    T2,e2=(T1,0) if len(T1)<want*1.3 else go(T1,SL,want,.05)
    u,i=np.unique(T2,return_inverse=True);A={k:v[u] for k,v in A.items()};A['c']=np.tile(np.float32([1,1,1,5/255.]),(len(u),1));i=i.ravel().astype(np.int32)
    json.dump(dict(surf=[[0,len(u),len(i)]]),open(OUT+dst+'.json','w'));open(OUT+dst+'.bin','wb').write(b''.join([A[k].tobytes() for k,_ in SIZES]+[i.tobytes()]));print(dst,len(T),'->',len(T1),round(e1,4),'->',len(T2),round(e2,4))
for k in('rose','flare','demon','volt'):run('m_'+k,'c_'+k,2600);run('v_'+k,'d_'+k,1100)
