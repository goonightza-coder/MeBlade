from kit3 import *
from post import grade
Q=float(sys.argv[1]) if len(sys.argv)>1 else .6;K=min(1,max(.4,Q));RK=1/K**.5
def start(samples=None):return fresh(int(samples or (24 if Q<1 else 56)),int(800*Q),int(900*Q))
def eyes(b,mask,iris,power=1.8,tilt=.5,lid=.12,size=.7,slit=False,shade=(.012,.012,.02),drop=.08,off=.30):
    """a dark ball, an iris of light, a slanting lid"""
    P,T,R=b['P'],b['T'],b['R'];et=T[mask];mesh('eyes',P,et,mat('eye',shade,rough=.04,coat=1.));N=normals(P,T);o=[]
    hd=b.get('ahead',V(0,-1,0))
    for q in(-1,1):
        i=np.unique(et);i=i[R[i][:,0]*q>0];c=P[i].mean(0);nn=N[i].mean(0);nn/=np.linalg.norm(nn);sz=np.linalg.norm(P[i]-c,axis=1).max();a=np.cross(nn,V(0,0,1));a/=np.linalg.norm(a);a*=q*1.;u=np.cross(a,nn)*(1 if np.cross(a,nn)[2]>0 else -1);t=np.linspace(0,tau,33)[:-1];c=c-u*sz*drop
        inner=1 if a@hd>0 else -1 # the side of the nose
        def disc(name,r0,f,m,sx=1.):Z=np.vstack([c+nn*sz*f,c+nn*sz*f+(np.cos(t)[:,None]*a*sx+np.sin(t)[:,None]*u)*r0*sz]);mesh(name,Z,np.array([[0,k+1,(k+1)%32+1] for k in range(32)]),m)
        disc('rim',size,off,glowmat('rim',np.asarray(iris)*.25,power));disc('iris',size*.82,off+.02,glowmat('iris',iris,power));disc('pupil',size*(.38 if not slit else .55),off+.04,mat('p',(.001,.001,.003),rough=.05),1 if not slit else .28)
        x=np.linspace(-1.25,1.25,13);lo=c+nn*sz*(off+.10)+x[:,None]*a*sz+(lid-x[:,None]*inner*tilt*.55-.10*(x[:,None])**2)*u*sz+u*sz*.20;hi=c+nn*sz*(off-.25)+x[:,None]*a*sz*1.1+u*sz*1.25-nn*0;W=np.vstack([lo,hi]);n=len(x);mesh('lid',W,np.array([[k,k+1,n+k+1,n+k] for k in range(n-1)]),mat('lid',shade,rough=.6))
        o.append(c)
    return o
def head_dir(b):
    h=b['bones']['Head'];d=h[1]-h[0];return d/np.linalg.norm(d)
def ground(mt,flat=1.6,bumpy=.10,hills=1.6,seed=0,size=14,z=-.03,N=240):
    g=np.linspace(-size,size,N);X,Y=np.meshgrid(g,g);P=np.column_stack([X.ravel(),Y.ravel(),0*X.ravel()]);d=np.hypot(P[:,0],P[:,1]);P[:,2]=z+noise(P*V(1,1,0),.45,2+seed,4)*bumpy*ss(flat*.6,flat*2,d)+ss(5,size,P[:,1])*hills*(1+noise(P,.35,5+seed,4));ix=np.arange(N*N).reshape(N,N);return mesh('ground',P,np.stack([ix[:-1,:-1],ix[:-1,1:],ix[1:,1:],ix[1:,:-1]],-1).reshape(-1,4),mt)
def frame_to(c,to):
    n=V(*to)-V(*c);n/=np.linalg.norm(n);a=np.cross(n,V(0,0,1));a/=np.linalg.norm(a);return n,a,np.cross(a,n)
def orb(c,rad,hi,lo,power,to,scale=.55,edge=.0):
    """a moon or a sun behind everything"""
    n,a,u=frame_to(c,to);t=np.linspace(0,tau,129)[:-1];P=np.vstack([c,V(*c)+(np.cos(t)[:,None]*a+np.sin(t)[:,None]*u)*rad]);m=glowmat('orb',hi,power);n_=m.node_tree.nodes;l_=m.node_tree.links;no=n_.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=scale;no.inputs['Detail'].default_value=10;no.inputs['Roughness'].default_value=.62;tc=n_.new('ShaderNodeTexCoord');r=n_.new('ShaderNodeValToRGB');e=r.color_ramp.elements;e[0].position=.36;e[0].color=(*lo,1);e[1].position=.60;e[1].color=(*hi,1);l_.new(tc.outputs['Object'],no.inputs['Vector']);l_.new(no.outputs[0],r.inputs[0]);l_.new(r.outputs[0],[q for q in n_ if q.type=='EMISSION'][0].inputs[0]);o=mesh('orb',P,np.array([[0,k+1,(k+1)%128+1] for k in range(128)]),m);return o
def crystal(a,d,L,w,sides=6):
    d=d/np.linalg.norm(d);x=np.cross(d,V(.2,.4,.9));x/=np.linalg.norm(x);y=np.cross(d,x);t=np.linspace(0,tau,sides,endpoint=False);rg=lambda k,q:a+d*k*L+(np.cos(t)[:,None]*x+np.sin(t)[:,None]*y)*q*w;P=np.vstack([rg(0,.62),rg(.66,1.),[a+d*L]]);F=[[i,(i+1)%sides,sides+(i+1)%sides] for i in range(sides)]+[[i,sides+(i+1)%sides,sides+i] for i in range(sides)]+[[sides+i,sides+(i+1)%sides,2*sides] for i in range(sides)];return P,np.array(F)
def bunch(name,L,mt,smooth=False,**k):
    P,F,o=[],[],0
    for p,f in L:P.append(p);F.append(f+o);o+=len(p)
    return mesh(name,np.vstack(P),np.vstack(F),mt,smooth=smooth,**k)
def clusters(at,mt,r,big=1.,n=9):
    L=[]
    for c in at:
        k0=c[2] if len(c)>2 else 1.
        for k in range(n):a=r.uniform(0,tau);q=r.uniform(0,.30)*k0*big;d=V(cos(a)*q*2.2,sin(a)*q*2.2,1)+r.normal(size=3)*.10;h=r.uniform(.55,1.25)*k0*big*(1.15-q/(.42*k0*big));L.append(crystal(V(c[0]+cos(a)*q,c[1]+sin(a)*q,-.08),d,h,h*r.uniform(.08,.13)))
    return bunch('crystals',L,mt)
def sparks(n,lo,hi,col,power,r,size=(.006,.022)):
    lo,hi=V(*lo),V(*hi);L=[]
    for k in range(n):L.append(crystal(r.uniform(lo,hi),r.normal(size=3),r.uniform(*size)*2,r.uniform(*size)*.8,4))
    return bunch('sparks',L,glowmat('sparks',col,power))
def bolt(a,b,r,rough=.18,depth=6,branch=.3):
    """a way that lightning takes; gives a list of ways with their strength"""
    P=[V(*a),V(*b)]
    s=np.linalg.norm(P[1]-P[0])*rough
    for _ in range(depth):
        Z=[P[0]]
        for p,q in zip(P[:-1],P[1:]):Z+=[(p+q)/2+r.normal(size=3)*s*.55,q]
        P=Z;s*=.55
    P=np.array(P);o=[(P,1.)]
    if branch>0:
        for k in range(int(3+3*r.random())):
            i=r.integers(len(P)//6,len(P)-4);d=(P[min(i+8,len(P)-1)]-P[i]);d=d/np.linalg.norm(d)+r.normal(size=3)*.7;o+=[(q,w*.5) for q,w in bolt(P[i],P[i]+d/np.linalg.norm(d)*np.linalg.norm(P[-1]-P[0])*r.uniform(.12,.32),r,rough,4,0)]
    return o
def bolts(L,w,mt):
    for P,k in L:tubes('bolt',P,np.linspace(1,.25,len(P))*w*k,mt,5)
def feather(p,d,n,L,W,bend=.12,curl=0.,k=9,c0=None,c1=None,c2=None,point_=.75,hollow=.16):
    """one feather: root, way, face. gives points, faces, colours"""
    d=d/np.linalg.norm(d);n=n-d*(n@d);n/=np.linalg.norm(n);s=np.cross(d,n);u=np.linspace(0,1,k);w=W*np.interp(u,[0,.10,.35,point_,.93,1],[.12,.55,.95,1.,.52,.02]);mid=p+d*(u*L)[:,None]-n*(bend*L*u**2)[:,None]+s*(curl*L*u**2)[:,None];v=np.array([-1,-.5,0,.5,1.]);P=mid[:,None]+s*(w[:,None]*v)[...,None]*V(1,1,1)-n*(hollow*w[:,None]*np.abs(v)**1.5)[...,None]-d*(.35*w[:,None]*np.abs(v)*(u[:,None]>.05))[...,None]
    i=np.arange(k*5).reshape(k,5);F=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4);C=np.asarray(c0)*(1-ss(.35,.8,u))[:,None]+np.asarray(c1)*ss(.35,.8,u)[:,None]
    if c2 is not None:C=C*(1-ss(.80,.95,u))[:,None]+np.asarray(c2)*ss(.80,.95,u)[:,None]
    C=C[:,None]*(1-.42*np.exp(-(v/.12)**2))[None,:,None]*(1-.10*np.abs(v))[None,:,None];return P.reshape(-1,3),F,np.broadcast_to(C,(k,5,3)).reshape(-1,3)
def feathers(name,L,mt):
    P,F,C,o=[],[],[],0
    for p,f,c in L:P.append(p);F.append(f+o);C.append(c);o+=len(p)
    return mesh(name,np.vstack(P),np.vstack(F),mt,col=np.clip(np.vstack(C),0,1))
def feathermat(emit=0.,rough=.42,sheen=.35,metal=0.):
    m=mat('feather',attr='col',rough=rough,sheen=sheen,metal=metal,sss=0.);n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF']
    a=[q for q in n if q.type=='ATTRIBUTE'][0];t=n.new('ShaderNodeBsdfTranslucent');x=n.new('ShaderNodeMixShader');x.inputs[0].default_value=.28;l.new(a.outputs['Color'],t.inputs[0]);o=[q for q in n if q.type=='OUTPUT_MATERIAL'][0];l.new(b.outputs[0],x.inputs[1]);l.new(t.outputs[0],x.inputs[2]);l.new(x.outputs[0],o.inputs[0])
    if emit:l.new(a.outputs['Color'],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=emit
    return m
def wing(sh,el,wr,tip,face,size,cols,r,trail=None,np_=13,ns=14,rows=4):
    """bones: shoulder, elbow, wrist, tip of the hand; face: which way the upper side looks. cols: [(root, middle, end) for quills, long coverts, short coverts]"""
    sh,el,wr,tip,face=[V(*q) for q in(sh,el,wr,tip,face)];face/=np.linalg.norm(face);hand=tip-wr;fore=wr-el;up=el-sh;hd=hand/np.linalg.norm(hand);tr=np.cross(face,hd) if trail is None else V(*trail);tr=tr-face*(tr@face);tr/=np.linalg.norm(tr);L=[]
    arm=lambda t:sh+(el-sh)*np.clip(t*3,0,1)+(wr-el)*np.clip(t*3-1,0,1)+(tip-wr)*np.clip(t*3-2,0,1)*.62
    jit=lambda a:r.normal()*a
    for k in range(np_): # hand
        u=k/(np_-1);p=wr+hand*.62*(1-u);d=hd*(1-ss(0,1,u)*.86)+tr*(.10+1.0*ss(0,1,u));l=size*np.interp(u,[0,.15,.4,1],[.86,1.,.98,.74]);L.append(feather(p-face*.010*k*size,d+face*jit(.02),face,l*(1+jit(.03)),size*.080,.10+.10*(1-u),.10*(1-u),12,*cols[0],hollow=.22))
    for k in range(ns): # forearm and upper arm
        u=k/(ns-1);p=arm(.665*(1-u));d=tr+hd*(.30*(1-u)-.10*u);L.append(feather(p-face*.008*(np_+k)*size*.6,d+face*jit(.02),face,size*(.72-.24*u)*(1+jit(.04)),size*.088,.12,.0,11,*cols[0],hollow=.22))
    for q in range(rows):
        n=int(30+q*5);sc=[.46,.32,.21,.14][q] if q<4 else .11;cc=cols[1] if q<2 else cols[2]
        for k in range(n):u=k/(n-1);p=arm(.985*(1-u)) +face*size*(.012+.012*q);d=tr+hd*(1.15*(1-u)**1.6+.05)+hd*0;L.append(feather(p-tr*size*.012*q,d+face*(.05+jit(.05)),face,size*sc*(1+jit(.07))*(1.12-.25*u),size*sc*.17+.004*size,.16,0,7,*cc,hollow=.3))
    P=np.array([sh,el,wr,wr+hand*.62]);W=spl(P,40);return L,W
def scales(b,n,size,flow,col,mt,seed=0,weight=None,lift=.25,name='scales',gap=.62,P=None):
    """small overlapping scales, evenly spread"""
    from scipy.spatial import cKDTree
    s=pick(b,n*4,weight,seed,P);sz=size(s['r']);T=cKDTree(s['p']);dead=np.zeros(len(s['p']),bool);keep=[]
    for i in range(len(dead)):
        if dead[i]:continue
        keep.append(i);dead[T.query_ball_point(s['p'][i],sz[i]*gap)]=True
    keep=np.array(keep);d=flow(s['r'],s['nr']);d=d-s['nr']*(d*s['nr']).sum(1)[:,None];d=carry(s,d)[keep];n_=s['n'][keep];p=s['p'][keep];z=sz[keep][:,None,None];d=d-n_*(d*n_).sum(1)[:,None];d/=np.linalg.norm(d,axis=1)[:,None]+1e-9;x=np.cross(d,n_)
    O=np.array([(-.42,-.55,.0),(.42,-.55,.0),(.62,-.05,.05),(.40,.48,.10),(0,.78,.14),(-.40,.48,.10),(-.62,-.05,.05),(0,0,.20),(0,-.55,.06)]);X=p[:,None]+z*(x[:,None]*O[None,:,0:1]+d[:,None]*O[None,:,1:2]+n_[:,None]*(O[None,:,2:3]*1.25+O[None,:,1:2]*lift));F0=np.array([(8,1,7),(1,2,7),(2,3,7),(3,4,7),(4,5,7),(5,6,7),(6,0,7),(0,8,7)]);m=len(keep);F=(F0[None]+np.arange(m)[:,None,None]*9).reshape(-1,3);c=col(s['r'][keep],s['nr'][keep]);rr=np.random.default_rng(seed);c=c*rr.uniform(.80,1.2,m)[:,None];C=np.repeat(c[:,None],9,1)*np.array([.45,.45,.8,1.05,1.25,1.05,.8,.95,.45])[None,:,None];return mesh(name,X.reshape(-1,3),F,mt,smooth=False,col=np.clip(C.reshape(-1,3),0,1))
def done(name,bloom=.35,thr=.68,**k):shot('/tmp/%s_raw.png'%name);grade('/tmp/%s_raw.png'%name,'/tmp/%s.png'%name,bloom,thr,**k)
def ids(b,*k):return np.isin(b['K'],[i for i,m in enumerate(b['mats']) if any(m.split('.')[0]==q for q in k)])
