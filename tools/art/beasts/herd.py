"""The other eight: one painted skin (hair, scales, plates of stone, cracks of light), strips of fur and feathers, small solid parts. Shapes of the pictures are caught on their way to the renderer."""
from game import *
import game,heads,drake,json,struct,cv2
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt as edt, find_objects
enc=lambda x:np.where(np.asarray(x)<=.0031308,np.asarray(x)*12.92,1.055*np.clip(x,1e-9,None)**(1/2.4)-.055)
WINGS=(['wr1','wr2','wr3','wl1','wl2','wl3'],[2,24,25,2,27,28])
BONES=list(BN);PARENT=list(PAR)
def bones(extra=(),par=()):
    BONES[:]=list(BN)+list(extra);PARENT[:]=list(PAR)+list(par)
def only(names,par):BONES[:]=list(names);PARENT[:]=list(par)
def W1(n,bone):w=np.zeros((n,len(BONES)));w[:,BONES.index(bone)]=1;return w
def wide(w):return np.hstack([w,np.zeros((len(w),len(BONES)-w.shape[1]))])
def tri(F):F=np.asarray(F);return F if F.shape[1]==3 else np.vstack([F[:,[0,1,2]],F[:,[0,2,3]]])
def thin(P,T,ratio):
    """fewer triangles"""
    T=tri(T);m=bpy.data.meshes.new('t');m.from_pydata(P.tolist(),[],T.tolist());o=bpy.data.objects.new('t',m);scene().collection.objects.link(o);d=o.modifiers.new('d','DECIMATE');d.ratio=ratio;d.use_symmetry=True;d.symmetry_axis='X';d.use_collapse_triangulate=True;bpy.context.view_layer.update();e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();q=np.empty(len(e.vertices)*3,np.float32);e.vertices.foreach_get('co',q);e.calc_loop_triangles();t=np.empty(len(e.loop_triangles)*3,int);e.loop_triangles.foreach_get('vertices',t);bpy.data.objects.remove(o);return q.reshape(-1,3).astype(float),t.reshape(-1,3)
def weld(P,T,eps=1e-5):
    k=np.unique(np.round(P/eps).astype(np.int64),axis=0,return_index=True,return_inverse=True);T=k[2].reshape(-1)[T];T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])];return P[k[1]],T
# ---------------------------------------------------------------- catching the pictures' parts
class Cap:
    """while it is on, mesh/tubes/fur of the modules of the pictures only write down what they were given"""
    def __init__(s,*mods):s.mods=mods or (heads,drake);s.L=[];s.F=[];s.S=[];s.G=[];s.jaw=False
    def __enter__(s):
        def mk(name='m',col=None,attr=None,rough=.5,metal=0.,emit=None,power=0.,coat=0.,**k):return dict(col=col,attr=attr,rough=max(.05,rough-coat*.2),metal=metal,emit=emit,power=power)
        def gl(name,col=None,power=5.,attr=None,alpha=None):return dict(col=col,attr=attr,rough=.4,metal=0.,emit=col,power=power)
        def me(name,P,T,mt,smooth=True,**a):
            P=np.asarray(P,float);T=tri(T);j=s.jaw or (name=='dskin' and any(q['name']=='dskin' for q in s.L));s.jaw=False;n=len(P);c=np.asarray(a['col'] if a.get('col') is not None else mt['col'] if mt['col'] is not None else (.5,.5,.5),float);c=np.broadcast_to(c,(n,3)).copy();e=a.get('lit') if isinstance(mt['emit'],str) else mt['emit'];g=np.zeros(n)
            if e is not None:e=np.broadcast_to(np.asarray(e,float),(n,3));lu=e.max(1);g=np.clip(lu*mt['power']*.45,0,1);c=c*(1-g[:,None])+e/(lu[:,None]+1e-6)*g[:,None]
            s.L.append(dict(name=name,P=P,T=T,c=c,g=g,rough=mt['rough'],metal=mt['metal'],smooth=smooth,jaw=j))
        def tu(name,W,R,mt,k=8,**a):
            W=np.asarray(W,float);W=W[None] if W.ndim==2 else W;n,p=W.shape[:2];R=np.broadcast_to(R,(n,p));m=max(3,min(p,int(round(p*.34))+1));i=np.unique(np.round(np.linspace(0,p-1,m)).astype(int));a={q:np.asarray(v).reshape(n,p,-1)[:,i].reshape(n*len(i),-1) for q,v in a.items()};s.tube(name,W[:,i],R[:,i],mt,min(k,6),me,a)
        s.old=[]
        def sc(b,n,size,flow,col,mt,seed=0,weight=None,**k):s.S.append(dict(b=b,n=n,size=size,flow=flow,col=col,weight=weight,seed=seed))
        def fu(name,b,n,length,flow,col,mt,**k):s.F.append(dict(name=name,b=b,n=n,length=length,flow=flow,col=col,**k))
        tj=drake.__dict__['turn_jaw']
        def turn(P,a):s.jaw=True;return tj(P,a)
        new=dict(mat=mk,glowmat=gl,mesh=me,tubes=tu,scales=sc,fur=fu,hair=lambda *a,**k:None,hairmat=lambda *a,**k:None,flowing=lambda name,roots,G,*a,**k:s.G.append((name,np.array(G))),turn_jaw=turn)
        for m in s.mods:
            for k,v in new.items():
                if k in m.__dict__:s.old.append((m,k,m.__dict__[k]));m.__dict__[k]=v
        s.new=new;return s
    @staticmethod
    def tube(name,W,R,mt,k,me,a):
        n,p=W.shape[:2];T=np.gradient(W,axis=1);T/=np.linalg.norm(T,axis=2)[...,None]+1e-9;x=np.cross(T,V(.13,.27,.95));x/=np.linalg.norm(x,axis=2)[...,None]+1e-9;y=np.cross(T,x);A=np.linspace(0,tau,k,endpoint=False);X=W[:,:,None]+(np.cos(A)[None,None,:,None]*x[:,:,None]+np.sin(A)[None,None,:,None]*y[:,:,None])*R[:,:,None,None];ix=np.arange(n*p*k).reshape(n,p,k);j=np.roll(ix,-1,2);F=np.stack([ix[:,:-1],j[:,:-1],j[:,1:],ix[:,1:]],-1).reshape(-1,4);me(name,X.reshape(-1,3),F,mt,**{q:np.repeat(v,k,0) for q,v in a.items()})
    def __exit__(s,*a):
        for m,k,v in s.old:m.__dict__[k]=v
# ---------------------------------------------------------------- solids
class Solids:
    def __init__(s):s.L=[]
    def add(s,P,T,c,bone,rough=.5,metal=0.,glow=0.,flat=False):
        P=np.asarray(P,float);T=tri(T);n=len(P);c=np.broadcast_to(np.asarray(c,float),(n,3));g=np.broadcast_to(np.asarray(glow,float),(n,));w=W1(n,bone) if isinstance(bone,str) else np.broadcast_to(bone,(n,len(BONES)))
        if flat:i=T.reshape(-1);P,c,g,w=P[i],c[i],g[i],w[i];T=np.arange(len(i)).reshape(-1,3)
        s.L.append((P,T,c,g,np.full((n if not flat else len(P)),rough),np.full(len(P),metal),w,normals(P,T)));return s
    def tube(s,W,R,c,bone,k=6,rough=.4,metal=0.,glow=0.):
        W=np.asarray(W,float);n=len(W);R=np.broadcast_to(np.asarray(R,float),(n,));h=[];Cap.tube('t',W[None],R[None],None,k,lambda nm,P,F,mt,**a:h.append((P,F)),{});P,F=h[0];rp=lambda q:np.repeat(np.asarray(q),k,0) if np.ndim(q)>0 and len(q)==n else q
        return s.add(P,F,rp(np.asarray(c,float)) if np.ndim(c)==2 else c,rp(bone) if not isinstance(bone,str) else bone,rough,metal,rp(glow))
    def caught(s,cap,bone,skip=(),ratio={},jaw=None):
        for q in cap.L:
            if q['name'] in skip:continue
            P,T,c,g=q['P'],q['T'],q['c'],q['g'];r=ratio.get(q['name'],1)
            if r<1:P2,T2=thin(P,T,r);i=cKDTree(P).query(P2)[1];P,T,c,g=P2,T2,c[i],g[i]
            s.add(P,T,c,jaw if (jaw and q['jaw']) else bone,q['rough'],q['metal'],g,flat=not q['smooth'])
        return s
    def done(s):
        o=0;A={k:[] for k in 'PTcgrmwN'}
        for P,T,c,g,r,m,w,N in s.L:
            for k,v in zip('PTcgrmwN',(P,T+o,c,g,r,m,w,N)):A[k].append(v)
            o+=len(P)
        A={k:np.concatenate(v) for k,v in A.items()};return dict(P=A['P'],T=A['T'],c=np.clip(A['c'],0,1),glow=A['g'],N=A['N'],w=A['w'],uv=np.column_stack([A['r'],A['m']]))
def sol_eye(sol,c,nn,inn,s,iris,bone,tilt=.3,off=.8,slit=False,lid=-.02,wide=1.15,power=1.):
    """an eye that burns: dark almond, iris with a pale rim, pupil, a spark, a brow that falls towards the nose (inn)"""
    a=inn-nn*(inn@nn);a/=np.linalg.norm(a);u=np.cross(a,nn);u=u if u[2]>0 else -u;t=np.linspace(0,tau,17)[:-1];o=c+nn*s*off;iris=np.asarray(iris)
    def put(P,F,c_,g):sol.add(P,F,c_,bone,rough=.15,glow=g)
    def disc(r,f,c0,c1,g,sx=1.,du=0.):P=np.vstack([o+nn*s*f+u*du*s,o+nn*s*(f-.06*r)+u*du*s+(np.cos(t)[:,None]*a*sx+np.sin(t)[:,None]*u)*r*s]);put(P,np.array([[0,k+1,(k+1)%16+1] for k in range(16)]),np.vstack([c0,np.tile(c1,(16,1))]),g)
    x=np.linspace(-1,1,9);al=1-x*x;up_=o+(x[:,None]*a*1.25+(.80*al**.7-x*tilt*.7)[:,None]*u)*s-nn*s*.10*(x*x)[:,None];dn=o+(x[:,None]*a*1.25+(-.72*al**.7-x*tilt*.7)[:,None]*u)*s-nn*s*.10*(x*x)[:,None];put(np.vstack([up_,dn]),[[k,k+1,10+k,9+k] for k in range(8)],(.006,.006,.012),0)
    disc(.84,.05,iris*.35,np.clip(iris*1.1+.02,0,1),power*np.r_[.15,np.full(16,.55)]);disc(.27 if not slit else .56,.09,(.001,.001,.002),(.001,.001,.002),0,1. if not slit else .30);h=o+nn*s*.14+a*(-.22)*s+u*.24*s;put(np.vstack([h,h+(np.cos(t[::4])[:,None]*a+np.sin(t[::4])[:,None]*u)*.13*s]),[[0,1,2],[0,2,3],[0,3,4],[0,4,1]],(1,1,1),.8)
    lo=o+nn*s*.16+(x[:,None]*a*1.36+(lid+.42*al-x*tilt)[:,None]*u)*s-nn*s*.16*(x*x)[:,None];hi=o-nn*s*.05+(x[:,None]*a*1.45+(lid+.78*al+.18-x*tilt)[:,None]*u)*s-nn*s*.25*(x*x)[:,None];put(np.vstack([lo,hi]),[[k,k+1,10+k,9+k] for k in range(8)],(.008,.007,.012),0)
# ---------------------------------------------------------------- the painted skin
class Skin:
    """parts: dicts R (space of the patterns), P (space of the game), T, w, dens (finer picture)"""
    def __init__(s,parts,size=2048,angle=80,margin=.004):
        o=0;R,P,T,w,G,D=[],[],[],[],[],[]
        for k,p in enumerate(parts):R.append(p['R']);P.append(p['P']);T.append(p['T']+o);w.append(p['w']);G.append(np.full(len(p['T']),k));D.append(np.full(len(p['P']),p.get('dens',1.)));o+=len(p['P'])
        s.R,s.P,s.T,s.w,s.G=[np.concatenate(q) for q in(R,P,T,w,G)];D=np.concatenate(D);s.S=size
        m=bpy.data.meshes.new('u');m.from_pydata((s.P*D[:,None]).tolist(),[],s.T.tolist());e=bpy.data.objects.new('u',m);scene().collection.objects.link(e);bpy.ops.object.select_all(action='DESELECT');e.select_set(True);bpy.context.view_layer.objects.active=e;bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(angle),island_margin=margin);bpy.ops.object.mode_set(mode='OBJECT');u=np.empty(len(m.loops)*2,np.float32);m.uv_layers.active.data.foreach_get('uv',u);assert len(m.loops)==3*len(s.T);s.uv=u.reshape(-1,3,2).astype(float);bpy.data.objects.remove(e)
        s.isl,s.key=islands(s.T,s.uv);px=s.uv.copy();px[...,1]=1-px[...,1];s.px=px=px*size;t=np.full((size,size),-1,np.int32)
        for i in range(len(s.T)):cv2.fillConvexPoly(t,np.round(px[i]*16).astype(np.int32),i,lineType=8,shift=4)
        d,(iy,ix)=edt(t<0,return_indices=True);s.fill=(iy,ix);s.tri=t;s.near=np.where(d<12,s.isl[t[iy,ix]],-1);s.box=find_objects(s.near+1);s.d=d
        s.img=np.zeros((size,size,4),np.uint8);s.ys,s.xs=np.nonzero(t>=0);ti=s.tt=t[s.ys,s.xs];a,b,c=px[ti,0],px[ti,1],px[ti,2];q=np.column_stack([s.xs,s.ys]).astype(float);v0,v1,v2=b-a,c-a,q-a;den=v0[:,0]*v1[:,1]-v1[:,0]*v0[:,1]+1e-12;u=(v2[:,0]*v1[:,1]-v1[:,0]*v2[:,1])/den;v=(v0[:,0]*v2[:,1]-v2[:,0]*v0[:,1])/den;s.bc=np.clip(np.column_stack([1-u-v,u,v]),0,1);s.NP=normals(s.P,s.T);s.NR=normals(s.R,s.T);print('skin',len(s.T),'islands',s.isl.max()+1,'used',round((t>=0).mean(),2))
        X=np.stack([s.P[s.T[:,1]]-s.P[s.T[:,0]],s.P[s.T[:,2]]-s.P[s.T[:,0]]],2);U=np.stack([px[:,1]-px[:,0],px[:,2]-px[:,0]],2);s.J=U@np.linalg.pinv(X)
    def at(s,A,i):return np.einsum('ij,ijk->ik',s.bc[i],A[s.T[s.tt[i]]])
    def base(s,f,part=None,glow=None):
        """every point of the picture: f(R,NR,P,NP)->colour, glow likewise ->0..1"""
        i=np.arange(len(s.tt)) if part is None else np.flatnonzero(np.isin(s.G[s.tt],np.atleast_1d(part)))
        for j in np.array_split(i,max(1,len(i)//400000)):
            a=[s.at(A,j) for A in(s.R,s.NR,s.P,s.NP)];s.img[s.ys[j],s.xs[j],:3]=(enc(np.clip(f(*a),0,1))*255)[:,::-1]
            if glow is not None:s.img[s.ys[j],s.xs[j],3]=np.clip(glow(*a),0,1)*255
    def sub(s,part):m=np.flatnonzero(np.isin(s.G,np.atleast_1d(part)));return dict(R=s.R,P=s.P,T=s.T[m]),m
    def pick(s,part,n,weight=None,seed=0):
        b,m=s.sub(part);q=pick(b,n,weight,seed);q['t']=m[q['t']];return q
    def on(s,q):t=q['t'];A=np.stack([s.P[s.T[t,1]]-s.P[s.T[t,0]],s.P[s.T[t,2]]-s.P[s.T[t,0]]],2);bc=np.einsum('nij,nj->ni',np.linalg.pinv(A),q['p']-s.P[s.T[t,0]]);return bc
    def place(s,q):bc=s.on(q);t=q['t'];return s.px[t,0]+(s.px[t,1]-s.px[t,0])*bc[:,:1]+(s.px[t,2]-s.px[t,0])*bc[:,1:]
    def w_at(s,q):bc=s.on(q);bc=np.column_stack([1-bc.sum(1),bc]);return (s.w[s.T[q['t']]]*bc[...,None]).sum(1)
    def stamp(s,q,order,draw):
        isq=s.isl[q['t']];o=np.argsort(order,kind='stable');by={}
        for i in o:by.setdefault(isq[i],[]).append(i)
        for k,L in by.items():
            b=s.box[k]
            if b is None:continue
            lay=s.img[b].copy(order='C');draw(lay,L,V(b[1].start,b[0].start));z=s.near[b]==k;s.img[b][z]=lay[z]
    def flowof(s,q,flow):f=flow(q['r'],q['nr']);f=f-q['nr']*(f*q['nr']).sum(1)[:,None];f=carry(q,f);f=f-q['n']*(f*q['n']).sum(1)[:,None];return f/(np.linalg.norm(f,axis=1)[:,None]+1e-9)
    def hairs(s,part,n,length,flow,col,seed=0,weight=None,ao=None,wid=2,order=None,contrast=(.55,1.22),long=1.1):
        r=np.random.default_rng(seed);q=s.pick(part,n,weight,seed);f=s.flowof(q,flow);f=f+r.normal(size=f.shape)*.09;L=np.clip(length(q['r'])*long,.05,.30)*r.uniform(.7,1.2,n);du=np.einsum('nij,nj->ni',s.J[q['t']],f*L[:,None]);c=np.clip(col(q['r'],q['nr'])*r.uniform(.66,1.18,n)[:,None],0,1)
        if ao is not None:c=c*ao(q)[:,None]
        o=s.place(q);C=[np.column_stack([enc(np.clip(c*k+a,0,1))[:,::-1]*255,np.zeros(n)]) for k,a in((contrast[0],0),(1,0),(contrast[1],.008))]
        def draw(lay,I,z):
            for i in I:
                a=(o[i]-z)*8;e=a+du[i]*8;p,m,x,y=[tuple(np.round(v).astype(int).tolist()) for v in(a,a*.55+e*.45,a*.27+e*.73,e)];cv2.line(lay,p,m,C[0][i].tolist(),wid,cv2.LINE_AA,3);cv2.line(lay,m,x,C[1][i].tolist(),wid,cv2.LINE_AA,3);cv2.line(lay,x,y,C[2][i].tolist(),max(1,wid-1),cv2.LINE_AA,3)
        s.stamp(q,-(q['r'][:,1] if order is None else order(q)),draw)
    def scales(s,part,n,size,flow,col,seed=0,weight=None,gap=.60,ao=None,order=None,edge=.22):
        r=np.random.default_rng(seed);q=s.pick(part,n*4,weight,seed);z=size(q['r']);K_=cKDTree(q['p']);dead=np.zeros(len(z),bool);keep=[]
        for i in range(len(z)):
            if not dead[i]:keep.append(i);dead[K_.query_ball_point(q['p'][i],z[i]*gap)]=True
        keep=np.array(keep);q={k:v[keep] for k,v in q.items()};z=z[keep];d=s.flowof(q,flow);x=np.cross(d,q['n']);J=s.J[q['t']];dx=np.einsum('nij,nj->ni',J,x*z[:,None]);dy=np.einsum('nij,nj->ni',J,d*z[:,None]);c=np.clip(col(q['r'],q['nr'])*r.uniform(.80,1.2,len(z))[:,None],0,1);o=s.place(q)
        if ao is not None:c=c*ao(q)[:,None]
        O=np.array([(-.50,-.55),(.50,-.55),(.66,-.05),(.55,.38),(.30,.66),(0,.82),(-.30,.66),(-.55,.38),(-.66,-.05)]);O1=O*V(.86,.90)+V(0,-.04);O2=np.array([(-.44,.0),(.44,.0),(.48,.30),(.26,.56),(0,.70),(-.26,.56),(-.48,.30)]);O3=np.array([(-.30,.34),(0,.52),(.30,.34),(0,.40)]);k=[enc(np.clip(c*e+a,0,1))[:,::-1]*255 for e,a in((edge,0),(.78,0),(1.28,.004),(1.9,.03))]
        def draw(lay,I,zz):
            for i in I:
                for sh,cc in zip((O,O1,O2,O3),k):P=np.round(((o[i]-zz)+sh[:,:1]*dx[i]+sh[:,1:]*dy[i])*16).astype(np.int32);cv2.fillPoly(lay,[P],(*cc[i].tolist(),0),cv2.LINE_AA,4)
        s.stamp(q,-(q['r'][:,1] if order is None else order(q)),draw);print('scales',len(z));return q
    def stones(s,part,n,size,flow,col,seed=0,weight=None,gap=.66,ao=None):
        """cooled plates; what lies between them keeps shining"""
        r=np.random.default_rng(seed);q=s.pick(part,n,weight,seed);z=size(q['r']);K_=cKDTree(q['p']);dead=np.zeros(len(z),bool);keep=[]
        for i in range(len(z)):
            if not dead[i]:keep.append(i);dead[K_.query_ball_point(q['p'][i],z[i]*gap)]=True
        keep=np.array(keep);q={k:v[keep] for k,v in q.items()};z=z[keep];d=s.flowof(q,flow);x=np.cross(d,q['n']);J=s.J[q['t']];dx=np.einsum('nij,nj->ni',J,x);dy=np.einsum('nij,nj->ni',J,d);c=col(q['r'],q['nr']);o=s.place(q);c=c if ao is None else c*ao(q)[:,None];E=lambda e,a=0:enc(np.clip(c*e+a,0,1))[:,::-1]*255;k=(E(.45),E(1.),E(1.7,.004),E(2.6,.012));shape=[]
        for i in range(len(z)):m=8;a=np.sort(r.uniform(0,tau,m)*.22+np.arange(m)/m*tau);w=z[i]*r.uniform(.56,.70,m);shape.append(np.column_stack([np.sin(a)*w,np.cos(a)*w*1.15]))
        def draw(lay,I,zz):
            for i in I:
                for f,t,cc in((1.,0,k[0]),(.86,.03,k[1]),(.60,.12,k[2]),(.26,.22,k[3])):S_=shape[i]*f+V(0,t*z[i]);P=np.round(((o[i]-zz)+S_[:,:1]*dx[i]+S_[:,1:]*dy[i])*16).astype(np.int32);cv2.fillPoly(lay,[P],(*cc[i].tolist(),0),cv2.LINE_AA,4)
        s.stamp(q,r.random(len(z)),draw);return q
    def save(s,path,out=1024,alpha=False):
        iy,ix=s.fill;m=s.img[iy,ix];m=cv2.resize(m,(out,out),interpolation=cv2.INTER_AREA);cv2.imwrite(path,m if alpha else m[...,:3])
    def corners(s):return corners(dict(P=s.P,T=s.T,uv=s.uv,w=s.w),s.key,np.ones(len(s.T),bool))
# ---------------------------------------------------------------- strips
def strips(X,N,Wd,cells,c,w,wave=1.,glow=0.,twist=0.,seed=1,feather=False,tile=0,round_=.35,taper=True,vary=.16):
    """X n,k,3 ways; N n,3 which side is up; Wd n | n,k; c n,k,3; w n,b | n,k,b"""
    r=np.random.default_rng(seed);X=np.asarray(X,float);n,k=X.shape[:2];t=np.linspace(0,1,k);N=np.broadcast_to(N,(n,3)) if np.ndim(N)<3 else N;Nk=N[:,None] if N.ndim==2 else N;D=np.gradient(X,axis=1);D/=np.linalg.norm(D,axis=2)[...,None]+1e-9;sd=np.cross(D,Nk);sd/=np.linalg.norm(sd,axis=2)[...,None]+1e-9;u=np.cross(sd,D);tw=(r.normal(size=n)*twist)[:,None,None];sd,u=sd*np.cos(tw)+u*np.sin(tw),u*np.cos(tw)-sd*np.sin(tw);W=np.broadcast_to(np.asarray(Wd,float).reshape(n,-1) if np.ndim(Wd) else np.full((n,1),Wd),(n,k))*.5
    if taper and not feather:W=W*np.interp(t,[0,.3,1],[.8,1,.9])
    P=np.stack([X-sd*W[...,None],X+sd*W[...,None]],2);ce=r.integers(*cells,size=n);fl=r.random(n)<.5;u0=(ce+np.where(fl,.96,.04))/8;u1=(ce+np.where(fl,.04,.96))/8;v=(1-t*.985)*.5+(.5 if feather else 0)
    c=np.broadcast_to(np.asarray(c,float),(n,k,3))*r.uniform(1-vary,1+vary*.9,n)[:,None,None];wv=np.broadcast_to(np.asarray(wave,float)*(t**1.5) if np.ndim(wave)<2 else wave,(n,k));gl=np.broadcast_to(glow,(n,k));w=np.broadcast_to(np.asarray(w)[:,None] if np.ndim(w)==2 else w,(n,k,len(BONES)));nn=Nk*.8+u*.35*np.sign((u*Nk).sum(-1,keepdims=True)+1e-6) if not feather else np.broadcast_to(Nk,X.shape);Ns=np.stack([nn-sd*round_*feather,nn+sd*round_*feather],2);Ns=Ns/(np.linalg.norm(Ns,axis=-1)[...,None]+1e-9)
    if tile: # the picture repeats along the way: every step has its own corners
        i=np.stack([np.arange(k-1),np.arange(1,k)],1).ravel();P,Ns,c,wv,gl,w=[A[:,i] for A in(P,Ns,c,wv,gl,w)];v=np.tile([tile[0],tile[1]],k-1);kk=len(i);ix=np.arange(n*kk*2).reshape(n,kk,2);a=np.arange(0,kk,2)
    else:kk=k;ix=np.arange(n*k*2).reshape(n,k,2);a=np.arange(k-1)
    UV=np.stack([np.stack([np.broadcast_to(u0[:,None],(n,kk)),np.broadcast_to(v,(n,kk))],-1),np.stack([np.broadcast_to(u1[:,None],(n,kk)),np.broadcast_to(v,(n,kk))],-1)],2);F=np.concatenate([np.stack([ix[:,a,0],ix[:,a,1],ix[:,a+1,1]],-1)[:,:,None],np.stack([ix[:,a,0],ix[:,a+1,1],ix[:,a+1,0]],-1)[:,:,None]],2).reshape(n,-1,3)
    d=lambda A:np.repeat(A[:,:,None],2,2);return dict(P=P.reshape(-1,3),N=Ns.reshape(-1,3),uv=UV.reshape(-1,2),c=np.clip(d(c),0,1).reshape(-1,3),wave=d(wv).reshape(-1),glow=d(gl).reshape(-1),w=np.repeat(w[:,:,None],2,2).reshape(-1,len(BONES)),T=F)
def grad(t,*stops):
    """colours along: (place,colour)"""
    p=[a for a,_ in stops];return np.stack([np.interp(t,p,[c[i] for _,c in stops]) for i in range(3)],-1)
def coat(sk,part,n,wt,length,flow,col,ls,ws,lift,seed,cell=(0,4),seg=2,tipk=1.25,rootk=.80,droop=.12,twist=.25,ao=None,minw=.05,glow=0.,wave=1.):
    """tufts that stand out of the skin and break its outline"""
    r=np.random.default_rng(seed);q=sk.pick(part,n,wt,seed);L=length(q['r'])*ls*r.uniform(.8,1.2,n);c=np.clip(col(q['r'],q['nr']),0,1)*(ao(q)[:,None] if ao is not None else 1);d=sk.flowof(q,flow);N=q['n'];a=N*lift+d*math.sqrt(1-lift**2);t=np.linspace(0,1,seg+1);X=q['p'][:,None]+(a[:,None]*t[None,:,None]+(d-N*.5*lift)[:,None]*(t**2)[None,:,None]*.35+V(0,0,-1)*droop*(t**2)[None,:,None])*L[:,None,None]-N[:,None]*.012;m=(t**1.2)[None,:,None];C=(c*rootk)[:,None]*(1-m)+(c*tipk+.006)[:,None]*m;return strips(X,N,np.maximum(L*ws,minw),cell,C,sk.w_at(q),wave=wave,twist=twist,seed=seed,glow=glow*ss(.35,1.,t)[None])
def quill(L,w,cells=(0,4),seed=1,wave=.5,glow=0.):
    """feathers: list of (root, way, face, length, width, bend, curl, c0, c1, c2); w n,b"""
    k=4;u=np.array([0,.36,.74,1.]);X=[];N=[];C=[];W=[]
    for p,d,n,l,wd,bend,curl,c0,c1,c2 in L:
        d=d/np.linalg.norm(d);n=n-d*(n@d);n=n/np.linalg.norm(n);s_=np.cross(d,n);X.append(p+d*(u*l)[:,None]-n*(bend*l*u**2)[:,None]+s_*(curl*l*u**2)[:,None]);N.append(n);W.append(wd*2.05);C.append(np.array([np.asarray(c0)*.75,c0,c1,c2]))
    return strips(np.array(X),np.array(N),np.array(W),cells,np.array(C),w,wave=wave,feather=True,seed=seed,glow=np.broadcast_to(glow,(len(L),k)),vary=.10)
def wingset(q,sh,el,wr,tip,size,cols,seed,trail=(0,1,0),n1=12,n2=13,rows=(26,30,32,30),bone=('1','2','3'),k=0.,face=V(0,0,1)):
    """a wing spread flat along x. cols as in the pictures: quills, long and short coverts"""
    r=np.random.default_rng(seed);sh,el,wr,tip=[V(*v) for v in(sh,el,wr,tip)];hand=tip-wr;hd=hand/np.linalg.norm(hand);tr=V(*trail);tr/=np.linalg.norm(tr);L=[];B=[];nm=['w%s%s'%('l' if q>0 else 'r',b) for b in bone];arm=lambda t:sh+(el-sh)*np.clip(t*3,0,1)+(wr-el)*np.clip(t*3-1,0,1)+(tip-wr)*np.clip(t*3-2,0,1)*.62;j=lambda a:r.normal()*a
    def wt(t):w=np.zeros(len(BONES));a=np.clip((t*3-.85)/.3,0,1);b=np.clip((t*3-1.85)/.3,0,1);w[BONES.index(nm[0])]=1-a;w[BONES.index(nm[1])]=a*(1-b);w[BONES.index(nm[2])]=a*b;return w
    for i in range(n1):u=i/(n1-1);p=wr+hand*.62*(1-u);d=hd*(1-ss(0,1,u)*.86)+tr*(.10+1.0*ss(0,1,u));l=size*np.interp(u,[0,.15,.4,1],[.86,1.,.98,.74]);L.append((p-face*.006*i*size,d+face*j(.02),face,l*(1+j(.03)),size*.080,.05+.06*(1-u),.10*(1-u)*q,*cols[0]));B.append(wt(1))
    for i in range(n2):u=i/(n2-1);t=.665*(1-u);p=arm(t);d=tr+hd*(.30*(1-u)-.10*u);L.append((p-face*.006*(n1+i)*size*.6,d+face*j(.02),face,size*(.72-.24*u)*(1+j(.04)),size*.088,.06,0,*cols[0]));B.append(wt(t))
    for z,n in enumerate(rows):
        sc=[.46,.32,.21,.14][z];cc=cols[1] if z<2 else cols[2]
        for i in range(n):u=i/(n-1);t=.985*(1-u);p=arm(t)+face*size*(.010+.010*z);d=tr+hd*(1.15*(1-u)**1.6+.05);L.append((p-tr*size*.012*z,d+face*(.04+j(.04)),face,size*sc*(1+j(.07))*(1.12-.25*u),size*sc*.17+.004*size,.10,0,*cc));B.append(wt(t))
    # and the underside
    for i in range(20):u=i/19;t=.95*(1-u);p=arm(t)-face*size*.022;L.append((p,tr+hd*(1.15*(1-u)**1.6+.05),-face,size*.40,size*.080,.02,0,*cols[1]));B.append(wt(t))
    W=spl(np.array([sh,el,wr,wr+hand*.62]),14);return L,np.array(B),W,np.array([wt(t) for t in np.linspace(0,1,14)])
def near_w(sk,X,part=None,lift=0):
    """weights of the skin nearest to the roots"""
    m=np.unique(sk.T if part is None else sk.T[np.isin(sk.G,np.atleast_1d(part))]);return sk.w[m[cKDTree(sk.P[m]).query(X)[1]]]
def chain_w(X,names,at,first=None):
    """weights along a row of bones, by the place on the way (n,k,3)->(n,k,b); at: places of the bones"""
    P=np.array([at[n] for n in names]);d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];n,k=X.shape[:2];L=np.concatenate([np.zeros((n,1)),np.cumsum(np.linalg.norm(np.diff(X,axis=1),axis=2),1)],1);L=L/L[:,-1:]*max(d[-1]*1.25,1e-6);w=np.zeros((n,k,len(BONES)));f=np.interp(L,d,np.arange(len(names)));i=np.floor(f).astype(int).clip(0,len(names)-1);j=np.minimum(i+1,len(names)-1);u=ss(.0,1.,f-i);I,J=np.meshgrid(np.arange(n),np.arange(k),indexing='ij');ix=np.array([BONES.index(q) for q in names]);np.add.at(w,(I,J,ix[i]),1-u);np.add.at(w,(I,J,ix[j]),u);return w
def soft(X,n=2):
    X=np.array(X,float)
    for _ in range(n):X[:,1:-1]=X[:,1:-1]*.4+(X[:,:-2]+X[:,2:])*.3
    return X
def resample(G,k):G=np.asarray(G,float);i=np.linspace(0,G.shape[1]-1,k);a=np.floor(i).astype(int).clip(0,G.shape[1]-2);f=(i-a)[None,:,None];return G[:,a]*(1-f)+G[:,a+1]*f
def merge(L,seed=3):
    r=np.random.default_rng(seed);K_=('P','N','uv','c','wave','glow','w');A={k:np.concatenate([c[k] for c in L]) for k in K_};F=[];o=0
    for c in L:F+=[f+o for f in c['T']];o+=len(c['P'])
    i=r.permutation(len(F));F=[F[j] for j in i];A['T']=np.concatenate(F);A['lod']=[np.concatenate(F[:int(len(F)*f)]) for f in(.55,.28)];return A
def write(name,scale,sk,cards_,solid_,at,beast,kind='quad'):
    game.BN[:]=BONES;game.PAR[:]=PARENT;b=sk.corners();beast=dict(beast,kind=kind,legs=[],fur=True);game.out('/home/claude/art/game/%s.bin'%name,scale,None,b,merge(cards_),solid_.done(),at,beast)
def atlas2(path):
    """above: eight locks of hair; below: four quills, two coverts, a barbed plume, a ribbon of flame"""
    atlas('/tmp/locks.png');a=cv2.imread('/tmp/locks.png',-1);S=4;W=128*S;H=512*S;r=np.random.default_rng(8);out=np.zeros((512,1024,4),np.uint8)
    from scipy.interpolate import PchipInterpolator as Pc
    for k in range(8):
        y=(np.arange(H)+.5)/H;x=((np.arange(W)+.5)/W-.5)*2;X,Y=np.meshgrid(x,1-y);t=Y # t 0 root .. 1 tip
        if k<6:
            wf=np.clip(Pc([0,.03,.12,.4,.78,.92,.975,1],[.05,.10,.56,.86,.90,.66,.36,.0])(t) if k<4 else Pc([0,.05,.3,.7,.9,1],[.3,.55,.86,.92,.62,.0])(t),0,1);sk=.10*np.sin(k*2.1)*t**2;xx=(X-sk)/np.maximum(wf,1e-3);A=(np.abs(xx)<1)*1.;v=np.abs(xx);bar=np.sin((t*95-v*13*np.sign(1)+.5*np.sin(k+t*9))*2.6)*.5+.5;L=.70+.13*bar-.10*v+.16*(xx>0)*(1-v)
            shaft=np.exp(-((X-sk)/(.050*(1.15-t)))**2);L=L*(1-.30*np.exp(-((X-sk)/.16)**2))+.42*shaft;L=L*(1-.62*ss(.80,.99,v))*(.62+.38*ss(.0,.45,t))+.10*np.exp(-((v-.74)/.08)**2) # a dark rim parts one from the next
            for z in range(3 if k<4 else 1): # places where the vane has come apart
                s0=r.uniform(.30,.92);g=r.choice([-1,1]);cut=(np.abs(t-(s0+.10*v))<.002+.007*v)&(xx*g>.25);A[cut]=0
        elif k==6: # barbs of a plume, repeats along
            f=(Y*22-np.abs(X)*7.);b_=np.abs((f%1)-.5)*2;A=((b_>.28+.55*np.abs(X)**1.4)&(np.abs(X)<.97))|(np.abs(X)<.06);A=A*1.;L=.55+.40*b_*(1-.3*np.abs(X))+.45*np.exp(-(X/.05)**2)
        else:
            c=.22*np.sin(t*5.5);wf=np.interp(t,[0,.2,.6,1],[.55,.75,.52,.0]);d=np.abs(X-c)/np.maximum(wf,1e-3);A=(d<1)*1.;L=1.-.55*d
        q=cv2.resize(np.dstack([np.clip(L,0,1)*.88,A]).astype(np.float32),(128,512),interpolation=cv2.INTER_AREA);m=q[...,1:]>.02;l=q[...,0];out[:,k*128:(k+1)*128,:3]=(np.clip(l,0,1)*255)[...,None];out[:,k*128:(k+1)*128,3]=q[...,1]*255
    cv2.imwrite(path,np.vstack([a,out]))
OUT='/home/claude/pet/assets/beasts/'
if __name__=='__main__':atlas2(OUT+'fur.png')
