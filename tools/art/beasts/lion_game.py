from catkit import *
bones(*WINGS);b=catbase({'Neck1':('X',-.34),'Neck2':('X',-.22),'Neck3':('X',.0),'Tail2':('X',.70),'Tail4':('X',-.2),'Tail5':('X',-.5),'Tail6':('X',-.7),'Tail7':('X',-.6)});B_=b['bones'];S_=1.52;sol=Solids();P,R=b['P'],b['R'];r=np.random.default_rng(3)
G1=srgb('#b06a1e')*.8;G2=srgb('#d99a48')*.8;DK=srgb('#5a3110')*.7;GO=srgb('#f0b030')
def col(r,n):y,z=r[:,1],r[:,2];q=noise(r,1.5,2)*.1;c=mixc(np.tile(G2*.85,(len(r),1)),G1*.8,ss(1.1,1.8,z+q));return mixc(c,DK,ss(3.0,3.3,y)*.95)
def paint_(r,n):x,y,z=np.abs(r[:,0]),r[:,1],r[:,2];c=mixc(np.tile(G2*.9,(len(r),1)),G1*.8,ss(.05,.2,z)*.8);w=np.clip(ss(-.04,-.10,z)*ss(-.2,-.3,y)+np.exp(-((x-.13)/.05)**2-((z+.03)/.03)**2)*(y<-.1),0,1);c=mixc(c,srgb('#f6e6c8')*.72,w*.8);c=mixc(c,srgb('#1a0c06'),np.exp(-((np.hypot((x-.132)/1.25,z-.040)-.046)/.011)**2)*(y<-.12)*.95);ln=np.exp(-((z-(.030-.10*(x-.17)))/.010)**2)*ss(.165,.18,x)*(y<-.02);return mixc(c,srgb('#12204a'),ln*.95)
hc=B_['Neck3'][1]*.6+B_['Head'][0]*.4+V(0,-.08,.03);h,hf,ears,pl,Rm=head(hc,.16,S_,paint_,'#ffa51c',.08,'#4a2a22',2.4,'#7a4818',sol)
sk=Skin([dict(R=R,P=P,T=b['T'],w=b['w']),h]);ao=lambda q:np.clip(.66+.30*q['n'][:,2]+.20*ss(.2,1.8,q['p'][:,2]),.45,1.12);aoh=lambda q:np.clip(.80+.25*q['n'][:,2],.55,1.08)
sk.base(lambda a,n,p,m:col(a,n)*np.clip(.62+.30*m[:,2]+.2*ss(.2,1.8,p[:,2]),.45,1.1)[:,None],0);sk.base(lambda a,n,p,m:paint_(a,n)*np.clip(.80+.25*m[:,2],.55,1.08)[:,None],1);ln=lambda q:np.minimum(cat_len(q),.09)+.2*ss(3.0,3.25,q[:,1]);sk.hairs(0,170000,ln,cat_flow,col,ao=ao,seed=1,long=1.2,contrast=(.78,1.12));sk.hairs(1,110000,lambda q:hf['length'](q)*.8,hf['flow'],paint_,ao=aoh,seed=2,long=1.,contrast=(.86,1.08));sk.save(OUT+'sphinx.png')
y=lambda q:q[:,1];z=lambda q:q[:,2];L=[]
L.append(coat(sk,0,260,lambda q:ss(1.0,1.4,z(q))*(y(q)>-1.0)*(y(q)<1.05),ln,cat_flow,col,1.6,.85,.18,12,ao=ao));L.append(coat(sk,0,150,lambda q:(z(q)<1.30)*(z(q)>1.0)*(np.abs(y(q))<.9),lambda q:np.full(len(q),.20),cat_flow,lambda q,n:col(q,n)*.8,1.1,.7,.28,13,ao=ao,droop=.4))
L.append(coat(sk,0,90,lambda q:ss(3.05,3.2,y(q)),lambda q:np.full(len(q),.34),cat_flow,lambda q,n:np.tile(DK*1.2,(len(q),1)),1.1,.55,.34,15,ao=ao))
L.append(earfur(ears,srgb('#7a4818')*.8,srgb('#f0c878')*.7,S_))
# the mane: copper roots, burning gold ends, swept back
tw=lambda p:pl(V(*p))[0];G=[];K_=[]
for k in range(330):
    a=r.uniform(-pi,pi);lay=r.random();o=tw(V(sin(a)*(.25+.05*lay),.03+.20*lay,cos(a)*(.23+.05*lay)));d=Rm@V(sin(a)*.85,.15,cos(a)*.65);l=r.uniform(.60,1.05)*(1.+.25*(cos(a)<-.2));dn=ss(.1,-.5,cos(a));G.append(spl([o-d*.05,o+d*.26*l+V(0,.0,.02),o+d*.50*l+V(0,.32*(1-dn)+.05*dn,-.02-.28*dn)*l,o+d*.54*l+V(0,.74*(1-dn)+.14*dn,-.16-.50*dn)*l+r.normal(size=3)*.05],7));K_.append(d)
X=np.array(G);t=np.linspace(0,1,7);C=grad(t,(0,srgb('#3a1806')),(.4,srgb('#9a4c12')),(.75,srgb('#d88a28')*.85),(1,srgb('#ffcf70')*.85))[None];L.append(strips(X,np.array(K_)*.5+V(0,-.7,.2),r.uniform(.19,.32,len(X)),(4,8),C,W1(len(X),'head'),wave=1.3,glow=ss(.55,1.,t)[None]*.30,twist=.6,vary=.22))
# chest hair under the mane
L.append(coat(sk,0,150,lambda q:np.exp(-((y(q)+1.40)/.25)**2)*(z(q)>1.05),lambda q:np.full(len(q),.36),cat_flow,lambda q,n:np.tile(srgb('#8a4412'),(len(q),1)),1.1,.5,.34,11,seg=3,ao=ao,droop=.35,tipk=2.2))
# wings of a falcon
cols=[(srgb('#d8963a')*.75,srgb('#1d3aa8'),srgb('#0a1650')),(srgb('#f0c878')*.75,srgb('#e39a2c')*.85,srgb('#12a898')),(srgb('#17318f'),srgb('#2450c8'),srgb('#ffc458')*.9)]
at,feet=catat(b,hc)
for q in(-1,1):
    sh,el,wr,tip=V(.27*q,-.42,1.98),V(1.20*q,-.52,2.10),V(2.35*q,-.70,2.10),V(3.55*q,-.52,2.10);F,B,Wy,Bw=wingset(q,sh,el,wr,tip,2.15,cols,3+q);L.append(quill(F,B,wave=.35));n='l' if q>0 else 'r';sol.tube(Wy+V(0,-.03,.05),np.linspace(.10,.045,14),GO*.8,Bw,k=8,rough=.2,metal=1.)
    r2=np.random.default_rng(9);F=[];B=[]
    for k in range(110):u=r2.random();i=u*13;a=int(min(i,12));p=Wy[a]*(1-(i-a))+Wy[a+1]*(i-a)+r2.normal(size=3)*V(.03,.05,.03);F.append((p,V(q*.25,1,0)+r2.normal(size=3)*.12,V(0,0,1)+r2.normal(size=3)*.3,.27*r2.uniform(.8,1.3)*(1.2-.5*u),.046,.1,0,*cols[2]));B.append(Bw[a])
    L.append(quill(F,np.array(B),cells=(4,6),wave=.2));at.update({'w%s1'%n:sh,'w%s2'%n:el,'w%s3'%n:wr})
# collar of a pharaoh
cen=B_['Neck1'][0]*.6+B_['Neck2'][0]*.4;ax=B_['Neck3'][1]-B_['Torso3'][1];ax/=np.linalg.norm(ax);ui=np.unique(sk.T[sk.G==0]);SP=P[ui];NN=normals(P,b['T'])[ui];KT=cKDTree(SP);x_=V(1,0,0);y_=np.cross(ax,x_);LP,TQ=srgb('#1a3cb0'),srgb('#18b8a8')
for k in range(5):
    c=cen-ax*(.10+.095*k);A=np.linspace(0,tau,30);Q=np.array([c+(cos(a)*x_+sin(a)*y_)*(.62+.05*k) for a in A]);i=KT.query(Q,k=3)[1];Z=(SP[i]+NN[i]*.10).mean(1);Z[-1]=Z[0];nn=NN[i].mean(1);w=near_w(sk,Z,0)
    if k in(0,4):sol.tube(Z,.035,GO*.8,w,k=5,rough=.2,metal=1.)
    m=(LP,TQ,GO,LP,TQ)[k]
    for j in range(len(Z)-1):
        for h_ in(0.,.5):p=Z[j]*(1-h_)+Z[j+1]*h_;n=nn[j];d=-ax+n*.10;d/=np.linalg.norm(d);s_=np.cross(d,n);U=np.array([p-s_*.034,p+s_*.034,p+d*.10+s_*.046+n*.02,p+d*.155+n*.012,p+d*.10-s_*.046+n*.02,p+d*.06+n*.045]);sol.add(U,[[0,1,5],[1,2,5],[2,3,5],[3,4,5],[4,0,5]],np.vstack([np.tile(m*.7,(2,1)),np.tile(m,(1,1)),GO[None],np.tile(m,(1,1)),m[None]*1.25]),w[[j]],rough=.2,metal=.75 if m is GO else .25)
# the disc of the sun between two horns
sc=tw((0,.10,.54));n_=Rm@V(0,-1,.05);a_=V(1,0,0);u_=np.cross(a_,n_);u_=u_ if u_[2]>0 else -u_;t=np.linspace(0,tau,29);ring=np.cos(t)[:,None]*a_+np.sin(t)[:,None]*u_;sol.tube(sc+ring*.28,.030,GO*.85,'head',k=6,rough=.2,metal=1.)
for sg in(1,-1):sol.add(np.vstack([sc+n_*.07*sg,sc+n_*.05*sg+ring[:-1]*.15,sc+ring[:-1]*.265]),[[0,k+1,(k+1)%28+1] for k in range(28)]+[f for k in range(28) for f in([1+k,29+k,29+(k+1)%28],[1+k,29+(k+1)%28,1+(k+1)%28])],np.vstack([srgb('#ffd878')[None],np.tile(srgb('#ffb83c'),(28,1)),np.tile(srgb('#f07a14'),(28,1))]),'head',rough=.3,glow=1.)
for k in range(20):a=tau*k/20;d=cos(a)*a_+sin(a)*u_;Z,F=crystal(sc+d*.31,d,.14 if k%2 else .27,.024,4);sol.add(Z,F,GO*.85,'head',rough=.2,metal=1.,flat=True)
for q in(-1,1):o=tw((.05*q,.06,.24));sol.tube(spl([o,o+a_*q*.26+u_*.08,o+a_*q*.43+u_*.36,o+a_*q*.35+u_*.72,o+a_*q*.22+u_*.95],14),np.linspace(.050,.008,14),GO*.85,'head',k=7,rough=.2,metal=1.)
br=tw((0,-.17,.262));sol.tube(spl([br-u_*.02,br+n_*.08+u_*.05,br+n_*.03+u_*.13,br+n_*.10+u_*.21],9),np.interp(np.linspace(0,1,9),[0,.6,.8,1],[.024,.030,.050,.014]),GO*.85,'head',k=6,rough=.2,metal=1.)
clawed(b,sol,col=(.05,.03,.02));write('sphinx',.62,sk,L,sol,at,{'feet':feet,'saddle':V(0,.02,2.06),'tip':[0,-.1,-.36],'wings':'feather'})
