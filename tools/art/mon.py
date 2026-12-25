"""Monsters: solid shapes made of distance fields, tubes and shards, put on the bodies of MeBlade or standing alone.
Needs what slim.py needs, and the output of slim.py (argument 1). Each figure carries its own colour table."""
import sys,os,json
import numpy as np
from skimage.measure import marching_cubes
import trimesh
from trimesh.ray.ray_pyembree import RayMeshIntersector
import slim
from slim import raw,one,finish,out,row,weld
A=lambda *q:np.array(q,float)
def lin(h):
    if isinstance(h,str):h=[int(h[i:i+2],16)/255 for i in(0,2,4)]
    h=np.array(h,float);return np.where(h<=.04045,h/12.92,((h+.055)/1.055)**2.4)
def M(base,met=0.,edge=None,wear=0.,glow=None,e=0.,deep=None):
    b=lin(base);return row(b,met,lin(edge) if edge else b*2.2+.02,wear,lin(glow) if glow else [0,0,0],e,lin(deep) if deep else b*.25)
def nz(v):v=np.asarray(v,float);return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def sst(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
# ---------------------------------------------------------------- distance fields
def cap(p,a,b,ra,rb=None):
    a=A(*a);b=A(*b);rb=ra if rb is None else rb;d=b-a;t=np.clip(((p-a)@d)/max(d@d,1e-9),0,1);return np.linalg.norm(p-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
def ell(p,c,r,R=None):
    q=p-A(*c);q=q@R if R is not None else q;r=A(*r);k=np.linalg.norm(q/r,axis=-1);g=np.linalg.norm(q/r**2,axis=-1);return k*(k-1)/np.maximum(g,1e-9)
def box(p,c,h,r=.01,R=None):
    q=p-A(*c);q=np.abs(q@R if R is not None else q)-A(*h)+r;return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
def smin(k,*d):
    o=d[0]
    for x in d[1:]:h=np.clip(.5+.5*(x-o)/k,0,1);o=x+(o-x)*h-k*h*(1-h)
    return o
def cut(a,b,k=.01):return -smin(k,-a,b)
def noise(p,s,seed=0):
    r=np.random.default_rng(seed);o=0
    for i in range(7):d=nz(r.normal(size=3))*s*r.uniform(.6,1.7);o=o+np.sin(p@d+r.uniform(0,6.3)+1.3*np.sin(p@nz(r.normal(size=3))*s*.7+i))
    return o/3.
def cells(p,n,lo,hi,seed=0):
    """distance to the border between cells: for cracks and slabs"""
    from scipy.spatial import cKDTree
    r=np.random.default_rng(seed);c=r.uniform(lo,hi,(n,3));d,_=cKDTree(c).query(p.reshape(-1,3),k=2);return ((d[:,1]-d[:,0])*.5).reshape(p.shape[:-1])
def rot(ax,t):
    ax=nz(ax);K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]);return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def face(d):
    y=nz(d);a=A(0,0,1) if abs(y[2])<.9 else A(1,0,0);x=nz(np.cross(y,a));return np.array([x,y,np.cross(x,y)]).T
# ---------------------------------------------------------------- a figure
class Fig:
    def __init__(s,bones,bind):
        s.bones=list(bones);s.B={b:np.array(bind[b],float).reshape(4,4).T for b in s.bones};s.bind=bind;s.L=[];s.seg={};s.extra={}
    def W(s,w,P):
        n=len(P);o=np.zeros((n,len(s.bones)))
        if callable(w):w=w(P)
        if isinstance(w,np.ndarray):return w
        if isinstance(w,str):o[:,s.bones.index(w)]=1
        elif isinstance(w,dict):
            for k,v in w.items():o[:,s.bones.index(k)]=v
        else:
            soft,names=w
            for k in names:
                d=min_d(P,s.seg[k]);o[:,s.bones.index(k)]=np.exp(-np.maximum(d,0)/soft)
            o/=o.sum(1,keepdims=True)+1e-30;o[o<.04]=0;o/=o.sum(1,keepdims=True)
        return o
    def add(s,P,N,T,mat,w,g=0.,tint=1.,src=None):
        P=np.asarray(P,float);n=len(P);r=mat(P,N) if callable(mat) else np.full(n,mat);W=s.W(w,P)
        i=np.argsort(-W,1)[:,:4];v=np.take_along_axis(W,i,1)
        if v.shape[1]<4:i=np.pad(i,((0,0),(0,4-i.shape[1])));v=np.pad(v,((0,0),(0,4-v.shape[1])))
        v=v/v.sum(1,keepdims=True)
        # a triangle has one material: corners are doubled along the borders
        t=np.sort(r[T],1)[:,1]
        for m in np.unique(t):
            q=T[t==m];u,inv=np.unique(q,return_inverse=True);C=np.ones((len(u),4));C[:,1]=np.broadcast_to(g,n)[u];C[:,2]=np.broadcast_to(tint,n)[u];C[:,3]=m
            s.L.append(dict(P=P[u],N=N[u],C=C,I=i[u],W=v[u],T=inv.reshape(-1,3),new=True))
    def sdf(s,f,lo,hi,h,mat,w,worn=1.,tint=None):
        x=[np.arange(l,u+h,h) for l,u in zip(lo,hi)];G=np.stack(np.meshgrid(*x,indexing='ij'),-1);F=np.concatenate([f(G[i:i+24]) for i in range(0,len(G),24)])
        P,T,_,_=marching_cubes(F,0.);P=P*h+A(*[q[0] for q in x]);e=h*.6
        for _ in range(2): # sit on the true surface
            N=np.stack([f(P+d)-f(P-d) for d in np.eye(3)*e],-1);N=nz(N);P=P-N*np.clip(f(P),-h*.5,h*.5)[:,None]
        e=h*1.6;c=(sum(f(P+d)+f(P-d) for d in np.eye(3)*e)-6*f(P))/e**2;g=np.clip(c*.0105*worn,0,1)
        n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]])
        if (n*N[T[:,0]]).sum()>0:T=T[:,::-1] # engine order: clockwise from outside
        s.add(P,N,T,mat,w,g,1. if tint is None else tint(P))
    def grid(s,P,mat,w,closed=True,g=0.,tint=1.,inside=None):
        nv,nu=P.shape[:2]
        i=np.arange(nv*nu).reshape(nv,nu);j=np.roll(i,-1,1) if closed else i[:,1:];k=i if closed else i[:,:-1]
        T=np.concatenate([np.stack([k[:-1],j[:-1],j[1:]],-1).reshape(-1,3),np.stack([k[:-1],j[1:],k[1:]],-1).reshape(-1,3)]);V=P.reshape(-1,3)
        fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);N=np.zeros_like(V)
        for q in range(3):np.add.at(N,T[:,q],fn)
        ref=P.mean(1,keepdims=True) if inside is None else np.broadcast_to(inside,(1,1,3))
        if (N.reshape(P.shape)*(P-ref)).sum()<0:N=-N
        else:T=T[:,::-1]
        s.add(V,nz(N),T,mat,w,g if np.ndim(g)==0 else np.broadcast_to(np.asarray(g),(nv,nu)).ravel(),tint)
    def tube(s,path,r,mat,w,sides=6,flat=1.,g=0.,tint=1.,up=None):
        p=np.asarray(path,float);n=len(p);t=nz(np.gradient(p,axis=0));a=np.cross(t[0],up if up is not None else [0,1.,.01]);a=a if np.linalg.norm(a)>.1 else np.cross(t[0],[1.,0,0]);a=nz(a);N=[a]
        for i in range(1,n):N.append(nz(N[-1]-t[i]*N[-1].dot(t[i])))
        N=np.array(N);B=np.cross(t,N);an=np.arange(sides)*2*np.pi/sides;rr=np.broadcast_to(r,n)
        s.grid(p[:,None]+rr[:,None,None]*(N[:,None]*np.cos(an)[None,:,None]+B[:,None]*flat*np.sin(an)[None,:,None]),mat,w,g=g,tint=tint)
    def horn(s,p,d,bend,L,r,mat,w,n=12,sides=8,ridge=0.,flat=1.,tw=0.,g=0.):
        t=np.linspace(0,1,n);d=nz(d);b=np.asarray(bend,float);q=[np.asarray(p,float)]
        for i in range(1,n):v=nz(d+b*t[i]);v=rot(d,tw*t[i])@v if tw else v;q.append(q[-1]+v*L/(n-1))
        rr=r*(1-t)**.75*(1+ridge*np.cos(np.arange(n)*np.pi))+.0008;s.tube(q,rr,mat,w,sides,flat,g=np.clip(g+t*.3*(ridge>0)+(ridge>0)*.6*(np.arange(n)%2==0),0,1)[:,None] if ridge or g else 0.);return np.array(q)
    def shard(s,p,r,L,d,mat,w,n=5,low=.2,seed=0,g=.0):
        """a crystal with flat sides"""
        z=np.random.default_rng(seed);R=face(d);an=np.arange(n)*2*np.pi/n+z.uniform(0,6);k=z.uniform(.78,1.15,n)
        c=np.stack([np.cos(an)*k,0*an,np.sin(an)*k],-1)*r;pts=np.concatenate([c*.55-[0,L*low*.4,0],c+[0,L*low,0],c*.55+[0,L*.72,0],[[0,L,0]]]);s.hull(np.asarray(p)+pts@R.T,mat,w,g)
    def hull(s,pts,mat,w,g=0.):
        h=trimesh.convex.convex_hull(np.asarray(pts,float));P=h.vertices[h.faces].reshape(-1,3);N=np.repeat(h.face_normals,3,0);T=np.arange(len(P)).reshape(-1,3)[:,::-1];s.add(P,N,T,mat,w,g)
    def take(s,f,recolor=None,bone=None,xf=None,keep=None,move=None):
        """a finished piece of MeBlade: a body, a crown, wings, or a weapon hung on a bone"""
        h,G=raw(f);q=one(G)['stuff'];R=np.round(q['C'][:,3]*255).astype(int);T=q['T'][:,:]
        if keep is not None:
            k=keep(q,R);T=T[k[T].all(1)]
        if recolor:
            m={i:row_of(recolor(np.array(slim.NEW[i]))) for i in np.unique(R)};R=np.array([m[i] for i in R])
        P,N=q['P'].astype(float),q['N'].astype(float);C=q['C'].copy();C[:,3]=R;I,W=q['I'].copy(),q['W'].copy()
        if xf is not None:P=P@xf[:3,:3].T+xf[:3,3];N=nz(N@np.linalg.inv(xf[:3,:3]))
        if bone:
            B=s.B[bone];P=P@B[:3,:3].T+B[:3,3];N=nz(N@np.linalg.inv(B[:3,:3]));I=np.zeros_like(I);I[:,0]=s.bones.index(bone);W=np.zeros_like(W);W[:,0]=1
        if move:P=move(P)
        u,inv=np.unique(T,return_inverse=True);s.L.append(dict(P=P[u],N=N[u],C=C[u],I=I[u],W=W[u],T=inv.reshape(-1,3),new=False));return h
    def save(s,name,lods,sc=1.,ao=.30,**kw):
        n=0;T=[]
        for q in s.L:T.append(q['T']+n);n+=len(q['P'])
        o={k:np.concatenate([q[k] for q in s.L]).astype(float) for k in'PNCW'};o['I']=np.concatenate([q['I'] for q in s.L]).astype(int);o['T']=np.concatenate(T)
        fresh=np.concatenate([np.full(len(q['P']),q['new']) for q in s.L]);P,N=o['P'],o['N'];uu,vv=np.unique(np.round(o['C'][:,3]),return_inverse=True);slim.NEW[:]=[slim.NEW[int(k)] for k in uu];o['C'][:,3]=vv/255.
        R=RayMeshIntersector(trimesh.Trimesh(P,o['T'],process=False));r=np.random.default_rng(1);D=nz(r.normal(size=(40,3)));hit=np.zeros(len(P));wt=np.zeros(len(P))
        for d in D:
            c=N@d;k=c>.08;i=np.nonzero(k)[0]
            if len(i):
                loc,ri,_=R.intersects_location(P[i]+N[i]*.004,np.broadcast_to(d,(len(i),3)),multiple_hits=False);l=np.linalg.norm(loc-P[i[ri]],axis=1);b=np.zeros(len(i));b[ri]=np.clip(1-l/ao,0,1)**.5;hit[i]+=b*c[i]
            wt[i]+=c[i]
        a=np.clip(1-hit/np.maximum(wt,1e-6),0,1)**1.1;o['C'][:,0]=np.where(fresh,a,np.minimum(o['C'][:,0],a**.6))
        o['C'][:,2]=np.clip(o['C'][:,2],0,1);o['U']=np.zeros((len(P),2));o['A']=np.zeros((len(P),4));o['A'][:,3]=1
        for k in'PNAUCW':o[k]=o[k].astype(np.float32)
        raw_n=len(o['T']);G,e,c=finish({'stuff':weld(o)},lods);ex={'bones':s.bones,'bind':{b:[float(x) for x in s.B[b].T.ravel()] for b in s.bones},'scale':sc,'two':False}|s.extra|kw
        q=G['stuff'];r=np.round(q['C'][:,3]*255).astype(int);u=np.unique(r);q['C'][:,3]=np.searchsorted(u,r)/255.;ex['pal']=[slim.NEW[i] for i in u]
        out('f_'+name,G,ex);print('%-10s'%name,raw_n,c,len(u),'rows',[round(x*1000,1) for x in e],'high %.2f'%(P[:,1].max()*sc),flush=True)
def row_of(q):return row(q[0:3],q[3],q[4:7],q[7],q[8:11],q[11],q[12:15])
def min_d(P,L):return np.min([cap(P,*q) for q in L],0)
def dye(hue=None,sat=1.,val=1.,keep=None,mix=None,glow=None):
    """turns the colours of a finished piece"""
    import colorsys
    def one_(c,g=False):
        c=np.maximum(np.array(c,float),0);m=max(c.max(),1e-6);h,s_,v=colorsys.rgb_to_hsv(*(c/m));k=hue(h,s_,m) if callable(hue) else (h if hue is None else hue);r=np.array(colorsys.hsv_to_rgb(k%1,min(1,s_*sat),1.))*m*val
        return r if mix is None else r*(1-mix[1])+lin(mix[0])*r.max()*mix[1]*1.4
    def f(q):
        if q[0]<-.4 or (q[8:11]*q[11]).max()>.02:
            q=q.copy()
            if glow is not None and q[0]>-.4:q[8:11]=lin(glow)*max(q[8:11].max(),.4);q[0:3]=lin(glow)*q[0:3].max()
            return q
        q=q.copy();q[0:3]=one_(q[0:3]);q[4:7]=one_(q[4:7]);q[12:15]=one_(q[12:15]);return q
    return f
# ---------------------------------------------------------------- people-shaped monsters
def person(src='guard',f=False):
    h,_=raw('/tmp/bk3/%s.bin'%src);g=Fig(h['bones'],h['bind']);g.extra={k:h[k] for k in('wr','sh','fa')};o=lambda b:g.B[b][:3,3];J={}
    for s in'rl':
        J['sh'+s],J['el'+s],J['hp'+s],J['kn'+s],J['an'+s],J['hd'+s]=[o(b+'_'+s) for b in('ua','fa','th','sn','ft','hd')];J['wr'+s]=J['el'+s]-nz(g.B['fa_'+s][:3,1])*h['wr'][0];J['to'+s]=J['an'+s]+A(0,-.045,-.17)
    J['pel'],J['che'],J['nec']=o('pelvis'),o('chest'),o('head');J['hc']=J['nec']+A(0,.156,-.046);g.J=J
    g.seg={'pelvis':[(J['pel']-A(0,.07,0),J['pel']+A(0,.08,0),.09)],'chest':[(J['che']+A(0,.10,0),J['che']+A(0,.27,0),.10),(J['shl'],J['shr'],.04)],'head':[(J['nec']+A(0,.06,0),J['hc'],.07)]}
    for s in'rl':g.seg|={'ua_'+s:[(J['sh'+s],J['el'+s],.04)],'fa_'+s:[(J['el'+s],J['wr'+s],.035)],'hd_'+s:[(J['wr'+s],J['hd'+s],.03)],'th_'+s:[(J['hp'+s],J['kn'+s],.06)],'sn_'+s:[(J['kn'+s],J['an'+s],.045)],'ft_'+s:[(J['an'+s],J['to'+s],.04)]}
    return g
ALL=['pelvis','chest','head']+[b+s for b in('ua_','fa_','hd_','th_','sn_','ft_') for s in'rl']
def body(J,p,th=1.,arm=1.,leg=1.,belly=1.,k=.05,shw=1.,hand=1.,foot=1.,deep=1.):
    pc=J['che'];d=[cap(p,J['pel']+A(0,-.03,0),J['pel']+A(0,.10,0),.112*belly,.100*belly),ell(p,pc+A(0,.17,-.005),(.150*th*shw,.185,.108*th*deep)),cap(p,J['shl'],J['shr'],.062*th),cap(p,J['nec']+A(0,-.05,.0),J['nec']+A(0,.07,-.02),.050*th,.046*th)]
    for s in'rl':
        d+=[cap(p,J['sh'+s],J['el'+s],.056*arm,.040*arm),cap(p,J['el'+s],J['wr'+s],.044*arm,.030*arm),cap(p,J['hp'+s],J['kn'+s],.084*leg,.055*leg),cap(p,J['kn'+s],J['an'+s],.058*leg,.036*leg),cap(p,J['an'+s]+A(0,-.03,.03),J['to'+s],.040*foot,.030*foot)]
    return smin(k,*d)
def fingers(g,s,mat,L=.13,r=.013,n=4,spread=.022,curl=.7,claw=None):
    J=g.J;w=J['wr'+s];d=nz(J['hd'+s]-w);sg=1 if s=='r' else -1;B=g.B['hd_'+s];y=nz(B[:3,1])*-1;palm=nz(np.cross(y,d))*sg
    g.sdf(lambda p:ell(p,w+d*.055,(.040,.056,.022),face(d)@rot((0,1,0),0)),w+d*.05-.09,w+d*.05+.09,.008,mat,'hd_'+s)
    for i in range(n):
        k=(i-(n-1)/2);b=w+d*.085+y*k*spread;t=np.linspace(0,1,9);q=[b]
        for j in range(1,9):v=nz(d+y*k*.12+palm*curl*t[j]**1.2*1.5);q.append(q[-1]+v*L/8)
        g.tube(q,r*(1.05-t**2*.98)*(1+.16*np.cos(t*12.5)),claw or mat,'hd_'+s,6)
    q=[w+d*.03-y*.03];
    for j in range(6):q.append(q[-1]+nz(d*.6-y*.5+palm*(.3+.12*j))*L*.12)
    g.tube(q,r*np.linspace(1.1,.1,7),claw or mat,'hd_'+s,6)
def rags(g,mat,y0,y1,r0,r1,n=11,seed=0,split=.6,W=None,back=0.,z=0.,tint=1.):
    """a torn skirt: long strips round the hips that follow the legs"""
    r=np.random.default_rng(seed)
    def Wf(P):
        o=np.zeros((len(P),len(g.bones)));u=sst(-.10,.10,P[:,0]);d=sst(y0,y0-.35,P[:,1])*.75;o[:,g.bones.index('pelvis')]=1-d;o[:,g.bones.index('th_r')]=d*u;o[:,g.bones.index('th_l')]=d*(1-u);return o
    for i in range(n):
        a=2*np.pi*(i+r.uniform(-.2,.2))/n;L=(y0-y1)*r.uniform(split,1.);wd=2*np.pi/n*1.45;t=np.linspace(0,1,7)[:,None];e=np.linspace(-.5,.5,5)[None]*wd*(1-.55*t**2.2);rr=(r0+(r1-r0)*t**.8)*(1+.05*np.cos(e*30+i));aa=a+e
        P=np.stack([np.sin(aa)*rr,y0-L*t-.03*np.abs(e)/wd*0+0*aa,-np.cos(aa)*rr*.82+z],-1);g.grid(P,mat,W or Wf,closed=False,tint=tint*r.uniform(.8,1.1),inside=A(0,y0-L/2,z))
def eyes(g,mat,c,dx,dy,dz,r,w='head',slant=.3,long_=1.8):
    for sg in(1,-1):g.sdf(lambda p:ell(p,c+A(sg*dx,dy,dz),(r*long_,r*.8,r*.8),rot((0,0,1),sg*slant)),c+A(sg*dx,dy,dz)-r*2.5,c+A(sg*dx,dy,dz)+r*2.5,r*.42,mat,w,0)
def ring(g,c,R,r,mat,w,n=.0,ax=(0,0,1),sides=6,seg=28,g_=0.):
    t=np.arange(seg)*2*np.pi/seg;F=face(ax);P=c+(np.cos(t)[:,None]*F[:,0]+np.sin(t)[:,None]*F[:,2])*R
    an=np.arange(sides)*2*np.pi/sides;o=nz(P-c);Q=P[:,None]+r*(np.cos(an)[None,:,None]*o[:,None]+np.sin(an)[None,:,None]*F[:,1]);Q=np.concatenate([Q,Q[:1]]);g.grid(Q,mat,w,g=g_)
def vine(g,path,r,mat,thorn,w,seed=0,every=.05,tl=.03):
    path=np.asarray(path,float);g.tube(path,r,mat,w,6);q=np.random.default_rng(seed);rr=np.broadcast_to(r,len(path));L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))])
    for s_ in np.arange(every*.5,L[-1],every):
        p=np.array([np.interp(s_,L,path[:,i]) for i in range(3)]);d=nz(q.normal(size=3));g.horn(p,d,(0,.3,0),tl*q.uniform(.6,1.2),np.interp(s_,L,rr)*.7,thorn,w,4,4)
def rose(g,c,d,R,mat,mat2,w,seed=0):
    q=np.random.default_rng(seed);F=face(d)
    for k,(n,rr,h,op) in enumerate(((3,.30,.42,.15),(4,.55,.36,.35),(5,.80,.26,.70),(6,1.0,.10,1.15))):
        for i in range(n):
            a=2*np.pi*i/n+k*.7+q.uniform(-.1,.1);u,v=np.meshgrid(np.linspace(-1,1,6),np.linspace(0,1,5));aa=a+u*np.pi/n*1.35*(1-.18*v**3);r_=rr*(.35+.65*v**.7)+.05*op*v**4;y=h*np.sin(v*1.5)*1.3-.35*op*v**3-.06*np.abs(u)**3*v
            P=c+R*np.stack([np.cos(aa)*r_,y,np.sin(aa)*r_],-1)@F.T;g.grid(P,mat if (i+k)%2 else mat2,w,closed=False,g=np.where(v>.9,.6,0),inside=c-nz(d)*R*.5+0*c)
def helm(g,c,mat,dark,eye,S=1.,beak=.03,slit=.010,brow=.02,jaw=1.,ridge=.012,eyew=.055,h=.006,wd=1.):
    r=A(.098*wd,.125,.118)*S;sl=lambda p:np.abs(p[...,1]-c[1]-.004*S-.25*np.abs(p[...,0]-c[0])+.006)-slit*S
    def f(p):
        q=p-c;d=smin(.02*S,ell(p,c+A(0,.012*S,.0),r),cap(p,c+A(0,-.045*S,-.055*S),c+A(0,-.10*S*jaw,-.070*S),.062*S*wd,.042*S*wd));d=smin(.018*S,d,cap(p,c+A(0,.05*S,-.105*S),c+A(0,-.10*S*jaw,-.112*S-beak*S),.014*S,.012*S));d=smin(.012*S,d,cap(p,c+A(0,-.02*S,-.11*S),c+A(0,.13*S,.03*S),ridge*S+.001,ridge*S))
        for sg in(1,-1):d=smin(.014*S,d,cap(p,c+A(sg*.012,.018,-.118)*S,c+A(sg*.088*wd,.045+brow,-.060)*S,.013*S,.011*S))
        return cut(d,np.maximum(np.maximum(sl(p),np.abs(q[...,0])-eyew*S*wd),q[...,2]+.05*S),.006)
    g.sdf(f,c-A(.15,.20,.21)*S,c+A(.15,.18,.16)*S,h*S,mat,'head',1.3)
    g.sdf(lambda p:ell(p,c+A(0,.005,.004)*S,r*.90),c-r*1.0,c+r*1.0,.013*S,dark,'head',0)
    for sg in(1,-1):
        t=np.linspace(.12,.94,8);P=np.stack([c[0]+sg*t*eyew*S*wd,c[1]+S*(.25*t*eyew*wd-.003),c[2]-S*np.sqrt(np.maximum(.0,1-(t*eyew*wd/.098)**2))*.107],-1);g.tube(P,.0085*S*np.sin(np.linspace(.4,2.85,8))**.7,eye,'head',6)
WD='/tmp/bk3/'
