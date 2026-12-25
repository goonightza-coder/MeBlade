"""Weapons, shields, rings and necklaces. Everything is real geometry in the game's own format."""
import sys
from forge import *
from scipy.spatial import ConvexHull
class Dummy:pass
def new():
    h=Dummy();h.B={b:np.eye(4) for b in BONES};h.F={};m=Model(h);F=Forge(m);return m,F
I='weapon';TAU=2*np.pi
def rot(ax,a):
    ax=np.array(ax,float);ax/=np.linalg.norm(ax);K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def place(P,at=(0,0,0),R=None,s=1.):
    P=np.asarray(P,float)*s;return (P if R is None else P@np.asarray(R).T)+np.array(at,float)
def solid(F,mat,fn,nu,nv,closed=True,ref=None,uv=None,at=(0,0,0),R=None,s=1.,tint=1.):
    u,v=np.meshgrid(np.linspace(0,1,nu,endpoint=not closed),np.linspace(0,1,nv));P=place(fn(u,v),at,R,s)
    rf=None if ref is None else place(np.asarray(ref,float),at,R,s);F.grid(mat,P,F.W(I),closed=closed,ref=rf,uv=uv,tint=tint);return P
def ball(F,mat,at,r,nu=16,nv=9,sc=(1,1,1),R=None,tint=1.):
    solid(F,mat,lambda u,v:np.stack([np.sin(np.pi*v)*np.sin(u*TAU)*sc[0],-np.cos(np.pi*v)*sc[1],np.sin(np.pi*v)*np.cos(u*TAU)*sc[2]],-1)*r,nu,nv,at=at,R=R,tint=tint)
def torus(F,mat,at,R0,r,R=None,nu=40,sides=8,sy=1.,flat=1.):
    a=np.linspace(0,TAU,nu,endpoint=False);F.tube(mat,place(np.stack([R0*np.cos(a),R0*sy*np.sin(a),0*a],-1),at,R),r,F.W(I),closed=True,sides=sides,flat=flat)
def lathe(F,mat,prof,at=(0,0,0),R=None,nu=24,sx=1.,sz=1.,flute=0.,fn=0,uv=None):
    p=np.array(prof,float);t=np.linspace(0,1,len(p))
    def f(u,v):
        r=np.interp(v,t,p[:,0]);y=np.interp(v,t,p[:,1]);k=1+flute*np.cos(u*TAU*fn);return np.stack([r*k*np.sin(u*TAU)*sx,y,r*k*np.cos(u*TAU)*sz],-1)
    return solid(F,mat,f,nu,len(p),at=at,R=R,uv=uv)
def hull(F,mat,pts,at=(0,0,0),R=None,s=1.,tint=1.,bevel=None):
    """a cut stone: every facet flat"""
    lo=np.asarray(pts,float);lo=(lo-lo.mean(0));lo=lo/np.abs(lo).max();P=place(pts,at,R,s);H=ConvexHull(P);U=[];c=P.mean(0);eq=np.round(H.equations,3);V=[];N=[];T=[]
    for sx,e in zip(H.simplices,H.equations):
        a=P[sx];n=e[:3]
        if np.cross(a[1]-a[0],a[2]-a[0])@n<0:a=a[::-1]
        k=len(V);V+=list(a);N+=[n]*3;ix=sx if (P[sx][0]==a[0]).all() else sx[::-1];U+=list(lo[ix]@np.array([[1,0],[0,.45],[0,1.]]));T.append([k,k+1,k+2])
    V=np.array(V);C=np.ones((len(V),4));C[:,1]=0;C[:,2]=tint;F.m.add(mat,V,np.array(T),np.array(U),F.W(I),N=np.array(N),C=C)
def ringpts(r,y,n,ph=0.,sx=1.,sz=1.):a=np.arange(n)*TAU/n+ph;return np.stack([r*np.cos(a)*sx,np.full(n,y),r*np.sin(a)*sz],-1)
def cut(kind='round',n=8,sx=1.,sz=1.):
    """stones look along +y, girdle radius 1"""
    if kind=='round':return np.concatenate([ringpts(.56,.36,n,TAU/n/2,sx,sz),ringpts(.82,.22,n,0,sx,sz),ringpts(1,.03,2*n,0,sx,sz),ringpts(1,-.03,2*n,0,sx,sz),ringpts(.45,-.52,n,TAU/n/2,sx,sz),[[0,-.86,0]]])
    if kind=='step':
        o=[]
        for r,y in((.62,.36),(.84,.24),(1,.05),(1,-.05),(.72,-.38),(.35,-.62)):
            c=.32*r;x,z=r*sx,r*sz;o+=[[x-c*sx,y,z],[x,y,z-c*sz],[x,y,-z+c*sz],[x-c*sx,y,-z],[-x+c*sx,y,-z],[-x,y,-z+c*sz],[-x,y,z-c*sz],[-x+c*sx,y,z]]
        return np.array(o)
    if kind=='pear':
        o=[]
        for r,y in((.55,.34),(.80,.22),(1,.03),(1,-.03),(.5,-.45)):
            a=np.arange(16)*TAU/16;rr=r*(1+.55*np.clip(np.sin(a),0,1)**6);o.append(np.stack([rr*np.cos(a)*(1-.25*np.clip(np.sin(a),0,1)),0*a+y,rr*np.sin(a)],-1))
        return np.concatenate(o+[np.array([[0,-.75,.1]])])
    if kind=='star':
        o=[]
        for r,y in((.5,.36),(1,.04),(1,-.04),(.4,-.5)):o.append(ringpts(r,y,8,0 if r==1 else TAU/16))
        return np.concatenate(o)
def shard(F,mat,at,r,h0,h1,R=None,n=6,tint=1.,seed=0):
    g=np.random.default_rng(seed);j=1+g.normal(0,.10,n)[:,None];a=ringpts(r,-h0*.45,n);b=ringpts(r*.92,h1*.55,n);a*=np.concatenate([j,j*0+1,j],1);b*=np.concatenate([j,j*0+1,j],1);a[:,1]+=g.normal(0,h0*.06,n);b[:,1]+=g.normal(0,h1*.07,n)
    hull(F,mat,np.concatenate([a,b,[[r*.12,-h0,0]],[[-r*.1,h1,r*.1]]]),at,R,tint=tint)
def feather(F,mat,root,dirn,nrm,L,w,bend=.2,rim=None,n=12):
    """one metal feather with a rib; dirn grows, nrm faces the viewer"""
    d=np.array(dirn,float);d/=np.linalg.norm(d);z=np.array(nrm,float);z-=d*z.dot(d);z/=np.linalg.norm(z);x=np.cross(d,z)
    t=np.linspace(0,1,n);c=np.array(root,float)+d*(t*L)[:,None]+x*(bend*L*t**2)[:,None];hw=w*np.sin(np.clip(t*.93+.07,0,1)**.62*np.pi)**.8
    s=np.linspace(-1,1,7);P=c[:,None]+x*(hw[:,None]*s[None])[...,None]+z*((.16*w)*(1-np.abs(s))[None]*(hw/w)[:,None]+.10*w*np.exp(-(s/.13)**2)[None]*(1-t)[:,None]+.03*w*np.sin((np.abs(s)*1.2+t[:,None]*3)*22)*(np.abs(s)>.2))[...,None]
    F.grid(mat,P,F.W(I),ref=P-z*.3*w)
    F.grid(mat,P-z*.05*w*np.ones_like(P),F.W(I),ref=P+z*.3*w)
def wing(F,mat,root,side,L,w,nrm=(0,0,-1),a0=20,a1=95,n=6,bend=.22,layers=2,mat2=None,up=(0,1,0)):
    """a fan of feathers opening to one side"""
    up=np.array(up,float);z=np.array(nrm,float);x=np.cross(up,z)*side
    for ly in range(layers):
        for i in range(n):
            k=i/(n-1);a=np.deg2rad(lerp(a0,a1,k));d=up*np.cos(a)+x*np.sin(a);l=L*(1-.42*k)*(1-.38*ly);feather(F,mat if ly==0 else (mat2 or mat),np.array(root,float)+z*(.010*ly+.0022*(n-i))*L*4+x*.0,d,z,l,w*(1-.15*k),bend=-side*bend*(1 if np.dot(np.cross(d,z),x)*side>0 else -1)*side)
def grip(F,y0,y1,r=.0135,mat='leather2',wire=None,sz=.85,turn=8):
    solid(F,mat,lambda u,v:np.stack([(r*(1+.16*np.sin(v*np.pi))+.0013*np.sin(v*turn*TAU+u*TAU))*np.sin(u*TAU),lerp(y0,y1,v),(r*(1+.16*np.sin(v*np.pi))+.0013*np.sin(v*turn*TAU+u*TAU))*sz*np.cos(u*TAU)],-1),14,60)
    if wire:
        t=np.linspace(0,1,int(turn*14));a=-t*turn*TAU+.6;rr=r*(1+.16*np.sin(t*np.pi))+.0012;F.tube(wire,np.stack([rr*np.sin(a),lerp(y0,y1,t),rr*sz*np.cos(a)],-1),.0011,F.W(I),sides=5)
def quillon(F,mat,L,y,r,droop=0.,end=1.6,sz=1.,nv=41,point=0.):
    def f(u,v):
        t=2*v-1;s=np.abs(t);w=r*(1-.35*s+(end-1)*np.exp(-((s-.93)/.07)**2))*(1-np.clip((s-.96)/.04,0,1)**2*.96);return np.stack([t*L,y+droop*s**2+w*np.sin(u*TAU),w*sz*np.cos(u*TAU)],-1)
    return solid(F,mat,f,14,nv)
def bladeshape(F,prof,y0,y1,t,mat='blade',edge='blade_edge',cx=None,bevel=.62,full=0.,n=60,ridge=1.,core=None,corew=.10):
    """double-edged blade from a half-width profile prof(k); cx bends it; core = glowing middle strip"""
    k=np.linspace(0,1,n);Y=lerp(y0,y1,k);hw=np.maximum(prof(k),.0004);c=0*k if cx is None else cx(k);th=t/2*np.clip(hw/hw.max()*1.25,.08,1)
    for sz in(1,-1):
        for sx in(1,-1):
            pt=lambda a,b:np.stack([c+sx*hw*a,Y,sz*th*b],-1)
            seg=[((1.,0),(bevel,.72),edge),((bevel,.72),(corew+.14,ridge),mat),((corew+.14,ridge),(corew,ridge-.45*full),mat),((corew,ridge-.45*full),(0,ridge-.5*full),core or mat)]
            for a,b,mm in seg:F.grid(mm,np.stack([pt(*a),pt(*b)],1),F.W(I),ref=np.stack([c,Y,0*Y],-1)[:,None])
def claws(F,mat,at,R,r,n=4,h=.5,ph=0.,th=.10):
    for i in range(n):
        a=ph+i*TAU/n;p=np.array([[.55,-.85,.55],[.98,-.4,.98],[1.10,.05,1.10],[.92,.30,.92]])*[np.cos(a),1,np.sin(a)];F.tube(mat,place(p*r,at,R),th*r*np.array([1.1,1.,.95,.75]),F.W(I),sides=7);ball(F,mat,place(p[-1]*r,at,R),th*r*.95,8,6)
def gemset(F,stone,metal,at,R,r,kind='round',sx=1.,sz=1.,cl=4,halo=0,hstone='diamond',n=8,ph=None,bez=True):
    hull(F,stone,cut(kind,n,sx,sz)*r,at,R)
    if bez:
        a=np.linspace(0,TAU,36,endpoint=False);F.tube(metal,place(np.stack([np.cos(a)*r*1.02*sx,0*a-.10*r,np.sin(a)*r*1.02*sz],-1),at,R),r*.11,F.W(I),closed=True,sides=7)
        F.tube(metal,place(np.stack([np.cos(a)*r*.72*sx,0*a-.55*r,np.sin(a)*r*.72*sz],-1),at,R),r*.09,F.W(I),closed=True,sides=7)
    if cl:
        for i in range(cl):
            a=(np.pi/4 if ph is None else ph)+i*TAU/cl;p=np.array([[.66,-.75],[.96,-.35],[1.08,.02],[.90,.26]]);q=np.stack([p[:,0]*np.cos(a)*sx,p[:,1],p[:,0]*np.sin(a)*sz],-1)*r;F.tube(metal,place(q,at,R),r*np.array([.09,.09,.085,.07]),F.W(I),sides=7);ball(F,metal,place(q[-1],at,R),r*.085,8,6)
    if halo:
        for i in range(halo):
            a=i*TAU/halo;c=np.array([np.cos(a)*r*(sx+.34),-.06*r,np.sin(a)*r*(sz+.34)]);p=place(c,at,R);hull(F,hstone,cut('round',6)*r*.155,p,R)
            b=np.linspace(0,TAU,10,endpoint=False);F.tube(metal,place(c+np.stack([np.cos(b),0*b-.35,np.sin(b)],-1)*r*.17,at,R),r*.045,F.W(I),closed=True,sides=5)
        a=np.linspace(0,TAU,40,endpoint=False)
        for k_ in(.16,.54):F.tube(metal,place(np.stack([np.cos(a)*r*(sx+k_),0*a-.14*r,np.sin(a)*r*(sz+k_)],-1),at,R),r*.055,F.W(I),closed=True,sides=6)
# ================================================================ swords and shields
def sword_c(F):
    bladeshape(F,lambda k:.0255*(1-.28*k)*np.clip((1-k)/.13,0,1)**.62,.075,.86,.0085,full=.8)
    quillon(F,'steel2',.092,.068,.0085,0.,1.25,sz=1.1);grip(F,-.080,.056,.0135,'leather',turn=9);lathe(F,'steel2',[(.001,-.022),(.020,-.020),(.0265,-.010),(.0265,.010),(.020,.020),(.001,.022)],at=(0,-.103,0),R=rot((1,0,0),np.pi/2),nu=28)
    lathe(F,'steel2',[(.018,0),(.019,.006),(.017,.012)],at=(0,.050,0),nu=16)
def sword_r(F):
    bladeshape(F,lambda k:.029*(1-.22*k+.10*np.exp(-((k-.62)/.18)**2))*np.clip((1-k)/.17,0,1)**.66,.085,.92,.0100,full=1.)
    def g(u,v):t=2*v-1;s=np.abs(t);w=.0098*(1-.25*s)+.006*np.exp(-((s-.94)/.05)**2);w=w*(1-np.clip((s-.97)/.03,0,1)**2*.95);return np.stack([t*.118*(1-.0*s),.074+.052*s**2.4-.012*np.sin(s*np.pi)+w*np.sin(u*TAU),w*1.1*np.cos(u*TAU)],-1)
    solid(F,'gold',g,16,49)
    for sz in(1,-1):
        R=rot((1,0,0),sz*np.pi/2);solid(F,'goldwork',lambda u,v:np.stack([lerp(.0,.026,v)*np.sin(u*TAU),.013-.004*v**2+0*u,lerp(.0,.026,v)*np.cos(u*TAU)],-1),30,5,at=(0,.078,0),R=R,ref=[[[0,-.1,0]]],uv=np.stack(np.meshgrid(np.linspace(0,2,31),np.linspace(.02,.23,5)),-1));gemset(F,'sapphire','gold',(0,.078,sz*.0165),R,.0115,cl=0)
        for i in range(12):
            a=i*TAU/12;d=np.array([np.sin(a),np.cos(a),0]);l=.046 if i%2==0 else .036;c=np.array([0,.078,sz*.010]);p=np.array([np.cos(a),-np.sin(a),0]);hull(F,'gold',[c+d*.022+p*.006,c+d*.022-p*.006,c+d*l,c+d*.026+[0,0,sz*.0052],c+d*.022-[0,0,sz*.004]])
    grip(F,-.098,.050,.0138,'blue_leather','gold',turn=11);lathe(F,'gold',[(.0165,0),(.0195,.005),(.0165,.010)],at=(0,.046,0),nu=20);lathe(F,'gold',[(.0165,0),(.0195,.005),(.0165,.010)],at=(0,-.106,0),nu=20)
    lathe(F,'gold',[(.001,-.050),(.010,-.046),(.013,-.040),(.025,-.026),(.028,-.012),(.020,.002),(.014,.010)],at=(0,-.112,0),nu=24,sz=.8,flute=.05,fn=8)
def sword_l(F):
    pr=lambda k:.036*(1-.10*k+.22*np.exp(-((k-.05)/.05)**2)+.16*np.exp(-((k-.68)/.15)**2))*np.clip((1-k)/.22,0,1)**.72
    bladeshape(F,pr,.105,1.00,.0125,mat='whiteblade',full=1.,core='glow_gold',corew=.07,bevel=.66)
    for sz in(1,-1):
        for i in range(7):
            y=.24+i*.085;q=np.array([[-.012,y,0],[0,y+.020,0],[.012,y,0],[0,y-.020,0]])+[0,0,sz*.0068];F.tube('gold',q,.0012,F.W(I),closed=True,sides=5)
        for sd in(1,-1):F.tube('gold',np.stack([sd*pr(np.linspace(.02,.80,50))*.60,np.linspace(.105+.02*.895,.105+.80*.895,50),0*np.linspace(0,1,50)+sz*.0052],-1),.0012,F.W(I),sides=5)
    for sd in(1,-1):
        for sz in(1,-1):
            for ly,(L,n,a0,a1) in enumerate(((.150,6,48,128),(.100,5,55,125))):
                for i in range(n):
                    k=i/(n-1);a=np.deg2rad(lerp(a0,a1,k));d=np.array([sd*np.sin(a),np.cos(a),0]);feather(F,'gold' if ly==0 else 'ivory',np.array([sd*.012,.088,sz*(.006+.004*ly+.0007*(n-i))]),d,(0,0,sz),L*(1-.35*k),.0155*(1-.15*k),bend=.18*(-1 if sd*sz>0 else 1))
    for sz in(1,-1):
        R=rot((1,0,0),sz*np.pi/2);torus(F,'gold',(0,.090,sz*.016),.027,.0035,nu=40);solid(F,'goldwork',lambda u,v:np.stack([lerp(.012,.026,v)*np.sin(u*TAU),.017+.002*np.sin(v*np.pi),lerp(.012,.026,v)*np.cos(u*TAU)],-1),36,5,at=(0,.090,0),R=R,ref=[[[0,-.1,0]]],uv=np.stack(np.meshgrid(np.linspace(0,2,37),np.linspace(.02,.23,5)),-1));gemset(F,'sunstone','gold',(0,.090,sz*.022),R,.0165,cl=4)
    grip(F,-.125,.060,.0142,'white_leather','gold',turn=13);
    for y in(.052,-.132):lathe(F,'gold',[(.017,0),(.021,.006),(.017,.012)],at=(0,y,0),nu=20)
    for i in range(6):a=i*TAU/6;feather(F,'gold',(.010*np.sin(a),-.128,.010*np.cos(a)),(.45*np.sin(a),-1,.45*np.cos(a)),(np.sin(a),.3,np.cos(a)),.052,.011,bend=.0,n=9)
    hull(F,'sunstone',cut('round',8)*.017,(0,-.176,0),rot((1,0,0),np.pi))
def heater(F,W=.315,H0=.50,H1=-.60,curv=1.05,topk=.035,power=2.1,mid=-.05):
    wid=lambda y:W*np.where(y>mid,1-.05*((y-mid)/.55)**2,np.sqrt(np.clip(1-(np.clip(mid-y,0,None)/(mid-H1))**power,0,1)))
    def sh(s,v,k=1.,dz=0.):
        y=lerp(H1,H0,v);w=wid(y)*k;x=s*w;yy=y*k+(1-k)*(H0+H1)/2+topk*(1-np.abs(s)**1.6)*sst(-.2,H0,y)*k;return np.stack([x,yy,curv*x*x+.10*(yy-.05)**2-.055-dz],-1)
    return sh,wid
def rimpath(sh,n=48):
    s1=np.concatenate([np.linspace(-1,1,25),np.ones(n),-np.ones(n)]);v1=np.concatenate([np.ones(25),np.linspace(1,0,n),np.linspace(0,1,n)]);return lambda k,dz:sh(s1,np.clip(v1,.002,1)**.9,k,dz)
def shield_c(F):
    sh,wd=heater(F,.29,.40,-.50,.9,.02,1.8,-.0);B=np.array([[[0,0,.6]]]);n=7
    for i in range(n):   # planks
        s0,s1=-1+2*i/n,-1+2*(i+1)/n;s,v=np.meshgrid(np.linspace(s0+.012,s1-.012,6),np.linspace(0,1,30)**.9);P=sh(s,v,.965,.0);t=(s-s0)/(s1-s0);P[...,2]+=.010*np.abs(2*t-1)**5;F.grid('wood',P,F.W(I),ref=B,uv=np.stack([P[...,1]*1.0+i*.37,P[...,0]*1.0+i*.21],-1),tint=.8+.35*((i*7)%5)/5)
    s,v=np.meshgrid(np.linspace(-1,1,15),np.linspace(0,1,20)**.9);F.grid('wood',sh(s,v,.98,-.018),F.W(I),ref=np.array([[[0,0,-.9]]]))
    r=rimpath(sh);F.grid('steel2',np.stack([r(.90,.004),r(.905,.009),r(.995,.008),r(1.,-.004),r(.99,-.020)]),F.W(I),ref=np.stack([r(.94,-.1)]*5))
    lathe(F,'steel',[(.001,.045),(.030,.040),(.052,.022),(.062,.004),(.082,.0),(.084,-.004)],at=(0,.0,-.062),R=rot((1,0,0),-np.pi/2),nu=36)
    for y in(.0,):
        for sd in(1,-1):
            x=np.linspace(.078,.262,14)*sd;P=np.stack([np.stack([x,0*x+y+q*(.018-.10*0),.9*x*x+.10*(y-.05)**2-.066-0*x],-1) for q in(-1,-.8,.8,1)]);P[0,:,2]+=.006;P[-1,:,2]+=.006;F.grid('steel2',P,F.W(I),ref=B)
    pr=r(.95,.009);F.rivets('steel',pr[::5],np.tile([0,0,-1.],(len(pr[::5]),1)),.0085,F.W(I))
    a=np.arange(8)*TAU/8;F.rivets('steel',np.stack([.073*np.cos(a),.073*np.sin(a),0*a-.063],-1),np.tile([0,0,-1.],(8,1)),.006,F.W(I))
def shield_r(F):
    import tank
    class G:pass
    g=G();w0=F.world
    F.world=lambda b,P:np.asarray(P,float);tank.shield(F);F.world=w0
def shield_l(F):
    sh,wd=heater(F,.285,.44,-.66,1.0,.06,1.7,.05);B=np.array([[[0,0,.6]]]);z=lambda x,y:1.0*x*x+.10*(y-.05)**2-.055
    s,v=np.meshgrid(np.linspace(-1,1,41),np.linspace(0,1,51)**.9);P=sh(s,v,.90,.004);P[...,2]-=.022*np.exp(-(P[...,0]/.030)**2)+.006*np.cos(P[...,0]*46)*np.exp(-(P[...,0]/.2)**2)*0;F.grid('ivory_enamel',P,F.W(I),ref=B)
    F.grid('gold_dark',sh(s[::2,::2],v[::2,::2],.985,-.014),F.W(I),ref=np.array([[[0,0,-.9]]]))
    r=rimpath(sh,60);n=len(r(1,0));R_=np.stack([r(k,d) for k,d in((.86,.004),(.865,.013),(.92,.017),(.985,.013),(1.,.002),(.995,-.014))]);L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(R_[2],axis=0),axis=1))]);F.grid('goldwork',R_,F.W(I),uv=np.stack([np.broadcast_to(L/L[-1]*12,(6,n)),np.broadcast_to(np.array([.0,.02,.125,.23,.25,.26])[:,None],(6,n))],-1),ref=np.stack([r(.94,-.10)]*6))
    for k,d,q in((.862,.014,.0045),(.99,.012,.006)):F.tube('gold',r(k,d),q,F.W(I),sides=8)
    # great wings spreading over the field and past the edge
    for sd in(1,-1):
        for ly,(L_,m_,a0,a1,w) in enumerate(((.50,8,16,118,.040),(.34,7,20,120,.034),(.20,6,24,122,.028))):
            for i in range(m_):
                k=i/(m_-1);a=np.deg2rad(lerp(a0,a1,k));d=np.array([sd*np.sin(a),np.cos(a),0]);root=np.array([sd*.030,.045,0]);root[2]=z(root[0],root[1])-.026-.010*ly-.0014*(m_-i);LL=L_*(1-.40*k**1.2);dz=.16*np.sin(a)*(.6);feather(F,'gold' if ly!=1 else 'ivory',root,d+np.array([0,0,dz]),(0,0,-1),LL,w*(1-.2*k),bend=.16*sd,n=14)
    R=rot((1,0,0),-np.pi/2);c=(0,.045,-.112);lathe(F,'gold',[(.072,-.030),(.074,.0),(.066,.010),(.060,.006),(.052,.012),(.050,.0)],at=c,R=R,nu=44)
    for i in range(24):
        a=i*TAU/24;d=np.array([np.sin(a),np.cos(a),0]);p=np.array([np.cos(a),-np.sin(a),0]);l=.128 if i%3==0 else .100;q=np.array(c)+[0,0,.004];hull(F,'gold',[q+d*.066+p*.0085,q+d*.066-p*.0085,q+d*l,q+d*.072-[0,0,.012],q+d*.066+[0,0,.008]])
    gemset(F,'sunstone','gold',(0,.045,-.118),R,.040,cl=6,n=10)
    for y,q in((-.16,.017),(-.24,.014),(-.31,.011),(-.37,.009)):gemset(F,'sapphire','gold',(0,y,z(0,y)-.030),R,q,kind='step',sx=.8,sz=1.15,cl=0)
    for sd in(1,-1):feather(F,'gold',(sd*.0,.43,-.055),(sd*.42,1,0),(0,0,-1),.17,.030,bend=.25*sd);
    feather(F,'gold',(0,.42,-.060),(0,1,0),(0,0,-1),.21,.034,bend=0)
# ================================================================ daggers
def wrapdag(F,g='leather2',w=None,end='steel2',r=.0125,y0=-.075,y1=.052):grip(F,y0,y1,r,g,w,turn=8)
def dagger_c(F):
    bladeshape(F,lambda k:.0165*(1-.18*k)*np.clip((1-k)/.30,0,1)**.8,.066,.44,.0075,full=0.);quillon(F,'steel2',.045,.060,.0075,.006,1.2);wrapdag(F,'leather')
    lathe(F,'steel2',[(.001,-.014),(.013,-.011),(.017,0),(.013,.008),(.010,.012)],at=(0,-.084,0),nu=18,sz=.85)
def curved(F,pr,cx,y0,y1,t,spine=None,mat='blade',rune='rune',rk=(.12,.78),n=60):
    k=np.linspace(0,1,n);Y=lerp(y0,y1,k);hw=pr(k);c=cx(k);dx=np.gradient(c,Y);nx=1/np.sqrt(1+dx**2);ny=-dx*nx
    pt=lambda a,b,sz:np.stack([c+a*hw*nx,Y+a*hw*ny,sz*t/2*b*np.clip(hw/hw.max()*1.3,.1,1)],-1)
    for sz in(1,-1):
        for a,b,mm in(((-1,0),(-.42,.70),'blade_edge'),((-.42,.70),(.30,1.),mat),((.30,1.),(.86,.72),mat),((.86,.72),(1.,.0),'blade_edge')):F.grid(mm,np.stack([pt(*a,sz),pt(*b,sz)],1),F.W(I),ref=np.stack([c,Y,0*Y],-1)[:,None])
        if rune:
            m_=(k>rk[0])&(k<rk[1]);F.tube(rune,pt(.30,1.02,sz)[m_],.0013,F.W(I),sides=5)
            for q in np.nonzero(m_)[0][3::5]:p0=pt(.30,1.02,sz)[q];p1=pt(-.05,.92,sz)[min(q+2,n-1)];F.tube(rune,np.array([p0,p1]),.0009,F.W(I),sides=4)
    return pt
def dagger_r(F):
    curved(F,lambda k:.0205*(1-.15*k+.12*np.sin(k*np.pi))*np.clip((1-k)/.42,0,1)**.62,lambda k:.105*k**2.2-.012*np.sin(k*np.pi),.075,.58,.0085)
    def g(u,v):t=2*v-1;s=np.abs(t);w=.0080*(1-.45*s)+.0004;return np.stack([t*.062,.064+.026*t*s+w*np.sin(u*TAU),w*1.15*np.cos(u*TAU)],-1)
    solid(F,'silver',g,14,31)
    for sz in(1,-1):gemset(F,'amethyst','silver',(0,.064,sz*.0095),rot((1,0,0),sz*np.pi/2),.0088,cl=0)
    wrapdag(F,'violet_leather','silver');lathe(F,'silver',[(.001,-.030),(.006,-.022),(.015,-.008),(.017,.0),(.012,.008)],at=(0,-.082,0),nu=18,sz=.85,flute=.06,fn=6);lathe(F,'silver',[(.0135,0),(.016,.004),(.0135,.008)],at=(0,.048,0),nu=16)
def dagger_l(F):
    wave=lambda k:.020*np.sin(k*np.pi*3.1)*(1-.45*k)+.030*k**2
    curved(F,lambda k:.0235*(1-.35*k+.16*np.exp(-((k-.04)/.05)**2))*np.clip((1-k)/.30,0,1)**.7,wave,.056,.66,.0095,mat='nightblade',rk=(.03,.90),n=90)
    # crescent moon guard
    a=np.linspace(-2.25,2.25,60);w=np.cos(a/2.25*np.pi/2)**.7
    F.tube('silver',np.stack([.062*np.sin(a),.116-.056*np.cos(a),0*a],-1),.0088*w+.0006,F.W(I),sides=10);F.tube('silver_dark',np.stack([.048*np.sin(a*.86),.110-.044*np.cos(a*.86),0*a],-1),.0036*w+.0004,F.W(I),sides=8)
    for sd in(1,-1):
        for i in range(3):feather(F,'silver',(sd*(.040+.010*i),.068+.016*i,0),(sd*1.,-.15+.35*i,0),(0,0,-1),.050-.008*i,.0085,bend=.35*sd,n=9)
    for sz in(1,-1):gemset(F,'amethyst_glow','silver',(0,.064,sz*.0100),rot((1,0,0),sz*np.pi/2),.0135,cl=4,halo=0)
    for t_ in(-1.5,-1.0,1.0,1.5):hull(F,'diamond',cut('round',6)*.0042,(.062*np.sin(t_),.116-.056*np.cos(t_),-.0085),rot((1,0,0),-np.pi/2))
    grip(F,-.090,.050,.0128,'violet_leather','silver',turn=11)
    for y in(.045,-.098):lathe(F,'silver',[(.014,0),(.0175,.005),(.014,.010)],at=(0,y,0),nu=20)
    F.tube('silver',np.array([[0,-.095,0],[0,-.112,0]]),.0075,F.W(I),sides=10);a=np.linspace(-1.9,1.9,40);F.tube('silver',np.stack([.021*np.sin(a),-.124+.021*np.cos(a)*-1,0*a],-1),.0052*np.cos(a/1.9*np.pi/2)**.6+.0004,F.W(I),sides=8);hull(F,'amethyst_glow',cut('round',7)*.0105,(0,-.120,0),rot((1,0,0),-np.pi/2))
# ================================================================ staves
def shaft(F,y0,y1,r=.0150,mat='wood',tw=.007,knots=True):
    sw=lambda y:np.stack([tw*np.sin(y*7),y,tw*.85*np.cos(y*5.3)],-1);y=np.linspace(y0,y1,70);k=.0035*np.sin(y*21)+.0025*np.sin(y*47+1) if knots else 0*y;F.tube(mat,sw(y),r+k+.004*sst(y1-.2,y1,y),F.W(I),sides=11);return sw
def staff_c(F):
    sw=shaft(F,-.95,.52,.0165,tw=.012);top=sw(np.array(.52));g=np.random.default_rng(2)
    for i in range(3):   # forked top
        a=i*TAU/3+.4;t=np.linspace(0,1,18);q=np.stack([(.010+.050*np.sin(t*2.6)**1.0)*np.cos(a+t*.7),.50+.20*t,(.010+.050*np.sin(t*2.6)**1.0)*np.sin(a+t*.7)],-1)+top*[1,0,1];F.tube('wood',q,.0125*(1-.62*t)+.0012*np.sin(t*25),F.W(I),sides=8)
    shard(F,'raw_crystal',top*[1,0,1]+[0,.615,0],.024,.060,.080,rot((.3,0,1),.12),seed=4)
    for i in range(9):y=.488+i*.0062;torus(F,'rope',top*[1,0,1]+[0,y,0],.0215,.0036,R=rot((1,0,0),np.pi/2)@rot((0,1,0),.05*(-1)**i),nu=20,sides=6)
    grip(F,-.12,.12,.0195,'leather',turn=9,sz=1.)
    for dx,l in((.026,.10),(.018,.14)):F.tube('rope',np.array([[dx,.49,-.01],[dx+.010,.49-l*.5,-.016],[dx+.006,.49-l,-.014]]),.0022,F.W(I),sides=5);hull(F,'raw_crystal',cut('round',6)*.009,(dx+.006,.485-l,-.014))
def staff_r(F):
    sw=shaft(F,-.95,.50,.0155,tw=.004,knots=False,mat='darkwood');c=.665
    for i in range(6):
        a=i*TAU/6;t=np.linspace(0,1,26);r=.016+.074*np.sin(t*2.72)**1.05;an=a+t*1.15;F.tube('gold',np.stack([r*np.cos(an),.475+.37*t,r*np.sin(an)],-1),.0085*(1-.78*t)+.0008,F.W(I),sides=8)
    for y,r in((.505,.040),(.53,.052)):torus(F,'gold',(0,y,0),r,.0035,R=rot((1,0,0),np.pi/2))
    hull(F,'crystal',np.concatenate([ringpts(.036,-.035,6),ringpts(.033,.030,6),[[0,-.105,0],[0,.120,0]]]),(0,c,0));
    for y0 in(.44,-.13,.13,-.93):lathe(F,'goldwork' if y0==.44 else 'gold',[(.018,0),(.0255,.006),(.0235,.020),(.0255,.034),(.018,.040)],at=(0,y0,0),nu=26,uv=np.stack(np.meshgrid(np.linspace(0,2,27),np.linspace(.02,.23,5)),-1))
    grip(F,-.125,.14,.0185,'blue_leather','gold',turn=14,sz=1.);lathe(F,'gold',[(.001,-.055),(.008,-.035),(.017,0),(.018,.012)],at=(0,-.945,0),nu=16)
def staff_l(F):
    y=np.linspace(-.95,.46,90)
    for i in range(3):a=i*TAU/3+y*9;F.tube('ivory' if i else 'gold',np.stack([.0090*np.cos(a),y,.0090*np.sin(a)],-1),.0088+.0012*sst(.3,.46,y),F.W(I),sides=9)
    c=np.array([0,.700,0])
    for r,q,ax,ang in((.158,.0060,(1,0,0),.18),(.136,.0050,(0,1,0),1.05),(.114,.0044,(1,1,0),1.25)):
        Rm=rot(ax,ang);torus(F,'gold',c,r,q,R=Rm,nu=72,sides=8,flat=1.6)
        for k in range(12):
            a=k*TAU/12;p=c+Rm@np.array([r*np.cos(a),r*np.sin(a),0]);
            if k%3==0:hull(F,'diamond',cut('round',6)*.0085,p+Rm@np.array([0,0,-q*1.5]),Rm@rot((1,0,0),-np.pi/2))
            else:ball(F,'gold',p,q*1.5,8,6)
    hull(F,'crystal_star',np.concatenate([ringpts(.040,0,6),[[0,-.100,0],[0,.112,0]]]),c)
    for i in range(6):a=i*TAU/6+.5;d=np.array([np.cos(a),.25*(-1)**i,np.sin(a)]);shard(F,'crystal',c+d*.074,.0085,.024,.028,rot((np.sin(a),0,-np.cos(a)),1.1),seed=i)
    for sd in(1,-1):
        for i in range(5):
            k=i/4;a=np.deg2rad(lerp(24,112,k));feather(F,'gold',(sd*.014,.475,-.006*(i%2)),(sd*np.sin(a),np.cos(a),0),(0,0,-1),.180*(1-.45*k),.0175,bend=-.26*sd,n=13)
    F.tube('gold',np.array([[0,.44,0],[0,.50,0],[0,.545,0]]),[.017,.012,.006],F.W(I),sides=10)
    for i in range(4):a=i*TAU/4+.4;t=np.linspace(0,1,20);F.tube('gold',np.stack([(.012+.030*np.sin(t*3.0))*np.cos(a+t*2),.40+.14*t,(.012+.030*np.sin(t*3.0))*np.sin(a+t*2)],-1),.0045*(1-.7*t)+.0006,F.W(I),sides=7)
    for y0 in(.40,-.16,.15):lathe(F,'goldwork',[(.018,0),(.027,.008),(.025,.026),(.027,.044),(.018,.052)],at=(0,y0-.02,0),nu=30,uv=np.stack(np.meshgrid(np.linspace(0,2,31),np.linspace(.02,.23,5)),-1))
    gemset(F,'sapphire','gold',(0,.405,-.026),rot((1,0,0),-np.pi/2),.013,cl=0);grip(F,-.150,.145,.0195,'white_leather','gold',turn=16,sz=1.)
    for i in range(4):a=i*TAU/4;feather(F,'gold',(.012*np.cos(a),-.90,.012*np.sin(a)),(.35*np.cos(a),-1,.35*np.sin(a)),(np.cos(a),.3,np.sin(a)),.085,.014,bend=0,n=9)
    hull(F,'crystal',np.concatenate([ringpts(.013,0,6),[[0,-.055,0],[0,.02,0]]]),(0,-.955,0))
# ================================================================ greatswords
def great_c(F):
    g=np.random.default_rng(8);nt=np.zeros(120)
    for _ in range(9):i=g.integers(10,100);nt[i:i+3]-=g.uniform(.05,.13)
    pr=lambda k:.068*(1-.12*k+.03*np.sin(k*19)*.4)*np.clip((1-k)/.10,0,1)**.55*(1+np.interp(k,np.linspace(0,1,120),nt))
    bladeshape(F,pr,.150,1.36,.020,mat='roughblade',edge='steel',n=120,bevel=.72,full=0);quillon(F,'steel2',.135,.128,.0165,0.,1.1);lathe(F,'steel2',[(.028,-.03),(.032,.0),(.028,.04)],at=(0,.128,0),nu=18,sz=.8)
    grip(F,-.330,.095,.0170,'leather',turn=22);lathe(F,'steel2',[(.001,-.036),(.022,-.030),(.034,-.008),(.030,.014),(.017,.026)],at=(0,-.352,0),nu=8,sz=.85)
    s=np.linspace(0,1,40);a=s*5*TAU;F.tube('rope',np.stack([.075*np.cos(a)*(1.0),.195+.075*s,.0145*np.sin(a)],-1),.0055,F.W(I),sides=6)
def great_r(F):
    pr=lambda k:.078*(1-.10*np.sin(np.clip(k*1.25,0,1)*np.pi)+.12*np.exp(-((k-.03)/.05)**2)-.06*k)*np.clip((1-k)/.15,0,1)**.62
    bladeshape(F,pr,.165,1.52,.024,full=1.,n=70,corew=.20);g=np.random.default_rng(3)
    for sz in(1,-1):
        for i in range(10):
            y=.33+i*.088
            for _ in range(3):a=g.uniform(-.013,.013,2);b=g.uniform(-.027,.027,2);F.tube('rune_fire',np.array([[a[0],y+b[0],sz*.0074],[a[1],y+b[1],sz*.0074]]),.0030,F.W(I),sides=5)
            F.tube('rune_fire',np.array([[0,y-.029,sz*.0074],[0,y+.029,sz*.0074]]),.0032,F.W(I),sides=5)
    def gd(u,v):t=2*v-1;s=np.abs(t);w=.020*(1-.35*s)+.010*np.exp(-((s-.93)/.06)**2);w=w*(1-np.clip((s-.965)/.035,0,1)**2*.95);return np.stack([t*.165,.135+.045*s**2+w*np.sin(u*TAU),w*np.cos(u*TAU)],-1)
    solid(F,'bronze',gd,18,49);solid(F,'bronzework',lambda u,v:np.stack([(.046-.010*v)*np.sin(u*TAU),lerp(.095,.225,v),(.029-.008*v)*np.cos(u*TAU)],-1),30,5,uv=np.stack(np.meshgrid(np.linspace(0,2,31),np.linspace(.02,.23,5)),-1))
    for sz in(1,-1):gemset(F,'ruby','bronze',(0,.150,sz*.028),rot((1,0,0),sz*np.pi/2),.017,cl=4)
    grip(F,-.365,.092,.0172,'leather2','bronze',turn=22);
    for y in(.085,-.140,-.372):lathe(F,'bronze',[(.019,0),(.0235,.007),(.019,.014)],at=(0,y,0),nu=20)
    lathe(F,'bronze',[(.001,-.050),(.014,-.044),(.036,-.020),(.040,-.002),(.028,.016),(.018,.026)],at=(0,-.398,0),nu=30,sz=.8,flute=.05,fn=10)
def great_l(F):
    g=np.random.default_rng(12);n=130;k0=np.linspace(0,1,n);j=np.zeros(n)
    for i in range(5,n-12,9):j[i:i+9]+=np.linspace(.20,-.05,9)*g.uniform(.6,1.1)
    pr=lambda k:.086*(1-.05*k+.10*np.exp(-((k-.72)/.16)**2))*np.clip((1-k)/.17,0,1)**.66*(1+np.interp(k,k0,j)*(k<.93))
    bladeshape(F,pr,.180,1.58,.030,mat='obsidian',edge='lava_edge',n=n,bevel=.80,full=.6,core='obsidian',corew=.16)
    for sz in(1,-1):   # rivers of lava
        def crack(p,a,L,w,dep):
            q=[np.array(p)]
            a0=a
            for _ in range(int(L/.018)):a=a0+(a-a0)*.45+g.normal(0,.50);q.append(q[-1]+np.array([np.sin(a),np.cos(a)])*.018)
            q=np.array(q);kk=(q[:,1]-.18)/1.40;ok=(np.abs(q[:,0])<pr(np.clip(kk,0,1))*.74)&(kk<.93)&(kk>0);e=len(q) if ok.all() else max(int(np.argmin(ok)),2);q=q[:e]
            hw=pr(np.clip((q[:,1]-.18)/1.40,0,1));zz=.0152*lerp(1.02,.74,np.clip(np.abs(q[:,0])/hw/.8,0,1))*np.clip(hw/.09*1.2,.3,1);F.tube('lava',np.stack([q[:,0],q[:,1],sz*zz],-1),w*np.linspace(1,.35,len(q)),F.W(I),sides=6)
            if dep<2:
                for m_ in range(3,len(q)-2,4):
                    if g.random()<.75:crack(q[m_],a+g.choice([-1,1])*g.uniform(.6,1.2),L*g.uniform(.14,.3),w*.6,dep+1)
        crack((0,.25),0.,1.15,.0050,0);crack((-.035,.27),-.02,.6,.0034,1);crack((.030,.50),.03,.6,.0034,1)
    for sd in(1,-1):   # horns
        t=np.linspace(0,1,40);p=np.stack([sd*(.030+.205*np.sin(t*1.75)),.135-.035*np.sin(t*3.0)+.175*t**2.4,-.0*t],-1);r=.0275*(1-t)**.75+.0008;r=r*(1+.07*np.sin(t*58)*(t<.8));F.tube('horn',p,r,F.W(I),sides=14)
        F.tube('gold_dark',p[7:10],r[7:10]*1.18,F.W(I),sides=14);F.tube('gold_dark',p[17:19],r[17:19]*1.2,F.W(I),sides=14)
        t=np.linspace(0,1,24);p=np.stack([sd*(.028+.085*np.sin(t*1.6)),.110-.075*t**1.3,0*t],-1);F.tube('horn',p,.0155*(1-t)**.8+.0006,F.W(I),sides=10)
    solid(F,'gold_dark',lambda u,v:np.stack([(.052*np.sin(np.pi*(v*.86+.10))**.6)*np.sin(u*TAU),lerp(.075,.235,v),(.034*np.sin(np.pi*(v*.86+.10))**.6)*np.cos(u*TAU)],-1),26,14)
    for sz in(1,-1):
        R=rot((1,0,0),sz*np.pi/2);gemset(F,'lava_gem','gold_dark',(0,.155,sz*.036),R,.026,cl=6,n=8)
        for i in range(8):a=i*TAU/8+.39;d=np.array([np.sin(a),np.cos(a),0]);p=np.array([np.cos(a),-np.sin(a),0]);c=np.array([0,.155,sz*.026]);hull(F,'gold_dark',[c+d*.028+p*.007,c+d*.028-p*.007,c+d*.054,c+d*.032+[0,0,sz*.009]])
    grip(F,-.385,.080,.0180,'black_leather','gold_dark',turn=24)
    for y in(.074,-.150,-.392):lathe(F,'gold_dark',[(.0195,0),(.0245,.007),(.0195,.014)],at=(0,y,0),nu=20)
    for i in range(5):a=i*TAU/5;t=np.linspace(0,1,14);F.tube('horn',np.stack([(.014+.026*np.sin(t*2.5))*np.cos(a),-.395-.080*t,(.014+.026*np.sin(t*2.5))*np.sin(a)],-1),.0085*(1-t)**.7+.0005,F.W(I),sides=8)
    hull(F,'lava_gem',cut('round',7)*.021,(0,-.428,0))
# ================================================================ rings (drawn twenty times life size, lying round the y..x plane, stone up)
RR=.150
def band(F,mat,prof,nu=96,uv=None,R0=RR,tw=0.):
    """prof(a): list of (radial, axial) half-outline, a = angle from the top"""
    a=np.linspace(0,TAU,nu,endpoint=False);P=[]
    for t in a:
        q=np.array(prof(np.arctan2(np.sin(t),np.cos(t))));r=R0+q[:,0];P.append(np.stack([r*np.sin(t),r*np.cos(t),q[:,1]],-1))
    P=np.array(P).transpose(1,0,2);P=np.concatenate([P,P[:1]]);c=np.stack([R0*np.sin(a),R0*np.cos(a),0*a],-1)[None]
    F.grid(mat,P,F.W(I),closed=True,uv=uv,ref=np.broadcast_to(c+np.stack([np.sin(a),np.cos(a),0*a],-1)[None]*.012,P.shape))
def dprof(w,t,n=9):
    """comfort band: flat inside, domed outside"""
    x=np.linspace(-1,1,n);o=[(t*np.sqrt(np.clip(1-(q*.93)**2,0,1))+.002,w*q) for q in x];return o+[(-.004,w*.86),(-.006,0),(-.004,-w*.86)]
UP=np.eye(3)
def shoulder(F,mat,y0=(RR+0.015),x0=.10,dz=.018,r=.0085,h=(RR+0.062),ax=.045):
    for sx in(1,-1):
        for sz in(1,-1):t=np.linspace(0,1,16);F.tube(mat,np.stack([sx*lerp(x0,ax,t),np.sqrt(np.clip(RR**2-(lerp(x0,ax,t))**2,0,1))+.012+(h-y0)*t**2,sz*dz*(1+.8*np.sin(t*2.2))],-1),r*(1-.25*t),F.W(I),sides=8)
def ring1(F):   # soldier's signet
    band(F,'steel',lambda a:dprof(.030+.030*np.exp(-(a/.55)**2),.016+.010*np.exp(-(a/.5)**2)));R=UP
    solid(F,'steel2',lambda u,v:np.stack([np.sign(np.sin(u*TAU))*np.abs(np.sin(u*TAU))**.8*.072*lerp(.92,1,v),lerp((RR+0.006),(RR+0.036),v),np.sign(np.cos(u*TAU))*np.abs(np.cos(u*TAU))**.8*.060*lerp(.92,1,v)],-1),40,5);solid(F,'steel2',lambda u,v:np.stack([np.sin(u*TAU)*.072*v,(RR+0.036)+0*u,np.cos(u*TAU)*.060*v],-1),40,4,ref=[[[0,0,0]]]);torus(F,'steel',(0,(RR+0.037),0),.064,.0055,R=rot((1,0,0),np.pi/2),sy=.84)
    # crossed swords in relief
    for sg in(1,-1):
        d=np.array([sg*.62,0,-.78]);p=np.array([-d[2],0,d[0]]);c=np.array([0,RR+.0385,0]);hull(F,'steel',[c-d*.018+p*.0055,c-d*.018-p*.0055,c+d*.040+p*.004,c+d*.040-p*.004,c+d*.050,c-d*.018+[0,.0055,0],c+d*.040+[0,.004,0]]);F.tube('steel',np.array([c-d*.018+p*.018,c-d*.018-p*.018])+[0,.002,0],.0032,F.W(I),sides=6);F.tube('steel',np.array([c-d*.018,c-d*.042])+[0,.002,0],.0034,F.W(I),sides=6)
def ring2(F):   # silver vines
    a=np.linspace(0,TAU,200,endpoint=False)
    for i in range(3):
        ph=i*TAU/3;r=RR+.010+.0085*np.cos(a*9+ph);F.tube('silver',np.stack([r*np.sin(a),r*np.cos(a),.0215*np.sin(a*9+ph)],-1),.0078,F.W(I),closed=True,sides=8)
    g=np.random.default_rng(4)
    for i in range(16):
        t=lerp(-1.15,1.15,i/15);
        if abs(t)<.24:continue
        s=1 if i%2 else -1;n=np.array([np.sin(t),np.cos(t),0]);tg=np.array([np.cos(t),-np.sin(t),0])*(-np.sign(t));feather(F,'silver',n*(RR+.020)+np.array([0,0,s*.016]),tg*.8+n*.25+np.array([0,0,s*.8]),n+np.array([0,0,s*.3]),.052,.0135,bend=.15*s,n=9)
    gemset(F,'emerald','silver',(0,(RR+0.062),0),UP,.046,sx=.84,sz=1.12,cl=4)
    for sx in(1,-1):
        for sz in(1,-1):feather(F,'silver',(sx*.030,(RR+0.022),sz*.026),(sx*.9,.45,sz*.7),(0,1,0),.056,.015,bend=.2*sx*sz,n=10)
        t=np.linspace(0,1,24);an=t*5.2;q=.022*(1-.8*t);F.tube('silver',np.stack([sx*(.080+q*np.cos(an)),(RR+0.024)-.012*t+q*np.sin(an)*.4,.0+q*np.sin(an)],-1),.0042*(1-.4*t),F.W(I),sides=6)
def ring3(F):   # ruby of fire
    band(F,'gold',lambda a:dprof(.026-.004*np.cos(a),.017));shoulder(F,'gold',dz=.020,r=.0095,h=(RR+0.050))
    gemset(F,'ruby','gold',(0,(RR+0.092),0),UP,.066,sx=.86,sz=1.10,cl=8,n=10,ph=.39)
    for sx in(1,-1):
        for i in range(5):t=sx*(.42+i*.135);n=np.array([np.sin(t),np.cos(t),0]);hull(F,'diamond',cut('round',6)*(.0145-.0014*i),n*(RR+.0195),rot((0,0,-1),t));torus(F,'gold',n*(RR+.0165),.0150-.0014*i,.0028,R=rot((0,0,-1),t)@rot((1,0,0),np.pi/2),nu=16,sides=6)
    for i in range(12):   # flames climbing the crown
        a=i*TAU/12;b=np.array([.062*np.cos(a)*.86,(RR+0.032),.062*np.sin(a)*1.1]);feather(F,'gold',b,(np.cos(a)*.55,1,np.sin(a)*.7),(np.cos(a),-.3,np.sin(a)),.060 if i%2 else .046,.0125,bend=.30,n=10)
def ring4(F):   # sapphire of winter
    band(F,'whitegold',lambda a:dprof(.022,.015));
    for z_ in(.017,-.017):band(F,'whitegold',lambda a:[(p,q*.32+z_) for p,q in dprof(.020,.019)])
    gemset(F,'sapphire','whitegold',(0,(RR+0.085),0),UP,.056,kind='step',sx=.86,sz=1.18,cl=4,halo=0)
    for sx in(1,-1):   # small stones round the big one
        for i in range(7):z_=lerp(-.074,.074,i/6);c=(sx*.066,(RR+0.072),z_);hull(F,'diamond',cut('round',6)*.0112,c);torus(F,'whitegold',(c[0],c[1]-.004,c[2]),.0118,.0024,R=rot((1,0,0),np.pi/2),nu=14,sides=5)
        for i in range(5):x=lerp(-.042,.042,i/4);c=(x,(RR+0.072),sx*.084);hull(F,'diamond',cut('round',6)*.0112,c);torus(F,'whitegold',(c[0],c[1]-.004,c[2]),.0118,.0024,R=rot((1,0,0),np.pi/2),nu=14,sides=5)
        for sz in(1,-1):F.tube('whitegold',np.array([[sx*.062,(RR+0.062),sz*.072],[sx*.055,(RR+0.035),sz*.045],[sx*.060,(RR+0.005),sz*.018]]),.0068,F.W(I),sides=7)
        for i,(l,an) in enumerate(((.052,.55),(.040,.95),(.030,1.3))):shard(F,'ice',(sx*(.100+.018*i),(RR+0.005)-.022*i,0),.0095-.0015*i,.018,l,rot((0,0,-1),sx*an),seed=i+(sx>0)*7)
def ring5(F):   # serpent
    t=np.linspace(0,1,300);a=-2.6+t*(TAU*1.55);z=.044-.088*t;r=RR+.012+.012*np.sin(t*np.pi)*0+.030*sst(.93,1,t);w=.0205*np.clip(t/.22,0,1)**.7*(1-.18*sst(.86,.93,t));p=np.stack([r*np.sin(a),r*np.cos(a),z],-1)
    # scales: a raised diamond pattern
    n=26;T=np.gradient(p,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True);N=np.stack([np.sin(a),np.cos(a),0*a],-1);N-=T*(N*T).sum(1,keepdims=True);N/=np.linalg.norm(N,axis=1,keepdims=True);Bn=np.cross(T,N);an=np.arange(n)*TAU/n;L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))])
    sc=np.abs(np.sin(L[:,None]*88+an[None]*4))*np.abs(np.sin(L[:,None]*88-an[None]*4));rr=w[:,None]*(1+.13*sc**.5);P=p[:,None]+rr[...,None]*(N[:,None]*np.cos(an)[None,:,None]+Bn[:,None]*np.sin(an)[None,:,None]);F.grid('gold',P,F.W(I),closed=True)
    h=p[-1];d=T[-1]*.9+N[-1]*.12;d/=np.linalg.norm(d);u=N[-1];s=np.cross(d,u)
    def hd(uu,v):
        q=np.interp(v,[0,.12,.35,.6,.85,1],[.65,.95,1.35,1.15,.72,.05])*.0235;q2=np.interp(v,[0,.3,.6,.85,1],[.8,.95,.72,.45,.05])*.0205;return h+d*(v*.092)[...,None]+s*(q*np.sin(uu*TAU))[...,None]+u*(q2*np.cos(uu*TAU)+.004*np.sin(v*3.1))[...,None]
    solid(F,'gold',hd,20,16)
    for sg in(1,-1):
        c=h+d*.044+s*sg*.0205+u*.0145;ball(F,'gold',c-u*.002,.0082,12,8);hull(F,'emerald_glow',cut('round',6)*.0078,c+u*.0028+s*sg*.0035,np.array([s*sg*.7+u*.7,np.zeros(3),np.zeros(3)]).T if False else rot(np.cross([0,1,0],s*sg*.6+u*.8),np.arccos((s*sg*.6+u*.8)[1]/np.linalg.norm(s*sg*.6+u*.8))))
        F.tube('gold',np.array([h+d*.030+s*sg*.012+u*.018,h+d*.046+s*sg*.018+u*.0225,h+d*.062+s*sg*.017+u*.0165]),[.003,.005,.002],F.W(I),sides=6)
    for sg in(1,-1):F.tube('ruby_metal',np.array([h+d*.088,h+d*.110+u*.004,h+d*.128+s*sg*.010+u*.012]),[.0026,.0022,.0006],F.W(I),sides=5)
    for i in range(9):k=55+i*25;hull(F,'emerald',cut('round',6)*.0095,p[k]+N[k]*w[k]*1.02,rot(np.cross([0,1,0],N[k]),np.arccos(np.clip(N[k][1],-1,1))))
def ring6(F):   # moon
    band(F,'silver',lambda a:dprof(.021,.014));a=np.linspace(-2.35,2.35,70);w=np.cos(a/2.35*np.pi/2)**.65;c=np.array([0,(RR+0.072),0])
    F.tube('silver',c+np.stack([.080*np.sin(a),0*a+.0,-.080*np.cos(a)*-1],-1)*[1,1,1],.0150*w+.0008,F.W(I),sides=12);F.tube('silver_dark',c+np.stack([.060*np.sin(a*.9),0*a-.012,.060*np.cos(a*.9)],-1),.0055*w+.0005,F.W(I),sides=8)
    gemset(F,'amethyst','silver',(0,(RR+0.083),-.012),UP,.046,cl=4,n=9)
    for i,(x,z_,q) in enumerate(((-.050,-.072,.0135),(.0,-.092,.0175),(.050,-.072,.0135))):hull(F,'moonstone',cut('star')*q*1.2,(x,(RR+0.075),z_));F.tube('silver',np.array([[x,(RR+0.068),z_],[x*.8,(RR+0.040),z_*.7],[x*.7,(RR+0.012),z_*.2]]),.0040,F.W(I),sides=6)
    for t_ in(-1.7,-1.15,-.6,0,.6,1.15,1.7):p=c+np.array([.080*np.sin(t_),.0145*np.cos(t_/2.35*np.pi/2)**.65,.080*np.cos(t_)]);hull(F,'diamond',cut('round',6)*.0085,p)
    for sx in(1,-1):
        for sz in(1,-1):F.tube('silver',np.array([[sx*.058,(RR+0.062),sz*.045],[sx*.060,(RR+0.035),sz*.030],[sx*.078,(RR-0.004),sz*.012]]),.0065,F.W(I),sides=7)
        for i in range(4):t=sx*(.55+i*.16);n=np.array([np.sin(t),np.cos(t),0]);hull(F,'amethyst',cut('round',6)*(.0105-.0012*i),n*(RR+.0165),rot((0,0,-1),t))
def ring7(F):   # wings
    band(F,'gold',lambda a:dprof(.020+.004*np.cos(a),.015))
    for sx in(1,-1):
        for sz in(1,-1):
            for ly in range(3):
                for i in range(6-ly):
                    k=i/(5-ly+1e-6);t=sx*(.26+.10*ly);n=np.array([np.sin(t),np.cos(t),0]);tg=np.array([np.cos(t),-np.sin(t),0])*sx;dz=lerp(.95,.10,k);feather(F,'gold' if ly!=1 else 'ivory',n*(RR+.020+.012*ly)+np.array([sx*.010,.004*(6-i),sz*.010]),tg*(.55+.55*k)+np.array([0,.10,sz*dz]),n+np.array([0,.4,sz*.15]),(.150-.030*ly)*(1-.22*(1-k)),.0185-.002*ly,bend=.20*sx*sz,n=11)
    gemset(F,'topaz','gold',(0,(RR+0.080),0),UP,.052,cl=6,n=10,halo=16)
def ring8(F):   # lord of the clouds
    nu=120;a=np.linspace(0,TAU,nu+1);O=lambda t:np.concatenate([np.array(dprof(.047,.018))])
    band(F,'goldwork',lambda t:[(.018-.002*abs(q)**4,q*.047) for q in np.linspace(-1,1,7)]+[(-.004,.043),(-.006,0),(-.004,-.043)],nu=nu,uv=np.stack(np.meshgrid(np.linspace(0,8,nu+1),np.concatenate([np.linspace(.02,.23,7),[.24,(RR+0.045),.25,.26]])),-1))
    for z_ in(.047,-.047):b=np.linspace(0,TAU,96,endpoint=False);F.tube('gold',np.stack([(RR+.016)*np.sin(b),(RR+.016)*np.cos(b),0*b+z_],-1),.0072,F.W(I),closed=True,sides=8)
    for i in range(26):
        t=lerp(.50,TAU-.50,i/25)
        for z_ in(.0585,-.0585):pass
    for i in range(10):
        a_=i*TAU/10;b=np.array([.064*np.cos(a_),(RR+0.026),.064*np.sin(a_)]);feather(F,'gold',b,(np.cos(a_)*.62,1,np.sin(a_)*.62),(np.cos(a_),-.45,np.sin(a_)),.098,.0190,bend=.10,n=13)
        c=b+np.array([np.cos(a_)*.022,.020,np.sin(a_)*.022]);hull(F,'sapphire' if i%2 else 'diamond',cut('round',6)*.0125,c,rot(np.cross([0,1,0],[np.cos(a_),.3,np.sin(a_)]),1.25))
    gemset(F,'cloudstone','gold',(0,(RR+0.112),0),UP,.066,cl=5,n=12,ph=.3);b=np.linspace(0,TAU,60,endpoint=False)
    for sx in(1,-1):
        for i in range(3):t=sx*(.52+i*.24);n=np.array([np.sin(t),np.cos(t),0]);gemset(F,'sapphire' if i%2==0 else 'diamond','gold',n*(RR+.030),rot((0,0,-1),t),.0200-.0030*i,cl=0)
    torus(F,'gold',(0,RR+.118,0),.104,.0042,R=rot((1,0,.25),np.pi/2+.10),nu=80,sides=8)
    for i in range(7):t=i*TAU/7;Rm=rot((1,0,.25),np.pi/2+.10);p=np.array([0,RR+.118,0])+Rm@np.array([.104*np.cos(t),.104*np.sin(t),0]);hull(F,'diamond',cut('round',6)*.0088,p)
# ================================================================ necklaces (three times life size)
def chain(F,mat,path,link=.020,r=.0032,wide=.62,skip=()):
    p=np.asarray(path,float);L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]);n=int(L[-1]/(link*1.30));t=(np.arange(n)+.5)/n*L[-1];c=np.stack([np.interp(t,L,p[:,i]) for i in range(3)],-1);d=np.gradient(c,axis=0);d/=np.linalg.norm(d,axis=1,keepdims=True)
    for i in range(n):
        z=np.array([0,0,-1.]);z-=d[i]*z.dot(d[i]);z/=np.linalg.norm(z);x=np.cross(d[i],z);q=z if i%2 else x;a=np.linspace(0,TAU,14,endpoint=False);F.tube(mat,c[i]+d[i]*(np.cos(a)*link)[:,None]+q*(np.sin(a)*link*wide)[:,None],r,F.W(I),closed=True,sides=6)
def hang(W=.36,top=.62,bot=.0,n=160,k=2.2,z=0.):
    s=np.linspace(-1,1,n);y=bot+(top-bot)*np.abs(s)**k;return np.stack([W*np.sin(s*np.pi/2*.98)**1.*(1+.0*s),y,0*s+z+.02*np.abs(s)],-1)
FR=rot((1,0,0),-np.pi/2)   # stones face the viewer (-z)
def bail(F,mat,y,r=.018,th=.0042):torus(F,mat,(0,y,0),r,th,R=rot((0,1,0),np.pi/2),nu=24)
def neck1(F):
    p=hang();F.tube('leather',p,.0062,F.W(I),sides=8)
    for s_ in(.30,.38,-.30,-.38):i=int((s_+1)/2*159);d=p[min(i+1,159)]-p[i-1];a=np.arccos(d[1]/np.linalg.norm(d));lathe(F,'bronze',[(.008,-.014),(.012,-.008),(.012,.008),(.008,.014)],at=p[i],R=rot(np.cross([0,1,0],d),a),nu=14)
    bail(F,'bronze',-.012,.020,.005);c=(0,-.130,0);lathe(F,'bronze',[(.001,.010),(.080,.010),(.088,.013),(.098,.012),(.102,.0),(.098,-.012),(.001,-.010)],at=c,R=FR,nu=48);solid(F,'bronzework',lambda u,v:np.stack([lerp(.056,.086,v)*np.sin(u*TAU),.0125+0*u,lerp(.056,.086,v)*np.cos(u*TAU)],-1),49,4,at=c,R=FR,ref=[[[0,-.1,0]]],uv=np.stack(np.meshgrid(np.linspace(0,3,50),np.linspace(.02,.23,4)),-1));torus(F,'bronze',(0,-.130,-.0125),.054,.0036)
    c=np.array([0,-.128,-.011])   # a tower on the coin
    for x,w,y0,y1 in((0,.014,-.034,.022),(-.024,.008,-.034,.004),(.024,.008,-.034,.004)):
        hull(F,'bronze',[c+[x+sx*w,y,-dz] for sx in(-1,1) for y in(y0,y1) for dz in(0,.0075)])
        for k_ in(-1,0,1):hull(F,'bronze',[c+[x+k_*w*.72+sx*w*.20,y,-dz] for sx in(-1,1) for y in(y1,y1+.0085) for dz in(0,.0075)])
def neck2(F):
    p=hang();F.tube('leather2',p,.0055,F.W(I),sides=8);F.tube('leather',p+np.stack([0*p[:,0],.0052*np.sin(np.arange(160)*.5),.0052*np.cos(np.arange(160)*.5)],-1),.0034,F.W(I),sides=6)
    def fang(c,L,r,tilt,s):
        t=np.linspace(0,1,30);q=np.stack([.16*L*np.sin(t*2.2)*s,-L*t,-.02*t],-1)@rot((0,0,1),tilt).T+c;F.tube('bone',q,r*(1-t)**.62*(1-.12*np.exp(-(t/.08)**2))+.0006,F.W(I),sides=16);lathe(F,'silver',[(r*.7,.020),(r*1.10,.012),(r*1.16,-.004),(r*1.08,-.020),(r*1.12,-.026)],at=c+[0,.004,0],R=rot((0,0,1),tilt),nu=22,flute=.03,fn=11);torus(F,'silver',np.array(c)+[0,.030,0],.011,.0034,R=rot((0,1,0),np.pi/2),nu=18)
    fang(np.array([0,-.045,0]),.215,.030,0,1)
    for s in(1,-1):
        fang(np.array([s*.090,.000,0]),.130,.019,s*.12,s)
        for i,(x,m_) in enumerate(((.047,'turq'),(.135,'turq'),(.165,'bone'),(.192,'turq'))):j=int((np.arcsin(np.clip(x/.36,0,1))/(np.pi/2*.98)*s+1)/2*159);ball(F,m_,p[j],.0135,14,9)
def neck3(F):
    chain(F,'silver',hang(),.0145,.0026);bail(F,'silver',-.010,.014,.0038);c=(0,-.130,0);R=FR
    hull(F,'sapphire',cut('pear')*.060*[1,1,1],(0,-.142,-.004),FR@rot((0,1,0),np.pi) if False else FR);a=np.linspace(0,TAU,26,endpoint=False)
    rr=lambda q:(1+.55*np.clip(np.sin(q),0,1)**6);out=lambda q,k:np.stack([rr(q)*np.cos(q)*(1-.25*np.clip(np.sin(q),0,1))*.060*k,rr(q)*np.sin(q)*.060*k,0*q],-1)
    sg=1 if (FR@np.array([0,0,1.]))[1]>0 else -1
    for q in a:p=out(np.array([q]),1.24)[0]*[1,sg,1]+[0,-.142,-.004];hull(F,'diamond',cut('round',6)*.0098,p,FR)
    b=np.linspace(0,TAU,90,endpoint=False)
    for k_ in(1.05,1.43):F.tube('silver',out(b,k_)*[1,sg,1]+[0,-.142,.002],.0034,F.W(I),closed=True,sides=7)
    for s in(1,-1):
        t=np.linspace(0,1,30);q=.030*(1-.75*t);F.tube('silver',np.stack([s*(.040+q*np.cos(t*6)),-.022+q*np.sin(t*6),0*t],-1),.0042*(1-.5*t),F.W(I),sides=7)
        i=int((s*.42+1)/2*159);h=hang();gemset(F,'sapphire','silver',h[i],FR,.0165,cl=0)
def neck4(F):
    chain(F,'gold',hang(),.019,.0040);bail(F,'gold',-.012,.020,.0055);c=np.array([0,-.150,0]);torus(F,'gold',c,.074,.0060);lathe(F,'gold_dark',[(.001,.002),(.074,.002)],at=c,R=FR,nu=40);solid(F,'goldwork',lambda u,v:np.stack([lerp(.040,.070,v)*np.sin(u*TAU),.006+0*u,lerp(.040,.070,v)*np.cos(u*TAU)],-1),49,4,at=c,R=FR,ref=[[[0,-.1,0]]],uv=np.stack(np.meshgrid(np.linspace(0,3,50),np.linspace(.02,.23,4)),-1))
    for i in range(24):
        a=i*TAU/24;d=np.array([np.sin(a),np.cos(a),0]);p=np.array([np.cos(a),-np.sin(a),0]);l=(.142 if i%2==0 else .112)
        if i%2==0:hull(F,'gold',[c+d*.074+p*.0135,c+d*.074-p*.0135,c+d*l,c+d*.082+[0,0,-.013],c+d*.074+[0,0,.004]])
        else:t=np.linspace(0,1,14);F.tube('gold',c+d*(.074+(l-.074)*t)[:,None]+p*(.0065*np.sin(t*7))[:,None],.0052*(1-t)+.0006,F.W(I),sides=7)
        if i%2==0:hull(F,'diamond',cut('round',6)*.0060,c+d*.072+[0,0,-.0085],FR)
    gemset(F,'sunstone','gold',c+[0,0,-.014],FR,.040,cl=8,n=10,ph=.39);h=hang()
    for s in(1,-1):
        for q,r in((.36,.0165),(.50,.0125)):gemset(F,'ruby','gold',h[int((s*q+1)/2*159)],FR,r,cl=0)
def neck5(F):
    h=hang();chain(F,'silver',h,.0150,.0028);bail(F,'silver',-.006,.013,.0036);c=np.array([0,-.128,0]);a=np.linspace(-2.45,2.45,80);w=np.cos(a/2.45*np.pi/2)**.62
    F.tube('silver',c+np.stack([.108*np.sin(a),-.108*np.cos(a),0*a],-1),.0165*w+.0008,F.W(I),sides=14,flat=.75);F.tube('silver_dark',c+np.stack([.084*np.sin(a*.92),-.084*np.cos(a*.92)+.003,-.004+0*a],-1),.0052*w+.0004,F.W(I),sides=8)
    F.tube('silver',np.array([[0,-.018,0],[0,-.050,0]]),.0030,F.W(I),sides=6);gemset(F,'amethyst_glow','silver',c+[0,.022,-.006],FR,.0370,cl=4,n=10,halo=0);torus(F,'silver',c+[0,.022,0],.049,.0034)
    for t_ in(-1.8,-1.25,-.65,0,.65,1.25,1.8):hull(F,'diamond',cut('round',6)*.0088,c+[.108*np.sin(t_),-.108*np.cos(t_),-.0125],FR)
    for x,l in((-.060,.050),(-.030,.072),(0,.095),(.030,.072),(.060,.050)):
        y0=c[1]-np.sqrt(max(.108**2-x*x,0))-.014;chain(F,'silver',np.stack([np.full(12,x),np.linspace(y0,y0-l,12),0*np.arange(12)],-1),.0062,.0013);hull(F,'amethyst' if abs(x)!=.030 else 'moonstone',np.concatenate([ringpts(.0100,-.004,6),[[0,-.030,0],[0,.014,0]]]),(x,y0-l-.012,0))
def neck6(F):
    for k,(b_,tp,wd) in enumerate(((.075,.62,.340),(.030,.62,.362),(-.020,.62,.385))):chain(F,'gold',hang(wd,tp,b_),.0145+.0015*k,.0030)
    h=hang(.362,.62,.030)
    for s in(1,-1):
        for i,q in enumerate((.20,.31,.42,.53,.64)):
            p=h[int((s*q+1)/2*159)]+[0,-.004,-.012];gemset(F,'sapphire' if i%2==0 else 'diamond','gold',p,FR,.0195-.0016*i,cl=0)
            f_=p+np.array([0,-.020,.004]);L=.040-.004*i;hull(F,'crystal',np.concatenate([ringpts(.0088,-.004,6),[[0,-L,0],[0,.012,0]]]),f_+[0,-.014,0])
    c=np.array([0,-.150,-.014])
    for s in(1,-1):
        for ly,(L,n,a0,a1,w) in enumerate(((.205,7,28,120,.021),(.140,6,32,122,.018),(.085,5,38,124,.015))):
            for i in range(n):k=i/(n-1);a=np.deg2rad(lerp(a0,a1,k));feather(F,'gold' if ly!=1 else 'ivory',c+[s*.022,.012,-.005*ly-.0007*(n-i)+.012],(s*np.sin(a),np.cos(a),0),(0,0,-1),L*(1-.40*k),w*(1-.15*k),bend=-.22*s,n=13)
    hull(F,'cloudstone',np.concatenate([ringpts(.044,-.030,8),ringpts(.046,.030,8),ringpts(.030,.066,8,TAU/16),ringpts(.024,-.078,8,TAU/16),[[0,-.125,0],[0,.094,0]]]),c+[0,0,-.020])
    for a in np.arange(4)*TAU/4+TAU/8:F.tube('gold',c+[0,0,-.020]+np.array([[.030*np.cos(a),-.098,.030*np.sin(a)],[.050*np.cos(a),-.035,.050*np.sin(a)],[.052*np.cos(a),.030,.052*np.sin(a)],[.026*np.cos(a),.082,.026*np.sin(a)]]),[.0022,.0040,.0042,.0030],F.W(I),sides=7)
    torus(F,'gold',c+[0,.034,-.020],.051,.0038,R=rot((1,0,0),np.pi/2));torus(F,'gold',c+[0,-.036,-.020],.049,.0036,R=rot((1,0,0),np.pi/2));lathe(F,'gold',[(.030,0),(.022,.012),(.010,.020),(.006,.030)],at=c+[0,.076,-.020],nu=18);bail(F,'gold',-.030,.016,.0045)
    chain(F,'gold',np.array([[0,-.292,-.034],[0,-.318,-.034]]),.0062,.0014);hull(F,'sapphire',np.concatenate([ringpts(.0145,-.004,6),[[0,-.046,0],[0,.018,0]]]),(0,-.342,-.034))
ALL=['sword_c','sword_r','sword_l','shield_c','shield_r','shield_l','dagger_c','dagger_r','dagger_l','staff_c','staff_r','staff_l','great_c','great_r','great_l']+['ring%d'%i for i in range(1,9)]+['neck%d'%i for i in range(1,7)]
if __name__=='__main__':
    import warnings;warnings.filterwarnings('ignore')
    for n in sys.argv[1:] or ALL:
        try:
            m,F=new();globals()[n](F);big=n.startswith(('ring','neck'));m.bake(rays=28,dist=.05 if not n.startswith('shield') else .10,skip=())
            m.save('bin/item_%s.bin'%n,{'sh':.2,'fa':.3})
        except Exception as e:
            import traceback;print('FAIL',n);traceback.print_exc(limit=-3)
