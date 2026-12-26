from stage import *
sys.path.insert(0,'/home/claude/pet/tools/art/arms')
from flesh import Flesh
def rotm(yaw=0,pitch=0,roll=0):
    a,b,c=yaw,pitch,roll;Z=np.array([[cos(a),-sin(a),0],[sin(a),cos(a),0],[0,0,1]]);X=np.array([[1,0,0],[0,cos(b),-sin(b)],[0,sin(b),cos(b)]]);Y=np.array([[cos(c),0,sin(c)],[0,1,0],[-sin(c),0,cos(c)]]);return Z@X@Y
def solid(f,lo,hi,h,at,Rm,s):
    P,T=f.skin(lo,hi,h);return dict(R=P,P=P@(Rm*s).T+at,T=T,K=np.zeros(len(T),int),mats=['skin'])
def place(P,at,Rm,s):return np.asarray(P,float)@(Rm*s).T+at
def catface():
    f=Flesh(.06);f.add((0,.03,.04),(0,.12,.03),.262,.255,(1.10,1,.95)).add((0,-.08,.115),(0,-.15,.105),.165,.145,(1.10,1,.88)).add((.175,-.02,-.07),(.155,-.13,-.10),.150,.118).add((0,-.12,.100),(0,-.515,-.005),.098,.080,(1.12,1,.85),k=.05).add((0,-.18,-.05),(0,-.46,-.070),.155,.118,(1.12,1,.92)).add((.070,-.475,-.090),(.088,-.39,-.100),.088,.092,k=.03).add((0,-.18,-.17),(0,-.425,-.205),.125,.082,(1.05,1,.9),k=.045).add((.105,-.215,.118),(.190,-.150,.100),.048,.046,k=.045).add((.128,-.282,.040),(.142,-.325,.036),.040,.042,cut=True,k=.030);return f
def cat_head(at,Rm,s,paint,iris,ruff=.16,n=90000,hm=None,seed=11,earc='#1a1624',nosec='#8a4a50',power=2.2,wink=.0):
    """head of a great cat, looking to -y in its own space. paint(R,N)->colours of the fur"""
    f=catface();h=solid(f,(-.45,-.62,-.36),(.45,.45,.40),.012,at,Rm,s);h['ahead']=Rm@V(0,-1,0);mesh('hskin',h['P'],h['T'],mat('hs',attr='col',rough=.8),col=paint(h['R'],None)*.45)
    dead=lambda r:(np.minimum(np.linalg.norm(r-V(.130,-.275,.040),axis=1),np.linalg.norm(r-V(-.130,-.275,.040),axis=1))>.036)*(np.linalg.norm((r-V(0,-.595,-.020))*V(.8,1,1.2),axis=1)>.040)
    def flow(r,nn):
        x,y,z=r.T;d=np.column_stack([np.sign(x)*(.25+.9*np.abs(x)/.3)*(np.abs(x)>.02),np.full(len(r),1.),(z-.02)*1.5]);d=d+ss(-.30,-.42,y)[:,None]*np.column_stack([np.sign(x)*.7,0*x,-.35*(z<.0)]);d=d+(1-ss(-.16,-.08,z))[:,None]*V(0,.2,-.7);return d+noise(r,5,3)[:,None]*V(.12,.05,.08)
    def ln(r):x,y,z=r.T;return s*(.020+.030*ss(-.36,-.1,y)+ruff*ss(-.10,.08,y)*ss(.10,.22,np.abs(x))*(1-ss(.10,.22,z))+.10*ruff/.16*(1-ss(-.20,-.12,z))*ss(-.34,-.15,y))
    hm=hm or hairmat('hf',.32,.5);fur('hcoat',h,int(n*K),ln,flow,paint,hm,lift=.22,rad=.0021*s*RK,seed=seed,weight=lambda r:dead(r)*(1+1.2*(r[:,1]<-.1)),clump=.28,curl=.07,pts=5,tip=lambda r:np.clip(paint(r,None)*1.15,0,1))
    # eyes
    for q in(-1,1):
        c=V(.130*q,-.262,.040);nn=V(.42*q,-1,.10);nn/=np.linalg.norm(nn);a=np.cross(V(0,0,1),nn);a/=np.linalg.norm(a);u=np.cross(nn,a);t=np.linspace(0,tau,49)[:-1]
        U,W=np.meshgrid(np.linspace(0,pi,16),np.linspace(0,tau,25));S=np.stack([np.sin(U)*np.cos(W),np.sin(U)*np.sin(W),np.cos(U)],-1).reshape(-1,3)*.041+c;ix=np.arange(25*16).reshape(25,16);mesh('ball',place(S,at,Rm,s),np.stack([ix[:-1,:-1],ix[:-1,1:],ix[1:,1:],ix[1:,:-1]],-1).reshape(-1,4),mat('ball',(.01,.01,.018),rough=.03,coat=1.))
        def dome(name,r0,m,sx=1.,o=.0505):
            rr=np.array([0,.35,.7,1.])*r0;Z=[c+nn*o]
            for k in rr[1:]:Z+=[c+nn*np.sqrt(max(o*o-(k*1.0)**2,0))+a*cos(w)*k*sx+u*sin(w)*k for w in t]
            m_=len(t);F=[[0,1+k,1+(k+1)%m_,0] for k in range(m_)]+[[1+j*m_+k,1+j*m_+(k+1)%m_,1+(j+1)*m_+(k+1)%m_,1+(j+1)*m_+k] for j in range(2) for k in range(m_)];mesh(name,place(np.array(Z),at,Rm,s),np.array(F),m)
        dome('rim',.031,glowmat('r',np.asarray(iris)*.16,power),o=.0414);dome('iris',.026,glowmat('i',iris,power),o=.0418);dome('pup',.0105,mat('p',(.001,.001,.002),rough=.04),.8,o=.0423)
        # lids: dark rims that slant towards the nose
        x=np.linspace(-1,1,17);tl=lambda k:np.array([c+nn*(.0435-.010*v*v)+a*v*.050+u*(k*(1-v*v)*.024+v*q*.013+(.004 if k>0 else -.002)) for v in x]);up=tl(.62);dn=tl(-1.);lm=mat('lid',(.006,.005,.010),rough=.5);tubes('lid',place(up,at,Rm,s),np.interp(x,[-1,0,1],[.004,.0075,.004])*s,lm,8);tubes('lid2',place(dn,at,Rm,s),np.interp(x,[-1,0,1],[.004,.005,.004])*s,lm,8)
        br=np.array([c+nn*.030+a*v*.054+u*(.040-.010*v*v+v*q*.014) for v in x]);mesh('lidskin',place(np.vstack([up,br]),at,Rm,s),np.array([[k,k+1,17+k+1,17+k] for k in range(16)]),lm)
        L=np.array([c+nn*.036+a*(-q)*.046-u*.012,V(.090*q,-.345,-.002),V(.082*q,-.375,-.016)]);tubes('tear',place(spl(L,8),at,Rm,s),np.linspace(.006,.0015,8)*s,mat('lid',(.006,.005,.010),rough=.5),6)
        # ear: a cup
        e=V(.200*q,.05,.185);U=np.linspace(-1,1,13);Z=[];F=[]
        for j,v in enumerate(np.linspace(0,1,9)):
            w=.100*np.sqrt(max(1-(v*.98)**2.6,0))+.004
            for m_ in U:Z.append(e+V(.055*q*v,.02*v,.125*v)+V(1,0,-.42*q)*m_*w+V(0,1,0)*(.045*(1-m_*m_)*(1-v*.5)))
        ix=np.arange(9*13).reshape(9,13);F=np.stack([ix[:-1,:-1],ix[:-1,1:],ix[1:,1:],ix[1:,:-1]],-1).reshape(-1,4);Z=np.array(Z);ed=dict(R=Z,P=place(Z,at,Rm,s),T=np.vstack([F[:,[0,1,2]],F[:,[0,2,3]]]),K=np.zeros(2*len(F),int),mats=['e']);mesh('ear',ed['P'],ed['T'],mat('ear',srgb('#5a4048'),rough=.7))
        nE=normals(ed['P'],ed['T']);fw=(nE@(Rm@V(0,-1,0))).mean()
        for side,cc,ll in((1,srgb(earc),.030),(-1,srgb('#cfcad6')*.6,.045)):
            e2=dict(ed);e2['T']=ed['T'] if (fw<0)==(side==1) else ed['T'][:,::-1];ca=lambda r,nn_,cc=cc,side=side:np.tile(cc,(len(r),1)) if side<0 else mixc(np.tile(cc,(len(r),1)),paint(r*0+V(.1,0,.28),None),ss(.16,.05,r[:,2]-e[2]+0)*.8)
            fur('earfur',e2,int(5000*K),lambda r,ll=ll,side=side:np.full(len(r),ll*s)*(1 if side>0 else (.25+.75*ss(.06,.0,r[:,2]-e[2]))),lambda r,nn_:np.tile(V(.1*q,-.05,1),(len(r),1)) if True else 0,ca,hm,lift=.25,rad=.0020*s*RK,seed=20+q,pts=5,clump=.2)
    # nose and mouth
    g=Flesh(.018);g.add((0,-.578,.000),(.046,-.566,.010),.030,.021).add((0,-.582,-.012),(0,-.586,-.044),.030,.014).add((.036,-.604,-.012),(.048,-.580,-.012),.0115,.009,cut=True,k=.012);p,t=g.skin((-.10,-.64,-.09),(.10,-.50,.06),.0040);mesh('nose',place(p,at,Rm,s),t,mat('nose',srgb(nosec),rough=.28,bump=(260/s,.25,.004)))
    dk=mat('mouth',(.008,.005,.008),rough=.4);sur=lambda Q:f.hit(np.asarray(Q)+V(0,-.35,0),V(0,1,0))
    m0=[V(0,-.52,-.050),V(0,-.52,-.075),V(0,-.52,-.125)];tubes('ph',place(sur(spl(m0,8))+V(0,-.001,0),at,Rm,s),.0045*s,dk,6)
    for q in(-1,1):L=sur(spl([V(0,-.52,-.125),V(.040*q,-.52,-.152),V(.095*q,-.5,-.168),V(.150*q,-.45,-.152),V(.180*q,-.4,-.120)],18));tubes('lip',place(L+V(0,-.001,0),at,Rm,s),np.interp(np.linspace(0,1,18),[0,.6,1],[.006,.007,.002])*s,dk,6)
    r=np.random.default_rng(seed);X=[]
    for q in(-1,1):
        for k in range(13):j=k%4;o=f.hit(V((.055+.020*(k//4)+.0*j)*q,-.75,-.045-.022*j),V(0,1,0))[0];l=r.uniform(.20,.34);X.append(place(bez(o,o+V(.45*q,-.15,.03-.05*j)*l,o+V(.95*q,.18,-.10-.14*j+r.uniform(-.05,.1))*l,n=12),at,Rm,s))
    hair('whisk',np.stack(X),np.linspace(.0020,.0003,12)*s,np.tile((.95,.95,.98),(len(X),1)),hairmat('w',.15,.3));return h
def tiger_paint(W,D,G):
    def f(r,n):
        x,y,z=np.abs(r[:,0]),r[:,1],r[:,2];q=noise(r,4,6);c=np.tile(G,(len(r),1));wh=np.clip(ss(-.02,-.09,z+.02*q)+ss(-.30,-.42,y)*(x>.060)+np.exp(-((x-.135)/.07)**2-((z-.112)/.026)**2)*(y<-.08)+np.exp(-((x-.13)/.06)**2-((z+.035)/.03)**2)*(y<-.1),0,1);c=mixc(c,W,wh)
        band=lambda u,w:ss(1-w-.10,1-w+.10,np.abs((u%1)-.5)*2)
        fo=band((z*1.0+x*.42+.012*q)*13.5+.3,.42)*ss(.115,.15,z+x*.15)*(1-ss(.19,.235,x+.02*q))*(y<.02);mid=np.exp(-(x/.010)**2)*ss(.17,.21,z)*(y<.02)*(1-ss(.27,.30,z))
        ck=band((x*.75-z*.55+y*1.25+.02*q)*8.2,.46)*ss(.165,.215,x-.35*(y+.25)*(y<-.25)+.01*q)*ss(-.33,-.25,y)*(z<.16);jw=band((y*1.1-z*.2+.02*q)*8.,.40)*(z<-.12)*ss(.09,.14,x)*(y>-.30);bk=band((y*1.0+.05*q)*8,.45)*ss(.02,.08,y)
        c=mixc(c,D,np.clip(np.maximum.reduce([fo,mid,ck,jw,bk*(z>.1)]),0,1));c=mixc(c,D,np.exp(-((np.hypot((x-.132)/1.25,z-.040)-.046)/.010)**2)*(y<-.12)*.95);c=mixc(c,D*2,ss(-.44,-.48,y)*.35*(np.abs(((z*40)%1)-.5)<.16)*(x>.06)*(x<.16)*(z<-.03));return np.clip(c,.003,1)
    return f
