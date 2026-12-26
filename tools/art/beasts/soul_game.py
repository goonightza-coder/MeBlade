from horse_game import *
b=horsebase('Horse',{'Neck1':('X',.10),'Neck2':('X',.05),'Head':('X',.10)});B_=b['bones'];sol=Solids();b['ahead']=f=head_dir(b)
hair_=ids(b,'Hair');ey=ids(b,'Eye_White','Eye_Black');hoof=ids(b,'Hooves');sel=~(hair_|ey);split_legs(b,B_)
D=srgb('#1a1a28');GR=srgb('#2cf0a0');r=np.random.default_rng(4);sd=r.uniform((0,-3.6,0),(.8,2.3,4.9),(420,3));Kt=cKDTree(sd)
def crack(R,sh=.016):
    q=np.column_stack([np.abs(R[:,0]),R[:,1:]])+.05*np.stack([noise(R,3,1),noise(R,3,4),noise(R,3,7)],1);d,_=Kt.query(q,k=2);w=np.clip(np.clip(noise(R,.9,8)*1.3+.05,0,1)*(1-hh(R))+1.3*np.exp(-((R[:,1]+2.80)/.22)**2-((R[:,2]-4.10)/.2)**2),0,1);e=d[:,1]-d[:,0];return (1-ss(.0,sh,e))*w,np.exp(-(e/.05)**2)*w
sk=Skin([dict(R=b['R'],P=b['P'],T=b['T'][sel&~hoof],w=b['w']),dict(R=b['R'],P=b['P'],T=b['T'][hoof],w=b['w'])])
def col(R,NR,P,NP):
    c0,h=crack(R);a=np.clip(.72+.45*NP[:,2],.4,1.25)*(1+.18*noise(R,2.2,3));c=D*a[:,None]+h[:,None]*GR*.10;c=c+(np.clip(NP[:,2],0,1)**3)[:,None]*srgb('#3c4c66')*.5;return np.clip(c*(1-c0[:,None])+GR*c0[:,None],0,1)
sk.base(col,0,lambda R,NR,P,NP:crack(R)[0]);sk.base(lambda R,NR,P,NP:mixc(np.tile(srgb('#15121a'),(len(R),1)),GR,ss(.30,.42,P[:,2])*.6),1,lambda R,NR,P,NP:ss(.28,.42,P[:,2])*.6);sk.save(OUT+'horse.png',alpha=True)
at,feet=horseat(B_,1.);G=manes(b,150,.95,1.8,None,None,n=190,lift=.85,wave=.1,spread=.07,tail=1.9,tlift=.8);t=np.linspace(0,1,8);M0,M1,M2=srgb('#04120c'),srgb('#0c6a45'),srgb('#35d895');C=grad(t,(0,M0),(.5,M1),(1,M2))[None];gl=ss(.35,1.,t)[None]*.8;L=[]
X=resample(G['mane'],8);X=X[X[:,0,1]>-9];L.append(strips(X,np.tile(V(0,-.3,1),(len(X),1))+np.random.default_rng(1).normal(size=(len(X),3))*.5,np.random.default_rng(2).uniform(.17,.29,len(X)),(4,8),C,near_w(sk,X[:,0],0),wave=2.2,glow=gl,twist=.9))
X=resample(soft(G['tail'],14),9);L.append(strips(X,np.tile(V(.3,0,1),(len(X),1)),r.uniform(.16,.26,len(X)),(4,8),grad(np.linspace(0,1,9),(0,M0),(.5,M1),(1,M2))[None],chain_w(X,['t1','t2','t3','t4','t5'],at),wave=2.2,glow=ss(.35,1.,np.linspace(0,1,9))[None]*.8,twist=1.2))
X=[];bw=[]
for k,bn in(('FFB.L','hlc'),('FFB.R','hrc'),('FF.L','flc'),('FF.R','frc')):
    p0=B_[k][0]+V(0,0,.12)
    for j in range(20):a=r.uniform(0,tau);p=p0+V(cos(a)*.15,sin(a)*.15,r.uniform(-.05,.12));l=r.uniform(.4,.95);X.append(spl([p,p+V(cos(a)*.06,.12,.12)*l,p+V(cos(a)*.10,.42,.28)*l,p+V(cos(a)*.12,.80,.36+r.uniform(-.1,.2))*l],8));bw.append(W1(1,bn)[0])
X=np.array(X);L.append(strips(X,np.tile(V(1,0,.4),(len(X),1)),r.uniform(.12,.20,len(X)),(4,8),C,np.array(bw),wave=1.8,glow=gl,twist=1.5))
for q,c,n,z in eye_at(b,ey):
    n=n*.8+f*.35;n/=np.linalg.norm(n);sol_eye(sol,c,n,f,z*1.45,srgb('#25e898'),'head',tilt=.35,off=.22,lid=.0,power=1.)
H=B_['Head'][0];x_=V(1,0,0);u=np.linspace(0,1,14)
for q in(-1,1):o=H+f*.02+V(0,0,.36)+x_*q*.13;W=spl([o-V(0,0,.05),o+x_*q*.24+V(0,.02,.16),o+x_*q*.38+V(0,.30,.38),o+x_*q*.28+V(0,.66,.64),o+x_*q*.06+V(0,.88,.98)],14);sol.tube(W,.090*(1-u)**.8+.004,grad(u,(0,srgb('#12131a')),(.6,srgb('#1c2024')),(1,GR)),'head',k=8,rough=.15,glow=ss(.55,1.,u)*.7)
write('horse',.455,sk,L,sol,at,{'feet':feet,'saddle':V(0,0,3.43),'tip':[0,-.2,-.5]},kind='horse')
