"""Tailor's kit: a body to dress, cloth that falls, collars, belts, locks of hair, painted silk."""
from person import *
from arms2 import Sw,plate,GOLD,mats as smats,tassel,grip,Sm,I
import ctypes,cairocffi as cairo,os
_c=ctypes.CDLL('/home/claude/art/cloth.so')
RN=np.array([[-1,0,0],[0,0,1],[0,1,0.]]) # columns: game x,y,z of an upright bone
def rot(yaw=0,pitch=0,roll=0):
    """head: yaw to the left of the picture, pitch down, roll"""
    return np.array(M.Euler((math.radians(pitch),math.radians(roll),math.radians(-yaw)),'XYZ').to_matrix())
nrm=lambda v:np.asarray(v,float)/np.linalg.norm(v)
class Body:
    def __init__(s,sex='m',wr=(-.45,-.10,1.0),wl=(.35,-.25,1.05),pr=(-1,.6,-.3),pl=(1,.6,-.3),fr=(-.12,.0),fl=(.13,-.06),lean=0.):
        s.sex=sex;m=sex=='m';s.sh=.182 if m else .158;s.hipw=.095 if m else .092;s.zs=1.425 if m else 1.415;s.head=V(0,-.005,1.545 if m else 1.535)
        s.TZ=np.array([.80,.95,1.08,1.18,1.27,1.36,1.42,1.455,1.49,1.52,1.56]);s.TX=np.array([.170,.176,.145,.150,.166,.176,.165,.135,.108,.086,.066] if m else [.168,.170,.118,.122,.140,.146,.136,.112,.088,.070,.055]);s.TY=np.array([.125,.125,.104,.110,.122,.118,.100,.090,.082,.074,.062] if m else [.122,.122,.092,.098,.124,.108,.086,.078,.070,.062,.052]);s.CY=np.array([.005,.005,0,-.003,-.008,-.004,.004,.008,.010,.006,.0])
        s.L={}
        for q,w,p in((-1,wr,pr),(1,wl,pl)):
            S=V(q*s.sh,.01,s.zs);W=V(*w);a,b=(.285,.262) if m else (.268,.246);d=W-S;l=np.linalg.norm(d);l2=min(l,(a+b)*.995);W=S+d/l*l2;x=(a*a-b*b+l2*l2)/(2*l2);h=math.sqrt(max(a*a-x*x,0));u=d/l;pp=V(*p)-u*(V(*p)@u);pp/=np.linalg.norm(pp);s.L[q]=(S,S+u*x+pp*h,W)
        s.G={}
        for q,ft in((-1,fr),(1,fl)):
            Hp=V(q*s.hipw,.0,.93);A=V(ft[0],ft[1]+.02,.085);d=A-Hp;l=np.linalg.norm(d);a,b=.435,.425;l2=min(l,.858);x=(a*a-b*b+l2*l2)/(2*l2);h=math.sqrt(max(a*a-x*x,0));u=d/l;pp=V(q*.25,-1,0);pp=pp-u*(pp@u);pp/=np.linalg.norm(pp);s.G[q]=(Hp,Hp+u*x+pp*h,A)
        C=[];ad=lambda a,b,ra,rb:C.append([*a,*b,ra,rb]);k=1. if m else .90
        for z in(.90,.98,1.08,1.18,1.27,1.36,1.42):
            rx,ry,cy=s.tor(z);r_=min(rx,ry);ad((-(rx-r_),cy,z),((rx-r_),cy,z),r_,r_)
        ad((0,.01,1.44),(0,0,1.56),.058*k,.052*k)
        for q in(-1,1):
            S,E,W=s.L[q];ad(S,E,.056*k,.043*k);ad(E,W,.043*k,.030*k);ad(W,W+nrm(W-E)*.15,.036*k,.024*k);H,K_,A=s.G[q];ad(H,K_,.088,.060);ad(K_,A,.060,.045);ad(A+V(0,.03,-.045),A+V(q*.02,-.13,-.055),.042,.034)
        s.C=C
    def tor(s,z):return np.interp(z,s.TZ,s.TX),np.interp(z,s.TZ,s.TY),np.interp(z,s.TZ,s.CY)
    def skin(s,th,z,off=0.):
        """a point on the trunk; th from the front to the left of the wearer (right in the picture)"""
        rx,ry,cy=s.tor(z);c,q=np.cos(th),np.sin(th);e=.86;return np.stack([np.sign(q)*np.abs(q)**e*(rx+off),cy-np.sign(c)*np.abs(c)**e*(ry+off),np.asarray(z)*np.ones_like(np.asarray(th,float))],-1)
class Cloth:
    """several grids that fall together"""
    def __init__(s,body):s.b=body;s.P=[];s.w=[];s.off=[];s.lay=[];s.E=[];s.L=[];s.K=[];s.T=[];s.o=0;s.G={};s.X={}
    def grid(s,name,P,rest,pin,off=.008,closed=False,stiff=0.,bend=2e-7,shear=1e-7,layer=None):
        """P,rest: n x m x 3 (n round, m down); pin: bool n x m"""
        n,m=P.shape[:2];ix=np.arange(n*m).reshape(n,m)+s.o;s.G[name]=(s.o,n,m,closed);s.P.append(P.reshape(-1,3));s.w.append(np.where(pin,0,1.).ravel());s.off.append(np.broadcast_to(off,(n,m)).ravel());s.lay.append(np.full(n*m,len(s.G) if layer is None else layer))
        rl=(lambda a,b:np.linalg.norm(rest[a]-rest[b],axis=-1).ravel()) if not callable(rest) else rest
        def ed(a,b,k):
            A=ix[a].ravel();B=ix[b].ravel();r=rl(a,b);s.E.append(np.column_stack([A,B]));s.L.append(r);s.K.append(np.full(len(A),k))
        S=slice;al=S(None)
        ed((S(None,-1),al),(S(1,None),al),stiff);ed((al,S(None,-1)),(al,S(1,None)),stiff);ed((S(None,-1),S(None,-1)),(S(1,None),S(1,None)),shear);ed((S(1,None),S(None,-1)),(S(None,-1),S(1,None)),shear);ed((S(None,-2),al),(S(2,None),al),bend);ed((al,S(None,-2)),(al,S(2,None)),bend)
        if closed:
            for a,b,k in((-1,0,stiff),(-2,0,bend),(-1,1,bend)):
                if callable(rest):r=rest((a,al),(b,al))
                else:r=np.linalg.norm(rest[1 if k==stiff else 2]-rest[0],axis=-1)
                s.E.append(np.column_stack([ix[a],ix[b]]));s.L.append(np.asarray(r));s.K.append(np.full(m,k))
        c=ix if not closed else np.vstack([ix,ix[:1]]);q=np.stack([c[:-1,:-1],c[1:,:-1],c[1:,1:],c[:-1,1:]],-1).reshape(-1,4);s.T.append(np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]));s.o+=n*m
    def run(s,frames=130,sub=16,wind=(0,0,0),gust=.6,drag=9.,damp=1.2,thick=.0095,gz=-9.8,extra=(),fric=.25,ground=.004):
        X=np.vstack(s.P).astype(np.float32).copy();n=len(X);Vv=np.zeros_like(X);E=np.vstack(s.E).astype(np.int32);L=np.concatenate(s.L).astype(np.float32);K=np.concatenate(s.K).astype(np.float32);r=np.random.default_rng(0).permutation(len(E));E,L,K=[np.ascontiguousarray(z) for z in(E[r],L[r],K[r])];T=np.ascontiguousarray(np.vstack(s.T).astype(np.int32));C=np.array(list(s.b.C)+list(extra),np.float32);p=lambda a:a.ctypes.data_as(ctypes.c_void_p);F=ctypes.c_float;w=np.concatenate(s.w).astype(np.float32);of=np.concatenate(s.off).astype(np.float32);la=np.concatenate(s.lay).astype(np.int32);wi=np.array(wind,np.float32)
        _c.run(n,p(X),p(Vv),p(w),p(of),p(la),len(E),p(E),p(L),p(K),len(T),p(T),len(C),p(C),frames,sub,F(1/60),F(gz),p(wi),F(gust),F(drag),F(damp),F(thick),F(ground),F(fric))
        if not np.isfinite(X).all():raise RuntimeError('cloth flew apart')
        for k,(o,a,b,c) in s.G.items():s.X[k]=X[o:o+a*b].reshape(a,b,3)
        return s
def sheet(name,X,mt,closed=False,sub=1,uv=None,thick=0.,smooth=2):
    n,m=X.shape[:2];X=X.copy()
    for _ in range(smooth): # calm the small jitter, keep the folds
        Y=X.copy();g=np.concatenate([X[-1:],X,X[:1]]) if closed else np.concatenate([2*X[:1]-X[1:2],X,2*X[-1:]-X[-2:-1]]);h=np.concatenate([2*X[:,:1]-X[:,1:2],X,2*X[:,-1:]-X[:,-2:-1]],1);X=.5*X+.125*(g[:-2]+g[2:]+h[:,:-2]+h[:,2:])
        if False:X=Y
    if closed:X=np.concatenate([X,X[:1]]);n+=1
    i=np.arange(n*m).reshape(n,m);F=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4);o=mesh(name,X.reshape(-1,3),F,mt);u,v=np.meshgrid(np.linspace(0,1,n),np.linspace(0,1,m),indexing='ij');U=np.stack([u,1-v],-1) if uv is None else uv;l=o.data.uv_layers.new(name='uv');l.data.foreach_set('uv',U.reshape(-1,2)[F.ravel()].astype(np.float32).ravel())
    if thick:q=o.modifiers.new('so','SOLIDIFY');q.thickness=thick;q.offset=0
    if sub:q=o.modifiers.new('su','SUBSURF');q.levels=sub;q.render_levels=sub
    return o
# ================================================================ garments that fall
def skirt(c,name,z0,length,full,n=300,m=74,open_=None,off=.012,flare=.40,off0=.012,hem=None,pleats=24,seed=0,train=0.,pinrows=2):
    """from the belt down. full: length of the hem in metres. open_: half width in radians of the gap in front (None: closed). hem(th): factor on the length"""
    b=c.b;cl=open_ is None;th=np.linspace(0,tau,n,endpoint=False)+pi if cl else np.linspace(open_,tau-open_,n);v=np.linspace(0,1,m);L=length*(np.ones(n) if hem is None else hem(th));rx,ry,cy=b.tor(z0);w0=tau*(rx+ry)/2*(1 if cl else (tau-2*open_)/tau);r=np.random.default_rng(seed);ph=np.cumsum(1+.5*r.uniform(-1,1,n));ph=ph/ph[-1]*pleats*tau
    P=np.zeros((n,m,3));R=np.zeros((n,m,3));W=w0*1.35+(full-w0*1.35)*v**.9;u=np.linspace(0,1,n)
    base=b.skin(th,np.full(n,z0),off0);out=np.column_stack([np.sin(th),-np.cos(th),0*th])
    for j in range(m):
        k=v[j];rr=(L*k*flare);P[:,j]=base+out*(rr+.020*np.sin(ph)*min(1,k*4)+.004)[:,None]+V(0,0,-1)*(L*k*math.sqrt(max(1-flare**2,.2)))[:,None]+V(0,1,0)*(train*k*k*np.clip(-np.cos(th),0,1))[:,None];R[:,j]=np.column_stack([u*W[j]*(1 if not cl else n/(n-1)*(n-1)/n),L*k,0*u])
    # the fan of the pattern: rows get longer, columns keep the true length
    def rest(a,bb):
        A,B=R[a],R[bb];d=A-B;return np.linalg.norm(d*V(1,1,0) if not(a[1]!=bb[1]) else d,axis=-1).ravel()
    Rr=R.copy();Rr[:,:,0]-=W[None]/2
    def rest2(a,bb):
        if cl and isinstance(a[0],int):return W/(n)*abs({(-1,0):1,(-2,0):2,(-1,1):2}[(a[0],bb[0])])
        d=Rr[a]-Rr[bb];same=a[0]==bb[0]
        if same:d=d*V(0,1,0)
        return np.linalg.norm(d,axis=-1).ravel()
    pin=np.zeros((n,m),bool);pin[:,:pinrows]=True;c.grid(name,P,rest2,pin,off=off,closed=cl);return th
def sleeve(c,name,q,W=1.2,n=100,m=60,len_=1.,w0=.44,wm=None,off=.007,at=0.,open_=1.6,drop=.05,ease=1.10):
    """q -1 right, 1 left; W: way round the cuff"""
    b=c.b;S,E,Wr=b.L[q];S0=V(q*(b.sh-.055),.008,b.zs-.028);e2=Wr+nrm(Wr-E)*(.03+drop);way=spl([S0,S+nrm(E-S)*.05,(S+E)/2,E,(E+Wr)/2,e2],400);D=np.r_[0,np.cumsum(np.linalg.norm(np.diff(way,axis=0),axis=1))];v=np.linspace(at,len_,m);way=np.stack([np.interp(v*D[-1],D,way[:,k]) for k in range(3)],-1);T=np.gradient(way,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];wd=v/len_
    circ=np.interp(wd,[0,.12,.45,1],[w0,w0*.96,(wm or w0+.10*(W-w0)),W]) if W>w0 else np.interp(wd,[0,.5,1],[w0,(w0+W)/2,W]);circ=w0+(circ-w0) if W<=w0 else np.where(wd>.45,(wm or w0+.10*(W-w0))+(W-(wm or w0+.10*(W-w0)))*np.clip((wd-.45)/.55,0,1)**1.3,circ);a=np.linspace(0,tau,n,endpoint=False);P=np.zeros((n,m,3));ra=np.interp(wd,[0,.5,1],[.060,.048,.036])
    for j in range(m):
        t=T[j];dn=V(0,0,-1)-t*(-t[2]);nd=np.linalg.norm(dn);ref=nrm(V(-q*1.,0,-.25)-t*(V(-q*1.,0,-.25)@t));dn=dn/nd if nd>.35 else nrm(dn+ref*(.35-nd)*1.5);sd=np.cross(t,dn);pr=circ[j];hw=max(ra[j]+.012,pr/tau*np.interp(wd[j],[0,.3,1],[1.,.80,.45]));hh=pr/4*1.13;hh=math.sqrt(max((pr/tau)**2*2-hw*hw,hw*hw));cen=way[j]+dn*(hh-ra[j]-.014)*ss(.05,.4,wd[j]);P[:,j]=cen-dn*(np.cos(a)*hh)[:,None]+sd*(np.sin(a)*hw)[:,None]
    lens=ease*np.r_[0,np.cumsum(np.linalg.norm(np.diff(way,axis=0),axis=1))]
    def rest(A,B):
        if isinstance(A[0],int):return circ/n*{(-1,0):1,(-2,0):2,(-1,1):2}[(A[0],B[0])]
        u=np.arange(n)[:,None]*(circ/n)[None]-circ[None]/2;R=np.stack([u,np.tile(lens,(n,1))],-1);d=R[A]-R[B]
        if A[0]==B[0]:d=d*np.array([0,1.])
        return np.linalg.norm(d,axis=-1).ravel()
    pin=np.zeros((n,m),bool);pin[:,:2]=True;c.grid(name,P,rest,pin,off=off,closed=True)
def drape(c,name,edge,dirs,length,width_end=None,m=60,off=.012,pins=1,bend=2e-7):
    """a cape or a ribbon: hangs from the way `edge` (n x 3), starts in the directions `dirs`; grows wider to width_end times"""
    n=len(edge);v=np.linspace(0,1,m);W=1+((width_end or 1.)-1)*v;L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(edge,axis=0),axis=1))];mid=edge.mean(0);dirs=np.broadcast_to(dirs,(n,3));P=np.stack([mid+(edge-mid)*W[j]**.8+dirs*length*v[j] for j in range(m)],1);R=np.stack([np.column_stack([(L-L[-1]/2)*W[j]*1.02,np.full(n,length*v[j])]) for j in range(m)],1)
    def rest(A,B):
        d=R[A]-R[B]
        if A[0]==B[0]:d=d*np.array([0,1.])
        return np.linalg.norm(d,axis=-1).ravel()
    pin=np.zeros((n,m),bool);pin[:,:pins]=True;c.grid(name,P,rest,pin,off=off,bend=bend)
# ================================================================ parts that lie on the trunk
def bodice(b,mt,off=.012,z0=1.02,vz=1.36,vw=.55,n=220,m=90,name='bod',top=1.535,uv=None):
    """the trunk from the belt to the neck, open in a V down to vz"""
    th=np.linspace(-pi,pi,n);f=np.abs(th);v=np.linspace(0,1,m);zt=np.where(f<vw*1.9,vz+(top-.012-vz)*np.clip(f/(vw*1.9),0,1)**.9,top-.012+.012*ss(1.2,2.6,f));Z=z0+(zt[:,None]-z0)*v[None];X=b.skin(th[:,None]*np.ones(m)[None],Z,off+.0035*np.sin(th*17+Z*9)[:,None][:,0]*ss(1.35,1.1,Z)*ss(1.0,1.06,Z) if False else off+.0040*np.sin(th[:,None]*15+5*np.sin(Z*7+th[:,None]*2))*ss(1.40,1.10,Z));u=np.stack([np.repeat((th/tau+.5)[:,None],m,1),(Z-z0)/(top-z0)],-1);return sheet(name,X,mt,uv=u,sub=1,smooth=0)
def onbody(b,pts,n=90,off=.02):
    """a way over the trunk through (angle,height,extra)"""
    p=spl([(a,z,e) for a,z,e in pts],n);return b.skin(p[:,0],p[:,1],off+p[:,2]),p
def band(b,pts,w,mt,off=.022,th=.006,n=120,name='band',flat=True,k=9,wfun=None):
    """a strip that lies on the trunk, thick as folded silk"""
    X,p=onbody(b,pts,n,off);N=X-np.column_stack([0*X[:,0],0*X[:,0]+.02,X[:,2]]);N[:,2]=0;N/=np.linalg.norm(N,axis=1)[:,None];T=np.gradient(X,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];S=np.cross(N,T);S/=np.linalg.norm(S,axis=1)[:,None];x=np.linspace(-1,1,k);wv=np.full(n,w) if wfun is None else w*wfun(np.linspace(0,1,n))
    A=np.stack([X+S*(wv*z/2)[:,None]+N*(th*(1-z**4)) for z in x],1)
    # keep the edges on the body
    a=np.arctan2(A[...,0],-(A[...,1]-0));r0=b.skin(p[:,0],p[:,1],0);return sheet(name,A,mt,sub=1,smooth=0)
def collar(b,s,mt,w=.040,off=.022,end=1.05,cross=.16,th=.006,vz=1.36,back=True,name='col',endth=1.15,stop=1.):
    """lapel that starts behind the neck, s: side it comes over; crosses the chest to the other hip"""
    pts=[(s*pi*.999,1.545,.006),(s*2.2,1.545,.005),(s*1.45,1.522,.003),(s*.95,1.470,.001),(s*.52,vz+.045,.001),(s*.02,vz-.035,.002),(-s*.45,(vz-.035+end)/2+.01,.001),(-s*endth*.8,end,.0)]
    if stop<1:pts=pts[:5]+[(s*.06,vz-.028,-.002),(-s*.06,vz-.050,-.010)]
    return band(b,pts,w,mt,off,th,name=name,n=150)
def belt(b,z,h,mt,off=.028,name='belt',bulge=.006,n=160,tilt=0.):
    th=np.linspace(-pi,pi,n);v=np.linspace(-1,1,13);X=np.stack([b.skin(th,z+k*h/2+tilt*np.cos(th),off+bulge*(1-k**4)) for k in v],1)[:, ::-1];return sheet(name,X,mt,sub=1,smooth=0)
def limb(way,rad,mt,name='limb',k=28,flat=None,sub=1,uv=True):
    """trousers, tight sleeves, boots"""
    W=np.asarray(way,float);n=len(W);R=np.broadcast_to(rad,(n,));T=np.gradient(W,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];a=np.cross(T,V(0,1,.01));a/=np.linalg.norm(a,axis=1)[:,None];b_=np.cross(T,a);A=np.linspace(0,tau,k,endpoint=False);X=W[None]+(np.cos(A)[:,None,None]*a[None]+np.sin(A)[:,None,None]*b_[None])*R[None,:,None];return sheet(name,X,mt,closed=True,sub=sub,smooth=0)
# ================================================================ hair in locks
def lockmat(c0,c1,name='hlock'):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];a=n.new('ShaderNodeAttribute');a.attribute_name='tone';t=tex(m,PD+'strands.png','uv');mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.inputs[6].default_value=(*(np.array(c0)*.8),1);mx.inputs[7].default_value=(*np.array(c1),1);ad=n.new('ShaderNodeMath');ad.operation='MULTIPLY_ADD';ad.inputs[1].default_value=.55;l.new(t.outputs[0],ad.inputs[0]);l.new(a.outputs['Fac'],ad.inputs[2]);l.new(ad.outputs[0],mx.inputs[0]);l.new(mx.outputs[2],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.38;b.inputs['Specular IOR Level'].default_value=.5;b.inputs['Anisotropic'].default_value=.7;bu=n.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.45;bu.inputs['Distance'].default_value=.004;l.new(t.outputs[0],bu.inputs['Height']);l.new(bu.outputs[0],b.inputs['Normal']);return m
def locks(L,mt,seed=0,name='locks2'):
    """L: (way, width, normal to the outside). Plates bent like a leaf, thinning out to a point"""
    r=np.random.default_rng(seed);P,F,UV,TN,o=[],[],[],[],0
    for W,w,N0 in L:
        n,k=34,9;W=spl(W,n);T=np.gradient(W,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];N0=np.broadcast_to(N0,(n,3));S=np.cross(T,N0);S/=np.linalg.norm(S,axis=1)[:,None]+1e-9;N=np.cross(S,T);u=np.linspace(0,1,n);x=np.linspace(-1,1,k);wv=w*np.interp(u,[0,.08,.35,.7,1],[.55,.85,1,.72,.02]);g=r.random();Pp=W[:,None]+S[:,None]*(wv[:,None]*x[None])[...,None]*.5+N[:,None]*((1-x[None]**2)*wv[:,None]*.30)[...,None];Pb=W[:,None]+S[:,None]*(wv[:,None]*x[None])[...,None]*.5-N[:,None]*((1-x[None]**2)*wv[:,None]*.12)[...,None];l=np.linalg.norm(np.diff(W,axis=0),axis=1).sum()
        for q,sg in((Pp,1),(Pb,-1)):
            i=np.arange(n*k).reshape(n,k)+o;f=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4);F.append(f if sg<0 else f[:,::-1]);P.append(q.reshape(-1,3));UV.append(np.stack([np.tile(x*.5*w*3.2,(n,1))+g*3.7,np.tile((u*l*.35)[:,None],(1,k))+g],-1).reshape(-1,2));TN.append(np.repeat(.02+.30*u**1.2+.10*g,k));o+=n*k
    F=np.vstack(F);m=mesh(name,np.vstack(P),F,mt,tone=np.concatenate(TN));l=m.data.uv_layers.new(name='uv');l.data.foreach_set('uv',np.vstack(UV)[F.ravel()].astype(np.float32).ravel());return m
def longhair(H,mt,n=46,L=.75,wind=V(.25,.18,0),spread=1.,seed=1,w=.030,base=None,z0=.235,fall=1.):
    """hair of the back: roots over the back of the head, falls behind the shoulders. H: map from head space (picture axes, joint at zero)"""
    r=np.random.default_rng(seed);out=[]
    for k in range(n):
        a=(k+.5)/n*2-1;row=k%3;ang=a*1.55;R_=.088-.010*row;root=V(sin(ang)*R_,.030+cos(ang)*(R_+.012),z0-.045*row+r.uniform(-.012,.012));l=L*r.uniform(.80,1.08);t=np.linspace(0,1,7);dirn=V(sin(ang)*.05*spread,.05+.05*r.random(),0);W=[]
        for u in t:
            W.append(root+V(sin(ang)*.030*min(1,u*5),.030*min(1,u*5),0)+V(0,0,-1)*l*u*fall+(wind+V(sin(ang)*.12*spread,.02,0))*l*u**1.8+V(np.sin(u*5+k*.7)*.018*u,np.cos(u*4+k)*.012*u,0)*1.3)
        W=np.array(W);out.append((np.vstack([H(W[:1]),H(W[1:2]),H(W[2:])]),w*r.uniform(.7,1.25),nrm(V(sin(ang),cos(ang)+.15,0))))
    return locks(out,mt,seed)
# ================================================================ painted silk
class Silk:
    """a picture of cloth: colour, and where the gold thread lies. v runs down"""
    def __init__(s,w=2048,h=2048):
        s.w,s.h=w,h;s.a=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h);s.b=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h);s.c=cairo.Context(s.a);s.t=cairo.Context(s.b);s.t.set_source_rgb(0,0,0);s.t.paint()
        for q in(s.c,s.t):q.scale(w,h);q.set_line_cap(cairo.LINE_CAP_ROUND);q.set_line_join(cairo.LINE_JOIN_ROUND)
        s.sx=1.;s.sy=1.
    rgb=staticmethod(lambda h:tuple(int(h.lstrip('#')[i:i+2],16)/255 for i in(0,2,4)))
    def ground(s,*stops):
        g=cairo.LinearGradient(0,0,0,1)
        for p,c in stops:g.add_color_stop_rgb(p,*s.rgb(c))
        s.c.set_source(g);s.c.paint();return s
    def side(s,w,c,gold=0.):
        """bands along both edges"""
        for x in(0,1-w):s.box(x,0,w,1,c,gold)
        return s
    def box(s,x,y,w,h,c,gold=0.):
        s.c.set_source_rgb(*s.rgb(c));s.c.rectangle(x,y,w,h);s.c.fill();s.t.set_source_rgb(gold,gold,gold);s.t.rectangle(x,y,w,h);s.t.fill();return s
    def pen(s,f,c=None,lw=.002,gold=1.,fill=None,alpha=1.,at=(0,0),k=1.,ang=0.,asp=1.):
        """f(ctx) draws a way in its own units; k: size in parts of the width; asp: metres wide / metres high of the sheet"""
        for q,on in((s.c,True),(s.t,gold is not None)):
            if not on:continue
            q.save();q.translate(*at);q.scale(k,k*asp);q.rotate(ang);q.new_path();f(q)
            if fill:
                if q is s.c:q.set_source_rgba(*s.rgb(fill),alpha)
                else:q.set_source_rgba(gold,gold,gold,alpha)
                q.fill_preserve() if c else q.fill()
            if c:
                if q is s.c:q.set_source_rgba(*s.rgb(c),alpha)
                else:q.set_source_rgba(gold,gold,gold,alpha)
                q.set_line_width(lw/k);q.stroke()
            q.restore()
        return s
    def save(s,name):
        Silk.no=getattr(Silk,'no',0)+1;u=(name,os.getpid(),Silk.no);p='/tmp/silk/%s_%d_%d_c.png'%u;t='/tmp/silk/%s_%d_%d_t.png'%u;s.a.write_to_png(p);s.b.write_to_png(t);return p,t
def silkmat(name,S,rough=.42,sheen=.5,glow=0.,alpha=1.,lining=None,gold='#ffd27a',weave=900.,metal=1.,spec=.4,thread=1.):
    c,t=S.save(name) if isinstance(S,Silk) else S;m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];tc=tex(m,c);tt=tex(m,t,noncol=True);col=tc.outputs[0]
    if lining is not None:g=n.new('ShaderNodeNewGeometry');mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.inputs[7].default_value=(*srgb(lining),1);l.new(g.outputs['Backfacing'],mx.inputs[0]);l.new(col,mx.inputs[6]);col=mx.outputs[2]
    l.new(col,b.inputs['Base Color']);mm=n.new('ShaderNodeMath');mm.operation='MULTIPLY';mm.inputs[1].default_value=metal*.85;l.new(tt.outputs[0],mm.inputs[0]);l.new(mm.outputs[0],b.inputs['Metallic']);ro=n.new('ShaderNodeMath');ro.operation='MULTIPLY_ADD';ro.inputs[1].default_value=.28-rough;ro.inputs[2].default_value=rough;l.new(tt.outputs[0],ro.inputs[0]);l.new(ro.outputs[0],b.inputs['Roughness']);b.inputs['Sheen Weight'].default_value=sheen;b.inputs['Sheen Roughness'].default_value=.35;b.inputs['Specular IOR Level'].default_value=spec
    bu=n.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.55*thread;bu.inputs['Distance'].default_value=.0022;l.new(tt.outputs[0],bu.inputs['Height']);u=n.new('ShaderNodeUVMap');u.uv_map='uv';w=n.new('ShaderNodeTexNoise');w.inputs['Scale'].default_value=weave;b2=n.new('ShaderNodeBump');b2.inputs['Strength'].default_value=.10;b2.inputs['Distance'].default_value=.0006;l.new(u.outputs[0],w.inputs['Vector']);l.new(w.outputs[0],b2.inputs['Height']);l.new(bu.outputs[0],b2.inputs['Normal']);l.new(b2.outputs[0],b.inputs['Normal'])
    if glow:l.new(col,b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=glow
    if alpha<1: # gauze: thin where one looks straight through, dense at the folds and the thread
        lw=n.new('ShaderNodeLayerWeight');lw.inputs[0].default_value=.35;a=n.new('ShaderNodeMath');a.operation='MULTIPLY_ADD';a.inputs[1].default_value=1-alpha;a.inputs[2].default_value=alpha;l.new(lw.outputs['Facing'],a.inputs[0]);a2=n.new('ShaderNodeMath');a2.operation='MAXIMUM';l.new(a.outputs[0],a2.inputs[0]);l.new(tt.outputs[0],a2.inputs[1]);l.new(a2.outputs[0],b.inputs['Alpha'])
    return m
def plain(name,c,**k):
    s=Silk(64,64);s.ground((0,c),(1,c));return silkmat(name,s,**k)

# ================================================================ things worn
def frame(at,z,x=None):
    """matrix: local z along z, local x near x"""
    z=nrm(z);x=np.array([1.,0,0]) if x is None else np.asarray(x,float);x=x-z*(x@z)
    if np.linalg.norm(x)<1e-3:x=np.array([0,1.,0]);x=x-z*(x@z)
    x=nrm(x);y=np.cross(z,x);return np.vstack([np.column_stack([x,y,z,V(*at)]),[0,0,0,1]])
def place(o,m,k=1.):o.matrix_world=M.Matrix((np.asarray(m)@np.diag([k,k,k,1.])).tolist());return o
def copy(o,m,k=1.):q=bpy.data.objects.new('i',o.data);scene().collection.objects.link(q);return place(q,m,k)
def smat(blade=None,power=5.):return smats(blade or mat('sm',attr='col',rough=.25,metal=.9,emit='lit',power=power),power)
def knot(H,mt,at=(0,.035,.340),r=.034,h=.075,tilt=.25,seed=3):
    """hair wound up on the crown of the head"""
    L=[];at=V(*at);ax=nrm(V(0,tilt,1));x=nrm(np.cross(ax,V(0,1,0)));y=np.cross(ax,x);rr=np.random.default_rng(seed)
    for k in range(26):
        a=k*tau/26+rr.uniform(-.1,.1);W=[]
        for t in np.linspace(0,1,8):q=a+t*1.5;R=r*(1.55*(1-t)**3+.90*math.sin(pi*min(1,.18+t*.82))**.6);W.append(at+ax*(t*h-.012)+(cos(q)*x+sin(q)*y)*R)
        L.append((H(np.array(W)),.030,nrm(H(at+cos(a+.7)*x+sin(a+.7)*y)-H(at))))
    return locks(L,mt,seed)
def tail(H,mt,at=(0,.095,.300),L=.95,n=44,wind=V(.45,.2,0),w=.030,up=.07,seed=5,curl_=.02):
    """a horse tail tied high"""
    r=np.random.default_rng(seed);o=[];at=V(*at)
    for k in range(n):
        a=r.uniform(0,tau);q=r.random()**.5*.030;l=L*r.uniform(.72,1.05);s=V(cos(a)*q,0,sin(a)*q);W=[at+s*.3]
        for u in np.linspace(.08,1,8):W.append(at+s*(1+2.4*u)+V(0,.10*min(1,u*4),up*math.sin(min(1,u*3.2)*pi)*1.)+V(0,0,-1)*l*u**1.25*.92+wind*l*u**1.5+V(np.sin(u*6+k)*curl_,np.cos(u*5+k)*curl_*.6,0)*u)
        W=np.array(W);o.append((np.vstack([H(W[:3]),H(W[3:])]),w*r.uniform(.7,1.3),nrm(V(cos(a),.6,sin(a)))))
    return locks(o,mt,seed)
def pendant(at,c='#6fe0a8',cord='#c02030',k=1.,sway=(.05,0,0),ring=True):
    s=Sw();col=srgb(c)
    if ring:s.lathe(np.array([(-.004,.012),(-.006,.018),(-.004,.027),(0,.029),(.004,.027),(.006,.018),(.004,.012),(-.004,.012)]),3,col,col*.05,k=40,axis='y')
    else:s.gem((0,0,0),.024,3,col,col*.10,(1,.4,1.2))
    s.gem((0,0,.036),.008,3,srgb('#fff0c0'),0,(1,1,1));s.tube([(0,0,.028),(0,0,.095)],.0022,2,srgb(cord));o=s.data('pend',smat());place(o,frame(at,(0,0,1)),k);kn,X=tassel((0,0,-.03),srgb(cord),GOLD,L=.17,n=110,sway=sway);X=X*k+V(*at);hair('tas',X,.0011*k,np.clip(srgb(cord)*1.2,0,1)[None].repeat(len(X),0),hairmat('silkh',.35,.5));tubes('cord',np.array([V(*at)-V(0,0,.028*k),V(*at)-V(0,0,.10*k)]),.004*k,mat('cd',GOLD,rough=.3,metal=.8),8)
def shoe(b,q,mt,trim=None,turn=0.,toe=.02):
    A=b.G[q][2];d=V(q*.50+turn,-1,0);d=nrm(d);sd=np.cross(d,V(0,0,1));u=np.linspace(0,1,26);n=22;a=np.linspace(0,tau,n,endpoint=False);c=A+V(0,0,-.085);W=[];w=np.interp(u,[0,.12,.35,.7,.92,1],[.004,.036,.036,.045,.030,.0004]);h=np.interp(u,[0,.1,.30,.5,.8,1],[.012,.085,.095,.060,.042,.0008]);X=np.zeros((n,26,3))
    for j in range(26):
        p=c+d*(-.075+.265*u[j])+V(0,0,toe*ss(.75,1,u[j])*1.5)
        X[:,j]=p+sd*(np.cos(a)*w[j])[:,None]+V(0,0,1)*np.maximum(np.sin(a)*h[j]*.5+h[j]*.5,.0)[:,None]
    return sheet('shoe',X,mt,closed=True,sub=1,smooth=0)
def ribbonpath(name,W,w,mt,face=(0,-1,0),twist=0.,k=7,wav=.0):
    W=np.asarray(W,float);n=len(W);T=np.gradient(W,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];N=np.broadcast_to(V(*face),(n,3)).copy();N-=T*(N*T).sum(1)[:,None];N/=np.linalg.norm(N,axis=1)[:,None]+1e-9;S=np.cross(T,N);u=np.linspace(0,1,n);a=twist*np.sin(u*tau*1.3);S2=S*np.cos(a)[:,None]+N*np.sin(a)[:,None];x=np.linspace(-1,1,k);wv=np.broadcast_to(w,(n,));X=W[:,None]+S2[:,None]*(wv[:,None]*x[None]/2)[...,None]+N[:,None]*(wav*np.sin(u*40)[:,None]*x[None])[...,None];return sheet(name,X,mt,sub=1,smooth=0)
def handat(b,q,f,t):f=nrm(f);t=V(*t);t=nrm(t-f*(t@f));return (b.L[q][2],np.stack([f,t,np.cross(f,t)],1))
def grab(b,q,ax,f):
    """a fist round something that points along ax; f: the way the fingers point from the wrist. Gives hand and the middle of the grip"""
    ax=nrm(ax);f=V(*f);f=nrm(f-ax*(f@ax));p=b.L[q][2];pal=np.cross(f,ax)
    return (p,np.stack([f,ax,np.cross(f,ax)],1)),p+f*.085
def studio(w=1000,h=1250,cam=(0,-8.2,1.10),to=(0,0,1.03),fov=16.9,sm=46):
    fresh(sm,int(w*Q),int(h*Q));camera(to,cam,fov);scene().cycles.transparent_max_bounces=24;scene().render.film_transparent=True;scene().render.image_settings.color_mode='RGBA'
def lightset(warm=(1,.95,.88),cool=(.62,.76,1),e=1.,rim=1.,amb=.16,top=None):
    area((-2.6,-3.6,3.6),(0,0,1.1),1.3,300*e,warm);area((3.4,-2.2,1.4),(0,0,1.),1.4,60*e,cool);area((2.4,2.6,3.0),(0,0,1.2),1.2,300*e*rim,cool);area((-2.6,2.2,2.6),(0,0,1.1),1.2,230*e*rim,cool);area((0,-5,.6),(0,0,1.45),1.,34*e,warm)
    sky(V(*(top or cool))*.9,V(*cool)*.6,V(*cool)*.25,amb)
def skinneck(b,who,Y=(0,0,0)):
    """chest and throat in one piece; meets the neck of the head without a step"""
    from scipy.interpolate import griddata
    m=mat('nk',lin(WHO[who][2])*.92,rough=.55,emit=lin(WHO[who][2])*.92,power=.18,sss=.25);L,T=load(who);p0,R0=T['head'];q=[q for q in L if q['mesh'][0]=='h' and q['surf']==0][0];P=((q['P']-p0)@R0@RN.T)@rot(*Y).T+b.head;zc=b.head[2]-.012;k=np.abs(P[:,2]-zc)<.05;P=P[k];an=np.arctan2(P[:,0],-(P[:,1]-.01));ra=np.hypot(P[:,0],P[:,1]-.01);A3=np.r_[an-tau,an,an+tau];n=160;th=np.linspace(-pi,pi,n);z=np.linspace(1.12,zc+.022,60);TH,Z=np.meshgrid(th,z,indexing='ij');g=griddata(np.column_stack([A3*.08,np.tile(P[:,2],3)]),np.tile(ra,3),(TH*.08,np.clip(Z,zc-.004,None)),method='linear');g2=griddata(np.column_stack([A3*.08,np.tile(P[:,2],3)]),np.tile(ra,3),(TH*.08,np.clip(Z,zc-.004,None)),method='nearest');g=np.where(np.isfinite(g),g,g2);X1=np.stack([g*np.sin(TH),.01-g*np.cos(TH),Z],-1);X0=b.skin(TH,Z,-.002);w=ss(1.440,zc-.012,Z)[...,None];X=X0*(1-w)+X1*w;X[...,:2]+=(X[...,:2]*V(1,1)[:2]-np.array([0,.01]))*(-.012)*ss(zc,zc+.02,Z)[...,None];sheet('nk',X,m,smooth=0,sub=1);b.cut=zc-.002;return m
def saveraw(k):shot('/tmp/dr_%s_raw.png'%k)

def forearm(b,who,q=(-1,1),mt=None):
    m=mt or mat('fa',lin(WHO[who][2])*.95,rough=.5,sss=.2)
    for k in q:S_,E,W=b.L[k];d=nrm(W-E);limb(np.linspace(E,W+d*.022,12),np.linspace(.040,.029,12),m)
def trousers(b,mt,fat=1.35,end=.10,cuff=None):
    for q in(-1,1):
        H_,K_,A=b.G[q];W=spl([H_+V(0,0,.04),(H_+K_)/2,K_,(K_+A)/2,A+V(0,0,end)],40);u=np.linspace(0,1,40);R=np.interp(u,[0,.3,.5,.75,1],[.098,.086,.068,.066,cuff or .050])*(1+(fat-1)*np.sin(pi*np.clip(u*1.05,0,1))**.7);n=36;X=None;o=limb(W,R*(1+.02*np.sin(u*60)*(u>.6)),mt,k=n)
def boots(b,mt,top=.40,cuff=None,trimm=None):
    for q in(-1,1):
        H_,K_,A=b.G[q];d=nrm(K_-A);l=np.linalg.norm(K_-A);W=np.linspace(A+V(0,0,-.03),A+d*top,24);u=np.linspace(0,1,24);limb(W,np.interp(u,[0,.15,.5,.85,1],[.046,.045,.058,.067,.072]),mt);shoe(b,q,mt)
        if trimm:limb(np.linspace(A+d*(top-.035),A+d*(top+.012),6),np.full(6,.076),trimm);limb(np.linspace(A+d*.10,A+d*.125,4),np.full(4,.052),trimm)
def bracer(b,mt,metal=None,l0=.18,l1=.95,r0=.050,r1=.040,gem=None,q=(-1,1)):
    for k in q:
        S_,E,W=b.L[k];d=W-E;W_=np.linspace(E+d*l0,E+d*l1,20);limb(W_,np.linspace(r0,r1,20),mt)
        if metal:
            for u in(l0,l1,(l0+l1)/2):c=E+d*u;limb(np.linspace(c-nrm(d)*.010,c+nrm(d)*.010,5),np.array([.9,1.06,1.10,1.06,.9])*np.interp(u,[l0,l1],[r0,r1])*1.04,metal)
def tight(b,mt,q=(-1,1),r=(.066,.054,.046,.036),puff=1.):
    for k in q:
        S_,E,W=b.L[k];S0=V(k*(b.sh-.055),.008,b.zs-.028);Wy=spl([S0,S_+nrm(E-S_)*.04,(S_+E)/2,E,(E+W)/2,W],60);u=np.linspace(0,1,60);limb(Wy,np.interp(u,[0,.2,.55,1],r)*(1+.035*np.sin(u*70)*np.exp(-((u-.57)/.12)**2)),mt,k=32)

def faceshell(who,a,z,off=.006):
    """how far the face reaches at the angle a and height z over the joint (upright head)"""
    L,T=load(who);p0,R0=T['head'];q=[q for q in L if q['mesh'][0]=='h' and q['surf']==0][0];P=(q['P']-p0)@R0@RN.T;k=P[:,2]>-.02;P=P[k];an=np.arctan2(P[:,0],-(P[:,1]-.03));ra=np.hypot(P[:,0],P[:,1]-.03);from scipy.interpolate import griddata
    pt=np.column_stack([an*.10,P[:,2]]);qy=(np.asarray(a)*.10,np.maximum(np.asarray(z),.052));g=griddata(pt,ra,qy,method='linear');g=np.where(np.isfinite(g),g,griddata(pt,ra,qy,method='nearest'))+off;
    from scipy.ndimage import gaussian_filter,maximum_filter;g=gaussian_filter(maximum_filter(g,3),1.6);return np.stack([g*np.sin(a),.03-g*np.cos(a),z],-1)
def plates(b,mts,ths,z0,z1,rows,w,h,flare=.28,off=.045,tipc=None,shape=None,col=None,lit=0.,seed=0,scale=1.):
    """rows of little plates over a cone; ths: from,to"""
    s=Sw();n=22;t=np.linspace(0,tau,n,endpoint=False);x=np.cos(t);y=np.sin(t);px=np.sign(x)*np.abs(x)**.55*w/2;pz=np.where(y<0,-np.abs(y)**.8*h*.55,np.abs(y)**.4*h*.45);plate(s,np.column_stack([px,pz]),.0035,1,col,lit,0.,.004);s.gem((0,-.004,h*.25),.0042,1,srgb('#fff0c0'),0,(1,1,1));s.tube(np.column_stack([px*.70,np.full(n,-.0042),pz*.72])[[*range(n),0]],.0011,1,srgb('#fff0c8'),k=5);o=s.data('pl',mts);o.hide_render=True
    for r_ in range(rows):
        z=z0-(z0-z1)*r_/max(rows-1,1);fl=(z0-z)*flare;rx,ry,_=b.tor(min(max(z,.95),1.4));L=(ths[1]-ths[0])*((rx+ry)/2+fl+off);k=max(2,int(round(L/(w*.90))))
        for i in range(k):a=ths[0]+(i+.5)/k*(ths[1]-ths[0]);p=b.skin(np.array(a),np.array(max(z,.95)),off+fl+.003*(rows-r_));p[2]=z;o_=np.array([sin(a),-cos(a),0]);up=nrm(V(0,0,1)-o_*flare*1.25);m=np.eye(4);m[:3,1]=-nrm(o_+V(0,0,flare));m[:3,2]=nrm(up-m[:3,1]*(up@m[:3,1]));m[:3,0]=np.cross(m[:3,1],m[:3,2]);m[:3,3]=p;copy(o,m,scale)
    return o
