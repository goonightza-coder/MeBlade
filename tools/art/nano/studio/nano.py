"""Nano machines that fit the person: every plate is cut from the body itself. usage: nano.py <style> <quality> <form: full|parts|arms> [views]"""
from core import *
from post import grade
import core as K,os
S_=(('L',1),('R',-1))
wrap=lambda a:(a+np.pi)%tau-np.pi
rmin=np.minimum.reduce
# ------------------------------------------------------------ groups, so that a plate flies with its edges
GR={};CUR=['misc'];SUBN=[0]
import kit3
_mesh=kit3.mesh
def mesh(*a,**k):o=_mesh(*a,**k);o['sub']=SUBN[0];return o
kit3.mesh=mesh;K.mesh=mesh
_shell=K.shell
def shell(*a,**k):SUBN[0]+=1;return _shell(*a,**k)
class part:
    def __init__(s,n):s.n=n
    def __enter__(s):s.o=CUR[-1];CUR.append(s.n);s.b=set(bpy.data.objects)
    def __exit__(s,*a):
        GR.setdefault(s.n,[]).extend(o for o in bpy.data.objects if o not in s.b and not any(o in v for k,v in GR.items() if k!=s.n));CUR.pop()
# ------------------------------------------------------------ stuff
def coat(name,col,rough=.2,metal=.25,lines=0.,sc=1.,dirt=.55,flake=0.,cw=1.):
    """lacquer over metal, thin cuts in it, dark in the corners"""
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];c=srgb(col);g=n.new('ShaderNodeNewGeometry')
    def M_(op,a,q=0.):
        t=n.new('ShaderNodeMath');t.operation=op
        for i,v in enumerate((a,q)):
            if isinstance(v,(int,float)):t.inputs[i].default_value=v
            else:l.new(v,t.inputs[i])
        return t.outputs[0]
    def mix(f,a,q):
        t=n.new('ShaderNodeMix');t.data_type='RGBA'
        for i,v in((0,f),(6,a),(7,q)):
            if isinstance(v,(int,float)):t.inputs[i].default_value=v
            elif isinstance(v,(tuple,list,np.ndarray)):t.inputs[i].default_value=(*v,1)
            else:l.new(v,t.inputs[i])
        return t.outputs[2]
    ao=n.new('ShaderNodeAmbientOcclusion');ao.samples=4;ao.inputs['Distance'].default_value=.022;r=n.new('ShaderNodeMapRange');r.inputs[1].default_value=.25;r.inputs[2].default_value=.9;r.inputs[3].default_value=dirt;r.inputs[4].default_value=0;l.new(ao.outputs['AO'],r.inputs[0]);base=mix(r.outputs[0],tuple(c),tuple(c*.12+.002))
    if lines:
        sx=n.new('ShaderNodeSeparateXYZ');l.new(g.outputs['Position'],sx.inputs[0]);cb=n.new('ShaderNodeCombineXYZ');l.new(M_('ADD',M_('ABSOLUTE',sx.outputs[0]),M_('MULTIPLY',sx.outputs[1],.7)),cb.inputs[1]);l.new(sx.outputs[2],cb.inputs[0])
        br=n.new('ShaderNodeTexBrick');br.inputs['Scale'].default_value=1.;br.inputs['Brick Width'].default_value=.085/sc;br.inputs['Row Height'].default_value=.036/sc;br.inputs['Mortar Size'].default_value=.00055;br.inputs['Mortar Smooth'].default_value=.1;br.offset=.37;br.squash=1.5;br.squash_frequency=3;l.new(cb.outputs[0],br.inputs['Vector'])
        t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=8;t.inputs['Detail'].default_value=0;l.new(g.outputs['Position'],t.inputs['Vector']);q=M_('MULTIPLY',br.outputs['Fac'],M_('GREATER_THAN',t.outputs['Fac'],.46))
        base=mix(M_('MULTIPLY',q,lines),base,tuple(c*.15));bu=n.new('ShaderNodeBump');bu.invert=True;bu.inputs['Strength'].default_value=.5;bu.inputs['Distance'].default_value=.001;l.new(q,bu.inputs['Height']);l.new(bu.outputs[0],b.inputs['Normal'])
    l.new(base,b.inputs['Base Color']);b.inputs['Metallic'].default_value=metal;b.inputs['Roughness'].default_value=rough;b.inputs['Coat Weight'].default_value=cw;b.inputs['Coat Roughness'].default_value=.05;return m
def meshsuit(name,col,glow=None):
    """the soft suit beneath: small cells"""
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];g=n.new('ShaderNodeNewGeometry');v=n.new('ShaderNodeTexVoronoi');v.feature='DISTANCE_TO_EDGE';v.inputs['Scale'].default_value=95;v.inputs['Randomness'].default_value=.25;l.new(g.outputs['Position'],v.inputs['Vector']);r=n.new('ShaderNodeMapRange');r.inputs[1].default_value=.03;r.inputs[2].default_value=.16;l.new(v.outputs['Distance'],r.inputs[0]);bu=n.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.6;bu.inputs['Distance'].default_value=.0016;l.new(r.outputs[0],bu.inputs['Height']);l.new(bu.outputs[0],b.inputs['Normal']);c=srgb(col);b.inputs['Base Color'].default_value=(*c,1);b.inputs['Metallic'].default_value=.55;b.inputs['Roughness'].default_value=.36;b.inputs['Coat Weight'].default_value=.3;return m
def energy(name,col,power,alpha):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear();o=n.new('ShaderNodeOutputMaterial');e=n.new('ShaderNodeEmission');e.inputs[0].default_value=(*srgb(col),1);e.inputs[1].default_value=power;t=n.new('ShaderNodeBsdfTransparent');x=n.new('ShaderNodeMixShader');f=n.new('ShaderNodeLayerWeight');f.inputs[0].default_value=.35;a=n.new('ShaderNodeMath');a.operation='MULTIPLY_ADD';a.inputs[1].default_value=.6;a.inputs[2].default_value=alpha;a.use_clamp=True;l.new(f.outputs['Facing'],a.inputs[0]);l.new(a.outputs[0],x.inputs[0]);l.new(t.outputs[0],x.inputs[1]);l.new(e.outputs[0],x.inputs[2]);l.new(x.outputs[0],o.inputs[0]);return m
MT={}
def stuff(A,B,C,glow,dark='#15181f',suit='#1a1e28',silver='#c3cbd8',gp=6.):
    MT.clear();w=np.clip(srgb(glow)*.55+.45,0,1)
    MT.update(A=coat('A',A,.16,.12 if sum(srgb(A))>1.6 else .55,.8),B=coat('B',B,.36,.5,.7,1.3,cw=.35),C=coat('C',C,.2,.95),D=coat('D',dark,.34,.8,.8,1.8,.7),S=coat('S',silver,.18,1.,0,1,.6),K=mat('K',srgb('#05070b'),rough=.04,coat=1.,spec=.9),R=mat('R',srgb('#0d0f14'),rough=.5,metal=.3),
      G=glowmat('G',srgb(glow),gp),W=glowmat('W',w,gp*1.5),g=glowmat('g',srgb(glow),gp*.4),E=energy('E',glow,3.2,.16),E2=energy('E2',glow,2.2,.05),core=mat('core',srgb(glow)*.5,rough=.03,coat=1.,emit=srgb(glow),power=3.),suit=meshsuit('suit',suit))
# ------------------------------------------------------------ hard pieces
def rotm(a,b,g):return np.array(M.Euler((a,b,g)).to_matrix())
def basis(z,y=(0,-1,0)):
    """columns: side, front, along"""
    z=unit(z);y=np.asarray(y,float);y=unit(y-z*(y@z));return np.column_stack([np.cross(y,z),y,z])
def slab(out,th,mt,at=(0,0,0),R=None,bev=.003,edge=None,er=.0016,crown=0.):
    """a flat piece from an outline (x,z) with rounded edges; th deep along its y"""
    import bmesh;SUBN[0]+=1
    q=np.asarray(out,float);R=np.eye(3) if R is None else R;bm=bmesh.new();mk=lambda y:[bm.verts.new((np.asarray(at)+R@V3(x,y,z)).tolist()) for x,z in q];a=mk(th/2);b=mk(-th/2);bm.faces.new(a);bm.faces.new(b[::-1]);n=len(q)
    for i in range(n):bm.faces.new((a[i],b[i],b[(i+1)%n],a[(i+1)%n]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces);me=bpy.data.meshes.new('slab');bm.to_mesh(me);bm.free();o=bpy.data.objects.new('slab',me);o['sub']=SUBN[0];scene().collection.objects.link(o);me.materials.append(MT[mt] if isinstance(mt,str) else mt)
    if bev:x=o.modifiers.new('b','BEVEL');x.width=bev;x.segments=3;x.limit_method='ANGLE';x.angle_limit=.4;x.harden_normals=False
    me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool));me.set_sharp_from_angle(angle=math.radians(30))
    if edge:
        E=np.array([np.asarray(at)+R@V3(x,th/2,z) for x,z in np.vstack([q,q[:1]])]);tubes('ed',E,er,MT[edge],6)
    return o
def box(c,s,mt,R=None,bev=.003):x,y,z=np.asarray(s)/2;return slab([(-x,-z),(x,-z),(x,z),(-x,z)],2*y,mt,c,R,bev)
def lathe(prof,mt,at,z,n=48,y=(0.12,-1,.2)):
    SUBN[0]+=1
    q=np.asarray(prof,float);R=basis(z,y);a=np.linspace(0,tau,n+1);X=np.stack([np.outer(q[:,0],np.cos(a)),np.outer(q[:,0],np.sin(a)),np.repeat(q[:,1:2],n+1,1)],-1)@R.T+np.asarray(at);o=patch(X,MT[mt] if isinstance(mt,str) else mt);o.data.set_sharp_from_angle(angle=math.radians(35));return o
def cyl(a,b,r,mt,r1=None):
    a,b=np.asarray(a,float),np.asarray(b,float);L=np.linalg.norm(b-a);r1=r if r1 is None else r1;return lathe([(0,0),(r*.92,0),(r,L*.03),(r1,L*.97),(r1*.92,L),(0,L)],mt,a,b-a,32)
def tube(P,r,mt):return tubes('t',np.asarray(P,float),r,MT[mt] if isinstance(mt,str) else mt,8)
def edgeblade(root,d,face,L,W,mt='A',edge='G',core='B',th=.010,tip=.22,back_=.0,sweep=0.,bend=0.):
    """a hard fin: flat body with a bright edge, a second layer on it"""
    d=unit(d);face=unit(np.asarray(face,float)-d*(np.asarray(face,float)@d));R=np.column_stack([np.cross(face,d),face,d])
    if np.linalg.det(R)<0:R[:,0]*=-1
    o=[(-.35*W,0),(.35*W,0),(.62*W,.18*L),(.5*W,(1-tip)*L),(.0*W+sweep*L,L),(-.38*W,(1-tip*1.7)*L),(-.55*W,.24*L)];slab(o,th,mt,root,R,.0028)
    i=np.array(o)*[.52,.72]+[0,.10*L]
    if core:slab(i,th*.6,core,np.asarray(root)+face*th*.5,R,.002)
    if edge:
        P=np.array([np.asarray(root)+R@V3(x,th*.30,z) for x,z in(o[2],o[3],o[4])]);tube(P,th*.24,edge);P=np.array([np.asarray(root)+R@V3(x,th*.85,z) for x,z in((0,.16*L),(0,.62*L))]);tube(P,th*.18,edge)
def jet(at,d,r,flame=0.):
    lathe([(r*.5,-r*1.2),(r*.95,-r*.9),(r,-r*.3),(r*.86,0),(r*1.12,r*.7),(r*1.06,r*.78),(r*.78,.05*r),(r*.45,-r*.3),(0,-r*.35)],'D',at,d);lathe([(r*.72,-.1*r),(r*.4,-.24*r),(0,-.26*r)],'W',at,d);lathe([(r*1.0,-r*.62),(r*1.05,-r*.55),(r*1.0,-r*.48)],'S',at,d)
    if flame:lathe([(r*.62*(1-t)**.6,t*flame) for t in np.linspace(0,1,16)],'E',at,d);lathe([(r*.3*(1-t)**.6,t*flame*.6) for t in np.linspace(0,1,12)],'W',at,d)
# ------------------------------------------------------------ forms: things that are not the body but are cut the same way
class Form:pass
def form(c,fn,R=None,sub=6):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1);o=bpy.context.object;me=o.data;P=np.array([v.co for v in me.vertices]);T=np.array([p.vertices for p in me.polygons]);bpy.data.objects.remove(o,do_unlink=True)
    F=Form();L=fn(P);F.L=L;F.D=P;F.R=np.eye(3) if R is None else R;F.c=np.asarray(c,float);F.P=L@F.R.T+F.c;F.T=T;F.N=vnormals(F.P,T);F.W={};F.bvh=BVHTree.FromPolygons(F.P.tolist(),T.tolist());F.shells=[];return F
def cutc(a,b,c=.012):return (a+b-c)*.707
def quad(st0,st1,sa,c=.012):return rmin([st0,st1,sa,cutc(st0,sa,c),cutc(st1,sa,c)])
def plate(F,s,mt='A',off=.010,th=.006,smooth=5,line=None,lm='D',lr=.0011,rim=None,keel=None,top=None):
    """a panel, a cut line of light in it, a second layer on it (top=(inset, stuff))"""
    o=shell(F,s,MT[mt],off,th,smooth,trim=MT[rim] if rim else None,tr=.0016,line=line,lt=MT[lm],lr=lr,keel=keel,esm=2,rsm=(2,2))
    if top:shell(F,s-top[0],MT[top[1]],off+th*.9,top[2] if len(top)>2 else .004,smooth,keel=keel,esm=2)
    return o
# ------------------------------------------------------------ the pose
def axis_turn(arm,bone,ax,deg):K._turn(arm,bone,tuple(ax),math.radians(deg))
def bp(arm,n):return np.array(arm.matrix_world@arm.pose.bones[n].head)
def fist(arm,s,amt=1.,thumb=1.):
    f=unit(bp(arm,'J_Bip_%s_Middle1'%s)-bp(arm,'J_Bip_%s_Hand'%s));a=unit(bp(arm,'J_Bip_%s_Index1'%s)-bp(arm,'J_Bip_%s_Little1'%s));p=np.cross(f,a)*(1 if s=='L' else -1);ax=np.cross(f,p)
    for q in('Index','Middle','Ring','Little'):
        for i,d in((1,62),(2,88),(3,55)):axis_turn(arm,'J_Bip_%s_%s%d'%(s,q,i),ax,d*amt)
    g=np.cross(unit(bp(arm,'J_Bip_%s_Thumb2'%s)-bp(arm,'J_Bip_%s_Thumb1'%s)),unit(p*.7-a*.6))
    for i,d in((1,22),(2,28),(3,30)):axis_turn(arm,'J_Bip_%s_Thumb%d'%(s,i),unit(g),d*thumb)
def roll(arm,s,deg):
    """turn the lower arm round itself so that the thumb goes up"""
    d=unit(bp(arm,'J_Bip_%s_Hand'%s)-bp(arm,'J_Bip_%s_LowerArm'%s));sg=1 if np.cross(d,V3(0,-1,0))[2]>0 else -1
    axis_turn(arm,'J_Bip_%s_LowerArm'%s,d,sg*deg*.55);axis_turn(arm,'J_Bip_%s_Hand'%s,d,sg*deg*.45)
def pose_guard(arm):
    """sword up at his right, the other fist low"""
    for s,g in S_:axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*5.5);axis_turn(arm,'J_Bip_%s_Foot'%s,(0,1,0),g*5.5)
    axis_turn(arm,'J_Bip_L_UpperLeg',(1,0,0),-7);axis_turn(arm,'J_Bip_L_LowerLeg',(1,0,0),9);axis_turn(arm,'J_Bip_L_Foot',(1,0,0),-2)
    axis_turn(arm,'J_Bip_R_UpperArm',(0,1,0),-6);axis_turn(arm,'J_Bip_R_LowerArm',(0,1,0),46);axis_turn(arm,'J_Bip_R_LowerArm',(0,0,1),24);roll(arm,'R',80);axis_turn(arm,'J_Bip_R_Hand',(0,1,0),4)
    axis_turn(arm,'J_Bip_L_UpperArm',(0,1,0),10);axis_turn(arm,'J_Bip_L_LowerArm',(1,0,0),-22);axis_turn(arm,'J_Bip_L_LowerArm',(0,1,0),6)
    fist(arm,'R');fist(arm,'L',.85)
def pose_open(arm):
    """he calls the plates: arms away from the body"""
    for s,g in S_:axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*5);axis_turn(arm,'J_Bip_%s_Foot'%s,(0,1,0),g*5);axis_turn(arm,'J_Bip_%s_UpperArm'%s,(0,1,0),-g*10);axis_turn(arm,'J_Bip_%s_LowerArm'%s,(1,0,0),-16);fist(arm,s,.35,.3)
# ------------------------------------------------------------ the parts of a suit
def limb2(F,a,b,g):
    A,B=F.J[a],F.J[b];u=B-A;L=np.linalg.norm(u);u=u/L;d=F.P-A;h=d@u;q=d-h[:,None]*u;fr=V3(0,-1,0) if abs(u[1])<.8 else V3(0,0,1);fr=unit(fr-u*(fr@u));e=np.cross(u,fr);e=e*(1 if e[0]*g>0 else -1);return h/L,np.arctan2(q@e,q@fr),np.linalg.norm(q,axis=1),L
def pan(c,t0,t1,pc,hw,cut=.012,v0=0.,v1=0.):
    """a panel on a limb: from t0 to t1 along it, round pc by hw; v0, v1: how the ends slant away from its middle (m per m)"""
    t,phi,r,L,gate=c;dp=np.abs(wrap(phi-pc));return np.minimum(quad((t-t0)*L-v0*dp*r,(t1-t)*L-v1*dp*r,(hw-dp)*r,cut),gate)
def boots(F,st):
    k=st.get('footk',1.)
    for sd,g in S_:
        w_=w(F,'ft'+sd);q=F.P[(w_>.5)&(F.P[:,2]<.15)];y0,y1=q[:,1].min()-.040*k,q[:,1].max()+.018;an=F.J['J_Bip_%s_Foot'%sd];c0=lambda y:np.interp(y,[y0+.06,an[1]],[q[q[:,1]<y0+.09][:,0].mean(),an[0]])
        prof=[(0,.006,.010,.012),(.06,.022,.026,.022),(.20,.038,.050,.034),(.36,.045,.076,.046),(.52,.046,.106,.060),(.70,.043,.128,.070),(.88,.042,.128,.070),(1.,.030,.110,.060)] # along, half width, ridge, side height
        def rings(sel,lift=0.,wk=1.,zs=(.0,1.)):
            R=[]
            for f,hw,h,sh in sel:
                y=y0+(y1-y0)*f;x=c0(y);hw=hw*k*wk;h=h*(.75+.25*k);R.append([V3(x-hw*1.0,y,.020),V3(x-hw*1.02,y,.020+(sh-.020)*.98 if sh>.02 else .021),V3(x-hw*.55,y,h*.88+lift),V3(x,y,h+lift),V3(x+hw*.55,y,h*.88+lift),V3(x+hw*1.02,y,.020+(sh-.020)*.98 if sh>.02 else .021),V3(x+hw*1.0,y,.020)])
            return np.array(R)
        lerp=lambda f:(f,)+tuple(np.interp(f,[p[0] for p in prof],[p[i] for p in prof]) for i in(1,2,3));axis=V3(0,1,0);A0=V3(c0(y0+.1),y0,.03)
        with part('foot'+sd):
            hard(rings([prof[0],prof[1],prof[2],lerp(.31)]),st.get('toe','B'),.006,.003,A0,axis,'S');hard(rings([lerp(.335),lerp(.46),lerp(.60)]),'A',.007,.003,A0,axis);hard(rings([lerp(.625),lerp(.80)]),'D',.004,.002,A0,axis);hard(rings([lerp(.82),prof[6],prof[7]]),'A',.007,.003,A0,axis,'S')
            P=[];n=len(prof)
            for f,hw,h,sh in prof:y=y0+(y1-y0)*f;x=c0(y);hw=hw*k*1.10+.004;P.append([V3(x-hw,y,.022),V3(x-hw*.9,y,.0),V3(x+hw*.9,y,.0),V3(x+hw,y,.022)])
            P=np.array(P);hard(P,'D',.003,.0015,A0+V3(0,0,.05),axis)
            for m in(-1,1):tube([V3(c0(y0+(y1-y0)*f)+m*(np.interp(f,[p[0] for p in prof],[p[1] for p in prof])*k*1.03+.008),y0+(y1-y0)*f,.034) for f in np.linspace(.36,.78,8)],.0020,'G')
            z=np.interp(.46,[p[0] for p in prof],[p[2] for p in prof]);y=y0+(y1-y0)*.45;slab([(-.013,.030),(.013,.030),(.018,-.004),(0,-.034),(-.018,-.004)],.010,'B',V3(c0(y),y-.004,z+.004),basis((0,.78,.62),(0,-.62,.78)),.002,'S',.0011)
            slab([(-.030,-.030),(.030,-.030),(.034,.030),(.0,.052),(-.034,.030)],.012,'A',V3(c0(an[1])*1.,an[1]-.052,.118),basis((0,.30,1),(0,-1,.30)),.003,'S',.0012)
            for m in(-1,1):lathe([(0,0),(.022,0),(.026,.005),(.022,.010),(.013,.011),(.012,.007),(0,.007)],'S',an+V3(m*.040,.004,-.006),(m,0,0));lathe([(0,.008),(.011,.008)],'G',an+V3(m*.040,.004,-.006),(m,0,0))
def hands(F,st):
    for sd,g in S_:
        J=lambda n:F.J['J_Bip_%s_%s'%(sd,n)];f=unit(J('Middle1')-J('Hand'));a=unit(J('Index1')-J('Little1'));bk=-np.cross(f,a)*g;bk=unit(bk)
        with part('hand'+sd):
            c=(J('Hand')*.42+J('Middle1')*.58)+bk*.017;R=np.column_stack([a,bk,f]);R=R if np.linalg.det(R)>0 else np.column_stack([-a,bk,f])
            slab([(-.024,-.034),(.024,-.034),(.036,.016),(.026,.032),(-.026,.032),(-.036,.016)],.010,'A',c,R,.003);slab([(-.013,-.020),(.013,-.020),(.018,.010),(0,.022),(-.018,.010)],.007,'B',c+bk*.006,R,.002);tube([c+bk*.0105-f*.012,c+bk*.0105+f*.012],.0016,'G')
            for q in('Index','Middle','Ring','Little'):
                P=[J(q+str(i)) for i in(1,2,3)];P.append(P[2]+unit(P[2]-P[1])*.019)
                for i in range(3):
                    d=P[i+1]-P[i];n_=unit(d);b=bk if i==0 else unit(np.cross(a,n_)*(1 if np.cross(a,n_)@(P[i]-(P[0]+P[3])/2+bk*.002)>0 else -1));b=unit(b-n_*(b@n_));R=np.column_stack([np.cross(b,n_),b,n_]);L=np.linalg.norm(d);slab([(-.0062,.12*L),(.0062,.12*L),(.0072,.7*L),(.0045,.98*L),(-.0045,.98*L),(-.0072,.7*L)],.007,'S' if i==0 else 'A',P[i]+b*.0075,R,.0018)
def arms_(F,st):
    k=st.get('bulk',0.)
    for sd,g in S_:
        t,p,r,L=limb2(F,'J_Bip_%s_UpperArm'%sd,'J_Bip_%s_LowerArm'%sd,g);c=(t,p,r,L,(w(F,'ua'+sd,'la'+sd)-.6)*.1)
        with part('uarm'+sd):
            V=Tube(F,'J_Bip_%s_UpperArm'%sd,'J_Bip_%s_LowerArm'%sd,g,('ua'+sd,'la'+sd))
            V.plate([(.44,.004),(.62,.010),(.84,.004,[-.08,.05,-.08])],[.55,1.45,2.35],'A',.010+k,.006,[0,.006,0]);V.plate([(.48,.0),(.66,.004),(.84,0)],[-1.9,-1.1,-.3,.42],'D',.007+k,.005)
        el=F.J['J_Bip_%s_LowerArm'%sd]
        with part('elb'+sd):
            u=unit(F.J['J_Bip_%s_Hand'%sd]-el);ax=unit(np.cross(u,unit(el-F.J['J_Bip_%s_UpperArm'%sd])+V3(0,.02,.01)));ax=unit(ax) if np.linalg.norm(ax)>.1 else V3(1,0,0)
            for q in(-1,1):lathe([(0,0),(.021,0),(.024,.004),(.021,.009),(.012,.010),(.011,.007),(0,.007)],'S',el+ax*q*.030,ax*q);lathe([(0,.0076),(.0095,.0076)],'G',el+ax*q*.030,ax*q)
        t,p,r,L=limb2(F,'J_Bip_%s_LowerArm'%sd,'J_Bip_%s_Hand'%sd,g);c=(t,p,r,L,(w(F,'la'+sd,'ua'+sd)-.6)*.1);top=st.get('armtop','B')
        Q=Tube(F,'J_Bip_%s_LowerArm'%sd,'J_Bip_%s_Hand'%sd,g,('la'+sd,'ua'+sd));bk=st.get('armk',1.);o=1.45
        with part('farm'+sd):
            Q.plate([(-.02,.004,[.16,-.02,.16]),(.18,.016*bk),(.45,.018*bk),(.88,.008*bk,[-.08,.05,-.08])],[o-.80,o,o+.80],'A',.012+k,.007,[0,.012,0],rim='S')
            Q.plate([(.16,.018*bk,[.10,-.04,.10]),(.42,.019*bk),(.70,.013*bk,[-.08,.06,-.08])],[o-.42,o,o+.42],top,.023+k,.005,[-.001,.007,-.001]);tube([Q.at(t,o,.043+k+.018*bk-.006*max(0,t-.4)) for t in np.linspace(.20,.62,8)],.0020,'G')
            for m in(1,-1):Q.plate([(.14,.002),(.40,.010*bk),(.82,.002)],[o+m*.92,o+m*1.45,o+m*2.0],'B' if m>0 else 'D',.010+k,.006,[0,.004,0])
        with part('cuff'+sd):
            a_=(np.abs(p)*0);s=rmin([(t-.90)*L,(1.03-t)*L,(w(F,'la'+sd,'ha'+sd)-.6)*.1]);plate(F,s,'S',.012+k*.6,.005,3)
def shoulders(F,st):
    k=st.get('sh',1.)
    for sd,g in S_:
        j=F.J['J_Bip_%s_UpperArm'%sd];c=j+V3(g*(.012+.004*k),.002,.002);T=rotm(0,g*st.get('shtilt',.22),0)
        def grid(rows,cols=(-1,-.52,0,.52,1),droop=.034,pin=.020):return np.array([[c+T@(V3(g*(x-pin*abs(q)**2),q*d,z-droop*abs(q)**1.6)*k) for q in cols] for x,z,d in rows])
        with part('sho'+sd):
            hard(grid([(.040,-.030,.056),(.070,-.045,.060),(.082,-.085,.056),(.070,-.125,.030)]),'D',.006,.002,c-V3(g*.05,0,.03),V3(0,0,0.))
            hard(grid([(-.040,.062,.050),(.022,.090,.068),(.082,.074,.076),(.106,.010,.070),(.098,-.050,.046)]),'A',.008,.003,c-V3(g*.03,0,.02),V3(0,0,0.),'S')
            hard(grid([(.040,.094,.030),(.086,.082,.044),(.112,.016,.040),(.107,-.030,.018)],(-1,0,1),.012,.006),st.get('shop','B'),.006,.002,c-V3(g*.03,0,.02),V3(0,0,0.))
            q=lambda x,z:c+T@(V3(g*x,0,z)*k);R=np.column_stack([V3(0,1,0),T@unit(V3(g*1,0,.28)),T@unit(V3(g*-.28,0,1))]);slab(np.array([(-.012,.020),(0,.030),(.012,.020),(.012,-.016),(0,-.032),(-.012,-.016)])*k,.010,'core',q(.112,.040),R,.002,'S',.0014)
            for m in(-1,1):tube([c+T@(V3(g*(.060),m*.074,.052)*k),c+T@(V3(g*.090,m*.070,.006)*k),c+T@(V3(g*.086,m*.052,-.040)*k)],.0018,'G')
            if st.get('shofin'):st['shofin'](F,g,c,k,T)
def torso(F,st):
    X,Y,Z=F.P.T;hz,nz=F.hz,F.neck[2];fem=st['fem'];aX=np.abs(X);yc=F.neck[1]+.004;fr=(yc-Y);k=st.get('bulk',0.)
    arm=np.minimum(np.linalg.norm(F.P-F.J['J_Bip_L_UpperArm'],axis=1),np.linalg.norm(F.P-F.J['J_Bip_R_UpperArm'],axis=1))-(.052 if fem else .062);gt=(w(F,'torso','neck')+w(F,'uaL','uaR')*.5-.45)*.08;H=nz-hz
    zp=nz-(.215 if fem else .190)
    pk=(lambda P,S:(.012+k)*ss(0,.035,S)+(.030*np.exp(-((P[:,2]-(nz-.155))/.06)**2)*np.exp(-(P[:,0]/.07)**2)*ss(0,-.03,P[:,1]-yc+.04))) if fem else (lambda P,S:(.020+k)*ss(0,.04,S))
    ax=V3(0,F.neck[1]+.012,0);bvh=F.bvh;tq=(w(F,'torso')>.6)&(aX<.05);zs=np.linspace(hz-.05,nz,24);ys=np.array([(lambda q:(q.min()+q.max())/2 if len(q)>4 else ax[1])(Y[tq&(np.abs(Z-z_)<.02)]) for z_ in zs])
    def tor(phi,z,off):
        d=V3(math.sin(phi),-math.cos(phi),0);a0=V3(0,np.interp(z,zs,ys),z);h=bvh.ray_cast(M.Vector(a0.tolist()),M.Vector(d.tolist()));r=(h[3] if h[0] is not None else .13);r=min(r,(.128 if fem else .150));return a0+d*(r+off)
    def tp(rows,cols,mt,g,th=.007,bev=.0024,colk=None,rim=None,line=None):
        """rows (z, add, [height of every column]); cols: angles from the front"""
        ck=colk or [0]*len(cols);X=np.array([[tor(g*q,r_[0]+(r_[2][j] if len(r_)>2 else 0),r_[1]+ck[j]) for j,q in enumerate(cols)] for r_ in rows]);hard(X,mt,th,bev,ax,V3(0,0,1.),rim);return X
    e=st.get('chestk',1.);zt=zp+.006
    with part('clav'):
        rr=np.hypot(X,Y-F.neck[1])
        plate(F,rmin([rr-.074,Z-(nz-.075),(.150 if fem else .185)-rr,(w(F,'torso','neck','uaL','uaR')-.6)*.1,aX-.02]),'B',.008,.005,4,rim='S')
    with part('chest'):
        for g in(-1,1):
            tp([(nz-.046,.012,[-.030,-.004,.0,-.006]),(nz-.092,.026*e+k,[-.012,0,0,0]),(nz-.150,(.030 if fem else .040)*e+k),(zt,.014+k,[-.026,-.006,.016,.040])],[.10,.46,.86,1.24],'A',g,.008,.003,[.006,.006,.0,-.010],'S')
            tp([(nz-.084,.036*e+k,[-.010,0,.004]),(nz-.112,.043*e+k),(nz-.146,(.041 if fem else .050)*e+k,[0,0,.012])],[.42,.72,1.02],st.get('pec','B'),g,.005,.002)
            tube([tor(g*q,nz-.150+.010*(q-.4),(.043 if fem else .051)*e+k+.004) for q in np.linspace(.36,1.06,10)],.0022,'G')
    with part('collar'):
        r=np.hypot(X,Y-F.neck[1]);plate(F,rmin([Z-(nz-.045),(nz+.020)-Z,(.082-r)]),'D',.007,.005,3)
        for g in(-1,1):
            u=np.linspace(0,1,26)[:,None];v=np.linspace(0,1,8)[None];an=.42+(np.pi-.42)*u;rr=.066+.030*v+.006*np.sin(np.pi*u);zz=nz-.034+(.030+.040*np.sin(np.pi*u*.8+.35))*v
            P=np.stack([g*np.sin(an)*rr*1.06,F.neck[1]-np.cos(an)*rr,zz*np.ones_like(an)],-1);patch(P,MT['B'],.006,flip=g<0,bevel=.001);rope(P[:,-1],.0022,MT['S'],0);rope(P[0],.0018,MT['S'],0);rope(P[:,-1]+V3(0,0,-.010)+0*P[:,-1],.0011,MT['G'],0)
    with part('core'):
        z=nz-.112;p=tor(0,z,(.058 if fem else .060)*st.get('chestk',1.)+k);R=np.eye(3);K0=1.22
        slab(K0*np.array([(-.088,.062),(-.030,.034),(0,.044),(.030,.034),(.088,.062),(.034,-.012),(0,-.066),(-.034,-.012)]),.016,'C',p+V3(0,.006,0),R,.004)
        slab(K0*np.array([(-.036,.026),(0,.030),(.036,.026),(.020,-.018),(0,-.046),(-.020,-.018)]),.014,'D',p+V3(0,-.002,0),R,.003);slab(K0*np.array([(-.022,.018),(0,.021),(.022,.018),(.012,-.012),(0,-.030),(-.012,-.012)]),.010,'core',p+V3(0,-.007,0),R,.003,'S',.0014)
    z0=hz+.078;z1=zp-.004;h=(z1-z0)/3
    with part('belly'):
        for i in range(3):
            for g in(-1,1):tp([(z0+h*(i+1)-.007,.014+k,[-.012,0,.006]),(z0+h*(i+.5),.021+k,[-.012,0,.006]),(z0+h*i,.014+k,[-.012,0,.006])],[.04,.30,.56+.03*i],('B','D','B')[i],g,.006,.0022)
        tube([tor(0,zz,.024+k) for zz in np.linspace(z0+.004,z1-.016,10)],.0024,'G')
    with part('ribs'):
        for g in(-1,1):
            tp([(zp-.006,.012+k,[-.010,.020,.044,.030]),(zp-.070,.018+k,[-.004,.006,.010,0]),(hz+.150,.014+k),(hz+.092,.010+k,[.012,-.006,-.012,0])],[.68,1.05,1.50,2.05],'A',g,.007,.0026,[0,.004,.004,0])
            tp([(zp-.050,(.036 if fem else .028)+k,[-.004,.006]),(hz+.135,(.032 if fem else .024)+k,[.010,-.002])],[.86,1.20],'B',g,.005,.002);tube([tor(g*1.34,zz,.030+k) for zz in np.linspace(hz+.125,zp-.045,8)],.0018,'G')
    with part('back'):
        for g in(-1,1):tp([(nz-.052,.010,[-.012,0,0]),(nz-.120,.020+k),(nz-.200,.018+k,[.030,.0,-.012]),(hz+.110,.010+k,[.030,0,0])],[1.85,2.40,2.98],'A',g,.007,.0026,None,'S')
        plate(F,rmin([Z-(hz+.08),(nz-.06)-Z,.014-aX,-fr]),'D',.012,.007,4)
    with part('pelvis'):
        gp=(w(F,'torso','ulL','ulR')-.6)*.1
        plate(F,rmin([Z-(hz+.028-.10*aX),(hz+.072-.10*aX)-Z,gp]),'D',.013,.006,4,rim='S')
        plate(F,rmin([Z-(hz-.080+1.15*aX),(hz+.030)-Z,fr+.01,(.075-aX),gp]),'A',.016,.007,5,line=.010,keel=lambda P,S:.012*ss(0,.03,S));q=front(F,0,hz+.045,.004)
        if q is not None:slab([(-.026,.016),(.026,.016),(.018,-.014),(0,-.030),(-.018,-.014)],.012,'C',q,None,.003);slab([(-.012,.008),(.012,.008),(.008,-.008),(0,-.016),(-.008,-.008)],.010,'core',q+V3(0,-.005,0),None,.002)
        plate(F,rmin([Z-(hz-.085+.6*aX),(hz+.026)-Z,-fr-.01,.11-aX,gp]),'A',.012,.006,5)
    for g,sd in((1,'L'),(-1,'R')):
        with part('hip'+sd):
            rx,ry,yy=hips_(F);R0=basis((g*-.10,0,1),(g,-.10,.05));at=V3(g*(rx+.034),yy-.004,hz+.030)
            slab([(-.050,.026),(.050,.026),(.064,-.050),(.036,-.125),(0,-.155),(-.036,-.125),(-.064,-.050)],.012,'A',at,R0,.004,'S',.0014);slab([(-.030,.010),(.030,.010),(.040,-.046),(.018,-.098),(0,-.114),(-.018,-.098),(-.040,-.046)],.009,'B',at+V3(g*.008,0,0),R0,.003);tube([at+R0@V3(0,.013,-.02),at+R0@V3(0,.013,-.085)],.0026,'G')
            R1=basis((g*-.06,.10,1),(g*.42,-1,.05));at=V3(g*.090,yy-ry-.030,hz+.022);slab([(-.040,.020),(.040,.020),(.046,-.040),(.018,-.098),(-.022,-.098),(-.046,-.040)],.011,'A',at,R1,.004,'S',.0014);slab([(-.022,.006),(.024,.006),(.028,-.036),(.010,-.074),(-.012,-.074),(-.028,-.036)],.008,'B',at+V3(g*.003,-.008,0),R1,.0025)
def hips_(F):
    k=(np.abs(F.P[:,2]-F.hz)<.025)&((w(F,'torso','ulL','ulR'))>.6);P=F.P[k];return np.abs(P[:,0]).max(),(P[:,1].max()-P[:,1].min())/2,(P[:,1].max()+P[:,1].min())/2
def facet(X,mt,th=.006,bev=.0022,glow=None):
    """crisp plate from a small grid of corner points (rows x columns); it gets its thickness outwards"""
    n,m=X.shape[:2];i=np.arange(n*m).reshape(n,m);T=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4);P=X.reshape(-1,3);return P,T
class Tube:
    """a limb measured: how far the skin lies from the bone at (t, phi)"""
    def __init__(s,F,a,b,g,names):
        s.F=F;s.A,s.B=F.J[a],F.J[b];u=s.B-s.A;s.L=np.linalg.norm(u);s.u=u/s.L;t,p,r,L=limb2(F,a,b,g);k=w(F,*names)>.5;s.t,s.p,s.r=t[k],p[k],r[k];fr=V3(0,-1,0) if abs(s.u[1])<.8 else V3(0,0,1);s.fr=unit(fr-s.u*(fr@s.u));e=np.cross(s.u,s.fr);s.e=e*(1 if e[0]*g>0 else -1)
    def skin(s,t,phi):
        for q in(1,2,4,8):
            k=(np.abs(s.t-np.clip(t,.03,.97))<.05*q)&(np.abs(wrap(s.p-phi))<.40*q)
            if k.sum()>3:return np.percentile(s.r[k],92)
        return .05
    def at(s,t,phi,add):
        r=s.skin(t,phi)+add;return s.A+s.u*(t*s.L)+(math.cos(phi)*s.fr+math.sin(phi)*s.e)*r
    def plate(s,rows,cols,mt,off=.010,th=.007,colk=None,bev=.0024,line=None,rim=None):
        """rows: (t, add); cols: angles; colk: more height at a column. line: glowing middle (inset 0..1)"""
        ck=colk or [0]*len(cols);X=np.array([[s.at(t+(dt[j] if dt else 0),q,off+ad+ck[j]) for j,q in enumerate(cols)] for t,ad,*dt_ in rows for dt in [dt_[0] if dt_ else None]]);hard(X,mt,th,bev,s.A,s.u,rim);return X
def hard(X,mt,th,bev,A,u,rim=None):
    SUBN[0]+=1
    n,m=X.shape[:2];i=np.arange(n*m).reshape(n,m);T=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4);P=X.reshape(-1,3);c=P[T].mean(1);nr=np.cross(P[T[:,2]]-P[T[:,0]],P[T[:,3]]-P[T[:,1]]);d=c-A;d=d-(d@u)[:,None]*u
    if (nr*d).sum()<0:T=T[:,::-1]
    o=mesh('hard',P,T,MT[mt],True);q=o.modifiers.new('s','SOLIDIFY');q.thickness=th;q.offset=1;q.use_even_offset=True;q.thickness_clamp=1.;q=o.modifiers.new('b','BEVEL');q.width=bev;q.segments=3;q.limit_method='ANGLE';q.angle_limit=math.radians(14);o.data.set_sharp_from_angle(angle=math.radians(60));w_=o.modifiers.new('w','WEIGHTED_NORMAL');w_.keep_sharp=True
    if rim:
        N=vnormals(P,np.concatenate([T[:,[0,1,2]],T[:,[0,2,3]]]));Y=(P+N*th).reshape(n,m,3)
        for E in(Y[0],Y[-1],Y[:,0],Y[:,-1]):tube(E,.0013,rim)
    return o
def legs(F,st):
    k=st.get('bulk',0.);b=st.get('legk',1.)
    for sd,g in S_:
        U=Tube(F,'J_Bip_%s_UpperLeg'%sd,'J_Bip_%s_LowerLeg'%sd,g,('ul'+sd,'ll'+sd));H=Tube(F,'J_Bip_%s_LowerLeg'%sd,'J_Bip_%s_Foot'%sd,g,('ll'+sd,'ul'+sd))
        with part('thi'+sd):
            U.plate([(.20,-.002,[.06,0,-.05,0]),(.32,.010*b),(.58,.010*b),(.84,.0,[-.05,0,.05,0])],[-.62,-.10,.42,.80],'A',.012+k,.008,[0,.010,.010,0],line=1,rim='S')
            U.plate([(.36,.012*b,[.02,-.02,.02]),(.60,.012*b),(.72,.006,[-.05,0,-.03])],[-.18,.14,.44],'B',.024+k,.006,[.0,.006,.0]);
            q=[U.at(t,.14,.037+k+.012*b) for t in np.linspace(.42,.62,8)];tube(q,.0022,'G')
            U.plate([(.12,.0,[.04,0,-.02]),(.34,.012*b),(.62,.008*b),(.82,-.002,[-.10,-.02,.0])],[.90,1.45,2.10],'B',.012+k,.007,[0,.006,0]);q=[U.at(t,1.45,.029+k+.010*b) for t in np.linspace(.30,.60,8)];tube(q,.0018,'G')
            U.plate([(.34,.0),(.60,.004),(.86,0)],[2.2,2.7,3.3,3.9],'D',.009+k,.005);U.plate([(.38,-.004),(.60,.0),(.80,0)],[-.72,-1.2,-1.8],'D',.008+k,.005)
        kn=F.J['J_Bip_%s_LowerLeg'%sd]
        with part('kne'+sd):
            yk=F.P[(np.linalg.norm(F.P-kn,axis=1)<.075)&(np.abs(F.P[:,2]-kn[2])<.02),1].min();at=V3(kn[0]+g*.004,yk-.026,kn[2]+.014);R=basis((0,-.10,1),(g*.10,-1,.05))
            slab([(-.020,.074),(0,.088),(.020,.074),(.046,.020),(.036,-.036),(0,-.070),(-.036,-.036),(-.046,.020)],.026,'A',at,R,.007,'S',.0014);slab([(-.012,.040),(.012,.040),(.026,.010),(.018,-.022),(0,-.042),(-.018,-.022),(-.026,.010)],.018,st.get('knee','C'),at+V3(0,-.010,0),R,.004);slab([(-.007,.020),(.007,.020),(.012,.004),(0,-.024),(-.012,.004)],.012,'core',at+V3(0,-.017,0),R,.002)
            for q in(-1,1):
                lathe([(0,0),(.032,0),(.037,.006),(.032,.013),(.019,.014),(.018,.009),(0,.009)],'S',kn+V3(q*.046,.006,0),(q,0,0));lathe([(0,.010),(.016,.010)],'G',kn+V3(q*.046,.006,0),(q,0,0))
        with part('shi'+sd):
            pr=[(.05,-.004),(.20,.012*b),(.42,.022*b),(.70,.020*b),(.93,.028*b)]
            H.plate([(pr[0][0],pr[0][1],[.05,-.03,.05]),pr[1],pr[2],pr[3],(pr[4][0],pr[4][1],[-.03,.05,-.03])],[-.62,0,.62],'A',.012+k,.008,[0,.020,0],rim='S')
            H.plate([(.26,.014*b,[.05,-.03,.05]),(.46,.022*b),(.66,.021*b,[-.06,.05,-.06])],[-.30,0,.30],'B',.024+k,.006,[-.001,.010,-.001]);q=[H.at(t,0,.050+k+.020*b) for t in np.linspace(.32,.62,10)];tube(q,.0024,'G')
            for m in(1,-1):
                H.plate([(.10,.0,[0,.04,.06]),(.26,.014*b),(.50,.020*b),(.78,.012*b,[.03,0,-.03])],[m*.72,m*1.15,m*1.62],'B' if m>0 else 'D',.012+k,.007,[0,.008,0])
            H.plate([(.06,.0,[.05,0,0,.05]),(.22,.022*b),(.40,.022*b),(.62,.006,[-.08,.04,.04,-.08])],[1.74,2.60,3.68,4.54],st.get('calf','A'),.012+k,.008,[0,.010,.010,0],rim='S')
            for z in(.80,.90):H.plate([(z,.004),(z+.05,.004)],[1.7,2.4,3.14,3.88,4.58],'S',.008+k,.005)
            m_=H.at(.30,1.5,.034+k+.012*b);edgeblade(m_+V3(0,.012,0),V3(g*.34,.42,1.),V3(g,-.35,0),.17*b,.034,'A','G','B',.009);jet(H.at(.62,3.14,.030+k),V3(0,.45,-1),.019,st.get('flame',.12))
def helmet(F,st):
    c=F.headP+V3(0,-.012,.146)-V3(0,0,0);k=.94 if st['fem'] else .98;c[2]+=.0
    def f(P):
        x,y,z=P.T;q=P.copy();ly=np.where(y<0,.104,.108);lz=np.where(z>0,.116,.118);dn=np.clip(-z,0,1);wd=.080*(1-.42*dn**1.6);q[:,0]=np.sign(x)*np.abs(x)**.96*wd;q[:,1]=y*ly;q[:,2]=z*lz
        fr=np.clip(-y,0,1);q[:,1]+=np.where(y>0,-.040*dn**1.3*y,0);q[:,1]-=.010*fr*np.exp(-((z+.55)/.30)**2)*np.exp(-(x/.35)**2);q[:,1]+=.008*fr*np.exp(-((z-.02)/.20)**2);return q*k
    O=form(c,f);X,Y,Z=O.L.T/k;az=np.arctan2(X,-Y);aa=np.abs(az);R_=.088;h=st.get('helm','v')
    lo={'v':-.022+.030*aa,'slit':-.004+.034*aa,'mono':-.016+.004*aa,'t':-.018+.022*aa}[h];hi={'v':.020+.016*aa,'slit':.016+.034*aa,'mono':.016+.004*aa,'t':.026+.010*aa}[h];we={'v':1.05,'slit':1.25,'mono':1.35,'t':1.0}[h]
    with part('visor'):
        plate(O,rmin([Z-(lo-.006),(hi+.006)-Z,(we+.05-aa)*R_]),'K',.0005,.003,1)
        if h=='mono':s=rmin([Z-(lo+.010),(hi-.010)-Z,(we-.10-aa)*R_])
        elif h=='slit':s=rmin([Z-(lo+.0035),(hi-.0035)-Z,(we-.22-aa)*R_,(aa-.12)*R_])
        else:s=rmin([Z-(lo+.010+.006*aa),(hi-.009-.004*(1-aa))-Z,(we-.18-aa)*R_,(aa-.14)*R_])
        plate(O,s,'W',.0036,.0015,1)
    with part('mask'):
        s=rmin([(lo-.007)-Z,Z+.082,(.50-.0*aa)*R_-aa*R_-.25*(-.02-Z)*0]);plate(O,np.minimum(s,cutc((lo-.007)-Z,.50*R_-aa*R_,.010)),'S',.004,.006,2)
        for i in range(3):
            for g in(-1,1):tube(np.array([front_f(O,g*(.012+.003*i),c[2]-(.046+.010*i)*k),front_f(O,g*(.030-.002*i),c[2]-(.040+.010*i)*k)])+V3(0,-.010,0),.0017,'R')
        plate(O,rmin([(-.086)-Z,(.42-aa)*R_]),st.get('chin','C'),.004,.009,2)
    with part('cheek'):
        for g in(-1,1):plate(O,rmin([(lo-.007)-Z,Z+.098-.02*aa,(az*g-.55)*R_,(1.62-az*g)*R_]),'A',.004,.008,2,line=.010,rim='S')
    with part('skull'):
        s=rmin([rmin([np.maximum(Z-(hi+.007),(aa-(we+.09))*R_),Z+.060-.0*aa,np.maximum((aa-1.68)*R_,Z-(hi+.007))]),aa*0+1,np.maximum(np.abs(X)-.016,(aa-2.6)*0-1)]);plate(O,s,'A',.004,.008,3,line=.012,rim='S')
        plate(O,rmin([Z-(hi+.022),.0135-np.abs(X)]),st.get('stripe','B'),.006,.009,2);plate(O,rmin([-.066-Z,(aa-1.7)*R_,Z+.115]),'D',.002,.006,2)
    with part('ears'):
        for g in(-1,1):
            e=c+V3(g*.078,.012,.0)*k;lathe([(0,0),(.028,0),(.032,.006),(.029,.014),(.018,.016),(.016,.011),(0,.011)],'B',e,(g,0,0));lathe([(0,.012),(.0145,.012)],'G',e,(g,0,0));lathe([(.0285,.014),(.031,.011)],'S',e,(g,0,0))
    with part('crest'):st['crest'](F,c,k,O)
    F.hc=c
    with part('neck'):
        for i in range(4):torus(F.neck+V3(0,.004-.004*i,-.004+.017*i),(0,.08,1),.056-.0015*i,.0062,MT['D'],1.)
def front_f(O,x,z):
    h=O.bvh.ray_cast(M.Vector((x,-1,z)),M.Vector((0,1,0)));return np.array(h[0]) if h[0] is not None else V3(x,-.1,z)
# ------------------------------------------------------------ what each one has on his back and head
def crest_v(F,c,k,O):
    p=front_f(O,0,c[2]+.052*k)+V3(0,-.008,0);slab([(-.016,.004),(0,.016),(.016,.004),(.008,-.014),(0,-.024),(-.008,-.014)],.014,'C',p,None,.003);slab([(-.007,.004),(0,.008),(.007,.004),(0,-.012)],.012,'core',p+V3(0,-.005,0),None,.0015)
    for g in(-1,1):edgeblade(p+V3(g*.012,.004,.004),V3(g*.62,.16,1.),V3(0,-1,.2),.135,.017,'C',None,None,.007,.5);edgeblade(p+V3(g*.014,.006,-.002),V3(g*1.,.25,.62),V3(0,-1,.2),.085,.013,'S',None,None,.006,.5);edgeblade(c+V3(g*.086,.02,.02)*k,V3(g*.22,.55,1.),V3(g,-.2,0),.115,.024,'A','G','B',.007)
def back_y(F):nz=F.neck[2];return F.P[(np.abs(F.P[:,2]-(nz-.13))<.03)&(np.abs(F.P[:,0])<.08),1].max()
WG=[0]
def pack(F,w_=.075,h=.20):
    y=back_y(F)+.045;nz=F.neck[2];c=V3(0,y,nz-.14);R=basis((0,0,1),(0,1,0));slab([(-w_,h*.42),(-w_*.5,h*.55),(w_*.5,h*.55),(w_,h*.42),(w_*.9,-h*.30),(w_*.4,-h*.55),(-w_*.4,-h*.55),(-w_*.9,-h*.30)],.055,'D',c,R,.008);slab([(-w_*.6,h*.32),(w_*.6,h*.32),(w_*.5,-h*.2),(0,-h*.42),(-w_*.5,-h*.2)],.02,'A',c+V3(0,.032,0),R,.005,'S')
    for g in(-1,1):jet(c+V3(g*w_*.55,.015,-h*.50),V3(g*.15,.35,-1),.024,.22)
    return c
def wings_blade(F):
    c=pack(F)
    for g in(-1,1):
        h=c+V3(g*.085,.02,.055);lathe([(0,-.022),(.030,-.022),(.034,-.018),(.034,.018),(.030,.022),(0,.022)],'S',h,(0,1,0));lathe([(0,.0),(.018,.0)],'G',h+V3(0,-.0235,0),(0,-1,0))
        for i,(a,L,W_) in enumerate(((58,.66,.080),(34,.74,.076),(10,.66,.070),(-16,.56,.062),(-44,.50,.056),(-66,.46,.050))):
            a=math.radians(a);d=V3(g*math.cos(a),.16+.03*i,math.sin(a));edgeblade(h+d*.05+V3(0,.012*i-.02,0),d,V3(0,-1,.0),L,W_,'A' if i%2==0 else 'B','G','B' if i%2==0 else 'A',.011,.30,sweep=0)
def crest_cat(F,c,k,O):
    p=front_f(O,0,c[2]+.050*k)+V3(0,-.006,0);slab([(-.009,.010),(0,.026),(.009,.010),(0,-.026)],.012,'core',p,None,.002,'S')
    for g in(-1,1):
        for i,(a,L) in enumerate(((.55,.21),(.95,.17),(1.5,.13))):edgeblade(c+V3(g*(.060+.010*i),-.030+.034*i,.075-.030*i)*k,V3(g*(.30+.22*i),1.0,1.15-.42*i),V3(g,-.3,.3),L,.026-.003*i,'A' if i%2==0 else 'C','G',None,.008,.5)
def crest_crown(F,c,k,O):
    p=front_f(O,0,c[2]+.050*k)+V3(0,-.008,0);slab([(-.014,.010),(0,.024),(.014,.010),(0,-.026)],.014,'C',p,None,.003);slab([(-.007,.006),(0,.014),(.007,.006),(0,-.014)],.012,'core',p+V3(0,-.005,0),None,.0015)
    edgeblade(p+V3(0,.004,.012),V3(0,.30,1),V3(0,-1,.3),.16,.018,'C',None,None,.008,.5)
    for g in(-1,1):
        for i in range(4):
            q=.34+.42*i;edgeblade(c+V3(g*math.sin(q)*.082,-math.cos(q)*.106,.050+.010*i)*k,V3(g*math.sin(q)*.55,.10-.1*math.cos(q)+.10*i,1),V3(g*math.sin(q),-math.cos(q),.1),.125-.012*i,.017,'C' if i%2 else 'A',None,None,.007,.5)
    torus(c+V3(0,.02,.235),(0,.22,1),.125,.0060,MT['C'],k=96);torus(c+V3(0,.02,.235),(0,.22,1),.137,.0028,MT['W'],k=96);torus(c+V3(0,.02,.235),(0,.22,1),.112,.0018,MT['G'],k=96)
def crest_heavy(F,c,k,O):
    p=front_f(O,0,c[2]+.055*k);slab([(-.030,-.018),(.030,-.018),(.022,.020),(-.022,.020)],.022,'A',p+V3(0,-.004,0),None,.004,'S')
    for x in(-.012,.012):lathe([(0,.0),(.007,.0),(.008,.003)],'W',p+V3(x,-.016,.002),(0,-1,0))
    for g in(-1,1):box(c+V3(g*.094,.004,-.006)*k,(.026,.074,.090),'A',None,.006);box(c+V3(g*.108,.004,-.006)*k,(.008,.040,.050),'G',None,.003);cyl(c+V3(g*.096,.030,.04)*k,c+V3(g*.100,.045,.19)*k,.0035,'S')
def crest_race(F,c,k,O):
    edgeblade(c+V3(0,-.070,.085)*k,V3(0,1,.62),V3(1,0,0),.27,.034,'A','G','B',.010,.4)
    for g in(-1,1):edgeblade(c+V3(g*.072,-.010,.040)*k,V3(g*.25,1,.50),V3(g,0,.2),.22,.030,'A','G','B',.008,.4);edgeblade(c+V3(g*.080,.0,-.004)*k,V3(g*.30,1,.12),V3(g,0,.1),.16,.022,'C',None,None,.007,.4)
def crest_ring(F,c,k,O):
    p=front_f(O,0,c[2]+.050*k)+V3(0,-.006,0);lathe([(0,0),(.012,0),(.015,.004),(.012,.008),(0,.008)],'S',p,(0,-1,.35));lathe([(0,.009),(.009,.009)],'W',p,(0,-1,.35))
    for g in(-1,1):
        edgeblade(c+V3(g*.084,.012,.02)*k,V3(g*.20,.35,1),V3(g,-.2,0),.24,.016,'A','G',None,.007,.5);edgeblade(c+V3(g*.088,.030,.01)*k,V3(g*.42,.62,.8),V3(g,-.2,0),.15,.020,'B','G',None,.007,.5);torus(c+V3(g*.096,.012,0)*k,(g,0,0),.044,.0022,MT['W'])
def wings_scythe(F):
    c=pack(F)
    for g in(-1,1):
        h=c+V3(g*.07,.02,.05)
        for i,(P,W_) in enumerate((([(.0,0,0),(.24,.16,.34),(.50,.24,.40),(.86,.26,.08)],.085),([(0,0,-.02),(.28,.14,.16),(.52,.20,.10),(.74,.22,-.26)],.075),([(0,0,-.05),(.22,.12,-.02),(.38,.17,-.20),(.52,.18,-.56)],.066),([(0,0,-.08),(.13,.10,-.16),(.22,.15,-.40),(.30,.16,-.80)],.056))):
            W=spl(np.array(P)*[g,1,1]+h,26);T=unit(np.gradient(W,axis=0));fc=V3(0,-1,.0);sd=unit(np.cross(T,fc));t=np.linspace(0,1,26);wd=W_*np.interp(t,[0,.12,.45,.8,1],[.35,.8,1.,.55,.02]);tooth=1+.30*((t*5)%1)*(t>.15);lo=W-sd*g*0
            down=np.where((sd[:,2]<0)[:,None],sd,-sd);X=np.stack([W-down*(wd*.32)[:,None],W+V3(0,-.012,0)*(1-t)[:,None],W+down*(wd*tooth)[:,None]],1);hard(X,'A' if i%2==0 else 'B',.007,.002,W.mean(0)+V3(0,1,0),V3(0,0,0.));tube(X[:,2],.0030,'G');tube(W[:-3]+V3(0,-.024,0),np.linspace(.0036,.0010,23),'W' if i%2==0 else 'G')
        for q in(.35,.6):lathe([(0,0),(.018,0),(.022,.006),(.016,.012),(0,.012)],'S',h+V3(g*q*.1,-.02,0),(0,-1,0))
def wings_light(F):
    c=pack(F)
    for g in(-1,1):
        for i in range(8):
            a=math.radians(80-i*21);L=(.74,.84,.86,.80,.70,.60,.52,.46)[i];d=V3(g*math.cos(a),.18,math.sin(a));r=c+V3(g*.06,.03,.03)
            edgeblade(r+d*.03,d,V3(0,-1,0),.21,.040,'A' if i%2==0 else 'C',None,'B',.012,.35)
            R=basis(d,(0,-1,0));W_=.062;q=[(-.25*W_,.18),(.25*W_,.18),(W_*.95,.45*L),(W_*.55,.80*L),(0,L),(-W_*.6,.76*L),(-W_*.9,.40*L)];slab(q,.004,'E',r+V3(0,.004*i,0),R,0);tube([r+V3(0,.004*i,0)+R@V3(x,0,z) for x,z in q[1:]+q[:2]],.0022,'G');tube([r+V3(0,.004*i-.004,0)+R@V3(0,0,z) for z in np.linspace(.2,.86*L,6)],np.linspace(.0034,.0008,6),'W')
def cannons(F):
    c=pack(F,.105,.26);nz=F.neck[2]
    for g in(-1,1):
        b=c+V3(g*.155,-.02,.175);cyl(c+V3(g*.08,.0,.06),b,.022,'D');lathe([(0,-.040),(.040,-.040),(.046,-.034),(.046,.034),(.040,.040),(0,.040)],'S',b,(1,0,0))
        d=unit(V3(g*.05,-1,.10));m=b+V3(g*.055,-.02,.055);R=np.column_stack([V3(1,0,0),unit(np.cross(d,V3(1,0,0)))*1.,d]);slab([(-.050,-.16),(.050,-.16),(.056,.02),(.044,.15),(-.044,.15),(-.056,.02)],.105,'A',m,R,.010,'S');slab([(-.030,-.10),(.030,-.10),(.034,.02),(.024,.10),(-.024,.10),(-.034,.02)],.118,'B',m,R,.006)
        cyl(m+d*.14,m+d*.40,.030,'D');lathe([(.026,0),(.044,.004),(.048,.03),(.048,.07),(.040,.085),(.026,.085)],'S',m+d*.36,d);lathe([(0,0),(.027,0)],'W',m+d*.415,d)
        for i in range(3):lathe([(.030,-.006),(.038,0),(.030,.006)],'G',m+d*(.19+.05*i),d)
        for i in range(2):
            for q in(-1,1):lathe([(0,0),(.017,0),(.020,.006),(.017,.014),(.012,.014),(.012,.004)],'S',c+V3(g*(.13),.03,-.02-.05*i)+V3(g*.02*q,0,0),(g*.3,-.2,.0) if False else (g,0,0))
def jets(F):
    c=pack(F,.08,.20)
    for g in(-1,1):
        h=c+V3(g*.10,.03,.02);d=unit(V3(g*.20,.55,-1.));lathe([(.0,-.12),(.030,-.115),(.050,-.06),(.056,.02),(.050,.10),(.044,.12)],'A',h,d);lathe([(.0565,-.004),(.060,0),(.060,.012),(.0565,.016)],'S',h+d*.01,d);jet(h+d*.15,d,.044,.42)
        for i,(v,L,W_) in enumerate(((V3(g*1.,.36,.52),.78,.115),(V3(g*1.,.40,.16),.62,.090),(V3(g*.9,.42,-.22),.46,.070))):
            v=unit(v);R=basis(v,(0,-1,.12));o=np.array([(-.40*W_,0),(.40*W_,0),(.62*W_,.30*L),(.30*W_,.82*L),(-.55*W_,L),(-.62*W_,.60*L)])*[g,1];r=h+V3(g*.03,.012*i,.02-.03*i);slab(o,.014,'A' if i%2==0 else 'B',r,R,.004,'S',.0013);slab(o*[.55,.70]+[0,.07*L],.010,'B' if i%2==0 else 'A',r+V3(0,-.008,0),R,.003);tube([r+R@V3(x,.007,z) for x,z in(o[2],o[3],o[4])],.0036,'G')
def rings(F):
    c=pack(F)
    for g in(-1,1):
        m=c+V3(g*.36,.10,.20);n=unit(V3(g*-.22,-1,.0));a=unit(np.cross((0,0,1),n));b=np.cross(n,a);cyl(c+V3(g*.06,.02,.05),m-V3(g*.20,0,.10),.012,'D')
        for r0,r1,mm,lo in((.205,.236,'A',0.),(.176,.190,'B',.12)):
            for i in range(6):
                t=np.linspace(i*tau/6+.05+lo,(i+1)*tau/6-.05+lo,9);X=np.stack([m+(np.cos(t)[:,None]*a+np.sin(t)[:,None]*b)*r for r in(r0,r1)],1);hard(X,mm,.010,.0025,m-n*1.+0*n,V3(0,0,0.))
        torus(m-n*.004,n,.198,.0042,MT['W'],k=96);torus(m,n,.250,.0016,MT['G'],k=96);torus(m,n,.150,.0014,MT['G'],k=96)
        for i in range(6):
            q=i*tau/6+.52;d=math.cos(q)*a+math.sin(q)*b;edgeblade(m+d*.245,d,n,.15 if i%2 else .22,.034,'B' if i%2 else 'A','G',None,.009,.4)
        for i in range(3):
            q=c+V3(g*(.40+.16*i),.02,-.22-.17*i);drone(q,V3(g*.25,-.2,1.),V3(0,-1,.15),1.0)
def hold_sword(F):
    with part('sword'):c,a,f,p=grip(F,'R');sword(c,a,V3(0,-1,0))
def hold_claw(F):
    with part('sword'):c,a,f,p=grip(F,'R');sword(c,a,V3(0,-1,0),.92)
    with part('claw'):
        J=lambda n:F.J['J_Bip_L_%s'%n];u=unit(J('Hand')-J('LowerArm'));o=unit(V3(1,-.2,.1)-u*(V3(1,-.2,.1)@u));sd=np.cross(u,o)
        for i in(-1,0,1):
            r=J('LowerArm')+(J('Hand')-J('LowerArm'))*.72+o*.050+sd*i*.022;P=spl([r,r+u*.16+o*.030,r+u*.34+o*.006],20);T=unit(np.gradient(P,axis=0));wd=.017*np.interp(np.linspace(0,1,20),[0,.3,1],[.8,1,.02]);X=np.stack([P-o*wd[:,None],P+sd*.004,P+o*wd[:,None]],1);hard(X,'C',.004,.001,P.mean(0)-sd,V3(0,0,0.));tube(X[:,2],.0024,'W')
def hold_heavy(F):
    with part('sword'):c,a,f,p=grip(F,'R');gun(c-V3(0,0,-.085),V3(-.42,-1,.10),(0,0,1),1.15)
    with part('shield'):J=lambda n:F.J['J_Bip_L_%s'%n];m=J('Middle1');shield(m+V3(.050,-.120,-.02),V3(.30,-1,.05),(0.06,0,1),.86)
def hold_shield(F):
    hold_sword(F)
    with part('shield'):J=lambda n:F.J['J_Bip_L_%s'%n];m=(J('Hand')+J('LowerArm'))/2;shield(m+V3(.125,-.075,-.02),V3(.62,-1,.05),(0.05,0,1),.72)
def hold_lance(F):
    with part('sword'):
        c,a,f,p=grip(F,'R');d=unit(a);R=basis(d);at=lambda x,z,y=0.:c+R@V3(x,y,z);cyl(at(0,-.62),at(0,.52),.0115,'D')
        for z in(-.5,-.3,-.12,.12,.30):lathe([(.012,-.012),(.017,-.006),(.017,.006),(.012,.012)],'S',at(0,z),d)
        edgeblade(at(0,-.60),-d,V3(0,-1,0),.18,.030,'C','G',None,.010,.5);slab([(-.026,.44),(.026,.44),(.050,.52),(.030,.62),(-.030,.62),(-.050,.52)],.034,'A',c,R,.005,'S');slab([(-.012,.50),(.012,.50),(.014,.54),(0,.60),(-.014,.54)],.040,'core',c,R,.002)
        for g in(-1,1):slab([(g*.040,.50),(g*.110,.60),(g*.095,.76),(g*.055,.62)],.014,'C',c,R,.003)
        slab([(-.034,.60),(.034,.60),(.044,.70),(.030,.90),(0,1.06),(-.030,.90),(-.044,.70)],.006,'E',c,R,0);slab([(-.014,.58),(.014,.58),(.012,.84),(0,.92),(-.012,.84)],.012,'A',c,R,.003);tube([at(x,z) for x,z in((-.040,.63),(-.046,.70),(-.031,.90),(0,1.07),(.031,.90),(.046,.70),(.040,.63))],.0032,'W')
def hold_twin(F):
    hold_sword(F)
def pose_heavy(arm):
    for s,g in S_:axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*8);axis_turn(arm,'J_Bip_%s_Foot'%s,(0,1,0),g*8)
    axis_turn(arm,'J_Bip_R_UpperArm',(0,1,0),-14);axis_turn(arm,'J_Bip_R_LowerArm',(1,0,0),-62);axis_turn(arm,'J_Bip_R_LowerArm',(0,0,1),-14);roll(arm,'R',70)
    axis_turn(arm,'J_Bip_L_UpperArm',(0,1,0),4);axis_turn(arm,'J_Bip_L_LowerArm',(1,0,0),-48);fist(arm,'R');fist(arm,'L',.85)
def pose_claw(arm):
    pose_guard(arm);fist(arm,'L',-.45,0);axis_turn(arm,'J_Bip_L_UpperArm',(0,1,0),-26);axis_turn(arm,'J_Bip_L_LowerArm',(0,1,0),-58);axis_turn(arm,'J_Bip_L_LowerArm',(1,0,0),-14);roll(arm,'L',60)
def pose_call(arm):
    pose_guard(arm);fist(arm,'L',-.62,-.3);axis_turn(arm,'J_Bip_L_UpperArm',(0,1,0),-22);axis_turn(arm,'J_Bip_L_LowerArm',(0,1,0),-30);axis_turn(arm,'J_Bip_L_LowerArm',(0,0,1),-20);roll(arm,'L',95)
def pose_float(arm):
    pose_guard(arm);fist(arm,'L',-.5,-.2);axis_turn(arm,'J_Bip_L_UpperArm',(0,1,0),-14);axis_turn(arm,'J_Bip_L_LowerArm',(0,1,0),-12)
    for s,g in S_:axis_turn(arm,'J_Bip_%s_Foot'%s,(1,0,0),34);axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),g*4)
    axis_turn(arm,'J_Bip_R_UpperLeg',(1,0,0),-16);axis_turn(arm,'J_Bip_R_LowerLeg',(1,0,0),30)
STY={
 'aegis':dict(no='1',nm='Aegis Blade',th='นักรบแห่งแสง · ปีกใบมีด ดาบแสง',col=('#f4f6fb','#16337f','#e8a93a','#3fc8ff'),fem=False,bulk=.004,fov=27.5,at=(-.08,0,1.10),helm='v',crest=crest_v,back=wings_blade,sky=('#050b20','#173a86','#060a16'),rim=((.45,.75,1),(.3,.55,1))),
 'shadow':dict(no='2',nm='Shadow Fang',th='เงามัจจุราช · ปีกเคียว กรงเล็บแสง',col=('#1d1f27','#6f0d18','#c01526','#ff2a3a'),fem=True,sh=.86,chestk=1.,fov=27.5,at=(-.02,0,1.06),helm='slit',crest=crest_cat,back=wings_scythe,hold=hold_claw,chin='A',sky=('#0a0410','#3a0f3c','#08040c'),rim=((1,.18,.25),(.7,.25,1)),pose=pose_claw,mt=dict(silver='#7d8494',suit='#17141c')),
 'divine':dict(no='3',nm='Divine Crest',th='เทพผู้พิทักษ์ · ปีกแสง 16 แฉก มงกุฎวงแหวน',col=('#fbf8f4','#b9a4ee','#f0b440','#ffc648'),fem=True,sh=.86,fov=28.5,at=(-.02,0,1.12),helm='v',crest=crest_crown,back=wings_light,hold=hold_sword,pose=pose_float,low=.13,sky=('#120a26','#4a349a','#0c0818'),rim=((1,.8,.45),(.75,.6,1)),mt=dict(silver='#e8dcc4',dark='#2a2438',suit='#2c2440')),
 'titan':dict(no='4',nm='Titan Breaker',th='ยักษ์ทำลายล้าง · ปืนใหญ่คู่ เกราะหนาที่สุด',col=('#5b6672','#2c4426','#a9b4c0','#8dff2e'),fem=False,bulk=.016,sh=1.38,shtilt=.10,chestk=1.45,legk=1.8,armk=1.9,footk=1.28,fov=26.,at=(-.02,0,1.04),helm='mono',crest=crest_heavy,back=cannons,hold=hold_heavy,pose=pose_heavy,chin='S',knee='B',sky=('#080c0a','#2c4030','#070a08'),rim=((.6,1,.35),(.7,.9,.8))),
 'meteor':dict(no='5',nm='Meteor Rider',th='นักรบสายฟ้า · ไอพ่นคู่ หอกแสง ไวที่สุด',col=('#d3141f','#f1f3f7','#f0b03a','#ff8a3a'),fem=False,bulk=.003,sh=.95,fov=27.5,at=(-.08,0,1.10),helm='slit',crest=crest_race,back=jets,hold=hold_lance,top='A',toe='A',shop='B',armtop='B',calf='A',chin='B',flame=.2,sky=('#0c0608','#6a2418','#0a0506'),rim=((1,.55,.25),(1,.75,.5))),
 'nexus':dict(no='6',nm='Star Nexus',th='เชื่อมต่อจักรวาล · วงแหวนพลังงาน โดรนรอบตัว',col=('#eef3fa','#2b2f8f','#8fa4c8','#4dffe6'),fem=True,sh=.88,fov=27.5,at=(-.02,0,1.06),helm='t',crest=crest_ring,back=rings,hold=hold_sword,pose=pose_call,chin='B',sky=('#040818','#1b2f7a','#040612'),rim=((.3,1,.92),(.55,.45,1))),
}
# ------------------------------------------------------------ arms: in the hand and in the air
def grip(F,sd):
    J=lambda n:F.J['J_Bip_%s_%s'%(sd,n)];g=1 if sd=='L' else -1;f=unit(J('Middle1')-J('Hand'));a=unit(J('Index1')-J('Little1'));p=np.cross(f,a)*g;c=(J('Index1')+J('Little1')+J('Middle2')+J('Ring2'))/4+p*.014;return c,a,f,p
def sword(c,d,face,L=.98,k=1.):
    d=unit(d);R=np.column_stack([np.cross(face,d),face,d]);face=unit(np.asarray(face,float)-d*(np.asarray(face,float)@d));R=np.column_stack([np.cross(face,d),face,d]);at=lambda x,z,y=0.:c+R@V3(x,y,z)
    cyl(at(0,-.085),at(0,.075),.0115,'R')
    for z in(-.06,-.03,0,.03,.055):lathe([(.0118,-.003),(.0136,0),(.0118,.003)],'S',at(0,z),d)
    lathe([(0,-.022),(.012,-.016),(.018,0),(.012,.014),(0,.014)],'C',at(0,-.095),d)
    slab([(-.022,-.02),(.022,-.02),(.040,.03),(.026,.10),(0,.13),(-.026,.10),(-.040,.03)],.030,'A',at(0,.085),R,.005,'S',.0014);slab([(-.012,0),(.012,0),(.018,.03),(0,.08),(-.018,.03)],.036,'core',at(0,.10),R,.003)
    for g in(-1,1):slab([(g*.030,.0),(g*.100,.045),(g*.150,.120),(g*.085,.085),(g*.036,.075)],.016,'C',at(0,.08),R,.003);slab([(g*.026,.06),(g*.070,.13),(g*.075,.24),(g*.040,.17)],.014,'B',at(0,.08),R,.003)
    slab([(-.017,.12),(.017,.12),(.020,.5*L),(.0,.86*L),(-.020,.5*L)],.011,'A',at(0,.05),R,.004);slab([(-.040,.17),(-.046,.25),(-.037,.74*L),(0,L),(.037,.74*L),(.046,.25),(.040,.17)],.006,'E',at(0,.05),R,0)
    for g in(-1,1):tube([at(g*.043,.22),at(g*.045,.30),at(g*.036,.74*L+.05),at(0,L+.05)],.0030,'W')
    tube([at(0,.20,.0075),at(0,.70*L,.0075)],.0022,'G')
def shield(c,n,up,k=1.):
    n=unit(n);up=np.asarray(up,float);up=unit(up-n*(up@n));R=np.column_stack([np.cross(n,up),n,up]);at=lambda x,z,y=0.:c+R@V3(x*k,y*k,z*k)
    Q=lambda q:np.array(q)*k
    slab(Q([(-.085,.10),(0,.16),(.085,.10),(.075,-.09),(0,-.20),(-.075,-.09)]),.018*k,'A',c,R,.005,'S');slab(Q([(-.050,.06),(0,.10),(.050,.06),(.044,-.06),(0,-.13),(-.044,-.06)]),.016*k,'B',at(0,0,.008),R,.004);slab(Q([(-.018,.02),(0,.05),(.018,.02),(.014,-.03),(0,-.065),(-.014,-.03)]),.016*k,'core',at(0,0,.014),R,.003,'S')
    o=[(-.13,.36),(0,.50),(.13,.36),(.235,.12),(.200,-.20),(0,-.60),(-.200,-.20),(-.235,.12)]
    for i,(x,z) in enumerate(o):
        d=unit(V3(x,0,z));edgeblade(at(x,z),R@d,n,.10*k,.034*k,'A' if i%2==0 else 'C','G','B',.010,.4)
    slab(Q(o),.003,'E2',c,R,0)
    E=[at(x,z,.004) for x,z in o+o[:1]];tube(E,.0045,'W')
    from matplotlib.path import Path
    pth=Path(np.array(o)*.985);s=.045;hexd=[(s*math.cos(a),s*math.sin(a)) for a in np.arange(7)*tau/6+tau/12]
    for i in range(-9,10):
        for j in range(-12,12):
            cx=(i+.5*(j%2))*s*1.732;cz=j*s*1.5;H=[(cx+a,cz+b) for a,b in hexd]
            if all(pth.contains_point(q) for q in H):tube([at(x,z,.003) for x,z in H],.0013,'g')
def gun(c,d,up,k=1.):
    d=unit(d);up=np.asarray(up,float);up=unit(up-d*(up@d));sd=np.cross(d,up);R=np.column_stack([d,sd,up]);at=lambda x,z,y=0.:c+R@V3(x*k,y*k,z*k);Q=lambda q:np.array(q)*k # x forward
    slab(Q([(-.34,.030),(-.30,.070),(-.06,.085),(.20,.070),(.30,.045),(.30,-.012),(.10,-.030),(-.10,-.030),(-.20,-.055),(-.34,-.085)]),.060*k,'A',c,R,.008,'S')
    for y in(-1,1):
        slab(Q([(-.22,.040),(-.04,.055),(.17,.045),(.22,.020),(.05,-.008),(-.16,-.012)]),.012*k,'B',at(0,0,y*.032),R,.004);slab(Q([(-.02,.030),(.13,.030),(.15,.018),(.0,.010)]),.010*k,'core',at(0,0,y*.038),R,.002)
    slab(Q([(-.02,-.028),(.035,-.028),(.010,-.145),(-.040,-.145)]),.034*k,'R',c,R,.006);slab(Q([(.09,-.026),(.15,-.026),(.165,-.110),(.115,-.120)]),.030*k,'D',c,R,.005)
    for z in(.034,-.002):cyl(at(.28,z),at(.74 if z>0 else .60,z),.0125*k,'S');lathe([(.013*k,0),(.020*k,.004),(.020*k,.05*k),(.013*k,.055*k)],'D',at(.68 if z>0 else .55,z),d)
    for i in range(5):lathe([(.0125*k,-.006),(.0165*k,0),(.0125*k,.006)],'G' if i%2==0 else 'D',at(.36+.05*i,.034),d)
    lathe([(0,0),(.010*k,0)],'W',at(.742,.034),d);slab(Q([(-.16,.082),(.08,.090),(.06,.125),(-.10,.120)]),.022*k,'D',c,R,.004);lathe([(0,.0),(.012*k,.0)],'G',at(.072,.107),d);slab(Q([(.02,.075),(.30,.062),(.42,.098),(.05,.112)]),.010*k,'C',c,R,.003)
def drone(c,d,face,k=1.):
    d=unit(d);f=unit(np.asarray(face,float)-d*(np.asarray(face,float)@d));sd=np.cross(d,f)
    edgeblade(np.asarray(c)-d*.05*k,d,f,.20*k,.045*k,'A','G','B',.016*k,.5)
    for g in(-1,1):edgeblade(np.asarray(c)+sd*g*.018*k,unit(sd*g*1.-d*.55),f,.15*k,.034*k,'B','G',None,.010*k,.5)
    ball(np.asarray(c)+f*.012*k,.015*k,MT['core']);jet(np.asarray(c)-d*.065*k,-d,.010*k,.09*k)
# ------------------------------------------------------------ the place
def place_(st,ring=True):
    lo=st.get('low',0.);old=set(bpy.data.objects)
    a,b,c=st['sky'];sky(srgb(a),srgb(b),srgb(c),k=1.);fl=mat('floor',srgb('#0b0f18'),rough=.16,metal=.7);t=np.linspace(0,tau,97);P=np.vstack([[0,0,-.012],np.column_stack([np.cos(t)*1.9,np.sin(t)*1.9,np.full(97,-.012)])]);mesh('floor',P,np.array([[0,i+1,i+2] for i in range(96)]),fl)
    if ring:
        for rr,tr,m in((.66,.0035,'G'),(.74,.0012,'W'),(.50,.0012,'G')):torus((0,0,-.006),(0,0,1),rr,tr,MT[m],k=128)
        for i in range(36):
            a=i*tau/36
            if i%6 in(0,1,2):tube(np.array([[math.cos(q)*.70,math.sin(q)*.70,-.006] for q in np.linspace(a,a+.12,5)]),.0030,'G')
    for o in set(bpy.data.objects)-old:o.location.z-=lo
    r1,r2=st['rim'];area((-2.0,-2.8,2.5),(0,0,1.1),1.7,150,(1,.98,.95)).visible_glossy=False;area((-2.4,-2.2,2.9),(0,0,1.1),.5,26).visible_glossy=False;area((2.6,-2.2,1.6),(0,0,1.0),2.2,46,(.82,.9,1)).visible_glossy=False;area((-1.8,1.6,2.0),(0,0,1.2),.9,170,r1);area((1.9,1.5,1.7),(0,0,1.1),.9,170,r2);area((0,-1.4,3.3),(0,0,1.4),.8,34);area((0,-3.0,.5),(0,0,.8),2.4,20,(.8,.88,1))
    r=np.random.default_rng(5)
    for i in range(90):ball((r.uniform(-1.4,1.4),r.uniform(.3,1.6),r.uniform(.05,2.2)),r.uniform(.0018,.005),MT['g'],sub=1)
# ------------------------------------------------------------ 
HEADS=dict(aegis=('HairSample_Male',None),shadow=('Darkness_Shibu',(1.25,.13,.10)),divine=('HairSample_Female',(1.5,1.25,.85)),titan=('Sakurada_Fumiriya',(.16,.17,.20)),meteor=('Sakurada_Fumiriya',(1.05,.42,.16)),nexus=('Vita',None))
def build(name,frm,close=1.):
    st=STY[name];A,B,C,G=st['col'];stuff(A,B,C,G,**st.get('mt',{}));GR.clear()
    head=frm!='full';hf,tint=HEADS[name]
    F=figure('HairSample_Female' if st['fem'] else 'HairSample_Male',hf,legs=1.11,head_k=.93,pose=pose_open if frm=='parts' else(pose_call if frm=='arms' else st.get('pose',pose_guard)),fine=2,head=head,suitm=MT['suit'],hair_tint=tint,glove='#141821');F.shells=[];F.ncast=-1
    return st,F
def full(name):
    st,F=build(name,'full');boots(F,st);legs(F,st);torso(F,st);arms_(F,st);hands(F,st);shoulders(F,st);helmet(F,st);wings_(F,st)
    if st.get('hold'):st['hold'](F)
    else:
        with part('sword'):c,a,f,p=grip(F,'R');sword(c,a,V3(0,-1,0))
    if st.get('extra'):st['extra'](F)
    place_(st);return st,F
def fly(F,names,amt,up=0.,spin=.25,seed=0,ax=None,whole=False,push=(0,0,0)):
    """plates on their way: away from the axis of the body, a little turned"""
    r=np.random.default_rng(seed);ax=F.neck if ax is None else ax
    for nm in names:
        S={}
        for o in GR.get(nm,[]):S.setdefault(0 if whole else o.get('sub',0),[]).append(o)
        for k,L in S.items():
            P=[]
            for o in L:
                q=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',q);P.append(q.reshape(-1,3))
            c=np.vstack(P).mean(0);d=c-V3(ax[0],ax[1],c[2]);d=unit(d+V3(0,-.02,0));j=1+r.uniform(-.25,.35);off=d*amt*j+V3(0,0,up*(1+r.uniform(-.3,.5)))+V3(*push);a=r.normal(size=3)*spin;m=M.Matrix.Translation((c+off).tolist())@M.Euler(a.tolist()).to_matrix().to_4x4()@M.Matrix.Translation((-c).tolist())
            for o in L:o.matrix_world=m@o.matrix_world
def flakes(F,n,z0,z1,seed=0,r0=(.16,.55)):
    """the machines themselves: small six-sided scales that climb round the body"""
    r=np.random.default_rng(seed);out={'A':[], 'B':[], 'G':[]};h=np.arange(6)*tau/6
    for i in range(n):
        t=r.uniform();arm=r.integers(3);z=z0+(z1-z0)*t;a=arm*tau/3+t*tau*1.35+r.normal()*.22;R=r0[0]+(r0[1]-r0[0])*abs(r.normal()*.35+.45);p=V3(math.cos(a)*R,math.sin(a)*R*.8+F.neck[1],z+r.normal()*.05);s_=r.uniform(.003,.0085)*(1.4 if r.uniform()<.12 else 1);B=rotm(*r.uniform(0,tau,3));out['AABG'[r.integers(4)]].append(p+(np.column_stack([np.cos(h),np.sin(h),0*h])*s_)@B.T)
    for k,L in out.items():
        P=np.vstack(L);T=np.arange(len(P)).reshape(-1,6);o=mesh('flk',P,T,MT[k],False);q=o.modifiers.new('s','SOLIDIFY');q.thickness=.0012
def wings_(F,st):
    with part('wing'):st['back'](F)
def dress(F,st):
    boots(F,st);legs(F,st);torso(F,st);arms_(F,st);hands(F,st);shoulders(F,st)
def drop(*names):
    for n in names:
        for o in GR.pop(n,[]):bpy.data.objects.remove(o,do_unlink=True)
def parts(name):
    """half way: legs closed, the breast closing, the helmet above"""
    st,F=build(name,'parts');dress(F,st);keep=F.shells;helmet(F,st);drop('neck','elbL_','elbR_');wings_(F,st)
    fly(F,['misc'],0.,0,0) if False else None
    fly(F,['thiL','thiR'],.030,.0,.06,1,None);fly(F,['hipL','hipR'],.10,.03,.18,2);fly(F,['belly'],.12,.02,.15,3);fly(F,['ribs'],.17,.03,.2,4);fly(F,['chest'],.20,.05,.16,5);fly(F,['core'],.30,.0,.0,6,whole=True);fly(F,['back'],.12,.02,.2,7);fly(F,['clav'],.10,.03,.2,8);fly(F,['collar'],.05,-.035,.06,8)
    fly(F,['shoL','shoR'],.14,.10,.22,9);fly(F,['uarmL','uarmR','elbL','elbR'],.09,.03,.3,10);fly(F,['farmL','farmR'],.05,.01,.2,11)
    for i,(nm,a,u) in enumerate((('visor',.09,.300),('mask',.07,.245),('cheek',.09,.265),('skull',.05,.345),('ears',.10,.300),('crest',.02,.400))):fly(F,[nm],a,u,.10,12+i,ax=F.hc,whole=nm in('visor','crest'))
    for o in GR.get('wing',[]):o.location.y+=.16;o.location.z+=.08
    flakes(F,1500,.05,2.15,3);
    for z,rr in((.50,.40),(1.00,.50),(1.94,.30)):torus((0,F.neck[1],z),(0,.05,1),rr,.0030,MT['W'],k=128);torus((0,F.neck[1],z),(0,.05,1),rr*1.05,.0012,MT['G'],k=128)
    place_(dict(st,low=0.));return st,F
def arms(name):
    """not worn: the same machines as sword, gun, shield and small ones that fly"""
    st,F=build(name,'arms');dress(F,st);drop('chest','belly','ribs','back','shoL','shoR','elbL','elbR','thiL','thiR','shiL','shiR')
    for o in GR['core']:o.location.y+=.026+st.get('bulk',0)*1.2+.030*(st.get('chestk',1.)-1)
    for sd,g in S_: # light runs through the soft suit
        for a,b,n_,t0,t1,ph in(('UpperLeg','LowerLeg',('ul','ll'),.10,.86,1.45),('LowerLeg','Foot',('ll','ul'),.12,.86,1.45),('UpperArm','LowerArm',('ua','la'),.10,.88,1.45)):
            Q=Tube(F,'J_Bip_%s_%s'%(sd,a),'J_Bip_%s_%s'%(sd,b),g,(n_[0]+sd,n_[1]+sd));tube(spl([Q.at(t,ph,.0035) for t in np.linspace(t0,t1,6)],30),.0022,'G')
            if a!='UpperArm':Q.plate([(t0+.02,0,[.05,0,.05]),(.45,.002),(t1-.10,0,[-.10,0,-.10])],[ph-.62,ph,ph+.62],'B' if a=='LowerLeg' else 'D',.002,.005,[0,.004,0]);tube(spl([Q.at(t,ph,.013) for t in np.linspace(t0+.10,t1-.2,5)],20),.0022,'G')
    h=hold_lance if name=='meteor' else hold_sword;h(F)
    G=lambda n:F.J['J_Bip_L_%s'%n];k={'titan':1.35,'shadow':.9}.get(name,1.)
    shield(G('Middle1')+V3(.20,-.20,.06),V3(-.10,-1,.05),(.05,0,1),.62*(1.12 if name=='titan' else 1.))
    gun(V3(.20,.10,F.neck[2]+.45+(.05 if name=='titan' else 0)),V3(1.,-.55,.10),(0,0,1),.72*k)
    n=3 if name!='nexus' else 4
    for i in range(n):
        for g in(-1,1):
            if g<0 and i>1:continue
            drone(V3(g*(.40+.10*(i%2)),.12,F.neck[2]+.14-.24*i-(0. if g>0 else -.32)),V3(g*.5,-.25,.8),V3(0,-1,.1),.9)
    flakes(F,260,.1,2.0,8,(.30,.75));place_(dict(st,low=0.));return st,F
VIEWS=dict(full=((0,0,1.06),(-1.3,-5.6,1.12),25.,900,1200),legs=((0,0,.55),(-1.3,-5.6,.9),12.5,760,760),head=((0,0,1.52),(-.62,-1.9,1.55),24.,760,760),back=((0,0,1.06),(2.2,5.2,1.4),25.,900,1200),side=((0,0,1.06),(-5.5,-1.,1.1),25.,900,1200))
def render(name,frm,Q,views):
    s=scene()
    for v in views:
        at,fr_,fov,wi,he=VIEWS[v];fov,at=((STY[name].get('fov',fov),STY[name].get('at',at)) if frm=='full' else((29.,(0,0,1.12)) if frm=='parts' else(27.5,(.05,0,1.10)))) if v=='full' else(fov,at);camera(at,fr_,fov);s.render.resolution_x=int(wi*min(Q,1));s.render.resolution_y=int(he*min(Q,1));q='/tmp/nano_%s_%s_%s'%(name,frm,v);box_=os.environ.get('FEET')
        if box_:
            import cv2;s.render.use_border=True;s.render.use_crop_to_border=False;x0,x1,y0,y1=.32,.73,.05,.21;s.render.border_min_x,s.render.border_max_x,s.render.border_min_y,s.render.border_max_y=x0,x1,y0,y1;shot('/tmp/feet.png');A=cv2.imread(q+'_raw.png');B=cv2.imread('/tmp/feet.png');H,W=A.shape[:2];r=slice(int(H*(1-y1))+3,int(H*(1-y0))-3),slice(int(W*x0)+3,int(W*x1)-3);A[r]=B[r];cv2.imwrite(q+'_raw.png',A)
        else:shot(q+'_raw.png')
        grade(q+'_raw.png',q+'.png',.38,.80,vig=.22,sat=1.06);print('done',v)
if __name__=='__main__':
    name,Q,frm,views=sys.argv[1],float(sys.argv[2]),sys.argv[3],(sys.argv[4] if len(sys.argv)>4 else 'full').split(',')
    fresh(int(12 if Q<1 else 34),900,1200).view_settings.exposure=.25;globals()[frm](name);render(name,frm,Q,views)
