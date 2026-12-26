"""People of the game brought into the studio: head, face, hair and hands; the clothes are made here."""
from stage import *
import json
PD='/home/claude/pet/assets/people/'
WHO=dict(aria=('ava','f',(.93,.775,.70),(.105,.055,.050),(.47,.27,.20),(.24,.13,.11),(.36,.23,.48)),lyra=('lyra','f',(.95,.81,.745),(.40,.30,.20),(.93,.82,.62),(.50,.38,.24),(.13,.38,.55)),rin=('a2','f',(.95,.80,.74),(.16,.020,.040),(.62,.085,.13),(.30,.06,.07),(.62,.30,.08)),mira=('a3','f',(.83,.645,.545),(.10,.055,.035),(.42,.25,.16),(.20,.12,.08),(.18,.44,.24)),neera=('a4','f',(.95,.82,.79),(.33,.29,.46),(.84,.81,.96),(.38,.34,.48),(.60,.12,.24)),
 kael=('kael','m',(.89,.735,.655),(.030,.036,.042),(.15,.185,.21),(.07,.075,.085),(.12,.42,.38)),leon=('b2','m',(.92,.765,.685),(.34,.21,.10),(.90,.68,.38),(.42,.28,.14),(.16,.40,.52)),rio=('rio','m',(.90,.745,.67),(.30,.31,.38),(.86,.88,.96),(.34,.33,.38),(.62,.36,.10)),dorn=('dorn','m',(.56,.385,.30),(.022,.018,.020),(.12,.095,.095),(.05,.035,.035),(.42,.22,.07)),shin=('b4','m',(.84,.675,.585),(.045,.030,.085),(.22,.17,.36),(.10,.075,.14),(.42,.20,.58)))
lin=lambda c:np.where(np.array(c)<=.04045,np.array(c)/12.92,((np.array(c)+.055)/1.055)**2.4)
B_=lambda p:np.stack([-p[...,0],p[...,2],p[...,1]],-1) # game to studio
def load(who):
    f=open('/home/claude/art/dumps/d_%s.bin'%who,'rb');j=json.loads(f.readline());b=f.read();L=[]
    for p in j['parts']:
        a=p['at'];n=p['n']
        def tk(k,t,w):
            nonlocal a
            v=np.frombuffer(b,t,k*w,a).reshape(k,w);a+=k*w*4;return v
        q=dict(mesh=p['mesh'].split('/')[-1][:-4],surf=p['surf'],P=B_(tk(n,'<f4',3)).astype(float),N=B_(tk(n,'<f4',3)).astype(float),F=tk(p['ni'],'<i4',1).reshape(-1,3)[:,::-1],D=tk(n,'<i4',1)[:,0],names=p['names'])
        if p['uv']:q['uv']=tk(n,'<f4',2)
        if p['uv2']:q['uv2']=tk(n,'<f4',2)
        if p['col']:q['col']=tk(n,'<f4',4)
        L.append(q)
    T={}
    for k,v in j['bones'].items():v=np.array(v);T[k]=(B_(v[:3]),np.stack([B_(v[3:6]),B_(v[6:9]),B_(v[9:12])],1))
    return L,T
def tex(m,path,uv='uv',noncol=False):
    n=m.node_tree.nodes;t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(path,check_existing=True)
    if noncol:t.image.colorspace_settings.name='Non-Color'
    u=n.new('ShaderNodeUVMap');u.uv_map=uv;m.node_tree.links.new(u.outputs[0],t.inputs[0]);return t
def skinmat(who,glow=.18):
    h,s,sk=WHO[who][:3];m=bpy.data.materials.new('skin');m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];mu=n.new('ShaderNodeVectorMath');mu.operation='MULTIPLY';mu.inputs[1].default_value=tuple(lin(sk)/lin((.925,.775,.705))*.92)
    a=n.new('ShaderNodeAttribute');a.attribute_name='plain';mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.inputs[7].default_value=(*lin((.925,.775,.705)),1);t=tex(m,PD+'face_%s.png'%h);l.new(a.outputs['Fac'],mx.inputs[0]);l.new(t.outputs[0],mx.inputs[6]);l.new(mx.outputs[2],mu.inputs[0]);l.new(mu.outputs[0],b.inputs['Base Color']);l.new(mu.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=glow;b.inputs['Roughness'].default_value=.55;b.inputs['Specular IOR Level'].default_value=.25;b.inputs['Subsurface Weight'].default_value=.25;b.inputs['Subsurface Radius'].default_value=(.02,.008,.005);return m
def setuv(o,uv,F):
    u=o.data.uv_layers.new(name='uv');v=uv.copy();v[:,1]=1-v[:,1];u.data.foreach_set('uv',v[F.ravel()].astype(np.float32).ravel())
def part(name,q,mt,P,N,**at):
    F=q['F'][:,::-1] if False else q['F'];o=mesh(name,P,F,mt,**at)
    if len(o.data.polygons)!=len(F):raise RuntimeError(name+' lost faces')
    if 'uv' in q:setuv(o,q['uv'],F)
    try:o.data.normals_split_custom_set_from_vertices([tuple(v) for v in N])
    except Exception as e:print('normals',e)
    return o
def head(who,at,R,hair=True,keep=None,hc=None,glow=.18,cut=None):
    """puts the head with its joint at `at`, turned by R; gives a map from the space of the resting head"""
    L,T=load(who);p0,R0=T['head'];mv=lambda P:(P-p0)@R0@R.T+V(*at);mn=lambda N:N@R0@R.T;w=WHO[who];O={}
    for q in L:
        if q['mesh'][0]=='h' and q['surf']==0:
            c=q['col'];q=dict(q);W_=mv(q['P']);q['F']=q['F'] if cut is None else q['F'][(W_[q['F']][:,:,2]>cut).any(1)];O['skin']=part('skin',q,skinmat(who,glow),mv(q['P']),mn(q['N']),plain=c[:,3]*(1-c[:,0]))
        if q['mesh'][0]=='h' and q['surf']==1 and hair:
            c0,c1=hc or (lin(w[3]),lin(w[4]));m=bpy.data.materials.new('locks');m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];a=n.new('ShaderNodeAttribute');a.attribute_name='tone';t=tex(m,PD+'strands.png','uvs');mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.inputs[6].default_value=(*(np.array(c0)*.8),1);mx.inputs[7].default_value=(*np.array(c1),1);ad=n.new('ShaderNodeMath');ad.operation='MULTIPLY_ADD';ad.inputs[1].default_value=.55;l.new(t.outputs[0],ad.inputs[0]);l.new(a.outputs['Fac'],ad.inputs[2]);l.new(ad.outputs[0],mx.inputs[0]);l.new(mx.outputs[2],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.38;b.inputs['Specular IOR Level'].default_value=.5;b.inputs['Anisotropic'].default_value=.7;bu=n.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.35;bu.inputs['Distance'].default_value=.004;l.new(t.outputs[0],bu.inputs['Height']);l.new(bu.outputs[0],b.inputs['Normal'])
            c=q['col'];q=dict(q);k=np.ones(len(q['P']),bool) if keep is None else keep((q['P']-p0)@R0,c);F=q['F'][k[q['F']].all(1)];q['F']=F;o=part('locks',q,m,mv(q['P']),mn(q['N']),tone=.02+.34*c[:,0]);u=o.data.uv_layers.new(name='uvs');v=np.column_stack([q['uv'][:,0]*1.1+c[:,1]*3.7,1-(q['uv'][:,1]*.06+c[:,1])]);u.data.foreach_set('uv',v[F.ravel()].astype(np.float32).ravel());O['hair']=o
        if q['mesh'][0]=='e' and q['surf']==0:
            c=q['col'];ir=lin(w[6]);y=(c[:,0]-.5)*.1;x=c[:,1]*.1;lid=ss(-.05,.60,(.0135-y)/.030);F=q['F'];cb=c[F].mean(1)[:,2]
            m0=mat('white',attr='cw',rough=.3,emit='cw',power=.35);m1=bpy.data.materials.new('iris');m1.use_nodes=True;n=m1.node_tree.nodes;l=m1.node_tree.links;b=n['Principled BSDF'];t=tex(m1,PD+'iris.png','uvi',True);sp=n.new('ShaderNodeSeparateColor');l.new(t.outputs[0],sp.inputs[0]);mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.inputs[6].default_value=(*(ir*.12),1);mx.inputs[7].default_value=(*(ir*2.2+.03),1);l.new(sp.outputs[0],mx.inputs[0]);m2=n.new('ShaderNodeMix');m2.data_type='RGBA';m2.inputs[7].default_value=(*(ir*.02),1);l.new(sp.outputs[1],m2.inputs[0]);l.new(mx.outputs[2],m2.inputs[6]);l.new(m2.outputs[2],b.inputs['Base Color']);l.new(m2.outputs[2],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=.45;b.inputs['Roughness'].default_value=.05;b.inputs['Coat Weight'].default_value=1.
            cw=mixc(np.tile(lin((.55,.46,.47)),(len(y),1)),lin((.93,.92,.95)),lid);off=mn(q['N'])*(.0006*((c[:,2]>.25)&(c[:,2]<.75)))[:,None]
            for s,mm in((cb<.25,m0),((cb>=.25)&(cb<=.75),m1),(cb>.75,mat('mouth',lin((.25,.06,.06)),rough=.6))):
                if not s.any():continue
                qq=dict(q);qq['F']=F[s];o=part('eye',qq,mm,mv(q['P'])+off,mn(q['N']),cw=cw);u_=(q['uv'][:,0]-.25-.5*(q['uv'][:,0]>=.5))/.1145;v_=(q['uv'][:,1]-.5)/.258;u=o.data.uv_layers.new(name='uvi');v=np.column_stack([u_*.5+.5,1-(v_*.5+.5)]);u.data.foreach_set('uv',v[F[s].ravel()].astype(np.float32).ravel())
        if q['mesh'][0]=='e' and q['surf']==1:
            c=q['col'];hy=(c[:,0]-.5)*.1;br=(c[:,2]>=.75);m=bpy.data.materials.new('line');m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n['Principled BSDF'];t=tex(m,PD+'lines_%s.png'%w[1]);a=n.new('ShaderNodeAttribute');a.attribute_name='cl';e=n.new('ShaderNodeAttribute');e.attribute_name='al';mu=n.new('ShaderNodeMath');mu.operation='MULTIPLY';l.new(t.outputs[1],mu.inputs[0]);l.new(e.outputs['Fac'],mu.inputs[1]);l.new(a.outputs['Color'],b.inputs['Base Color']);l.new(mu.outputs[0],b.inputs['Alpha']);b.inputs['Roughness'].default_value=.8
            part('line',q,m,mv(q['P'])+mn(q['N'])*(.0004+.0003*c[:,2])[:,None],mn(q['N']),cl=np.where(br[:,None],lin(w[5]),lin((.05,.03,.03))),al=np.where(br,.9,.30+.70*ss(-.012,-.002,hy)))
    O['map']=lambda p:(np.asarray(p,float))@R.T+V(*at);O['T']=T;return O
def hands(who,A,mt):
    """A: {'r':(place,R),'l':...}; R has columns along the fingers, to the thumb, across"""
    L,T=load(who);q=[q for q in L if q['mesh'][0]=='o'][0]
    for s in A:
        b='hd_'+s;i=q['names'].index(b);k=(q['D']==i);p0,R0=T[b];at,R=A[s];F=q['F'][k[q['F']].all(1)];qq=dict(q);qq['F']=F;qq.pop('uv',None);part('hand',qq,mt,(q['P']-p0)@R0@R.T+V(*at),q['N']@R0@R.T)
