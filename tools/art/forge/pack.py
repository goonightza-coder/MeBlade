import numpy as np, json, struct
from human import BONES
IX={b:i for i,b in enumerate(BONES)}
def tris(Q):
    Q=np.asarray(Q)
    if Q.shape[1]==3:return Q
    t=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]);return t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
def normals(P,Tr):
    n=np.cross(P[Tr[:,1]]-P[Tr[:,0]],P[Tr[:,2]]-P[Tr[:,0]]);N=np.zeros_like(P)
    for i in range(3):np.add.at(N,Tr[:,i],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
class Model:
    """parts: material name -> list of (P,N,UV,C,W,Tr); positions are in the bind pose"""
    def __init__(s,h):s.h=h;s.parts={};s.flags=[];s.meta={};s.tag=''
    def add(s,mat,P,Q,UV=None,W=None,N=None,C=None,weld=None):
        """weld: index of the smooth vertex each vertex belongs to (for seams)"""
        P=np.asarray(P,float);Tr=tris(Q)
        if N is None:
            if weld is not None:
                m=weld.max()+1;Pw=np.zeros((m,3));Pw[weld]=P;N=normals(Pw,weld[Tr])[weld]
            else:N=normals(P,Tr)
        if UV is None:UV=np.zeros((len(P),2))
        if isinstance(W,str):
            w=np.zeros((len(P),17));w[:,IX[W]]=1;W=w
        if np.ndim(W)==1:W=np.tile(W,(len(P),1))
        if C is None:C=np.ones((len(P),4));C[:,1]=0
        s.parts.setdefault(mat,[]).append([P,N,np.asarray(UV,float),C.copy(),W,Tr,s.tag])
    def drop(s,*tags,mats=None):
        for k in list(s.parts):
            if mats is None or k in mats:
                s.parts[k]=[p for p in s.parts[k] if p[6] not in tags]
                if not s.parts[k]:del s.parts[k]
    def recolor(s,a,b,tag=None):
        for p in list(s.parts.get(a,[])):
            if tag is None or p[6]==tag:s.parts[a].remove(p) if False else None
        keep=[p for p in s.parts.get(a,[]) if not(tag is None or p[6]==tag)];mv=[p for p in s.parts.get(a,[]) if tag is None or p[6]==tag]
        if a in s.parts:s.parts[a]=keep
        if mv:s.parts.setdefault(b,[]).extend(mv)
        if a in s.parts and not s.parts[a]:del s.parts[a]
    def count(s):return {k:sum(len(p[5]) for p in v) for k,v in s.parts.items()}
    def bake(s,rays=40,dist=.22,skip=('hair','flag')):
        """ambient occlusion and edge wear into the vertex colours: r = light that gets in, g = worn edge"""
        import trimesh
        from trimesh.ray.ray_pyembree import RayMeshIntersector
        A=[];B=[];o=0
        for k,v in s.parts.items():
            if k in skip:continue
            for p in v:A.append(p[0]);B.append(p[5]+o);o+=len(p[0])
        m=trimesh.Trimesh(np.concatenate(A),np.concatenate(B),process=False);R=RayMeshIntersector(m)
        rng=np.random.default_rng(1);i=np.arange(rays)+.5;ph=np.pi*(1+5**.5)*i;r=np.sqrt(i/rays);L=np.stack([r*np.cos(ph),r*np.sin(ph),np.sqrt(1-r*r)],1)
        for k,v in s.parts.items():
            for p in v:
                P,N=p[0],p[1];a=np.where(np.abs(N[:,[1]])<.9,[[0,1.,0]],[[1.,0,0]]);t=np.cross(a,N);t/=np.maximum(np.linalg.norm(t,axis=1,keepdims=True),1e-9);b=np.cross(N,t)
                occ=np.zeros(len(P))
                for l in L:
                    d=t*l[0]+b*l[1]+N*l[2];q,ri,_=R.intersects_location(P+N*.0025,d,multiple_hits=False)
                    if len(ri):
                        e=np.linalg.norm(q-P[ri],axis=1);occ[ri]+=np.clip(1-e/dist,0,1)**.7
                p[3][:,0]=np.clip(1-occ/rays,0,1)
                # convex corners shine
                Tr=p[5];E=np.concatenate([Tr[:,[0,1]],Tr[:,[1,2]],Tr[:,[2,0]]]);E=np.concatenate([E,E[:,::-1]])
                dlt=P[E[:,1]]-P[E[:,0]];ln=np.linalg.norm(dlt,axis=1);ok=ln>1e-6;c=np.zeros(len(P));n=np.zeros(len(P))
                cv=-(dlt[ok]*N[E[ok,0]]).sum(1)/ln[ok];np.add.at(c,E[ok,0],cv);np.add.at(n,E[ok,0],1);c/=np.maximum(n,1)
                p[3][:,1]=np.clip(np.maximum(p[3][:,1],np.clip((c-.10)*2.6,0,1)),0,1)
    def save(s,f,extra={}):
        hd={'surf':[],'bones':BONES,'bind':{k:np.asarray(v).T.reshape(-1).round(6).tolist() for k,v in s.h.B.items()},'flags':s.flags,'wr':getattr(s.h,'wr',None),'look':getattr(s.h,'look',None),**extra};blob=[];o=0
        for k,v in s.parts.items():
            P=[];N=[];U=[];C=[];W=[];T=[];n=0
            for p in v:P.append(p[0]);N.append(p[1]);U.append(p[2]);C.append(p[3]);W.append(p[4]);T.append(p[5]+n);n+=len(p[0])
            P,N,U,C,W,T=[np.concatenate(x) for x in(P,N,U,C,W,T)]
            z=np.linalg.norm(N,axis=1)<.5;N[z]=[0,1,0] # zero normals
            # tangents
            e1=P[T[:,1]]-P[T[:,0]];e2=P[T[:,2]]-P[T[:,0]];d1=U[T[:,1]]-U[T[:,0]];d2=U[T[:,2]]-U[T[:,0]];det=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1];det=np.where(np.abs(det)<1e-12,1e-12,det)
            tu=(e1*d2[:,[1]]-e2*d1[:,[1]])/det[:,None];tv=(e2*d1[:,[0]]-e1*d2[:,[0]])/det[:,None]
            A=np.zeros_like(P);B=np.zeros_like(P);ar=np.linalg.norm(np.cross(e1,e2),axis=1)[:,None]
            tu=tu/np.maximum(np.linalg.norm(tu,axis=1,keepdims=True),1e-9)*ar;tv=tv/np.maximum(np.linalg.norm(tv,axis=1,keepdims=True),1e-9)*ar
            for i in range(3):np.add.at(A,T[:,i],tu);np.add.at(B,T[:,i],tv)
            A-=N*(A*N).sum(1,keepdims=True);l=np.linalg.norm(A,axis=1,keepdims=True);A=np.where(l>1e-9,A/np.maximum(l,1e-9),[[1,0,0]])
            sg=np.where((np.cross(N,A)*B).sum(1)<0,1.,-1.)
            ix=np.argsort(-W,axis=1)[:,:4];ww=np.take_along_axis(W,ix,1);ww/=ww.sum(1,keepdims=True)
            T=T[:,[0,2,1]]  # Godot winds clockwise
            ar_=[P.astype('<f4'),N.astype('<f4'),np.concatenate([A,sg[:,None]],1).astype('<f4'),U.astype('<f4'),C.astype('<f4'),ix.astype('<i4'),ww.astype('<f4'),T.astype('<i4')]
            hd['surf'].append([k,len(P),len(T)*3])
            blob+= [a.tobytes() for a in ar_]
        j=json.dumps(hd).encode();j+=b' '*((4-len(j)%4)%4);open(f,'wb').write(struct.pack('<I',len(j))+j+b''.join(blob))
        print(f,sum(s.count().values()),'triangles',s.count())
def skin_part(h,mask,group='body'):
    """faces of the base mesh as a part with its UV seams; returns P,Q,UV,W,weld"""
    f=h.F[group]
    if mask is not None:f=f[mask]
    k=f.reshape(-1,2);key=k[:,0]*30000+k[:,1];u,first,inv=np.unique(key,return_index=True,return_inverse=True)
    v=k[first,0];return h.V[v],inv.reshape(-1,4),np.stack([h.T[k[first,1],0],1-h.T[k[first,1],1]],1),h.W[v],v
