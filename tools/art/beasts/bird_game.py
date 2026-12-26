from herd import *
from heads import Flesh
Q_=['q%d%d'%(i,j) for i in range(5) for j in range(3)]
only(['body','n1','n2','head','chest','hip','wr1','wr2','wr3','wl1','wl2','wl3']+Q_+['hra','hrb','hrc','hla','hlb','hlc'],[-1,0,1,2,0,0,4,6,7,4,9,10]+[p for i in range(5) for p in(0,12+3*i,13+3*i)]+[0,27,28,0,30,31])
fresh(1);r=np.random.default_rng(5);sol=Solids();Wn=srgb('#5a0610');CR=srgb('#a8101a');OR=srgb('#e8500c');GO=srgb('#ffae28');YE=srgb('#ffdc78')
f=Flesh(.14);N_=spl([V(0,-.62,2.78),V(0,-.98,3.05),V(0,-1.10,3.42),V(0,-1.22,3.78),V(0,-1.46,4.02)],12)
f.add((0,1.20,2.62),(0,.45,2.46),.10,.42,(.9,1,.9)).add((0,.45,2.46),(0,-.35,2.56),.44,.50,(.95,1,1)).add((0,-.35,2.56),(0,-.66,2.80),.48,.34);rr=np.interp(np.linspace(0,1,12),[0,.3,.7,1],[.34,.23,.165,.17])
for i in range(11):f.add(N_[i],N_[i+1],rr[i],rr[i+1],k=.09)
f.add((0,-1.44,4.04),(0,-1.64,4.02),.205,.145,k=.06);P,T=f.skin((-.8,-2.,1.8),(.8,1.6,4.4),.035);P,T=thin(P,T,.42)
at={'body':V(0,0,2.44),'n1':V(0,-.72,2.86),'n2':V(0,-1.08,3.40),'head':V(0,-1.30,3.88),'chest':V(0,0,2.44),'hip':V(0,.10,2.44)}
ax=np.vstack([N_[::-1],[V(0,-.2,2.55),V(0,.45,2.48),V(0,1.2,2.62)]]);AX=spl(ax,60);AD=np.gradient(AX,axis=0);KA=cKDTree(AX)
w=np.zeros((len(P),len(BONES)));ix=BONES.index;u=(P[:,2]-2.75)-(P[:,1]+.75)*.8;a=ss(-.15,.55,u);b_=ss(3.22,3.58,P[:,2]);c=ss(3.78,3.96,P[:,2]);w[:,ix('body')]=1-a;w[:,ix('n1')]=a*(1-b_);w[:,ix('n2')]=a*b_*(1-c);w[:,ix('head')]=a*b_*c
def tone(p,n=None):top=ss(-.3,.7,(n[:,2] if n is not None else 0*p[:,2])+.35*(p[:,1]>-.7));s=KA.query(p)[1]/59.;c=mixc(np.tile(OR,(len(p),1)),CR,np.clip(top*1.1,0,1));return mixc(c,Wn*1.5,ss(.2,.6,s)*top*.5)
flow=lambda q,n:AD[KA.query(q)[1]]
sk=Skin([dict(R=P,P=P,T=T,w=w)]);ao=lambda q:np.clip(.78+.28*q['n'][:,2],.5,1.1);sk.base(lambda a,n,p,m:tone(a,n)*.35,0);sk.scales(0,5000,lambda q:np.interp(KA.query(q)[1]/59.,[0,.12,.4,.75,1],[.075,.09,.13,.20,.22]),flow,tone,seed=2,gap=.55,ao=ao,edge=.30);sk.save(OUT+'bird.png');L=[]
def plumage(n,wt,size,seed,glow=0.):
    q=sk.pick(0,n,wt,seed);d=sk.flowof(q,flow);w_=sk.w_at(q);c=tone(q['r'],q['nr'])*ao(q)[:,None];F=[]
    for k in range(n):l=size(q['r'][k])*r.uniform(.9,1.15);e=c[k];F.append((q['p'][k]-d[k]*l*.2,d[k]+q['n'][k]*.20+r.normal(size=3)*.06,q['n'][k],l,l*.22,.12,0,e*.6,e,np.clip(e*.5+GO*.42,0,1)))
    return quill(F,w_,cells=(4,6),wave=.2,glow=np.array([0,0,0,glow])[None],seed=seed)
L.append(plumage(430,lambda q:(q[:,2]<3.0)*1.,lambda p:.34,11,.1));L.append(plumage(230,lambda q:(q[:,2]>=2.9)*(q[:,2]<3.95)*1.,lambda p:.22,12,.1))
cols=[(Wn*1.4,CR*1.1,GO*.95),(CR,OR,YE*.9),(CR*.9,OR*.95,GO)]
for q in(-1,1):
    sh,el,wr,tip=V(.34*q,-.42,2.86),V(1.70*q,-.52,2.96),V(3.35*q,-.72,2.96),V(5.0*q,-.45,2.96);F,B,Wy,Bw=wingset(q,sh,el,wr,tip,3.1,cols,3+q,rows=(28,32,34,32));L.append(quill(F,B,wave=.4,glow=np.array([0,0,.10,.55])[None]));n='l' if q>0 else 'r';sol.tube(Wy,np.linspace(.12,.04,14),CR*.8,Bw,k=6,rough=.7);r2=np.random.default_rng(9);F=[];B=[]
    for k in range(130):u=r2.random();i=u*13;a=int(min(i,12));p=Wy[a]*(1-(i-a))+Wy[a+1]*(i-a)+r2.normal(size=3)*V(.03,.06,.04);F.append((p,V(q*.25,1,0)+r2.normal(size=3)*.12,V(0,0,1)+r2.normal(size=3)*.3,.36*r2.uniform(.8,1.3)*(1.2-.5*u),.062,.1,0,*cols[2]));B.append(Bw[a])
    L.append(quill(F,np.array(B),cells=(4,6),wave=.2,glow=np.array([0,0,0,.3])[None]));at.update({'w%s1'%n:sh,'w%s2'%n:el,'w%s3'%n:wr})
# the long plumes of the tail with eyes at their ends
def eyes_(p,d,n,s,w,kk):
    F=[];B=[]
    for z,(sz,ca) in enumerate(((1.,('#7a0c10','#d8401a','#ffb52e')),(.68,('#e8901c','#ffc845','#ffe48a')),(.42,('#0a6a7a','#16b8b0','#7af0dc')),(.22,('#081c4a','#0e2f80','#2a6ae0')))):
        for sg in(1,-1):F.append((p-d*s*(.55-.10*z)+n*.014*(z+1)*sg,d,n*sg,s*1.55*sz,s*.46*sz,.02,0,*[srgb(c)*.9 for c in ca]));B.append(w)
    L.append(quill(F,np.array(B),cells=(4,6),wave=kk,glow=np.array([.1,.2,.3,.45])[None]))
for i,(x,l) in enumerate(((0,5.0),(.75,4.5),(-.75,4.5),(1.55,3.8),(-1.55,3.8))):
    g=x/1.55;s0=V(g*-.10*-1,1.10,2.60);e=lambda a,h:s0+V(x*a**1.2,l*a,h);way=lambda dx,s,h0,cu:spl([s0+V(dx*.1,-.1,0),e(.22,.10+h0)+V(dx*.5,0,0),e(.55*s,.16+h0*1.5)+V(dx,0,0),e(1.*s,-.05+h0*2+cu)+V(dx*1.5,0,0)],13)
    for k,(dx,s,h,cu,wd) in enumerate(((0,1.,0,.12,.46),(.28,.80,.06,.30,.34),(-.28,.74,-.05,.26,.34))):
        W=way(dx,s,h,cu);t=np.linspace(0,1,13);nm=['q%d%d'%(i,j) for j in range(3)]
        if k==0:
            for j,a in enumerate((0,.36,.70)):at[nm[j]]=W[int(a*12)]
        ww=chain_w(W[None],nm,at);prof=wd*np.interp(t,[0,.08,.5,.9,1],[.15,.7,1.,1.1,.6]);C=grad(t,(0,CR*.8),(.5,OR*.95),(1,GO));L.append(strips(W[None],V(0,0,1)[None],prof[None],(6,7),C[None],ww,wave=1.2,glow=(ss(.2,1.,t)*.6)[None],tile=(.99,.60),feather=True,round_=.2,seed=i*3+k));L.append(strips(W[None]+V(0,0,-.01),V(1,0,0.2)[None],prof[None]*.45,(6,7),C[None]*.8,ww,wave=1.2,glow=(ss(.2,1.,t)*.5)[None],tile=(.99,.60),feather=True,round_=.2,seed=i*3+k));sol.tube(W[::2],np.linspace(.030,.010,7),GO*.8,ww[0][::2],k=5,rough=.3,metal=.7);d=W[-1]-W[-2];eyes_(W[-1],d/np.linalg.norm(d),V(0,0,1),.50 if k==0 else .36,ww[0,-1],np.full((1,4),1.2))
    # tongues of flame between them
    q=np.array([way(r.normal()*.35,r.uniform(.35,.75),r.normal()*.08,r.uniform(-.1,.3)) for _ in range(9)]);t=np.linspace(0,1,13);L.append(strips(q,np.tile(V(0,0,1),(9,1)),r.uniform(.14,.24,9),(4,8),grad(t,(0,CR*.6),(.5,OR*.8),(1,GO*.95))[None],chain_w(q,nm,at),wave=1.7,glow=(ss(.3,1.,t)*.7)[None],twist=1.,seed=40+i))
# crest
o=V(0,-1.40,4.16)
for k in range(7):
    g=(k-3)/3.;W=spl([o+V(g*.05,0,0),o+V(g*.12,.10,.22),o+V(g*.26,.36,.44-.08*abs(g)),o+V(g*.36,.70,.42-.16*abs(g))],7);t=np.linspace(0,1,7);w_=W1(1,'head');L.append(strips(W[None],V(0,-.3,1)[None],.13*np.interp(t,[0,.3,1],[.3,1,.8])[None],(6,7),grad(t,(0,CR),(.5,OR),(1,GO))[None],w_,wave=.6,glow=(ss(.2,1.,t)*.6)[None],tile=(.99,.60),feather=True,seed=60+k));sol.tube(W[::2],np.linspace(.018,.007,4),GO*.8,'head',k=5,rough=.3,metal=.7);d=W[-1]-W[-2];eyes_(W[-1],d/np.linalg.norm(d),np.cross(V(1,0,0),d/np.linalg.norm(d)),.22,w_[0],.5)
# beak, eyes, legs
beak=Flesh(.03);beak.add((0,-1.70,4.02),(0,-1.92,3.99),.120,.082,(.78,1,1)).add((0,-1.92,3.99),(0,-2.13,3.82),.074,.012);p,t=beak.skin((-.2,-2.25,3.6),(.2,-1.5,4.25),.022);p,t=thin(p,t,.3);sol.add(p,t,mixc(np.tile(GO*.8,(len(p),1)),srgb('#3a1606'),ss(-1.98,-2.12,p[:,1])),'head',rough=.2,metal=.6)
for q in(-1,1):p=f.hit(V(q*1.,-1.64,4.09),V(-q,0,0))[0];n=V(q*.9,-.42,.10);n/=np.linalg.norm(n);sol_eye(sol,p,n,V(0,-1,0),.072,srgb('#ff9a10'),'head',tilt=.35,off=.3,lid=.0,power=.9)
for a,q in(('r',-1),('l',1)):
    A,K_,C_,F_=V(.24*q,.16,2.10),V(.28*q,-.12,1.30),V(.28*q,.24,.60),V(.28*q,.04,.03);at.update({'h%sa'%a:A,'h%sb'%a:K_,'h%sc'%a:C_});g=GO*.75
    sol.tube(np.array([A,A*.5+K_*.5,K_]),np.array([.20,.14,.08]),CR*.7,'h%sa'%a,k=7);sol.tube(np.array([K_,C_]),np.array([.075,.052]),g,'h%sb'%a,k=6,rough=.3,metal=.7);sol.tube(np.array([C_,F_+V(0,0,.06)]),np.array([.052,.055]),g,'h%sc'%a,k=6,rough=.3,metal=.7);F=[];
    for z in r.uniform(0,tau,60):s=r.random();F.append((A*(1-s)+K_*s+V(cos(z),sin(z),0)*(.17-.09*s),K_-A+r.normal(size=3)*.1,V(cos(z),sin(z),.2),.62,.085,.1,0,CR*.8,OR*.8,GO*.85))
    L.append(quill(F,W1(60,'h%sa'%a),cells=(4,6),wave=.3))
    for x,yy in((-.15,-.30),(0,-.38),(.15,-.30),(0,.24)):e=F_+V(x,yy,0);sol.tube(np.array([F_+V(0,0,.05),F_*.5+e*.5+V(0,0,.05),e+V(0,0,.03)]),np.array([.045,.040,.032]),g,'h%sc'%a,k=5,rough=.3,metal=.7);d=V(x*.4,yy*.35,-.05);sol.tube(np.array([e+V(0,0,.03),e+d*.6+V(0,0,.05),e+d+V(0,0,0)]),np.array([.034,.022,.003]),(.03,.012,.01),'h%sc'%a,k=5,rough=.2)
def low(P):P=np.array(P,float);z=P[...,2];P[...,2]=np.where(z<2.1,z*.79,z-.441);return P
sk.P=low(sk.P);L=[dict(c,P=low(c['P'])) for c in L];sol.L=[(low(q[0]),*q[1:]) for q in sol.L];at={k:low(v) for k,v in at.items()}
write('bird',.5,sk,L,sol,at,{'feet':[['hr',V(-.28,.04,0)],['hl',V(.28,.04,0)]],'saddle':low(V(0,.42,2.98)),'tip':[0,-.05,-.4],'wings':'feather'},kind='bird')
