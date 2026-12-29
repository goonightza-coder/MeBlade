"""Armour cut from the body itself: plates follow the figure, edges get gold. Front is -y, up z, the figure's left is +x."""
import sys,math,numpy as np
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from kit3 import *
import bpy,mathutils as M
from mathutils.bvhtree import BVHTree
SRC=__import__('os').environ.get('SRC','/tmp/vr/') # the figure the suits are built round: Vita, Darkness_Shibu, Sakurada_Fumiriya as .glb (a .vrm by another name)
V3=lambda *a:np.array(a,float)
def unit(v):v=np.asarray(v,float);return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
# ------------------------------------------------------------ the figure
def _import(name):
    old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=SRC+name+'.glb');new=[o for o in bpy.data.objects if o not in old]
    arm=[o for o in new if o.type=='ARMATURE'][0];arm.rotation_mode='XYZ';arm.rotation_euler.z+=math.pi;bpy.context.view_layer.update()
    return arm,{o.name.split('.')[0]:o for o in new if o.type=='MESH'},new
def _turn(arm,bone,axis,ang):
    if bone not in arm.pose.bones:return
    pb=arm.pose.bones[bone];mw=arm.matrix_world;h=mw@pb.head
    R=M.Matrix.Translation(h)@M.Matrix.Rotation(ang,4,M.Vector(axis))@M.Matrix.Translation(-h);pb.matrix=mw.inverted()@R@mw@pb.matrix;bpy.context.view_layer.update()
def _evaluated(o):
    ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();mw=np.array(o.matrix_world)
    P=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',P);P=P.reshape(-1,3)@mw[:3,:3].T+mw[:3,3]
    me.calc_loop_triangles();T=np.array([t.vertices for t in me.loop_triangles]);L=np.array([t.loops for t in me.loop_triangles]);mi=np.array([t.material_index for t in me.loop_triangles])
    uv=np.empty(len(me.loops)*2);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2)[L]
    mats=[s.material for s in o.material_slots];ev.to_mesh_clear();return P,T,uv,mi,mats
def _weights(o):
    names=[g.name for g in o.vertex_groups];G={}
    def group(n):
        s='L' if '_L_' in n else 'R' if '_R_' in n else ''
        for key,g in(('Thumb','ha'),('Index','ha'),('Middle','ha'),('Ring','ha'),('Little','ha'),('Hand','ha'),('LowerArm','la'),('UpperArm','ua'),('UpperLeg','ul'),('LowerLeg','ll'),('Foot','ft'),('ToeBase','ft')):
            if key in n and n.startswith(('J_Bip','J_Adj','J_Sec')) and 'Skirt' not in n:return g+s
        return 'neck' if n.endswith(('_Neck','_Head')) else 'torso'
    n=len(o.data.vertices)
    for v in o.data.vertices:
        for g in v.groups:
            k=group(names[g.group]);G.setdefault(k,np.zeros(n))[v.index]+=g.weight
    return G
def _imgs(m):
    for n in m.node_tree.nodes:
        if n.type=='TEX_IMAGE' and n.image:return n.image
def texmat(img,name,emit=.2,rough=.55,tint=None,sss=0.):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];t=n.new('ShaderNodeTexImage');t.image=img
    out=t.outputs[0]
    if tint is not None:
        bw=n.new('ShaderNodeRGBToBW');l.new(out,bw.inputs[0]);mu=n.new('ShaderNodeVectorMath');mu.operation='SCALE';mu.inputs[0].default_value=tuple(tint);l.new(bw.outputs[0],mu.inputs['Scale']);out=mu.outputs[0]
    l.new(out,b.inputs['Base Color']);l.new(out,b.inputs['Emission Color']);l.new(t.outputs[1],b.inputs['Alpha']);b.inputs['Emission Strength'].default_value=emit;b.inputs['Roughness'].default_value=rough;b.inputs['Specular IOR Level'].default_value=.2
    return m
def uvmesh(name,P,T,uv,mats,mi,smooth=True):
    o=mesh(name,P,T,list(mats),smooth);me=o.data
    if len(me.polygons)==len(T):
        u=me.uv_layers.new(name='uv');u.data.foreach_set('uv',np.asarray(uv,np.float32).ravel());me.polygons.foreach_set('material_index',np.asarray(mi,np.int32))
    else:print('lost faces',name,len(T),len(me.polygons))
    return o
class Fig:
    pass
def figure(base,headfile,legs=1.085,head_k=.93,arm=48,hair_tint=None,suit=('#17131a',.6,.1),glove='#201a1e',pose=None,fine=1,head=True,suitm=None):
    F=Fig();arm_o,ms,new=_import(base)
    for s,g in(('L',1),('R',-1)):
        _turn(arm_o,'J_Bip_%s_UpperArm'%s,(0,1,0),g*math.radians(arm));_turn(arm_o,'J_Bip_%s_LowerArm'%s,(0,1,0),g*math.radians(5));_turn(arm_o,'J_Bip_%s_LowerArm'%s,(1,0,0),math.radians(-9))
        _turn(arm_o,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*math.radians(4.5));_turn(arm_o,'J_Bip_%s_Foot'%s,(0,1,0),g*math.radians(4.5))
    if pose:pose(arm_o)
    mw=arm_o.matrix_world;J={b.name:np.array(mw@b.head) for b in arm_o.pose.bones};hz=J['J_Bip_C_Hips'][2]
    def up(P):
        P=np.array(P,float);z=P[...,2];P[...,2]=np.where(z<hz,z*legs,z+hz*(legs-1));return P
    J0=J['J_Bip_C_Neck'][2]
    body=ms['Body'];P,T,uv,mi,mats=_evaluated(body);G=_weights(body);skin=[i for i,m in enumerate(mats) if 'SKIN' in m.name][0];skinimg=_imgs(mats[skin])
    keep=mi==skin
    if not head:keep&=(P[T][:,:,2].min(1)<J0+.03)
    T,uv=T[keep],uv[keep];P=up(P)
    F.J={k:up(v) for k,v in J.items()};F.hz=F.J['J_Bip_C_Hips'][2];F.neck=F.J['J_Bip_C_Neck']
    headP=F.neck.copy()
    # weld by place, for the plates
    key=np.round(P/2e-5).astype(np.int64);used=np.unique(T);_,first,inv=np.unique(key[used],axis=0,return_index=True,return_inverse=True)
    remap=np.full(len(P),-1);remap[used]=inv.ravel();WP=P[used][first];WT=remap[T];W={k:np.bincount(inv.ravel(),v[used])/np.bincount(inv.ravel()) for k,v in G.items()}
    WT=WT[(WT[:,0]!=WT[:,1])&(WT[:,1]!=WT[:,2])&(WT[:,0]!=WT[:,2])]
    # undersuit, gloves, neck skin
    cen=P[T].mean(1);hand=(G.get('haL',0)+G.get('haR',0))[T].mean(1)>.45;neck=(cen[:,2]>F.neck[2]-.012)&(np.hypot(cen[:,0],cen[:,1]-F.neck[1])<.08)
    fm=np.where(neck&head,0,np.where(hand,2,1))
    m_skin=texmat(skinimg,'skinB',.28,.55);m_suit=suitm or mat('suit',srgb(suit[0]),rough=suit[1],metal=suit[2],sheen=.3,bump=(420,.35,.002));m_gl=mat('glove',srgb(glove),rough=.38,coat=.3,bump=(300,.2,.002))
    sh=np.ones(len(T),bool) if fine!=2 else (G.get('ftL',0)+G.get('ftR',0))[T].min(1)<.6 # a boot is made: nothing of the foot is drawn
    uvmesh('body',P,T[sh],uv[sh],[m_skin,m_suit,m_gl],fm[sh])
    # smooth normals and a finer skin for the plates
    for _ in range(fine):WP,WT,W=_subdivide(WP,WT,W)
    F.P=WP;F.T=WT;F.W=W;F.N=vnormals(WP,WT);F.bvh=BVHTree.FromPolygons(WP.tolist(),WT.tolist());F.shells=[]
    for o in new:bpy.data.objects.remove(o,do_unlink=True)
    F.headP=headP
    if not head:return F
    # head and hair from another file
    a2,ms2,new2=_import(headfile);nk=np.array(a2.matrix_world@a2.pose.bones['J_Bip_C_Neck'].head)
    for nm,o in ms2.items():
        if nm=='Icosphere':continue
        P2,T2,uv2,mi2,mats2=_evaluated(o)
        use=[i for i,m in enumerate(mats2) if nm!='Body' or 'HAIR' in m.name]
        if not use:continue
        k=np.isin(mi2,use);T2,uv2,mi2=T2[k],uv2[k],mi2[k];P2=headP+(P2-nk)*head_k
        newm=[]
        for i,m in enumerate(mats2):
            im=_imgs(m);isH='HAIR' in m.name;isE='EYE' in m.name
            newm.append(texmat(im,'h%d'%i,.55 if isE else .05 if isH else .14,.32 if isH else .55,hair_tint if isH else None) if im else mat('x',(0,0,0),alpha=0.))
        uu,ti=np.unique(T2,return_inverse=True);uvmesh('head_'+nm,P2[uu],ti.reshape(-1,3),uv2,newm,mi2)
    for o in new2:bpy.data.objects.remove(o,do_unlink=True)
    return F
def vnormals(P,T):
    fn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);N=np.zeros_like(P)
    for i in range(3):np.add.at(N,T[:,i],fn)
    return unit(N)
def _subdivide(P,T,W):
    E=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),axis=1);U,inv=np.unique(E,axis=0,return_inverse=True);inv=inv.ravel();n=len(T);mid=len(P)+np.arange(len(U))
    N=vnormals(P,T);a,b=U[:,0],U[:,1];pm=(P[a]+P[b])/2
    # round the new points along the normals of the two ends
    pm=pm+(((P[a]-P[b])*(N[a]-N[b])).sum(1)/8)[:,None]*unit(N[a]+N[b])
    m0,m1,m2=mid[inv[:n]],mid[inv[n:2*n]],mid[inv[2*n:]];i,j,k=T.T
    T2=np.concatenate([np.stack([i,m0,m2],1),np.stack([m0,j,m1],1),np.stack([m2,m1,k],1),np.stack([m0,m1,m2],1)])
    return np.vstack([P,pm]),T2,{q:np.r_[v,(v[a]+v[b])/2] for q,v in W.items()}
# ------------------------------------------------------------ coordinates on the body
def w(F,*k):return sum((F.W.get(q,np.zeros(len(F.P))) for q in k),np.zeros(len(F.P)))
def limb(F,a,b,side):
    """t along the bone 0..1, how much a point looks to the front and outward"""
    A,B=F.J[a],F.J[b];u=B-A;L=np.linalg.norm(u);u/=L;d=F.P-A;t=(d@u)/L;r=unit(d-(d@u)[:,None]*u)
    fr=V3(0,-1,0);fr=unit(fr-u*(fr@u));ou=V3(side,0,.25);ou=unit(ou-u*(ou@u));return t,r@fr,r@ou,L
def clip(P,N,T,s):
    """the part of a skin where s>0, cut cleanly"""
    inside=s>0;T=T[inside[T].any(1)];full=inside[T].all(1);out=[tuple(t) for t in T[full]];P2=list(P);N2=list(N);S2=list(s);cache={}
    def cut(i,j):
        k=(min(i,j),max(i,j))
        if k not in cache:
            t=s[i]/(s[i]-s[j]);cache[k]=len(P2);P2.append(P[i]+(P[j]-P[i])*t);N2.append(N[i]+(N[j]-N[i])*t);S2.append(0.)
        return cache[k]
    for tri in T[~full]:
        poly=[]
        for e in range(3):
            i,j=int(tri[e]),int(tri[(e+1)%3])
            if inside[i]:poly.append(i)
            if inside[i]!=inside[j]:poly.append(cut(i,j))
        for q in range(1,len(poly)-1):out.append((poly[0],poly[q],poly[q+1]))
    out=np.array(out,int).reshape(-1,3)
    if not len(out):return np.zeros((0,3)),np.zeros((0,3)),out,np.zeros(0)
    used,inv=np.unique(out,return_inverse=True);return np.array(P2)[used],unit(np.array(N2)[used]),inv.reshape(-1,3),np.array(S2)[used]
def chains(segs):
    """segments of index pairs made into ways"""
    nb={}
    for a,b in segs:nb.setdefault(a,[]).append(b);nb.setdefault(b,[]).append(a)
    seen=set();out=[]
    def walk(start):
        path=[start];cur=start
        while True:
            nxt=[q for q in nb[cur] if (min(cur,q),max(cur,q)) not in seen]
            if not nxt:return path
            q=nxt[0];seen.add((min(cur,q),max(cur,q)));path.append(q);cur=q
    for st in sorted(nb,key=lambda q:len(nb[q])!=1):
        while any((min(st,q),max(st,q)) not in seen for q in nb[st]):out.append(walk(st))
    return out
def rope(P,r,mt,smooth=0,closed=False,name='rope',k=8):
    P=np.asarray(P,float)
    if len(P)<2:return
    for _ in range(smooth):
        Q=P.copy();Q[1:-1]=P[1:-1]*.5+(P[:-2]+P[2:])*.25
        if closed:Q[0]=Q[-1]=P[0]*.5+(P[1]+P[-2])*.25
        P=Q
    keep=np.r_[True,np.linalg.norm(np.diff(P,axis=0),axis=1)>r*.25];P=P[keep]
    if len(P)>1:tubes(name,P,r,mt,k)
def shell(F,s,mt,off=.010,th=.005,smooth=4,trim=None,tr=.0042,line=None,lt=None,lr=.0022,keel=None,cast=True,esm=99,rsm=(6,8)):
    """a plate over the skin where s>0 (s in metres from the edge)"""
    P,N,T,S=clip(F.P,F.N,F.T,s)
    if not len(T):return
    E=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]);es=np.sort(E,axis=1);U,c=np.unique(es,axis=0,return_counts=True);B=U[c==1];onb=np.zeros(len(P),bool);onb[B]=True
    for it in range(smooth):
        Q=np.zeros_like(P);n=np.zeros(len(P))
        use=U[~(onb[U[:,0]]^onb[U[:,1]])]
        for a,b in((0,1),(1,0)):
            src=use[:,b];dst=use[:,a];m=(~onb[dst])
            np.add.at(Q,dst[m],P[src[m]]);np.add.at(n,dst[m],1)
        for a,b in((0,1),(1,0)):
            np.add.at(Q,B[:,a],P[B[:,b]]);np.add.at(n,B[:,a],1)
        m=n>0
        if it>=esm:m&=~onb
        P[m]=P[m]*.4+Q[m]/n[m][:,None]*.6
    off_=np.full(len(P),off,float)
    if keel is not None:off_=off_+keel(P,S)
    Q=P+N*off_[:,None]
    for i in range(len(Q)):
        hit=F.bvh.find_nearest(Q[i])
        if hit[0] is None:continue
        h=np.array(hit[0]);hn=np.array(hit[1]);d=(Q[i]-h)@hn
        if d<off*.85 and np.linalg.norm(Q[i]-h)<.05:Q[i]+=hn*(off*.85-d)
    Nq=vnormals(Q,T)
    if (Nq*N).sum()<0:T=T[:,::-1];Nq=-Nq
    o=mesh('plate',Q,T,mt)
    m=o.modifiers.new('s','SOLIDIFY');m.thickness=th;m.offset=1;m.use_even_offset=False
    b=o.modifiers.new('b','BEVEL');b.width=th*.35;b.segments=2;b.limit_method='ANGLE';b.angle_limit=math.radians(50)
    top=Q+Nq*th
    if cast:F.shells.append((top,T))
    if trim:
        for c_ in chains([tuple(x) for x in B]):rope(top[c_]-Nq[c_]*th*.3,tr,trim,rsm[0],c_[0]==c_[-1])
    if line:
        for dist in(line if isinstance(line,(list,tuple)) else [line]):
            ids={};pts=[];segs=[]
            for tri in T:
                cr=[]
                for e in range(3):
                    i,j=int(tri[e]),int(tri[(e+1)%3])
                    if (S[i]-dist)*(S[j]-dist)<0:
                        k=(min(i,j),max(i,j))
                        if k not in ids:
                            t=(dist-S[i])/(S[j]-S[i]);ids[k]=len(pts);pts.append(top[i]+(top[j]-top[i])*t+unit(Nq[i]+Nq[j])*lr*.5)
                        cr.append(ids[k])
                if len(cr)==2:segs.append(tuple(cr))
            pts=np.array(pts)
            for c_ in chains(segs):
                if len(c_)>6:rope(pts[c_],lr,lt or trim,rsm[1],c_[0]==c_[-1],k=6)
    return o
# ------------------------------------------------------------ ornaments
def front(F,x,z,lift=.002,y=-1.,d=1.):
    """the point of the armour seen from the front at (x,z)"""
    if not hasattr(F,'cast') or F.ncast!=len(F.shells):
        P=[];T=[];n=0
        for p,t in F.shells:P.append(p);T.append(t+n);n+=len(p)
        F.cast=BVHTree.FromPolygons(np.vstack(P).tolist(),np.vstack(T).tolist());F.ncast=len(F.shells)
    hit=F.cast.ray_cast((x,y if d>0 else -y,z),(0,d,0))
    return None if hit[0] is None else np.array(hit[0])-V3(0,d*lift,0)
def draw(F,pts,r,mt,taper=True,lift=.002,back=False):
    """a way of (x,z) laid on the armour"""
    run=[]
    def flush():
        if len(run)>2:
            P=np.array(run);R=r*np.interp(np.linspace(0,1,len(P)),[0,.08,.7,1],[.6,1.,.85,.3]) if taper else r;tubes('orn',P,R,mt,6)
        run.clear()
    for x,z in pts:
        p=front(F,x,z,lift,d=-1. if back else 1.)
        if p is None or (run and np.linalg.norm(p-run[-1])>.03):flush()
        if p is not None:run.append(p)
    flush()
def bez2(*p,n=60):return bez(*p,n=n)
def spiral(c,r,turns=1.4,a0=0.,d=1,n=60):
    t=np.linspace(0,1,n);a=a0+d*t*turns*tau;q=r*(1-.82*t);return np.column_stack([c[0]+q*np.cos(a),c[1]+q*np.sin(a)])
def mir(F,pts,r,mt,**k):
    draw(F,pts,r,mt,**k);draw(F,np.asarray(pts)*np.array([-1,1]),r,mt,**k)
def ball(p,r,mt,sq=(1,1,1),R=None,sub=3,name='ball'):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=(0,0,0));o=bpy.context.object;me=o.data;co=np.array([v.co for v in me.vertices])*r*np.array(sq)
    if R is not None:co=co@np.asarray(R).T
    me.vertices.foreach_set('co',(co+np.asarray(p)).ravel().astype(np.float32));me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool));me.materials.append(mt);me.update();return o
def torus(c,n,r,tr,mt,sq=1.,up=(0,0,1),k=48):
    n=unit(n);a=unit(np.cross(up,n));b=np.cross(n,a);t=np.linspace(0,tau,k);tubes('ring',np.asarray(c)+r*(np.cos(t)[:,None]*a+np.sin(t)[:,None]*b*sq),tr,mt,8)
def gem(F,x,z,r,gm,gold,sq=1.3,lift=.004,rays=0):
    p=front(F,x,z,lift)
    if p is None:return
    ball(p,r,gm,(1,.5,sq),sub=1 if rays<0 else 3);torus(p,(0,-1,0),r*1.12,r*.22,gold,sq)
    for i in range(max(rays,0)):
        a=i*tau/rays+tau/4;d=V3(math.cos(a),0,math.sin(a)*sq);tubes('ray',np.array([p+d*r*1.2+V3(0,.001,0),p+d*r*1.9,p+d*r*(2.7 if i%2==0 else 2.2)+V3(0,.006,0)]),np.array([r*.17,r*.12,r*.02]),gold,6)
    return p
def horn(P,r0,mt,n=40,r1=.0008,ridges=0):
    Q=spl(P,n) if len(P)>2 else np.linspace(P[0],P[1],n);t=np.linspace(0,1,n);R=r0*(1-t)**.8+r1
    if ridges:R=R*(1+.14*np.maximum(0,np.sin(t*ridges*tau))*(1-t))
    tubes('horn',Q,R,mt,10)
def patch(X,mt,th=0.,flip=False,name='patch',bevel=0.):
    """a grid of points (rows x columns) as a sheet"""
    n,m=X.shape[:2];i=np.arange(n*m).reshape(n,m);T=np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,4)
    if flip:T=T[:,::-1]
    o=mesh(name,X.reshape(-1,3),T,mt)
    if th:q=o.modifiers.new('s','SOLIDIFY');q.thickness=th;q.offset=0
    if bevel:q=o.modifiers.new('b','BEVEL');q.width=bevel;q.segments=2;q.limit_method='ANGLE'
    return o
def border(X,r,mt,sides=(1,1,1,1)):
    for on_,E in zip(sides,(X[0],X[-1],X[:,0],X[:,-1])):
        if on_:rope(E,r,mt,1)
