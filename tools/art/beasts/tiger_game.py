from catkit import *
b=catbase({'Neck1':('X',-.16),'Neck2':('X',-.08),'Neck3':('X',.05),'Head':('X',.15),'Tail2':('X',.45),'Tail4':('X',-.25),'Tail5':('X',-.35),'Tail6':('X',-.45),'Tail7':('X',-.40)});B_=b['bones'];S_=1.42;sol=Solids()
W=srgb('#e8eaf2');G=srgb('#a9adc4');D=srgb('#0c0a16');k_=V(.70,.70,.76)
def col(r,n):z=r[:,2];c=mixc(np.tile(W*.82,(len(r),1)),G*.8,ss(1.45,1.95,z)*.55);return mixc(c*k_,D,stripes(r)*(1-(1-ss(.10,.34,np.abs(r[:,0])))*ss(-1.0,-1.3,r[:,1])*ss(2.0,1.7,z)))
hc=B_['Neck3'][1]*.55+B_['Head'][0]*.45+V(0,-.06,-.05);TP=tiger_paint(srgb('#eceef6')*.85*k_,srgb('#0c0a14'),srgb('#b9bccd')*.8*k_)
h,hf,ears,pl,Rm=head(hc,.20,S_,TP,'#8a4bff',.13,'#5c3238',3.,'#1a1624',sol)
sk=Skin([dict(R=b['R'],P=b['P'],T=b['T'],w=b['w']),h]);ao=lambda q:np.clip(.66+.28*q['n'][:,2]+.20*ss(.2,1.8,q['p'][:,2]),.45,1.10);aoh=lambda q:np.clip(.80+.25*q['n'][:,2],.55,1.08)
sk.base(lambda R,NR,P,NP:col(R,NR)*.6,0);sk.base(lambda R,NR,P,NP:TP(R,NR)*np.clip(.80+.25*NP[:,2],.55,1.08)[:,None],1);sk.hairs(0,190000,cat_len,cat_flow,col,ao=ao,seed=1,long=1.2);sk.hairs(1,110000,lambda r:hf['length'](r)*.8,hf['flow'],TP,ao=aoh,seed=2,long=1.,contrast=(.84,1.08),order=lambda q:-q['r'][:,1]);sk.save(OUT+'tiger.png')
y=lambda q:q[:,1];z=lambda q:q[:,2];L=[]
L.append(coat(sk,0,330,lambda q:np.exp(-((y(q)+1.42)/.22)**2)*(z(q)>1.15),lambda q:cat_len(q)*0+.24,cat_flow,col,1.1,.55,.30,11,seg=2,ao=ao,droop=.20)) # ruff at the neck
L.append(coat(sk,0,420,lambda q:ss(1.0,1.4,z(q))*(y(q)>-1.3)*(y(q)<1.05),cat_len,cat_flow,col,1.7,.85,.20,12,ao=ao)) # flanks
L.append(coat(sk,0,150,lambda q:(z(q)<1.32)*(z(q)>1.0)*(np.abs(y(q))<.9),lambda q:cat_len(q)*0+.16,cat_flow,col,1.1,.7,.25,13,ao=ao,droop=.35)) # belly
L.append(coat(sk,0,150,lambda q:(z(q)<1.0)*(z(q)>.3)*(q[:,1]<1.4),cat_len,cat_flow,col,1.5,.9,.16,14,ao=ao))
L.append(coat(sk,0,170,lambda q:ss(1.1,1.3,y(q)),lambda q:cat_len(q)*0+.15,cat_flow,col,1.1,.7,.24,15,ao=ao))
L.append(coat(sk,1,260,lambda q:ss(-.16,.0,q[:,1])*ss(.10,.2,np.abs(q[:,0]))*(z(q)<.16)+.8*(z(q)<-.16)*(q[:,1]>-.34),lambda q:np.full(len(q),.30),hf['flow'],TP,1.,.40,.30,16,ao=aoh,droop=.15)) # cheeks and beard
L.append(earfur(ears,srgb('#1a1624'),srgb('#cfcad6')*.5,S_))
# violet fire: shoulders and the end of the tail
r=np.random.default_rng(3);V0,V1=srgb('#241440'),srgb('#9a5cf0');t=np.linspace(0,1,7)
q=sk.pick(0,150,lambda q:ss(1.78,1.95,z(q))*ss(-1.72,-1.5,y(q))*(1-ss(-.85,-.55,y(q))),7);X=[]
for p,nn in zip(q['p'],q['n']):l=r.uniform(.6,1.05);X.append(spl([p-nn*.03,p+V(nn[0]*.25,.06,.20)*l,p+V(nn[0]*.40,.38,.38)*l,p+V(nn[0]*.40+r.uniform(-.08,.08),.90,.42+r.uniform(-.12,.16))*l],7))
fire=lambda n:np.tile(grad(t,(0,V0),(.45,srgb('#5a2cb8')),(1,V1))[None],(n,1,1));L.append(strips(X,q['n'],r.uniform(.17,.27,len(X)),(4,8),fire(len(X)),sk.w_at(q),wave=1.8,glow=ss(.3,1.,t)[None],twist=.9,seed=4))
q=sk.pick(0,60,lambda q:ss(3.0,3.35,y(q)),9);X=[spl([p,p+nn*.08+V(0,.14,.10),p+nn*.12+V(0,.34,.28),p+nn*.05+V(0,.52,.58)+r.normal(size=3)*.06],7) for p,nn in zip(q['p'],q['n'])];L.append(strips(X,q['n'],r.uniform(.13,.21,len(X)),(4,8),fire(len(X)),sk.w_at(q),wave=1.7,glow=ss(.3,1.,t)[None],twist=.9,seed=5))
clawed(b,sol);at,feet=catat(b,hc);write('tiger',.60,sk,L,sol,at,{'feet':feet,'saddle':V(0,-.12,2.02),'tip':[0,-.05,-.36]})
