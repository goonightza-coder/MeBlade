"""Flesh: muscles melt into one skin (rounded cones, smoothly joined), patterns are cut into it along true lines, plates of armour lie on it."""
from kit import *
from skimage import measure
def cone(P,a,b,ra,rb,sq=(1,1,1)):
    """distance to a rounded cone from a to b; sq flattens it"""
    sq=np.asarray(sq,float);P=P/sq;a=np.asarray(a,float)/sq;b=np.asarray(b,float)/sq;d=b-a;t=np.clip(((P-a)@d)/max(d@d,1e-9),0,1);return (np.linalg.norm(P-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t))*sq.min()
class Flesh:
    def __init__(s,k=.05):s.L=[];s.k=k
    def add(s,a,b,ra,rb=None,sq=(1,1,1),k=None,cut=False):s.L.append((a,b,ra,ra if rb is None else rb,sq,k or s.k,cut));return s
    def way(s,W,R,**q):
        W=np.asarray(W,float);R=np.interp(np.linspace(0,1,len(W)),np.linspace(0,1,len(R)),R)
        for i in range(len(W)-1):s.add(W[i],W[i+1],R[i],R[i+1],**q)
        return s
    def d(s,P):
        """both sides are the same"""
        P=np.asarray(P,float)*1.;P[...,0]=np.abs(P[...,0]);o=None
        for a,b,ra,rb,sq,k,c in s.L:
            q=cone(P,a,b,ra,rb,sq)
            if o is None:o=q;continue
            if c:h=np.clip(.5-.5*(o+q)/k,0,1);o=o*(1-h)-q*h+k*h*(1-h)
            else:h=np.clip(.5+.5*(o-q)/k,0,1);o=o*(1-h)+q*h-k*h*(1-h)
        return o
    def n(s,P,e=.004):
        g=np.stack([s.d(P+V(*[e*(i==j) for j in range(3)]))-s.d(P-V(*[e*(i==j) for j in range(3)])) for i in range(3)],-1);return g/(np.linalg.norm(g,axis=-1)[...,None]+1e-9)
    def skin(s,lo,hi,h):
        lo,hi=V(*lo),V(*hi);ax=[np.arange(l,u+h,h) for l,u in zip(lo,hi)];sh=[len(a) for a in ax];D=np.empty(sh,np.float32)
        for i,x in enumerate(ax[0]):D[i]=s.d(np.stack(np.broadcast_arrays(x,*np.meshgrid(ax[1],ax[2],indexing='ij')),-1))
        P,T,_,_=measure.marching_cubes(D,0.,spacing=(h,)*3);P=P+lo
        for _ in range(3):P=P-s.n(P)*s.d(P)[:,None]*.9 # onto the true skin
        return P,out_closed(P,T)
    def hit(s,o,d,far=1.2):
        """where a ray meets the skin"""
        o=np.atleast_2d(np.asarray(o,float));d=np.broadcast_to(np.asarray(d,float),o.shape);t=np.zeros(len(o))
        for _ in range(60):t+=np.clip(s.d(o+d*t[:,None]),-.05,.2)*.85
        return o+d*np.minimum(t,far)[:,None]
def out_closed(P,T):a,b,c=P[T[:,0]],P[T[:,1]],P[T[:,2]];return T if (np.cross(a,b)*c).sum()>0 else T[:,::-1]
def split(P,T,f,Z,z):
    """cuts the triangles along f=0; where f>0 they belong to zone z. Z: zone of every triangle"""
    F=f(P);F=np.where(np.abs(F)<1e-5,1e-5,F);s=F[T]>0;m=s.sum(1);P=list(P);out_=[T[m==0]];oz=[Z[m==0]];out_.append(T[m==3]);oz.append(np.full((m==3).sum(),z));E={};nt=[];nz=[]
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in E:t=F[a]/(F[a]-F[b]);E[k]=len(P);P.append(P[a]*(1-t)+P[b]*t)
        return E[k]
    for i in np.flatnonzero((m==1)|(m==2)):
        t=T[i];one_=m[i]==1;j=int(np.flatnonzero(s[i]==one_)[0]);a,b,c=t[j],t[(j+1)%3],t[(j+2)%3];ab,ac=mid(a,b),mid(a,c);za,zo=(z,Z[i]) if one_ else (Z[i],z);nt+=[[a,ab,ac],[ab,b,c],[ab,c,ac]];nz+=[za,zo,zo]
    if nt:out_.append(np.array(nt));oz.append(np.array(nz))
    return np.array(P),np.vstack(out_).astype(int),np.concatenate(oz)
def dress(fl,P,T,zones,shade=None,ao=.07):
    """zones: [(colour, None)] first, then [(colour, field), ...]. Gives a mesh with the shade of the hollows painted in"""
    Z=np.zeros(len(T),int)
    for i,(c,f) in enumerate(zones):
        if f is not None:P,T,Z=split(P,T,f,Z,i)
    N=fl.n(P);o=np.clip(fl.d(P+N*ao)/ao,0,1);r=.62+.38*np.clip(o*1.15,0,1);b=np.ones(len(P)) if shade is None else shade(P,N);M=Mesh()
    for i,(c,f) in enumerate(zones):
        t=T[Z==i]
        if not len(t):continue
        u,inv=np.unique(t,return_inverse=True);M.add(P[u],inv.reshape(-1,3),c,r=r[u],b=b[u],crease=179);M.L[-1]['N']=N[u]
    return M
def ripples(axis,step,wide,wob=.03,phase=0.,taper=None):
    """stripes: bands across an axis that waver and run out"""
    a=V(*axis);
    def f(P):
        q=np.column_stack([np.abs(P[:,0]),P[:,1],P[:,2]]);u=q@a+wob*np.sin(q[:,1]*17+q[:,0]*9)+wob*.6*np.sin(q[:,2]*23+1.3);v=np.abs(((u/step+phase)%1)-.5)*step;w=wide*(1 if taper is None else taper(P));return w-v
    return f
def near_line(pts,w):
    """the skin near a way (both sides alike): for lines that glow"""
    q=bez(*pts,n=max(8,5*len(pts)))
    def f(P):
        p=np.column_stack([np.abs(P[:,0]),P[:,1:]]);d=np.full(len(p),9.);n=len(q)-1
        for i in range(n):
            e=q[i+1]-q[i];t=np.clip(((p-q[i])@e)/(e@e+1e-9),0,1);d=np.minimum(d,np.linalg.norm(p-q[i]-t[:,None]*e,axis=1)-w*(1-.75*abs(2*(i+t)/n-1)**2))
        return -d
    return f
def lay(fl,c,n,up,shape,col,rim='trim',off=.016,gemat=None,ridge=.012,nu=7,nv=11,size=1.):
    """a plate of armour that follows the skin. c: middle, n: way out of the body, up: its upper end; shape: [(half width, where along)] from the upper end to the lower"""
    c,n,up=V(*c),V(*n),V(*up);n/=np.linalg.norm(n);up-=n*(up@n);up/=np.linalg.norm(up);x=np.cross(up,n);S=np.asarray(shape,float)*size;q=bez(*[(a,b,0) for a,b in S],n=nv);u=np.linspace(-1,1,nu);O=[]
    for w,y,_ in q:
        for a in u:O.append(c+n*.35+x*max(w,.002)*a-up*y)
    O=np.array(O);H=fl.hit(O,-n);N=fl.n(H);k=np.tile(1-np.abs(u),nv);P=H+N*(off+ridge*k)[:,None];T=out(P,grid(nv,nu),lambda q_:np.broadcast_to(n,q_.shape));M=Mesh().add(P,T,col,crease=50,b=np.repeat(np.linspace(1.12,.88,nv),nu)).add(H-N*.01,T[:,::-1],col,b=.6)
    R_=np.r_[[i*nu for i in range(nv)],[(nv-1)*nu+j for j in range(1,nu)],[i*nu+nu-1 for i in range(nv-2,-1,-1)],[j for j in range(nu-2,-1,-1)]];M+=tube(P[R_]+N[R_]*.002,.0085,rim,6,cap=False)
    if rim:
        i=np.arange(2,nv-2)*nu+nu//2;M+=tube(P[i]+N[i]*.004,[.003,.007,.003],rim,5)
    if gemat is not None:
        i=int(gemat*(nv-1))*nu+nu//2;g=gem(.024*size**.5,.026,'glow',6)+ring(.030*size**.5,.007,rim,12,5).turn('x',pi/2);z=N[i];xx=np.cross(up,z);xx/=np.linalg.norm(xx);M.put(g,M=np.stack([xx,z,np.cross(xx,z)],1),at=P[i]+z*.008)
    return M
def locks(fl,pts,way,l,w,cols,lift=.25,seed=0,rim=None,mid=None,curl=.12,both_=True):
    """locks of fur that grow out of the skin at pts (one side) and hang along way(point)"""
    r=np.random.default_rng(seed);M=Mesh();pts=np.asarray(pts,float);N=fl.n(pts)
    for i,(p,n) in enumerate(zip(pts,N)):
        d=way(p) if callable(way) else V(*way);d=d/np.linalg.norm(d)+V(r.uniform(-.12,.12),r.uniform(-.1,.1),r.uniform(-.12,.12));t=d-n*(d@n);t/=np.linalg.norm(t)+1e-9;L=l*r.uniform(.8,1.2);o=p-n*.006
        q=leaf(bez(o-t*L*.12,o+t*L*.38+n*(lift*L*.42+.012),o+t*L*.78+n*(lift*L*.40+.006),o+t*L+n*(lift*L*.1+curl*L*.6),n=7),[w*.55,w,w*.72,.002],cols[(i+int(r.integers(2))) % len(cols)],up=n,thick=w*.20,fold=.28,mid=mid if mid and i%3==0 else None,rim=rim);M+=q
        if both_ and abs(p[0])>.012:M+=q.flip(0)
    return M
def on_skin(fl,o,d):return fl.hit(np.asarray(o,float),np.asarray(d,float)/np.linalg.norm(d))
