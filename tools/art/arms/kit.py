"""A small set of shapes for weapons, armour and jewels: blades, plates, bent horns, petals, stones.
Everything is a part: points, triangles, a colour by name and three tones (light, worn edge, tint). y is up, -z the front."""
import numpy as np, mapbox_earcut as earcut
from math import pi,sin,cos,tau
R=np.random.default_rng(7)
V=lambda *a:np.array(a,float)
def rot(ax,a):
    c,s=cos(a),sin(a);return {'x':np.array([[1,0,0],[0,c,-s],[0,s,c]]),'y':np.array([[c,0,s],[0,1,0],[-s,0,c]]),'z':np.array([[c,-s,0],[s,c,0],[0,0,1]])}[ax]
class Mesh:
    """Parts under one roof. Each: P, T, colour, g (edge), r (light), b (tint), bone, crease"""
    def __init__(s):s.L=[]
    def add(s,P,T,col,g=None,r=None,b=None,crease=38,bone=0):
        P=np.asarray(P,float).reshape(-1,3);T=np.asarray(T,int).reshape(-1,3);n=len(P);f=lambda x,d:np.full(n,d,float) if x is None else np.broadcast_to(np.asarray(x,float),(n,)).copy()
        s.L.append(dict(P=P,T=T,col=col,g=f(g,0),r=f(r,1),b=f(b,1),crease=crease,bone=bone));return s
    def put(s,o,at=(0,0,0),M=None,k=1.,bone=None,col=None):
        """another mesh, turned, sized and moved"""
        A=np.eye(3) if M is None else np.asarray(M);A=A*(np.asarray(k) if np.ndim(k)==0 else np.asarray(k)[None,:]);fl=np.linalg.det(A)<0
        for q in o.L:
            q=dict(q);q['P']=q['P']@A.T+np.asarray(at,float)
            if 'N' in q:q['N']=q['N']@np.linalg.inv(A);q['N']=q['N']/(np.linalg.norm(q['N'],axis=1)[:,None]+1e-12)
            if fl:q['T']=q['T'][:,::-1]
            if bone is not None:q['bone']=bone
            if col:q['col']=col.get(q['col'],q['col'])
            s.L.append(q)
        return s
    def turn(s,ax,a):return Mesh().put(s,M=rot(ax,a))
    def move(s,*a):return Mesh().put(s,a)
    def size(s,k):return Mesh().put(s,k=k)
    def flip(s,ax=0):
        k=[1,1,1];k[ax]=-1;return Mesh().put(s,k=k)
    def __add__(s,o):
        m=Mesh();m.L=s.L+o.L;return m
    def tris(s):return sum(len(q['T']) for q in s.L)
    def box(s):P=np.concatenate([q['P'] for q in s.L]);return P.min(0),P.max(0)
def out(P,T,w):
    """triangles turned so that they look along w (one way, or one for every triangle)"""
    P=np.asarray(P,float);T=np.asarray(T,int);n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);d=(n*(w(P[T].mean(1)) if callable(w) else np.asarray(w,float))).sum();return T if d>=0 else T[:,::-1]
def one(*a,**k):return Mesh().add(*a,**k)
def grid(n,m,close=False):
    T=[]
    for i in range(n-1):
        for j in range(m if close else m-1):
            a=i*m+j;b=i*m+(j+1)%m;T+=[[a,a+m,b],[b,a+m,b+m]]
    return T
def bez(*p,n=12):
    """a smooth way through a few points (Catmull-Rom)"""
    p=np.asarray(p,float);q=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]);t=np.linspace(0,len(p)-1,n);i=np.minimum(t.astype(int),len(p)-2);u=(t-i)[:,None];a,b,c,d=q[i],q[i+1],q[i+2],q[i+3]
    return .5*(2*b+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3)
def frames(p,up=(0,0,1)):
    d=np.gradient(p,axis=0);d/=np.linalg.norm(d,axis=1)[:,None]+1e-9;u=np.asarray(up,float);o=[]
    for v in d:
        u=u-v*(u@v);n=np.linalg.norm(u)
        if n<1e-4:u=np.cross(v,[1,0,.01]);n=np.linalg.norm(u)
        u=u/n;o.append(np.stack([np.cross(u,v),v,u]))
    return np.array(o)
def tube(path,rad,col,k=8,flat=1.,crease=60,g=None,b=None,cap=True,twist=0.,up=(0,0,1)):
    """a rope, horn or body along a way; rad: number, list or function of 0..1"""
    p=np.asarray(path,float);n=len(p);t=np.linspace(0,1,n);r=np.array([rad(x) for x in t]) if callable(rad) else np.interp(t,np.linspace(0,1,np.size(rad)),np.atleast_1d(rad)) if np.size(rad)>1 else np.full(n,float(rad))
    F=frames(p,up);a=np.arange(k)/k*tau;P=[]
    for i in range(n):P.append(p[i]+r[i]*(np.cos(a+twist*t[i])[:,None]*F[i,0]+np.sin(a+twist*t[i])[:,None]*F[i,2]*flat))
    P=np.concatenate(P);T=grid(n,k,True)
    if cap:
        for e,i in((0,0),(n-1,(n-1)*k)):
            P=np.vstack([P,p[e]]);c=len(P)-1
            for j in range(k):T.append([c,i+j,i+(j+1)%k] if e==0 else [c,i+(j+1)%k,i+j])
    gg=None if g is None else np.concatenate([np.full(k,g(x) if callable(g) else g) for x in t]+([[0,0]] if cap else []))
    bb=None if b is None else np.concatenate([np.full(k,b(x) if callable(b) else b) for x in t]+([[b(0),b(1)]] if cap and callable(b) else [[1,1]] if cap else []))
    return one(P,out(P,T,lambda c:c-p[np.argmin(np.linalg.norm(c[:,None]-p[None],axis=2),1)]),col,g=gg,b=bb,crease=crease)
def lathe(prof,col,k=12,crease=35,g=None):
    """turned round y: [[radius, height], ...]"""
    q=np.asarray(prof,float);a=np.arange(k)/k*tau;P=np.concatenate([np.stack([r*np.cos(a),np.full(k,y),r*np.sin(a)],1) for r,y in q]);T=np.array(grid(len(q),k,True))
    gg=None if g is None else np.repeat(np.broadcast_to(g,len(q)),k);return one(P,out(P,T,lambda c:c*[1,0,1]),col,g=gg,crease=crease)
def ring(r,w,col,k=24,m=6,flat=1.,arc=tau,start=0.,g=None):
    """a hoop in the xy plane"""
    n=k+(0 if arc>=tau else 1);t=start+np.arange(n)/k*arc;c=np.stack([np.cos(t),np.sin(t),0*t],1);a=np.arange(m)/m*tau;ww=np.broadcast_to(w,n) if np.ndim(w)<2 else w
    P=np.concatenate([c[i]*(r+ww[i]*cos_)+V(0,0,1)*ww[i]*sin_*flat for i in range(n) for cos_,sin_ in [(None,None)]] if False else [c[i][None]*(r+ww[i]*np.cos(a))[:,None]+V(0,0,1)[None]*(ww[i]*np.sin(a)*flat)[:,None] for i in range(n)])
    T=[]
    for i in range(k if arc>=tau else k):
        for j in range(m):
            A=i*m+j;B=i*m+(j+1)%m;C=((i+1)%n)*m+j;D=((i+1)%n)*m+(j+1)%m;T+=[[A,C,B],[B,C,D]]
    return one(P,out(P,T,lambda q:q-r*(q*[1,1,0])/(np.linalg.norm(q*[1,1,0],axis=1)[:,None]+1e-9)),col,g=g,crease=50)
def ball(r,col,k=10,n=7,sq=(1,1,1)):
    t=np.linspace(0,pi,n);return lathe([[max(r*sin(x),1e-5),-r*cos(x)] for x in t],col,k,crease=70).size(sq)
def gem(r,h,col,k=6,low=None):
    """a cut stone, tip along y"""
    low=h if low is None else low;return lathe([[1e-5,-low],[r,0],[r*.72,h*.45],[1e-5,h]],col,k,crease=8,g=[0,0,0,0])
def inset(O,d):
    """an outline drawn in by d; corners keep their sharpness within reason"""
    n=len(O);a=O-np.roll(O,1,0);b=np.roll(O,-1,0)-O;a/=np.linalg.norm(a,axis=1)[:,None]+1e-12;b/=np.linalg.norm(b,axis=1)[:,None]+1e-12;na=np.stack([-a[:,1],a[:,0]],1);nb=np.stack([-b[:,1],b[:,0]],1);m=na+nb;m/=np.linalg.norm(m,axis=1)[:,None]+1e-9;c=np.clip((m*na).sum(1),.45,1);return O+m*(d/c)[:,None]
def area(O):x,y=O.T;return .5*(x@np.roll(y,-1)-y@np.roll(x,-1))
def cut(O):
    O=np.asarray(O,float);return earcut.triangulate_float64(O,np.array([len(O)],np.uint32)).reshape(-1,3).astype(int)
def plate(O,t,col,bevel=.008,edge=None,bend=None,both=True,step=.35):
    """a cut sheet with slanted rims; edge: colour of the rim, bend: (x,y) -> z"""
    O=np.asarray(O,float);O=O if area(O)>0 else O[::-1];n=len(O);I=inset(O,bevel);zf=(lambda q:np.array([bend(x,y) for x,y in q])) if bend else (lambda q:np.zeros(len(q)));Tc=cut(I);m=Mesh()
    L=lambda q,z:np.column_stack([q,zf(q)+z]);rows=[L(O,-t*step),L(I,-t)];P=np.vstack(rows)
    i=np.arange(n);j=(i+1)%n;rim=np.vstack([np.column_stack([i,i+n,j]),np.column_stack([j,i+n,j+n])])
    m.add(P,out(P,rim,(0,0,-1)),edge or col,g=np.r_[np.ones(n),np.zeros(n)]);m.add(rows[1],out(rows[1],Tc,(0,0,-1)),col)
    if both:
        B=[L(O,t*step),L(I,t)];m.add(np.vstack(B),out(np.vstack(B),rim,(0,0,1)),edge or col,g=np.r_[np.ones(n),np.zeros(n)]);m.add(B[1],out(B[1],Tc,(0,0,1)),col)
        W=np.vstack([rows[0],B[0]]);D=np.roll(O,-1,0)-O;D=np.column_stack([D[:,1],-D[:,0],0*D[:,0]]);m.add(W,out(W,np.vstack([np.column_stack([i,j,i+n]),np.column_stack([j,j+n,i+n])]),np.vstack([D,D])),edge or col,g=1.)
    return m
def leaf(path,wid,col,fold=.3,thick=.004,mid=None,up=(0,0,1),n=None,rim=None,g=1.):
    """a petal, feather or thin blade along a way: wid by 0..1, folded along the middle"""
    p=np.asarray(path,float);n=len(p);t=np.linspace(0,1,n);w=np.array([wid(x) for x in t]) if callable(wid) else np.interp(t,np.linspace(0,1,len(wid)),wid);F=frames(p,up);P=[];G=[];m=5
    for i in range(n):
        a,c=F[i,0]*w[i],F[i,2]
        for x,z in((-1,-fold*w[i]),(-.72,-fold*w[i]*.62),(0,thick),(.72,-fold*w[i]*.62),(1,-fold*w[i])):P.append(p[i]+a*x+c*z)
        G+=[g,0,0,0,g]
    P=np.array(P);T=np.array(grid(n,m));T=out(P,T,np.repeat(np.repeat(F[:-1,2],m-1,0),2,0));Q=P-np.repeat(F[:,2],m,0)*thick*1.6;N=len(P);bb=np.repeat(np.linspace(.80,1.12,n),m)
    M=Mesh();sel=np.tile(np.array([True,True,False,False,False,False,True,True]),n-1)
    if rim:M.add(P,T[sel],rim,g=0,b=bb);M.add(P,T[~sel],col,g=0,b=bb)
    else:M.add(P,T,col,g=G,b=bb)
    M.add(Q,T[:,::-1],col,b=.8)
    if mid:
        a,b=ribbon(p+F[:,2]*(thick*1.7),F,np.maximum(w*.10,.0015),thick*.7);M.add(a,out(a,b,np.repeat(np.repeat(F[:-1,2],2,0),2,0)),mid)
    return M
def ribbon(p,F,w,h):
    n=len(p);P=np.concatenate([[p[i]-F[i,0]*w[i],p[i]+F[i,2]*h,p[i]+F[i,0]*w[i]] for i in range(n)]);return P,grid(n,3)
def blade(ys,wl,wr,t,col,edge,core=None,ridge=.42,bend=None,tip=True,wave=None):
    """a two-edged blade standing on y. wl, wr: half widths to the left and right at the heights ys; edge: colour of the ground rims; core: colour of the middle groove"""
    ys=np.asarray(ys,float);n=len(ys);f=lambda q:np.array([q(x) for x in np.linspace(0,1,n)]) if callable(q) else np.interp(np.linspace(0,1,n),np.linspace(0,1,np.size(q)),q);wl,wr=f(wl),f(wr);cx=f(bend) if bend is not None else np.zeros(n);tt=np.full(n,t) if not callable(t) else f(t);tt=np.minimum(tt,np.maximum(np.maximum(wl,wr)*.5,.0004))
    M=Mesh();s=.12
    for sg in(-1,1):
        P=np.concatenate([[[cx[i]-wl[i],ys[i],0],[cx[i]-wl[i]*(1-ridge),ys[i],sg*tt[i]],[cx[i]-wl[i]*s,ys[i],sg*tt[i]],[cx[i],ys[i],sg*tt[i]*(.35 if core else 1.12)],[cx[i]+wr[i]*s,ys[i],sg*tt[i]],[cx[i]+wr[i]*(1-ridge),ys[i],sg*tt[i]],[cx[i]+wr[i],ys[i],0]] for i in range(n)]);T=out(P,grid(n,7),(0,0,sg));k=np.tile(np.repeat(np.arange(6),2),n-1);bb=np.repeat(np.linspace(.84,1.1,n),7)
        M.add(P,T[(k==0)|(k==5)],edge,b=bb,g=np.tile([1,0,0,0,0,0,1],n),crease=20);M.add(P,T[(k==1)|(k==4)],col,b=bb,crease=20);M.add(P,T[(k==2)|(k==3)],core or col,b=1 if core else bb,crease=20)
    return M
def grip(y0,y1,r,col,wrap,k=8,n=7,sq=1.):
    """a handle bound crosswise"""
    m=lathe([[r*.92,y0],[r*1.04,(y0+y1)/2],[r*.92,y1]],col,k)
    L=y1-y0
    for s in(1,-1):
        t=np.linspace(0,1,n*5);a=t*n*pi*s;m=m+tube(np.column_stack([np.cos(a)*r*1.03,y0+L*t,np.sin(a)*r*1.03]),r*.13,wrap,k=4,cap=False)
    return m.size((1,1,sq))
def spike(a,b,r,col,k=6,tipc=None):return tube(np.linspace(a,b,4),[r,r*.8,r*.45,.0006],col,k=k,crease=30)
def star(n,r,q,ph=0.):a=ph+np.arange(2*n)/(2*n)*tau;s=np.where(np.arange(2*n)%2==0,r,q);return np.column_stack([np.cos(a)*s,np.sin(a)*s])
def oval(rx,ry,n=20,ph=0.):a=ph+np.arange(n)/n*tau;return np.column_stack([np.cos(a)*rx,np.sin(a)*ry])
def curve2(*p,n=24,close=False):
    p=[(*q,0) for q in p];return bez(*(p+[p[0]] if close else p),n=n)[:-1 if close else None,:2]
def around(o,n,ax='z',arc=tau,start=0.,both=False):
    m=Mesh()
    for i in range(n):m.put(o,M=rot(ax,start+arc*(i/(n-1 if both else n))))
    return m
def mirror(o):return o+o.flip(0)
