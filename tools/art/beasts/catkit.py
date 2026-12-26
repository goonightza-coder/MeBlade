from herd import *
from cat_ import cat_edit,cat_flow,cat_len,stripes,hd
from heads import tiger_paint,place
def catbase(pose,cut=True):
    fresh(1);b=load('Wolf',cat_edit,pose);R=b['R'];rm=R[b['T']].mean(1);keep=~((rm[:,1]<-1.72)&(rm[:,2]>1.62));b['w']=wide(b['w']);w=b['w'];z=b['P'][:,2]
    for q in 'lr':
        i,j,k=[BONES.index('f%s%s'%(q,c)) for c in'abc'];t=1-ss(.42,.60,z);m=w[:,j]+w[:,k];w[:,k]=m*t;w[:,j]=m*(1-t);u=ss(1.02,1.22,z);m=w[:,i]+w[:,j];w[:,i]=m*u;w[:,j]=m*(1-u)
    b['T']=b['T'][keep];return b
def catat(b,hc):
    B_=b['bones'];at={'body':V(0,-.10,1.62),'hip':V(0,.10,1.66),'chest':V(0,-.30,1.60),'n1':B_['Neck1'][0],'n2':B_['Neck2'][0],'n3':B_['Neck3'][0],'head':hc+V(0,.10,-.05),'t1':B_['Tail1'][0],'t2':B_['Tail3'][0],'t3':B_['Tail4'][0],'t4':B_['Tail6'][0],'t5':B_['Tail7'][0]};feet=[]
    for s_,q in(('l',1),('r',-1)):
        at['f%sa'%s_]=V(.29*q,-1.02,1.62);at['f%sb'%s_]=V(.33*q,-.84,1.10);at['f%sc'%s_]=V(.33*q,-.98,.50);at['h%sa'%s_]=V(.31*q,.62,1.68);at['h%sb'%s_]=V(.34*q,.38,1.22);at['h%sc'%s_]=V(.34*q,1.16,.74)
    for k,x,y in(('fr',-.335,-1.06),('fl',.335,-1.06),('hr',-.335,.98),('hl',.335,.98)):feet.append([k,V(x,y,0)])
    return at,feet
def head(hc,pitch,S_,paint,iris,ruff,nose,power,earc,sol,ratio=.16,tilt=.40):
    """the head of the picture: skin for the painter, the rest as small solid parts"""
    Rm=heads.rotm(0,pitch)
    with Cap() as c:heads.cat_head(hc,Rm,S_,paint,srgb(iris),ruff=ruff,nosec=nose,power=power,earc=earc)
    sk=[q for q in c.L if q['name']=='hskin'][0];f=[q for q in c.F if q['name']=='hcoat'][0];R0=f['b']['R'];R,T=thin(R0,f['b']['T'],ratio);P=place(R,hc,Rm,S_);sol.caught(c,'head',skip=('hskin','ear','ball','rim','iris','pup','lid','lid2','lidskin','tear'),ratio=dict(nose=.03))
    for q in(-1,1):nn=V(.42*q,-1,.10);sol_eye(sol,place(np.array([V(.130*q,-.262,.040)]),hc,Rm,S_)[0],Rm@(nn/np.linalg.norm(nn)),Rm@V(-q,0,0),.050*S_,srgb(iris),'head',tilt=tilt,off=.80)
    ears=[]
    for q in c.L:
        if q['name']=='ear':
            Z=q['P'];g=[k for k in np.arange(9*13).reshape(9,13)[::2,::3].ravel()];ix=np.arange(5*5).reshape(5,5);F=np.stack([ix[:-1,:-1],ix[:-1,1:],ix[1:,1:],ix[1:,:-1]],-1).reshape(-1,4);Z=Z[g];n=normals(Z,tri(F));fw=np.sign((n@(Rm@V(0,-1,0))).mean());v=np.repeat(np.linspace(0,1,5),5)[:,None];ears.append((Z,n*fw,v))
            sol.add(Z+n*fw*.006*S_,F if fw>0 else tri(F)[:,::-1],mixc(np.tile(srgb('#c79a98')*.55,(25,1)),srgb('#2a1a22'),np.exp(-(v[:,0]/.45)**2)),'head',rough=.8);sol.add(Z-n*fw*.006*S_,F if fw<0 else tri(F)[:,::-1],srgb(earc)*(1-v)+paint(np.tile(V(.1,0,.28),(len(Z),1)),None)*v*.6,'head',rough=.8)
    return dict(R=R,P=P,T=T,w=W1(len(P),'head'),dens=1.35),f,ears,(lambda q:place(np.atleast_2d(q),hc,Rm,S_)),Rm
def earfur(ears,c0,c1,S_,seed=5,n=44,l=.060):
    r=np.random.default_rng(seed);X=[];N=[];C=[]
    for Z,n_,v in ears:
        G=Z.reshape(5,5,3);rim=np.vstack([G[:,0],G[-1,1:],G[::-1,-1][1:]]);W=spl(rim,60);c=Z.mean(0);up=G[-1].mean(0)-G[0].mean(0);up/=np.linalg.norm(up)
        for k in range(n):p=W[int(r.uniform(3,57))];d=(p-c);d/=np.linalg.norm(d);d=d*.7+up*.5+n_.mean(0)*r.uniform(-.2,.6);L=l*S_*r.uniform(.7,1.3);o=p-n_.mean(0)*.034*S_;X.append(np.stack([o-d*L*.8,o+d*L*.15,o+d*L*.8+V(0,.15,0)*L]));N.append(n_.mean(0)*(1 if k%2 else -1));C.append(np.stack([c0,c0,c1]))
    return strips(np.array(X),np.array(N),.040*S_,(0,4),np.array(C),W1(len(X),'head'),wave=.2,twist=.2)
def tips(b,sel,q):P=b['P'][np.unique(b['T'])];m=(P[:,2]<.16)&(P[:,0]*q>0)&((P[:,1]<-.4) if sel else (P[:,1]>.2)&(P[:,1]<1.6));return V(P[m,0].mean(),P[m,1].min()+.015,0)
def clawed(b,sol,col=(.02,.02,.03),n=4,wide_=.12,z=.075,R_=.022,L=.10):
    for bn,q,f in(('flc',1,1),('frc',-1,1),('hlc',1,0),('hrc',-1,0)):
        p=tips(b,f,q)
        for k in range(n):u=(k-(n-1)/2);o=p+V(u*2*wide_/(n-1),.035*abs(u),z);sol.tube(np.array([o+V(0,.03,0),o+V(0,-L*.55,-.004),o+V(0,-L,-z*.75)]),np.array([R_,R_*.6,.002]),col,bn,k=6,rough=.25)
