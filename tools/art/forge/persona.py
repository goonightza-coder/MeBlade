"""One person, any clothes: the same face, hair and skin inside every outfit."""
import sys,warnings;warnings.filterwarnings('ignore')
import human
from human import *;from forge import *;from skin import *
import tank,others,sets,items,skin
from sets import At,face,wear
import items2,sets2
def mixr(sex,races,muscle,weight,age='young'):
    m={}
    for r,w in races.items():
        for k,v in macro(sex,age,r,muscle,weight).items():m[k]=m.get(k,0)+v*w
    return m
def lr(d):
    o={}
    for k,v in d.items():
        if '/r-' in k:o[k]=v;o[k.replace('/r-','/l-')]=v
        else:o[k]=v
    return o
P={
 'aria':dict(sex='female',morph=[{'asian':.55,'caucasian':.45},.15,-.35],face={'breast/breast-point-decr':1.,'eyes/r-eye-scale-incr':1.,'eyes/r-eye-height2-incr':.4,'nose/nose-scale-horiz-decr':.6,'nose/nose-scale-vert-decr':.25,'nose/nose-scale-depth-decr':.2,'chin/chin-width-decr':.9,'chin/chin-height-decr':.25,'head/head-oval':.5,'head/head-age-decr':.25,'mouth/mouth-scale-horiz-decr':.25,'mouth/mouth-angles-up':.25,'mouth/mouth-lowerlip-volume-incr':.45,'mouth/mouth-upperlip-volume-incr':.25},
   paint=dict(tone=(.80,.61,.525),lip=(.76,.32,.33),brow=(.13,.08,.07),browth=1.05,barch=.0085,red=.9,lid=.35,scalp=1.,scalpcol=(.10,.055,.045),seed=31,lashes=1.9),hair='long',hc=[[.030,.014,.012],[.165,.075,.052]],iris=[.36,.19,.08],skin=[.76,.57,.48]),
 'kael':dict(sex='male',morph=[{'asian':.40,'caucasian':.60},.50,-.10],face={'chin/chin-width-incr':.15,'chin/chin-prominent-incr':.3,'nose/nose-scale-horiz-decr':.2,'eyes/r-eye-scale-incr':.30,'cheek/r-cheek-bones-incr':.4,'eyebrows/eyebrows-trans-down':.25},
   paint=dict(tone=(.76,.565,.465),lip=(.64,.36,.32),brow=(.07,.05,.045),browth=1.25,barch=.004,red=.7,lid=.30,scalp=1.,scalpcol=(.045,.035,.04),beard=.12,beardcol=(.10,.07,.06),seed=33,lashes=1.),hair='swept',hc=[[.012,.010,.013],[.075,.062,.075]],iris=[.16,.30,.42],skin=[.69,.50,.40]),
 'lyra':dict(sex='female',morph=[{'caucasian':.8,'asian':.2},.35,-.30],face={'breast/breast-point-decr':1.,'eyes/r-eye-scale-incr':.85,'eyes/r-eye-corner1-up':.35,'nose/nose-scale-horiz-decr':.55,'nose/nose-scale-vert-decr':.15,'chin/chin-width-decr':.75,'head/head-oval':.4,'mouth/mouth-angles-up':.2,'cheek/r-cheek-bones-incr':.5,'mouth/mouth-lowerlip-volume-incr':.3,'mouth/mouth-upperlip-volume-incr':.3},
   paint=dict(tone=(.81,.63,.55),lip=(.74,.34,.33),brow=(.27,.17,.10),browth=1.15,barch=.0075,red=1.0,lid=.35,scalp=1.,scalpcol=(.62,.50,.36),seed=35,lashes=1.7),hair='pony',hc=[[.30,.185,.085],[.92,.74,.48]],iris=[.12,.42,.55],skin=[.77,.59,.51]),
 'dorn':dict(sex='male',morph=[{'african':.75,'caucasian':.25},.85,.25],face={'chin/chin-width-incr':.5,'head/head-square':.4,'forehead/forehead-trans-forward':.2},
   paint=dict(tone=(.44,.275,.20),lip=(.42,.23,.20),brow=(.04,.03,.03),browth=1.3,red=.40,lid=.25,scalp=1.,scalpcol=(.035,.028,.028),beard=1.,beardcol=(.035,.028,.028),seed=37,lashes=1.1),hair='knot',hc=[[.010,.008,.008],[.050,.038,.034]],iris=[.20,.10,.04],skin=[.37,.225,.16]),
}
def var(base,name,**k):
    p={a:(dict(b) if isinstance(b,dict) else b) for a,b in P[base].items()};p['paint'].update(k.pop('paint',{}));p['face'].update(k.pop('face',{}));p.update(k);P[name]=p
var('aria','a2',hair='bob',hc=[[.10,.018,.014],[.52,.12,.085]],iris=[.30,.42,.16],paint=dict(scalpcol=(.30,.08,.06),brow=(.20,.07,.05),seed=41))
var('lyra','a3',hair='wavy',hc=[[.11,.052,.026],[.50,.29,.15]],iris=[.33,.19,.08],paint=dict(scalpcol=(.28,.17,.11),brow=(.16,.09,.06),seed=42),face={'nose/nose-hump-incr':.2,'mouth/mouth-scale-horiz-incr':.2})
var('aria','a4',hair='braid',hc=[[.34,.35,.42],[.95,.97,1.0]],iris=[.45,.25,.75],paint=dict(tone=(.80,.63,.57),scalpcol=(.72,.72,.78),brow=(.40,.38,.42),seed=43),skin=[.76,.59,.52])
var('kael','b2',hair='short',hc=[[.22,.12,.05],[.80,.56,.30]],iris=[.14,.36,.24],paint=dict(tone=(.80,.62,.53),scalpcol=(.50,.37,.23),brow=(.28,.18,.10),beard=.0,seed=44),face={'head/head-square':.4,'eyes/r-eye-scale-decr':.0,'nose/nose-hump-incr':.4},skin=[.73,.56,.46])
var('kael','b3',hair='long',hc=[[.30,.31,.35],[.92,.94,.98]],iris=[.60,.10,.08],paint=dict(tone=(.78,.62,.56),scalpcol=(.68,.68,.72),brow=(.36,.35,.38),beard=.0,seed=45),face={'chin/chin-width-decr':.4,'head/head-oval':.4},skin=[.72,.57,.51])
var('dorn','b4',hair='short',hc=[[.008,.007,.007],[.045,.036,.032]],paint=dict(tone=(.62,.41,.30),beard=.45,brow=(.05,.035,.03),seed=46),morph=[{'african':.3,'caucasian':.4,'asian':.3},.5,.0],skin=[.55,.36,.26],iris=[.26,.13,.05])
PAINT={
 'aria':dict(tone=(.93,.78,.71),lip=(.86,.46,.47),brow=(.11,.07,.065),shadow=(.62,.42,.40),blush=(.95,.50,.48)),
 'a2':dict(tone=(.94,.79,.72),lip=(.84,.40,.38),brow=(.30,.12,.09),shadow=(.66,.46,.38),blush=(.96,.50,.44),freck=.0),
 'lyra':dict(tone=(.94,.80,.73),lip=(.88,.52,.51),brow=(.42,.29,.18),shadow=(.70,.52,.50),blush=(.97,.55,.52)),
 'a3':dict(tone=(.92,.76,.67),lip=(.84,.46,.43),brow=(.21,.12,.08),shadow=(.62,.45,.38),blush=(.94,.52,.46)),
 'a4':dict(tone=(.94,.81,.76),lip=(.86,.50,.53),brow=(.46,.44,.50),shadow=(.60,.42,.58),blush=(.96,.55,.58)),
 'kael':dict(tone=(.81,.62,.51),lip=(.70,.42,.38),brow=(.060,.045,.045),shadow=(.66,.46,.40),beard=.0),
 'b2':dict(tone=(.84,.66,.55),lip=(.73,.45,.41),brow=(.34,.22,.13),shadow=(.70,.50,.42),beard=.0),
 'b3':dict(tone=(.85,.69,.62),lip=(.72,.44,.44),brow=(.44,.43,.47),shadow=(.62,.46,.50),beard=.0),
 'dorn':dict(tone=(.455,.312,.240),lip=(.40,.235,.205),brow=(.030,.022,.022),shadow=(.62,.44,.38),blush=(.80,.45,.38),beard=1.1,beardcol=(.030,.024,.024)),
 'b4':dict(tone=(.65,.465,.360),lip=(.58,.34,.30),brow=(.040,.030,.028),shadow=(.64,.45,.38),blush=(.86,.50,.42),beard=.25,beardcol=(.05,.035,.03))}
for a,b in PAINT.items():
    q={k:v for k,v in P[a]['paint'].items() if k in('scalpcol','seed')};q.update(b);P[a]['paint']=q
# ------------------------------------------------------------------ hair
def card(F,mat,pts,nrm,wd,tint,lane,r,tw=.22,taper=.60,W='head',lanes=4):
    """a strip of strands along a path"""
    P=np.asarray(pts);n=len(P);T=np.gradient(P,axis=0);T/=np.maximum(np.linalg.norm(T,axis=1,keepdims=True),1e-9);nv=nrm-T*(nrm*T).sum(1,keepdims=True);nv/=np.maximum(np.linalg.norm(nv,axis=1,keepdims=True),1e-9);b=np.cross(T,nv);a=r.normal(0,tw);b=b*np.cos(a)+nv*np.sin(a)
    t=np.linspace(0,1,n);k=(wd*np.where(t<.16,.30+4.4*t,1)*(1-(1-taper)*t**2))[:,None];G=np.stack([P-b*k/2-nv*wd*.06,P+nv*wd*.10,P+b*k/2-nv*wd*.06],1)
    u=np.array([lane/lanes+.012,(lane+.5)/lanes,(lane+1)/lanes-.012]);uv=np.stack([np.broadcast_to(u,(n,3)),np.repeat(np.linspace(.002,.995,n)[:,None],3,1)],-1);I=np.arange(n*3).reshape(-1,3);Q=np.concatenate([np.stack([I[:-1,q],I[:-1,q+1],I[1:,q+1],I[1:,q]],-1) for q in(0,1)])
    C=np.ones((n*3,4));C[:,1]=0;C[:,2]=tint;NN=np.stack([nv-b*.42,nv,nv+b*.42],1);NN/=np.linalg.norm(NN,axis=2,keepdims=True);w0=F.W(W) if not callable(W) else None
    F.m.add(mat,G.reshape(-1,3),Q,uv.reshape(-1,2),np.broadcast_to(w0,(n*3,17)).copy() if w0 is not None else np.repeat(W(P),3,0),N=NN.reshape(-1,3),C=C)
class Shell:
    """the head and shoulders as something hair can lie on"""
    def __init__(s,F,o):
        from scipy.spatial import cKDTree
        s.col,V,N=F.head_shell();ear=(np.abs(V[:,0])>.066)&(np.abs(V[:,1]-o.ey+.018)<.040)&(V[:,2]<o.ez+.115)&(V[:,2]>o.ez+.02);V=V[~ear];N=N[~ear];s.V,s.N=V,N;s.kd=cKDTree(V)
    def at(s,q):
        d,i=s.kd.query(q,k=6);w=1/(d+.004);w/=w.sum(-1,keepdims=True);n=(s.N[i]*w[...,None]).sum(-2);n/=np.linalg.norm(n,axis=-1,keepdims=True);c=(s.V[i]*w[...,None]).sum(-2);return ((q-c)*n).sum(-1),n
def comb(S,R,force,L,seg,lift,stick=.03,inert=.55,wave=0.,seed=0,free=None):
    """many strands at once: they follow the force along the skin, and hang free where the skin falls away"""
    r=np.random.default_rng(seed);n=len(R);q=R.copy();h,N=S.at(q);q=q+N*(lift*.4-h)[:,None];ds=(L/seg)[:,None];pts=[q.copy()];nr=[N];d=np.zeros_like(q);ph=r.uniform(0,6.3,n);on=np.ones(n,bool)
    for k in range(seg):
        t=(k+1)/seg;f=force(q,t,pts[0]);f=f/np.maximum(np.linalg.norm(f,axis=1,keepdims=True),1e-6);d=d*inert+f*(1-inert) if k else f;h,N=S.at(q)
        tan=d-N*np.minimum((d*N).sum(1,keepdims=True),0 if free is not None and t>free else 9) if False else d-N*(d*N).sum(1,keepdims=True)
        tan/=np.maximum(np.linalg.norm(tan,axis=1,keepdims=True),1e-6);dn=d/np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-6);dd=np.where(on[:,None],tan,dn)
        if wave:sd=np.cross(dd,N);dd=dd+sd*(np.sin(ph+t*9)*wave)[:,None];dd/=np.linalg.norm(dd,axis=1,keepdims=True)
        q=q+dd*ds;h,N=S.at(q);lf=lift if np.ndim(lift)==0 else lift
        g=lf*(.5+.5*min(1,t*4));out=h-g;leave=(out>.010)|(~on&(out>.002));low=(N*[0,1,0]).sum(1)<-.25;on=~(leave|low)|(h<g);q=np.where(on[:,None],q-N*out[:,None],q);bad=h<g;q=np.where(bad[:,None],q-N*out[:,None],q);d=dd;pts.append(q.copy());nr.append(N.copy())
    return np.stack(pts,1),np.stack(nr,1)
def lay(F,mat,P,N,w,r,tint=(.75,1.15),**k):
    # bigger strips below, finer ones above
    for i in range(len(P)):
        c=gaussian_filter1d(P[i],1.0,axis=0,mode='nearest');c[0]=P[i,0];card(F,mat,c,gaussian_filter1d(N[i],1.5,axis=0,mode='nearest'),(w[i] if np.ndim(w) else w)*r.uniform(.8,1.2),r.uniform(*tint),r.integers(0,4),r,**k)
def scalp_pts(S,o,r,n,front=0.,low=0.):
    V=S.V;x,y,z=np.abs(V[:,0]),V[:,1],V[:,2];k=((y+.6*np.clip(z-o.ez-.02,-.02,.05)>o.ey+.0605+front)|((z>o.ez+.080)&(y>o.ey-.052-low))|((x>.058)&(y>o.ey+.018)&(z>o.ez+.045)))&(y>o.ey-.06-low);A=V[k];B=S.N[k]
    i=r.integers(0,len(A),n*6);a=A[i]+r.normal(0,.0055,(n*6,3));h,N=S.at(a);a=a-N*h[:,None];ok=(a[:,1]+.6*np.clip(a[:,2]-o.ez-.02,-.02,.05)>o.ey+.0565+front)|(a[:,2]>o.ez+.045);a=a[ok];N=N[ok];pick=[0];d=np.full(len(a),9.)
    for _ in range(min(n,len(a))-1):d=np.minimum(d,np.linalg.norm(a-a[pick[-1]],axis=1));pick.append(int(d.argmax()))
    return a[pick],N[pick]
def hair(F,o,h,style):
    r=np.random.default_rng(7);S=Shell(F,o);nm=lambda a:np.linalg.norm(a,axis=1,keepdims=True)
    F.suit('cap',lambda c,W:(W[:,2]>.5)&((c[:,1]+.6*np.clip(c[:,2]-o.ez-.02,-.02,.05)>o.ey+(.0615 if style in('long','bob','wavy') else .0715))|((c[:,2]>o.ez+.090)&(c[:,1]>o.ey-.048))|((np.abs(c[:,0])>.062)&(c[:,1]>o.ey+.028)&(c[:,2]>o.ez+.055))),off=.0016,it=1)
    tie=lambda K,ax,R_=.018,th=.0065:F.tube('tie',K+R_*(np.cos(np.linspace(0,TAU,18,endpoint=False))[:,None]*ax[0]+np.sin(np.linspace(0,TAU,18,endpoint=False))[:,None]*ax[1]),th,F.W('head'),closed=True,sides=8)
    if style in('long','bob','wavy'):
        hn=h.B['head'][1,3];end=dict(long=.34,bob=.150,wavy=.33)[style];px=.014;wv=dict(long=.05,bob=.05,wavy=.10)[style]
        def force(q,t,q0):
            s=np.where(q0[:,0]>px,1.,-1.);top=np.clip((q[:,1]-o.ey-.055)/.045,0,1);back=np.clip((q0[:,2]-o.ez-.055)/.05,0,1);f=np.stack([s*top*1.3*(1-.45*back),-.45-.6*(1-top),.50*top*back+.30*np.clip((q0[:,2]-o.ez)/.05,0,1)*top],1);fb=(q0[:,2]<o.ez+.050);edge=(np.abs(q0[:,1]-o.ey-.066)<.012)&fb;face=fb&(q[:,2]<o.ez+.050)&(q[:,1]<o.ey+.072)&(np.abs(q[:,0])<.068);f[:,0]+=s*np.where(face,2.2 if style!='wavy' else 3.6,0);f[:,0]+=s*np.where(edge&(q[:,1]>o.ey+.02)&(np.abs(q[:,0])<.070),1.3,0);f[:,2]+=np.where(fb&(q[:,1]<o.ey+.055),.42,0)*(q[:,2]<o.ez+.060)
            sh=(q[:,1]<hn+.030)&(np.abs(q[:,0])>.050);z=np.where(fb|(q0[:,2]<o.ez+.085),-1.,1.);f[:,2]+=np.where(sh,z*1.25,0);f[:,0]-=np.where(sh,s*.75,0);f[:,0]-=s*np.where((t>.5)&(style=='bob'),.35,.0)*(1-top);return f
        # base cover, then a layer on top
        for lyr,(n,w,lo) in enumerate(((330,.030,.006),(330,.022,.011),(150,.013,.015))):
            R,_=scalp_pts(S,o,r,n);z=np.linspace(o.ez-.004,o.ez+.135,34);tp=np.stack([px+np.tile([-.003,.003],17)*(1+lyr),np.full(34,o.ey+.13),z],1);hh,N_=S.at(tp);
            for _ in range(4):tp=tp-N_*hh[:,None];tp[:,0]=px+np.tile([-.003,.003],17)*(1+lyr);hh,N_=S.at(tp)
            if style!='zz':
                fx=np.concatenate([np.linspace(-.058,.058,46)]*2);fe=np.stack([fx,o.ey+.0635+.006*np.cos(fx/.058*1.4)+np.repeat([0,.007],46),np.full(92,o.ez-.02)],1)
                for _ in range(5):hh,N_=S.at(fe);fe=fe-N_*hh[:,None]
                R=np.concatenate([R,fe])
            R=np.concatenate([R,tp]);lv=np.maximum(R[:,1]-(o.ey-end),.05);L=lv*r.uniform(.94,1.10,len(R))+.075*np.clip((R[:,1]-o.ey-.06)/.05,0,1);PP,NN=comb(S,R,force,L,11 if style=='bob' else 16,lo+r.uniform(0,.004,len(R)),wave=wv,seed=lyr);fr_=np.stack([S.at(PP[:,k_])[0]*(PP[:,k_,1]>o.ey-.09) for k_ in range(PP.shape[1])],1).max(1)<.042;fr_&=~((PP[:,-1,1]<hn-.03)&(np.abs(PP[:,-1,0])<.088)&(PP[:,-1,2]<o.ez+.07));PP,NN=PP[fr_],NN[fr_];lay(F,'hair',PP,NN,w,r,tint=((.62,.95),(.80,1.15),(.95,1.35))[lyr],taper=.7)
    elif style in('pony','knot','braid'):
        K={'pony':np.array([0,o.ey+.052,o.ez+.186]),'knot':np.array([0,o.ey+.122,o.ez+.120]),'braid':np.array([.0,o.ey-.030,o.ez+.168])}[style]
        def force(q,t,q0):
            v=K-q;d=nm(v);f=v/np.maximum(d,1e-4);
            if style=='braid':top=np.clip((q[:,1]-o.ey-.055)/.045,0,1)*(1-t);f=f+np.stack([np.where(q0[:,0]>.010,1.,-1.)*top*1.1,0*top,0*top],1)
            return f
        for lyr,(n,w,lo) in enumerate(((320,.024,.0035),(420,.015,.0055),(200,.008,.007))):
            R,_=scalp_pts(S,o,r,n);d=np.linalg.norm(R-K,axis=1);PP,NN=comb(S,R,force,d*1.16,12,lo+r.uniform(0,.002,len(R)),inert=.3,seed=lyr)
            e=np.linspace(0,1,13)[None,:,None]**3;PP=PP*(1-e)+(K+r.normal(0,.006,(len(R),1,3)))*e;lay(F,'hair',PP,NN,w,r,tint=((.62,.95),(.80,1.15),(.95,1.30))[lyr],taper=.55)
        if style=='pony':
            back=np.array([0,.25,.97]);tie(K+back*.004,(np.array([1.,0,0]),np.array([0,.97,-.25])));n=170;a=r.uniform(0,TAU,n);q=np.sqrt(r.random(n));ax=np.stack([np.cos(a)*q,np.sin(a)*q*.97,-np.sin(a)*q*.25],1);p=K+ax*.013;D=back+ax*.55;Lp=r.uniform(.36,.47,n);PT=[p];v=D/nm(D)
            for i in range(15):
                v=v+np.array([0,-.30,-.012]);v/=nm(v);p=p+v*(Lp/15)[:,None];hh,NN=S.at(p);p=np.where((hh<.018)[:,None],p+NN*(.018-hh)[:,None],p);PT.append(p.copy())
            PT=np.stack(PT,1);cx=PT.mean(0,keepdims=True);nv=PT-cx+np.array([0,.004,.012]);nv/=np.linalg.norm(nv,axis=2,keepdims=True);lay(F,'hair',PT,nv,.024,r,tint=(.65,1.25),taper=.5)
        elif style=='knot':
            tie(K+[0,-.002,0],(np.array([1.,0,0]),np.array([0,0,1.])),.016)
            for j in range(5):
                t=np.linspace(0,1,26);a=t*TAU*.9+j*TAU/5;rr=.026*np.sin(np.pi*np.clip(t*.92+.05,0,1))**.8;pp=K+np.stack([rr*np.cos(a),.002+.046*t,rr*np.sin(a)],-1);nv=np.stack([np.cos(a),0*a+.3,np.sin(a)],-1)
                for _ in range(5):card(F,'hair',pp+r.normal(0,.002,3)*[1,.6,1],nv,.022,r.uniform(.7,1.2),r.integers(0,4),r,taper=.8)
        else:
            pts=[K];
            for i in range(26):
                p=pts[-1]+np.array([.0025 if i<16 else 0,-.0165,-.002]);hh,N_=S.at(p[None]);p=p+N_[0]*(max(.017-hh[0],-.010));pts.append(p)
            pts=np.array(pts);t=np.linspace(0,1,150);C=np.stack([np.interp(t,np.linspace(0,1,27),gaussian_filter1d(pts[:,i],1.8)) for i in range(3)],-1);q=np.clip(1.2-.5*t,0,1);WB=lambda P_:np.stack([F.W({'head':a,'chest':1-a}) for a in np.clip(1-np.linspace(0,1,len(P_))*2.4,0,1)])
            for j in range(3):
                a=t*46+j*TAU/3;c=C+np.stack([.0165*np.sin(a)*q,0*t,.0095*np.sin(2*a)*q],-1);nv=np.stack([.35*np.sin(a),0*a,.9+.5*np.sin(2*a)],-1);F.tube('cap',c,.0118*q,WB(c),sides=7)
                for u in(-.8,-.3,.3,.8):sd=np.stack([np.sin(a+1.57)*0+u*.011*q,0*t,-np.abs(u)*.005*q+.0095*q],-1);card(F,'hair',c+sd,nv+np.array([u,0,0]),.013,r.uniform(.75,1.25),r.integers(0,4),r,tw=.1,taper=.9,W=WB)
            F.tube('tie',np.stack([C[141],C[147]]),.0125,F.W('chest'),sides=10);n=36;p=C[147]+r.normal(0,.003,(n,3));D=np.tile([0.,-1.,0.],(n,1))+r.normal(0,.16,(n,3));Q=np.stack([p+D*k_*.018 for k_ in range(5)],1);lay(F,'hair',Q,np.tile([0,0,1.],(n,5,1))+r.normal(0,.4,(n,1,3)),.014,r,W='chest')
        # a few strands left loose at the temples
        if style!='knot':
            sg=np.where(np.arange(18)%2==0,1.,-1.);R=np.stack([sg*r.uniform(.030,.062,18),o.ey+.075-r.uniform(0,.02,18),o.ez+r.uniform(.012,.030,18)],1);hh,N_=S.at(R);R=R-N_*hh[:,None]
            PP,NN=comb(S,R,lambda q,t,q0:np.stack([np.sign(q0[:,0])*(.7-.7*t),-.9+0*t*q[:,0],-.25+.3*t+0*q[:,0]],1),r.uniform(.12,.20,18),12,.010+r.uniform(0,.006,18),wave=.10,seed=9);lay(F,'hair',PP,NN,.0105,r,tint=(.9,1.35),taper=.35)
    elif style in('swept','short'):
        sw=style=='swept'
        for lyr,(n,w,lo) in enumerate(((360,.021,.003),(400,.017,.006),(200,.012,.010)) if sw else ((520,.0165,.0022),(620,.0120,.0045),(380,.0085,.0070))):
            R,_=scalp_pts(S,o,r,n);up=np.clip((R[:,1]-o.ey-.040)/.060,0,1);fr=np.clip((o.ez+.075-R[:,2])/.055,0,1);jit=r.normal(0,.22,(len(R),3))
            def force(q,t,q0):
                if sw:f=np.stack([.95*fr*up+.35*up*np.sign(q0[:,0]+.03),-.95*(1-up)-.15*fr,.85*(1-fr)*up+.45*(1-up)-.45*fr*up],1)
                else:f=np.stack([.2*np.sign(q0[:,0]),-.7*(1-up),-.9*up+.3*(1-up)],1)
                return f+jit
            L=(lerp(.034,.098,up)*(1+.30*fr*up) if sw else lerp(.018,.046,up))*r.uniform(.8,1.2,len(R));PP,NN=comb(S,R,force,L,8 if sw else 5,lo+(.017 if sw else .009)*up*r.uniform(.5,1.2,len(R)),inert=.5,wave=.10,seed=lyr);t=np.linspace(0,1,9 if sw else 6)[None,:,None]
            PP=PP+NN*(t*(1-t*.55)*(.030 if sw else .013)*(up*(.55+.7*fr))[:,None,None]);lay(F,'hair',PP,NN,w,r,tint=((.60,.95),(.80,1.2),(1.,1.5))[lyr],taper=.30)
FRINGE={'aria':1,'a2':1,'lyra':1,'a3':1,'a4':1}
def fringe(F,o,h,full=1.):
    """soft bangs: fine strands from the hairline over the forehead, longer at the sides"""
    r=np.random.default_rng(21);S=Shell(F,o)
    for lyr,(n,w,lo) in enumerate(((120,.0115,.0045),(150,.0085,.0075),(110,.0055,.0105))):
        x=r.uniform(-.060,.060,n);R=np.stack([x*.86,np.full(n,o.ey+.079)-.09*np.abs(x)**1.35+r.uniform(-.004,.010,n),np.full(n,o.ez-.02)],1)
        for _ in range(5):hh,N_=S.at(R);R=R-N_*hh[:,None]
        t0=np.abs(x)/.060;L=(.047+.012*np.cos(x*95)+.050*np.clip(t0-.55,0,1)**1.2*2)*r.uniform(.90,1.10,n)*full
        def force(q,t,q0):
            u=q0[:,0]/.052;return np.stack([(.10+.75*np.abs(u)**1.6)*np.sign(u)*(1-.55*t)+.10*np.sin(q0[:,0]*160),-1.+0*u,-.30+.32*t+0*u],1)
        PP,NN=comb(S,R,force,L,9,lo+r.uniform(0,.003,n),inert=.65,wave=.05,seed=30+lyr);k=np.linspace(0,1,10)[None,:,None];PP=PP+NN*(np.sin(k*np.pi*.75)*.0065);lay(F,'hair',PP,NN,w,r,tint=((.78,1.0),(.88,1.12),(.98,1.22))[lyr],taper=.22,tw=.10)
def stubble(F,o):
    r=np.random.default_rng(4);S=Shell(F,o);V=S.V;x,y,z=np.abs(V[:,0]),V[:,1],V[:,2];my=o.mouth[1];k=(((y<my-.012)&(y>my-.075)&(z<o.ez+.075))|((y<o.ey-.030)&(y>my-.05)&(x>.050)&(z<o.ez+.075)&(z>o.ez+.015))|((y>my+.008)&(y<my+.020)&(x<.026)&(z<o.ez)))&~((x<.024)&(np.abs(y-my)<.010));A=V[k];i=r.integers(0,len(A),900);R=A[i]+r.normal(0,.003,(900,3));hh,N=S.at(R);R=R-N*hh[:,None]
    PP,NN=comb(S,R,lambda q,t,q0:np.stack([-.25*np.sign(q0[:,0]),-1.+0*q[:,0],-.35+0*q[:,0]],1)+r.normal(0,.15,q.shape),r.uniform(.010,.019,900),4,.0012+r.uniform(0,.0022,900),wave=.1,seed=2);lay(F,'hair',PP,NN,.0062,r,tint=(.7,1.1),taper=.35)
from items import TAU
# ------------------------------------------------------------------ dressing
KEEP=('head','eye')
def dress(pid,cls,tier,hook=None,name=None,hat=False):
    p=P[pid];mo=mixr(p['sex'],p['morph'][0],p['morph'][1],p['morph'][2]);mo.update(lr(p['face']));box={}
    hp=p['paint']
    def mk(_m,curl=(1.,1.),**k):box['h']=human.make(mo,curl=curl,**k);return box['h']
    def pt(h,_n,**k):
        a=dict(hp);a.setdefault('paintfn',p.get('pf'));return skin.paint(h,'p-'+pid,**a)
    for M in(tank,others,sys.modules[__name__]):M.make=mk;M.paint=pt
    def hk(F,m,h,o):
        if cls!='plain':getattr(sets,cls+'_'+tier)(F,m,h,o)
        if hook:hook(F,m,h,o)
        if not hat:
            for k in list(m.parts):
                if k in KEEP:continue
                m.parts[k]=[q for q in m.parts[k] if k=='body' or not((q[4][:,2].mean()>.6 and q[6]!='keep') or (k.startswith('hair') and q[4][:,2].mean()>.3))]
                if not m.parts[k]:del m.parts[k]
            hair(F,o,h,p['hair'])
            if hp.get('beard',0)>.6:stubble(F,o)
        h.look={'head':'p-'+pid,'hc':p['hc'],'iris':p['iris'],'skin':p['skin'],'cls':cls,'pal':cls+'_'+tier}
    sv=name or '%s_%s%s'%(cls,pid,tier)
    {'tank':lambda:tank.build('tank',hk,sv),'swift':lambda:others.swift('swift',hk,sv),'mage':lambda:others.mage('mage',hk,sv),'great':lambda:others.great('great',hk,sv),'plain':lambda:plain(hk,sv)}[cls]()
def plain(hook,sv):
    """linen shirt, trousers and boots of the first day"""
    h=make({},curl=(.35,.35));o=paint(h,'');m=Model(h);F=Forge(m);add_head(m,h);hy=h.B['head'][1,3];AR,HD,FT=others.ARMS,others.HANDS,others.FEET
    k=h.W[h.F['body'][:,:,0]].mean(1);c_=h.V[h.F['body'][:,:,0]].mean(1);Q_,U_,_,_,w=skin_part(h,((k[:,IX['fa_r']]+k[:,IX['fa_l']]+HD(k)>.35)|(c_[:,1]>hy-.10))&~head_faces(h)&(c_[:,1]>.8));pr=skin_part(h,((k[:,IX['fa_r']]+k[:,IX['fa_l']]+HD(k)>.35)|(c_[:,1]>hy-.10))&~head_faces(h)&(c_[:,1]>.8));m.add('body',pr[0],pr[1],pr[2],pr[3],weld=pr[4])
    F.suit('linen',lambda c,W:(W[:,IX['fa_r']]+W[:,IX['fa_l']]+HD(W)<.62)&(c[:,1]<hy+.034)&(c[:,1]>.96),off=.007,it=14,puff=lambda V:.003+.005*np.sin(V[:,1]*60+np.sin(V[:,0]*40)*1.5)*sst(1.30,1.15,V[:,1]))
    F.plate('linen','pelvis',['pelvis','th_r','th_l'],lambda u,v:u*360,lambda u,v:lerp(-.125,.085,v)+.012*np.sin(np.deg2rad(u*720)),nu=64,nv=12,off=.016,closed=True,smooth=4,stiff=5,W=lambda u,v,A,Y,P_:F.W('pelvis')*(1-.55*(1-v))[...,None]+(F.W('th_r')*sst(-.4,.4,np.sin(A))[...,None]+F.W('th_l')*sst(.4,-.4,np.sin(A))[...,None])*(.55*(1-v))[...,None],shape=lambda u,v,A,Y:.030*(1-v)+.007*np.sin(A*11+np.sin(A*3))*(1-v))
    am=lambda y:curve([(-.05,90),(.14,84),(.22,66),(.29,48),(.36,38),(.45,33)],y);yf=lambda u,v:lerp(-.02,.385-.05*np.exp(-((2*u-1)/.30)**2),v)
    for sd in(0,1):F.plate('vest','chest',['chest','pelvis'],lambda u,v:(7+(am(yf(.5+u/2,v))-7)*u)*(1 if sd else -1),lambda u,v:yf(.5+u/2,v),nu=22,nv=20,off=.028,smooth=5,stiff=13,rim=('leather2',.0030))
    F.plate('vest','chest',['chest','pelvis'],lambda u,v:180+(2*u-1)*am(lerp(-.02,.41,v)),lambda u,v:lerp(-.02,.41,v),nu=37,nv=18,off=.013,smooth=3,stiff=3,rim=('leather2',.0030))
    for i in range(5):
        y0=.03+i*.058;q=F.radius('chest',['chest','pelvis'],np.deg2rad(np.array([[-9.,0,9.]]*3)),np.full((3,3),y0),smooth=.5)[1]+.030
        for k_ in(0,1):F.tube('leather2',F.world('chest',np.array([[-.030,y0+(.026 if k_ else 0),-q[0]],[0,y0+.013,-q[1]-.004],[.030,y0+(0 if k_ else .026),-q[2]]])),.0026,F.W('chest'),sides=6)
    F.plate('linen','chest',['chest','head'],lambda u,v:u*360,lambda u,v:lerp(.405,.468,v)-.028*np.cos(np.deg2rad(u*360)),nu=44,nv=6,off=.010,closed=True,smooth=3,stiff=3,cz=.012,W={'chest':.75,'head':.25},shape=lambda u,v,A,Y:.012*v+.003*np.sin(A*9))
    F.suit('trouser',lambda c,W:(c[:,1]<=1.0)&(FT(W)<.6)&(AR(W)<.4),off=.008,it=12,puff=lambda V:.004+.004*np.sin(V[:,1]*46+np.sin(V[:,0]*30)*1.5+V[:,2]*22)*sst(.62,.50,V[:,1]))
    F.plate('vest','chest',['chest','pelvis'],lambda u,v:14+u*332,lambda u,v:lerp(-.03,.385-.03*np.abs(np.sin(np.deg2rad(u*360))),v),nu=60,nv=20,off=.013,smooth=3,stiff=3,rim=('leather2',.0028)) if 0 else None
    others.belt(F,'leather',.020,.040,.034,.010,phase=30,W={'pelvis':1.},buckle='steel');others.pouch(F,'leather3',[.150,-.005,-.055],[.034,.040,.022],-1.1,{'pelvis':1.})
    for y in(-.235,-.075):F.plate('leather','fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(y-.012,y+.012,v),nu=24,nv=3,off=.005,closed=True,mirror=True,smooth=2)
    F.plate('leather','fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(-.235,-.080,v),nu=24,nv=10,off=.0035,closed=True,mirror=True,smooth=2,rim=('leather2',.0028),rows=(1,1,0,0))
    F.plate('leather2','sn_r',['sn_r'],lambda u,v:u*360,lambda u,v:lerp(-.440,-.10,v),nu=28,nv=18,off=.0085,closed=True,rim=('leather2',.003),rows=(0,1,0,0),mirror=True,smooth=2,shape=lambda u,v,A,Y:.0025*noise(u*2,v*4));others.boots(F,'leather2','leather3',big=.95)
    m.tag='';hook(F,m,h,o);m.bake();m.save('bin/%s.bin'%sv,{'sh':h.sh,'fa':h.fa_len,'blade':.5,'scale':1.0 if P else 1.})
if __name__=='__main__':
    for a in sys.argv[1:]:
        q=a.split(':');dress(*q);print('ok',a)
