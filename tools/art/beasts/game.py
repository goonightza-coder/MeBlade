"""From the painted animals to what a phone can carry: a skin with every hair painted on it, cards of fur for the outline, locks that stream, eyes. Blender space in, game space out."""
from stage import *
import json,struct,cv2
BN=['body','hip','chest','n1','n2','n3','head','t1','t2','t3','t4','t5','fra','frb','frc','fla','flb','flc','hra','hrb','hrc','hla','hlb','hlc']
PAR=[-1,0,0,2,3,4,5,1,7,8,9,10,2,12,13,2,15,16,1,18,19,1,21,22]
TAKE={'Body':'body','Back':'hip','Torso':'hip','Torso2':'body','Torso3':'chest','Neck1':'n1','Neck2':'n2','Neck3':'n3','Head':'head','Tail1':'t1','Tail2':'t1','Tail3':'t2','Tail4':'t3','Tail5':'t3','Tail6':'t4','Tail7':'t5','Tail8':'t5'}
for a,b_ in(('L','l'),('R','r')):TAKE.update({'FrontShoulder.'+a:'f%sa'%b_,'FrontUpperLeg.'+a:'f%sa'%b_,'FrontLowerLeg.'+a:'f%sb'%b_,'IKFrontLeg.'+a:'f%sc'%b_,'FF.'+a:'f%sc'%b_,'BackShoulder.'+a:'h%sa'%b_,'BackLeg.'+a:'h%sa'%b_,'BackUpperLeg.'+a:'h%sb'%b_,'BackLowerLeg.'+a:'h%sc'%b_,'IKBackLeg.'+a:'h%sc'%b_,'FFB.'+a:'h%sc'%b_,**{'Ear%d.%s'%(i,a):'head' for i in(1,2,3,4)}})
def load(name,edit,pose,sub=1,near=.0004,action='Idle',frame=1):
    """rest (for the patterns), the shape the game rests in, uv, weights of our own bones"""
    bpy.ops.import_scene.gltf(filepath=B+'a/assets/models/quaternius-animals/glTF/%s.gltf'%name);s=scene();o=[o for o in s.objects if o.type=='MESH' and 'Ico' not in o.name][0];A=[q for q in s.objects if q.type=='ARMATURE'][0]
    import bmesh
    b=bmesh.new();b.from_mesh(o.data);bmesh.ops.remove_doubles(b,verts=b.verts,dist=near);b.to_mesh(o.data);b.free();n=len(o.data.vertices);q=np.empty(n*3,np.float32);o.data.vertices.foreach_get('co',q);W=np.array(o.matrix_world);q=q.reshape(-1,3)@W[:3,:3].T+W[:3,3];q=edit(q);o.data.vertices.foreach_set('co',((q-W[:3,3])@np.linalg.inv(W[:3,:3]).T).astype(np.float32).ravel())
    bpy.context.view_layer.objects.active=o;o.select_set(True);d=o.modifiers.new('s','SUBSURF');d.levels=d.render_levels=sub
    def grab():
        bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();m=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg);n=len(m.vertices);p=np.empty(n*3,np.float32);m.vertices.foreach_get('co',p);W=np.array(o.matrix_world);return m,(p.reshape(-1,3)@W[:3,:3].T+W[:3,3]).astype(float)
    A.data.pose_position='REST';m,R=grab();gn=[g.name for g in o.vertex_groups];w=np.zeros((len(R),len(BN)))
    for i,v in enumerate(m.vertices):
        for g in v.groups:
            k=TAKE.get(gn[g.group])
            if k:w[i,BN.index(k)]+=g.weight
    w/=w.sum(1)[:,None]+1e-9
    # uv of the smooth mesh
    e=bpy.data.objects.new('uv',m);s.collection.objects.link(e);bpy.ops.object.select_all(action='DESELECT');e.select_set(True);bpy.context.view_layer.objects.active=e;bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(72),island_margin=.008,scale_to_bounds=False);bpy.ops.object.mode_set(mode='OBJECT');m.calc_loop_triangles();nt=len(m.loop_triangles);T=np.empty(nt*3,int);m.loop_triangles.foreach_get('vertices',T);LT=np.empty(nt*3,int);m.loop_triangles.foreach_get('loops',LT);K=np.empty(nt,int);m.loop_triangles.foreach_get('material_index',K);uv=np.empty(len(m.loops)*2,np.float32);m.uv_layers.active.data.foreach_get('uv',uv);uv=uv.reshape(-1,2)[LT].reshape(nt,3,2).astype(float);mats=[x.name for x in o.data.materials]
    A.data.pose_position='POSE';a=[a for a in bpy.data.actions if a.name.split('|')[-1]==action][0];A.animation_data_create();A.animation_data.action=a
    if hasattr(A.animation_data,'action_slot'):A.animation_data.action_slot=a.slots[0]
    s.frame_set(frame)
    for bn,(ax,an) in [(x,y) for x,L in pose.items() for y in (L if isinstance(L,list) else [L])]:
        bpy.context.view_layer.update();q=A.pose.bones[bn];W=A.matrix_world;H=W@q.matrix;c=H.translation.copy();q.matrix=W.inverted()@(M.Matrix.Translation(c)@M.Matrix.Rotation(an,4,ax)@M.Matrix.Translation(-c)@H)
    _,P=grab();bones={b.name:(np.array(A.matrix_world@b.head),np.array(A.matrix_world@b.tail)) for b in A.pose.bones}
    # both sides alike
    from scipy.spatial import cKDTree
    j=cKDTree(R).query(R*V(-1,1,1))[1];P=(P+P[j]*V(-1,1,1))/2
    for o_ in list(s.objects):bpy.data.objects.remove(o_)
    return dict(R=R,P=P,T=T.reshape(-1,3),K=K,uv=uv,w=w,mats=mats,bones=bones)
def islands(T,uv):
    """which triangles hang together in the picture"""
    import scipy.sparse as sp;from scipy.sparse.csgraph import connected_components as cc
    k=np.round(uv.reshape(-1,2)*1e5).astype(np.int64);key=np.unique(np.column_stack([k,T.reshape(-1)]),axis=0,return_inverse=True)[1].reshape(-1,3);n=key.max()+1;g=sp.coo_matrix((np.ones(len(T)*2),(np.r_[key[:,0],key[:,1]],np.r_[key[:,1],key[:,2]])),(n,n));return cc(g,False)[1][key[:,0]],key
def paint(b,n,length,flow,col,size=2048,out=1024,seed=0,path=None,under=.42,ao=None,wid=2,plain=None):
    """draws every hair as a stroke on the unrolled skin"""
    R,P,T,uv=b['R'],b['P'],b['T'],b['uv'];isl,key=islands(T,uv);S=size;px=uv.copy();px[...,1]=1-px[...,1];px*=S;idm=np.full((S,S),-1,np.int32);order=np.argsort(isl)
    for i in range(len(T)):cv2.fillConvexPoly(idm,np.round(px[i]*16).astype(np.int32),int(isl[i]),lineType=8,shift=4)
    from scipy.ndimage import distance_transform_edt as edt
    d,(iy,ix)=edt(idm<0,return_indices=True);near=np.where(d<14,idm[iy,ix],-1)
    r=np.random.default_rng(seed);q=pick(b,n,None,seed);t=q['t'];A=np.stack([P[T[t,1]]-P[T[t,0]],P[T[t,2]]-P[T[t,0]]],2);U=np.stack([px[t,1]-px[t,0],px[t,2]-px[t,0]],2);J=U@np.linalg.pinv(A);bc=np.einsum('nij,nj->ni',np.linalg.pinv(A),q['p']-P[T[t,0]]);o=px[t,0]+np.einsum('nij,nj->ni',U,bc)
    f=flow(q['r'],q['nr']);f=f-q['nr']*(f*q['nr']).sum(1)[:,None];f=carry(q,f);f=f+r.normal(size=f.shape)*.09;L=np.clip(length(q['r'])*1.1,.075,.30)*r.uniform(.7,1.2,n);du=np.einsum('nij,nj->ni',J,f*L[:,None]);c=np.clip(col(q['r'],q['nr'])*r.uniform(.66,1.18,n)[:,None],0,1)
    if ao is not None:c=c*ao(q)[:,None]
    enc=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.clip(x,1e-9,None)**(1/2.4)-.055);img=np.zeros((S,S,3),np.uint8);key_=(f*0).sum(1)-q['r'][:,1]
    base=enc(np.clip(col(q['r'],q['nr']),0,1))*255;isq=isl[t]
    for k in range(isl.max()+1):
        m=np.flatnonzero(isq==k)
        if not len(m):continue
        ys,xs=np.where(near==k);y0,x0,y1,x1=max(ys.min()-2,0),max(xs.min()-2,0),min(ys.max()+3,S),min(xs.max()+3,S);lay=np.zeros((y1-y0,x1-x0,3),np.uint8);lay[:]=(enc(np.clip(c[m].mean(0)*under,0,1))*255)[::-1];m=m[np.argsort(-q['r'][m,1]+q['r'][m,2]*.0)]
        a=((o[m]-V(x0,y0))*8);e=a+du[m]*8;mid=(a+e)/2;c0=enc(np.clip(c[m]*.55,0,1))[:,::-1]*255;c1=enc(np.clip(c[m],0,1))[:,::-1]*255;c2=enc(np.clip(c[m]*1.22+.01,0,1))[:,::-1]*255;p1=(a*.55+e*.45);ai,pi_,ei=np.round(a).astype(int),np.round(p1).astype(int),np.round(e).astype(int)
        for z in range(len(m)):
            cv2.line(lay,ai[z],pi_[z],c0[z],wid,cv2.LINE_AA,3);cv2.line(lay,pi_[z],((pi_[z]+ei[z])//2),c1[z],wid,cv2.LINE_AA,3);cv2.line(lay,((pi_[z]+ei[z])//2),ei[z],c2[z],max(1,wid-1),cv2.LINE_AA,3)
        z=near[y0:y1,x0:x1]==k;img[y0:y1,x0:x1][z]=lay[z]
    if plain:
        for tri,cc in plain:
            for i in np.flatnonzero(tri):cv2.fillConvexPoly(img,np.round(px[i]*16).astype(np.int32),(enc(np.asarray(cc))*255)[::-1].tolist(),cv2.LINE_AA,4)
    img=np.where((near<0)[...,None],img[iy,ix],img);img=cv2.resize(img,(out,out),interpolation=cv2.INTER_AREA);cv2.imwrite(path,img);return key
def atlas(path,seed=1,W=1024,H=512):
    """eight locks of hair, tips up: brightness and cover"""
    r=np.random.default_rng(seed);S=2;im=np.zeros((H*S,W*S),np.float32);al=np.zeros_like(im);cw=W*S//8
    for k in range(8):
        n=[70,58,46,34,90,80,60,44][k];L=np.zeros((H*S,cw),np.float32);A=np.zeros_like(L);cx=cw/2
        for i in range(n):
            x0=cx+r.normal()*cw*(.17 if k<4 else .15);x0=np.clip(x0,cw*.12,cw*.88);tip=cx+(x0-cx)*(r.uniform(.2,1.1) if k<4 else r.uniform(.0,.9))+r.normal()*cw*.05;h=H*S*r.uniform(.55,.985)*(1 if i<n*.7 else .7);t=np.linspace(0,1,26);b_=r.normal()*cw*.06;x=x0+(tip-x0)*t**1.4+b_*np.sin(t*pi)+(np.sin(t*r.uniform(3,7)+r.uniform(0,6))*cw*.018*t);y=H*S-1-t*h;x=np.clip(x,4,cw-5);g=r.uniform(.45,1.)
            for j in range(25):
                th=max(1,int(round((7.5 if k<4 else 6.5)*(1-t[j])**.55+.6)));p=(int(x[j]*8),int(y[j]*8));q=(int(x[j+1]*8),int(y[j+1]*8));cv2.line(L,p,q,float(g*(.62+.42*t[j])),th,cv2.LINE_AA,3);cv2.line(A,p,q,1.,th,cv2.LINE_AA,3)
        im[:,k*cw:(k+1)*cw]=L;al[:,k*cw:(k+1)*cw]=A
    im=np.where(al>.02,im/np.maximum(al,.02),0);
    from scipy.ndimage import distance_transform_edt as edt
    _,(iy,ix)=edt(al<.5,return_indices=True);im=im[iy,ix];o=np.dstack([np.clip(im,0,1)*255]*3+[al*255]).astype(np.uint8);cv2.imwrite(path,cv2.resize(o,(W,H),interpolation=cv2.INTER_AREA))
def cards(q,L,Wd,flow,c0,c1,lift,seg=2,cell=(0,4),r=None,droop=.12,glow=0.,wave=1.,G=None,twist=.0):
    """strips of fur. q: pick(); or guides G (n x k x 3). gives arrays per corner"""
    r=r or np.random.default_rng(1);n=len(q['p']);k=seg+1;t=np.linspace(0,1,k);N=q['n']
    if G is None:
        d=flow(q['r'],q['nr']);d=d-q['nr']*(d*q['nr']).sum(1)[:,None];d=carry(q,d);li=np.broadcast_to(lift,(n,))[:,None];a=N*li+d*np.sqrt(np.clip(1-li**2,0,1));X=q['p'][:,None]+(a[:,None]*t[None,:,None]+(d-N*.5*li)[:,None]*(t**2)[None,:,None]*.35+V(0,0,-1)*droop*(t**2)[None,:,None])*L[:,None,None]-N[:,None]*.012
    else:X=np.asarray(G);d=X[:,-1]-X[:,0];d/=np.linalg.norm(d,axis=1)[:,None]
    D=np.gradient(X,axis=1);D/=np.linalg.norm(D,axis=2)[...,None]+1e-9;sd=np.cross(D,N[:,None]);sd/=np.linalg.norm(sd,axis=2)[...,None]+1e-9;u=np.cross(sd,D);tw=(r.normal(size=n)*twist)[:,None,None];sd=sd*np.cos(tw)+u*np.sin(tw);w=np.interp(t,[0,.3,1],[.8,1,.9])[None,:,None]*Wd[:,None,None]*.5;P=np.stack([X-sd*w,X+sd*w],2)
    ce=r.integers(*cell,size=n);fl=r.random(n)<.5;u0=(ce+np.where(fl,.96,.04))/8;u1=(ce+np.where(fl,.04,.96))/8;UV=np.stack([np.stack([np.broadcast_to(u0[:,None],(n,k)),np.broadcast_to((1-t*.985)*.5,(n,k))],-1),np.stack([np.broadcast_to(u1[:,None],(n,k)),np.broadcast_to((1-t*.985)*.5,(n,k))],-1)],2)
    C=c0[:,None]*(1-t[None,:,None]**1.2)+c1[:,None]*t[None,:,None]**1.2;C=C*r.uniform(.82,1.15,n)[:,None,None];C=np.stack([C,C],2);nn=N[:,None]*.8+u*.35*np.sign((u*N[:,None]).sum(-1,keepdims=True)+1e-6);nn/=np.linalg.norm(nn,axis=-1)[...,None];nn=np.stack([nn,nn],2)
    wv=np.broadcast_to((t**1.5*wave)[None,:,None],(n,k,2));gl=np.broadcast_to((ss(.35,1.,t)*glow)[None,:,None],(n,k,2));ix=np.arange(n*k*2).reshape(n,k,2);F=np.concatenate([np.stack([ix[:,:-1,0],ix[:,:-1,1],ix[:,1:,1]],-1)[:,:,None],np.stack([ix[:,:-1,0],ix[:,1:,1],ix[:,1:,0]],-1)[:,:,None]],2).reshape(n,-1,3)
    return dict(P=P.reshape(-1,3),N=nn.reshape(-1,3),uv=UV.reshape(-1,2),c=C.reshape(-1,3),wave=wv.reshape(-1),glow=gl.reshape(-1),root=np.repeat(np.arange(n),k*2),T=F,q=q)
def tri_w(b,q):
    """weights at picked points"""
    t=b['T'][q['t']];A=np.stack([b['P'][t[:,1]]-b['P'][t[:,0]],b['P'][t[:,2]]-b['P'][t[:,0]]],2);bc=np.einsum('nij,nj->ni',np.linalg.pinv(A),q['p']-b['P'][t[:,0]]);bc=np.column_stack([1-bc.sum(1),bc]);return (b['w'][t]*bc[...,None]).sum(1)
def join(b,L,lod=True,seed=3):
    r=np.random.default_rng(seed);o=0;A={k:[] for k in('P','N','uv','c','wave','glow','w')};F=[]
    for c in L:
        for k in('P','N','uv','c','wave','glow'):A[k].append(c[k])
        A['w'].append(tri_w(b,c['q'])[c['root']]);F+=[f+o for f in c['T']];o+=len(c['P'])
    A={k:np.concatenate(v) for k,v in A.items()};i=r.permutation(len(F));F=[F[j] for j in i];A['T']=np.concatenate(F);A['lod']=[np.concatenate(F[:int(len(F)*f)]) for f in(.55,.28)] if lod else [];return A
def eyeball(b,mask,iris,tilt=.62,lid=-.05,size=.8,off=.30,drop=.08,ahead=V(0,-1,0),shade=(.010,.010,.016)):
    """dark ball, iris, pupil, slanting lid: corners with colour and light"""
    P,T,R=b['P'],b['T'],b['R'];N=normals(P,T);O=[];hi=BN.index('head')
    def put(p,t,c,e,n):O.append((np.asarray(p,float),np.asarray(t,int),np.tile(c,(len(p),1)),np.full(len(p),e),np.broadcast_to(n,(len(p),3))))
    et=T[mask];i=np.unique(et);m=np.zeros(len(P),int);m[i]=np.arange(len(i));put(P[i],m[et],shade,0,N[i])
    for q in(-1,1):
        i=np.unique(et);i=i[R[i][:,0]*q>0];c=P[i].mean(0);nn=N[i].mean(0);nn/=np.linalg.norm(nn);sz=np.linalg.norm(P[i]-c,axis=1).max();a=np.cross(nn,V(0,0,1));a/=np.linalg.norm(a)
        u=np.cross(a,nn);u=u if u[2]>0 else -u;t=np.linspace(0,tau,21)[:-1];c=c-u*sz*drop;inner=1 if a@ahead>0 else -1
        def disc(r0,f,col,e,sx=1.):put(np.vstack([c+nn*sz*f,c+nn*sz*f+(np.cos(t)[:,None]*a*sx+np.sin(t)[:,None]*u)*r0*sz]),[[0,k+1,(k+1)%20+1] for k in range(20)],col,e,nn)
        disc(size,off,np.asarray(iris)*.22,.6);disc(size*.80,off+.03,iris,1.);disc(size*.34,off+.06,(.002,.002,.004),0);x=np.linspace(-1.02,1.02,9);lo=c+nn*sz*(off+.10)+x[:,None]*a*sz+(lid-x[:,None]*inner*tilt*.55-.10*(x[:,None])**2)*u*sz+u*sz*.20;hi_=c+nn*sz*(off-.30)+x[:,None]*a*sz*1.0+u*sz*(.95-.25*x[:,None]**2);put(np.vstack([lo,hi_]),[f for k in range(8) for f in([k,k+1,10+k],[k,10+k,9+k])],shade,0,nn)
    o=0;F=[];
    for p,t,*_ in O:F.append(t+o);o+=len(p)
    A=dict(P=np.vstack([x[0] for x in O]),T=np.vstack(F),c=np.vstack([x[2] for x in O]),glow=np.concatenate([x[3] for x in O]),N=np.vstack([x[4] for x in O]));A['w']=np.zeros((len(A['P']),len(BN)));A['w'][:,hi]=1;return A
def claws(A,feet,R_=.022,L=.10,col=(.02,.02,.03),n=4,wide=.105,z=.075):
    """small dark claws in front of the paws, added to the solid part. feet: [(place of the tip of the paw, bone)]"""
    for (p,bone) in feet:
        for k in range(n):
            o=V(*p)+V((k-(n-1)/2)*2*wide/(n-1),.035*abs(k-(n-1)/2),z);t=np.linspace(0,tau,7)[:-1];q=np.vstack([o+np.column_stack([np.cos(t)*R_,0*t+.03,np.sin(t)*R_]),o+V(0,-L*.55,-.004)+np.column_stack([np.cos(t)*R_*.6,0*t,np.sin(t)*R_*.6]),[o+V(0,-L,-z*.75)]]);F=[f for i in range(6) for f in([i,(i+1)%6,6+(i+1)%6],[i,6+(i+1)%6,6+i],[6+i,6+(i+1)%6,12])];m=len(A['P']);A['P']=np.vstack([A['P'],q]);A['T']=np.vstack([A['T'],np.array(F)+m]);A['c']=np.vstack([A['c'],np.tile(col,(13,1))]);A['glow']=np.r_[A['glow'],np.zeros(13)];w=np.zeros((13,len(BN)));w[:,BN.index(bone)]=1;A['w']=np.vstack([A['w'],w]);A['N']=np.vstack([A['N'],np.tile(V(0,-.7,.7),(13,1))])
    return A
def out(path,scale,b,body,cards_,solid,at,beast):
    """writes the three surfaces"""
    G=lambda p:np.column_stack([-p[:,0],p[:,2],p[:,1]]);S=scale;h={'bones':BN,'parent':PAR,'surf':[],'beast':beast};blob=[]
    def surf(n,A,uv=None):
        w=A['w'];i=np.argsort(-w,1)[:,:4];v=np.take_along_axis(w,i,1);v/=v.sum(1)[:,None]+1e-9;nv=len(A['P']);T=A['T'];g=normals(A['P'],T);dg=[len(x)*3 for x in A.get('lod',[])];h['surf'].append([n,nv,T.size,dg]);z=np.zeros(nv)
        for x in(G(A['P'])*S,G(A['N']),A.get('uv',np.zeros((nv,2))),np.column_stack([A.get('c',np.ones((nv,3))),A.get('wave',z)]),A.get('glow',z),v):blob.append(np.asarray(x,'<f4').tobytes())
        blob.append(i.astype('<i4').tobytes());blob.append(T.astype('<i4').tobytes());[blob.append(x.astype('<i4').tobytes()) for x in A.get('lod',[])];print(n,nv,len(T),dg)
    surf('body',body);surf('cards',cards_);surf('solid',solid);g=lambda p:[float(-p[0]*S),float(p[2]*S),float(p[1]*S)];h['beast']['at']=[g(at[n]) for n in BN];h['beast']['feet']=[[k,g(v)] for k,v in beast['feet']]
    for k in('saddle',):h['beast'][k]=g(beast[k])
    j=json.dumps(h).encode();j+=b' '*(-len(j)%4);open(path,'wb').write(struct.pack('<I',len(j))+j+b''.join(blob))
def corners(b,key,sel):
    """one point for every corner of the picture"""
    T,uv=b['T'][sel],b['uv'][sel];k=key[sel];u,f,inv=np.unique(k.reshape(-1),return_index=True,return_inverse=True);v=T.reshape(-1)[f];N=normals(b['P'],b['T']);t=uv.reshape(-1,2)[f].copy();t[:,1]=1-t[:,1];return dict(P=b['P'][v],N=N[v],uv=t,T=inv.reshape(-1,3),w=b['w'][v])
