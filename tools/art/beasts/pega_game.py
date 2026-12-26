from horse_game import *
bones(*WINGS);b=horsebase('Horse',{'Neck1':('X',-.06),'Neck2':('X',-.04),'Head':('X',.26)});B_=b['bones'];sol=Solids();b['ahead']=f=head_dir(b);P,R=b['P'],b['R'];r=np.random.default_rng(2)
hair_=ids(b,'Hair');ey=ids(b,'Eye_White','Eye_Black');hoof=ids(b,'Hooves');sel=~(hair_|ey|hoof);split_legs(b,B_);W=srgb('#f1ece8')*.60;GO=srgb('#f0b040')
def col(q,n):x,y,z=np.abs(q[:,0]),q[:,1],q[:,2];c=np.tile(W,(len(q),1));c=mixc(c,srgb('#7f86ad')*.6,.55*(1-ss(.5,1.5,z))+.20*np.clip(noise(q,2.,3),0,1));c=mixc(c,srgb('#c2a1a0')*.8,hh(q)*ss(-3.05,-3.3,y)*.75);return c
sk=Skin([dict(R=R,P=P,T=b['T'][sel],w=b['w'])]);ao=lambda q:np.clip(.74+.34*q['n'][:,2],.42,1.08);sk.base(lambda a,n,p,m:col(a,n)*np.clip(.74+.24*m[:,2],.5,1.)[:,None],0);sk.hairs(0,150000,lambda q:.10+.05*(1-ss(.2,.9,q[:,2])),h_flow,col,ao=ao,contrast=(.80,1.10),long=1.);sk.save(OUT+'pega.png')
at,feet=horseat(B_,1.);G=manes(b,150,.9,1.6,None,None,n=170,lift=.75,wave=.1,spread=.07,tail=2.0,tlift=.6);t=np.linspace(0,1,8);C=grad(t,(0,srgb('#8088a8')*.5),(.35,srgb('#e8e4e4')*.60),(.7,srgb('#f4e0b8')*.65),(1,srgb('#f0b850')))[None];L=[]
X=resample(G['mane'],8);L.append(strips(X,np.tile(V(0,-.3,1),(len(X),1))+r.normal(size=(len(X),3))*.5,r.uniform(.17,.28,len(X)),(4,8),C,near_w(sk,X[:,0],0),wave=2.,glow=ss(.6,1.,t)[None]*.35,twist=.9))
t9=np.linspace(0,1,9);X=resample(soft(G['tail'],14),9);L.append(strips(X,np.tile(V(.3,0,1),(len(X),1)),r.uniform(.16,.26,len(X)),(4,8),grad(t9,(0,srgb('#8088a8')*.5),(.3,srgb('#e8e4e4')*.60),(.7,srgb('#f4e0b8')*.65),(1,srgb('#f0b850')))[None],chain_w(X,['t1','t2','t3','t4','t5'],at),wave=2.,glow=ss(.6,1.,t9)[None]*.35,twist=1.2))
L.append(coat(sk,0,110,lambda q:(q[:,2]<.75)*(q[:,2]>.22),lambda q:np.full(len(q),.30),lambda q,n:np.tile(V(0,.25,-1),(len(q),1)),col,1.,.5,.35,14,ao=ao,droop=.1)) # feathered fetlocks
# wings
cols=[(srgb('#aab0cc')*.55,srgb('#f0ecec')*.60,srgb('#f0a828')*.9),(srgb('#b8bcd4')*.55,srgb('#f6f2ee')*.62,srgb('#ffcf70')*.8),(srgb('#c8cadc')*.6,srgb('#faf6ee')*.64,srgb('#fff0c8')*.7)]
for q in(-1,1):
    sh,el,wr,tip=V(.30*q,-.48,3.12),V(1.45*q,-.62,3.24),V(2.85*q,-.86,3.24),V(4.3*q,-.62,3.24);F,B,Wy,Bw=wingset(q,sh,el,wr,tip,2.75,cols,3+q);L.append(quill(F,B,wave=.35,glow=np.array([0,0,0,.18])[None]));sol.tube(Wy,np.linspace(.11,.04,14),srgb('#dcdce8')*.5,Bw,k=8,rough=.7);n='l' if q>0 else 'r'
    r2=np.random.default_rng(9);F=[];B=[]
    for k in range(120):u=r2.random();i=u*13;a=int(min(i,12));p=Wy[a]*(1-(i-a))+Wy[a+1]*(i-a)+r2.normal(size=3)*V(.03,.06,.05);F.append((p,V(q*.25,1,0)+r2.normal(size=3)*.12,V(0,0,1)+r2.normal(size=3)*.3,.34*r2.uniform(.8,1.3)*(1.2-.5*u),.058,.1,0,*cols[2]));B.append(Bw[a])
    L.append(quill(F,np.array(B),cells=(4,6),wave=.2));at.update({'w%s1'%n:sh,'w%s2'%n:el,'w%s3'%n:wr})
# gold
sol.add(P,b['T'][hoof],GO*.8,b['w'],rough=.2,metal=1.)
ui=np.unique(sk.T);SP=P[ui];NN=normals(P,b['T'])[ui];KT=cKDTree(SP)
def band(center,axis,rad_,w,k=22,drop=0.):
    axis=axis/np.linalg.norm(axis);x=np.cross(axis,V(0,.2,1));x/=np.linalg.norm(x);y=np.cross(axis,x);A=np.linspace(0,tau,k);Q=np.array([center+(cos(a)*x+sin(a)*y)*rad_ for a in A]);d,i=KT.query(Q,k=3);Z=(SP[i]+NN[i]*w).mean(1);Z[-1]=Z[0];Z=soft(np.vstack([Z,Z[1:3]])[None],1)[0][1:-1];Z=np.vstack([Z,Z[:1]]);return Z,near_w(sk,Z)
nb=B_;ax=nb['Neck2'][0]-nb['Neck1'][0]
for a,rd,w in((.62,.75,.050),(.42,.80,.026)):Z,w_=band(nb['Neck1'][0]*(1-a)+nb['Neck2'][0]*a,ax,rd,w*.7);sol.tube(Z,w,GO*.85,w_,k=6,rough=.2,metal=1.)
H=B_['Head'][0]
for o,rd in((H+f*.42+V(0,0,.05),.35),(H+f*.02+V(0,0,.12),.5)):Z,_=band(o,f,rd,.018);sol.tube(Z,.020,GO*.85,'head',k=5,rough=.2,metal=1.)
gem=SP[KT.query(H+f*.12+V(0,0,.45))[1]]+f*-.06+V(0,-.05,.03);p,F=crystal(gem,f*.3+V(0,0,-1),.22,.060,6);sol.add(p,F,srgb('#2b86ff'),'head',rough=.1,glow=.5,flat=True)
m=(np.abs(SP[:,0])<.05)&(SP[:,1]<-1.2)&(SP[:,2]>2.4)&(SP[:,2]<3.0);c=SP[m][np.argmin(SP[m][:,1])];p,F=crystal(c+V(0,-.06,.20),V(0,-.05,-1),.34,.085,6);w_=near_w(sk,c[None])[0];sol.add(p,F,srgb('#2b86ff'),w_[None],rough=.1,glow=.4,flat=True)
for q,c,n,z in eye_at(b,ey):n=n*.8+f*.35;n/=np.linalg.norm(n);sol_eye(sol,c,n,f,z*1.45,srgb('#2a86f0'),'head',tilt=.22,off=.25,lid=.02,power=.6)
write('pega',.455,sk,L,sol,at,{'feet':feet,'saddle':V(0,0,3.43),'tip':[0,-.2,-.5],'wings':'feather'},kind='horse')
