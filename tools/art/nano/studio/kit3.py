import bpy,sys,math,numpy as np,mathutils as M
from math import sin,cos,pi,tau
B='/home/claude/dl/animStX7/';V=lambda *a:np.array(a,float)
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
def fresh(samples=48,w=800,h=900):
    bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.engine='CYCLES';c=s.cycles;c.device='CPU';c.samples=samples;c.use_denoising=True;c.denoiser='OPENIMAGEDENOISE';c.max_bounces=5;c.diffuse_bounces=2;c.glossy_bounces=2;c.transmission_bounces=4;c.transparent_max_bounces=12;c.caustics_reflective=c.caustics_refractive=False;c.use_adaptive_sampling=True;c.adaptive_threshold=.03
    s.render.resolution_x=w;s.render.resolution_y=h;s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast' if 'AgX - Medium High Contrast' in [i.identifier for i in s.view_settings.bl_rna.properties['look'].enum_items] else 'None';s.cycles_curves.shape='RIBBONS';return s
def scene():return bpy.context.scene
def srgb(h):h=h.lstrip('#');c=np.array([int(h[i:i+2],16)/255 for i in(0,2,4)]);return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
# ---------------------------------------------------------------- bodies
def beast(name,action=None,frame=0,sub=2,edit=None,near=.0004,pose=None):
    """a CC0 animal: rest and posed points on the same triangles. edit(P)->P changes the rest shape"""
    bpy.ops.import_scene.gltf(filepath=B+'a/assets/models/quaternius-animals/glTF/%s.gltf'%name);s=scene();o=[o for o in s.objects if o.type=='MESH' and 'Ico' not in o.name][0];A=[q for q in s.objects if q.type=='ARMATURE'][0]
    import bmesh
    b=bmesh.new();b.from_mesh(o.data);bmesh.ops.remove_doubles(b,verts=b.verts,dist=near);b.to_mesh(o.data);b.free()
    d=o.modifiers.new('s','SUBSURF');d.levels=d.render_levels=sub
    if edit:
        n=len(o.data.vertices);q=np.empty(n*3,np.float32);o.data.vertices.foreach_get('co',q);W=np.array(o.matrix_world);q=q.reshape(-1,3);w=q@W[:3,:3].T+W[:3,3];w=edit(w);q=(w-W[:3,3])@np.linalg.inv(W[:3,:3]).T;o.data.vertices.foreach_set('co',q.astype(np.float32).ravel())
    def grab():
        bpy.context.view_layer.update();e=o.evaluated_get(bpy.context.evaluated_depsgraph_get());m=e.to_mesh();n=len(m.vertices);p=np.empty(n*3,np.float32);m.vertices.foreach_get('co',p);W=np.array(o.matrix_world);p=p.reshape(-1,3)@W[:3,:3].T+W[:3,3];m.calc_loop_triangles();t=np.empty(len(m.loop_triangles)*3,int);m.loop_triangles.foreach_get('vertices',t);k=np.empty(len(m.loop_triangles),int);m.loop_triangles.foreach_get('material_index',k);e.to_mesh_clear();return p.astype(float),t.reshape(-1,3),k
    A.data.pose_position='REST';R,T,K=grab();mats=[m.name for m in o.data.materials]
    bones={b.name:(np.array(A.matrix_world@b.head_local),np.array(A.matrix_world@b.tail_local)) for b in A.data.bones};P=R.copy();posed=bones
    if action:
        A.data.pose_position='POSE';a=[a for a in bpy.data.actions if a.name.split('|')[-1]==action][0];A.animation_data_create();A.animation_data.action=a
        if hasattr(A.animation_data,'action_slot'):A.animation_data.action_slot=a.slots[0]
        s.frame_set(int(frame),subframe=frame%1)
        for bn,(ax,an) in [(x,y) for x,L in (pose or {}).items() for y in (L if isinstance(L,list) else [L])]: # turned about a world axis through the head of the bone
            bpy.context.view_layer.update();q=A.pose.bones[bn];W=A.matrix_world;H=W@q.matrix;c=H.translation.copy();q.matrix=W.inverted()@(M.Matrix.Translation(c)@M.Matrix.Rotation(an,4,ax)@M.Matrix.Translation(-c)@H)
        P,_,_=grab();posed={b.name:(np.array(A.matrix_world@b.head),np.array(A.matrix_world@b.tail)) for b in A.pose.bones}
    for q in list(s.objects):bpy.data.objects.remove(q)
    return dict(R=R,P=P,T=T,K=K,mats=mats,rest=bones,bones=posed)
def blendmesh(path,obj,sub=2,edit=None):
    with bpy.data.libraries.load(B+path) as (a,b):b.objects=[obj]
    o=b.objects[0];s=scene();s.collection.objects.link(o);o.parent=None
    for m in list(o.modifiers):
        if m.type=='ARMATURE':o.modifiers.remove(m)
    d=o.modifiers.new('s','SUBSURF');d.levels=d.render_levels=sub;bpy.context.view_layer.update();e=o.evaluated_get(bpy.context.evaluated_depsgraph_get());m=e.to_mesh();n=len(m.vertices);p=np.empty(n*3,np.float32);m.vertices.foreach_get('co',p);W=np.array(o.matrix_world);p=p.reshape(-1,3)@W[:3,:3].T+W[:3,3];m.calc_loop_triangles();t=np.empty(len(m.loop_triangles)*3,int);m.loop_triangles.foreach_get('vertices',t);k=np.empty(len(m.loop_triangles),int);m.loop_triangles.foreach_get('material_index',k);e.to_mesh_clear();mats=[x.name for x in o.data.materials if x];bpy.data.objects.remove(o);p=p.astype(float)
    if edit:p=edit(p)
    return dict(R=p,P=p.copy(),T=t.reshape(-1,3),K=k,mats=mats)
def normals(P,T):
    f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);n=np.zeros_like(P)
    for i in range(3):np.add.at(n,T[:,i],f)
    return n/(np.linalg.norm(n,axis=1)[:,None]+1e-12)
# ---------------------------------------------------------------- noise
_r=np.random.default_rng(1);_G=_r.normal(size=(48,3));_f=_r.uniform(0,tau,48)
def noise(P,s=1.,o=0,oct=3):
    """soft value noise about -1..1"""
    v=0;a=1.
    for k in range(oct):
        g=_G[(k*7+o)%30:(k*7+o)%30+9];ph=_f[(k*7+o)%30:(k*7+o)%30+9];v=v+a*np.sin((P*s*2**k)@g.T+ph).sum(1)/3.2;a*=.5
    return v/1.6
def ss(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mixc(a,b,t):t=np.asarray(t)[:,None];return a*(1-t)+b*t
# ---------------------------------------------------------------- materials
def mat(name='m',col=None,attr=None,rough=.5,metal=0.,emit=None,power=0.,sheen=0.,sss=0.,alpha=None,coat=0.,bump=None,spec=.5,trans=0.,ior=1.45):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal;b.inputs['Coat Weight'].default_value=coat;b.inputs['Sheen Weight'].default_value=sheen;b.inputs['Subsurface Weight'].default_value=sss;b.inputs['Subsurface Radius'].default_value=(.1,.05,.04);b.inputs['Specular IOR Level'].default_value=spec;b.inputs['Transmission Weight'].default_value=trans;b.inputs['IOR'].default_value=ior
    if col is not None:b.inputs['Base Color'].default_value=(*col,1)
    if attr:a=n.new('ShaderNodeAttribute');a.attribute_name=attr;l.new(a.outputs['Color'],b.inputs['Base Color'])
    if emit is not None:
        if isinstance(emit,str):
            a=n.new('ShaderNodeAttribute');a.attribute_name=emit;l.new(a.outputs['Color'],b.inputs['Emission Color'])
        else:b.inputs['Emission Color'].default_value=(*emit,1)
        b.inputs['Emission Strength'].default_value=power
    if alpha is not None:
        if isinstance(alpha,str):a=n.new('ShaderNodeAttribute');a.attribute_name=alpha;l.new(a.outputs['Fac'],b.inputs['Alpha'])
        else:b.inputs['Alpha'].default_value=alpha
    if bump:
        t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=bump[0];t.inputs['Detail'].default_value=6;u=n.new('ShaderNodeBump');u.inputs['Strength'].default_value=bump[1];u.inputs['Distance'].default_value=bump[2] if len(bump)>2 else .02;c=n.new('ShaderNodeTexCoord');l.new(c.outputs['Object'],t.inputs['Vector']);l.new(t.outputs['Fac'],u.inputs['Height']);l.new(u.outputs['Normal'],b.inputs['Normal'])
    return m
def glowmat(name,col=None,power=5.,attr=None,alpha=None):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear();e=n.new('ShaderNodeEmission');e.inputs[1].default_value=power;o=n.new('ShaderNodeOutputMaterial')
    if attr:a=n.new('ShaderNodeAttribute');a.attribute_name=attr;l.new(a.outputs['Color'],e.inputs[0])
    else:e.inputs[0].default_value=(*col,1)
    if alpha:
        t=n.new('ShaderNodeBsdfTransparent');x=n.new('ShaderNodeMixShader');q=n.new('ShaderNodeAttribute');q.attribute_name=alpha;l.new(q.outputs['Fac'],x.inputs[0]);l.new(t.outputs[0],x.inputs[1]);l.new(e.outputs[0],x.inputs[2]);l.new(x.outputs[0],o.inputs[0])
    else:l.new(e.outputs[0],o.inputs[0])
    return m
def hairmat(name,rough=.32,rad=.45,glow=0.,random=.12,coat=0.):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear();o=n.new('ShaderNodeOutputMaterial');h=n.new('ShaderNodeBsdfHairPrincipled');a=n.new('ShaderNodeAttribute');a.attribute_name='col'
    try:h.model='CHIANG'
    except Exception:pass
    h.parametrization='COLOR';h.inputs['Roughness'].default_value=rough;h.inputs['Radial Roughness'].default_value=rad;h.inputs['Coat'].default_value=coat
    for k in('Random Roughness',):h.inputs[k].default_value=.2
    l.new(a.outputs['Color'],h.inputs['Color'])
    if glow>0:
        e=n.new('ShaderNodeEmission');e.inputs[1].default_value=glow;q=n.new('ShaderNodeAttribute');q.attribute_name='lit';x=n.new('ShaderNodeAddShader');l.new(q.outputs['Color'],e.inputs[0]);l.new(h.outputs[0],x.inputs[0]);l.new(e.outputs[0],x.inputs[1]);l.new(x.outputs[0],o.inputs[0])
    else:l.new(h.outputs[0],o.inputs[0])
    return m
# ---------------------------------------------------------------- things
def mesh(name,P,T,mt,smooth=True,**attrs):
    P=np.asarray(P,np.float32);T=np.asarray(T,np.int32);m=bpy.data.meshes.new(name);k=T.shape[1];m.vertices.add(len(P));m.vertices.foreach_set('co',P.ravel());m.loops.add(T.size);m.loops.foreach_set('vertex_index',T.ravel());m.polygons.add(len(T));m.polygons.foreach_set('loop_start',np.arange(len(T),dtype=np.int32)*k)
    try:m.polygons.foreach_set('loop_total',np.full(len(T),k,np.int32))
    except Exception:pass
    m.update(calc_edges=True);m.validate()
    if smooth:m.polygons.foreach_set('use_smooth',np.ones(len(m.polygons),bool))
    for a,v in attrs.items():
        v=np.asarray(v,np.float32)
        if v.ndim==2:q=m.attributes.new(a,'FLOAT_COLOR','POINT');q.data.foreach_set('color',np.column_stack([v,np.ones(len(v))]).astype(np.float32).ravel())
        else:q=m.attributes.new(a,'FLOAT','POINT');q.data.foreach_set('value',v)
    for x in (mt if isinstance(mt,list) else [mt]):m.materials.append(x)
    o=bpy.data.objects.new(name,m);scene().collection.objects.link(o);return o
def hair(name,X,rad,col,mt,lit=None):
    """X: strands x points x 3; rad: strands x points or points; col: strands x points x 3 or strands x 3"""
    n,k=X.shape[:2];h=bpy.data.hair_curves.new(name);h.add_curves([k]*n);h.points.foreach_set('position',X.astype(np.float32).ravel());rad=np.broadcast_to(rad,(n,k));q=h.attributes.get('radius') or h.attributes.new('radius','FLOAT','POINT');q.data.foreach_set('value',rad.astype(np.float32).ravel())
    def put(a,c):
        c=np.asarray(c);c=np.broadcast_to(c[:,None] if c.ndim==2 else c,(n,k,3));q=h.attributes.new(a,'FLOAT_COLOR','POINT');q.data.foreach_set('color',np.concatenate([c,np.ones((n,k,1))],2).astype(np.float32).ravel())
    put('col',np.clip(col,.002,1))
    if lit is not None:put('lit',lit)
    h.materials.append(mt);o=bpy.data.objects.new(name,h);scene().collection.objects.link(o);return o
def pick(b,n,weight=None,seed=0,P=None):
    """n random points on the skin: rest place, posed place, normal, frame that carries rest directions over to the pose"""
    r=np.random.default_rng(seed);R,P,T=b['R'],b['P'] if P is None else P,b['T'];A=np.linalg.norm(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]),axis=1)
    if weight is not None:A=A*np.clip(weight(R[T].mean(1)),0,None)
    i=r.choice(len(T),n,p=A/A.sum());u=r.random((n,2));u=np.where(u.sum(1)[:,None]>1,1-u,u);w=np.column_stack([1-u.sum(1),u]);t=T[i];NP=normals(P,T);NR=normals(R,T)
    q=lambda Q:(Q[t]*w[:,:,None]).sum(1);nr=q(NR);nr/=np.linalg.norm(nr,axis=1)[:,None]+1e-9;np_=q(NP);np_/=np.linalg.norm(np_,axis=1)[:,None]+1e-9
    e=np.stack([R[t[:,1]]-R[t[:,0]],R[t[:,2]]-R[t[:,0]],nr*.1],2);f=np.stack([P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]],np_*.1],2);F=f@np.linalg.pinv(e);return dict(r=q(R),p=q(P),n=np_,nr=nr,F=F,t=i)
def carry(s,d):q=np.einsum('nij,nj->ni',s['F'],d);return q/(np.linalg.norm(q,axis=1)[:,None]+1e-9)
def fur(name,b,n,length,flow,col,mt,lift=.35,rad=.0011,pts=6,seed=0,weight=None,clump=.35,curl=.10,droop=.0,tip=None,lit=None):
    """a coat: strands lie along flow(rest place, normal), a little lifted; they gather in small tufts"""
    r=np.random.default_rng(seed+5);s=pick(b,n,weight,seed);L=length(s['r'])*r.uniform(.72,1.15,n);d=flow(s['r'],s['nr']);d=d-s['nr']*(d*s['nr']).sum(1)[:,None];d=carry(s,d);N=s['n'];li=lift(s['r']) if callable(lift) else np.full(n,lift);w=r.normal(size=(n,3))*curl
    t=np.linspace(0,1,pts);X=np.empty((n,pts,3));a=N*li[:,None]+d*np.sqrt(np.clip(1-li**2,0,1))[:,None]+w*.6
    for k,u in enumerate(t):X[:,k]=s['p']+(a*u+(d-N*.35*li[:,None])*u*u*.45+w*u*u*.7)*L[:,None]+V(0,0,-1)*droop*(u*u*L)[:,None]
    if clump>0:
        from scipy.spatial import cKDTree
        m=max(8,n//22);j=cKDTree(s['p'][:m]).query(s['p'],workers=-1)[1]
        for k,u in enumerate(t):X[:,k]=X[:,k]*(1-clump*u**1.3)+X[j,k]*clump*u**1.3
    c=col(s['r'],s['nr']);c=c*r.uniform(.82,1.16,n)[:,None];C=np.repeat(c[:,None],pts,1)
    if tip is not None:
        q=tip(s['r']);C=C*(1-(t**1.6)[None,:,None]*.75)+q[:,None]*(t**1.6)[None,:,None]*.75
    prof=np.interp(t,[0,.25,.7,1],[.8,1,.65,.08]);return hair(name,X,rad*prof,C,mt,None if lit is None else np.repeat(lit(s['r'])[:,None],pts,1))
def flowing(name,roots,guides,per,spread,rad,col,mt,seed=0,wave=.03,pts=18,lit=None,taper=.02,close=.6):
    """long hair: every guide (points x 3) carries a lock of strands that fan out and gather again at the tip. roots unused when guides begin there"""
    r=np.random.default_rng(seed);G=np.asarray(guides);g,k=G.shape[:2];t=np.linspace(0,1,k);n=g*per;i=np.repeat(np.arange(g),per);X=G[i].copy();T=np.gradient(G,axis=1);T/=np.linalg.norm(T,axis=2)[...,None]+1e-9;a=np.cross(T,V(.31,.2,.93));a/=np.linalg.norm(a,axis=2)[...,None]+1e-9;c=np.cross(T,a);an=r.uniform(0,tau,n);q=np.sqrt(r.random(n));sp=(spread if np.ndim(spread)==0 else np.asarray(spread)[i]);env=np.interp(t,[0,.18,.55,1],[.55,1,.9,1-close])
    off=(np.cos(an)[:,None,None]*a[i]+np.sin(an)[:,None,None]*c[i])*(q*sp)[:,None,None]*env[None,:,None];ph=r.uniform(0,tau,(g,3));fr=r.uniform(5,9,(g,1));w=wave*np.stack([np.sin(fr*t+ph[:,m:m+1]) for m in range(3)],2)*(t**1.2)[None,:,None];fly=r.normal(size=(n,1,3))*(t**2)[None,:,None]*wave*.55;X=X+off+w[i]+fly
    cut=r.uniform(.72,1,n);u=t[None,:]*cut[:,None];Y=np.empty_like(X)
    f=u*(k-1);lo=np.clip(f.astype(int),0,k-2);fr_=(f-lo)[...,None];ii=np.arange(n)[:,None];Y=X[ii,lo]*(1-fr_)+X[ii,lo+1]*fr_
    C=col(i,np.broadcast_to(u,(n,k)),r) if callable(col) else col;prof=np.interp(t,[0,.1,.6,1],[.8,1,.75,taper]);return hair(name,Y,rad*prof,C,mt,None if lit is None else lit(i,np.broadcast_to(u,(n,k)),r))
def tubes(name,W,R,mt,k=8,**at):
    """ways (n x pts x 3) with radii (pts or n x pts)"""
    W=np.asarray(W,float)
    if W.ndim==2:W=W[None]
    n,p=W.shape[:2];R=np.broadcast_to(R,(n,p));T=np.gradient(W,axis=1);T/=np.linalg.norm(T,axis=2)[...,None]+1e-9;a=np.cross(T,V(.13,.27,.95));a/=np.linalg.norm(a,axis=2)[...,None]+1e-9;c=np.cross(T,a);A=np.linspace(0,tau,k,endpoint=False);X=W[:,:,None]+(np.cos(A)[None,None,:,None]*a[:,:,None]+np.sin(A)[None,None,:,None]*c[:,:,None])*R[:,:,None,None];ix=np.arange(n*p*k).reshape(n,p,k);j=np.roll(ix,-1,2);F=np.stack([ix[:,:-1],j[:,:-1],j[:,1:],ix[:,1:]],-1).reshape(-1,4)
    at={q:np.repeat(np.asarray(v).reshape(n*p,-1),k,0).squeeze() for q,v in at.items()};return mesh(name,X.reshape(-1,3),F,mt,**at)
def bez(*p,n=16):
    p=[np.asarray(q,float) for q in p];from_=np.linspace(0,1,n)[:,None]
    while len(p)>1:p=[a*(1-from_)+b*from_ for a,b in zip(p[:-1],p[1:])]
    return p[0]
def spl(p,n=40):
    from scipy.interpolate import CubicSpline
    p=np.asarray(p,float);d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))];return CubicSpline(d,p)(np.linspace(0,d[-1],n))
# ---------------------------------------------------------------- light and camera
def camera(at,frm,fov=32,dof=None,f=2.8):
    c=bpy.data.cameras.new('c');o=bpy.data.objects.new('c',c);scene().collection.objects.link(o);c.angle=math.radians(fov);o.location=frm;o.rotation_euler=(M.Vector(at)-M.Vector(frm)).to_track_quat('-Z','Y').to_euler();scene().camera=o;scene().render.film_transparent=False
    if dof:c.dof.use_dof=True;c.dof.focus_distance=dof;c.dof.aperture_fstop=f
    return o
def area(at,to,size,e,col=(1,1,1)):
    l=bpy.data.lights.new('a','AREA');l.energy=e;l.size=size;l.color=col;o=bpy.data.objects.new('a',l);o.location=at;o.rotation_euler=(M.Vector(to)-M.Vector(at)).to_track_quat('-Z','Y').to_euler();o.visible_camera=False;scene().collection.objects.link(o);return o
def point(at,e,col,size=.1):
    l=bpy.data.lights.new('p','POINT');l.energy=e;l.shadow_soft_size=size;l.color=col;o=bpy.data.objects.new('p',l);o.location=at;scene().collection.objects.link(o);return o
def sky(top,mid,low,k=1.,stars=0.,horizon=.0):
    w=bpy.data.worlds.new('w');scene().world=w;w.use_nodes=True;n=w.node_tree.nodes;l=w.node_tree.links;b=n['Background'];c=n.new('ShaderNodeTexCoord');s=n.new('ShaderNodeSeparateXYZ');r=n.new('ShaderNodeValToRGB');l.new(c.outputs['Generated'],s.inputs[0]);a=n.new('ShaderNodeMath');a.operation='MULTIPLY_ADD';a.inputs[1].default_value=.5;a.inputs[2].default_value=.5;t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=2.2;t.inputs['Detail'].default_value=8;m=n.new('ShaderNodeMapping');m.inputs['Scale'].default_value=(1,1,3.2);l.new(c.outputs['Generated'],m.inputs[0]);l.new(m.outputs[0],t.inputs['Vector']);z=n.new('ShaderNodeMath');z.operation='MULTIPLY_ADD';z.inputs[1].default_value=.22;l.new(t.outputs['Fac'],z.inputs[0]);l.new(s.outputs[2],a.inputs[0]);l.new(a.outputs[0],z.inputs[2]);l.new(z.outputs[0],r.inputs[0]);e=r.color_ramp.elements;e[0].position=.52+horizon;e[0].color=(*low,1);e[1].position=.98;e[1].color=(*top,1);x=e.new(.68+horizon);x.color=(*mid,1);l.new(r.outputs[0],b.inputs[0]);b.inputs[1].default_value=k
def shot(path):s=scene();s.render.filepath=path;s.render.image_settings.file_format='PNG';s.render.image_settings.color_depth='8';bpy.ops.render.render(write_still=True)
