"""Poses, colours and pictures of the machines. python3 robshow.py Q what,what   what: kind | kind:open | kind:fly | kind:head"""
from rob import *
def ik(a,c,l1,l2,to):
    a,c,to=V(*a),V(*c),V(*to);d=c-a;D=min(np.linalg.norm(d),(l1+l2)*.9995);u=d/np.linalg.norm(d);c=a+u*D;x=(l1*l1-l2*l2+D*D)/(2*D);h=max(l1*l1-x*x,0)**.5;q=to-u*(to@u);q/=np.linalg.norm(q)+1e-9;return a+u*x+q*h,c
XR=[0.]
LIGHT=nrm3(V(-.55,-.62,.62))
def toon(name,col,sh=None,hi=None,spec=.0,rim=(.25,.45,1.),rk=.30,emit=0.,line=.55,grad=.0):
    """flat anime colour: three steps of light, dirt in the corners, a light line on the edges, cold light from behind"""
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear();c=srgb(col);sh=c*V(.20,.23,.40)+V(.004,.006,.018) if sh is None else srgb(sh);hi=np.clip(c*1.10+.02,0,.95) if hi is None else srgb(hi);g=n.new('ShaderNodeNewGeometry')
    def ma(op,a,b=0.,c_=0.):
        t=n.new('ShaderNodeMath');t.operation=op
        for i,x in enumerate((a,b,c_)):
            if isinstance(x,(int,float)):t.inputs[i].default_value=float(x)
            else:l.new(x,t.inputs[i])
        return t.outputs[0]
    def ve(op,a,b):
        t=n.new('ShaderNodeVectorMath');t.operation=op
        for i,x in enumerate((a,b)):
            if isinstance(x,(tuple,list,np.ndarray)):t.inputs[i].default_value=tuple(float(z) for z in x)
            elif isinstance(x,(int,float)):t.inputs['Scale'].default_value=x
            else:l.new(x,t.inputs[i])
        return t.outputs['Value'] if op=='DOT_PRODUCT' else t.outputs[0]
    def mix(f,a,b,mode='MIX'):
        t=n.new('ShaderNodeMix');t.data_type='RGBA';t.blend_type=mode;t.clamp_result=False
        for i,x in((0,f),(6,a),(7,b)):
            if isinstance(x,(int,float)):t.inputs[i].default_value=x
            elif isinstance(x,np.ndarray) or isinstance(x,tuple):t.inputs[i].default_value=(*[float(z) for z in x],1)
            else:l.new(x,t.inputs[i])
        return t.outputs[2]
    st=lambda x,a,b:(lambda t:t)(mr(x,a,b))
    def mr(x,a,b,c0=0.,c1=1.):t=n.new('ShaderNodeMapRange');t.interpolation_type='SMOOTHSTEP';t.inputs[1].default_value=a;t.inputs[2].default_value=b;t.inputs[3].default_value=c0;t.inputs[4].default_value=c1;l.new(x,t.inputs[0]);return t.outputs[0]
    N=g.outputs['Normal'];d=ve('DOT_PRODUCT',N,tuple(LIGHT));base=mix(mr(d,-.18,.10),tuple(sh),tuple(c*V(.42,.45,.60)));base=mix(mr(d,.30,.42),base,tuple(c*.80));base=mix(mr(d,.72,.84),base,tuple(hi))
    # a soft fall of tone over every plate
    p=ve('DOT_PRODUCT',g.outputs['Position'],(.35,.1,1.));no=n.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=1.6;no.inputs['Detail'].default_value=1;l.new(g.outputs['Position'],no.inputs['Vector']);base=ve('SCALE',base,1.);t=base.node;l.new(mr(no.outputs['Fac'],.3,.7,.80,1.14),t.inputs['Scale'])
    ao=n.new('ShaderNodeAmbientOcclusion');ao.samples=6;ao.inputs['Distance'].default_value=.22;base=mix(mr(ao.outputs['AO'],.80,.35),base,tuple(c*V(.06,.07,.13)+V(.002,.003,.010)))
    if line:be=n.new('ShaderNodeBevel');be.samples=4;be.inputs['Radius'].default_value=.011;e=ve('DOT_PRODUCT',be.outputs[0],N);base=mix(ma('MULTIPLY',mr(e,.985,.90),line),base,tuple(np.clip(c*1.5+.18,0,1.4)))
    fr=n.new('ShaderNodeLayerWeight');fr.inputs[0].default_value=.35;back=mr(ve('DOT_PRODUCT',N,tuple(nrm3(V(.75,.62,.25)))),.10,.55);base=mix(ma('MULTIPLY',back,rk),base,tuple(V(*rim)*1.5),'ADD')
    if spec:base=mix(ma('MULTIPLY',mr(ve('DOT_PRODUCT',N,tuple(nrm3(LIGHT+V(-.15,-1,.10)))),.955,.985),spec),base,(1.,1.,1.1),'ADD')
    em=n.new('ShaderNodeEmission');l.new(base,em.inputs[0]);em.inputs[1].default_value=1.+emit
    # shadows that fall from one part on another
    df=n.new('ShaderNodeBsdfDiffuse');l.new(base,df.inputs[0]);mx_=n.new('ShaderNodeMixShader');mx_.inputs[0].default_value=.30;l.new(em.outputs[0],mx_.inputs[1]);l.new(df.outputs[0],mx_.inputs[2]);o=n.new('ShaderNodeOutputMaterial')
    if XR[0]:t=n.new('ShaderNodeBsdfTransparent');x=n.new('ShaderNodeMixShader');x.inputs[0].default_value=1-XR[0];l.new(t.outputs[0],x.inputs[1]);l.new(mx_.outputs[0],x.inputs[2]);l.new(x.outputs[0],o.inputs[0]);return m
    l.new(mx_.outputs[0],o.inputs[0]);return m
def energy(name,lo,hi,power=1.6,alpha=1.):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear();g=n.new('ShaderNodeNewGeometry');d=n.new('ShaderNodeVectorMath');d.operation='DOT_PRODUCT';d.inputs[1].default_value=tuple(LIGHT);l.new(g.outputs['Normal'],d.inputs[0]);r=n.new('ShaderNodeValToRGB');l.new(d.outputs['Value'],r.inputs[0]);e=r.color_ramp;e.elements[0].position=.0;e.elements[0].color=(*srgb(lo),1);e.elements[1].position=.75;e.elements[1].color=(*srgb(hi),1)
    f=n.new('ShaderNodeLayerWeight');f.inputs[0].default_value=.45;mx_=n.new('ShaderNodeMix');mx_.data_type='RGBA';l.new(f.outputs['Facing'],mx_.inputs[0]);l.new(r.outputs[0],mx_.inputs[6]);mx_.inputs[7].default_value=(*srgb(hi),1);em=n.new('ShaderNodeEmission');l.new(mx_.outputs[2],em.inputs[0]);em.inputs[1].default_value=power;o=n.new('ShaderNodeOutputMaterial')
    if XR[0]:alpha=min(alpha,1-XR[0]*.8)
    if alpha<1:t=n.new('ShaderNodeBsdfTransparent');x=n.new('ShaderNodeMixShader');x.inputs[0].default_value=alpha;l.new(t.outputs[0],x.inputs[1]);l.new(em.outputs[0],x.inputs[2]);l.new(x.outputs[0],o.inputs[0])
    else:l.new(em.outputs[0],o.inputs[0])
    return m
def ink():
    m=bpy.data.materials.new('ink');m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear();g=n.new('ShaderNodeNewGeometry');lp=n.new('ShaderNodeLightPath');e=n.new('ShaderNodeEmission');e.inputs[0].default_value=(.004,.005,.012,1);t=n.new('ShaderNodeBsdfTransparent');x=n.new('ShaderNodeMixShader');a=n.new('ShaderNodeMath');a.operation='MULTIPLY';s=n.new('ShaderNodeMath');s.operation='SUBTRACT';s.inputs[0].default_value=1;l.new(g.outputs['Backfacing'],s.inputs[1]);l.new(s.outputs[0],a.inputs[0]);l.new(lp.outputs['Is Camera Ray'],a.inputs[1]);l.new(a.outputs[0],x.inputs[0]);l.new(t.outputs[0],x.inputs[1]);l.new(e.outputs[0],x.inputs[2]);o=n.new('ShaderNodeOutputMaterial');l.new(x.outputs[0],o.inputs[0]);return m
def mats_(q):
    c=q['col'];r=srgb(q['glow'])*.55;R=dict(A=toon('A',c[0],spec=.5,rim=r,rk=.5),B=toon('B',c[1],spec=.35,rim=r,rk=.45),C=toon('C',c[2],spec=.7,rim=r,rk=.25,line=.8),S=toon('S','#8d97a8',spec=.6,rim=r,rk=.4),D=toon('D','#23262f',rim=r,rk=.22,line=.45),K=toon('K','#0a0c12',rim=r,rk=.1,line=0),seat=toon('seat','#2a2e38',rim=r,rk=.3))
    e=q['en'];R.update(E=energy('E',e[0],e[1],.85),glow2=energy('g2',e[1],e[2],1.0),glow=energy('gl',q['glow'],q['glow'],1.9),wall=energy('wl',e[0],e[1],1.1,.26),glow3=energy('g3',*q.get('veil',(e[0],e[1])),1.05,.62));return R
Q_=dict(
 aegis=dict(head='aegis',col=('#dde3f0','#22397a','#f0a030'),glow='#30a8ff',en=('#0a3cc8','#2a90ff','#d8f4ff'),back=bk_aegis,arm_=ar_sword(L=1.42),shield='blade'),
 shadow=dict(head='shadow',col=('#2a2b38','#15151d','#c81c2c'),glow='#ff2838',en=('#6c0010','#f01c30','#ffd0c8'),back=bk_shadow,arm_=ar_sword(L=1.46,w=.070,guard='shadow'),spike=1.12),
 divine=dict(head='divine',col=('#ece4e0','#bdb0d8','#e6a634'),glow='#ffa826',en=('#c87c10','#ffc44c','#fff6d8'),veil=('#8c7cf0','#e8d8ff'),back=bk_divine,arm_=ar_sword(L=1.50,w=.060),spike=.95),
 titan=dict(head='titan',col=('#353a40','#1d2126','#8c969c'),glow='#7cff30',en=('#2a9c08','#7cf428','#eeffc8'),back=bk_titan,arm_=ar_titan,bulk=1.30,calf=1.30,fore=1.32,foot=1.25,sh=1.12,spike=.55),
 meteor=dict(head='meteor',col=('#e2e2ea','#8c1424','#e4e8ee'),glow='#ff3c44',en=('#a00418','#ff2c40','#ffd8d0'),back=bk_meteor,arm_=ar_sword(L=1.45,w=.066),spike=1.0),
 nexus=dict(head='nexus',col=('#dce4f2','#1c2c60','#5c78b8'),glow='#38c8ff',en=('#0858d0','#30b4ff','#dcfaff'),back=bk_nexus,arm_=ar_sword(L=1.40,w=.062),spike=1.05))
H0=1.035
def frames(ps,q):
    W=q.get('bulk',1.);fk=q.get('foot',1.)*1.42;J={};hp=V(*ps.get('hip',(0,0,H0)));hr=ps.get('hr',rot());tr=ps.get('tr',hr);cr=ps.get('cr',tr);J['hips']=mx(hp,hr);w=hp+hr@V(0,0,.075);J['waist']=mx(w,tr);c=w+tr@V(0,0,.150);J['chest']=mx(c,cr);J['hatch']=mx(c,cr);hd_=c+cr@V(0,-.012,.375+ps.get('hz',0));J['head']=mx(hd_,ps.get('head',cr),ps.get('hs',q.get('hs',.92)))
    for n,s in(('l',1),('r',-1)):
        a=hp+hr@V(s*.088*W,0,-.030);t=V(*ps['ft_'+n]);L1,L2=.45,.45;kn,an=ik(a,t,L1,L2,V(*ps.get('kn_'+n,(s*.35,-1,0))));kf=V(*ps.get('kn_'+n,(s*.35,-1,0)))
        def fr(a,b,f):Z=nrm3(a-b);Y=-f;Y=nrm3(Y-Z*(Y@Z));return np.column_stack([np.cross(Y,Z),Y,Z])
        J['th_'+n]=mx(a,fr(a,kn,kf));J['sn_'+n]=mx(kn,fr(kn,an,kf));J['ft_'+n]=mx(an,ps.get('fr_'+n,rot(0,0,s*.35)));J['skirt_'+n]=mx(hp+hr@V(s*.105*W,.02,.01),hr@rot(ps.get('skx',.0),0,0)@rot(0,-s*ps.get('sk',.30),0))
        sh=c+cr@V(s*(.215*W+.012),.005,.225);h=V(*ps['hd_'+n]);el,h=ik(sh,h,.27,.27,V(*ps.get('el_'+n,(s*.8,.8,-.2))));J['pad_'+n]=mx(sh,cr@rot(0,-s*ps.get('pu_'+n,.10),0));
        out=V(*ps.get('out_'+n,cr@V(s,0,0)))
        def fo(a,b):Z=nrm3(a-b);X=s*out;X=nrm3(X-Z*(X@Z));return np.column_stack([X,np.cross(Z,X),Z])
        J['ua_'+n]=mx(sh,fo(sh,el));J['fa_'+n]=mx(el,fo(el,h));HR=fo(el,h)@ps.get('wr_'+n,rot());J['hd_'+n]=mx(h,HR)
        J['wing_'+n]=mx(c+cr@V(s*.055,.120,.235),cr@ps.get('wing_'+n,rot()));J['ring_'+n]=mx(c+cr@V(s*.50,.18,.40),cr@rot(.35,0,s*.35))
    if ps.get('fit'): # room for ribs, belly and hips
        for n_,k_,y_ in(('chest',(1.10,1.34,1.),-.004),('hatch',(1.10,1.10,1.),-.034),('waist',(1.62 if W<1.2 else 1.35,1.62,1.),.0),('hips',(1.22 if W<1.2 else 1.05,1.36,1.),.0)):J[n_]=J[n_]@mx((0,y_,0))@np.diag([*k_,1.])
    g=J['hd_r'][:3,3]+J['hd_r'][:3,:3]@V(0,0,-.092);d=nrm3(V(*ps.get('blade',(-.42,-.35,-.84))));f=V(*ps.get('bface',(0,-1,0)));Y=-f;Y=nrm3(Y+d*(-(Y@d)));Z=-d;J['weapon']=mx(g,np.column_stack([np.cross(Y,Z),Y,Z]))
    A=J['fa_l'];J['shield']=mx(A[:3,3]+A[:3,:3]@V(.115,0,-.12),ps['shield'] if 'shield' in ps else A[:3,:3]@rot(0,0,pi/2));B=J['fa_r'];J['gun']=mx(B[:3,3]+B[:3,:3]@V(0,-.0,-.16),B[:3,:3],1.) ;J['cannon']=mx(c+cr@V(-.20,.05,.46),cr@rot(-.05,0,0));J['halo']=mx(c+cr@V(0,.05,.80),cr@rot(.30,0,0));return J
STANDS=dict(hip=(.0,.02,.98),hr=rot(0,0,-.22),tr=rot(.03,0,-.12),cr=rot(.06,.0,-.02),head=rot(.06,0,-.12),ft_r=(-.30,.10,.103),kn_r=(-.50,-1,.0),fr_r=rot(0,0,-.55),ft_l=(.36,-.20,.103),kn_l=(.20,-1,0),fr_l=rot(0,0,.28),hd_r=(-.50,-.20,.98),el_r=(-1,.5,-.2),hd_l=(.52,-.06,.93),el_l=(1,.7,0),blade=(-.36,-.42,-.80),sk=.42,pu_l=.12,pu_r=.12)
PZ=dict(
 aegis={**STANDS,'shield':rot(-.10,-.13,.42),'hd_r':(-.54,-.30,1.04),'blade':(-.40,-.55,-.66)},
 shadow=dict(hip=(.02,.05,.86),hr=rot(.10,0,.30),tr=rot(.18,0,.22),cr=rot(.26,.04,.10),head=rot(.04,0,-.05),ft_r=(-.44,-.30,.103),kn_r=(-.65,-1,.2),fr_r=rot(0,0,-.50),ft_l=(.42,.34,.103),kn_l=(.85,-1,0),fr_l=rot(0,0,.75),hd_r=(-.60,-.28,.98),el_r=(-1,.6,-.1),hd_l=(.56,-.44,1.02),el_l=(1,.4,-.4),wr_l=rot(-.4),blade=(-.48,-.62,-.44),bface=(0,-1,.5),sk=.55,wing_l=rot(0,-.20,0),wing_r=rot(0,.20,0)),
 divine=dict(hip=(0,.0,1.16),hr=rot(.0,.04,.12),tr=rot(-.02,.03,.08),cr=rot(-.04,.0,.0),head=rot(.12,0,-.10),ft_r=(-.10,.02,.24),kn_r=(-.2,-1,0),fr_r=rot(.70,0,-.1),ft_l=(.16,.16,.36),kn_l=(.35,-1,.2),fr_l=rot(.85,0,.15),hd_r=(-.60,-.30,1.22),el_r=(-.9,.6,-.3),hd_l=(.66,-.18,1.42),el_l=(.7,.7,-.8),wr_l=rot(-.3),palm=0,blade=(-.50,-.42,-.70),sk=.30),
 titan=dict(hip=(0,.05,.93),hr=rot(0,0,.28),tr=rot(.05,0,.18),cr=rot(.08,0,.08),head=rot(.0,0,-.10),ft_r=(-.42,-.12,.103),kn_r=(-.5,-1,0),fr_r=rot(0,0,-.45),ft_l=(.44,.18,.103),kn_l=(.55,-1,0),fr_l=rot(0,0,.55),hd_r=(-.52,-.62,1.18),el_r=(-1,.3,-.9),hd_l=(.62,-.22,.98),el_l=(1,.6,0),shield=rot(-.05,-.06,.25),sk=.60,pu_l=.0,pu_r=.0),
 meteor=dict(hip=(.0,.05,.92),hr=rot(.18,0,-.35),tr=rot(.22,0,-.22),cr=rot(.25,-.03,-.05),head=rot(.0,0,-.05),ft_r=(-.20,.62,.16),kn_r=(-.45,-1,-.2),fr_r=rot(.55,0,-.30),ft_l=(.30,-.46,.103),kn_l=(.35,-1,.4),fr_l=rot(0,0,.12),hd_r=(-.66,.02,1.20),el_r=(-.9,.8,-.1),hd_l=(.44,-.58,1.24),el_l=(1,.2,-.5),blade=(-.82,.20,.34),bface=(0,-1,.2),sk=.35,wing_l=rot(0,.10,0),wing_r=rot(0,-.10,0)),
 nexus=dict(hip=(.0,.02,.975),hr=rot(0,0,-.15),tr=rot(.0,.0,-.05),cr=rot(-.02,0,.06),head=rot(.05,0,-.05),ft_r=(-.20,-.10,.103),kn_r=(-.35,-1,0),fr_r=rot(0,0,-.35),ft_l=(.26,.14,.103),kn_l=(.40,-1,0),fr_l=rot(0,0,.50),hd_r=(-.62,-.22,1.08),el_r=(-1,.6,-.1),hd_l=(.52,-.52,1.52),el_l=(.8,.3,-1),out_l=(1,.2,.3),wr_l=rot(-.5),blade=(-.66,-.44,-.50),sk=.35))
def flyp(k):return dict(hip=(0,.10,1.6),hr=rot(.95,0,.35),tr=rot(.85,-.08,.42),cr=rot(.72,-.16,.50),head=rot(.10,0,.45),ft_r=(.10,1.02,1.52),kn_r=(-.2,-.6,-1),fr_r=rot(1.9,0,.2),ft_l=(.46,.78,1.20),kn_l=(.4,-.6,-1),fr_l=rot(1.6,0,.3),hd_r=(-.62,-.66,1.72),el_r=(-1,.2,-.4),hd_l=(.60,.12,1.66),el_l=(1,.4,0),blade=(-.80,-.55,-.16),bface=(0,-.4,1),skx=-.5,sk=.25,shield=rot(.95,-.35,.6),wing_l=rot(-.45,-.15,0),wing_r=rot(-.45,.15,0))
def place(k,ps,S=2.1,openk=0.,line=.0055,hide=()):
    q=Q_[k];build(q)
    if openk:BON['chest']=[x for x in BON['chest'][1:]]
    if openk:
        h=BON.pop('hatch');BON['hatch_l']=[x for x in h if x[0][:,0].mean()>-.004];BON['hatch_r']=[x for x in h if x[0][:,0].mean()<=-.004]
    R=mats_(q);J=frames(ps,q);J['hatch_l']=J['hatch_r']=J['hatch'];IK=ink();MT.update(R);G=mx(s=S)
    for b,L in BON.items():
        if b in hide:continue
        A=J[b]
        if b.startswith('hatch') and openk:
            e=1 if b=='hatch_l' else -1;A=A@mx((e*.175*q.get('bulk',1.),-.03,0))@mx(R=rot(0,0,e*1.75*openk))@mx((-e*.175*q.get('bulk',1.),.03,0))
        A=CUR[-1]@G@A
        P,F,K,o=[],[],[],0
        for p,f,m in L:P.append(p);F+=[tuple(i+o for i in g_) for g_ in f];K+=m;o+=len(p)
        me=bpy.data.meshes.new(b);me.from_pydata(np.vstack(P).tolist(),[],F);names=list(dict.fromkeys(K));[me.materials.append(R[n]) for n in names];me.polygons.foreach_set('material_index',np.array([names.index(x) for x in K],np.int32));me.update();ob=bpy.data.objects.new(b,me);scene().collection.objects.link(ob);ob.matrix_world=M.Matrix(A.tolist())
        if line: # the drawn line: the same thing a little fatter, seen from inside
            keep=[i for i,x in enumerate(K) if x not in('glow','glow2','glow3','E')]
            if keep:
                V_=np.vstack(P);bm=bmesh.new();vs=[bm.verts.new(v) for v in V_]
                for i in keep:
                    try:bm.faces.new([vs[j] for j in F[i]])
                    except ValueError:pass
                bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS');bm.normal_update();bm.verts.index_update();sc_=np.cbrt(abs(np.linalg.det(A[:3,:3])))
                nv=[v.normal.copy()*(line/sc_*min(1.8,v.calc_shell_factor())) for v in bm.verts]
                for v,n_ in zip(bm.verts,nv):v.co+=n_
                me2=bpy.data.meshes.new('l');bm.to_mesh(me2);bm.free();me2.flip_normals();me2.materials.append(IK);o2=bpy.data.objects.new('l',me2);scene().collection.objects.link(o2);o2.matrix_world=ob.matrix_world;o2.visible_shadow=False;o2.visible_diffuse=False;o2.visible_glossy=False
    return J,q
def bake_(A,R,IK,line=.0055,name='b',keepglow=False):
    """what has been collected becomes things in the picture"""
    for b,L in BON.items():
        P,F,K,o=[],[],[],0
        for p,f,m in L:P.append(p);F+=[tuple(i+o for i in g_) for g_ in f];K+=m;o+=len(p)
        me=bpy.data.meshes.new(b);me.from_pydata(np.vstack(P).tolist(),[],F);names=list(dict.fromkeys(K));[me.materials.append(R[n]) for n in names];me.polygons.foreach_set('material_index',np.array([names.index(x) for x in K],np.int32));me.update();ob=bpy.data.objects.new(b,me);scene().collection.objects.link(ob);ob.matrix_world=M.Matrix(A.tolist())
        keep=[i for i,x in enumerate(K) if x not in('glow','glow2','glow3','E','wall')]
        if keep and line:
            bm=bmesh.new();vs=[bm.verts.new(v) for v in np.vstack(P)]
            for i in keep:
                try:bm.faces.new([vs[j] for j in F[i]])
                except ValueError:pass
            bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS');bm.normal_update();c=np.cbrt(abs(np.linalg.det(A[:3,:3])));nv=[v.normal.copy()*(line/c*min(1.8,v.calc_shell_factor())) for v in bm.verts]
            for v,n_ in zip(bm.verts,nv):v.co+=n_
            me2=bpy.data.meshes.new('l');bm.to_mesh(me2);bm.free();me2.flip_normals();me2.materials.append(IK);o2=bpy.data.objects.new('l',me2);scene().collection.objects.link(o2);o2.matrix_world=ob.matrix_world;o2.visible_shadow=False;o2.visible_diffuse=False;o2.visible_glossy=False
def aimed(p,to,s=1.,roll=0.):
    """a thing whose nose is -y looks at a place"""
    y=-nrm3(V(*to)-V(*p));x=nrm3(np.cross(y,V(0,0,1)));z=np.cross(x,y);return mx(p,np.column_stack([x,y,z])@rot(0,roll,0),s)
def nano(P0,P1,q,n,r,size=(.010,.030),bend=.5,tm=None):
    """grains of the machine on their way: six-cornered scales between two places"""
    L=[];L2=[]
    for i in range(n):
        t=r.random() if tm is None else (r.random()+1.6*tm)%1.;a=P0(r);b=P1(r);d=b-a;p=a+d*t+np.cross(d,V(0,0,1))*bend*np.sin(pi*t)*r.uniform(-.3,1)+r.normal(size=3)*.03;s=r.uniform(*size)*(1-.4*t);R=rot(*r.uniform(0,tau,3));k=np.arange(6)*tau/6;c=np.column_stack([np.cos(k)*s,np.sin(k)*s,0*k]);h=np.vstack([c+V(0,0,-s*.18),c+V(0,0,s*.18)])@R.T+p;F=[(0,1,2,3),(0,3,4,5),(6,9,8,7),(6,11,10,9)]+[(j,(j+1)%6,6+(j+1)%6,6+j) for j in range(6)];(L if r.random()<.62 else L2).append((h,np.array(F)))
    for l_,m in((L,MT['A']),(L2,MT['glow'])):l_ and bunch('nano',l_,m)
def arms_(k):
    """not worn: the sword in the hand, gun, wall and flying ones round the master"""
    q=Q_[k];cam_((.0,0,1.17),(-1.6,-8.2,1.05),21.6,1000,1250,40);world(k);R=mats_(q);MT.update(R);IK=ink();who=WHO_[k];j=json.loads(open('/home/claude/art/pilots/%s_st.bin'%who,'rb').readline());H=PE.B_(np.array(j['bones']['hd_r'])[:3])
    with on((0,0,0),rot(0,0,.12)):pilot(who,(0,0,0),glow=.10,st='_st')
    h=rot(0,0,.12)@H;d=nrm3(V(-.42,-.50,-.62));Y=V(0,1,0);Y=nrm3(Y-d*(Y@d));Z=-d
    def go(fn,A):BON.clear();fn();bake_(A,R,IK,.0045)
    if k=='titan':BON.clear();CB[:]=['w'];go(lambda:q0sword(1.12,.075),mx(h+d*.06,np.column_stack([np.cross(Y,Z),Y,Z]),.80))
    else:go(lambda:q0sword(*SWD[k]),mx(h+d*.06,np.column_stack([np.cross(Y,Z),Y,Z]),.78))
    go(lambda:gun_(k),mx((.42,.32,2.06 if k!='titan' else 2.16),rot(-.08,0,-1.22),.98));go(lambda:eshield(k),mx((.72,-.42,.74),rot(0,0,.10),.86))
    for i,(x,y,z) in enumerate(((-.74,.05,1.18),(-.86,.20,1.56),(.70,.10,1.50),(.90,.25,1.80))):go(lambda:drone_(k,i),aimed((x,y,z),(x*.35-.6,-4.,z*.6),.92,0.))
    r=np.random.default_rng(5);nano(lambda r:h+d*r.uniform(.1,.9),lambda r:V(-.2,.2,1.3)+r.normal(size=3)*.25,q,46,r,(.006,.014),.6);nano(lambda r:V(.72,-.3,1.2)+r.normal(size=3)*.2,lambda r:V(.1,.1,1.2)+r.normal(size=3)*.2,q,40,r,(.006,.014),.6)
    fin_('roba_'+k)
def q0sword(L=1.4,w=.07,guard='aegis'):sword(L=L,w=w,guard=guard)
SWD=dict(aegis=(1.35,.070),shadow=(1.40,.062,'shadow'),divine=(1.45,.054),meteor=(1.30,.060),nexus=(1.30,.056))
def morph_(k,t=None):
    """the machine closes round its master from the feet up"""
    q=Q_[k];S=1.34;cam_((.0,0,1.36),(-1.9,-9.4,1.0),22.,1000 if t is None else 720,1250 if t is None else 900,40 if t is None else 14);world(k);build(q);R=mats_(q);MT.update(R);IK=ink();ps={**STANDS,'hr':rot(0,0,.10),'tr':rot(0,0,.10),'cr':rot(0,0,.10),'head':rot(0,0,.10),'hip':(0,.03,.965),'ft_r':(-.17,.06,.103),'ft_l':(.18,.02,.103),'kn_r':(-.3,-1,0),'kn_l':(.3,-1,0),'hd_r':(-.40,-.06,.97),'hd_l':(.40,-.06,.97),'blade':(-.75,-.45,-.40)};J=frames(ps,q);al=dict(BON);r=np.random.default_rng(8)
    if t is None or t<.80:
      with on((0,.02,.02),rot(0,0,.10)):pilot(WHO_[k],(0,0,0),glow=.12,st='_st')
    for b,L in al.items():
        for i,(p,f,m) in enumerate(L):
            c=(J[b]@np.r_[p.mean(0),1])[:3];on_=np.clip((c[2]-.62)/1.05,0,1);
            if b in('hatch','head') or b.startswith('pad'):on_=max(on_,.62)
            if t is not None:
                fr=-.15+2.35*t;on_=np.clip((c[2]+(.25 if b in('hatch','head') else 0)+.10*r.random()-fr)/.62,0,1)
                if on_>=.999:continue
            elif i==0 and b in('chest','waist','hips','head') or b.startswith('hd_') and False:continue
            if t is None and b.startswith('ua') and i==0:continue
            out=nrm3((c-V(0,.05,c[2]-.02))*V(1,.8,1)+V(0,-.25 if c[1]<0 else .3,.12));A=mx(out*on_*(.10+.38*on_)*r.uniform(.6,1.25)+V(0,0,.16*on_*r.uniform(.2,1)),None)@mx(c)@mx(R=rot(*(r.normal(size=3)*.42*on_)))@mx(-c)@J[b];A=A if t is None else A@mx(p.mean(0))@mx(s=1-.75*on_**2)@mx(-p.mean(0));BON.clear();BON[b]=[(p,f,m)];bake_(mx(s=S)@A,R,IK,.0045)
    BON.clear();BON.update(al)
    nano(lambda r:V(r.normal()*1.2,r.uniform(-.2,.8),r.uniform(.2,2.9)),lambda r:V(r.normal()*.25,r.normal()*.2,r.uniform(.9,2.0)),q,420 if t is None else int(420*np.sin(pi*min(1,t*1.02+.01))**.6)+1,r,(.008,.030),.7,t)
    for i,(z,rd) in enumerate(((.05,1.05),(.9,.92),(1.75,.82))):a=np.linspace(0,tau,120);tubes('hr',np.column_stack([rd*np.cos(a),rd*np.sin(a),0*a+z]),.006,MT['glow'],6)
    fin_('robm_'+k if t is None else 'mov/%s_%s'%(k,('%.4f'%t)))
FS=1.10 # worn: a tenth bigger than the man, every joint over his own
def worn(who,k):
    """the pose of the machine taken from the joints of the one who wears it"""
    j=json.loads(open('/home/claude/art/pilots/%s_cl.bin'%who,'rb').readline());b={n:PE.B_(np.array(v[:3])) for n,v in j['bones'].items()};up=V(0,0,LIFT);g=lambda n:(b[n]+up)/FS;q=Q_[k]
    return dict(hip=g('pelvis')+V(0,0,-.020),head=rot(),ft_r=V(*(g('ft_r')[:2]),.103),ft_l=V(*(g('ft_l')[:2]),.103),kn_r=(-.18,-1,0),kn_l=(.18,-1,0),fr_r=rot(0,0,-.24),fr_l=rot(0,0,.24),hd_r=g('hd_r')*V(1.12,1,1),hd_l=g('hd_l')*V(1.12,1,1),el_r=(-.7,.8,-.1),el_l=(.7,.8,-.1),blade=(-.50,-.55,-.62),sk=.34,hs=(1.52,1.68,1.50),hz=-.085,fit=1)
LIFT=.115
def ntris():return sum(sum(len(f)-2 for f in L[1]) for b in BON.values() for L in b)
# ---------------------------------------------------------------- places
def ground_(col,lit):
    m=mat('fl',srgb(col),rough=.10,spec=.9,bump=(1.2,.04,.02));mesh('floor',[(-60,-20,0),(60,-20,0),(60,60,0),(-60,60,0)],[[0,1,2,3]],m,False);ln=toon('ln',lit,line=0,rk=0)
    for x in range(-14,15):mesh('j',[(x*1.7-.012,-20,.003),(x*1.7+.012,-20,.003),(x*1.7+.012,30,.003),(x*1.7-.012,30,.003)],[[0,1,2,3]],mat('jn',srgb('#04060c'),rough=.6),False)
    for y in range(-7,18):mesh('j',[(-30,y*1.9-.012,.003),(30,y*1.9-.012,.003),(30,y*1.9+.012,.003),(-30,y*1.9+.012,.003)],[[0,1,2,3]],mat('jn',srgb('#04060c'),rough=.6),False)
def towers(near,far,seed,lit,gap=5.):
    """a city of tall towers in the haze"""
    r=np.random.default_rng(seed);G=[]
    for layer,(y0,h0,t) in enumerate(((66,30,.0),(46,21,.45),(32,13,.85))):
        c=srgb(far)*(1-t)+srgb(near)*t;m=glowmat('tw',c,1.);m2=glowmat('tw2',c*.80+.04*srgb(near),1.);lm=glowmat('tl',srgb(lit)*.5+c*.6,1.3)
        for k in range(30):
            x=r.uniform(-1,1)*y0*.62
            if abs(x)<gap*(y0/32) and layer==2:continue
            h=h0*r.uniform(.45,1.);w=r.uniform(.8,2.4)*(y0/45)**.5
            for j in range(r.integers(2,5)):
                f=.72**j;z0=h*(1-.62**j);z1=h*(1-.62**(j+1));bm=box((x,y0+j*.02,(z0+z1)/2),(w*f,w*f,z1-z0),m if j%2==0 else m2,0,(.86,.86))
                box((x,y0-w*f*.56,z1-.12*h/10),(w*f*1.02,.05,.09),lm,0)
            box((x,y0,h*(1-.62**4)),(w*.06,w*.06,h*.22),m2,0,(.1,.1))
def world(k):
    T=dict(aegis=('#0c1c5c','#3c6cd8','#b8d4ff','#24408c','#6c94e0','#101a34','#80c8ff'),shadow=('#0a0820','#2c2460','#a05c88','#1c1638','#54407c','#0e0c18','#ff5060'),divine=('#241c5c','#7060c0','#f0d0e8','#4c3c88','#a890d8','#1a1834','#ffd890'),titan=('#2c3448','#687488','#d8d4d0','#343c48','#8c929c','#1a1e24','#a0ff60'),meteor=('#10286c','#4080dc','#e0ecff','#2c4c90','#84a8e4','#141c30','#ff8080'),nexus=('#0c1c60','#3c70d0','#c0dcff','#1c3880','#6088d0','#0e1830','#60d8ff'))[k]
    sky(*[srgb(c) for c in T[:3]],.85);towers(T[3],T[4],7+len(k),T[6]);ground_(T[5],T[6]);r=np.random.default_rng(3)
    for i,(y,z,h) in enumerate(((60,13,9),(56,3.5,5),(30,.5,2.2))):cloud(y,z,h,srgb(T[2]),40+i+len(k),w=y*.7,dens=.62,power=.72,scale=.55)
    if k=='shadow':orb((2.5,70,27),6.,srgb('#ff8c8c'),srgb('#a02c4c'),1.,A_.CAM,.9)
    s=bpy.data.lights.new('s','SUN');s.energy=3.2;s.angle=.02;o=bpy.data.objects.new('s',s);o.rotation_euler=(-M.Vector(LIGHT)).to_track_quat('-Z','Y').to_euler();scene().collection.objects.link(o)
CM=dict(shadow=((-.15,0,2.05),20.),divine=((0,0,2.55),22.),meteor=((-.25,0,2.05),21.),titan=((-.1,0,2.2),21.5))
SCALE=dict(aegis=2.15,shadow=2.2,divine=2.15,titan=2.2,meteor=2.05,nexus=2.12);WHO_=dict(aegis='kael',shadow='leon',divine='neera',titan='rio',meteor='rin',nexus='mira')
def cam_(at_,frm,fov,W,H,spp):
    fresh(int(spp*.42 if Q>=1 else spp*.5),int(W*Q),int(H*Q));A_.CAM=V(*frm);A2.CAM=V(*frm);CUR[:]=[np.eye(4)];camera(at_,frm,fov);s=scene();s.cycles.transparent_max_bounces=24;s.cycles.max_bounces=4;s.view_settings.view_transform='Standard';stuff('#808080','#404040','#40a0ff')
def fin_(n,**k):done(n,.26,.86,**{**dict(vig=.18,sat=1.12,curve=.18),**k})
def main_(k):
    cam_(CM.get(k,((.0,0,2.28),21.5))[0],(-3.6,-15.5,.85),CM.get(k,((0,0,2.28),21.5))[1],1000,1250,40);world(k);place(k,PZ[k],SCALE[k]);print(k,'tris',ntris())
    fin_('rob_'+k)
def head_(k):
    S=SCALE[k];c=V(0,-.05,1.62*S);cam_(c,c+V(-2.2,-4.2,.25),16. if k!='divine' else 18.,520,520,40);world(k);place(k,{**PZ[k],'hip':(0,0,.985)},S,hide=('weapon','shield','ring_l','ring_r'));fin_('robh_'+k)
def fly_(k):
    S=SCALE[k];cam_((0,.1,1.62*S),(-3.6,-11.,1.0*S),25. if k not in('meteor','aegis') else 28.,900,640,40);T=dict(aegis=0);w=world;world(k)
    for i,(y,z,h) in enumerate(((22,-1,4),(14,-1.5,2.6))):cloud(y,z,h,(.85,.92,1.),70+i,w=y*.8+4,dens=.75,power=.8,scale=.6)
    J,q=place(k,flyp(k),S)
    for n in('l','r'):
        a=J['ft_'+n][:3,3]*S;d=nrm3(J['ft_'+n][:3,:3]@V(0,.35,-1));b=J['wing_'+n][:3,3]*S;db=nrm3(J['chest'][:3,:3]@V(0,.55,-1))
        for p,d_,L in((a+d*.15,d,1.7),(b+db*.35,db,2.3)):beam_(p,p+d_*L,.10,q)
    fin_('robf_'+k)
def beam_(a,b,w,q):
    t=np.linspace(0,1,24);W=np.linspace(a,b,24)
    for k,al,c,p in((1.,.35,q['en'][1],2.2),(.45,.9,q['en'][2],3.5)):tubes('jet',W,w*k*np.interp(t,[0,.12,1],[.6,1,.02]),glowmat('j',srgb(c),p,alpha='al'),12,al=al*(1-t)**1.1)
def open_(k):
    S=SCALE[k];q=Q_[k];hp=PZ[k].get('hip',(0,0,.98));c=V(0,-.1,1.22*S);cam_(c,c+V(-1.9,-5.6,.55),27.,900,900,48);world(k);ps={**PZ[k],'hr':rot(0,0,0),'tr':rot(),'cr':rot(),'hip':(0,0,.985),'head':rot(-.18,0,0),'hs':.92,'hz':.16*0,'hd_r':(-.66,-.05,1.02),'hd_l':(.66,-.05,1.02),'pu_l':-.1,'pu_r':-.1};J,q=place(k,ps,S,1.,hide=('weapon','waist','gun','shield') )
    C=J['chest'][:3,3]*S;W=q.get('bulk',1.)
    with on(C+V(0,.10,0)):
        gm=MT['glow'];w=.41
        with on((0,.0,-.60)):
            for s in(-1,1):
                box((s*(w+.04),.02,.62),(.10,.62,1.10),'D',.03);box((s*(w-.02),.0,.62),(.03,.52,.90),'K',.01)
                for z in(.30,.48,.66,.84,1.02):box((s*(w-.04),-.02,z),(.012,.40,.012),gm,0)
                box((s*(w+.02),-.30,.62),(.030,.030,1.06),gm,0)
                pass
            box((0,.32,.70),(.86,.10,1.2),'D',.03);box((0,.02,.09),(.86,.66,.08),'D',.02);box((0,-.32,.10),(.74,.03,.03),gm,0);box((0,-.52,.0),(.56,.44,.05),'D',.02,r=rot(.35));box((0,-.71,-.08),(.54,.03,.02),gm,0)
            with on((0,.10,.12),None,.90):seat(.52);pilot(WHO_[k],(0,.0,.02),glow=.16)
        point((0,-.55,.50),7,(.85,.93,1.),.15)
    fin_('robo_'+k,curve=.05)
if __name__=='__main__':
    for x in sys.argv[2].split(','):
        k,w=(x.split(':')+['main'])[:2]
        if w[0]=='@':
            a,b,n=[int(z) for z in w[1:].split('-')]
            for i in range(a,n,b):morph_(k,i/(n-1));print('f',i,flush=True)
            continue
        dict(main=main_,head=head_,fly=fly_,open=open_,arms=arms_,morph=morph_)[w](k);print('done',x,flush=True)
