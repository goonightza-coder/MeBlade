"""Pictures of the jewels of the six schools -> assets/icons/j_*.png. Cycles through the bpy module.   python3 jewels.py [school ...]"""
import sys,os;H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H+'/../arms');A=sys.argv[1:];sys.argv=sys.argv[:1]
from kit import *;from beasts import *
import bpy
OUT=H+'/../../../assets/icons/'
def cloudy(c='main',e='trim'): # the curled cloud of good luck
    s=lambda x0,y0,r,d,n=1.35:[(x0+d*r*(1-.80*t)*cos(-pi/2-t*n*tau),y0+r*(1-.80*t)*sin(-pi/2-t*n*tau),0) for t in np.linspace(0,1,30)]
    M=Mesh()
    for d in(-1,1):M+=tube(bez((0,-.62,0),(.10*d,-.52,0),(.34*d,-.44,0),*s(.42*d,-.06,.38,-d)[1:],n=60),lambda x:.095-.05*x,c,8)+tube(bez(*[(x,y,-.07) for x,y,z in s(.42*d,-.06,.38,-d)],n=40),lambda x:.028-.012*x,e,5)
    return M+tube(bez((-.34,.10,-.02),(-.24,.52,-.02),(0,.70,-.02),(.24,.52,-.02),(.34,.10,-.02),n=26),[.04,.09,.105,.09,.04],c,8)+gem(.15,.12,'glow',10,.10).turn('x',-pi/2).move(0,.12,-.06)
def fang(): # an eye between horns
    M=plate(np.array(curve2((-.62,0),(-.3,.27),(0,.35),(.3,.27),(.62,0),(.3,-.25),(0,-.32),(-.3,-.25),n=40,close=True)),.12,'trim',.06)+ball(.24,'glow',18,12,(1,1,.6)).move(0,0,-.12)+plate(oval(.045,.20,12),.05,'dark',.02).move(0,0,-.27)
    for s in(-1,1):M+=tube(bez((.40*s,.16,0),(.72*s,.48,0),(.66*s,.86,-.02),(.40*s,1.02,-.05),n=16),[.12,.10,.06,.003],'dark',10)+tube(bez((.24*s,-.24,0),(.22*s,-.55,-.04),(.10*s,-.86,-.06),n=9),[.075,.055,.003],'steel',8)
    for i in range(5):a=-.6+.3*i;M+=leaf(bez((sin(a)*.3,.24,.04),(sin(a)*.45,.56,.06),(sin(a)*.34,.86-.16*abs(a),.02),n=8),[.05,.10,.004],'main',up=(0,0,-1),thick=.02)
    return M
def snow():return Mesh().put(lotus(),M=rot('x',-1.15))
def plume():
    M=Mesh()
    for i in range(7):
        a=(i-3)*.34;l=1.18-.09*abs(i-3);P=bez((0,-.62,0),(sin(a)*l*.45,-.62+cos(a)*l*.62,-.02),(sin(a*1.12)*l*.9,-.62+cos(a*1.1)*l*1.25,.05),n=12)
        M+=leaf(P,[.03,.10,.17,.13,.004],'main' if i%2 else 'main2',up=(0,0,-1),thick=.02,mid='trim',rim='trim')+gem(.075,.05,'glow',10,.04).turn('x',-pi/2).move(*(P[8]+V(0,0,-.04)))
    return M+plate(curve2((0,-.96),(-.20,-.62),(0,-.40),(.20,-.62),n=20,close=True),.12,'trim',.05)
def crescent():
    t=np.linspace(.55,tau-.55,40)+pi/2;P=[(cos(a)*.62,sin(a)*.62,0) for a in t]
    M=tube(P,lambda x:.004+.17*sin(pi*x)**.8,'steel',10,flat=.55)
    M+=blade(np.linspace(-.05,-.95,10)[::-1]*-1-.0,[.050,.090,.075,.001],[.05,.09,.075,.001],.03,'main2','edge','dark').turn('z',pi).move(0,.32,-.06)+plate([(-.22,.22),(.22,.22),(.12,.38),(-.12,.38)],.07,'trim',.03).move(0,0,-.06)+tube([(0,.36,-.06),(0,.62,-.06)],.045,'dark',8)
    return M+ring(.09,.03,'trim',20,6).move(0,.72,-.06)
def gourd():
    q=[(.001,-.72),(.22,-.70),(.42,-.55),(.49,-.32),(.40,-.08),(.19,.08),(.18,.15),(.28,.30),(.25,.46),(.10,.58),(.06,.74),(.001,.76)]
    n=32;P=[(r*cos(tau*j/n),y,r*sin(tau*j/n)) for r,y in bez(*[(a,b,0) for a,b in q],n=36)[:,:2] for j in range(n)];T=grid(36,n,True);P=np.array(P)
    M=one(P,out(P,T,lambda c:np.column_stack([c[:,0],0*c[:,1],c[:,2]])),'wood')
    for a,b in((.215,.09),(.20,.13),(.215,.17)):M+=ring(a,.034,'main',34,6).turn('x',pi/2).move(0,b,0)
    for s in(-1,1):M+=tube(bez((.08*s,.12,-.21),(.26*s,-.05,-.36),(.16*s,-.34,-.50),(.30*s,-.58,-.44),n=14),[.026,.024,.020],'main',6)
    return M+coin().size(.36).move(0,-.24,-.50)
def coin():
    M=ring(.88,.10,'trim',40,8);o=oval(.86,.86,40);k=np.array([(-.24,-.24),(.24,-.24),(.24,.24),(-.24,.24)]) # round heaven, square earth
    A=np.arange(40)*tau/40-pi+pi/40;P=[];T=[]
    for z,sg in((-.045,1),(.045,-1)):
        b=len(P)
        for a in A:c=V(cos(a),sin(a));P+=[(*(c*.86),z),(*(c*.25/max(abs(c))),z)]
        for i in range(40):j=(i+1)%40;T+=[[b+2*i,b+2*j,b+2*i+1],[b+2*j,b+2*j+1,b+2*i+1]]
    P=np.array(P);T=np.array(T);T[:80]=out(P,T[:80],(0,0,-1));T[80:]=out(P,T[80:],(0,0,1));M+=one(P,T,'trim2',crease=20)
    e=[(-.27,-.27,0),(.27,-.27,0),(.27,.27,0),(-.27,.27,0)]
    for i in range(4):M+=tube([e[i],e[(i+1)%4]],.05,'trim',6)
    for i in range(8):a=tau*(i+.5)/8;M+=plate(star(4,.10,.045,a),.05,'trim',.02).move(.58*cos(a),.58*sin(a),-.05)
    return M
MOTIF={'cloud':cloudy,'fiend':fang,'lily':snow,'phoen':plume,'shade':crescent,'roam':gourd}
def tassel(x,y,l,c):
    o=ball(.055,'trim',10,8).move(x,y,0)+ring(.05,.018,'glow',16,5).turn('x',pi/2).move(x,y-.07,0)
    for i in range(16):a=tau*i/16;o+=tube(bez((x+.02*cos(a),y-.08,.02*sin(a)),(x+.05*cos(a),y-.08-l*.45,.05*sin(a)),(x+.065*cos(a)+.01*sin(5*a),y-.08-l*(1-.04*sin(3*a)),.065*sin(a)),n=6),[.013,.015,.009],c,5)
    return o
def fit(m,k,at): # as big as k, its middle at the place
    a,b=m.box();s=k/max(b[0]-a[0],b[1]-a[1]);return m.size(s).move(*(-(a+b)/2*s+V(*at)))
def ear(n):
    o=tube([(.13*cos(a),.84+.13*sin(a),0) for a in np.linspace(-1.2,pi+1.0,26)],.020,'trim',8)
    def one_():
        q=Mesh()+o
        if n=='cloud':q+=ring(.21,.085,'main',40,12,.7).move(0,.36,0)+fit(cloudy(),.30,(0,-.02,-.02))+tassel(0,-.22,.62,'silk')
        elif n=='fiend':q+=fit(fang(),.50,(0,.38,0))+tube(bez((0,.10,0),(.10,-.24,0),(-.02,-.74,0),n=14),[.085,.065,.003],'steel',10)+ring(.075,.03,'trim',20,6).turn('x',pi/2).move(.01,.07,0)
        elif n=='lily':
            q+=fit(snow(),.52,(0,.40,0))
            for i,l in((-1,.34),(0,.56),(1,.34)):q+=tube([(.14*i,.18,0),(.14*i,.12-l,0)],.008,'trim',5)+ball(.05,'pearl',12,9).move(.14*i,.02,0)+gem(.055,.13,'glow',8,.05).move(.14*i,.02-l,0)
        elif n=='phoen':q+=fit(plume(),.92,(0,.16,0)).flip(1)+gem(.09,.12,'glow',8,.09).move(0,.62,0)
        elif n=='shade':q+=fit(crescent(),.62,(0,.34,0))+tassel(0,-.02,.56,'silk')
        else:q+=fit(coin(),.44,(0,.44,0))+fit(coin(),.34,(0,.03,.03))+tassel(0,-.16,.56,'silk')
        return q
    return one_().size(.88).move(-.36,.10,.12)+one_().turn('y',.25).size(.88).move(.36,-.08,-.12)
def neck(n):
    P=bez((-.80,1.0,.14),(-.74,.42,.02),(-.44,-.02,-.05),(0,-.18,-.08),(.44,-.02,-.05),(.74,.42,.02),(.80,1.0,.14),n=80);M=Mesh();L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];at=lambda s:V(*[np.interp(s*L[-1],L,P[:,k]) for k in range(3)])
    if n in('shade','fiend'):
        for i in range(44):p=at((i+.5)/44);d=at((i+1)/44)-at(i/44);M+=Mesh().put(ring(.042,.014,'steel' if n=='shade' else 'trim',14,5).size(1.),M=rot('z',np.arctan2(d[1],d[0]))@rot('x',pi/2*(i%2)+.35)@np.diag([1.45,.8,1]),at=p)
    elif n=='roam':
        for i in range(2):M+=tube([at(s)+V(.03*cos(s*60+pi*i)*.8,.03*cos(s*60+pi*i)*.6,.03*sin(s*60+pi*i)) for s in np.linspace(0,1,160)],.034,('main','wood')[i],6)
        for s in(.2,.32,.68,.8):M+=ball(.085,'wood',14,10).move(*at(s))
    else:
        c={'cloud':('main','main','trim'),'lily':('pearl','pearl','glow'),'phoen':('trim','glow','trim')}[n]
        for i in range(29):M+=ball(.062 if i%3!=2 else .042,c[i%3],14,10).move(*at((i+.5)/29))
    k={'cloud':.86,'fiend':1.0,'lily':1.0,'phoen':1.05,'shade':.98,'roam':1.02}[n];M+=fit(MOTIF[n](),k,(0,-.60,-.12))
    return M+(tassel(-.16,-1.0,.36,'silk')+tassel(.16,-1.0,.36,'silk') if n=='cloud' else gem(.07,.15,'glow',8,.08).move(0,-1.24,-.1) if n in('lily','fiend') else Mesh())
def finger(n):
    m={'cloud':'main','fiend':'dark','lily':'pearl','phoen':'trim','shade':'dark','roam':'main'}[n];r=.62
    if n=='roam':
        M=Mesh()
        for i in range(3):M+=tube([((r+.055*cos(4*a*2+tau*i/3))*cos(a),(r+.055*cos(8*a+tau*i/3))*sin(a),.12*sin(8*a+tau*i/3)) for a in np.linspace(0,tau,120)],.062,('main','wood','trim')[i],7)
    else:
        M=ring(r,.115,m,64,14,1.3)
        for s in(-1,1):M+=ring(r+.02,.035,'trim' if n!='phoen' else 'main2',64,8).move(0,0,.13*s)
        if n in('cloud','fiend','shade'):
            for i in range(9):a=pi*.20+tau*i/12-pi*1.05;M+=gem(.045,.05,'glow',8,.03).turn('z',a-pi/2).move(cos(a)*(r+.10),sin(a)*(r+.10),0)
    M=M.move(0,-.42,0);k={'fiend':.86,'phoen':.92,'shade':.86,'roam':.70}.get(n,.86)
    M=M.turn('y',.45).turn('x',.10)
    return M+plate(oval(.34,.30,28),.14,'trim',.06).move(0,.24,-.14)+fit(MOTIF[n]() if n!='roam' else coin(),k,(0,.42,-.34))
def brace(n):
    r=.86;c={'cloud':'main','fiend':'dark','lily':'pearl','phoen':'main','shade':'dark','roam':'wood'}[n];M=Mesh()
    if n=='roam':
        for i in range(16):a=tau*i/16;M+=ball(.155,'wood' if i%4 else 'main',18,12).move(r*cos(a),0,r*sin(a))+ball(.05,'trim',10,8).move(r*cos(a+tau/32),0,r*sin(a+tau/32))
        M+=tassel(0,0,.42,'silk').move(.25,-.10,-r-.02)
    elif n=='shade':
        for j in range(3):M+=tube([((r+.02*sin(9*a+j*2))*cos(a),.20*(j-1)+.07*sin(3*a+j*2.1),r*sin(a)) for a in np.linspace(0,tau,120)],.075,('dark','main2','dark')[j],8,flat=1.4)
        for y in(-.30,.30):M+=ring(r+.02,.04,'steel',64,8).turn('x',pi/2).move(0,y,0)
    elif n=='lily':
        M+=ring(r,.10,'pearl',72,14,1.6).turn('x',pi/2)
        for i in range(2):M+=tube([((r+.14*cos(5*a+pi*i))*cos(a),.17*sin(5*a+pi*i),(r+.14*cos(5*a+pi*i))*sin(a)) for a in np.linspace(0,tau,150)],.030,'trim',7)
        for i in range(10):a=tau*i/10+.3;M+=ball(.05,'glow',12,9).move((r+.13)*cos(a),0,(r+.13)*sin(a))
    else:
        for y,w in((0,.16),):M+=Mesh().put(ring(r,.075,c,72,14),M=rot('x',pi/2)@np.diag([1,1,3.0]))
        for y in(-.23,.23):M+=ring(r+.02,.05,'trim',72,9).turn('x',pi/2).move(0,y,0)
        for i in range(12):a=tau*i/12;M+=gem(.06,.06,'glow',8,.03).turn('z',-pi/2).turn('y',-a).move((r+.08)*cos(a),0,(r+.08)*sin(a)) if n!='phoen' else leaf(bez((0,-.18,0),(0,.05,.02),(0,.34,.08),n=7),[.06,.12,.004],'main2',up=(0,0,-1),thick=.02,mid='trim').turn('y',a).move(-sin(a)*(r+.08),0,-cos(a)*(r+.08))
    M=M.turn('x',-.42)
    return M+fit(MOTIF[n]() if n!='roam' else coin(),{'roam':.42}.get(n,.74),(.0,-.32,-1.02))
S=lambda x:[c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in(int(x[i:i+2],16)/255 for i in(1,3,5))]+[1]
def mat(nm,col,met=0.,ro=.3,emit=0.,sss=0.,coat=0.,trans=0.):
    m=bpy.data.materials.new(nm);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];i=b.inputs;i['Base Color'].default_value=S(col);i['Metallic'].default_value=met;i['Roughness'].default_value=ro
    i['Coat Weight'].default_value=coat;i['Subsurface Weight'].default_value=sss;i['Subsurface Radius'].default_value=(.10,.12,.08);i['Transmission Weight'].default_value=trans;i['IOR'].default_value=1.55
    if emit:i['Emission Color'].default_value=S(col);i['Emission Strength'].default_value=emit
    return m
GOLD='#f0b64a'
#          main               main2              trim   steel   dark    glow    silk
LOOK={'cloud':(('#bfe8cf',0,.12,.7),('#8fd0ae',0,.15,.6),'#f2d08a','#dfe8f0','#17466e',('#35d08a',.5),'#2f7ab8'),
 'fiend':(('#8a0c1c',.7,.28,0),('#5c0814',.7,.3,0),'#d8963a','#c8c4cc','#15101a',('#ff2030',1.6),'#8a0c1c'),
 'lily':(('#fbf4ff',0,.18,.7),('#d4b8f4',0,.2,.6),'#ecd0a8','#e8e4f4','#7c58bc',('#8fd4ff',.8),'#b494e4'),
 'phoen':(('#d01c22',.75,.24,0),('#ff7a28',.8,.26,0),'#f6ba48','#ffe0b0','#3a0a10',('#ff8a1c',1.5),'#c01420'),
 'shade':(('#1c8c94',.8,.25,0),('#5a3aa8',.7,.3,0),'#a8bcc8','#dce8f4','#141a22',('#46e0ec',1.4),'#4a2a90'),
 'roam':(('#b05a28',0,.7,0),('#8a5a30',0,.5,0),'#caa050','#b8a888','#2c2420',('#ffd060',.6),'#a83a24')}
sc=bpy.context.scene
def stage():
    for o in list(bpy.data.objects):bpy.data.objects.remove(o)
    sc.render.engine='CYCLES';sc.cycles.samples=96;sc.cycles.use_denoising=True;sc.render.film_transparent=True;sc.render.resolution_x=sc.render.resolution_y=384;sc.view_settings.view_transform='Standard';sc.cycles.max_bounces=5
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;n=w.node_tree.nodes;l=w.node_tree.links;g=n.new('ShaderNodeTexGradient');t=n.new('ShaderNodeTexCoord');m=n.new('ShaderNodeMapping');m.inputs['Rotation'].default_value=(0,pi/2,0);r=n.new('ShaderNodeValToRGB')
    e=r.color_ramp;e.elements[0].color=(.05,.05,.10,1);e.elements[1].color=(.9,.95,1.1,1);q=e.elements.new(.45);q.color=(.30,.26,.34,1);q=e.elements.new(.55);q.color=(1.1,1.0,.9,1)
    s=n.new('ShaderNodeSeparateXYZ');a=n.new('ShaderNodeMapRange');a.inputs['From Min'].default_value=-1;l.new(t.outputs['Generated'],s.inputs[0]);l.new(s.outputs['Z'],a.inputs['Value']);l.new(a.outputs[0],r.inputs[0]);l.new(r.outputs[0],n['Background'].inputs[0]);n['Background'].inputs[1].default_value=.75
    for p,en,sz,c in(((-3,-5,5),420,2.2,(1,.95,.86)),((4,-3,1.5),170,1.2,(.75,.85,1)),((0,4,4),350,2.,(1,.9,.8))):
        d=bpy.data.lights.new('l','AREA');d.energy=en;d.size=sz;d.color=c;o=bpy.data.objects.new('l',d);sc.collection.objects.link(o);o.location=p;o.rotation_euler=(-__import__('mathutils').Vector(p)).to_track_quat('-Z','Y').to_euler()
    c=bpy.data.cameras.new('c');c.type='ORTHO';o=bpy.data.objects.new('c',c);sc.collection.objects.link(o);o.location=(0,-9,0);o.rotation_euler=(pi/2,0,0);sc.camera=o;return c
def show(m,n,path):
    cam=stage();L=LOOK[n];mm={}
    for k,q in zip(('main','main2'),L[:2]):mm[k]=mat(k,q[0],q[1],q[2],0,.35 if q[3] else 0,q[3])
    mm.update(trim=mat('t',L[2],1,.20),trim2=mat('t2',L[2],1,.42),steel=mat('s',L[3],1,.16),edge=mat('e','#ffffff',1,.12),dark=mat('d',L[4],.5,.25,0,0,.6),glow=mat('g',L[5][0],0,.06,L[5][1],0,1.,.25),pearl=mat('p','#fdf2f6',0,.14,0,.4,1.),wood=mat('w','#a8622c',0,.34,0,.1,.7),silk=mat('k',L[6],0,.55,.06))
    a,b=m.box();mid=(a+b)/2;cam.ortho_scale=max(b[0]-a[0],b[1]-a[1])*1.10
    for q in m.L:
        P=q['P']-mid;P=np.column_stack([P[:,0],P[:,2],P[:,1]]) # y up -> z up, the front to the eye
        me=bpy.data.meshes.new('m');me.from_pydata(P.tolist(),[],q['T'].tolist());me.validate();me.shade_smooth();o=bpy.data.objects.new('m',me);sc.collection.objects.link(o);o.data.materials.append(mm.get(q['col'],mm['trim']))
        w=o.modifiers.new('w','WELD');w.merge_threshold=1e-4;import bmesh
        bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free();me.set_sharp_from_angle(angle=.9)
    sc.render.filepath='/tmp/jw.png';bpy.ops.render.render(write_still=True)
    import cv2;cv2.imwrite(path,cv2.resize(cv2.imread('/tmp/jw.png',-1),(192,192),interpolation=cv2.INTER_AREA))
for n in(A or MOTIF):
    for k,f in(('ear',ear),('neck',neck),('ring',finger),('brace',brace)):show(f(n),n,OUT+'j_%s_%s.png'%(k,n))
