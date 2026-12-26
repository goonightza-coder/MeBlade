from horse_game import *
b=horsebase('Stag',{'Neck1':('X',-.10),'Neck2':('X',-.02),'Head':('X',.18)});B_=b['bones'];sol=Solids();b['ahead']=f=head_dir(b);P,R=b['P'],b['R'];split_legs(b,B_);rm=R[b['T']].mean(1);rx=np.abs(rm[:,0]);ant=(rm[:,2]>3.98)&~((rx<.17))|((rm[:,2]>3.93)&(rx>.36));T=b['T'][~ant]
hd_=lambda r:ss(-2.05,-2.3,r[:,1])*ss(3.2,3.45,r[:,2]);k_=.62;IV=srgb('#f1e9d8')*k_;JD=srgb('#0c6e54');JL=srgb('#35b98e');GO=srgb('#e8a838');DK=srgb('#0a2a26');r=np.random.default_rng(3)
def jade(r):y,z=r[:,1],r[:,2];q=noise(r,1.1,2)*.16;return np.clip(ss(1.25,2.2,z+q)*(1-hd_(r))*(1-ss(-1.55,-1.85,y+q)*.45),0,1)
def col(r,n):x,y,z=np.abs(r[:,0]),r[:,1],r[:,2];c=mixc(np.tile(IV,(len(r),1)),JD*.6,jade(r));c=mixc(c,GO*.7,(1-ss(.20,.8,z))*.85);h=hd_(r);c=mixc(c,JD*.9,h*ss(.12,.02,x)*ss(3.55,3.7,z)*.95);c=mixc(c,srgb('#26332f'),h*ss(-2.84,-2.98,y));c=mixc(c,srgb('#06231c'),h*np.clip(1.6*np.exp(-((y+2.42)/.17)**2-((z-3.80)/.095)**2),0,1)*(x>.12));return c
def flow(r,n):
    y,z=r[:,1],r[:,2];l=(1-ss(1.3,1.9,z))[:,None];d=np.tile(V(0,1,-.35),(len(r),1))*(1-l)+V(0,.12,-1)*l;nk=(ss(-1.1,-1.45,y)*ss(2.5,2.8,z)*(1-hd_(r)))[:,None];d=d*(1-nk)+V(0,.6,-.75)*nk;h=hd_(r)[:,None];return d*(1-h)+V(0,.8,.5)*h+noise(r,1.6,3)[:,None]*V(.10,.05,.10)
sk=Skin([dict(R=R,P=P,T=T,w=b['w'])],size=3072);ao=lambda q:np.clip(.74+.34*q['n'][:,2],.42,1.08)
sk.base(lambda a,n,p,m:col(a,n)*np.clip(.70+.34*m[:,2],.4,1.05)[:,None],0);sk.hairs(0,170000,lambda r:.10+.05*(1-ss(.2,.8,r[:,2])),flow,col,ao=ao,contrast=(.72,1.14),long=1.,weight=lambda r:np.clip(1.2-jade(r)*1.3,.02,1))
sk.scales(0,16000,lambda r:(.085+.050*ss(1.9,2.5,r[:,2])*(1-hd_(r)))*(.55+.45*ss(.2,.7,jade(r))),flow,lambda r,n:mixc(mixc(mixc(np.tile(IV,(len(r),1)),JD,ss(.20,.65,jade(r))),JL,np.clip(noise(r,1.3,4)*.5+.30,0,1)),GO,(np.random.default_rng(1).random(len(r))<.11)*.95),weight=lambda r:np.clip((jade(r)-.16)*1.6,0,1)**1.3,seed=3,gap=.60,ao=ao);sk.save(OUT+'qilin.png',out=2048)
at,feet=horseat(B_,.86);t0=B_['Tail2'][0];at.update({'t2':t0+V(0,.10,.06),'t3':t0+V(0,.35,.45),'t4':t0+V(0,.75,.85),'t5':t0+V(0,1.3,1.0)});H=B_['Head'][0];a_=V(1,0,0);u_=np.cross(a_,f);u_=u_ if u_[2]>0 else -u_
for q in(-1,1):
    i=np.argmin(np.linalg.norm(R-V(.205*q,-2.44,3.80),axis=1));N=normals(P,b['T']);n=N[i]*.8+f*.35;n/=np.linalg.norm(n);sol_eye(sol,P[i]-N[i]*.02,n,f,.078,srgb('#ff9a1c'),'head',tilt=.25,off=.25,lid=.0,power=.8)
def branch(W,r0,r1,k=7):n=len(W);u=np.linspace(0,1,n);sol.tube(W,r0+(r1-r0)*u,grad(u,(0,srgb('#8a5a1c')),(.35,srgb('#b89450')*.8),(1,srgb('#2ed6a0'))),'head',k=k,rough=.2,glow=ss(.25,1.,u)*.75)
for q in(-1,1):
    o=H+u_*.30+a_*q*.12-f*.06;e=lambda x,y,z:o+a_*q*x+V(0,y,z);M_=spl([o-u_*.05,e(.22,.12,.24),e(.50,.34,.62),e(.62,.42,1.10),e(.52,.30,1.62)],16);branch(M_,.070,.010,8)
    for i,(x,y,z,l) in((3,(.05,-.55,.55,.55)),(6,(.75,.05,.55,.50)),(9,(-.35,-.35,.9,.52)),(12,(.75,.25,.75,.40))):p=M_[i];d=a_*q*x+V(0,y,z);branch(spl([p,p+d*l*.45,p+d*l+V(0,0,.10)],7),.042-.0015*i,.006,6)
L=[];t=np.linspace(0,1,8);cc=lambda t:grad(t,(0,srgb('#6b4210')),(.3,srgb('#d09430')*.85),(.65,srgb('#f0d48c')*.75),(1,srgb('#2fa07c')))[None];gl=lambda t:(ss(.6,1.,t)*.75)[None]
c=spl([B_['Torso3'][0]+V(0,-.05,.40),B_['Neck1'][0]+V(0,.12,.36),B_['Neck2'][0]+V(0,.20,.30),B_['Neck3'][0]+V(0,.22,.24),H+V(0,.16,.24)],60);G=[]
for k in range(170):
    p=c[int(r.random()*59)];m=np.where((np.linalg.norm(P-p,axis=1)<.5)&(np.abs(P[:,0])<.10))[0]
    if len(m):m=m[np.argsort(-(P[m]@V(0,.7,.7)))[:5]];p=P[m].mean(0)
    l=r.uniform(.8,1.5);x=r.normal()*.35;G.append(spl([p-V(0,.05,.05),p+V(x*.15,.12,.18)*l,p+V(x*.45,.48,.30)*l,p+V(x*.7,.95,.16+r.uniform(-.1,.15))*l,p+V(x*.7,1.30,-.02+r.uniform(-.12,.2))*l],8))
X=np.array(G);L.append(strips(X,np.tile(V(0,-.3,1),(len(X),1))+r.normal(size=(len(X),3))*.5,r.uniform(.16,.27,len(X)),(4,8),cc(t),near_w(sk,X[:,0],0),wave=2.,glow=gl(t),twist=.9))
G=[]
for k in range(44):q=r.choice([-1,1]);p=H-f*.05+a_*q*.17-u_*r.uniform(-.05,.18);l=r.uniform(.45,.8);G.append(spl([p,p+a_*q*.14*l-f*.15*l,p+a_*q*.24*l-f*.55*l+V(0,0,-.05),p+a_*q*.20*l-f*.95*l+V(0,0,-.10)],8))
X=np.array(G);L.append(strips(X,np.tile(u_,(len(X),1)),r.uniform(.13,.20,len(X)),(4,8),cc(t),W1(len(X),'head'),wave=1.2,glow=gl(t),twist=.9))
jaw=H+f*.55-u_*.12;G=[]
for k in range(26):l=r.uniform(.5,.9);G.append(spl([jaw+r.normal(size=3)*V(.03,.05,.01),jaw+V(0,.02,-.16)*l,jaw+V(r.normal()*.05,.18,-.42)*l,jaw+V(r.normal()*.08,.45,-.62)*l],8))
X=np.array(G);L.append(strips(X,np.tile(V(1,0,0),(len(X),1)),r.uniform(.08,.14,len(X)),(4,8),cc(t),W1(len(X),'head'),wave=1.3,glow=gl(t),twist=1.4))
for q in(-1,1):o=H+f*.70+a_*q*.09+u_*.02;w=np.linspace(0,1,16);sol.tube(spl([o,o+a_*q*.25+f*.12+u_*.06,o+a_*q*.55-f*.15+u_*.22,o+a_*q*.72-f*.65+u_*.02,o+a_*q*.80-f*1.2+u_*.26],16),np.linspace(.020,.004,16),srgb('#f0b850'),'head',k=5,rough=.25,metal=.8)
G=[]
for k in range(90):l=1.8*r.uniform(.6,1.1);x=r.normal()*.25;G.append(spl([t0+r.normal(size=3)*.03-V(0,.08,.02),t0+V(x*.1,.18,.26)*l,t0+V(x*.4,.48,.52)*l,t0+V(x*.8,.88,.56+r.uniform(-.1,.1))*l,t0+V(x*1.1,1.2,.38+r.uniform(-.2,.2))*l],9))
X=np.array(G);t9=np.linspace(0,1,9);L.append(strips(X,np.tile(V(.4,0,1),(len(X),1)),r.uniform(.17,.28,len(X)),(4,8),cc(t9),chain_w(X,['t1','t2','t3','t4','t5'],at),wave=2.,glow=gl(t9),twist=1.2))
G=[];bw=[]
for k,bn in(('FFB.L','hlc'),('FFB.R','hrc'),('FF.L','flc'),('FF.R','frc')):
    p0=B_[k][0]+V(0,0,.12)
    for j in range(20):a=r.uniform(0,tau);p=p0+V(cos(a)*.13,sin(a)*.13,r.uniform(-.03,.14));l=r.uniform(.35,.8);G.append(spl([p,p+V(cos(a)*.06,.12,.12)*l,p+V(cos(a)*.10,.45,.26)*l,p+V(cos(a)*.12,.85,.28+r.uniform(-.1,.2))*l],8));bw.append(W1(1,bn)[0])
X=np.array(G);L.append(strips(X,np.tile(V(1,0,.4),(len(X),1)),r.uniform(.11,.18,len(X)),(4,8),cc(t),np.array(bw),wave=1.6,glow=gl(t),twist=1.5))
write('qilin',.455,sk,L,sol,at,{'feet':feet,'saddle':V(0,0,3.16),'tip':[0,-.05,-.4]},kind='horse')
