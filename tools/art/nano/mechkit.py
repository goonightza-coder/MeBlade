"""Machines for the studio: plates with gold edges, hulls cut into panels, joints, pistons, hoses, a place for the pilot. Front is -y, up is z, metres."""
from bgs import *
from contextlib import contextmanager
import person as PE,bmesh,json
CUR=[np.eye(4)];RN=np.random.default_rng(3);MT={}
def rot(x=0,y=0,z=0):
    cx,sx,cy,sy,cz,sz=cos(x),sin(x),cos(y),sin(y),cos(z),sin(z);return np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])@np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])
def mx(p=(0,0,0),R=None,s=1.):A=np.eye(4);A[:3,:3]=(np.eye(3) if R is None else R)@np.diag(np.broadcast_to(s,3));A[:3,3]=p;return A
@contextmanager
def on(*a,**k):
    CUR.append(CUR[-1]@(a[0] if len(a) and np.shape(a[0])==(4,4) else mx(*a,**k)))
    try:yield
    finally:CUR.pop()
@contextmanager
def mirror():
    """what is built once inside stands on both sides"""
    global SIDES;yield
def bone(a,b,front=(0,-1,0)):
    """a frame that runs from a to b along z, its front to -y"""
    a,b=V(*a),V(*b);L=np.linalg.norm(b-a);z=(b-a)/L;y=-V(*front);y=y-z*(y@z);y/=np.linalg.norm(y);return mx(a,np.column_stack([np.cross(y,z),y,z])),L
def w_(p):return (CUR[-1]@np.r_[np.asarray(p,float),1])[:3]
# ---------------------------------------------------------------- stuff
col_seed=lambda n:sum(map(ord,n))%7*.9
def paint(name,col,metal=.35,rough=.34,coat=.5,wear=1.,edge='#c8ccd4',grime=.75,scale=1.,emit=None,power=0.,edge_r=.022,ao_d=.35,chips=1.,lines=0.):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];c=srgb(col) if isinstance(col,str) else col;tc=n.new('ShaderNodeNewGeometry')
    def noise_(s,d=6,r=.6):t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=s*scale;t.inputs['Detail'].default_value=d;t.inputs['Roughness'].default_value=r;l.new(tc.outputs['Position'],t.inputs['Vector']);return t.outputs['Fac']
    def math_(op,a,q=0.,r=0.):
        t=n.new('ShaderNodeMath');t.operation=op
        for i,x in enumerate((a,q,r)):
            if isinstance(x,(int,float)):t.inputs[i].default_value=x
            else:l.new(x,t.inputs[i])
        return t.outputs[0]
    def rng(x,a,q,c0=0.,c1=1.):t=n.new('ShaderNodeMapRange');t.inputs[1].default_value=a;t.inputs[2].default_value=q;t.inputs[3].default_value=c0;t.inputs[4].default_value=c1;l.new(x,t.inputs[0]);return t.outputs[0]
    def mix(f,a,q):
        t=n.new('ShaderNodeMix');t.data_type='RGBA'
        for i,x in((0,f),(6,a),(7,q)):
            if isinstance(x,(int,float)):t.inputs[i].default_value=x
            elif isinstance(x,(np.ndarray,tuple,list)):t.inputs[i].default_value=(*x,1)
            else:l.new(x,t.inputs[i])
        return t.outputs[2]
    big=noise_(.9,4);fine=noise_(9.,8,.7);scr=noise_(38.,3,.6)
    be=n.new('ShaderNodeBevel');be.samples=3;be.inputs['Radius'].default_value=edge_r;d=n.new('ShaderNodeVectorMath');d.operation='DOT_PRODUCT';l.new(be.outputs[0],d.inputs[0]);l.new(tc.outputs['Normal'],d.inputs[1]);e=rng(d.outputs['Value'],.985,.86);e=math_('MULTIPLY',e,rng(fine,.40,.62));e=math_('MINIMUM',math_('MULTIPLY',e,wear),1.)
    ch=math_('MULTIPLY',rng(math_('ADD',fine,math_('MULTIPLY',scr,.35)),.86,.93),rng(big,.45,.62));e=math_('MAXIMUM',e,math_('MULTIPLY',ch,.75*wear*chips)) # chips
    ao=n.new('ShaderNodeAmbientOcclusion');ao.samples=4;ao.inputs['Distance'].default_value=ao_d;g=rng(ao.outputs['AO'],.25,.95)
    base=mix(rng(big,.3,.7),np.clip(c*.80,0,1),np.clip(c*1.12,0,1));base=mix(e,base,srgb(edge));base=mix(math_('MULTIPLY',math_('SUBTRACT',1.,g),grime),base,(.012,.010,.010));l.new(base,b.inputs['Base Color'])
    if lines: # fine cuts in the skin, only in patches
        ob=n.new('ShaderNodeTexCoord');sx=n.new('ShaderNodeSeparateXYZ');l.new(ob.outputs['Object'],sx.inputs[0]);cb=n.new('ShaderNodeCombineXYZ');l.new(math_('ADD',sx.outputs[0],math_('MULTIPLY',sx.outputs[1],.6)),cb.inputs[1]);l.new(sx.outputs[2],cb.inputs[0]);ln=0.
        for k,(bw,rh) in enumerate(((.075,.034),(.026,.012))):
            br=n.new('ShaderNodeTexBrick');br.inputs['Scale'].default_value=1.;br.inputs['Brick Width'].default_value=bw;br.inputs['Row Height'].default_value=rh;br.inputs['Mortar Size'].default_value=.00055;br.inputs['Mortar Smooth'].default_value=.2;br.offset=.37;br.squash=1.6;br.squash_frequency=3;l.new(cb.outputs[0],br.inputs['Vector']);t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=9.+7*k;t.inputs['Detail'].default_value=0;mp=n.new('ShaderNodeVectorMath');mp.operation='ADD';mp.inputs[1].default_value=(3.1*k+col_seed(name),1.7,k);l.new(ob.outputs['Object'],mp.inputs[0]);l.new(mp.outputs[0],t.inputs['Vector']);q=math_('MULTIPLY',br.outputs['Fac'],math_('GREATER_THAN',t.outputs['Fac'],.50+.10*k));ln=q if k==0 else math_('MAXIMUM',ln,q)
        base=mix(math_('MULTIPLY',ln,lines),base,(.010,.011,.014));l.new(base,b.inputs['Base Color']);LN=ln
    l.new(math_('ADD',math_('MULTIPLY',e,1-metal),metal),b.inputs['Metallic']);l.new(rng(fine,.25,.75,rough-.08,rough+.16),b.inputs['Roughness']);b.inputs['Coat Weight'].default_value=coat;b.inputs['Coat Roughness'].default_value=.12
    bu=n.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.10;bu.inputs['Distance'].default_value=.01;l.new(scr,bu.inputs['Height']);l.new(bu.outputs[0],b.inputs['Normal'])
    if emit:b.inputs['Emission Color'].default_value=(*srgb(emit),1);b.inputs['Emission Strength'].default_value=power
    return m
def stuff(main,second,glow,gold='#e0a040',accent=None,frame='#23262e',gp=7.,metal=.35):
    MT.clear();MT.update(main=paint('main',main,metal),second=paint('second',second,metal),accent=paint('accent',accent or second,metal),gold=paint('gold',gold,1.,.24,0.,.6,'#fff0c0',.85),frame=paint('frame',frame,.85,.42,0.,.8,'#8c929c',.6),steel=paint('steel','#aab2bc',1.,.26,0.,.5,'#ffffff',.8),dark=paint('dark','#0c0d11',.4,.5,0.,.4,'#50545c',.3),
      chrome=mat('chrome',srgb('#dfe5ee'),rough=.10,metal=1.),rubber=mat('rubber',srgb('#0e0e11'),rough=.55),glow=glowmat('glow',srgb(glow),gp),soft=glowmat('soft',srgb(glow),gp*.35),white=glowmat('white',(.6+.4*srgb(glow)),gp*1.6),seat=mat('seat',srgb('#1c1418'),rough=.6),amber=glowmat('amber',srgb('#ffb040'),4.),glass=mat('glass',.25+.6*srgb(glow),rough=.03,trans=1.,ior=1.1,alpha=.35))
def M_(k):return MT[k] if isinstance(k,str) else k
# ---------------------------------------------------------------- shapes
def obj(bm,mt,bev=.012,seg=2,smooth=True,solid=None,ang=25,name='m'):
    me=bpy.data.meshes.new(name);bm.to_mesh(me);bm.free()
    if smooth:me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool))
    o=bpy.data.objects.new(name,me);scene().collection.objects.link(o);A=CUR[-1];o.matrix_world=M.Matrix(A.tolist())
    for q in(mt if isinstance(mt,(list,tuple)) else [mt]):me.materials.append(M_(q))
    if solid:x=o.modifiers.new('s','SOLIDIFY');x.thickness=solid;x.offset=-1;x.use_even_offset=False
    if bev:x=o.modifiers.new('b','BEVEL');x.width=bev;x.segments=seg;x.limit_method='ANGLE';x.angle_limit=math.radians(ang);x.harden_normals=False;x.use_clamp_overlap=True
    if smooth:me.set_sharp_from_angle(angle=math.radians(38))
    return o
def grid_(X,close=False,caps=False):
    X=np.asarray(X,float);n,m=X.shape[:2];bm=bmesh.new();v=[[bm.verts.new(X[i,j]) for j in range(m)] for i in range(n)];F=[]
    for i in range(n-1):
        for j in range(m if close else m-1):
            try:F.append(bm.faces.new((v[i][j],v[i][(j+1)%m],v[i+1][(j+1)%m],v[i+1][j])))
            except ValueError:pass
    if caps:
        for i,r in((0,1),(n-1,-1)):
            try:bm.faces.new(v[i][::r])
            except ValueError:pass
    return bm,F
def hull(S,mt='main',m=12,p=3.2,gap=.022,up=.022,detail=.25,second='frame',turn=.5,bev=.010,seed=None,caps=True,skip=None):
    """a body from rings (z, half width, half depth, middle y); every face is a plate of its own, gaps between them. detail: how many carry something"""
    r=np.random.default_rng(seed if seed is not None else RN.integers(1<<30));X=[]
    for s in S:
        z,hw,hd,yo=(list(s)+[0])[:4];pw=s[4] if len(s)>4 else p;a=(np.arange(m)+turn)*tau/m;c,q=np.cos(a),np.sin(a);X.append(np.column_stack([hw*np.sign(c)*np.abs(c)**(2/pw),hd*np.sign(q)*np.abs(q)**(2/pw)+yo,np.full(m,z)]))
    bm,F=grid_(X,True,caps);bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if skip:
        kill=[f for i,f in enumerate(F) if skip(f.calc_center_median())];bmesh.ops.delete(bm,geom=kill,context='FACES');F=[f for f in F if f.is_valid]
    if gap:
        ar=[f.calc_area()**.5 for f in F];g=min(gap,np.median(ar)*.12);bmesh.ops.inset_individual(bm,faces=F,thickness=g,depth=up,use_even_offset=True)
        for f in F:f.material_index=0
        rim=[f for f in bm.faces if f not in set(F)]
        for f in rim:f.material_index=1
        G=[f for f in F if r.random()<detail and f.calc_area()>.012]
        for f in G:
            s=f.calc_area()**.5
            if r.random()<.55:bmesh.ops.inset_individual(bm,faces=[f],thickness=s*.16,depth=-.016);f.material_index=1 if r.random()<.5 else 0
            else:bmesh.ops.inset_individual(bm,faces=[f],thickness=s*.14,depth=.018)
    return obj(bm,[mt,second],bev,2)
def box(c,s,mt='frame',bev=.012,taper=(1,1),r=None):
    bm=bmesh.new();x,y,z=np.asarray(s)/2;t=taper;P=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x*t[0],-y*t[1],z),(x*t[0],-y*t[1],z),(x*t[0],y*t[1],z),(-x*t[0],y*t[1],z)];v=[bm.verts.new(q) for q in P]
    for f in((3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)):bm.faces.new([v[i] for i in f])
    with on(c,r):return obj(bm,mt,bev)
def lathe(prof,mt='steel',n=40,bev=0.,p=(0,0,0),R=None,ang=(0,tau)):
    q=np.asarray(prof,float);full=ang[1]-ang[0]>6.28;a=np.linspace(*ang,n,endpoint=not full);X=np.stack([np.outer(q[:,0],np.cos(a)),np.outer(q[:,0],np.sin(a)),np.repeat(q[:,1:2],n,1)],-1);bm,F=grid_(X,full);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5);bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    with on(p,R):return obj(bm,mt,bev)
def axis_(d):
    d=V(*d)/np.linalg.norm(d);a=np.cross(d,V(.12,.31,.94));a/=np.linalg.norm(a);return np.column_stack([a,np.cross(d,a),d])
def cyl(a,b,r,mt='frame',r1=None,rings=0,n=28):
    a,b=V(*a),V(*b);L=np.linalg.norm(b-a);r1=r if r1 is None else r1;q=[(0,0),(r*.94,0),(r,L*.03)]
    for k in range(rings):
        z=L*(k+1)/(rings+1);ra=r+(r1-r)*z/L;h=min(L/(rings+1)*.22,r*.35);q+=[(ra,z-h),(ra*1.14,z-h*.8),(ra*1.14,z+h*.8),(ra,z+h)]
    return lathe(q+[(r1,L*.97),(r1*.94,L),(0,L)],mt,n,0,a,axis_(b-a))
def joint(p,ax,r,w,mt='main',glow=True,both=True):
    """a round joint: a drum with a stepped cover, a ring of bolts, a ring of light"""
    R=axis_(ax);lathe([(0,-w),(r*.92,-w),(r,-w*.9),(r,w*.9),(r*.92,w),(0,w)],'frame',40,0,p,R)
    for s in((1,-1) if both else (1,)):
        with on(p,R@np.diag([1,s,s])):
            lathe([(r*.90,w*.98),(r*.88,w*1.14),(r*.66,w*1.18),(r*.63,w*1.06),(r*.50,w*1.06),(r*.46,w*1.30),(r*.20,w*1.36),(r*.17,w*1.24),(0,w*1.24)],mt,40)
            if glow:lathe([(r*.61,w*1.08),(r*.52,w*1.08)],'glow',40)
            for k in range(8):a=k*tau/8;cyl((cos(a)*r*.77,sin(a)*r*.77,w*1.1),(cos(a)*r*.77,sin(a)*r*.77,w*1.26),r*.055,'gold',n=6)
def piston(a,b,r,k=.55):a,b=V(*a),V(*b);m=a+(b-a)*k;cyl(a,m,r,'frame',rings=2);cyl(m,b,r*.55,'chrome');joint(a,np.cross(b-a,V(.1,.2,1)),r*1.25,r*.9,'steel',False);joint(b,np.cross(b-a,V(.1,.2,1)),r*1.1,r*.8,'steel',False)
def hose(P,r=.03,mt='rubber',ribs=True,n=60):
    W=spl(P,n);R=r*(1+.16*(np.arange(n)%3==0)) if ribs else r;W=np.array([w_(q) for q in W]);tubes('hose',W,np.broadcast_to(R,n)*np.cbrt(abs(np.linalg.det(CUR[-1][:3,:3]))),M_(mt),9)
def rope(P,r,mt='gold',n=0):P=np.asarray(P,float);W=spl(P,n) if n else P;tubes('rope',np.array([w_(q) for q in W]),r*np.cbrt(abs(np.linalg.det(CUR[-1][:3,:3]))),M_(mt),8)
def sheet_(path,width,n,arch,nv,nu,u0=0.,u1=1.,k=1.,lift=0.,side=0.):
    C=spl(path,nu*4) if len(path)>2 else np.linspace(path[0],path[1],nu*4);U=np.linspace(0,1,nu*4);u=np.linspace(u0,u1,nu);C=np.column_stack([np.interp(u,U,C[:,j]) for j in range(3)]);w=np.interp(u,np.linspace(0,1,len(width)),width)*k;T=np.gradient(C,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];N=np.broadcast_to(V(*n),T.shape);N=N-T*(N*T).sum(1)[:,None];N/=np.linalg.norm(N,axis=1)[:,None];S=np.cross(T,N);v=np.linspace(-1,1,nv)
    A=np.broadcast_to(np.asarray(arch,float),()) if np.ndim(arch)==0 else np.interp(u,np.linspace(0,1,len(arch)),arch);A=np.broadcast_to(A,u.shape)+1e-4;x=np.sin(v[None]*A[:,None])/A[:,None];y=(np.cos(v[None]*A[:,None])-1)/A[:,None]
    return C[:,None]+S[:,None]*(x*w[:,None])[...,None]+N[:,None]*(y*w[:,None]+lift)[...,None]
def plate(path,width,n=(0,-1,0),arch=.7,th=.035,mt='main',trim='gold',inner=None,nv=11,nu=14,tr=None,slots=0,ridge=0.):
    """a bent plate along a way, as wide as given on each side, with an edge of gold and a second plate on top. arch: how far round it reaches (rad)"""
    X=sheet_(path,width,n,arch,nv,nu)
    if ridge:
        v=np.linspace(-1,1,nv);T=np.gradient(X,axis=0);S=np.gradient(X,axis=1);N=np.cross(S,T);N/=np.linalg.norm(N,axis=2)[...,None]+1e-9;s=np.sign((N*V(*n)).sum(2).mean());X=X+s*N*(ridge*(1-np.abs(v))[None,:,None])
    bm,F=grid_(X);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.faces.ensure_lookup_table();bm.normal_update()
    if sum(f.normal.dot(M.Vector(n)) for f in bm.faces)<0:bmesh.ops.reverse_faces(bm,faces=bm.faces)
    obj(bm,mt,min(.008,th*.22),2,solid=th,ang=30)
    if trim:
        E=np.vstack([X[:,0],X[-1,1:],X[::-1,-1][1:],X[0,::-1][1:]]);d=np.linalg.norm(np.diff(E,axis=0),axis=1);E=E[np.r_[True,d>1e-4]];rope(E,tr or th*.62,trim)
    if inner:
        Y=sheet_(path,width,n,arch,nv,nu,.10,.90,.66,th*.9)
        bm,F=grid_(Y);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.normal_update()
        if sum(f.normal.dot(M.Vector(n)) for f in bm.faces)<0:bmesh.ops.reverse_faces(bm,faces=bm.faces)
        obj(bm,inner,min(.010,th*.25),2,solid=th*1.2,ang=30)
    for k in range(slots):
        u=.30+.40*(k+.5)/slots;Z=sheet_(path,width,n,arch,7,2,u-.022,u+.022,.40,th*2.1);bm,F=grid_(Z);obj(bm,'glow',0)
    return X
def slab(out,th,mt='main',trim=None,bev=.012,R=None,p=(0,0,0),tr=.02,both=False):
    """a flat piece from its outline (x,z), facing -y"""
    q=np.asarray(out,float);bm=bmesh.new();a=[bm.verts.new((x,-th/2,z)) for x,z in q];b=[bm.verts.new((x,th/2,z)) for x,z in q];bm.faces.new(a);bm.faces.new(b[::-1]);n=len(q)
    for i in range(n):bm.faces.new((a[i],b[i],b[(i+1)%n],a[(i+1)%n]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    with on(p,R):
        obj(bm,mt,bev)
        if trim:
            E=np.vstack([q,q[:1]])
            for y in((-th/2,th/2) if both else (-th/2,)):rope(np.column_stack([E[:,0],np.full(len(E),y),E[:,1]]),tr,trim)
def curl(p,R,s,mt='gold',flip=1,r=.014,turns=1.3):
    """a cloud curl laid on a plate"""
    t=np.linspace(0,1,44);a=t*turns*tau;q=(1-.82*t)*.5;X=np.column_stack([flip*(q*np.cos(a)-.5),0*t-.006,q*np.sin(a)])*s;Y=bez((0,0,0),(flip*.10*s,0,-.5*s),(flip*.7*s,0,-.62*s),(flip*1.2*s,0,-.35*s),n=20)
    with on(p,R):rope(X,r,mt);rope(Y,np.linspace(r,r*.3,20),mt)
def strip(P,r=.014,mt='glow'):rope(P,r,mt)
def thruster(p,d,r,flame=0.,col=None):
    R=axis_(d)
    with on(p,R):
        lathe([(r*.55,-r*.7),(r*.95,-r*.5),(r,-r*.2),(r*.86,.0),(r*1.05,r*.5),(r*1.0,r*.55),(r*.80,.02),(r*.5,-r*.25),(0,-r*.3)],'frame',36);lathe([(r*.7,-.02),(r*.42,-r*.2),(0,-r*.22)],'white',30)
        for k in range(12):a=k*tau/12;box((cos(a)*r*1.0,sin(a)*r*1.0,r*.18),(r*.10,r*.34,r*.62),'steel',.006,r=rot(0,0,a))
        if flame:
            t=np.linspace(0,1,30)
            for q,k,al in((.62,1.,.30),(.36,.75,.75)):
                w=q*r*(1-t)**.7*(1+.10*np.sin(t*30));a=np.linspace(0,tau,20,endpoint=False);X=np.stack([np.outer(w,np.cos(a)),np.outer(w,np.sin(a)),np.repeat((t*flame*k)[:,None],20,1)],-1);W=np.array([w_(z) for z in X.reshape(-1,3)]);i=np.arange(600).reshape(30,20);j=np.roll(i,-1,1);F=np.stack([i[:-1],j[:-1],j[1:],i[1:]],-1).reshape(-1,4);mesh('fl',W,F,glowmat('fl',col if col is not None else srgb('#ff8030'),5. if q<.5 else 2.2,alpha='al'),al=np.repeat(al*(1-t)**1.2,20))
def greeb(a,b,n,s=.08,seed=0,mt=('frame','dark','steel')):
    """small boxes and pipes scattered in a box: the works between the plates"""
    r=np.random.default_rng(seed);a,b=V(*a),V(*b)
    for k in range(n):
        p=r.uniform(a,b);q=r.uniform(.5,1.6,3)*s
        if r.random()<.62:box(p,q,mt[r.integers(len(mt))],.006)
        else:d=np.eye(3)[r.integers(3)]*r.uniform(1.,3.)*s;cyl(p-d,p+d,s*r.uniform(.15,.35),mt[r.integers(len(mt))],rings=r.integers(0,4),n=14)
def segs(P,r0,r1,mt='frame',n=12,w=None):
    """a neck or a tail of rings along a way"""
    W=spl(P,n+1)
    for i in range(n):
        d=W[i+1]-W[i];L=np.linalg.norm(d);r=r0+(r1-r0)*i/n;lathe([(r*.70,-L*.5),(r*.95,-L*.38),(r,-L*.1),(r*1.0,L*.22),(r*.72,L*.45),(r*.6,L*.5)],mt,26,0,(W[i]+W[i+1])/2,axis_(d))
    return W
# ---------------------------------------------------------------- the pilot
NECK=.030
def pilot(who,at,R=None,s=1.,glow=.25,st=""):
    """somebody of the game who sits; `at` is where the seat meets the back of him"""
    f=open('/home/claude/art/pilots/%s%s.bin'%(who,st),'rb');j=json.loads(f.readline());b=f.read();old=set(bpy.data.objects);body=j['body'];kinds=j['kinds'];T=PE;pd='/home/claude/pet/assets/robes/'
    for p in j['parts']:
        a=p['at'];n=p['n']
        def tk(k,t,w):
            nonlocal a
            v=np.frombuffer(b,t,k*w,a).reshape(k,w);a+=k*w*4;return v
        q=dict(P=PE.B_(tk(n,'<f4',3)).astype(float),N=PE.B_(tk(n,'<f4',3)).astype(float),F=tk(p['ni'],'<i4',1).reshape(-1,3)[:,::-1]);DD=tk(n,'<i4',1)[:,0]
        if p['uv']:q['uv']=tk(n,'<f4',2)
        if p['uv2']:tk(n,'<f4',2)
        if p['col']:q['col']=tk(n,'<f4',4)
        if not p['mesh'].split('/')[-1].startswith('o_'):continue
        k=kinds[p['surf']];w=PE.WHO[who]
        if st in('_cl','_in') and 'head' in p['names']:q['P'][DD==p['names'].index('head'),2]-=NECK
        if st=='_in': # only what lies close to the body: no tails of a coat
            bj=lambda n_:PE.B_(np.array(j['bones'][n_][:3]));far=np.zeros(n,bool)
            for a_,b_ in(('th_l','sn_l'),('th_r','sn_r'),('sn_l','ft_l'),('sn_r','ft_r'),('pelvis','chest')):
                ii=np.isin(DD,[p['names'].index(z) for z in(a_,) if z in p['names']]);A0,B0=bj(a_),bj(b_);t_=np.clip((q['P']-A0)@(B0-A0)/((B0-A0)@(B0-A0)),0,1);far|=ii&(np.linalg.norm(q['P']-A0-t_[:,None]*(B0-A0),axis=1)>(.112 if a_!='pelvis' else .22))
            q['F']=q['F'][~far[q['F']].any(1)]
        if k in('silk','gauze'):
            m=bpy.data.materials.new('silk');m.use_nodes=True;nn=m.node_tree.nodes;l=m.node_tree.links;bs=nn['Principled BSDF'];c=PE.tex(m,pd+body+'_c.png');e=PE.tex(m,pd+body+'_e.png','uv',True);sp=nn.new('ShaderNodeSeparateColor');l.new(e.outputs[0],sp.inputs[0]);g=nn.new('ShaderNodeAttribute');g.attribute_name='fold';mu=nn.new('ShaderNodeVectorMath');mu.operation='SCALE';l.new(c.outputs[0],mu.inputs[0]);l.new(g.outputs['Fac'],mu.inputs['Scale']);l.new(mu.outputs[0],bs.inputs['Base Color']);l.new(sp.outputs[0],bs.inputs['Metallic']);l.new(mu.outputs[0],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=glow;bs.inputs['Roughness'].default_value=.55;bs.inputs['Sheen Weight'].default_value=.3
            if k=='gauze':bs.inputs['Alpha'].default_value=.6
        elif k=='hair':m=mat('bh',(PE.lin(w[3])+PE.lin(w[4]))*.5,rough=.4)
        elif k=='plain':m=mat('un',srgb('#1a1e28'),rough=.45,emit=srgb('#1a1e28'),power=.3)
        else:m=mat('hd',PE.lin(w[2]),rough=.55,sss=.2,emit=PE.lin(w[2]),power=.15)
        PE.part('pil',q,m,q['P'],q['N'],fold=.35+.75*(q['col'][:,0] if 'col' in q else np.ones(n)))
    v=np.array(j['bones']['head']);R0=np.stack([PE.B_(v[3:6]),PE.B_(v[6:9]),PE.B_(v[9:12])],1);PE.head(who,PE.B_(v[:3])-V(0,0,NECK if st in('_cl','_in') else 0),R0,glow=glow)
    A=CUR[-1]@mx(at,R,s)
    for o in set(bpy.data.objects)-old:o.matrix_world=M.Matrix(A.tolist())@o.matrix_world
def seat(w=.56,tall=1.45,rigs=True):
    """a chair with a shell round it, sticks for the hands, screens of light; the pilot sits at zero, the seat .42 above it"""
    box((0,-.10,.33),(w,.62,.14),'seat',.04);box((0,.27,.85),(w*.95,.14,1.0),'seat',.05,(.8,1),rot(-.12));box((0,.36,1.42),(.30,.12,.26),'seat',.04)
    for s in(-1,1):
        box((s*(w/2+.02),-.08,.42),(.09,.66,.20),'frame',.02);box((s*(w/2+.09),-.28,.60),(.13,.50,.08),'frame',.02,r=rot(-.1));cyl((s*(w/2+.09),-.46,.62),(s*(w/2+.07),-.50,.80),.022,'steel',rings=2);cyl((s*(w/2+.07),-.50,.79),(s*(w/2+.07),-.505,.86),.032,'rubber');box((s*(w/2+.07),-.505,.875),(.035,.035,.03),'amber',.005)
        rope([(s*.17,.18,1.28),(s*.15,-.02,1.05),(s*.09,-.10,.80),(s*.04,-.12,.62)],.016,'dark',20)
        if rigs:
            with on((s*.50,-.62,1.02),rot(-.25,0,s*.55)):
                slab([(-.17,-.10),(.17,-.10),(.17,.10),(-.17,.10)],.012,'soft')
                for k in range(4):box((-.10+.02*k,-.012,.06-.04*k),(.10+.05*(k%2),.004,.008),'white',0)
def plan(name,fn):globals().setdefault('PL',{})[name]=fn
