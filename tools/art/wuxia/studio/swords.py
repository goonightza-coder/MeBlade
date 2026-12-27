"""Six kinds of flying swords. Tip +z, edge along x, flat face -y. Every sword is one mesh with several materials, so a swarm costs nothing."""
from stage import *
class Sw:
    def __init__(s):s.P=[];s.F=[];s.M=[];s.C=[];s.E=[];s.S=[];s.o=0
    def add(s,P,F,m,c,e=0.,smooth=True):
        P=np.asarray(P,float);F=np.asarray(F,int);F=F if F.shape[1]==3 else np.vstack([F[:,[0,1,2]],F[:,[0,2,3]]]);c=np.broadcast_to(np.asarray(c,float),(len(P),3));e=np.broadcast_to(np.asarray(e,float),(len(P),3)) if np.ndim(e) else np.full((len(P),3),e)
        if not smooth:i=F.ravel();P,c,e=P[i],c[i],e[i];F=np.arange(len(i)).reshape(-1,3)
        s.P.append(P);s.F.append(F+s.o);s.M.append(np.full(len(F),m));s.C.append(c);s.E.append(e);s.S.append(np.full(len(F),smooth));s.o+=len(P);return s
    def tube(s,W,R,m,c,e=0.,k=10,flat=1.):
        W=np.asarray(W,float);n=len(W);R=np.broadcast_to(R,(n,));T=np.gradient(W,axis=0);T/=np.linalg.norm(T,axis=1)[:,None]+1e-9;a=np.cross(T,V(.05,1,.02));a/=np.linalg.norm(a,axis=1)[:,None]+1e-9;b=np.cross(T,a);A=np.linspace(0,tau,k,endpoint=False);X=W[:,None]+(np.cos(A)[None,:,None]*a[:,None]+np.sin(A)[None,:,None]*b[:,None]*flat)*R[:,None,None];ix=np.arange(n*k).reshape(n,k);j=np.roll(ix,-1,1);rp=lambda q:np.repeat(np.asarray(q),k,0) if np.ndim(q)==2 else q
        F=np.stack([ix[:-1],j[:-1],j[1:],ix[1:]],-1).reshape(-1,4);return s.add(X.reshape(-1,3),F,m,rp(c),rp(e))
    def lathe(s,zr,m,c,e=0.,k=28,at=(0,0,0),flat=1.,axis='z'):
        zr=np.asarray(zr,float);A=np.linspace(0,tau,k,endpoint=False);X=np.stack([zr[:,1:]*np.cos(A),zr[:,1:]*np.sin(A)*flat,np.repeat(zr[:,:1],k,1)],-1)
        if axis=='y':X=X[...,[0,2,1]]*V(1,-1,1)
        X=X+V(*at);n=len(zr);ix=np.arange(n*k).reshape(n,k);j=np.roll(ix,-1,1);return s.add(X.reshape(-1,3),np.stack([ix[:-1],j[:-1],j[1:],ix[1:]],-1).reshape(-1,4),m,c,e)
    def strip(s,A,B,th,m,c,e=0.):
        """a plate between two ways A and B, thick in the middle, sharp at the edges"""
        A,B=np.asarray(A,float),np.asarray(B,float);v=np.linspace(0,1,7);h=th*np.sin(pi*v)**.6;n=len(A)
        for sg in(-1,1):X=A[:,None]*(1-v)[None,:,None]+B[:,None]*v[None,:,None]+V(0,1,0)*(sg*h)[None,:,None];ix=np.arange(n*7).reshape(n,7);s.add(X.reshape(-1,3),np.stack([ix[:-1,:-1],ix[:-1,1:],ix[1:,1:],ix[1:,:-1]],-1).reshape(-1,4),m,np.repeat(c,7,0) if np.ndim(c)==2 else c,e)
        return s
    def gem(s,c,r,m,col,e,sq=(1,.6,1)):
        u,w=np.meshgrid(np.linspace(0,pi,9),np.linspace(0,tau,13));X=np.stack([np.sin(u)*np.cos(w),np.sin(u)*np.sin(w),np.cos(u)],-1).reshape(-1,3)*V(*sq)*r+V(*c);I=np.arange(9*13).reshape(13,9);return s.add(X,np.stack([I[:-1,:-1],I[:-1,1:],I[1:,1:],I[1:,:-1]],-1).reshape(-1,4),m,col,e)
    def cry(s,a,d,L,w,m,col,e=0.,sides=6):P,F=crystal(V(*a),V(*d),L,w,sides);return s.add(P,F,m,col,e,False)
    def blade(s,L,left,right,th,bend,col,lit,m,n=320,k=33,bev=.45,full=.0,fw=.16,smooth=True,z0=0.,barb=None):
        """left,right: half widths over u; col,lit(u,x)"""
        u=np.linspace(0,1,n);x=np.linspace(-1,1,k);U,X=np.meshgrid(u,x,indexing='ij');lw,rw=left(u),right(u);px=np.where(X<0,X*lw[:,None],X*rw[:,None])+bend(u)[:,None]
        if barb is not None:px=px-barb(u)[:,None]*ss(-.62,-1.,X)
        h=np.minimum(1,(1-np.abs(X))/bev)-full*np.exp(-(X/fw)**4)*ss(.03,.08,U)*(1-ss(.62,.74,U));wd=(lw+rw)[:,None];h=h*th*np.clip(wd/np.max(wd),.12,1)
        for sg in(-1,1):
            P=np.stack([px,sg*h,U*L+z0],-1).reshape(-1,3);I=np.arange(n*k).reshape(n,k);s.add(P,np.stack([I[:-1,:-1],I[:-1,1:],I[1:,1:],I[1:,:-1]],-1).reshape(-1,4),m,np.clip(col(U.ravel(),X.ravel()),0,1),np.clip(lit(U.ravel(),X.ravel()),0,4),smooth)
        return s
    def data(s,name,mats):
        P,F=np.vstack(s.P),np.vstack(s.F);o=mesh(name,P,F,mats,col=np.vstack(s.C),lit=np.vstack(s.E));d=o.data;M_=np.concatenate(s.M);S_=np.concatenate(s.S)
        if len(d.polygons)==len(M_):d.polygons.foreach_set('material_index',M_.astype(np.int32));d.polygons.foreach_set('use_smooth',S_)
        else:raise RuntimeError('faces were lost %d %d'%(len(d.polygons),len(M_)))
        return o
I=lambda *p:(lambda u:np.interp(u,[a for a,_ in p],[b for _,b in p]))
def Sm(*p):
    from scipy.interpolate import PchipInterpolator as Q_
    f=Q_([a for a,_ in p],[b for _,b in p]);return lambda u:np.clip(f(u),0,None)
GOLD=srgb('#e8b04a')
def mats(blade_mat,power=6.):
    """0 blade 1 metal 2 cloth, wood 3 gem 4 pure light"""
    return [blade_mat,mat('metal',attr='col',rough=.20,metal=1.,emit='lit',power=power),mat('wrap',attr='col',rough=.55,emit='lit',power=power),mat('gem',attr='col',rough=.05,coat=1.,emit='lit',power=power),mat('light',(0,0,0),emit='lit',power=power*1.6)]
def grip(s,L,r,c0,c1,metal,turns=9,z=0.):
    n=140;t=np.linspace(0,1,n);R=r*(1+.10*np.sin(t*pi));s.lathe(np.column_stack([z-t*L,R]),2,c0,k=20,flat=.8)
    for q in(0,pi):a=q+t*tau*turns/2;s.tube(np.column_stack([np.cos(a)*r*1.10,np.sin(a)*r*.90,z-t*L]),r*.16,2,c1,k=6)
    for a in(.0,1.):s.lathe(np.array([(-.012,1.05),(-.010,1.30),(0,1.42),(.010,1.30),(.012,1.05)])*V(1,r)+V(z-a*L,0),1,metal,k=24,flat=.85)
def tassel(at,c0,c1,L=.24,n=90,seed=1,sway=(.10,0,0)):
    r=np.random.default_rng(seed);t=np.linspace(0,1,14);X=[];at=V(*at);k=at+V(0,0,-.07)
    for i in range(n):a=r.uniform(0,tau);q=r.random()**.5*.016;d=V(cos(a)*q,sin(a)*q,0);l=L*r.uniform(.8,1.05);X.append(k+d*np.interp(t,[0,.1,.4,1],[.4,.9,1.2,1.9])[:,None]+np.outer(t,V(0,0,-l))+np.outer(np.sin(t*3.0+.3*r.normal())*t,V(*sway))+np.outer(t**2,r.normal(size=3)*.012))
    return k,np.array(X)
# ================================================================ 1 jade leaves
def jade():
    s=Sw();JD,JM,JP=srgb('#0b5a3c'),srgb('#2aa873'),srgb('#b8f7d2');wv=lambda u:1+.045*np.sin(u*34)*ss(.05,.2,u);w=Sm((0,.014),(.05,.017),(.13,.034),(.33,.054),(.55,.046),(.8,.026),(.94,.010),(1,.0005))
    def vein(u,x):f=((u-.115*np.abs(x)**.85)*15)%1;f=np.minimum(f,1-f);side=np.exp(-(f/.055)**2)*(np.abs(x)<.86)*ss(.05,.12,u)*(1-ss(.90,.97,u))*(1-.55*np.abs(x));mid=np.exp(-(x/.075)**2);return side,mid
    def col(u,x):a,m=vein(u,x);c=mixc(np.tile(JD,(len(u),1)),JM,ss(.05,.7,np.abs(x))*.9);c=mixc(c,JP,ss(.72,1.,np.abs(x))*.9);return mixc(c,GOLD,np.clip(a*.9+m,0,1))
    def lit(u,x):a,m=vein(u,x);return np.outer(a*.10+m*.22,srgb('#ffc648'))+np.outer(ss(.90,1.,np.abs(x))*.10+.010,srgb('#4dffae'))
    s.blade(1.,lambda u:w(u)*wv(u),lambda u:w(u)*(2-wv(u)),.0085,lambda u:.006*np.sin(u*7),col,lit,0,full=.25,fw=.10)
    for q in(-1,1): # two shoots that curl, a young leaf at each
        a=np.linspace(0,1,46);th=a*tau*1.35;rr=.030*(1-a)**.8+.004;c=V(q*.092,0,-.004);W=np.column_stack([c[0]+q*rr*np.sin(th-1.2),0*a,c[2]+rr*np.cos(th-1.2)*1.0]);W=np.vstack([spl([V(q*.006,0,-.018),V(q*.035,0,-.030),V(q*.062,0,-.022),W[0]],16)[:-1],W]);s.tube(W,np.interp(np.linspace(0,1,len(W)),[0,.4,1],[.0105,.0080,.0030]),1,GOLD*.95,k=10)
        for (x,z,dx,dz,l) in((.040,-.022,.55,.85,.085),(.066,-.026,.9,-.50,.060)):
            t=np.linspace(0,1,14);d=V(q*dx,0,dz);d/=np.linalg.norm(d);p_=V(-d[2],0,d[0]);m=V(q*x,0,z)+np.outer(t*l,d);h=np.sin(pi*t**.8)*.013*(l/.07);s.strip(m-np.outer(h,p_),m+np.outer(h,p_),.004,3,mixc(np.tile(JD,(14,1)),JP*.8,t),.05)
    s.lathe([(-.036,.010),(-.030,.020),(-.018,.0225),(-.004,.019),(.006,.0145)],1,GOLD,flat=.75);s.gem((0,-.017,-.016),.0095,3,srgb('#58ffb8'),srgb('#38ffa4')*.5)
    s.gem((0,.017,-.016),.0095,3,srgb('#58ffb8'),srgb('#38ffa4')*.5);grip(s,.185,.0125,srgb('#0c2a20'),srgb('#2f7a58'),GOLD,z=-.040);z=-.238
    s.lathe([(z,.010),(z-.010,.017),(z-.028,.0205),(z-.046,.015),(z-.060,.005),(z-.066,.0)],3,JM*1.1,srgb('#2fe89a')*.06,flat=.9);s.lathe(np.array([(z+.004,.012),(z-.002,.0175),(z-.008,.0165)]),1,GOLD)
    b=mat('jade',attr='col',rough=.14,emit='lit',power=4.,trans=.30,ior=1.5,coat=1.,sss=.15);return s,mats(b),(z-.066,srgb('#0f7a50'),srgb('#e8c060'))
# ================================================================ 2 ice petals
def ice():
    s=Sw();r=np.random.default_rng(3);BL,WH=srgb('#4fb4f4'),srgb('#e8f8ff');SI=srgb('#c8d8ec')
    U=np.array([0,.07,.20,.36,.55,.72,.86,1.]);a=np.array([.016,.030,.050,.041,.047,.033,.024,.0004]);b=np.array([.016,.038,.043,.050,.036,.038,.018,.0004]);m=np.array([0,.006,-.006,.008,-.004,.005,.002,0]);h=np.array([.010,.014,.017,.016,.015,.013,.009,.0003])
    P=[];F=[]
    for i,u in enumerate(U):P+=[(-a[i],0,u),(m[i]-.006,-h[i],u+.02*(i%2)),(b[i],0,u),(m[i]+.004,h[i],u-.015*(i%2))]
    for i in range(len(U)-1):F+=[[4*i+k,4*i+(k+1)%4,4*i+4+(k+1)%4,4*i+4+k] for k in range(4)]
    P=np.array(P,float);P[-4:]=[0,0,1.02];P[:,2]=np.clip(P[:,2],0,1.02);s.add(P,np.array(F),0,mixc(np.tile(WH,(len(P),1)),BL,.25+.25*(P[:,2]<.3)),np.outer(np.full(len(P),.012),BL),False)
    Q_=P*V(.17,.24,.90)+V(0,0,.03);s.add(Q_,np.array(F),4,(0,0,0),np.outer(np.interp(Q_[:,2],[0,.6,1],[.30,.14,.04]),srgb('#58c4ff')),False)
    for q in(-1,1): # shards that open like petals
        for x,z,ax,l,w_ in((.020,.02,.36,.24,.017),(.030,.0,.62,.185,.016),(.034,-.012,.95,.13,.0135),(.030,-.022,1.45,.085,.010)):s.cry((q*x,0,z),(q*sin(ax),0,cos(ax)),l,w_,0,mixc(WH[None],BL[None],[.35])[0],BL*.05,5)
        for x,z,ax,l,w_ in((.012,.04,.18,.20,.010),(.020,-.02,2.2,.07,.008)):s.cry((q*x,-.012,z),(q*sin(ax),-.10,cos(ax)),l,w_,0,WH,BL*.05,5);s.cry((q*x,.012,z),(q*sin(ax),.10,cos(ax)),l,w_,0,WH,BL*.05,5)
    for sy in(-1,1): # a flower of snow
        for k in range(6):
            t=k*pi/3+pi/6;d=V(cos(t),0,sin(t));c=V(0,sy*.021,-.012);s.tube(np.array([c,c+d*.030,c+d*.052]),np.array([.0036,.0030,.0008]),1,SI,k=6)
            for f,l in((.45,.016),(.72,.011)):
                for q in(-1,1):e=V(cos(t+q*.95),0,sin(t+q*.95));s.tube(np.array([c+d*.052*f,c+d*.052*f+e*l]),np.array([.0024,.0006]),1,SI,k=6)
        s.gem((0,sy*.022,-.012),.0095,3,srgb('#8fdcff'),srgb('#4fc0ff')*.8)
    s.lathe([(-.040,.009),(-.030,.017),(-.012,.021),(.008,.016)],1,SI,flat=.85);n=90;t=np.linspace(0,1,n)
    for q in range(3):a_=q*tau/3+t*tau*2.2;s.tube(np.column_stack([np.cos(a_)*.0075,np.sin(a_)*.0065,-.038-t*.180]),.0078,1 if q else 3,SI if q else srgb('#79c8f4'),0. if q else srgb('#3fb0ff')*.10,k=8)
    s.lathe([(-.214,.010),(-.220,.019),(-.228,.019),(-.234,.010)],1,SI)
    for k in range(5):t_=k*tau/5;s.cry((cos(t_)*.007,sin(t_)*.007,-.230),(cos(t_)*.35,sin(t_)*.35,-1),.040,.0065,0,WH,BL*.05,5)
    s.cry((0,0,-.230),(0,0,-1),.080,.0105,0,WH,BL*.08,6);b=mat('ice',attr='col',rough=.05,emit='lit',power=4.,trans=.88,ior=1.31,coat=.6);return s,mats(b),None
# ================================================================ 3 the sun
def sun():
    s=Sw();G1,G2=srgb('#f2b63c'),srgb('#a86414');R_=srgb('#8c1414');w=Sm((0,.036),(.04,.038),(.10,.034),(.50,.041),(.78,.046),(.88,.036),(.96,.014),(1,.0004))
    def flame(u,x):
        z=ss(.055,.075,u)*(1-ss(.70,.73,u));cx=.20*np.sin(u*46)*(1-u*.4);in_=(np.abs(x)<.47)*z;f=np.exp(-((x-cx)/.13)**2);g=np.exp(-((np.abs(x)-.50)/.035)**2)*ss(.045,.055,u)*(1-ss(.715,.735,u));return in_,f,g
    def col(u,x):i,f,g=flame(u,x);c=mixc(np.tile(G1,(len(u),1)),srgb('#fff0c0'),ss(.75,1.,np.abs(x))*.7);c=mixc(c,G2,.35*(np.sin(u*230+np.sign(x)*x*9)>.75)*(np.abs(x)>.55)*(np.abs(x)<.80));c=mixc(c,srgb('#3a0a04'),i);return mixc(c,srgb('#ffdc80'),g)
    def lit(u,x):i,f,g=flame(u,x);P=np.column_stack([x*1.1,u*13,0*u]);n_=noise(P,1.,3,4);c_=.5*noise(np.column_stack([0*u,u*9,0*u]),1.,8);k=np.clip(1-np.abs(x-c_*.45)/.42+n_*.55,0,1)*i;return np.outer(k**1.5*.55,srgb('#ff5a10'))+np.outer(k**4*.75,srgb('#ffc04a'))+np.outer(i*.03,srgb('#ff3a08'))+np.outer(g*.10,srgb('#ffc040'))
    s.blade(1.,w,w,.0100,lambda u:0*u,col,lit,0,bev=.42,full=.30,fw=.42)
    for sy in(-1,1):
        c=V(0,sy*.012,-.012);s.lathe(np.array([(.000,.060),(.007,.057),(.010,.050),(.006,.046),(.006,.030),(.011,.027),(.012,.020)])*V(1,1),1,G1,k=40,at=(0,0,-.012),axis='y') if sy<0 else None
        s.gem((0,sy*.013,-.012),.019,3,srgb('#ff8a1c'),srgb('#ff7a10')*.8,sq=(1,.5,1))
    s.lathe([(-.012,.0),(-.012,.060),(0,.064),(.012,.060),(.012,.0)],1,G1,k=40,at=(0,0,-.012),axis='y')
    for k in range(24): # rays, every other one a flame that bends
        a=k*tau/24+pi/24*0;d=V(sin(a),0,cos(a));p=V(cos(a),0,-sin(a));up=d[2]>.80
        if up:continue
        l=(.072 if k%2==0 else .042);t=np.linspace(0,1,12);b_=.010*np.sin(t*pi*1.6)*(k%2==0);m=V(0,0,-.012)+np.outer(.058+t*l,d)+np.outer(b_,p);h=.0095*(1-t)**.8+.0004;s.strip(m-np.outer(h,p),m+np.outer(h,p),.0060,1,G1 if k%2==0 else srgb('#ffd878'))
    s.lathe([(-.092,.010),(-.086,.018),(-.070,.020),(-.060,.014)],1,G1,flat=.85);grip(s,.150,.0135,R_*.6,srgb('#c8322a'),G1,z=-.092);z=-.256
    A=np.linspace(0,tau,41);s.tube(np.column_stack([np.sin(A)*.026,0*A,z-.022+np.cos(A)*.026]),.0065,1,G1,k=10);s.gem((0,0,z-.022),.0125,3,srgb('#ff9a2c'),srgb('#ff7a10')*.7)
    b=mat('goldblade',attr='col',rough=.16,metal=1.,emit='lit',power=6.);return s,mats(b),(z-.050,srgb('#c01c1c'),srgb('#ffc040'))
# ================================================================ 4 feathers of the phoenix
def flame():
    s=Sw();CR,OR,YE=srgb('#7a0610'),srgb('#f0480c'),srgb('#ffc23c');saw=lambda u,f:((u*f)%1.);wl=Sm((0,.013),(.06,.020),(.25,.040),(.6,.050),(.85,.040),(.96,.016),(1,.0004));wr=Sm((0,.012),(.06,.016),(.3,.026),(.7,.030),(.9,.022),(1,.0004))
    left=lambda u:wl(u)*.80;barb=lambda u:.024*saw(u,14)**2.2*ss(.06,.25,u)*(1-ss(.90,.97,u))*(.6+.6*u);bend=lambda u:.125*u**2.1-.030*u
    def pat(u,x):v=np.abs(x);f=((u-.085*v)*52)%1;f=np.minimum(f,1-f);q=np.hypot((u-.855)/.052,(x+.12)/.52);return f,q
    def col(u,x):
        f,q=pat(u,x);c=mixc(np.tile(CR,(len(u),1)),OR,ss(.10,.70,u+.12*np.abs(x)));c=mixc(c,YE,ss(.62,1.,u+.22*np.abs(x)));c=c*(.72+.5*ss(.05,.35,f))[:,None];c=mixc(c,srgb('#ffe9a8'),np.exp(-(x/.07)**2));c=mixc(c,srgb('#ffb42a'),(q<1.)*.9);c=mixc(c,srgb('#0a5a70'),(q<.70)*1.);return mixc(c,srgb('#0a1a50'),(q<.36)*1.)
    def lit(u,x):f,q=pat(u,x);return np.outer(ss(.84,1.,np.abs(x))*(.08+.40*u)+.012+.03*ss(.5,1,u),srgb('#ff5a10'))+np.outer(np.exp(-(x/.045)**2)*.22,srgb('#ffc848'))+np.outer((q<.70)*(q>.36)*.35,srgb('#28e0e0'))
    s.blade(1.,left,wr,.0085,bend,col,lit,0,n=520,bev=.6,barb=barb)
    L=[]
    for q in(-1,1): # small wings
        for j,(n_,l0,wd) in enumerate(((7,.125,.0115),(6,.085,.0110),(5,.052,.0105))):
            for k in range(n_):t=k/(n_-1);a=.30+1.45*t;d=V(q*sin(a),0,cos(a));o=V(q*(.012+.030*(1-t*.3)),0,-.010-.014*t);
            for k in range(n_):
                t=k/(n_-1);a=.42+1.50*t;d=V(q*sin(a),0,cos(a));p=V(cos(a)*q,0,-sin(a));l=l0*(1-.42*t);z=np.linspace(0,1,12);m=V(q*(.010+.020*(1-t)),0,-.004-.024*t)+np.outer(z*l,d)+np.outer(-z**2*.16*l,p);h=wd*np.sin(pi*np.clip(z*.86+.10,0,1))**.7
                for sy in(-1,1):s.strip(m-np.outer(h,p)+V(0,sy*(.004+.0035*j),0),m+np.outer(h,p)+V(0,sy*(.004+.0035*j),0),.0025,1,mixc(np.tile(srgb('#c8641c') if j==0 else GOLD if j==1 else srgb('#ffd98a'),(12,1)),srgb('#ffe2a0'),z**2*.6))
    s.lathe([(-.046,.010),(-.034,.018),(-.014,.0215),(.004,.017),(.012,.013)],1,GOLD,flat=.85)
    for sy in(-1,1):s.gem((0,sy*.019,-.016),.0125,3,srgb('#ff3a18'),srgb('#ff3208')*.8,sq=(.8,.6,1.25))
    grip(s,.165,.0125,srgb('#3a060a'),srgb('#b8501c'),GOLD,z=-.050);z=-.226;t=np.linspace(0,1,24)
    for k in range(5):a=k*tau/5;s.tube(np.column_stack([np.cos(a+t*2.2)*.017*np.sin(pi*(t*.88+.08)),np.sin(a+t*2.2)*.017*np.sin(pi*(t*.88+.08)),z-t*.066]),.0050*(1-t)+.0008,1,mixc(np.tile(GOLD,(24,1)),srgb('#ff7a20'),t),k=7)
    s.gem((0,0,z-.024),.0115,3,srgb('#ff5a18'),srgb('#ff4a0c')*.9,sq=(1,1,1.5));b=mat('feather',attr='col',rough=.22,metal=.55,emit='lit',power=6.,coat=.5);return s,mats(b),None
# ================================================================ 5 the ink dragon
def ink():
    s=Sw();BK,GR,VI=srgb('#1c1a2a'),srgb('#7a7498'),srgb('#8a4cff');saw=lambda u,f:((u*f)%1.);base=Sm((0,.018),(.06,.022),(.3,.034),(.65,.030),(.88,.022),(1,.0004));front=Sm((0,.016),(.08,.018),(.4,.030),(.7,.040),(.86,.034),(.95,.014),(1,.0004))
    left=base;barb=lambda u:.040*np.clip(saw(u,8.2),0,1)**2.4*ss(.05,.12,u)*(1-ss(.84,.90,u))*(1-.35*u);bend=lambda u:-.085*u**2+.055*u-.012*np.sin(u*pi)
    def crack(u,x):P=np.column_stack([u*7,x*1.0+3,0*u]);v=np.abs(noise(P,1.0,4,4));w_=np.exp(-(v/.050)**2)*(np.abs(x)<.80)*ss(.03,.10,u);return w_*np.clip(.35+noise(P,.45,9)*1.2,.05,1)
    def col(u,x):sc=((u*46)%1);r_=np.abs(((x*3.2+(np.floor(u*46)%2)*.5)%1)-.5)*2;sca=ss(.0,.25,sc-.55*r_**2);c=mixc(np.tile(BK,(len(u),1)),GR,.55*sca*(np.abs(x)<.55)+.75*ss(.80,1.,np.abs(x)));return c
    def lit(u,x):return np.outer(crack(u,x)*1.0,VI)+np.outer(ss(.93,1.,x)*.40,srgb('#b48cff'))
    s.blade(1.04,left,front,.0110,bend,col,lit,0,n=560,bev=.40,barb=barb)
    DM=srgb('#a49cc0')
    for q in(-1,1):
        t=np.linspace(0,1,30)
        for (a,b_,c,d_,r0) in(((.010,-.012),(.055,-.030),(.105,.000),(.120,.080),.0125),((.012,-.026),(.050,-.055),(.082,-.050),(.104,-.012),.0085)):s.tube(spl([V(q*a[0],0,a[1]),V(q*b_[0],0,b_[1]),V(q*c[0],0,c[1]),V(q*d_[0],0,d_[1])],30),r0*(1-t)**.75+.0008,1,mixc(np.tile(DM*.55,(30,1)),srgb('#cfc4e8'),t**2),k=10)
        for k in range(6):p=spl([V(q*.010,0,-.012),V(q*.055,0,-.030),V(q*.105,0,.0),V(q*.120,0,.080)],30)[4+k*3];s.lathe(np.array([(-.0022,1),(0,1.18),(.0022,1)])*V(1,.0125*(1-(4+k*3)/29)**.75+.001),1,DM,k=12,at=p)
    s.lathe([(-.050,.010),(-.036,.021),(-.014,.0245),(.006,.019),(.016,.014)],1,DM*.7,flat=.9)
    for sy in(-1,1):s.gem((0,sy*.020,-.016),.0140,3,srgb('#7a3cff'),srgb('#8a4cff')*.6,sq=(1.35,.55,.95));s.gem((0,sy*.0262,-.016),.0060,3,(0,0,0),0.,sq=(.35,.5,1.9))
    for k in range(13): # scales round the grip
        for j in range(6):a=(j+.5*(k%2))*tau/6;z=-.056-k*.0135;c=V(cos(a)*.0125,sin(a)*.0108,z);n_=V(cos(a),sin(a),0);x_=V(-sin(a),cos(a),0);Z=np.array([c+x_*.0075+V(0,0,.006),c-x_*.0075+V(0,0,.006),c-x_*.0060-V(0,0,.004)+n_*.002,c-V(0,0,.012)+n_*.0036,c+x_*.0060-V(0,0,.004)+n_*.002,c+n_*.0036-V(0,0,.001)]);s.add(Z,[[0,1,5],[1,2,5],[2,3,5],[3,4,5],[4,0,5]],1,DM*.38,0.,False)
    s.lathe([(-.050,.0105),(-.236,.0105)],2,BK);z=-.236;s.lathe([(z+.004,.012),(z-.002,.019),(z-.010,.017),(z-.014,.008)],1,DM*.7);s.gem((0,0,z-.034),.0165,3,srgb('#6a30e0'),srgb('#8a4cff')*.7,sq=(1,1,1))
    for k in range(4):a=k*pi/2+pi/4;d=V(cos(a),sin(a),0);t=np.linspace(0,1,14);s.tube(spl([V(0,0,z-.008)+d*.008,V(0,0,z-.022)+d*.021,V(0,0,z-.044)+d*.018,V(0,0,z-.060)+d*.004],14),.0048*(1-t)**.7+.0006,1,DM,k=8)
    b=mat('ink',attr='col',rough=.24,metal=.75,emit='lit',power=5.,coat=.6);return s,mats(b),(z-.056,srgb('#2a1a50'),srgb('#a88cff'))
# ================================================================ 6 stars
def star():
    s=Sw();NV,BL,SV=srgb('#0a1248'),srgb('#3a5ce0'),srgb('#d4dcf4');w=Sm((0,.017),(.05,.020),(.12,.027),(.50,.0245),(.86,.021),(.95,.010),(1,.0004));ST=np.array([(.12,-.30),(.24,.25),(.34,-.12),(.45,.10),(.57,-.32),(.70,.30),(.82,-.05)])
    def sky_(u,x):
        px=x*.025;d=np.full(len(u),9.);line=np.full(len(u),9.)
        for a,b_ in zip(ST[:-1],ST[1:]):A,B_=V(a[1]*.025,a[0]),V(b_[1]*.025,b_[0]);e=B_-A;t=np.clip(((px-A[0])*e[0]+(u-A[1])*e[1])/(e@e),0,1);line=np.minimum(line,np.hypot(px-A[0]-t*e[0],u-A[1]-t*e[1]))
        for a in ST:dx,dz=np.abs(px-a[1]*.025),np.abs(u-a[0]);d=np.minimum(d,np.minimum(np.hypot(dx*1.,dz*1.),np.minimum(dx*3.5+dz*.32,dx*.6+dz*3.5)))
        return d,line
    r=np.random.default_rng(5);tiny=r.uniform((0.03,-.7),(.95,.7),(150,2))
    def lit(u,x):
        d,l=sky_(u,x);k=np.exp(-(cKD.query(np.column_stack([u,x*.025]))[0]/.0011)**2);return np.outer(np.exp(-(d/.0042)**2)*1.5,srgb('#fff2c8'))*.7+np.outer(np.exp(-(l/.0011)**2)*.25,srgb('#9ab8ff'))+np.outer(k*.35,srgb('#c8d8ff'))+np.outer(ss(.90,1.,np.abs(x))*.30,srgb('#7aa0ff'))+np.outer(np.clip(noise(np.column_stack([u*3,x*.4,0*u]),1.3,3),0,1)*.06,srgb('#7a4cff'))
    from scipy.spatial import cKDTree;cKD=cKDTree(tiny*V(1,.025))
    def col(u,x):return mixc(mixc(np.tile(NV,(len(u),1)),BL,ss(.4,.8,np.abs(x))*.6),SV,ss(.80,.90,np.abs(x)))
    s.blade(1.06,w,w,.0080,lambda u:0*u,col,lit,0,n=620,k=41,bev=.35)
    t=np.linspace(-1,1,60);A=t*2.05 # a crescent that holds the blade
    o=V(0,0,.030);O=o+np.column_stack([np.sin(A)*.078,0*A,-np.cos(A)*.078]);i_=o+V(0,0,.021)+np.column_stack([np.sin(A)*.0640,0*A,-np.cos(A)*.0640]);tp=np.abs(t)>.985;s.strip(O,i_,.0075,1,srgb('#f0d890'))
    for sy in(-1,1):s.gem((0,sy*.010,-.034),.0105,3,srgb('#5a8cff'),srgb('#4a7cff')*.8,sq=(1,.6,1))
    for q in(-1,1):s.cry((q*.075,0,.060),(0,0,1),.020,.0055,3,srgb('#fff2c8'),srgb('#ffe9a0')*.6,4);s.cry((q*.075,0,.062),(0,0,-1),.020,.0055,3,srgb('#fff2c8'),srgb('#ffe9a0')*.6,4)
    for z,R_,tl in((.20,.066,.32),(.20,.082,-.42)): # rings that turn round the blade
        a=np.linspace(0,tau,73);W=np.column_stack([np.cos(a)*R_,np.sin(a)*R_,z+np.cos(a)*R_*tl]);s.tube(W,.0013,1,srgb('#f4e0a0'),k=6)
        for k in range(0,72,18 if tl>0 else 24):s.gem(W[k],.0052,4,(0,0,0),srgb('#cfe0ff')*.9,sq=(1,1,1))
    s.lathe([(-.070,.009),(-.060,.0165),(-.050,.0175),(-.044,.013)],1,SV,flat=.9);grip(s,.165,.0115,srgb('#0c1440'),srgb('#4a68d0'),SV,z=-.072);z=-.246
    for d in((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)):s.cry((0,0,z-.022),d,.034 if d[2] else .026,.0075,3,srgb('#fff0c0'),srgb('#ffe9a0')*.35,4)
    b=mat('night',attr='col',rough=.08,emit='lit',power=6.,trans=.12,coat=1.,metal=.35);return s,mats(b),(z-.050,srgb('#2c4ad0'),srgb('#f4e0a0'))
KIND=dict(jade=jade,ice=ice,sun=sun,flame=flame,ink=ink,star=star)
def make(k,hang=True,sway=(.10,0,0)):
    s,m,t=KIND[k]();o=s.data(k,m);T=[]
    if hang and t:
        kn,X=tassel((0,0,t[0]),t[1],t[2],sway=sway);h=mat('silk',attr='col',rough=.45,sheen=.4);h2=hairmat('silkh',.35,.5);a=hair('tassel',X,.0011,np.clip(t[1]*1.2,0,1)[None].repeat(len(X),0),h2);b=tubes('cord',np.array([(0,0,t[0]+.012),(0,0,t[0]-.03),(0,0,t[0]-.066)]),.0028,mat('cord',t[2],rough=.4),8);u,w=np.meshgrid(np.linspace(0,pi,9),np.linspace(0,tau,13));Z=np.stack([np.sin(u)*np.cos(w),np.sin(u)*np.sin(w),np.cos(u)],-1).reshape(-1,3);I_=np.arange(117).reshape(13,9);c=mesh('bead',Z*V(.0125,.0125,.014)+V(0,0,t[0]-.066),np.stack([I_[:-1,:-1],I_[:-1,1:],I_[1:,1:],I_[1:,:-1]],-1).reshape(-1,4),mat('bead',t[2],rough=.2,metal=.8));T=[a,b,c]
    return o,T
LOOK=dict(jade=('#0a2a22','#2fd08a','#ffd070'),ice=('#0c2140','#5cc0ff','#dff4ff'),sun=('#301208','#ff9a30','#ffe0a0'),flame=('#2a0808','#ff5a1c','#ffc860'),ink=('#120a22','#7a40ff','#d8c8ff'),star=('#080e30','#4a74ff','#fff0c0'))
def portrait(k,q=1.):
    s=fresh(int(90),int(460*q),int(1250*q));make(k);bg,c,w=[srgb(z) for z in LOOK[k]];m=glowmat('bg',bg,1.);n=m.node_tree.nodes;l=m.node_tree.links;tc=n.new('ShaderNodeTexCoord');g=n.new('ShaderNodeTexGradient');g.gradient_type='SPHERICAL';mp=n.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(1.5,1.,.62);r_=n.new('ShaderNodeValToRGB');e=r_.color_ramp.elements;e[0].color=(*(bg*.35),1);e[1].color=(*(bg*.6+c*.28),1);l.new(tc.outputs['Object'],mp.inputs[0]);l.new(mp.outputs[0],g.inputs[0]);l.new(g.outputs[0],r_.inputs[0]);l.new(r_.outputs[0],[x for x in n if x.type=='EMISSION'][0].inputs[0]);b=mesh('bg',V(0,1.6,.35)+np.array([(-3,0,-3),(3,0,-3),(3,0,3),(-3,0,3)],float)*0+np.array([(-3,0,-3),(3,0,-3),(3,0,3),(-3,0,3)],float),[[0,1,2,3]],m);b.location=(0,0,0)
    sky(bg*.6+c*.30,bg*.5+c*.05,bg*.2,1.);area((-1.3,-1.6,1.5),(0,0,.45),1.1,48,(1,1,1));area((1.4,-.9,.3),(0,0,.4),.5,70,w);area((-1.1,.9,.9),(0,0,.4),.6,120,c);area((.9,.8,-.2),(0,0,.4),.5,80,c);area((.35,-2.4,.5),(0,0,.4),.35,26,(1,1,1))
    for o in list(scene().objects):
        if o.type in('MESH','CURVES') and o.name!='bg':o.rotation_euler=(0,math.radians(9),math.radians(-24))
    r=np.random.default_rng(1);sparks(40,(-.35,-.3,-.5),(.35,.6,1.2),c,8.,r,(.0012,.004));camera((0.02,0,.275),(0.02,-5.2,.36),18.4 if k not in('ice','flame') else 16.6);shot('/tmp/sw_%s_raw.png'%k);grade('/tmp/sw_%s_raw.png'%k,'/tmp/sw_%s.png'%k,.40,.62,vig=.25)
if __name__=='__main__':
    for k in (sys.argv[2].split(',') if len(sys.argv)>2 else KIND):portrait(k,Q)
