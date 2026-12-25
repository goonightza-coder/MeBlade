"""Armour and clothes shaped on the body: every plate is a sheet measured off the surface below it."""
import numpy as np,trimesh
from trimesh.ray.ray_pyembree import RayMeshIntersector
from scipy.ndimage import gaussian_filter,gaussian_filter1d,maximum_filter
from pack import *
from gen_noise import fft_noise
def sst(a,b,x):t=np.clip((np.asarray(x,float)-a)/(b-a),0,1);return t*t*(3-2*t)
def lerp(a,b,t):return a+(b-a)*t
def curve(pts,x):
    from scipy.interpolate import PchipInterpolator
    p=np.array(pts,float);return PchipInterpolator(p[:,0],p[:,1])(np.clip(x,p[0,0],p[-1,0]))
_n=fft_noise(512,2.6,2,60,seed=77)
def noise(u,v,s=1.):
    i=(np.asarray(u)*s*97).astype(int)%512;j=(np.asarray(v)*s*97).astype(int)%512;return _n[i,j]
class Forge:
    def __init__(s,m):s.m=m;s.h=m.h;s._r={};s.lift=1.
    def W(s,w):
        """'ua_r' or {'ua_r':.6,'chest':.4}"""
        a=np.zeros(17)
        if isinstance(w,str):a[IX[w]]=1
        else:
            for k,v in w.items():a[IX[k]]=v
        return a
    def world(s,bone,P):
        B=s.h.B[bone];return P@B[:3,:3].T+B[:3,3]
    def ray(s,bone,parts):
        k=(bone,tuple(parts))
        if k not in s._r:
            f=s.h.F['body'][:,:,0];w=s.h.W[f][:,:,[IX[p] for p in parts]].sum(2).mean(1)>.45
            B=np.linalg.inv(s.h.B[bone]);V=s.h.V@B[:3,:3].T+B[:3,3]
            s._r[k]=RayMeshIntersector(trimesh.Trimesh(V,tris(f[w]),process=False))
        return s._r[k]
    def radius(s,bone,parts,A,Y,cx=0.,cz=0.,smooth=2.,stiff=0,fallback=.05):
        """how far the body reaches from the bone axis at angle A (0 = front, + = right) and height Y"""
        sh=A.shape;d=np.stack([np.sin(A),0*A,-np.cos(A)],-1).reshape(-1,3);c=np.stack([np.broadcast_to(cx,sh),Y,np.broadcast_to(cz,sh)],-1).reshape(-1,3)
        R=s.ray(bone,parts);q,ri,_=R.intersects_location(c+d*1.2,-d,multiple_hits=False);r=np.full(len(d),np.nan);r[ri]=1.2-np.linalg.norm(q-(c+d*1.2)[ri],axis=1)*0-((c+d*1.2)[ri]-q)@np.zeros(3)-np.linalg.norm((c+d*1.2)[ri]-q,axis=1)
        r=r.reshape(sh);r[(r<.01)]=np.nan
        bad=np.isnan(r)
        if bad.any():
            if bad.all():r[:]=fallback
            else:
                from scipy.ndimage import distance_transform_edt
                i=distance_transform_edt(bad,return_distances=False,return_indices=True);r=r[tuple(i)]
        if stiff:r=maximum_filter(r,stiff,mode='nearest')
        return gaussian_filter(r,smooth,mode='nearest')
    # ---- raw pieces
    def grid(s,mat,P,W,closed=False,uv=None,flip=False,wear=None,tint=1.,ref=None,sharp=False):
        nv,nu=P.shape[:2]
        if ref is None and closed:ref=P.mean(1,keepdims=True)
        if ref is not None:
            g=np.cross(P[:-1,1:]-P[:-1,:-1],P[1:,:-1]-P[:-1,:-1]);o=(P-ref)[:-1,:-1];flip=(g*o).sum()<0
        if closed:P=np.concatenate([P,P[:,:1]],1);nu+=1
        if uv is None:
            du=np.concatenate([np.zeros((nv,1)),np.cumsum(np.linalg.norm(np.diff(P,axis=1),axis=2),1)],1);du-=du[:,[nu//2]];dv=np.concatenate([np.zeros((1,nu)),np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=2),0)],0)
            uv=np.stack([du,dv],-1)
        i=np.arange(nv*nu).reshape(nv,nu);Q=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4)
        if flip:Q=Q[:,::-1]
        weld=i.copy()
        if closed:weld[:,-1]=weld[:,0]
        _,weld=np.unique(weld.ravel(),return_inverse=True)
        C=np.ones((nv*nu,4));C[:,1]=0;C[:,2]=np.broadcast_to(tint,(nv,nu)).ravel() if np.ndim(tint) else tint
        if wear is not None:C[:,1]=wear.ravel()
        w=np.broadcast_to(W,(nv*nu,17)) if W.ndim==1 else W.reshape(-1,17)
        if W.ndim==3 and closed and W.shape[1]==nu-1:w=np.concatenate([W,W[:,:1]],1).reshape(-1,17)
        s.m.add(mat,P.reshape(-1,3),Q,uv.reshape(-1,2),np.array(w,float),C=C,weld=weld)
        return P
    def tube(s,mat,path,r,W,closed=False,sides=5,flat=1.,taper=None,uvs=1.):
        p=np.asarray(path,float);n=len(p)
        t=np.roll(p,-1,0)-np.roll(p,1,0) if closed else np.gradient(p,axis=0);t/=np.maximum(np.linalg.norm(t,axis=1,keepdims=True),1e-9)
        a=np.cross(t[0],[0,1.,0]);a=a if np.linalg.norm(a)>.1 else np.cross(t[0],[1.,0,0]);a/=np.linalg.norm(a);N=[a]
        for i in range(1,n):b=N[-1]-t[i]*N[-1].dot(t[i]);N.append(b/np.linalg.norm(b))
        N=np.array(N);B=np.cross(t,N);rr=np.broadcast_to(r,n) if taper is None else np.broadcast_to(r,n)*taper
        an=np.arange(sides)*2*np.pi/sides;P=p[:,None]+rr[:,None,None]*(N[:,None]*np.cos(an)[None,:,None]+B[:,None]*flat*np.sin(an)[None,:,None])
        w=W if np.ndim(W)==1 else np.repeat(np.asarray(W)[:,None],sides,1)
        if closed:
            P=np.concatenate([P,P[:1]]);w=w if np.ndim(w)==1 else np.concatenate([w,w[:1]])
        s.grid(mat,P,w,closed=True)
    def rivets(s,mat,P,N,r,W,flat=.55):
        an=np.arange(6)*np.pi/3
        for i,(p,n) in enumerate(zip(P,N)):
            n=n/np.linalg.norm(n);a=np.cross(n,[.3,.9,.2]);a/=np.linalg.norm(a);b=np.cross(n,a);ring=lambda q,z:p+(a*np.cos(an)[:,None]+b*np.sin(an)[:,None])*r*q+n*r*z
            G=np.stack([ring(1.,-.1),ring(.72,flat),ring(.02,flat*1.35)]);s.grid(mat,G,W if np.ndim(W)==1 else W[i],closed=True,ref=(p-n*r)[None,None])
    # ---- plates
    def plate(s,mat,bone,parts,amap,ymap,nu=28,nv=12,off=.008,shape=None,rim=None,W=None,smooth=2.,stiff=0,cx=0.,cz=0.,rows=(1,1,1,1),mirror=False,rmin=None,closed=False,tint=1.,rad=None,uv=None,study=None):
        """amap(u,v), ymap(u,v): degrees and height for the sheet; shape(u,v,a,y): extra height; rows: rolled rim on bottom, top, left, right"""
        u,v=np.meshgrid(np.linspace(0,1,nu,endpoint=not closed),np.linspace(0,1,nv));A=np.deg2rad(amap(u,v));Y=ymap(u,v)
        R=(s.radius(bone,parts,A,Y,cx,cz,smooth,stiff) if rad is None else rad(u,v,A,Y))+off
        if rmin is not None:R=np.maximum(R,rmin(u,v,A,Y) if callable(rmin) else rmin)
        if shape is not None:R=R+shape(u,v,A,Y)
        L=np.stack([cx+np.sin(A)*R,Y,cz-np.cos(A)*R],-1);P=s.world(bone,L)
        W_=s.W(W or bone) if not callable(W) else W(u,v,A,Y,P)
        out=[]
        for mir in ((0,1) if mirror else (0,)):
            p=P*[-1,1,1] if mir else P;w=s.swap(W_) if mir else W_
            ax=s.world(bone,np.stack([L[...,0]*0+cx,L[...,1],L[...,2]*0+cz],-1));s.grid(mat,p,w,closed=closed,tint=tint,uv=uv,ref=ax*[-1,1,1] if mir else ax)
            if rim:
                rm,rr=rim[:2];nr=lambda q,ww:s.tube(rm,q,rr,ww,sides=6)
                e=[(p[0],0),(p[-1],1),(p[:,0],2),(p[:,-1],3)]
                for q,i in e:
                    if closed and i>1:continue
                    if rows[i]:
                        ww=w if w.ndim==1 else (w[0] if i==0 else w[-1] if i==1 else w[:,0] if i==2 else w[:,-1])
                        s.tube(rm,q,rr*rows[i],ww,closed=closed,sides=5)
            out.append(p)
        if study:
            pass
        return out,(L,W_)
    def swap(s,W):
        W=np.array(W,float);o=W.copy()
        for k in('ua','fa','th','sn','ft','hd'):o[...,IX[k+'_l']]=W[...,IX[k+'_r']];o[...,IX[k+'_r']]=W[...,IX[k+'_l']]
        return o
    def solid(s,mat,bone,fn,nu,nv,W=None,mirror=False,closed=True,model=False,tint=1.,ref=None,uv=None):
        u,v=np.meshgrid(np.linspace(0,1,nu,endpoint=not closed),np.linspace(0,1,nv));P=fn(u,v);P=P if model else s.world(bone,P);w=s.W(W or bone) if not callable(W) else W(u,v,P)
        rf=None if ref is None else (np.asarray(ref) if model else s.world(bone,np.asarray(ref,float)));s.grid(mat,P,w,closed=closed,tint=tint,ref=rf,uv=uv)
        if mirror:s.grid(mat,P*[-1,1,1],s.swap(w),closed=closed,tint=tint,ref=None if rf is None else rf*[-1,1,1],uv=uv)
        return P
    def suit(s,mat,keep,off=.004,it=6,uvs=1.,tint=1.,group='body',puff=None):
        """a garment: the body's own skin, relaxed and lifted"""
        f=s.h.F[group];fi=f[:,:,0];k=keep(s.h.V[fi].mean(1),s.h.W[fi].mean(1));f=f[k];fi=fi[k]
        V=s.h.V.copy();T=tris(fi);E=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]);E=np.unique(np.sort(E,1),axis=0);deg=np.zeros(len(V));np.add.at(deg,E[:,0],1);np.add.at(deg,E[:,1],1)
        N=normals(V,T)
        V0=V.copy()
        for _ in range(it):
            S=np.zeros_like(V);np.add.at(S,E[:,0],V[E[:,1]]);np.add.at(S,E[:,1],V[E[:,0]]);u=deg>0;V[u]=.5*V[u]+.5*S[u]/deg[u][:,None]
        N2=normals(V,T);V=V+N2*np.maximum(((V0-V)*N2).sum(1,keepdims=True),0)*.9+N2*off
        if puff is not None:V=V+N2*puff(s.h.V)[:,None]
        q=f.reshape(-1,2);key=q[:,0]*30000+q[:,1];_,first,inv=np.unique(key,return_index=True,return_inverse=True);v=q[first,0]
        C=np.ones((len(v),4));C[:,1]=0;C[:,2]=tint
        s.m.add(mat,V[v],inv.reshape(-1,4),np.stack([s.h.T[q[first,1],0],1-s.h.T[q[first,1],1]],1)*2.4*uvs,s.h.W[v],C=C,weld=v)
        return V
    def ribbon(s,mat,path,nrm,w,W,thick=.0025,edge=None):
        """a strap lying on the body; nrm points away from it"""
        p=np.asarray(path,float);n=np.asarray(nrm,float);n/=np.linalg.norm(n,axis=1,keepdims=True);t=np.gradient(p,axis=0);t/=np.linalg.norm(t,axis=1,keepdims=True);b=np.cross(t,n);w=np.broadcast_to(w,len(p))[:,None]
        P=np.stack([p-b*w/2-n*thick,p-b*w/2+n*thick*.6,p-b*w*.42+n*thick,p+b*w*.42+n*thick,p+b*w/2+n*thick*.6,p+b*w/2-n*thick],1);s.grid(mat,P,W if np.ndim(W)==1 else np.repeat(np.asarray(W)[:,None],6,1),ref=(p-n)[:,None])
    # ---- hair
    def locks(s,mat,roots,nrm,flow,length,width,segs=7,W='head',seed=1,lift=.004,fall=.0,curl=.0,collide=None,tint=(.85,1.1),lanes=4):
        r=np.random.default_rng(seed);w0=s.W(W)
        for i,(p,n) in enumerate(zip(roots,nrm)):
            L=(length[i] if np.ndim(length) else length)*r.uniform(.8,1.15);wd=(width[i] if np.ndim(width) else width)*r.uniform(.8,1.2);q=p.copy();d=flow[i]/np.linalg.norm(flow[i]);pts=[q.copy()];nn=n/np.linalg.norm(n);ph=r.uniform(0,6.3);side=np.cross(d,nn);side/=max(np.linalg.norm(side),1e-6)
            for k in range(segs):
                t=(k+1)/segs;d=d+np.array([0,-fall*(1+1.2*t),0])*(1/segs)+side*np.sin(ph+t*5)*curl/segs*2.2;d/=np.linalg.norm(d);q=q+d*L/segs
                if collide is not None:
                    q0=pts[-1];q=collide(q,lift*(1+.8*np.sin(t*3.1)));e=q-q0;le=np.linalg.norm(e);d=e/max(le,1e-6);q=q0+d*min(le,L/segs*1.15)
                pts.append(q.copy())
            P=np.array(pts);T=np.gradient(P,axis=0);T/=np.maximum(np.linalg.norm(T,axis=1,keepdims=True),1e-9)
            nv=nn[None]*np.ones((segs+1,1))
            if collide is not None:nv=collide(P,None)
            nv=nv-T*(nv*T).sum(1,keepdims=True);nv/=np.maximum(np.linalg.norm(nv,axis=1,keepdims=True),1e-9);tw=r.normal(0,.28);b=np.cross(T,nv);b=b*np.cos(tw)+nv*np.sin(tw)
            taper=np.linspace(1,.62,segs+1)[:,None];G=np.stack([P-b*wd/2*taper,P+nv*wd*.13,P+b*wd/2*taper],1);ln=r.integers(0,lanes)
            u=np.array([ln/lanes+.012,(ln+.5)/lanes,(ln+1)/lanes-.012]);uv=np.stack([np.broadcast_to(u,(segs+1,3)),np.repeat(np.linspace(0.002,.995,segs+1)[:,None],3,1)],-1)
            k0=len(G)*3;I=np.arange(k0).reshape(-1,3);Q=np.concatenate([np.stack([I[:-1,j],I[:-1,j+1],I[1:,j+1],I[1:,j]],-1) for j in(0,1)]);C=np.ones((k0,4));C[:,1]=0;C[:,2]=r.uniform(*tint);NN=np.repeat(nv[:,None]*.8+T[:,None]*-.1,3,1)+np.stack([-b*.45,b*0,b*.45],1);NN/=np.linalg.norm(NN,axis=2,keepdims=True)
            s.m.add(mat,G.reshape(-1,3),Q,uv.reshape(-1,2),np.broadcast_to(w0,(k0,17)).copy(),N=NN.reshape(-1,3),C=C)
    def head_shell(s,off=0.):
        """nearest point outside the head, for hair to lie on"""
        from scipy.spatial import cKDTree
        f=s.h.F['body'][:,:,0];k=s.h.W[f][:,:,IX['head']].mean(1)>.02;k|=(s.h.W[f][:,:,IX['chest']].mean(1)>.5)&(s.h.V[f].mean(1)[:,1]>s.h.B['ua_r'][1,3]-.12);T=tris(f[k]);N=normals(s.h.V,T);v=np.unique(T);kd=cKDTree(s.h.V[v]);V=s.h.V[v];N=N[v]
        def col(q,lift):
            d,i=kd.query(q,k=4)
            n=N[i].mean(-2);n=n/np.linalg.norm(n,axis=-1,keepdims=True)
            if lift is None:return n
            c=V[i].mean(-2);h=((q-c)*n).sum(-1);return q+n*max(0,lift+off-h)
        return col,V,N

    def sph(s,c,A,El,skip_ears=True,smooth=2.5):
        """distance from c to the outside of the head in direction angle A, elevation El (radians)"""
        if 'sph' not in s._r:
            f=s.h.F['body'][:,:,0];w=s.h.W[f][:,:,IX['head']].mean(1)>.03;s._r['sph']=RayMeshIntersector(trimesh.Trimesh(s.h.V,tris(f[w]),process=False))
        d=np.stack([np.sin(A)*np.cos(El),np.sin(El),-np.cos(A)*np.cos(El)],-1);sh=A.shape;D=d.reshape(-1,3);q,ri,_=s._r['sph'].intersects_location(c+D*.6,-D,multiple_hits=False);r=np.full(len(D),.09);r[ri]=.6-np.linalg.norm(q-(c+D*.6)[ri],axis=1)
        return gaussian_filter(r.reshape(sh),smooth,mode='nearest'),d
    def dome(s,mat,c,amap,emap,nu,nv,off,W='head',shape=None,rim=None,edges=(1,1,1,1),closed=False,tint=1.,smooth=2.5,rmin=0.,uv=None,stiff=0):
        """a cap measured off the head"""
        u,v=np.meshgrid(np.linspace(0,1,nu,endpoint=not closed),np.linspace(0,1,nv));A=np.deg2rad(amap(u,v));E=np.deg2rad(emap(u,v));r,d=s.sph(c,A,E,smooth=0. if stiff else smooth)
        if stiff:r=gaussian_filter(maximum_filter(r,stiff,mode='nearest'),smooth,mode='nearest')
        r=np.maximum(r,rmin)+off
        if shape is not None:r=r+shape(u,v,A,E)
        P=c+d*r[...,None];w=s.W(W) if not callable(W) else W(u,v,P);s.grid(mat,P,w,closed=closed,tint=tint,ref=c[None,None],uv=uv)
        if rim:
            for q,i in((P[0],0),(P[-1],1),(P[:,0],2),(P[:,-1],3)):
                if edges[i]:s.tube(rim[0],q,rim[1]*edges[i],w if w.ndim==1 else (w[0] if i==0 else w[-1] if i==1 else w[:,0] if i==2 else w[:,-1]),closed=closed and i<2)
        return P
    def blade(s,mat,bone,y0,y1,w0,w1,t,tip,fuller=.35,edge='blade_edge',n=22,wave=0.,prof=None):
        """double-edged blade with a hollow and ground edges, each face flat-shaded on its own"""
        y=np.linspace(0,1,n)**.9;Y=lerp(y0,y1,y);L=y1-y0;hw=lerp(w0,w1,y)/2
        if prof is not None:hw=hw*prof(y)
        k=np.clip((y1-Y)/tip,0,1);hw=hw*np.where(k<1,np.sqrt(np.clip(1-(1-k)**2,0,1))*.35+.65*k,1);th=t/2*lerp(1,.62,y)*np.where(k<1,.25+.75*k,1)
        ful=np.clip((fuller*1.0+.28-y)/.2,0,1)*(fuller>0)
        for sz in(1,-1):
            for sx in(1,-1):
                ex=np.stack([sx*hw,Y,0*Y],-1);b=np.stack([sx*hw*.70,Y,sz*th*.72],-1);c=np.stack([sx*hw*.30,Y,sz*th*(1.02-.1*ful)],-1);d=np.stack([sx*hw*.24,Y,sz*th*(1-.50*ful)],-1);m=np.stack([0*Y,Y,sz*th*(1.05-.60*ful)],-1)
                rf=s.world(bone,np.stack([0*Y,Y,0*Y],-1))[:,None];W=s.W(bone)
                for q,mm in(((ex,b),edge),((b,c),mat),((c,d),mat),((d,m),mat)):s.grid(mm,s.world(bone,np.stack(q,1)),W,ref=rf)
