"""Arms of the rivers and lakes that fly by themselves: umbrella, fan, moon ring, spear, zither, bell, brush, sickle on a chain. Tip +z, face -y."""
from swords import *
R_=np.random.default_rng(4)
def plate(s,poly,th,m,c,e=0.,y=0.,bevel=.012,holes=None):
    """a flat plate out of an outline (x,z) with a slanted rim"""
    from scipy.spatial import Delaunay
    import matplotlib.path as mp
    p=np.asarray(poly,float);n=len(p);T=np.roll(p,-1,0)-np.roll(p,1,0);T/=np.linalg.norm(T,axis=1)[:,None]+1e-9;a=np.sum(p[:,0]*np.roll(p[:,1],-1)-np.roll(p[:,0],-1)*p[:,1]);N=np.column_stack([-T[:,1],T[:,0]])*(1 if a>0 else -1);q=p+N*bevel;D=Delaunay(q);ce=q[D.simplices].mean(1);F=D.simplices[mp.Path(q).contains_points(ce)]
    ec=lambda k:k if np.ndim(k)<2 else np.vstack([k,k])
    for sg in(-1,1):
        P=np.vstack([np.column_stack([q[:,0],np.full(n,y+sg*th),q[:,1]]),np.column_stack([p[:,0],np.full(n,y),p[:,1]])]);i=np.arange(n);j=np.roll(i,-1);s.add(P,np.vstack([F,np.column_stack([i,j,j+n]),np.column_stack([i,j+n,i+n])]),m,ec(c),ec(e),False)
    return s
STEEL=srgb('#cfd8e4');BLACK=srgb('#15121a')
# ---------------------------------------------------------------- 7 plum umbrella
def umb(op=1.):
    s=Sw();nr=24;R=.50;nu,na=70,480;u=np.linspace(0,1,nu)**.85;a=np.linspace(0,tau,na,endpoint=False);U,A=np.meshgrid(u,a,indexing='ij');sag=np.abs(np.sin(A*nr/2));rr=R*U*(1-.055*sag*U**3);H=.20
    if op<1:ang=op;rr=rr*.17*(1+.35*np.abs(np.cos(A*nr/2)))*(.45+.55*np.sin(np.clip(U*1.15,0,1)*pi*.62));Z=-U*.52
    else:Z=-H*U**1.55-.012*(1-sag)*0+.016*sag*U**2
    P=np.stack([rr*np.cos(A),rr*np.sin(A),Z],-1).reshape(-1,3);x,y=(U*np.cos(A)).ravel(),(U*np.sin(A)).ravel();uu=U.ravel();c=mixc(np.tile(srgb('#3c0410'),(len(x),1)),srgb('#96081c'),ss(.95,.15,uu));li=np.outer(ss(1.,.0,uu)*.07+.008,srgb('#ff2030'))
    r=np.random.default_rng(3);B=[]
    for k in range(400):
        q=r.uniform(.22,.86);t=r.uniform(0,tau);z=r.uniform(.055,.105);p=V(q*cos(t),q*sin(t),0)
        if q+z<.93 and all(np.hypot(*(p-b[0])[:2])>(z+b[1])*1.02 for b in B):B.append((p,z,r.uniform(0,tau)))
        if len(B)>34:break
    br=np.minimum(np.abs(np.sin((np.arctan2(y,x)*3+uu*5.))),1)
    c=mixc(c,srgb('#2a0610'),np.exp(-(br/.05)**2)*ss(.12,.2,uu)*ss(.8,.6,uu)*.8)
    for p,z,o in B:
        d=np.hypot(x-p[0],y-p[1]);t=np.arctan2(y-p[1],x-p[0])+o;edge=z*(.66+.34*np.abs(np.cos(t*2.5))**.7);m=ss(1.06,.94,d/edge);c=mixc(c,mixc(np.tile(srgb('#f4d4d8'),(len(d),1)),srgb('#e8688c'),ss(.75,.15,d/edge)),m);h=ss(1.,.8,d/(z*.20));c=mixc(c,srgb('#ffc040'),h);li=li*(1-m[:,None])+np.outer(m*.03,srgb('#ff90a8'))+np.outer(h*.4,srgb('#ffb030'))
    for q0,q1 in((.925,.945),(.965,.985)):m=ss(q0-.006,q0,uu)*ss(q1+.006,q1,uu);c=mixc(c,GOLD,m);li=li+np.outer(m*.12,srgb('#ffb040'))
    I_=np.arange(nu*na).reshape(nu,na);J=np.roll(I_,-1,1);s.add(P,np.stack([I_[:-1],J[:-1],J[1:],I_[1:]],-1).reshape(-1,4),0,c,li)
    for k in range(nr):
        t=(k)*tau/nr;i=int(k*na/nr);W=np.stack([rr[:,i]*cos(t),rr[:,i]*sin(t),Z[:,i]-.004],-1)[::6];s.tube(W,.0032,1,GOLD*.8,k=5);e=W[-1];d=(W[-1]-W[-3]);d/=np.linalg.norm(d);s.cry(e-d*.01,d,.125,.013,0,STEEL,srgb('#ff6070')*.10,4)
        if op==1:s.tube(np.array([V(0,0,-.30),W[7]]),.0026,2,srgb('#6a3a20'),k=5)
    s.lathe([(.075,.0),(.050,.010),(.030,.013),(.012,.030),(-.010,.040)],1,GOLD);s.tube([(0,0,.03),(0,0,-.80)],.0105,2,srgb('#3a1410'),k=14)
    for z in np.linspace(-.16,-.62,6):s.lathe([(z+.006,.0112),(z+.003,.0140),(z-.003,.0140),(z-.006,.0112)],1,GOLD)
    s.lathe([(-.285,.012),(-.29,.024),(-.31,.024),(-.318,.012)],1,GOLD);grip(s,.17,.0135,srgb('#1a0a0c'),srgb('#a01828'),GOLD,z=-.66);s.lathe([(-.84,.010),(-.85,.018),(-.875,.016),(-.89,.0)],1,GOLD);return s,mats(mat('paper',attr='col',rough=.45,emit='lit',power=6.,sheen=.2)),(-.885,srgb('#d01c34'),GOLD)
# ---------------------------------------------------------------- 8 iron peacock fan
def fan():
    s=Sw();n=15;L=.56;T0,T1=srgb('#06343c'),srgb('#12a08c')
    for k in range(n):
        a=(k-(n-1)/2)*math.radians(148)/(n-1);d,p=V(sin(a),0,cos(a)),V(cos(a),0,-sin(a));y=(k-n/2)*.0022
        w=Sm((0,.010),(.25,.012),(.45,.030),(.72,.050),(.84,.046),(.93,.024),(1.,.0005));N,K=150,25;u=np.linspace(0,1,N);x=np.linspace(-1,1,K);Ug,X=np.meshgrid(u,x,indexing='ij');uu,xx=Ug.ravel(),X.ravel();W=w(uu)
        for sg in(-1,1):
            h=.0042*np.minimum(1,(1-np.abs(xx))/.35)*np.clip(W/.03,.3,1);P=np.outer(uu*L,d)+np.outer(xx*W,p)+np.outer(y+sg*h,V(0,1,0));q=np.hypot((uu-.76)*L/.052,xx*W/.036);c=mixc(np.tile(T0,(len(uu),1)),T1,ss(.3,.95,uu)*.8);barb=np.abs(np.sin((uu*52-np.abs(xx)*2.2)));c=mixc(c,srgb('#04222a'),ss(.35,.0,barb)*.55*(q>1.15));li=np.outer(.012+0*uu,srgb('#20e0c0'))
            for q0,cc,e in((1.12,GOLD,.16),(.92,srgb('#0c8f7a'),.02),(.68,srgb('#20c8e8'),.12),(.44,srgb('#1828a8'),.08),(.18,srgb('#c8f4ff'),.5)):m=ss(q0+.05,q0-.05,q);c=mixc(c,cc,m);li=li*(1-m[:,None])+np.outer(m*e,cc)
            m=ss(.80,.93,np.abs(xx))*ss(.30,.45,uu)+ss(.10,.05,np.abs(xx))*ss(.62,.55,uu);c=mixc(c,GOLD,np.clip(m,0,1));li=li+np.outer(m*.05,srgb('#ffc050'));I_=np.arange(N*K).reshape(N,K);s.add(P,np.stack([I_[:-1,:-1],I_[:-1,1:],I_[1:,1:],I_[1:,:-1]],-1).reshape(-1,4),0,c,li)
    for a in np.radians([-80,80]):d=V(sin(a),0,cos(a));s.tube(np.outer(np.linspace(-.06,.60,30),d),np.interp(np.linspace(0,1,30),[0,.1,.6,1],[.010,.014,.012,.002]),1,GOLD,flat=.6)
    t=np.linspace(-math.radians(75),math.radians(75),60)
    for q,w_ in((.235,.0032),(.255,.0018)):s.tube(np.column_stack([np.sin(t)*q,np.full(60,-.022),np.cos(t)*q]),w_,1,GOLD,k=6);s.tube(np.column_stack([np.sin(t)*q,np.full(60,.022),np.cos(t)*q]),w_,1,GOLD,k=6)
    s.lathe([(-.034,.0),(-.032,.018),(-.024,.030),(.024,.030),(.032,.018),(.034,.0)],1,GOLD,axis='y');s.gem((0,-.034,0),.014,3,srgb('#20e8d0'),srgb('#20ffd8')*.5);return s,mats(mat('iron',attr='col',rough=.24,metal=.75,emit='lit',power=6.)),(-.035,srgb('#0c8f8a'),GOLD)
# ---------------------------------------------------------------- 9 moon ring
def ringw():
    s=Sw();c0,c1=srgb('#dfe8f8'),srgb('#7c92c8');N=720;a=np.linspace(0,tau,N);nb=8;f=(a*nb/tau)%1;out=.40+.105*np.clip(1-f*1.02,0,1)**2.1*ss(0,.035,f);inn=.315;K=15;x=np.linspace(0,1,K)
    for sg in(-1,1):
        Rr=inn+(out-inn)[:,None]*x[None];h=.013*np.minimum(1,(1-x)/.55)*np.minimum(1,x/.12+.25);P=np.stack([Rr*np.sin(a)[:,None],np.broadcast_to(sg*h,Rr.shape),Rr*np.cos(a)[:,None]],-1).reshape(-1,3);g=np.abs(np.sin(a*24))[:,None]*np.exp(-((x-.36)/.10)**2)[None];g=ss(.45,.8,g);c=mixc(np.tile(c1,(N*K,1)),c0,np.tile(ss(.25,.9,x),N));c=mixc(c,srgb('#5078ff'),g.ravel());li=np.outer(g.ravel()*.55+np.tile(ss(.9,1,x),N)*.10,srgb('#80b0ff'));I_=np.arange(N*K).reshape(N,K);s.add(P,np.stack([I_[:-1,:-1],I_[:-1,1:],I_[1:,1:],I_[1:,:-1]],-1).reshape(-1,4),0,c,li)
    t=np.linspace(0,tau,200);s.tube(np.column_stack([np.sin(t)*.313,0*t,np.cos(t)*.313]),.0085,1,GOLD,k=10)
    q=np.linspace(-1,1,60);A=np.column_stack([np.sin(q*2.35)*.262,0*q,-np.cos(q*2.35)*.262+.030]);B=np.column_stack([np.sin(q*2.0)*.205,0*q,-np.cos(q*2.0)*.205+.085]);B[0]=A[0];B[-1]=A[-1];s.strip(A,B,.012,0,mixc(np.tile(c0,(60,1)),srgb('#a8c0ff'),np.abs(q)),srgb('#6090ff')*.06)
    for z in(-1,1):s.tube(np.array([(z*.05,0,-.235),(z*.06,0,-.31)]),.008,1,GOLD)
    s.tube(np.array([(-.11,0,.315-.02),(0,0,.335-.02),(.11,0,.315-.02)]),.020,2,srgb('#141a38'),k=16)
    for x_ in np.linspace(-.10,.10,9):s.tube(np.array([(x_-.008,-.020,.300-.5*x_*x_+.020),(x_+.008,-.020,.300-.5*x_*x_-.010)]),.0035,2,srgb('#7088e0'),k=6)
    s.gem((0,-.012,-.205),.024,3,srgb('#a8c8ff'),srgb('#80b0ff')*.8);s.gem((0,.012,-.205),.024,3,srgb('#a8c8ff'),srgb('#80b0ff')*.8);return s,mats(mat('moon',attr='col',rough=.16,metal=.95,emit='lit',power=6.)),None
# ---------------------------------------------------------------- 10 thunder spear
def spear():
    s=Sw();ink_=srgb('#1a1026');w=Sm((0,.012),(.06,.018),(.16,.050),(.26,.056),(.45,.040),(.75,.022),(.95,.007),(1,.0005));el=srgb('#ffe060')
    def zig(u,x):z=u*9;t=np.abs((z%1)-.5)*2;return np.exp(-((x-(t-.5)*.62)/.10)**2)*ss(.10,.16,u)*(1-ss(.84,.92,u))
    s.blade(.46,w,w,.013,lambda u:0*u,lambda u,x:mixc(mixc(np.tile(srgb('#4a4660'),(len(u),1)),STEEL,ss(.55,.75,np.abs(x))),el,zig(u,x)),lambda u,x:np.outer(zig(u,x)*.8,el),0,z0=.0)
    for q in(-1,1):
        t=np.linspace(0,1,40);A=spl([V(q*.02,0,-.02),V(q*.085,0,.015),V(q*.130,0,.085),V(q*.118,0,.20)],40);B=spl([V(q*.02,0,.035),V(q*.062,0,.045),V(q*.092,0,.095),V(q*.118,0,.20)],40);s.strip(A,B,.009,1,GOLD,el*.03);s.tube(spl([V(q*.016,0,-.07),V(q*.05,0,-.095),V(q*.075,0,-.06),V(q*.055,0,-.035)],20),np.linspace(.008,.002,20),1,GOLD)
    s.lathe([(.035,.013),(.025,.022),(.0,.026),(-.03,.020),(-.06,.026),(-.085,.030),(-.10,.020),(-.115,.0165)],1,GOLD,k=36);s.gem((0,-.024,-.005),.013,3,el,el*.7);s.gem((0,.024,-.005),.013,3,el,el*.7)
    z=np.linspace(-.11,-1.62,40);s.lathe(np.column_stack([z,np.interp(z,[-1.62,-.8,-.11],[.0135,.0165,.0155])]),2,ink_,k=20)
    for q in(0,pi):
        for z0,z1 in((-.115,-.46),(-1.20,-1.55)):t=np.linspace(0,1,120);a=q+t*tau*4;s.tube(np.column_stack([np.cos(a)*.0165,np.sin(a)*.0165,z0+(z1-z0)*t]),.0030,1,GOLD,k=6)
    for z in(-.47,-.60,-1.05,-1.19,-1.56):s.lathe([(z+.012,.016),(z+.008,.021),(z,.0235),(z-.008,.021),(z-.012,.016)],1,GOLD)
    for k in range(9):z=-.63-k*.045;s.tube(np.array([(np.cos(t)*.0182,np.sin(t)*.0182,z+.012*np.sin(t)) for t in np.linspace(0,tau,20)]),.0030,2,srgb('#8a5cd0'),k=5)
    s.lathe([(-1.60,.014),(-1.62,.022),(-1.65,.020),(-1.70,.010),(-1.78,.0)],1,GOLD)
    r=np.random.default_rng(1) # the horse hair under the head
    for k in range(110):a=r.uniform(0,tau);l=r.uniform(.17,.26);d=V(cos(a),sin(a),0);t=np.linspace(0,1,7);s.tube(V(0,0,-.10)+d*np.interp(t,[0,.25,1],[.014,.040,.050+.02*r.random()])[:,None]+np.outer(t,V(0,0,-l)),np.linspace(.0026,.0006,7),2,mixc(srgb('#ffcf40')[None],srgb('#c83018'),[r.random()*.8])[0],el*.02,k=4)
    return s,mats(mat('sp',attr='col',rough=.18,metal=.9,emit='lit',power=6.)),None
# ---------------------------------------------------------------- 11 zither, the length along z, strings towards -y
def qin():
    s=Sw();L=1.30;w=Sm((0,.080),(.03,.092),(.10,.098),(.17,.104),(.215,.088),(.25,.082),(.285,.100),(.45,.099),(.68,.094),(.74,.078),(.79,.078),(.83,.090),(.94,.084),(1,.066));n=260;k=34;u=np.linspace(0,1,n);a=np.linspace(0,tau,k,endpoint=False);X=np.sign(np.cos(a))*np.abs(np.cos(a))**.55;Y=np.sign(np.sin(a))*np.abs(np.sin(a))**.75;Y=np.where(Y<0,Y*.050,Y*.022)
    P=np.stack([w(u)[:,None]*X,np.broadcast_to(Y,(n,k)),np.broadcast_to((u*L-L/2)[:,None],(n,k))],-1);uu=np.repeat(u,k);xx=np.tile(X,n);yy=np.tile(Y,n);c=mixc(np.tile(srgb('#1c0608'),(n*k,1)),srgb('#6a1210'),np.clip(.5+.5*noise(np.column_stack([xx*1.5,yy*0,uu*9]),1.,3,5),0,1)*.9)
    top=(yy<-.02);pl=np.clip(noise(np.column_stack([xx*2.,0*xx,uu*6]),1.6,6,4)*1.4,0,1);li=np.zeros((n*k,3));m=(np.abs(xx)>.93)*1.;c=mixc(c,GOLD*.8,m*.85);I_=np.arange(n*k).reshape(n,k);J=np.roll(I_,-1,1);s.add(P.reshape(-1,3),np.stack([I_[:-1],J[:-1],J[1:],I_[1:]],-1).reshape(-1,4),0,c,li)
    for e,i in((0,0),(1,n-1)):s.add(np.vstack([P[i],P[i].mean(0)]),np.array([[q,(q+1)%k,k] for q in range(k)]),0,srgb('#2a0808'))
    top_=lambda z:-.0535
    for z,h in((.565,.016),(-.62,.010)):s.tube(np.array([(-.075,-.050,z),(.075,-.050,z)]),h*.62,2,srgb('#0c0608'),k=10)
    for q in range(7):x=(q-3)*.0195;s.tube(np.array([(x,-.0625,.565),(x*.95,-.0590,0),(x*.86,-.0555,-.62)]),.0016,4,(0,0,0),srgb('#ffe2a0')*.9,k=6)
    for q,z in enumerate((.42,.365,.31,.235,.16,.08,0-.02,-.12,-.20,-.275,-.35,-.405,-.46)):s.gem((.083 if not .13<.5-z/L<.0 else .07,-.043,z),.0075 if q!=6 else .011,3,srgb('#fff0c8'),srgb('#ffd890')*.35,(1,.5,1))
    for q in(-1,1): # wings of a phoenix at the head, waves at the tail
        for j in range(5):a_=j*.23;s.strip(spl([V(q*.06,-.01,.60-.03*j),V(q*(.12+.02*j),-.01,.66-.03*j),V(q*(.19-.012*j),-.01,.80-.085*j)],24),spl([V(q*.05,-.01,.56-.03*j),V(q*(.12+.02*j),-.01,.615-.03*j),V(q*(.19-.012*j),-.01,.80-.085*j)],24),.006,1,GOLD,srgb('#ffb040')*.03)
        s.tube(spl([V(q*.055,0,-.64),V(q*.095,0,-.70),V(q*.07,0,-.76),V(q*.035,0,-.72),V(q*.06,0,-.69)],40),np.linspace(.011,.003,40),1,GOLD)
    s.gem((0,-.050,.61),.020,3,srgb('#ff80c0'),srgb('#ff70b8')*.5);W=[]
    for j in range(9):t=np.linspace(0,1,30);z0=.25-.09*j;s.tube(np.column_stack([-.075+.15*t,np.full(30,-.0515+0*t)+.004*np.abs(2*t-1)**3*6,z0+.018*np.sin(t*tau*1.5+j)]),.0013,1,GOLD,k=5)
    return s,mats(mat('lac',attr='col',rough=.18,coat=1.,emit='lit',power=6.)),None
# ---------------------------------------------------------------- 12 golden bell, mouth down
PROF=Sm((0,.0),(.02,.12),(.06,.205),(.14,.262),(.30,.292),(.60,.325),(.85,.372),(.97,.410),(1.,.405))
def bell_lines(s,m,c,e,k=1.):
    """bands, bosses and writing on the coat of the bell"""
    r=np.random.default_rng(8);rr=lambda z:PROF(z)[()] if np.ndim(z)==0 else PROF(z);pt=lambda a,z,o=.004:np.stack([np.cos(a)*(rr(z)+o),np.sin(a)*(rr(z)+o),-np.asarray(z)*1.0],-1)
    for z,w in((.13,.007),(.16,.004),(.46,.004),(.50,.008),(.54,.004),(.82,.007),(.85,.004),(.965,.013)):a=np.linspace(0,tau,120);s.tube(pt(a,np.full(120,z)),w*k,m,c,e,k=8)
    for q in range(8):
        a0=q*tau/8
        for da in(-.07,.07):z=np.linspace(.16,.82,24);s.tube(pt(np.full(24,a0+da),z),.0042*k,m,c,e,k=6)
        for i in range(3):
            for j in range(3):a=a0+tau/16+(i-1)*.165;z=.225+j*.082;p=pt(a,z,.0);d=V(cos(a),sin(a),0);s.gem(p+d*.006,.0165*k,m,c,e,(1,1,1))
        for j in range(5): # signs, strokes only
            z=.215+j*.118
            if .44<z<.56:continue
            for t in range(4):o=r.integers(0,3);aa=np.linspace(-.035,.035,6);s.tube(pt(a0+aa*(1 if o<2 else .1),z-.03+t*.020+(0 if o else .012)*np.linspace(-1,1,6)),.0026*k,m,c,e*1.0 if np.ndim(e) else e,k=5)
        t=np.linspace(0,1,50);a=a0+tau/16+(t-.5)*.52;s.tube(pt(a,.665+.050*np.sin(t*tau*1.5)*np.sin(t*pi)),.0050*k,m,c,e,k=6);s.tube(spl([pt(a0+tau/16-.05,.70),pt(a0+tau/16+.06,.735),pt(a0+tau/16+.12,.69),pt(a0+tau/16+.05,.665)],24),np.linspace(.006,.002,24)*k,m,c,e,k=6)
def bell():
    s=Sw();z=np.linspace(0,1,90);s.lathe(np.column_stack([-z,PROF(z)]),0,mixc(np.tile(srgb('#6a3c0c'),(90*90,1)),srgb('#c88424'),np.repeat(ss(.1,.95,z),90)),k=90);s.lathe(np.column_stack([-z[::-1],PROF(z[::-1])*.93]),0,srgb('#3a1c06'),srgb('#ff9820')*.06,k=90);s.lathe([(-1.,.405),(-1.004,.392),(-1.,.377)],1,GOLD,k=90);bell_lines(s,1,GOLD,srgb('#ffb030')*.02)
    for q in(-1,1):W=spl([V(q*.115,0,-.03),V(q*.150,0,.07),V(q*.095,0,.16),V(0,0,.185)],40);s.tube(W,np.linspace(.030,.020,40),1,GOLD,k=14);[s.cry(W[i],W[i]-V(0,0,.05)+V(0,0,.0),.045,.012,1,GOLD,0,4) for i in range(6,36,5)];s.cry(V(q*.115,-.02,.0),V(q*.5,-.5,.25),.07,.012,1,GOLD);s.gem((q*.128,-.030,.03),.008,3,srgb('#ff5020'),srgb('#ff5020')*.8)
    s.gem((0,0,.20),.032,3,srgb('#ff7030'),srgb('#ff6020')*.35,(1,1,1));s.tube([(0,0,-.1),(0,0,-.93)],.012,1,GOLD);s.gem((0,0,-.98),.05,1,GOLD,0,(1,1,1));return s,mats(mat('bronze',attr='col',rough=.28,metal=1.,emit='lit',power=6.)),(-1.02,srgb('#d02818'),GOLD)
# ---------------------------------------------------------------- 13 judge's brush, hair down at +z
def brush():
    s=Sw();r=np.random.default_rng(2);z=np.linspace(0,1,40);c=mixc(np.tile(srgb('#20302c'),(40,1)),srgb('#3e6a58'),np.clip(.5+.8*noise(np.column_stack([0*z,0*z,z*5]),1.,3),0,1));s.lathe(np.column_stack([-.06-z*.92,np.interp(z,[0,.12,.5,.95,1],[.030,.024,.021,.024,.026])]),0,np.repeat(c,28,0))
    for q in(.10,.13,.55,.58,.93):zz=-.06-q*.92;s.lathe([(zz+.010,.024),(zz+.006,.031),(zz-.006,.031),(zz-.010,.024)],1,GOLD)
    for q in range(3):t=np.linspace(0,1,120);a=q*tau/3+t*tau*2.2;s.tube(np.column_stack([np.cos(a)*.0235,np.sin(a)*.0235,-.20-t*.34]),.0032,1,GOLD,k=6)
    s.lathe([(-.98,.026),(-1.0,.036),(-1.03,.034),(-1.06,.020),(-1.075,.0)],1,GOLD);t=np.linspace(0,tau,40);s.tube(np.column_stack([np.sin(t)*.030,0*t,-1.10-np.cos(t)*.030]),.004,2,srgb('#c02020'),k=6)
    s.lathe([(-.085,.031),(-.07,.040),(-.03,.046),(.0,.050),(.022,.052),(.030,.046)],1,GOLD,k=40);s.gem((0,-.047,-.025),.012,3,srgb('#ff4030'),srgb('#ff3020')*.5)
    for k in range(700):
        a=r.uniform(0,tau);q=r.random()**.5;t=np.linspace(0,1,10);l=.36*(1-.18*q*r.random());w=Sm((0,.044),(.25,.068),(.5,.062),(.8,.026),(1,.001))(t)*q;s.tube(np.column_stack([np.cos(a)*w+.03*t**2.2,np.sin(a)*w,.02+l*t]),np.linspace(.0030,.0006,10),2,mixc(np.tile(srgb('#d8d0c0'),(10,1)),srgb('#08080c'),ss(.12+.1*r.random(),.42,t)),k=4)
    return s,mats(mat('jade',attr='col',rough=.15,coat=1.,emit='lit',power=6.)),None
# ---------------------------------------------------------------- 14 sickle and chain
def sickle():
    s=Sw();rd=srgb('#ff2030')
    n=260;u=np.linspace(0,1,n);W=spl([V(-.035,0,.02),V(-.02,0,.14),V(.09,0,.27),V(.26,0,.29),V(.42,0,.19),V(.50,0,.02)],n);T=np.gradient(W,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];N=np.column_stack([T[:,2],0*u,-T[:,0]]);w=Sm((0,.055),(.2,.070),(.5,.075),(.8,.045),(1,.0005))(u);A=W-N*(w*.45)[:,None]-N*(.022*np.maximum(0,1-((u*7)%1)*1.5)*ss(.1,.2,u)*(1-ss(.8,.9,u)))[:,None];B=W+N*w[:,None]*.9;K=27;v=np.linspace(0,1,K)
    for sg in(-1,1):
        X=A[:,None]*(1-v)[None,:,None]+B[:,None]*v[None,:,None];h=.011*np.minimum(1,(1-v)/.6)*np.minimum(1,v/.12+.2);X=X+V(0,sg,0)*(h[None]*np.clip(w/.07,.1,1)[:,None])[...,None];uu=np.repeat(u,K);vv=np.tile(v,n);g=np.exp(-((vv-.36-.10*np.sin(uu*46))/.045)**2)*ss(.05,.12,uu)*(1-ss(.8,.92,uu));c=mixc(mixc(np.tile(srgb('#120a10'),(n*K,1)),srgb('#c8ccd8'),ss(.52,.72,vv)),rd,g);I_=np.arange(n*K).reshape(n,K);s.add(X.reshape(-1,3),np.stack([I_[:-1,:-1],I_[:-1,1:],I_[1:,1:],I_[1:,:-1]],-1).reshape(-1,4),0,c,np.outer(g*.9+ss(.96,1,vv)*.12,rd))
    s.lathe([(.075,.012),(.06,.026),(.02,.034),(-.03,.030),(-.05,.020)],1,srgb('#8a8c98'),flat=.8)
    for q in(-1,1):s.cry(V(q*.02,0,.0),V(q*1,0,-.35),.085,.012,1,srgb('#8a8c98'));s.gem((0,q*.026,.015),.015,3,rd,rd*.8)
    s.cry(V(-.03,0,.09),V(-1,0,.55),.13,.018,0,srgb('#c8ccd8'),rd*.05);grip(s,.40,.0150,srgb('#0c080c'),srgb('#8a1020'),srgb('#9a9ca8'),z=-.055,turns=13);s.lathe([(-.47,.013),(-.48,.024),(-.51,.026),(-.54,.012),(-.55,0)],1,srgb('#8a8c98'));t=np.linspace(0,tau,40);s.tube(np.column_stack([np.sin(t)*.030,0*t,-.575-np.cos(t)*.030]),.0075,1,srgb('#9a9ca8'),k=8);return s,mats(mat('sk',attr='col',rough=.22,metal=.9,emit='lit',power=6.)),None
def link():
    s=Sw();t=np.linspace(0,tau,41);s.tube(np.column_stack([np.sin(t)*.026,0*t,np.sign(np.cos(t))*np.abs(np.cos(t))**.8*.052]),.0092,1,srgb('#8a8c9a'),srgb('#ff1828')*.010,k=8);return s,mats(mat('lk',srgb('#888888'))),None
KIND2=dict(umb=umb,fan=fan,ringw=ringw,spear=spear,qin=qin,bell=bell,brush=brush,sickle=sickle)
LOOK2=dict(umb=('#1a0a20','#ff3050','#ffd0c0'),fan=('#0a1230','#18c8b8','#ffdc90'),ringw=('#0c1024','#7898ff','#e8f0ff'),spear=('#140c22','#b080ff','#ffe890'),qin=('#241026','#ff90c8','#ffe0a8'),bell=('#061418','#ffb030','#ffe8b0'),brush=('#d8d0c0','#40605a','#fff8e8'),sickle=('#140408','#ff2030','#ffc0b0'))
def put(o,at,rot=(0,0,0),k=1.):q=bpy.data.objects.new('i',o.data);q.location=at;q.rotation_euler=[math.radians(a) for a in rot];q.scale=(k,k,k);scene().collection.objects.link(q);return q
def hang(t,at,k=1.,**kw):
    kn,X=tassel((0,0,0),t[1],t[2],**kw);X=X*k+V(*at);hair('tassel',X,.0012*k,np.clip(t[1]*1.2,0,1)[None].repeat(len(X),0),hairmat('silkh',.35,.5));tubes('cord',np.array([V(*at)+V(0,0,.01),V(*at)-V(0,0,.07*k)]),.0030*k,mat('cord',t[2],rough=.4),8)
def portrait2(k,q=1.):
    s=fresh(90,int(300*q),int(1240*q));bg,c,w=[srgb(z) for z in LOOK2[k]];sk,m,t=KIND2[k]();o=sk.data(k,m);o.hide_render=True
    # the strip is 1 wide and 4.13 high
    if k=='umb':put(o,(0,0,.80),(58,-10,0),.86);b,m2,_=umb(.5);o2=b.data('shut',m2);o2.hide_render=True;put(o2,(-.02,0,-.35),(0,7,0),1.25)
    if k=='fan':put(o,(0,0,.62),(0,0,8),.78);put(o,(0,.1,-.55),(0,-8,-10),.78);put(o,(0,.2,-1.66),(0,8,10),.78)
    if k=='ringw':put(o,(0,0,1.12),(0,12,14),.90);put(o,(0,.1,.0),(0,-30,-38),.90);put(o,(0,0,-1.12),(0,60,10),.90)
    if k=='spear':put(o,(.20,0,1.18),(0,6,-14),1.62)
    if k=='qin':put(o,(0,0,-.05),(0,5,-22),2.05)
    if k=='bell':put(o,(0,0,.92),(-10,0,20),1.05);hang(t,(0,-.18,-.19),1.6);[put(o,(x_,.0,z_),(-8,a_,30),.40) for x_,z_,a_ in((-.24,-.98,8),(.24,-1.30,-8))]
    if k=='brush':put(o,(-.02,0,.62),(0,176,20),1.75)
    if k=='sickle':
        put(o,(-.30,0,.75),(0,2,-14),1.42);lk=link();l_=lk[0].data('lk',mats(mat('lk',srgb('#888888'))));l_.hide_render=True;W=spl([V(-.29,0,-.18),V(-.20,.05,-.55),V(.24,0,-.80),V(.10,-.05,-1.20),V(-.26,0,-1.35),V(-.10,.05,-1.75),V(.2,0,-2.2)],400);T=np.gradient(W,axis=0)
        L_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(W,axis=0),axis=1))]
        for j,d in enumerate(np.arange(0,L_[-1],.098)):i=np.searchsorted(L_,d);D_=M.Vector(T[i]/np.linalg.norm(T[i])).to_track_quat('Z','Y');q_=bpy.data.objects.new('i',l_.data);q_.matrix_world=M.Matrix.Translation(W[i])@D_.to_matrix().to_4x4()@M.Matrix.Rotation(j%2*pi/2+.4,4,'Z')@M.Matrix.Scale(1.3,4);scene().collection.objects.link(q_)
    if k in('umb','fan') and k=='fan':[hang(t,(x_,-.02,z_),.8) for x_,z_ in((0,.59),(.0,-.58),(0,-1.69))]
    b=mesh('bg',np.array([(-3,2.2,-4),(3,2.2,-4),(3,2.2,4),(-3,2.2,4)],float),[[0,1,2,3]],glowmat('bg',bg*(.35 if k!='brush' else 1.),1.));sky(bg*.6+c*.30,bg*.5+c*.05,bg*.2,1.)
    area((-1.8,-3.2,2.6),(0,0,.3),2.0,190,(1,1,1));area((2.6,-2.2,.3),(0,0,0),1.2,190,w);area((-2.2,1.6,1.4),(0,0,0),1.2,420,c);area((2.,1.5,-.8),(0,0,0),1.2,300,c);area((0,-4,-2),(0,0,-.8),1.5,90,(1,1,1))
    r=np.random.default_rng(1)
    if k!='brush':sparks(34,(-.5,-.3,-2),(.5,.8,2),c,8.,r,(.003,.009))
    camera((0,0,0),(0,-14,.6),2*math.degrees(math.atan(2.07/14)));shot('/tmp/sw_%s_raw.png'%k);grade('/tmp/sw_%s_raw.png'%k,'/tmp/sw_%s.png'%k,.35,.70,vig=.2)
if __name__=='__main__':
    for k in (sys.argv[2].split(',') if len(sys.argv)>2 else KIND2):portrait2(k,Q);print('done',k,flush=True)
