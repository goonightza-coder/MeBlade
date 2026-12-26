from herd import *
CH=20;ST=.33/.60;only(['body']+['s%d'%i for i in range(CH)]+['head','l0r','l0l','l1r','l1l','jaw'],[-1]+[0]*CH+[1,4,4,14,14,1+CH])
fresh(1);r=np.random.default_rng(6);sol=Solids();NV=srgb('#07205c');AZ=srgb('#1454b4');CY=srgb('#4ab4f0');GO=srgb('#e8b244');IV=srgb('#dcecf6')*.7;ix=BONES.index
Z0=1.55;y0=-1.92;ys=lambda i:y0+ST*i;END=ys(CH) # the spine lies straight along y
# neck rises a little to the head in the shape itself
n=150;Y=np.linspace(y0-.62,END-.1,n);W=np.column_stack([0*Y,Y,np.full(n,Z0)]);v=np.linspace(0,1,n);Rr=np.interp(v,[0,.05,.12,.35,.62,.86,1],[.30,.33,.38,.47,.41,.20,.035]);b,D,U,Sd,Ln=drake.tube_body(W,Rr,k=22);tot=Ln[-1]
def wy(P):
    """weights along the spine"""
    f=np.clip((np.asarray(P)[...,1]-y0)/ST,0,CH-1-1e-6);i=np.floor(f).astype(int);u=f-i;w=np.zeros(f.shape+(len(BONES),));I=np.indices(f.shape);np.put_along_axis(w,(ix('s0')+i)[...,None],(1-u)[...,None],-1);k=np.minimum(i+1,CH-1);w2=np.zeros_like(w);np.put_along_axis(w2,(ix('s0')+k)[...,None],u[...,None],-1);return w+w2
b['w']=wy(b['P']);at={'body':V(0,0,Z0)};at.update({'s%d'%i:V(0,ys(i),Z0) for i in range(CH)})
ang=lambda q:q[:,2]/(np.hypot(q[:,0],q[:,2])+1e-9)
def col(q,n_):c=ang(q);m=noise(q,1.4,3)*.18;C=mixc(np.tile(AZ,(len(q),1)),NV,ss(.05,.85,c+m)*.85);C=mixc(C,CY,ss(-.05,-.5,c+m)*.8);return mixc(C,GO,(np.random.default_rng(2).random(len(q))<.05)*.9)
# head: the picture's, looking ahead, jaw a little open; the jaw has a bone of its own
hat=V(0,y0-.78,Z0+.16);Rm=heads.rotm(0,-.04);S_=2.0;OP=.16
scol=lambda q,n_:mixc(mixc(np.tile(AZ,(len(q),1)),NV,ss(.02,.16,q[:,2])*.8),GO,(np.random.default_rng(4).random(len(q))<.06)*.9);paint_=lambda q,n_=None:mixc(np.tile(NV,(len(q),1)),IV*.9,ss(-.06,-.11,q[:,2]))
with Cap(heads,drake) as cp:_,pl=drake.drake_head(hat,Rm,S_,paint_,IV,srgb('#ffc834'),scol,'x',(GO,GO),open_=OP,power=3.2)
def headparts(cp,rt=(.10,.14)):
    H=[q for q in cp.L if q['name']=='dskin'];inv=lambda P:(P-hat)@Rm/S_;o=[]
    for q,ra,bn in((H[0],rt[0],'head'),(H[1],rt[1],'jaw')):
        R=inv(q['P']) if bn=='head' else cp.S[1]['b']['R'];A,T=thin(R,q['T'],ra);P=A if bn=='head' else drake.turn_jaw(A,OP);o.append(dict(R=A,P=P@(Rm*S_).T+hat,T=T,w=W1(len(A),bn),dens=1.5))
    return o
up_,lo_=headparts(cp);sol.caught(cp,'head',skip=('dskin','ball','rim','iris','pup','brow','dn'),ratio=dict(pal=1,flo=1),jaw='jaw')
def drake_eyes(iris,power):
    for q in(-1,1):c=V(.128*q,-.190,.055);nn=V(.92*q,-.52,.14);nn/=np.linalg.norm(nn);sol_eye(sol,pl(c)[0],Rm@nn,Rm@V(0,-1,0),.062*S_,iris,'head',tilt=.50,off=.62,slit=True,lid=-.16,power=power)
drake_eyes(srgb('#ffb41c'),1.);at['head']=pl(V(0,.12,-.02))[0];at['jaw']=pl(V(0,.04,-.05))[0]
# legs
legs=[];LP={}
for nm,i,q,K_,F_ in(('l0r',3.35,-1,V(-.62,.30,-.42),V(-.66,-.20,-1.0)),('l0l',3.35,1,V(.62,.30,-.42),V(.66,-.20,-1.0)),('l1r',13.2,-1,V(-.55,-.40,-.42),V(-.60,.12,-1.0)),('l1l',13.2,1,V(.55,-.40,-.42),V(.60,.12,-1.0))):
    a=V(.26*q,ys(i),Z0-.16);g,*_=drake.tube_body(spl([a,a+K_*V(.75,1,1),a+F_*V(.75,1,1)],16),np.interp(np.linspace(0,1,16),[0,.25,.5,.6,1],[.20,.17,.11,.115,.075]),12);g['w']=W1(len(g['P']),nm);legs.append(g);at[nm]=a;ft=a+F_*V(.75,1,1);kn=a+K_*V(.75,1,1);LP[nm]=(a,kn,ft);d=ft-kn;d/=np.linalg.norm(d);x=np.cross(d,V(0,1,.3));x/=np.linalg.norm(x);y=np.cross(d,x)
    for cx,cy in((-1,.25),(-.35,.6),(.35,.6),(1,.25),(0,-.9)):e=x*cx+y*cy;p1=ft+d*.10+e*.15;p2=ft+d*.26+e*.20;sol.tube(np.array([ft,p1,p2]),np.array([.065,.055,.045]),NV*1.2,nm,k=6,rough=.35);sol.tube(np.array([p2-d*.02,p2+d*.08+e*.01,ft+d*.42+e*.11]),np.array([.042,.026,.003]),srgb('#ffd98a')*.8,nm,k=6,rough=.2,metal=.4)
sk=Skin([b,up_,lo_]+legs,size=3072);ao=lambda q:np.clip(.78+.30*q['n'][:,2],.48,1.1);bk=lambda q,n_:np.tile(V(0,1,0),(len(q),1))
sk.base(lambda a,n_,p,m:mixc(NV*.5+0*a,IV,ss(-.60,-.72,ang(a))),0);sk.base(lambda a,n_,p,m:mixc(paint_(a),srgb('#5a0f18'),ss(-.3,-.7,n_[:,2])*(np.abs(a[:,0])<.10)*(a[:,1]>-.74)*(a[:,1]<.05))*np.clip(.8+.3*m[:,2],.5,1.1)[:,None],1);RD=srgb('#5a0f18');sk.base(lambda a,n_,p,m:mixc(mixc(NV*1.+0*a,IV,ss(-.10,-.13,a[:,2])),RD,ss(.2,.6,n_[:,2])*(np.abs(a[:,0])<.085)*(a[:,1]>-.76)),2)
for k in range(4):sk.base(lambda a,n_,p,m:NV*.6+0*a,3+k)
sk.scales(0,9000,lambda q:np.interp(q[:,1]/tot,[0,.1,.4,.8,1],[.12,.15,.19,.12,.05]),bk,col,weight=lambda q:(ang(q)>-.68)*1.,seed=1,gap=.56,ao=ao)
sk.scales(1,3500,lambda q:.034+.030*ss(-.45,.1,q[:,1]),lambda q,n_:np.column_stack([np.sign(q[:,0])*.25,np.ones(len(q)),0*q[:,0]+.10]),scol,weight=lambda q:(q[:,2]>-.10)*1.,seed=2,gap=.60,ao=ao);sk.scales(2,900,lambda q:.034+.018*ss(-.45,.1,q[:,1]),bk,scol,weight=lambda q:(np.abs(q[:,0])>.055)*(q[:,2]<-.115)*1.,seed=3,gap=.60,ao=ao)
for k in range(4):sk.scales(3+k,700,lambda q:np.full(len(q),.085),bk,lambda q,n_:mixc(np.tile(AZ,(len(q),1)),GO,(np.random.default_rng(2).random(len(q))<.08)*.9),seed=8+k,gap=.56,ao=ao)
sk.save(OUT+'drag.png',out=2048)
# belly plates
for y in np.arange(y0-.2,END-.6,.24):
    i=np.argmin(abs(Y-y));R0=Rr[i];w=np.linspace(-.80,.80,7);A=pi+w;a_=W[i][None]+(np.sin(A)[:,None]*V(1,0,0)+np.cos(A)[:,None]*V(0,0,1))*R0*1.01;c_=a_+V(0,.30,0);c_=W[i][None]+V(0,.30,0)+(np.sin(A)[:,None]*V(1,0,0)+np.cos(A)[:,None]*V(0,0,1))*R0*1.09;Z=np.vstack([a_,c_]);f=[[k,k+1,8+k,7+k] for k in range(6)];sol.add(Z,f,np.vstack([np.tile(IV*.45,(7,1)),np.tile(mixc(IV[None],GO[None],[.45])[0],(7,1))]),wy(Z),rough=.35)
def branch(Wy,r0,r1,k=7):n_=len(Wy);u=np.linspace(0,1,n_);sol.tube(Wy,r0+(r1-r0)*u,grad(u,(0,srgb('#7a4c12')),(1,srgb('#ffe09a')*.9)),'head',k=k,rough=.25,metal=.5)
for q in(-1,1):
    M_=spl([V(.105*q,.0,.16),V(.19*q,.12,.40),V(.31*q,.30,.62),V(.36*q,.42,.92),V(.27*q,.50,1.24)],14);branch(pl(M_),.080,.010,8)
    for i,d,l in((3,V(.10*q,-.35,.55),.26),(7,V(.65*q,.25,.45),.26),(10,V(-.25*q,-.25,.85),.24)):p=M_[i];branch(pl(spl([p,p+d*l*.5,p+d*l*1.1+V(0,0,.03)],6)),.044,.006,6)
    o=V(.085*q,-.72,.0);sol.tube(pl(spl([o,o+V(.22*q,-.10,.06),o+V(.45*q,.05,.18),o+V(.60*q,.38,.05),o+V(.62*q,.85,-.10),o+V(.80*q,1.30,.04)],18)),np.linspace(.028,.005,18),GO*.85,'head',k=5,rough=.25,metal=.8)
# mane, crest, beard, tuft
L=[];M0,M1,M2=srgb('#06183f'),srgb('#2c82cc')*.85,srgb('#c8ecff')*.8;cc=lambda t:grad(t,(0,M0),(.45,M1),(1,M2))[None];gl=lambda t:(ss(.5,1.,t)*.55)[None];G=[];N_=[]
for k in range(230):a=r.uniform(-2.6,2.6);p=pl(V(sin(a)*.19,.10+.14*r.random(),.02+cos(a)*.17))[0];d=Rm@V(sin(a)*.85,.35,cos(a)*.7+.05);l=r.uniform(.7,1.35);G.append(spl([p-d*.05,p+d*.28*l,p+d*.46*l+V(0,.34,0)*l,p+d*.44*l+V(0,.92,-.02)*l+r.normal(size=3)*.06,p+d*.34*l+V(0,1.35,-.10)*l+r.normal(size=3)*.10],8));N_.append(d+V(0,-.4,0))
t=np.linspace(0,1,8);X=np.array(G);L.append(strips(X,np.array(N_),r.uniform(.20,.33,len(X)),(4,8),cc(t),W1(len(X),'head'),wave=1.7,glow=gl(t),twist=.7))
G=[];Wd=[];t5=np.linspace(0,1,6)
for k in range(330):v=r.uniform(.045,.985);i=int(v*(n-1));l=np.interp(v,[0,.1,.4,.85,1],[.62,.68,.52,.48,.7])*r.uniform(.75,1.2);p=W[i]+V(r.normal()*Rr[i]*.08,0,Rr[i]*.93);G.append(spl([p,p+V(0,.14,.40)*l,p+V(0,.55,.66)*l,p+V(r.normal()*.10,1.10,.66)*l],6));Wd.append(.26*l/.55)
X=np.array(G);L.append(strips(X,np.tile(V(0,-.6,1),(len(X),1)),np.array(Wd)*.9,(0,8),cc(t5),wy(X),wave=1.2,glow=gl(t5),twist=1.1,seed=5))
G=[]
for k in range(80):l=r.uniform(.8,1.7);p=W[-8]+r.normal(size=3)*.03;d=V(0,1,0);s=r.normal(size=3)*V(1,.2,1);G.append(spl([p,p+d*.35*l+s*.10,p+d*.8*l+s*.24,p+d*1.25*l+s*.34+V(0,0,.12)],8))
X=np.array(G);L.append(strips(X,np.tile(V(.4,0,1),(len(X),1)),r.uniform(.16,.27,len(X)),(4,8),cc(t),wy(X),wave=2.,glow=gl(t),twist=1.4,seed=6))
G=[]
for k in range(34):a=r.uniform(-1,1);p=pl(drake.turn_jaw([V(.055*a,-.62+.35*abs(a)*r.random(),-.18)],OP))[0];l=r.uniform(.4,.75);G.append(spl([p,p+V(0,.05,-.32)*l,p+V(0,.30,-.72)*l,p+V(r.normal()*.05,.85,-.90)*l],8))
X=np.array(G);L.append(strips(X,np.tile(V(1,0,0),(len(X),1)),r.uniform(.11,.18,len(X)),(4,8),cc(t),W1(len(X),'jaw'),wave=1.5,glow=gl(t),twist=1.4,seed=7))
G=[];bw=[]
for nm,(a,kn,ft) in LP.items():
    for k in range(16):l=r.uniform(.5,1.);s=r.normal(size=3);G.append(spl([kn+s*.03,kn+V(0,.16,.02)*l+s*.05,kn+V(0,.48,.04)*l+s*.09,kn+V(0,.82,.0)*l+s*.13],8));bw.append(W1(1,nm)[0])
X=np.array(G);L.append(strips(X,np.tile(V(1,0,.5),(len(X),1)),r.uniform(.12,.20,len(X)),(4,8),cc(t),np.array(bw),wave=1.5,glow=gl(t),twist=1.4,seed=8))
# the pearl: held under the chin
c=pl(drake.turn_jaw([V(0,-.30,-.42)],OP))[0];u,w=np.meshgrid(np.linspace(0,pi,10),np.linspace(0,tau,15));S=np.stack([np.sin(u)*np.cos(w),np.sin(u)*np.sin(w),np.cos(u)],-1).reshape(-1,3);I=np.arange(150).reshape(15,10);sol.add(S*.20+c,np.stack([I[:-1,:-1],I[:-1,1:],I[1:,1:],I[1:,:-1]],-1).reshape(-1,4),srgb('#4a9ce0'),'jaw',rough=.1,glow=.55)
write('drag',.60,sk,L,sol,at,{'feet':[],'saddle':V(0,ys(5)-.10,Z0+.50),'tip':[0,-.05,-1.1],'ride':'s5','chain':CH},kind='snake')
