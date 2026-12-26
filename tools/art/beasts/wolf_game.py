from game import *
import types
src=open('wolf.py').read().replace('c=mixc(c,I,mk);return c','return c');ns=dict(globals());exec(src[src.index('def ed(P)'):src.index("b=beast(")],ns);exec(src[src.index('head=lambda r'):src.index("sk=~(ey|no)")],ns)
ed,head,flow,length,col=[ns[k] for k in('ed','head','flow','length','col')];S,I,W,D=ns['S'],ns['I'],ns['W'],ns['D']
col0=col
def col(q,n):
    c=col0(q,n)*V(.62,.66,.74);x=np.abs(q[:,0]);y,z=q[:,1],q[:,2];h=head(q);c=mixc(c,D,h*np.exp(-((z-(1.975+.10*(y+2.25)))/.013)**2)*ss(-2.02,-2.12,y)*.9);c=mixc(c,S*.8,h*ss(1.99,1.93,z)*.35)
    c=mixc(c,D,(1-ss(.10,.16,z))*np.exp(-((np.abs(((x-.33)*14.)%1-.5)-.5)/.10)**2)*(np.abs(x-.33)<.13)*.7);m=h*(x/.045+np.abs(z-2.355)/.085<1);return mixc(c,srgb('#8fdcff'),m*1.)
ns['col']=col
fresh(1);b=load('Wolf',ed,{'Neck1':('X',-.30),'Neck2':('X',-.22),'Neck3':('X',-.06),'Head':('X',.56),'Tail2':('X',.32),'Tail4':('X',.10),'Tail6':('X',-.2)});B_=b['bones'];print({k:B_[k][0].round(2).tolist() for k in('Torso3','Neck1','Neck2','Neck3','Head','Back','Tail1','Tail3','Tail5','Tail7','FrontUpperLeg.L','FrontLowerLeg.L','IKFrontLeg.L','BackLeg.L','BackUpperLeg.L','BackLowerLeg.L','IKBackLeg.L')})
ey=ids(b,'Eyes_Black');no=ids(b,'Nose');r=np.random.default_rng(3);OUT='/home/claude/pet/assets/beasts/';os_=__import__('os');os_.makedirs(OUT,exist_ok=True)
zz=b['P'][:,2];ao=lambda q:np.clip(.62+.30*q['n'][:,2]+.22*ss(.2,1.8,q['p'][:,2]),.42,1.12)
key=paint(b,230000,length,flow,col,2048,1024,1,OUT+'wolf.png',ao=ao,plain=[(no,(.004,.004,.006))])
body=corners(b,key,~ey);sk=dict(b,T=b['T'][~(ey|no)]);b_all=b;wb=dict(b,T=sk['T'])
def patch(n,wt,ls,ws,lift,seed,cell=(0,4),seg=2,tipk=1.25,droop=.12,twist=.25):
    q=pick(sk,n,wt,seed);L=length(q['r'])*ls*r.uniform(.8,1.2,n);c=col(q['r'],q['nr'])*ao(q)[:,None];return cards(q,L,np.maximum(L*ws,.05),flow,np.clip(c*.80,0,1),np.clip(c*tipk+.006,0,1),lift,seg,cell,r,droop,twist=twist)
y_=lambda q:q[:,1];z_=lambda q:q[:,2];L=[]
L.append(patch(620,lambda q:np.exp(-((y_(q)+1.22)/.42)**2)*ss(.95,1.4,z_(q))*(1-head(q)),1.15,.52,.34,11,seg=3,droop=.20)) # the ruff
L.append(patch(420,lambda q:ss(1.05,1.6,z_(q))*ss(-.9,-.5,y_(q))*(1-ss(.8,1.1,y_(q))),1.25,.62,.26,12)) # the flanks and the back
L.append(patch(360,lambda q:ss(1.02,1.4,y_(q)),1.05,.40,.46,13,seg=3,droop=.05)) # the tail
L.append(patch(240,lambda q:(1-ss(1.1,1.45,z_(q)))*ss(.62,.8,z_(q))*(y_(q)<.95),1.1,.60,.20,14)) # legs and belly
L.append(patch(150,lambda q:(1-ss(.5,.62,z_(q)))*ss(.10,.2,z_(q)),.95,.75,.16,16,droop=.25)) # paws
L.append(patch(70,lambda q:head(q)*ss(2.44,2.52,z_(q)),.9,.55,.30,17)) # ears
L.append(patch(200,lambda q:head(q)*ss(-2.02,-1.85,y_(q))*(z_(q)<2.30),1.25,.50,.34,15)) # cheeks
# the mane that streams
q=pick(sk,190,lambda q:np.exp(-((q[:,1]+1.10)/.36)**2)*ss(1.80,2.05,q[:,2])*(q[:,1]>-1.62)*(q[:,1]<-.62),7);G=[]
for p,nn in zip(q['p'],q['n']):l=r.uniform(.70,1.25);d=V(nn[0]*.45,.74,.36+r.uniform(-.1,.12));G.append(spl([p-nn*.03,p+nn*.14*l+d*.10*l,p+d*.50*l+nn*.12+V(0,0,.05),p+d*1.0*l+V(r.uniform(-.1,.1),.18,-.02+r.uniform(-.05,.14))*l],8))
n=len(G);mc=lambda k:np.tile(k,(n,1));L.append(cards(q,None,r.uniform(.20,.32,n),None,mc(S*.45),mc(srgb('#4f9cf0')),0,7,(4,8),r,glow=1.,wave=1.8,G=G,twist=.9))
q=pick(sk,70,lambda q:ss(1.5,2.5,q[:,1]),9);G=[spl([p,p+V(nn[0]*.1,.22,.10+nn[2]*.05),p+V(nn[0]*.12,.52,.28),p+V(nn[0]*.1,.78,.56)+r.normal(size=3)*.06],7) for p,nn in zip(q['p'],q['n'])];n=len(G);L.append(cards(q,None,r.uniform(.16,.26,n),None,mc(S*.45),mc(srgb('#4f9cf0')),0,6,(4,8),r,glow=.9,wave=1.8,G=G,twist=.9))
hd=B_['Head'];E=eyeball(b,ey,srgb('#38a8ff'),tilt=1.0,lid=-.16,size=.84,ahead=(hd[1]-hd[0])/np.linalg.norm(hd[1]-hd[0]))
Pz=b['P'];tips=[]
for bn,q,f in(('flc',1,1),('frc',-1,1),('hlc',1,0),('hrc',-1,0)):
    m=(Pz[:,2]<.16)&(Pz[:,0]*q>0)&((Pz[:,1]<-.4) if f else (Pz[:,1]>.2));tips.append((V(Pz[m,0].mean(),Pz[m,1].min()+.015,0),bn))
claws(E,tips)
at={'body':V(0,-.10,1.62),'hip':V(0,.10,1.66),'chest':V(0,-.30,1.60),'n1':B_['Neck1'][0],'n2':B_['Neck2'][0],'n3':B_['Neck3'][0],'head':B_['Head'][0],'t1':B_['Tail1'][0],'t2':B_['Tail3'][0],'t3':B_['Tail4'][0],'t4':B_['Tail6'][0],'t5':B_['Tail7'][0]}
feet=[]
for s_,q in(('l',1),('r',-1)):
    at['f%sa'%s_]=V(.29*q,-1.02,1.66);at['f%sb'%s_]=V(.33*q,-.84,1.10);at['f%sc'%s_]=V(.33*q,-.98,.50);at['h%sa'%s_]=V(.31*q,.62,1.72);at['h%sb'%s_]=V(.34*q,.38,1.22);at['h%sc'%s_]=V(.34*q,1.16,.74)
for k,x,y in(('fr',-.33,-1.06),('fl',.33,-1.06),('hr',-.34,.98),('hl',.34,.98)):feet.append([k,V(x,y,0)])
# the lower leg shares with the pastern
for s_,q in(('l',1),('r',-1)):
    i,j,k=[BN.index('f%s%s'%(s_,c)) for c in'abc']
    t=1-ss(.42,.60,b['P'][:,2])
    for A in(b,sk):pass
    w=b['w'];m=w[:,j]+w[:,k];w[:,k]=m*t;w[:,j]=m*(1-t);u=ss(1.02,1.22,b['P'][:,2]);m=w[:,i]+w[:,j];w[:,i]=m*u;w[:,j]=m*(1-u)
body['w']=None;body=corners(b,key,~ey);C=join(sk,L)
out('/home/claude/art/game/wolf.bin',.60,b,body,C,E,at,{'kind':'quad','legs':[],'feet':feet,'saddle':V(0,-.12,2.02),'tip':[0,-.05,-.45],'fur':True})
