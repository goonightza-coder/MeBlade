from stage import *
s=start()
def ed(P):
    y,z=P[:,1],P[:,2];g=np.exp(-((y+1.15)/.55)**2)*ss(.9,1.6,z);P=P.copy();P[:,0]*=1+.16*g;P[:,2]+=.08*g*np.where(z>1.6,1,-.6);m=ss(-2.12,-2.5,y)*(z>1.7);P[:,1]-=.12*m;P[:,0]*=1-.10*m;e=ss(2.36,2.6,z)*(y<-1.8);P[:,2]+=.10*e;return P
b=beast('Wolf','Walk',8,edit=ed,pose={'Neck1':('X',-.22),'Neck2':('X',-.20),'Neck3':[('X',-.05),('Z',.20)],'Head':[('X',.62),('Z',.42)],'Tail2':('X',.40),'Tail4':('X',.10),'Tail6':('X',-.25)})
b['ahead']=head_dir(b);ey=ids(b,'Eyes_Black');no=ids(b,'Nose')
head=lambda r:ss(-1.62,-1.95,r[:,1])*ss(1.75,1.95,r[:,2])
def flow(r,n):
    y,z=r[:,1],r[:,2];legs=1-ss(.95,1.45,z);d=np.tile(V(0,1,-.30),(len(r),1));d=d*(1-legs[:,None])+V(0,.22,-1)*legs[:,None];nk=np.exp(-((y+1.25)/.42)**2);d=d+nk[:,None]*np.column_stack([np.sign(r[:,0])*.25,0*y,-.75-0*y])*(z<2.1)[:,None];h=head(r);d=d*(1-h[:,None])+np.column_stack([np.sign(r[:,0])*.45,np.full(len(r),1.),(z-2.12)*1.2])*h[:,None];e=(z>2.34)&(y<-1.8);d[e]=V(0,.15,1);t=ss(.9,1.2,y);d=d*(1-t[:,None])+(V(0,1,0)+n*.35)*t[:,None];return d+noise(r,2.2,3)[:,None]*V(.18,.05,.12)
def length(r):
    y,z=r[:,1],r[:,2];L=.15+.26*np.exp(-((y+1.28)/.40)**2)*ss(1.0,1.5,z)+.08*np.exp(-((y+.75)/.5)**2)*ss(1.6,1.9,z);L=L*ss(.35,1.4,z)+.05;h=head(r);L=L*(1-h)+h*(.032+.11*ss(-2.10,-1.80,y));t=ss(.95,1.35,y);L=L*(1-t)+t*(.40-.12*ss(2.3,2.9,y));return np.where((z>2.34)&(y<-1.8),.04,L)
W=srgb('#dfe6f4');S=srgb('#33405e');D=srgb('#10162a');I=srgb('#5fb0f4')
def col(r,n):
    y,z=r[:,1],r[:,2];q=noise(r,1.5,1)*.10;c=mixc(np.tile(W*.78,(len(r),1)),S,ss(1.52,1.92,z+q)*ss(-1.75,-1.1,y)*.95);c=mixc(c,D,ss(1.80,2.02,z+q)*ss(-1.6,-1.0,y)*(1-ss(.8,1.1,y))*.9);h=head(r);x=np.abs(r[:,0]);m=h*np.clip(ss(2.14,2.28,z+q*.4)+np.exp(-(x/.055)**2)*ss(2.02,2.10,z),0,1);c=mixc(c,S*.9,m*.9);c=mixc(c,D,h*np.exp(-((x-.22)/.07)**2-((z-2.26)/.05)**2-((y+2.05)/.16)**2)*.95);t=ss(1.0,1.6,y);c=mixc(c,mixc(np.tile(W*.75,(len(r),1)),S,ss(1.95,2.15,z+q)*.95),t);c=mixc(c,I*.7,ss(2.30,2.8,y)*.9);mk=h*ss(2.27,2.31,z)*(np.abs(np.hypot(x,(z-2.44)*.8)-.075)<.022)*(z<2.44);c=mixc(c,I,mk);return c
sk=~(ey|no);mesh('body',b['P'],b['T'][sk],mat('skin',attr='col',rough=.8),col=col(b['R'],None)*.4);mesh('nose',b['P'],b['T'][no],mat('nose',srgb('#08090e'),rough=.22,bump=(60,.3)))
E_=[b['R'][np.unique(b['T'][ey])][b['R'][np.unique(b['T'][ey])][:,0]*q>0].mean(0) for q in(-1,1)];near=lambda r:np.min([np.linalg.norm(r-e,axis=1) for e in E_],axis=0);b2=dict(b,T=b['T'][sk])
fur('coat',b2,int(260000*K),length,flow,col,hairmat('fur',.34,.5),lift=lambda r:.30+.20*np.exp(-((r[:,1]+1.25)/.4)**2)-.14*head(r),rad=.0029*RK,seed=1,weight=lambda r:(1+1.8*head(r)+.6*(r[:,1]>1))*(near(r)>.055),clump=.40,curl=.09,droop=.10,tip=lambda r:np.clip(col(r,None)*1.25+.02,0,1))
eyes(b,ey,srgb('#38a8ff'),2.2,tilt=.62,lid=-.05,size=.8)
r=np.random.default_rng(3);sel=pick(b2,190,lambda q:np.exp(-((q[:,1]+1.0)/.40)**2)*ss(1.72,2.0,q[:,2])*(q[:,1]>-1.55),7);G=[]
for p,nn in zip(sel['p'],sel['n']):l=r.uniform(.7,1.35);d=V(nn[0]*.40+.10,.72,.34+r.uniform(-.1,.12));G.append(spl([p-nn*.03,p+nn*.14*l+d*.10*l,p+d*.50*l+nn*.12+V(0,0,.05),p+d*1.0*l+V(r.uniform(-.1,.1),.18,-.02+r.uniform(-.05,.14))*l],18))
cm=lambda i,u,rr:mixc(np.tile(S*.9,(u.size,1)),srgb('#8cc8ff'),(u.ravel()**1.5)).reshape(*u.shape,3)*rr.uniform(.75,1.2,(len(i),1,1))
flowing('mane',None,G,int(170*K),.055,.0030*RK,cm,hairmat('mane',.28,.4,glow=.9),seed=4,wave=.04,lit=lambda i,u,rr:(u**2.6)[...,None]*srgb('#2f9cff'))
tl=pick(b2,60,lambda q:ss(1.6,2.6,q[:,1]),9);G=[spl([p,p+V(nn[0]*.1,.22,.10+nn[2]*.05),p+V(nn[0]*.12,.55,.30),p+V(nn[0]*.1,.80,.62)+r.normal(size=3)*.06],16) for p,nn in zip(tl['p'],tl['n'])];flowing('tail',None,G,int(150*K),.05,.0030*RK,cm,hairmat('mane2',.28,.4,glow=.9),seed=5,wave=.03,lit=lambda i,u,rr:(u**2.2)[...,None]*srgb('#2f9cff'))
ice=mat('ice',srgb('#a8d4ff'),rough=.06,trans=.92,ior=1.31,emit=srgb('#1f7cff'),power=.22);clusters([(-2.3,-1.2,1.0),(-2.9,.3,1.6),(-2.0,1.9,1.9),(2.5,.9,1.35),(3.2,2.4,2.0),(2.1,-2.6,.42),(-1.5,-3.0,.36),(.6,3.0,1.5)],ice,r,1.,11)
ground(mat('snow',srgb('#7f95ba'),rough=.5,bump=(3.5,.35,.06)))
sparks(150,(-3,-3.5,.1),(3,2.5,4.2),srgb('#bfe2ff'),2.2,r,(.005,.016))
C=V(4.4,-6.4,1.15);A=V(.05,-.25,1.72);d=(A-C)/np.linalg.norm(A-C);orb(A+d*13+V(-.5,0,1.7),4.4,srgb('#e6f1ff')*1.,srgb('#7fa6dc'),.95,C)
sky(srgb('#030817'),srgb('#0d2350'),srgb('#3567ad'),.7)
area((-3.0,-4.6,5.0),(0,-1.1,1.9),2.0,480,(.84,.92,1));area((3.4,3.6,4.6),(0,-.3,1.8),1.5,800,(.35,.62,1));area((-4.5,2.6,3.0),(0,0,1.6),1.5,380,(.45,.72,1))
camera(A,C,37,dof=float(np.linalg.norm(C-E_[1]*0-b['bones']['Head'][0])),f=1.6)
done('wolf',.32,.72)
