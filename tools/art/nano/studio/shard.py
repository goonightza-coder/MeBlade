"""Nano armour of blades: sharp plates that overlap on a slim black body, wings of crystal. usage: shard.py <style> <quality> <views>"""
from nano import *
import nano as N_
fs=lambda c:srgb(c) if isinstance(c,str) else np.asarray(c)
# ------------------------------------------------------------ stuff
def nodes(m):return m.node_tree.nodes,m.node_tree.links
def lacquer(name,col,shade,rough=.3,metal=.15,coat_=.6,lift=.0):
    """painted plate: its colour falls to a second one where it is turned away from the light above"""
    m=bpy.data.materials.new(name);m.use_nodes=True;n,l=nodes(m);b=n['Principled BSDF'];g=n.new('ShaderNodeNewGeometry');s=n.new('ShaderNodeVectorMath');s.operation='DOT_PRODUCT';s.inputs[1].default_value=(-.62,-.38,.68);l.new(g.outputs['True Normal'],s.inputs[0]);r=n.new('ShaderNodeMapRange');r.inputs[1].default_value=-.15;r.inputs[2].default_value=.62;l.new(s.outputs['Value'],r.inputs[0]);x=n.new('ShaderNodeMix');x.data_type='RGBA';l.new(r.outputs[0],x.inputs[0]);x.inputs[6].default_value=(*fs(shade),1);x.inputs[7].default_value=(*fs(col),1)
    v=x;l.new(x.outputs[2],b.inputs['Base Color'])
    if lift:l.new(x.outputs[2],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=lift
    b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal;b.inputs['Coat Weight'].default_value=coat_;b.inputs['Coat Roughness'].default_value=.06;return m
def crystal_(name,deep,mid,hot,power=.95,alpha=.90,tint=None):
    """glass full of light: dark at the root, bright facets, a trace of another colour; uses the attribute 'lu' (0 root .. 1 tip)"""
    m=bpy.data.materials.new(name);m.use_nodes=True;n,l=nodes(m);b=n['Principled BSDF'];g=n.new('ShaderNodeNewGeometry');a=n.new('ShaderNodeAttribute');a.attribute_name='lu'
    b2=n.new('ShaderNodeAttribute');b2.attribute_name='lv';b3=n.new('ShaderNodeAttribute');b3.attribute_name='li';cb=n.new('ShaderNodeCombineXYZ')
    m1=n.new('ShaderNodeMath');m1.operation='MULTIPLY';m1.inputs[1].default_value=2.6;l.new(a.outputs['Fac'],m1.inputs[0]);m2=n.new('ShaderNodeMath');m2.operation='MULTIPLY_ADD';l.new(b2.outputs['Fac'],m2.inputs[0]);m2.inputs[1].default_value=1.5;l.new(m1.outputs[0],m2.inputs[2]);l.new(m1.outputs[0],cb.inputs[0]);l.new(m2.outputs[0],cb.inputs[1]);l.new(b3.outputs['Fac'],cb.inputs[2])
    vo=n.new('ShaderNodeTexVoronoi');vo.inputs['Scale'].default_value=1.35;l.new(cb.outputs[0],vo.inputs['Vector']);sp=n.new('ShaderNodeSeparateColor');l.new(vo.outputs['Color'],sp.inputs[0])
    ma=n.new('ShaderNodeMath');ma.operation='MULTIPLY_ADD';l.new(sp.outputs[0],ma.inputs[0]);ma.inputs[1].default_value=.42;mu=n.new('ShaderNodeMath');mu.operation='MULTIPLY_ADD';l.new(a.outputs['Fac'],mu.inputs[0]);mu.inputs[1].default_value=.62;mu.inputs[2].default_value=.0;l.new(mu.outputs[0],ma.inputs[2])
    r=n.new('ShaderNodeValToRGB');e=r.color_ramp.elements;e[0].position=.16;e[0].color=(*fs(deep),1);e[1].position=1.;e[1].color=(*fs(hot),1);k=e.new(.55);k.color=(*fs(mid),1);l.new(ma.outputs[0],r.inputs[0]);out=r.outputs[0]
    if tint:
        no=n.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=2.6;l.new(g.outputs['Position'],no.inputs['Vector']);q=n.new('ShaderNodeMapRange');q.inputs[1].default_value=.52;q.inputs[2].default_value=.72;q.inputs[4].default_value=.75;l.new(no.outputs['Fac'],q.inputs[0]);x=n.new('ShaderNodeMix');x.data_type='RGBA';l.new(q.outputs[0],x.inputs[0]);l.new(out,x.inputs[6]);x.inputs[7].default_value=(*fs(tint),1);out=x.outputs[2]
    l.new(out,b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=power;b.inputs['Base Color'].default_value=(*fs(deep)*.5,1);b.inputs['Roughness'].default_value=.08;b.inputs['Coat Weight'].default_value=1.;b.inputs['Alpha'].default_value=alpha;return m
def inkmat():
    m=bpy.data.materials.new('ink');m.use_nodes=True;n,l=nodes(m);n.clear();o=n.new('ShaderNodeOutputMaterial');g=n.new('ShaderNodeNewGeometry');t=n.new('ShaderNodeBsdfTransparent');e=n.new('ShaderNodeEmission');e.inputs[0].default_value=(.004,.004,.012,1);x=n.new('ShaderNodeMixShader');lp=n.new('ShaderNodeLightPath');q=n.new('ShaderNodeMath');q.operation='SUBTRACT';l.new(lp.outputs['Is Camera Ray'],q.inputs[0]);l.new(g.outputs['Backfacing'],q.inputs[1]);q.use_clamp=True;l.new(q.outputs[0],x.inputs[0]);l.new(t.outputs[0],x.inputs[1]);l.new(e.outputs[0],x.inputs[2]);l.new(x.outputs[0],o.inputs[0]);return m
def stuff2(st):
    global MT_D
    EDGE[0]=st.get('edge')
    gl=st['glow'];N_.stuff(st['A'],st['B'],st['C'],gl,gp=st.get('gp',1.9));w_=np.clip(srgb(gl)*.45+.55,0,1)
    MT_D=lacquer('suit','#12131c','#06070d',.42,.4,.2);MT.update(A=lacquer('A',st['A'],st['Ash'],.34,.05,.45,.03),A2=lacquer('A2',st.get('A2',st['A']),st.get('A2sh',st['Ash']),.36,.15,.4,.02),D=lacquer('D',st.get('D','#3c4058'),st.get('Dsh','#0b0c18'),.30,.55,.55),S=lacquer('S',st['A'],st['Ash'],.25,.4,.8),B=lacquer('B',st['B'],st['Bsh'],.2,.5,1.,.25),C=lacquer('C',st['C'],st['Csh'],.18,1.,.3),X=crystal_('X',*st['X'],tint=st.get('tint')),Xs=crystal_('Xs',*st['X'],power=1.35,alpha=1.),ink=inkmat(),S2=lacquer('S2','#8a8ca6','#26263c',.25,.8,.4),ink2=mat('ink2',srgb('#10101c'),rough=.6),suit=MT_D,W=glowmat('W',w_,st.get('gp',1.9)*.62),eye=glowmat('eye',srgb(gl),2.4))
# ------------------------------------------------------------ shapes
FLAT=[True]
LI=[0.];EDGE=[None]
def solid(P,T,mt,ink=.0011,bev=.0012,lu=None):
    """a closed body with flat faces, a fine bevel and a dark line round it"""
    SUBN[0]+=1;P=np.asarray(P,float);o=mesh('sh',P,T,[MT[mt],MT['ink']],False,**({'lu':lu,'lv':np.tile([1.,.1,-1.,.1],len(lu)//4),'li':np.full(len(lu),LI[0])} if lu is not None else {}));LI[0]+=3.7
    import bmesh
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(o.data);bm.free()
    if bev:q=o.modifiers.new('b','BEVEL');q.width=bev;q.segments=1;q.limit_method='ANGLE';q.angle_limit=.5
    if ink:q=o.modifiers.new('i','SOLIDIFY');q.thickness=ink;q.offset=1;q.use_flip_normals=True;q.material_offset=1;q.use_rim=False;q.use_even_offset=False
    return o
def skinplate(X,out,mt,th=.0045,**k):
    """a sheet of corner points (rows x columns x 3) with the way outwards at each; made a closed body"""
    n,m=X.shape[:2];Y=X+out*th;i=np.arange(n*m).reshape(n,m);k_=n*m;T=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4);F=[T+k_,T[:,::-1]]
    for a in(i[0],i[-1],i[:,0],i[:,-1]):F.append(np.stack([a[:-1],a[1:],a[1:]+k_,a[:-1]+k_],-1))
    return solid(np.vstack([X.reshape(-1,3),Y.reshape(-1,3)]),np.vstack(F),mt,**k)
def outward(X,A,u):
    d=X-A;d=d-(d@u)[...,None]*u;return unit(d)
def leaf(P,w,n,mt='A',th=.35,edge=None,er=.0013,k=None,prof=None,side=None,core=None,ink=.0011,flip=0,cut=True):
    """a dagger along a way: straight edges that break at different heights, a ridge before and behind"""
    if EDGE[0] and edge=='G' and mt in('A','A2'):edge=EDGE[0];er*=1.7
    P=np.asarray(P,float);C0=spl(P,41) if len(P)>2 else P[0]+(P[1]-P[0])*np.linspace(0,1,41)[:,None];u0=np.linspace(0,1,41);d=C0[-1]-C0[0]
    if prof:pL=pR=prof
    else:pL,pR=([0,.20,.46,1.],[.34,1.,.80,.0]),([0,.12,.62,1.],[.30,.62,.80,.0])
    out=(P[-1]-P[0])[0];fl=(out<0) if not flip else flip<0
    if fl:pL,pR=pR,pL
    t=np.unique(np.r_[pL[0],pR[0],([.33,.78] if len(P)>2 else [])]);t=t if k is None else np.unique(np.r_[t,np.linspace(0,1,k)]);t=t[np.r_[True,np.diff(t)>.03]];t[-1]=1.;k=len(t);C=np.column_stack([np.interp(t,u0,C0[:,q]) for q in range(3)]);T0=unit(np.gradient(C0,axis=0));T_=unit(np.column_stack([np.interp(t,u0,T0[:,q]) for q in range(3)]));n=np.asarray(n,float);nn=unit(n-T_*(T_@n)[:,None]);sd=np.cross(T_,nn)
    a=np.maximum(w*np.interp(t,*pL),.0005);b=np.maximum(w*np.interp(t,*pR),.0005);h=np.maximum(a,b)*th;m=(side if side is not None else .22)*(a-b)
    V_=np.stack([C+sd*a[:,None],C+nn*h[:,None]+sd*m[:,None],C-sd*b[:,None],C-nn*(h*.7)[:,None]+sd*m[:,None]],1);i=np.arange(k*4).reshape(k,4);j=np.roll(i,-1,1);F=np.stack([i[:-1],j[:-1],j[1:],i[1:]],-1).reshape(-1,4);F=np.vstack([F,i[0][None],i[-1][None]]);solid(V_.reshape(-1,3),F,mt,ink=ink,lu=np.repeat(t,4))
    if edge:
        for q,wd in((1,a),(-1,b)):tube((C+q*sd*wd[:,None])[1:],np.linspace(er,er*.6,k-1),edge)
    if core:tube((C+nn*(h*1.03)[:,None]+sd*m[:,None])[1:-1],np.linspace(er*1.2,er*.4,k-2),core)
    if cut and w>.024 and mt in('A','A2'): # a second, smaller plate laid on the first
        r=(t>.10)&(t<.72);
        if r.sum()>=2:
            q=np.linspace(.12,.66,4);ii=lambda v:np.column_stack([np.interp(q,t,v[:,z]) for z in range(3)]);f_=np.array([.15,.62,.5,.02])[:,None];L_=ii(C)+(ii(C+sd*a[:,None])-ii(C))*f_;R__=ii(C+nn*h[:,None]+sd*m[:,None]);o_=ii(nn);tube(ii(C)*.0+(ii(C+nn*h[:,None]+sd*m[:,None])*.42+ii(C+sd*a[:,None])*.58)+o_*.0006,[.0002,.0011,.0011,.0002],'ink2');tube((ii(C+nn*h[:,None]+sd*m[:,None])*.42+ii(C-sd*b[:,None])*.58)+o_*.0006,[.0002,.0009,.0009,.0002],'ink2')
    return C,sd,nn,np.maximum(a,b)
class Surf:
    """where the armour lies: s metres down, phi round, add above the skin"""
    def __init__(s,at,r0,axis,u):s.at=at;s.r0=r0;s.A=axis;s.u=u
def strip(S,pts,hw,add,mt='A',ridge=.007,th=.0045,edge=None,k=5,off=.010,glow=None):
    """a pointed plate along a way (s,phi) on the body"""
    p=np.asarray(pts,float);q=np.column_stack([p[:,0],p[:,1]*S.r0]);u=np.linspace(0,1,k);C=spl(q,k) if len(q)>2 else q[0]+(q[1]-q[0])*u[:,None];t=np.linspace(0,1,len(hw));h=np.maximum(np.interp(u,t,hw),.0008);ad=np.interp(u,np.linspace(0,1,len(add)),add)+off;T_=unit(np.gradient(C,axis=0));Nn=np.column_stack([-T_[:,1],T_[:,0]]);X=np.zeros((k,3,3))
    for i in range(k):
        for j,(a,b) in enumerate(((-1,0),(.05,ridge*min(1,h[i]/.012)),(1,0))):c=C[i]+Nn[i]*h[i]*a;X[i,j]=S.at(c[0],c[1]/S.r0,ad[i]+b)
    O=outward(X,S.A,S.u);skinplate(X,O,mt,th)
    if edge:
        for j in(0,2):tube(X[:,j]+O[:,j]*th,np.linspace(.0013,.0008,k),edge)
    if glow:tube((X[:,1]+O[:,1]*(th+.0006))[1:-1],np.linspace(.0018,.0008,k-2),glow)
def vee(S,s0,phi0,span,rise,hw,flare=.02,mt='A',tip=0.,edge=None,off=.010,ridge=.007,glow=None):
    """two of them that meet in a point: a chevron whose ends rise and leave the body"""
    for g in(-1,1):strip(S,[(s0+tip,phi0),(s0-rise*.42,phi0+g*span*.50),(s0-rise,phi0+g*span)],[hw*.95,hw,.0008],[.004,.004,flare],mt,ridge,edge=edge,off=off,glow=glow)
def sheet(S,rows,cols,mt='D',off=.004,th=.005,ck=None):
    """black muscle plate: rows (s, add[, shift of every column]), cols: phi"""
    ck=ck or[0]*len(cols);X=np.array([[S.at(r[0]+(r[2][j] if len(r)>2 else 0),q,off+r[1]+ck[j]) for j,q in enumerate(cols)] for r in rows]);skinplate(X,outward(X,S.A,S.u),mt,th)
def limbS(F,a,b,g,names,r0):
    Q=Tube(F,a,b,g,names[:1] if getattr(F,'air',False) else names);c={}
    def at(s,phi,add):
        k=(round(s,3),round(phi,2))
        if k not in c:c[k]=Q.skin(s/Q.L,phi)
        return Q.A+Q.u*s+(math.cos(phi)*Q.fr+math.sin(phi)*Q.e)*(c[k]+add)
    S=Surf(at,r0,Q.A,Q.u);S.L=Q.L;return S
def torsoS(F,st):
    X,Y,Z=F.P.T;hz,nz=F.hz,F.neck[2];fem=st['fem'];tq=(w(F,'torso')>.6)&(np.abs(X)<.05);zs=np.linspace(hz-.05,nz,24);ys=np.array([(lambda q:(q.min()+q.max())/2 if len(q)>4 else F.neck[1])(Y[tq&(np.abs(Z-z)<.02)]) for z in zs]);c={}
    def at(s,phi,add):
        z=nz-s;d=V3(math.sin(phi),-math.cos(phi),0);a0=V3(0,np.interp(z,zs,ys),z);k=(round(s,3),round(phi,2))
        if k not in c:
            v=[]
            for dz in(-.008,0,.008):h=F.bvh.ray_cast(M.Vector((a0+V3(0,0,dz)).tolist()),M.Vector(d.tolist()));v.append(h[3] if h[0] is not None else .12)
            c[k]=min(np.median(v),.128 if fem else .152)
        return a0+d*(c[k]+add)
    S=Surf(at,.115,V3(0,F.neck[1]+.01,0),V3(0,0,1.));S.H=nz-hz;return S
# ------------------------------------------------------------ the armour
def legs2(F,st):
    for sd,g in S_:
        U=limbS(F,'J_Bip_%s_UpperLeg'%sd,'J_Bip_%s_LowerLeg'%sd,g,('ul'+sd,'ll'+sd),.075);H=limbS(F,'J_Bip_%s_LowerLeg'%sd,'J_Bip_%s_Foot'%sd,g,('ll'+sd,'ul'+sd),.055);L=U.L;K_=H.L;kn=F.J['J_Bip_%s_LowerLeg'%sd];an=F.J['J_Bip_%s_Foot'%sd];hot=st.get('hot','G')
        with part('thi'+sd):
            sheet(U,[(.07,.0,[.05,0,-.02]),(.17,.010),(.29,.010),(L*.90,.0)],[-.95,-.15,.62],ck=[0,.010,0]);sheet(U,[(.02,.0,[.02,0,.03]),(.15,.010),(.28,.007),(L*.88,-.002)],[.70,1.35,2.05],ck=[0,.008,0]);sheet(U,[(.12,0),(.22,.006),(L*.88,0)],[2.15,2.8,3.5,4.2]);sheet(U,[(.14,-.004),(.24,.0),(L*.85,-.002)],[-1.0,-1.5,-2.0])
            strip(U,[(-.01,1.55),(.10,.95),(.24,.28),(.33,.02)],[.004,.028,.026,.0008],[.018,.012,.008,.004],'A',off=.014);strip(U,[(.10,1.9),(.20,1.35),(.32,.75),(.40,.45)],[.0008,.026,.022,.0008],[.030,.012,.008,.004],'A',off=.013)
            strip(U,[(.10,-.75),(.19,-.42),(.30,-.22)],[.0008,.020,.0008],[.008,.010,.006],'A2',off=.012);strip(U,[(.09,.62),(.18,.30),(.27,-.12)],[.0008,.013,.0008],[.006,.008,.004],'Xs',off=.012);strip(U,[(.20,1.75),(.30,1.15),(.38,.90)],[.0008,.010,.0008],[.004,.006,.004],'Xs',off=.010)
            for a_,b_,c_ in(((.07,.45),(.17,-.10),(.29,-.55)),((.13,-.95),(.24,-1.05),(.33,-.75))):tube(spl([U.at(q[0],q[1],.0165) for q in(a_,b_,c_)],14),np.linspace(.0016,.0008,14),'G')
            if st.get('gold'):strip(U,[(.05,1.42),(.16,.92),(.30,.32)],[.0008,.007,.0008],[.022,.022,.012],'C',off=.018,ridge=.004)
            strip(U,[(.045,-1.15),(.11,-.70),(.20,-.12)],[.0008,.017,.0008],[.010,.010,.006],'A',off=.013)
            for m_ in(1,-1):strip(U,[(.06,3.14+m_*1.0),(.17,3.14+m_*.55),(.30,3.14+m_*.06)],[.0008,.022,.004],[.020,.010,.006],'A',off=.012);strip(U,[(.20,3.14+m_*.95),(.29,3.14+m_*.5),(.39,3.14+m_*.05)],[.0008,.016,.003],[.016,.010,.006],'A2' if m_>0 else 'Xs',off=.011)
            strip(U,[(.16,2.6),(.26,2.2),(.36,1.7)],[.0008,.020,.0008],[.016,.010,.004],'A',off=.010)
        with part('kne'+sd):
            fy=min(U.at(L*.97,0,0)[1],H.at(.02,0,0)[1]);c=V3(kn[0],fy-.018,kn[2])
            vee(U,L*.99,0,1.35,.105,.026,.040,'A',tip=.022,off=.024,ridge=.012);vee(H,.030,0,1.15,.055,.012,.016,'Xs',tip=.018,off=.022);leaf([c+V3(0,-.004,.050),c+V3(0,-.012,.010),c+V3(0,-.004,-.055)],.019,(0,-1,.1),'Xs' if not st.get('gold') else 'C',.6,edge=hot)
            leaf([kn+V3(g*.040,-.030,-.030),kn+V3(g*.072,-.035,.055),kn+V3(g*.085,-.012,.165)],.026,(g*.75,-1,.1),'A',.4,edge=hot);leaf([kn+V3(-g*.036,-.028,-.020),kn+V3(-g*.056,-.030,.040),kn+V3(-g*.056,-.012,.105)],.017,(-g*.6,-1,.1),'A2',.4)
        with part('shi'+sd):
            sheet(H,[(.04,.0),(.12,.008),(.25,.006),(K_*.92,.002)],[-1.0,-.05,.95],ck=[0,.012,0]);sheet(H,[(.05,.004),(.14,.018),(.26,.008),(K_*.92,0)],[1.05,1.9,2.7,3.5]);sheet(H,[(.05,.0),(.14,.012),(.26,.006),(K_*.92,0)],[3.5,4.2,5.2])
            strip(H,[(.035,.02),(.16,.10),(.30,.02),(K_*.93,-.02)],[.010,.017,.012,.0008],[.012,.014,.012,.010],'A',off=.014,ridge=.010)
            strip(H,[(.02,1.95),(.12,1.45),(.23,.75),(.31,.42)],[.0008,.026,.020,.0008],[.044,.018,.010,.004],'A',off=.013);strip(H,[(.06,-1.9),(.14,-1.35),(.24,-.72),(.31,-.42)],[.0008,.020,.016,.0008],[.028,.014,.010,.004],'A',off=.012)
            strip(H,[(.17,1.75),(.25,1.2),(.36,.55)],[.0008,.018,.0008],[.030,.012,.006],'A2',off=.014);strip(H,[(.10,.95),(.19,.62),(.28,.34)],[.0008,.010,.0008],[.004,.006,.004],'Xs',off=.011);strip(H,[(.12,-.95),(.20,-.62),(.28,-.34)],[.0008,.009,.0008],[.004,.006,.004],'Xs',off=.011)
            vee(H,K_*.99,0,1.55,.105,.022,.036,'A',tip=.030,off=.018,ridge=.010);vee(H,K_*.90,0,1.35,.085,.010,.022,hot and 'Xs',tip=.02,off=.018)
            if st.get('gold'):strip(H,[(.04,1.7),(.14,1.18),(.27,.48)],[.0008,.006,.0008],[.036,.026,.014],'C',off=.018,ridge=.004)
            for m_ in(1,-1):strip(H,[(.02,3.14+m_*1.05),(.11,3.14+m_*.6),(.22,3.14+m_*.05)],[.0008,.022,.004],[.034,.014,.008],'A',off=.013);strip(H,[(.17,3.14+m_*1.1),(.25,3.14+m_*.6),(.37,3.14+m_*.05)],[.0008,.017,.003],[.026,.012,.008],'A',off=.012)
            tube([H.at(s_,3.14,.020) for s_ in np.linspace(.23,.36,6)],.0016,'G')
            leaf([H.at(.09,2.3,.006),H.at(.10,2.3,.050),H.at(-.02,2.2,.120)],.024,V3(g,.3,.1),'A',.4,edge=hot)
        with part('foot'+sd):
            an0=an;fly_=getattr(F,'air',False);an=V3(an0[0],an0[1],.150) if fly_ else an0;had=set(bpy.data.objects)
            f=V3(0,-1,0) if fly_ else F.J['J_Bip_%s_ToeBase'%sd]-an;f=unit(V3(f[0],f[1],0)) if abs(f[0])+abs(f[1])>.01 else V3(0,-1,0);f=unit(f+V3(g*.10,0,0));r=V3(-f[1],f[0],0)*g;r=r if r[0]*g>0 else -r;p=lambda a,b,z:V3(an[0],an[1],0)+f*a+r*b+V3(0,0,z) # along, outward, up
            for q,(b,L_,W_) in enumerate(((1,.170,.022),(-1,.115,.017))):leaf([p(-.01,b*.030,an[2]-.060),p(-.02,b*.054,an[2]),p(-.055,b*.082,an[2]-.05+L_)],W_,f*.7+r*b,'A',.4,edge=hot)
            leaf([p(-.045,.020,an[2]-.06),p(-.075,.030,an[2]-.0),p(-.12,.045,an[2]+.09)],.018,r,'Xs',.4)
            a_=[-.060,-.02,.045,.115,.185,.250,.300];hw=[.026,.036,.044,.050,.042,.024,.001];tp=[.105,.135,.112,.078,.050,.028,.008];sh_=[.055,.062,.050,.036,.026,.016,.006];bz=[.034,.030,.016,.004,.002,.002,.004]
            X=np.array([[p(a,-h,b),p(a,-h*.92,s_),p(a,-h*.35,t_*.96),p(a,0,t_),p(a,h*.35,t_*.96),p(a,h*.92,s_),p(a,h,b)] for a,h,t_,s_,b in zip(a_,hw,tp,sh_,bz)]);i=np.arange(49).reshape(7,7);j=np.roll(i,-1,1);solid(X.reshape(-1,3),np.stack([i[:-1],j[:-1],j[1:],i[1:]],-1).reshape(-1,4),'D')
            top=lambda a,o=.006:np.interp(a,a_,tp)+o;up=f*.45+V3(0,0,1)
            for b in(-1,1):leaf([p(.060,b*.026,top(.060)-.012),p(.170,b*.030,top(.170)-.010),p(.318,b*.004,.010)],.026,up+r*b*.7,'A',.35,flip=b*g);leaf([p(.000,b*.046,.066),p(.090,b*.058,.046),p(.225,b*.036,.018)],.016,r*b+V3(0,0,.5),'A2' if b>0 else 'Xs',.4)
            leaf([p(.028,0,top(.028)+.012),p(.085,0,top(.085)+.010),p(.170,0,top(.170)+.008)],.024,up,'A',.45,edge=hot);leaf([p(.13,0,top(.13)),p(.19,0,top(.19)+.004),p(.27,0,top(.27))],.008,up,'Xs',.6)
            leaf([p(-.050,0,.090),p(-.080,0,.050),p(-.086,0,.0)],.020,-f,'D',.8,prof=([0,.3,1],[.8,1.,.35]));leaf([p(-.055,0,.075),p(-.100,0,.11),p(-.135,0,.19)],.017,-f,'A',.5,edge=hot)
            if fly_:
                u=unit(an0-kn);k0=V3(0,0,-1.);Rm=M.Vector(k0.tolist()).rotation_difference(M.Vector(u.tolist())).to_matrix().to_4x4()@M.Matrix.Rotation(math.radians(38),4,'X');m_=M.Matrix.Translation(an0.tolist())@Rm@M.Matrix.Translation((-an).tolist())
                for o in set(bpy.data.objects)-had:o.matrix_world=m_@o.matrix_world
def arms2(F,st):
    hot='G'
    for sd,g in S_:
        U=limbS(F,'J_Bip_%s_UpperArm'%sd,'J_Bip_%s_LowerArm'%sd,g,('ua'+sd,'la'+sd),.042);H=limbS(F,'J_Bip_%s_LowerArm'%sd,'J_Bip_%s_Hand'%sd,g,('la'+sd,'ua'+sd),.036);o=1.35;L=U.L;K_=H.L
        with part('uarm'+sd):
            sheet(U,[(.07,0),(.13,.010),(L*.92,0)],[-.25,.45,1.2],ck=[0,.006,0]);sheet(U,[(.07,0),(.13,.012),(L*.92,0)],[1.25,2.0,2.8,3.6]);sheet(U,[(.09,0),(.14,.004),(L*.90,0)],[-.3,-1.0,-1.8,-2.6])
            strip(U,[(.06,2.2),(.13,1.5),(.21,.8)],[.0008,.017,.0008],[.020,.010,.004],'A',off=.012);strip(U,[(.09,1.2),(.15,.75),(.21,.25)],[.0008,.009,.0008],[.006,.008,.004],'Xs',off=.010)
        with part('uarm'+sd):tube(spl([U.at(q[0],q[1],.0155) for q in((.08,.75),(.14,.35),(.20,.05))],12),np.linspace(.0014,.0008,12),'G');tube(spl([U.at(q[0],q[1],.0165) for q in((.08,1.9),(.14,2.3),(.21,2.5))],12),np.linspace(.0014,.0008,12),'G')
        with part('elb'+sd):
            e=F.J['J_Bip_%s_LowerArm'%sd];bk=unit(e-(F.J['J_Bip_%s_UpperArm'%sd]+F.J['J_Bip_%s_Hand'%sd])/2+V3(g*.02,.05,.0));up=unit(F.J['J_Bip_%s_UpperArm'%sd]-e);leaf([e+bk*.020-up*.04,e+bk*.050,e+bk*.085+up*.085],.017,np.cross(bk,up),'A',.5,edge=hot)
        with part('farm'+sd):
            sheet(H,[(.02,.0),(.08,.012),(.16,.008),(K_*.94,.0)],[o-1.0,o,o+1.0],ck=[0,.006,0]);sheet(H,[(.03,.0),(.08,.008),(K_*.94,0)],[o+1.1,o+1.9,o+2.7]);sheet(H,[(.03,.0),(.08,.006),(K_*.94,0)],[o-1.1,o-1.9,o-2.8])
            strip(H,[(K_*.98,o-.15),(.14,o+.05),(.05,o+.15),(-.075,o+.2)],[.004,.022,.020,.0008],[.008,.020,.030,.060],'A',off=.014,ridge=.010,edge=None);strip(H,[(K_*.93,o-.55),(.13,o-.75),(.035,o-1.0)],[.004,.017,.0008],[.006,.014,.030],'A',off=.012);strip(H,[(K_*.93,o+.5),(.15,o+.85),(.06,o+1.2)],[.004,.016,.0008],[.006,.014,.034],'A2',off=.012)
            strip(H,[(K_*.80,o-.38),(.10,o-.40),(.02,o-.42)],[.0008,.007,.0008],[.006,.012,.012],'Xs',off=.014);leaf([H.at(K_*.62,o+.1,.034),H.at(.08,o+.15,.060),H.at(-.03,o+.2,.112)],.017,H.at(.1,o,.1)-H.at(.1,o,0),'Xs',.35,edge='W',er=.0013)
            vee(H,K_*1.0,o,1.1,.040,.012,.016,'A',tip=.020,off=.016)
            if st.get('gold'):strip(H,[(K_*.9,o-.28),(.12,o-.30),(-.01,o-.25)],[.0008,.005,.0008],[.014,.026,.034],'C',off=.016,ridge=.004)
def torso2(F,st):
    S=torsoS(F,st);fem=st['fem'];nz,hz=F.neck[2],F.hz;H=S.H;hot='G';F.S=S
    with part('chest'):
        for g in(-1,1):
            sheet(S,[(.045,.006,[-.004,0,0]),(.100,.022),(.150,.028),(.190,.010,[.012,-.004,-.020])],[g*.05,g*.55,g*1.10],ck=[.004,.004,-.004])
            strip(S,[(.196,g*.02),(.130,g*.42),(.070,g*.85),(.018,g*1.22)],[.020,.034,.026,.0008],[.034,.034,.034,.050],'A',off=.014,ridge=.012);strip(S,[(.235,g*.03),(.190,g*.45),(.140,g*.95),(.095,g*1.30)],[.012,.020,.016,.0008],[.022,.026,.024,.036],'A',off=.012,ridge=.008)
            strip(S,[(.205,g*.05),(.155,g*.50),(.105,g*1.0)],[.004,.009,.0008],[.030,.032,.026],'Xs',off=.012,ridge=.004,glow='G');strip(S,[(.110,g*.10),(.070,g*.42),(.040,g*.85)],[.010,.014,.0008],[.022,.018,.014],'A2',off=.012)
            if st.get('gold'):strip(S,[(.150,g*.06),(.095,g*.42),(.040,g*.90)],[.004,.008,.0008],[.044,.044,.046],'C',off=.018,ridge=.004)
    with part('core'):
        a=S.at(.095,0,.052);b=S.at(.150,0,.066);c=S.at(.255,0,.040);leaf([a,b,c],.026,(0,-1,.1),'Xs',.55,edge='W',er=.0018,prof=([0,.35,1],[.5,1.,0.]))
        for g in(-1,1):leaf([S.at(.150,g*.05,.056),S.at(.105,g*.24,.058),S.at(.065,g*.50,.052)],.011,(0,-1,.1),'Xs',.5,edge='W',er=.0013)
    with part('belly'):
        for i in range(3):
            s0=.235+(H-.30)*i/3
            for g in(-1,1):sheet(S,[(s0,.006,[.010,0,-.012]),(s0+.026,.013,[.010,0,-.012]),(s0+(H-.30)/3-.004,.005,[.012,0,-.012])],[g*.03,g*.38,g*.72],off=.003)
        tube([S.at(s_,0,.012) for s_ in np.linspace(.25,H-.07,8)],.0018,'G')
    with part('ribs'):
        for g in(-1,1):
            sheet(S,[(.20,.004,[.0,-.02,-.02]),(.26,.010),(.33,.006),(H-.05,.002)],[g*.80,g*1.35,g*2.0])
            strip(S,[(.170,g*1.75),(.250,g*1.30),(.330,g*.80),(H-.035,g*.46)],[.0008,.022,.018,.0008],[.030,.016,.010,.010],'A',off=.012,ridge=.008);strip(S,[(.240,g*2.0),(.310,g*1.55),(H-.04,g*.98)],[.0008,.017,.0008],[.020,.012,.010],'A2',off=.011);strip(S,[(.215,g*1.30),(.290,g*.82),(.350,g*.50)],[.0008,.006,.0008],[.006,.008,.006],'Xs',off=.010,ridge=.003)
            strip(S,[(H-.09,g*.95),(H-.02,g*.62),(H+.045,g*.20)],[.0008,.017,.0008],[.020,.016,.010],'A',off=.012)
            strip(S,[(.255,g*.78),(.300,g*.42),(.335,g*.05)],[.0008,.009,.003],[.010,.012,.012],'A2',off=.010)
    with part('back'):
        for g in(-1,1):
            sheet(S,[(.045,.004),(.12,.014),(.21,.012),(H-.05,.002)],[g*2.0,g*2.5,g*3.08]);strip(S,[(.03,g*1.95),(.12,g*2.35),(.24,g*2.95)],[.0008,.026,.0008],[.026,.014,.012],'A',off=.013);strip(S,[(.16,g*1.95),(.24,g*2.4),(.36,g*3.0)],[.0008,.020,.0008],[.020,.010,.010],'A',off=.012);strip(S,[(.27,g*2.2),(.33,g*2.6),(.42,g*3.05)],[.0008,.015,.0008],[.014,.008,.010],'A2',off=.011)
        b=back_y(F);c=V3(0,b+.052,nz-.135);lathe([(0,-.03),(.050,-.03),(.060,-.018),(.060,.0),(.050,.010),(.043,.010),(.040,.002),(0,.002)],'D',c,(0,1,0));torus(c+V3(0,.012,0),(0,1,0),.046,.0050,MT['C' if st.get('gold') else 'A'],k=48);torus(c+V3(0,.010,0),(0,1,0),.036,.0028,MT['W'],k=48);ball(c+V3(0,.004,0),.027,MT['Xs'],(1,.35,1))
        for i in range(6):
            a=i*tau/6+tau/12;d=V3(math.cos(a),0,math.sin(a));leaf([c+d*.052,c+d*.075+V3(0,.010,0),c+d*.125],.015,(0,1,0),'A' if i%2 else 'Xs',.5)
    with part('pelvis'):
        gp=(w(F,'torso','ulL','ulR')-.6)*.1;X,Y,Z=F.P.T;aX=np.abs(X);yc=F.neck[1]
        shell(F,rmin([Z-(hz-.075+.95*aX),(hz+.075-.10*aX)-Z,gp]),MT['D'],.008,.005,5)
        rx,ry,yy=hips_(F);f=V3(0,yy-ry-.020,hz+.045);leaf([f+V3(0,-.010,.035),f+V3(0,-.030,-.035),f+V3(0,-.004,-.155)],.034,(0,-1,.1),'A',.5,prof=([0,.35,1],[.7,1.,0.]));leaf([f+V3(0,-.026,.030),f+V3(0,-.046,-.015),f+V3(0,-.034,-.075)],.013,(0,-1,.1),'Xs',.5,edge='W',er=.0013)
        for g in(-1,1):
            q=lambda x,y,z:V3(g*x,yy+y,hz+z)
            leaf([f+V3(g*.012,-.008,-.010),f+V3(g*.055,-.010,.022),f+V3(g*.125,.020,.075)],.019,(g*.2,-1,.1),'A',.5);leaf([f+V3(g*.020,-.002,-.040),f+V3(g*.060,.0,-.018),f+V3(g*.110,.024,.020)],.012,(g*.2,-1,.1),'Xs',.5)
            leaf([q(rx-.010,-.045,-.050),q(rx+.030,-.035,.020),q(rx+.105,-.010,.115)],.030,(g*.8,-1,.1),'A',.45,edge=hot);leaf([q(rx-.0,.005,-.080),q(rx+.040,.015,-.015),q(rx+.125,.030,.050)],.026,(g,-.5,.1),'A2',.45);leaf([q(rx+.005,-.040,.030),q(rx+.040,-.020,-.060),q(rx+.050,.0,-.200)],.034,(g,-.5,.1),'A',.4,edge=hot,prof=([0,.3,.6,1],[.6,1,.8,0]));leaf([q(rx+.005,.050,.030),q(rx+.050,.070,-.070),q(rx+.085,.105,-.260)],.032,(g,.2,.1),'X',.3,edge='W',er=.0014)
def shoulders2(F,st):
    for sd,g in S_:
        c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.012,0,.012);q=lambda x,y,z:c+V3(g*x,y,z)
        with part('sho'+sd):
            rows=[(-.055,.050,.040),(.010,.082,.062),(.070,.066,.068),(.098,.005,.060),(.090,-.055,.030)];X=np.array([[q(x-.018*abs(k)**2,k*d,z-.030*abs(k)**1.6) for k in(-1,-.5,0,.5,1)] for x,z,d in rows]);skinplate(X,unit(X-(c-V3(g*.03,0,.03))),'D',.006)
            leaf([q(-.040,-.052,.030),q(.050,-.066,.050),q(.165,-.030,.110)],.036,(g*.15,-1,.25),'A',.42,edge='G');leaf([q(-.010,-.060,-.005),q(.070,-.062,.0),q(.170,-.025,.030)],.027,(g*.2,-1,.1),'A',.42,edge='G');leaf([q(.030,-.058,-.045),q(.080,-.048,-.055),q(.140,-.012,-.050)],.022,(g*.3,-1,-.1),'A2',.45)
            leaf([q(-.030,.0,.070),q(.060,.004,.105),q(.215,.030,.215)],.036,(0,-.55,1),'A',.38,edge='G');leaf([q(-.055,.010,.075),q(-.005,.020,.145),q(.055,.060,.275)],.030,(g*.4,-1,.2),'A',.4,edge='G');leaf([q(.010,-.040,.075),q(.090,-.045,.095),q(.190,-.010,.150)],.014,(0,-1,.6),'Xs',.5,edge='W',er=.0012);leaf([q(.030,.050,.050),q(.12,.070,.085),q(.26,.11,.150)],.034,(0,-.4,1),'X',.3,edge='W',er=.0014)
            if st.get('gold'):leaf([q(-.035,-.066,.055),q(.050,-.082,.078),q(.130,-.055,.115)],.010,(g*.1,-1,.4),'C',.6);lathe([(0,0),(.026,0),(.030,.006),(.026,.013),(.019,.013),(.018,.008),(0,.008)],'C',q(-.012,-.082,.022),(g*.15,-1,.15));lathe([(0,.010),(.016,.010)],'G',q(-.012,-.082,.022),(g*.15,-1,.15))
def helmet2(F,st):
    k=.90;c=F.headP+V3(0,-.016,.124)
    def f(P):
        x,y,z=P.T;q=P.copy();dn=np.clip(-z,0,1);fr=np.clip(-y,0,1);q[:,0]=x*.076*(1-.62*dn**1.25);q[:,1]=y*np.where(y<0,.100,.104);q[:,2]=z*np.where(z>0,.108,.132);q[:,1]-=.012*fr*dn*np.exp(-(x/.3)**2);q[:,1]+=np.where(y>0,-.045*dn*y,0);return q*k
    O=form(c,f);X,Y,Z=O.L.T/k;az=np.arctan2(X,-Y);aa=np.abs(az);R_=.082;lo=-.050+.056*aa;hi=-.018+.044*aa+.010*np.sin(np.clip(aa/1.1,0,1)*np.pi)
    O.shells=[];P=lambda s,m,o_,t_,**kk:shell(O,s,MT[m],o_,t_,1,esm=0,rsm=(0,0),**kk)
    with part('visor'):
        mesh('hd',O.P,O.T,MT['D']);P(rmin([Z-lo,hi-Z,(1.16-aa)*R_]),'eye',.0012,.0016);P(rmin([Z-lo-.011,hi-.009-Z,(.92-aa)*R_]),'W',.0026,.0008);P(rmin([Z-(lo-.006),(lo-.0005)-Z,(1.25-aa)*R_]),'Xs',.0014,.0022)
    def at(a,z,o_=0.):
        d=V3(math.sin(a),-math.cos(a),0);p0=c+V3(0,0,z*k)+d*.4;h=O.bvh.ray_cast(M.Vector(p0.tolist()),M.Vector((-d).tolist()));p=np.array(h[0]) if h[0] is not None else c+V3(0,0,z*k)+d*.03;return p+d*o_
    HS=Surf(lambda s,phi,add:at(phi,-s,add),.080,c,V3(0,0,1.))
    with part('skull'):
        P(rmin([Z-(hi+.030),aa*0+1]),'D',.003,.006)
        for g in(-1,1):
            strip(HS,[(.012,g*.02),(-.022,g*.50),(-.052,g*1.05),(-.078,g*1.62)],[.013,.018,.018,.0008],[.012,.012,.014,.034],'A',off=.006,ridge=.007);strip(HS,[(-.024,g*.03),(-.058,g*.40),(-.085,g*.95)],[.010,.016,.0008],[.014,.012,.020],'A',off=.007,ridge=.006)
            strip(HS,[(-.018,g*.10),(-.046,g*.55),(-.070,g*1.1)],[.002,.005,.0008],[.012,.013,.014],'Xs',off=.007,ridge=.003)
    with part('cheek'):
        for g in(-1,1):
            strip(HS,[(-.030,g*1.70),(.012,g*1.22),(.055,g*.82),(.112,g*.30)],[.010,.022,.015,.0008],[.012,.012,.010,.008],'A',off=.005,ridge=.007);strip(HS,[(.020,g*1.85),(.052,g*1.45),(.092,g*.95)],[.006,.014,.0008],[.012,.010,.008],'A2',off=.005);strip(HS,[(.030,g*.98),(.062,g*.62),(.100,g*.26)],[.0008,.004,.0008],[.010,.009,.006],'Xs',off=.004,ridge=.002)
        for g in(-1,1):strip(HS,[(-.085,g*2.0),(-.040,g*2.45),(.030,g*3.05)],[.0008,.022,.006],[.020,.010,.008],'A',off=.006);strip(HS,[(-.020,g*1.95),(.025,g*2.4),(.070,g*3.0)],[.0008,.016,.004],[.016,.010,.006],'A2',off=.006);strip(HS,[(-.105,g*2.2),(-.080,g*2.7),(-.020,g*3.08)],[.0008,.016,.004],[.014,.010,.010],'Xs',off=.005)
        leaf([at(0,-.052,.004),at(0,-.090,.010),at(0,-.128,.004)],.012,(0,-1,0),'D',.6)
    with part('crest'):
        b=at(0,.020,.008);leaf([b+V3(0,.002,-.030),b+V3(0,-.010,.030),b+V3(0,.055,.185)],.020,(0,-1,.35),'A',.7,edge='G',prof=([0,.25,.55,1],[.2,1,.7,0]));leaf([b+V3(0,-.010,-.020),b+V3(0,-.020,.018),b+V3(0,-.002,.075)],.009,(0,-1,.3),'C' if st.get('gold') else 'Xs',.7,edge='W',er=.0011)
        cr=st.get('crown',((.42,.032,.60,.215,.0145),(.86,.036,.95,.205,.0155),(1.30,.030,1.35,.185,.0150),(1.72,.012,1.75,.150,.0135)))
        for g in(-1,1):
            for i,(a,z,out,L,W_) in enumerate(cr):
                r=at(g*a,z,.004);d=unit(V3(g*(math.sin(a)*.55+.10),.62-.20*math.cos(a)+.16*i,1.25-.30*i));leaf([r-d*.02,r+d*L*.42+V3(g*.010,-.008,0),r+d*L+V3(0,.030,.012)],W_,(g*math.sin(a),-math.cos(a),.05),'A' if i%2==0 or not st.get('gold') else 'C',.45,edge='G',er=.0014)
                if i in(1,2):leaf([r+V3(g*.006,.010,-.012),r+d*L*.45+V3(g*.022,.014,-.02),r+d*L*.86+V3(g*.020,.040,-.03)],W_*.7,(g*math.sin(a),-math.cos(a),.05),'X',.4,edge='W',er=.0011)
    F.hc=c
    with part('neck'):
        n0=F.neck+V3(0,.006,0);lathe([(.074,-.050),(.060,-.028),(.047,.0),(.043,.030),(.046,.075)],'D',n0,(0,-.12,1),10)
        for i in range(3):vee(Surf(lambda s,phi,add,i=i:n0+V3(math.sin(phi)*(.046+add),-math.cos(phi)*(.046+add)-.012*s/.05,-s),.046,n0,V3(0,0,1.)),-.012-.020*i+.02,0,1.3,.018,.006,.002,'D' if i%2 else 'A2',tip=.006,off=.003,ridge=.003)
        for g in(-1,1):leaf([V3(g*.028,F.neck[1]-.070,nz_(F)-.050),V3(g*.070,F.neck[1]-.050,nz_(F)-.010),V3(g*.105,F.neck[1]+.030,nz_(F)+.085)],.018,(g*.5,-1,.2),'A',.45,edge='G');leaf([V3(g*.060,F.neck[1]+.040,nz_(F)-.040),V3(g*.090,F.neck[1]+.075,nz_(F)+.020),V3(g*.110,F.neck[1]+.120,nz_(F)+.13)],.024,(g*.3,-1,.2),'A2',.45)
nz_=lambda F:F.neck[2]
# ------------------------------------------------------------ wings
def wing_crystal(F,st):
    b=back_y(F)+.05;nz=nz_(F)
    for g in(-1,1):
        h=V3(g*.075,b+.02,nz-.075)
        for i,(a,L,W_,bd) in enumerate(((52,.42,.040,.02),(24,.58,.052,-.03),(-4,.74,.064,-.10),(-26,.92,.076,-.14),(-44,1.10,.084,-.14),(-60,1.12,.078,-.10),(-76,.98,.066,-.05))):
            a=math.radians(a);d=V3(g*math.cos(a),.20+.05*i,math.sin(a));m=V3(0,.03*i*.4,0);r=h+m+V3(g*.01*i,0,-.012*i);p=[r+d*.06,r+d*L*.5+V3(g*.0,.02,-bd*L*.35),r+d*L+V3(0,.05,bd*L*.9)]
            C,sd_,nn,wd=leaf(p,W_,(g*-.15,-1,.05),'X',.16,edge='W',er=.0020,core='G')
            leaf([r,r+d*L*.20+V3(0,-.012,0),r+d*L*.46+V3(0,-.016,-bd*L*.25)],W_*.66,(g*-.15,-1,.05),'A',.4,edge='G');leaf([r+d*.02+V3(0,-.02,0),r+d*L*.14+V3(0,-.030,0),r+d*L*.26+V3(0,-.030,0)],W_*.34,(0,-1,.05),'D',.6)
    for sg,r0,z0,t0,t1 in((1,.40,.30,-.35,2.6),(-1,.34,.33,.2,2.9)):ribbon(V3(0,b+.10,nz+z0-.10),r0,t0,t1,sg)
def ribbon(c,r,t0,t1,sg=1,w_=.034,tilt=.28,curl_=True):
    t=np.linspace(t0,t1,70);u=np.linspace(0,1,70);rr=r*(1-.10*u);C=c+np.column_stack([sg*np.cos(t)*rr*1.12,np.sin(t)*rr*.75,np.sin(t*1.0+.4)*.05+tilt*(np.cos(t)*.3)*sg]);wd=w_*np.sin(np.pi*np.clip(u,0,1))**.6+.0008;up=V3(0,0,1.);X=np.stack([C-up*wd[:,None]*.5,C+up*wd[:,None]*.5],1);patch(X,MT['E']);tube(X[:,0],.0016,'W');tube(X[:,1],.0022,'W')
# ------------------------------------------------------------ weapons
def crystal_sword(c,d,face,k=1.,gold=False,curve=0.):
    d=unit(d);f=unit(np.asarray(face,float)-d*(np.asarray(face,float)@d));s=np.cross(d,f);at=lambda x,z,y=0.:c+(s*x+d*z+f*y)*k
    cyl(at(0,-.12),at(0,.07),.0105*k,'D')
    for z in(-.09,-.05,-.01,.03):lathe([(.0108*k,-.004*k),(.0135*k,0),(.0108*k,.004*k)],'G',at(0,z),d)
    leaf([at(0,-.10),at(0,-.15),at(0,-.23)],.016*k,f,'A',.7);w2=lambda *q:[at(*p) for p in q]
    leaf(w2((0,.10),(curve*.12,.50),(curve*.5,1.08)),.062*k,f,'X',.16,edge='W',er=.003*k,k=13,prof=([0,.08,.30,.62,.84,1],[.45,.78,1.,.80,.55,0]),core='W')
    leaf(w2((0,.02),(0,.16),(curve*.05,.46)),.034*k,f,'D',.40);leaf(w2((0,.06),(0,.18),(curve*.03,.36)),.018*k,f,'A',.9);leaf(w2((0,.045,.012),(0,.10,.020),(0,.18,.016)),.016*k,f,'Xs',.6,edge='W',er=.0014*k)
    for g in(-1,1):leaf(w2((g*.008,.05),(g*.070,.10),(g*.120,.24)),.024*k,f,'A',.4,edge='G');leaf(w2((g*.008,.03),(g*.075,.035),(g*.150,.075)),.020*k,f,'C' if gold else 'A',.45);leaf(w2((g*.020,.14),(g*.052,.24),(g*.062,.40)),.017*k,f,'A2',.4,edge='G');leaf(w2((g*.010,.02),(g*.045,-.02),(g*.080,-.075)),.012*k,f,'A2',.45)
def crystal_shield(c,n,up,k=1.):
    n=unit(n);up=unit(np.asarray(up,float)-n*(np.asarray(up,float)@n));s=np.cross(up,n);at=lambda x,z,y=0.:c+(s*x+up*z+n*y)*k;w2=lambda *q:[at(*p) for p in q]
    leaf(w2((0,.42),(0,.05,.01),(0,-.62)),.150*k,n,'X',.10,edge='W',er=.003*k,k=11,prof=([0,.30,.5,1],[.12,.95,1.,0]))
    leaf(w2((0,.34,.018),(0,.08,.03),(0,-.34,.02)),.070*k,n,'D',.3);leaf(w2((0,.26,.035),(0,.10,.05),(0,-.16,.04)),.030*k,n,'Xs',.5,edge='W',er=.002*k)
    for g in(-1,1):
        leaf(w2((g*.03,-.40,.02),(g*.120,-.06,.03),(g*.100,.42,.01)),.036*k,n,'A',.35,edge='G',k=9);leaf(w2((g*.05,-.10,.02),(g*.160,.06,.012),(g*.235,.36,0)),.034*k,n,'A',.35,edge='G');leaf(w2((g*.05,-.26,.012),(g*.150,-.14,.006),(g*.235,.06,0)),.028*k,n,'A2',.35);leaf(w2((g*.02,.10,.04),(g*.060,.20,.045),(g*.075,.38,.03)),.018*k,n,'A',.5)
# ------------------------------------------------------------ poses, place, pictures
def pose_hero(arm):
    for s,g in S_:
        axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*(10 if s=='L' else 8));axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,0,1),g*24);axis_turn(arm,'J_Bip_%s_Foot'%s,(0,1,0),g*8);axis_turn(arm,'J_Bip_%s_UpperArm'%s,(0,1,0),g*9);axis_turn(arm,'J_Bip_%s_LowerArm'%s,(1,0,0),-20);axis_turn(arm,'J_Bip_%s_LowerArm'%s,(0,1,0),g*9);fist(arm,s,.95)
    axis_turn(arm,'J_Bip_L_UpperLeg',(1,0,0),-7);axis_turn(arm,'J_Bip_L_LowerLeg',(1,0,0),8);axis_turn(arm,'J_Bip_C_Neck',(1,0,0),7)
def pose_plain(arm):
    for s,g in S_:axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*4);axis_turn(arm,'J_Bip_%s_Foot'%s,(0,1,0),g*4);axis_turn(arm,'J_Bip_%s_UpperArm'%s,(0,1,0),g*12);axis_turn(arm,'J_Bip_%s_LowerArm'%s,(1,0,0),-10);fist(arm,s,.8)
def planet(c,r,hi,lo,rim):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=128,ring_count=64,radius=r,location=c);o=bpy.context.object;o.data.polygons.foreach_set('use_smooth',np.ones(len(o.data.polygons),bool));m=bpy.data.materials.new('pl');m.use_nodes=True;n,l=nodes(m);n.clear();out=n.new('ShaderNodeOutputMaterial');t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=2.2;t.inputs['Detail'].default_value=10;t.inputs['Roughness'].default_value=.65;t.inputs['Distortion'].default_value=.6;tc=n.new('ShaderNodeTexCoord');l.new(tc.outputs['Generated'],t.inputs['Vector']);rr=n.new('ShaderNodeValToRGB');e=rr.color_ramp.elements;e[0].position=.40;e[0].color=(*fs(lo),1);e[1].position=.70;e[1].color=(*fs(hi),1);l.new(t.outputs['Fac'],rr.inputs[0]);lw=n.new('ShaderNodeLayerWeight');lw.inputs[0].default_value=.5;p=n.new('ShaderNodeMath');p.operation='POWER';p.inputs[1].default_value=16.;l.new(lw.outputs['Facing'],p.inputs[0]);a=n.new('ShaderNodeEmission');a.inputs[1].default_value=.55;l.new(rr.outputs[0],a.inputs[0]);b=n.new('ShaderNodeEmission');b.inputs[0].default_value=(*fs(rim),1);b.inputs[1].default_value=3.2;x=n.new('ShaderNodeMixShader');l.new(p.outputs[0],x.inputs[0]);l.new(a.outputs[0],x.inputs[1]);l.new(b.outputs[0],x.inputs[2]);l.new(x.outputs[0],out.inputs[0]);o.data.materials.append(m);return o
def lights(st):
    r1,r2=st['rim'];area((-1.8,-3.0,2.6),(0,0,1.2),1.0,150,(1,.98,1));area((2.8,-2.0,1.2),(0,0,1.0),2.,16,r2);area((-2.2,1.5,2.0),(0,0,1.2),1.,120,r1);area((2.3,1.4,1.8),(0,0,1.1),1.,120,r2);area((0,-1.2,3.4),(0,0,1.5),.7,14);area((0,-2.6,.2),(0,0,.7),2.0,8,r1)
def place2(st):
    old=set(bpy.data.objects)
    a,b,c=st['sky'];sky(srgb(a),srgb(b),srgb(c),k=1.);r=np.random.default_rng(4);P,F_=[],[]
    for i in range(420):
        p=V3(r.uniform(-9,9),r.uniform(9,12),r.uniform(-3,8));q=r.uniform(.004,.014)*(2.2 if r.uniform()<.06 else 1);P+=[p+V3(-q,0,0),p+V3(0,0,-q),p+V3(q,0,0),p+V3(0,0,q)];F_.append([4*i,4*i+1,4*i+2,4*i+3])
    mesh('stars',np.array(P),np.array(F_),glowmat('st',(.8,.88,1.),7.),False);planet((-4.6,8.5,-.2),4.0,*st['planet']);planet((2.2,7.2,-7.6),7.6,*st['planet'])
    fl=mat('floor',srgb('#05060d'),rough=.10,metal=.8);t=np.linspace(0,tau,129);mesh('floor',np.vstack([[0,0,-.012],np.column_stack([np.cos(t)*1.9,np.sin(t)*1.9,np.full(129,-.012)])]),np.array([[0,i+1,i+2] for i in range(128)]),fl)
    for rr,tr,m in((.46,.0014,'G'),(.62,.0030,'W'),(.67,.0012,'G'),(.98,.0022,'G'),(1.03,.0010,'W'),(1.42,.0022,'G'),(1.88,.0030,'W')):torus((0,0,-.006),(0,0,1),rr,tr,MT[m],up=(0,1,0),k=160)
    lights(st)
def wing_void(F,st):
    b=back_y(F)+.05;nz=nz_(F)
    for g in(-1,1):
        h=V3(g*.080,b+.02,nz-.070)
        for i,(a,L,W_,bd) in enumerate(((68,.50,.046,.02),(44,.80,.062,-.02),(20,.98,.074,-.10),(-4,1.02,.080,-.18),(-28,1.08,.082,-.20),(-52,1.14,.078,-.14),(-74,1.05,.066,-.06))):
            a=math.radians(a);d=V3(g*math.cos(a),.20+.05*i,math.sin(a));r=h+V3(0,.012*i,-.012*i);p=lambda q,o=0.,y=0.:r+d*L*q+V3(0,.05*q+y,bd*L*q*q)+np.cross(d,V3(0,1,0))*g*o
            leaf([p(.05),p(.52),p(1.)],W_,(g*-.15,-1,.05),'D',.20,edge='G',er=.0017);leaf([p(.22,-W_*.16,-.012),p(.62,-W_*.10,-.016),p(1.05,0,-.004)],W_*.52,(g*-.15,-1,.05),'X',.30,edge='W',er=.0015,core='W')
            leaf([p(.0,0,-.02),p(.18,W_*.2,-.028),p(.44,W_*.30,-.020)],W_*.50,(g*-.15,-1,.05),'A',.5)
            for q in(.34,.58):leaf([p(q,W_*.35),p(q+.10,W_*1.1),p(q+.17,W_*2.1)],W_*.30,(0,-1,.05),'D',.4,edge='G',er=.0012)
        for i in range(3):o=V3(g*(.05+.05*i),b-.03,F.hz+.03);leaf([o,o+V3(g*(.05+.06*i),.10,-.35),o+V3(g*(.16+.12*i),.24,-.86+.10*i)],.052,(g*.2,-1,.1),'D',.15,edge='G');leaf([o+V3(g*(.03+.04*i),.06,-.28),o+V3(g*(.09+.08*i),.15,-.56),o+V3(g*(.165+.12*i),.235,-.88+.10*i)],.022,(g*.2,-1,.1),'X',.3)
    ribbon(V3(0,b+.12,nz+.22),.36,-.3,2.7,1,.022,.42);ribbon(V3(0,b+.14,nz+.26),.30,.3,3.0,-1,.016,.5)
def goldring(c,n,r,mt='C',spikes=6,disc=True):
    n=unit(n);torus(c,n,r,r*.11,MT[mt],k=64);torus(c+n*r*.03,n,r*.84,r*.030,MT['W'],k=64);a=unit(np.cross((0,0,1),n));b=np.cross(n,a)
    if disc:torus(c,n,r*.55,r*.035,MT['G'],k=48);ball(c,r*.22,MT['Xs'],(1,.4,1));[leaf([c+(math.cos(q)*a+math.sin(q)*b)*r*.24,c+(math.cos(q)*a+math.sin(q)*b)*r*.52],r*.10,n,'Xs',.5) for q in np.arange(4)*tau/4]
    for i in range(spikes):q=i*tau/spikes+.3;d=math.cos(q)*a+math.sin(q)*b;leaf([c+d*r*1.05,c+d*r*1.25,c+d*r*1.62],r*.15,n,mt if i%2 else 'A',.6)
def wing_angel(F,st):
    b=back_y(F)+.05;nz=nz_(F)
    for g in(-1,1):
        h=V3(g*.080,b+.02,nz-.060);j=h+V3(g*.36,.10,.26);u=unit(j-h)
        leaf([h,h+(j-h)*.5+V3(0,-.02,.05),j],.052,(0,-1,.2),'A',.5,edge='C',er=.0022);leaf([h+V3(0,-.02,-.03),h+(j-h)*.45+V3(0,-.03,-.02),j+V3(0,-.02,-.02)],.030,(0,-1,.2),'C',.5)
        goldring(j+V3(0,-.035,0),(g*-.15,-1,0),.080);e=h+V3(g*.24,.05,-.24);goldring(e,(g*-.15,-1,0),.050,spikes=0)
        for i,(a,L,W_) in enumerate(((82,.46,.040),(58,.58,.046),(34,.62,.048),(10,.62,.050),(-14,.70,.054),(-36,.84,.058))):
            a=math.radians(a);d=V3(g*math.cos(a),.12+.04*i,math.sin(a));r=j+d*.075+V3(0,.012*i,0);leaf([r,r+d*L*.45+V3(0,.01,-.03*L),r+d*L+V3(0,.03,-.10*L)],W_,(g*-.15,-1,.05),'A' if i%2==0 else 'X',.24,edge='C' if i%2==0 else 'W',er=.0020 if i%2==0 else .0016)
            if i%2==0:leaf([r+d*L*.34+V3(0,-.012,0),r+d*L*.62+V3(0,-.006,-.05*L),r+d*L*1.03+V3(0,.024,-.10*L)],W_*.55,(g*-.15,-1,.05),'X',.4,edge='W',er=.0013)
        for i in range(8):
            q=i/7;r=h+(j-h)*(.95-.95*q)+V3(0,.02+.01*i,-.02);a=math.radians(-48-34*q);d=V3(g*math.cos(a),.22,math.sin(a));L=.82+.34*q;W_=.056;leaf([r,r+d*L*.5+V3(g*.02,0,0),r+d*L+V3(g*-.03,.05,-.04)],W_,(g*-.15,-1,.05),'X',.18,edge='W',er=.0017,core='G');leaf([r,r+d*L*.14+V3(0,-.014,0),r+d*L*.36+V3(0,-.010,0)],W_*.66,(g*-.15,-1,.05),'A',.4,edge='C',er=.0013)
        for i in range(3):o=V3(g*(.04+.055*i),b-.03,F.hz+.04);leaf([o,o+V3(g*(.04+.06*i),.10,-.36),o+V3(g*(.13+.12*i),.24,-.92+.10*i)],.056,(g*.2,-1,.1),'X',.15,edge='W');leaf([o,o+V3(g*(.02+.03*i),.05,-.14),o+V3(g*(.05+.07*i),.11,-.36)],.034,(g*.2,-1,.1),'A',.3,edge='C')
        t=np.linspace(0,1,50);P=spl([V3(g*.16,b-.02,F.hz+.05),V3(g*.42,b+.10,F.hz-.18),V3(g*.60,b+.05,F.hz-.42),V3(g*.86,b+.12,F.hz-.62),V3(g*1.0,b+.1,F.hz-.92)],50);wd=.030*np.sin(np.pi*t**.8)**.7+.0008;X=np.stack([P-V3(0,0,1)*wd[:,None],P+V3(0,0,1)*wd[:,None]],1);patch(X,MT['E']);tube(X[:,0],.0014,'W');tube(X[:,1],.0018,'W')
    c=F.hc+V3(0,.03,.215);n=V3(0,-.42,1);torus(c,n,.150,.0060,MT['C'],up=(0,1,0),k=96);torus(c,n,.166,.0024,MT['W'],up=(0,1,0),k=96);torus(c,n,.134,.0020,MT['G'],up=(0,1,0),k=96);leaf([c+V3(0,-.150,-.02),c+V3(0,-.150,.02),c+V3(0,-.148,.095)],.012,(0,-1,0),'C',.6,edge='W')
    for i in range(6):q=i*tau/6+tau/12;d=V3(math.cos(q),math.sin(q),.0);leaf([c+d*.150,c+d*.172+V3(0,0,.01),c+d*.212+V3(0,0,.035)],.009,(0,0,1),'C',.6)
def chain(P,r=.011,mt='S2'):
    C=spl(P,200);L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C,axis=0),axis=1))];n=int(L[-1]/(r*2.5));q=np.linspace(0,L[-1],n);Q=np.column_stack([np.interp(q,L,C[:,i]) for i in range(3)]);T_=unit(np.gradient(Q,axis=0))
    for i in range(n):
        u=T_[i];a=unit(np.cross(u,V3(.2,1,.1)));b=np.cross(u,a);s_=a if i%2 else b;t=np.linspace(0,tau,17);tubes('ln',Q[i]+np.cos(t)[:,None]*u*r*1.75+np.sin(t)[:,None]*s_*r*.95,r*.34,MT[mt],6)
def wing_hunter(F,st):
    b=back_y(F)+.05;nz=nz_(F)
    for g in(-1,1):
        h=V3(g*.080,b+.02,nz-.060);j=h+V3(g*.38,.08,.20)
        leaf([h,h+(j-h)*.45+V3(0,-.02,.06),j+V3(g*.03,0,0)],.044,(0,-1,.2),'D',.6,edge='G');leaf([h+V3(0,-.025,.01),h+(j-h)*.5+V3(0,-.04,.05),j+V3(0,-.03,.02)],.024,(0,-1,.2),'A',.5);leaf([j+V3(g*-.10,-.045,-.03),j+V3(0,-.055,.0),j+V3(g*.09,-.045,-.03)],.020,(0,-1,.1),'B',.6,edge='G')
        for i,(a,L) in enumerate(((104,.20),(72,.30),(42,.26))):a=math.radians(a);d=V3(g*math.cos(a),.05,math.sin(a));leaf([j+d*.0,j+d*L*.45+V3(g*.02,0,0),j+d*L+V3(g*-.035,0,.0)],.036,(0,-1,.1),'A',.45,edge='G')
        for i,(o,P_,W_) in enumerate(((V3(0,0,0),((.0,0,.03),(.30,.06,-.02),(.56,.10,-.34),(.62,.12,-.80)),.082),(V3(g*-.09,.02,-.04),((0,0,0),(.18,.05,-.16),(.34,.10,-.50),(.36,.14,-.96)),.070),(V3(g*-.18,.04,-.09),((0,0,0),(.10,.06,-.20),(.21,.12,-.58),(.18,.18,-1.10)),.062),(V3(g*-.26,.06,-.14),((0,0,0),(.04,.06,-.22),(.09,.12,-.58),(.03,.18,-1.05)),.052))):
            C=spl([j+o+V3(g*x,y,z) for x,y,z in P_],14);t=np.linspace(0,1,14);T_=unit(np.gradient(C,axis=0));n=V3(g*-.15,-1,0);nn=unit(n-T_*(T_@n)[:,None]);sd=np.cross(T_,nn)*(-g);w_=W_*np.interp(t,[0,.12,.40,.75,1],[.35,.85,1.,.62,.01]);A_=C+sd*(w_*.35)[:,None];B_=C-sd*(w_*.95)[:,None];h_=(w_*.16)[:,None];V_=np.stack([A_,C+nn*h_,B_,C-nn*h_],1);q=np.arange(56).reshape(14,4);jj=np.roll(q,-1,1);F_=np.vstack([np.stack([q[:-1],jj[:-1],jj[1:],q[1:]],-1).reshape(-1,4),q[0][None],q[-1][None]]);solid(V_.reshape(-1,3),F_,'X',lu=np.repeat(t,4));tube(B_[1:],np.linspace(.0032,.0014,13),'W');tube(A_[1:],np.linspace(.0016,.0008,13),'G')
            D_=np.stack([A_+nn*.004,C+sd*(w_*.05)[:,None]+nn*(h_*1.3+.003),C-sd*(w_*.30*(1-t))[:,None]+nn*(h_*1.0+.003)],1)[:10];skinplate(D_,np.broadcast_to(nn[:10,None],D_.shape),'D' if i%2 else 'A',.005)
        chain([j+V3(g*.02,-.04,.02),j+V3(g*.16,-.10,.10),j+V3(g*.34,-.08,-.02),j+V3(g*.30,-.10,-.28),j+V3(g*.40,-.12,-.46)] if g>0 else [j+V3(g*.0,-.05,-.02),j+V3(g*.12,-.12,-.20),j+V3(g*.32,-.12,-.24),j+V3(g*.50,-.10,-.08)])
    r=np.random.default_rng(3)
    for lay,(w0,w1,zb,y0,m_) in enumerate(((.11,.50,.20,.0,'cape2'),(.13,.62,.10,.045,'cape'))):
        nu=121;u=np.linspace(-1,1,nu);cut=.42*np.interp(u,np.linspace(-1,1,17),r.uniform(0,1,17))**1.6*1.2+.05*np.interp(u,np.linspace(-1,1,75),r.uniform(0,1,75));v=np.linspace(0,1,40);z0=F.hz+.07;Z=z0-(z0-zb-cut[:,None])*v[None];X=np.stack([(u[:,None]*(w0+(w1-w0)*v[None]**.85))+.05*v[None]**2,np.broadcast_to(b-.03+y0+.26*v[None]**1.3+.055*v[None]*np.sin(u[:,None]*9+lay)+.02*v[None]*np.sin(u[:,None]*23),Z.shape)-.10*np.abs(u[:,None])**2*(1-v[None]),Z],-1);MT['cape']=velvet_('cape','#17131f');MT['cape2']=velvet_('cape2','#7a0a20');patch(X,MT[m_],.003);tube(X[:,-1],.0016,'G')
def velvet_(n,c):return mat(n,srgb(c),rough=.75,sheen=.5)
def sword_azure(c,d,f,k):crystal_sword(c,d,f,k)
def sword_angel(c,d,f,k):
    crystal_sword(c,d,f,k,True);d=unit(d);goldring(c+d*.10*k+unit(f)*.03*k,f,.050*k,spikes=0)
def sword_void(c,d,face,k):
    d=unit(d);f=unit(np.asarray(face,float)-d*(np.asarray(face,float)@d));s=np.cross(d,f);at=lambda x,z,y=0.:c+(s*x+d*z+f*y)*k;w2=lambda *q:[at(*p) for p in q]
    cyl(at(0,-.16),at(0,.08),.011*k,'D');leaf(w2((0,-.13),(0,-.20),(0,-.31)),.022*k,f,'A',.6,edge='G')
    leaf(w2((0,.06),(.0,.50),(.02,1.10)),.088*k,f,'D',.18,edge='G',er=.003*k)
    for g in(1,-1):leaf(w2((0,.20,g*.012),(0,.55,g*.014),(.02,1.14,.0)),.050*k,f*g,'X',.26,edge='W',er=.0026*k,core='W')
    for z,r in((.10,.036),(.21,.026)):lathe([(0,0),(r*k,0),(r*1.1*k,.006*k),(r*.9*k,.016*k),(r*.7*k,.016*k),(r*.65*k,.010*k),(0,.010*k)],'A',at(0,z,.018),f);torus(at(0,z,.034),f,r*.80*k,.0024*k,MT['W']);ball(at(0,z,.030),r*.46*k,MT['Xs'],(1,.6,1))
    for g in(-1,1):
        for i,(z,x,L) in enumerate(((.06,.10,-.10),(.10,.13,.06),(.18,.11,.14),(.30,.085,.14),(.44,.07,.13))):leaf(w2((g*.02,z),(g*x*.75,z+L*.30),(g*(x+.035),z+L)),.022*k,f,'A' if i%2==0 else 'D',.45,edge='G',er=.0014*k)
def sword_hunter(c,d,face,k):
    d=unit(d);f=unit(np.asarray(face,float)-d*(np.asarray(face,float)@d));s=np.cross(d,f);at=lambda x,z,y=0.:c+(s*x+d*z+f*y)*k;w2=lambda *q:[at(*p) for p in q]
    cyl(at(0,-.22),at(0,.08),.011*k,'D');leaf(w2((0,-.18),(.02,-.28),(.07,-.42)),.030*k,f,'A',.5,edge='G');leaf(w2((0,-.17),(-.05,-.22),(-.10,-.21)),.018*k,f,'A',.5)
    leaf(w2((0,.08),(-.05,.55),(.10,1.12)),.074*k,f,'X',.16,edge='W',er=.003*k,core='W',k=9);leaf(w2((.02,.05),(-.01,.32),(-.02,.66)),.050*k,f,'D',.4,edge='G');leaf(w2((.0,.03,.02),(.0,.14,.03),(-.01,.32,.02)),.030*k,f,'B',.5,edge='G');leaf(w2((0,.08,.03),(0,.14,.04),(0,.24,.03)),.012*k,f,'Xs',.6,edge='W',er=.0013*k)
    for g in(-1,1):leaf(w2((g*.01,.04),(g*.09,.07),(g*.15,.22)),.028*k,f,'A',.45,edge='G');leaf(w2((g*.02,.16),(g*.07,.28),(g*.075,.46)),.022*k,f,'A',.4);leaf(w2((g*.01,.01),(g*.06,-.03),(g*.115,-.10)),.018*k,f,'A2',.45,edge='G')
    chain([at(0,-.20),at(.10,-.26,.02),at(.16,-.12,.02),at(.24,.04,.0),at(.30,.00,0)],.010*k)
STYLE={
 'azure':dict(th='จักรพรรดิดาราน้ำเงิน',fem=False,A='#efeefa',Ash='#7d80c8',A2='#cfd2f0',A2sh='#5a60b4',B='#2b50ff',Bsh='#0a1460',C='#c8b9a0',Csh='#5c5270',glow='#2f7dff',X=('#071458','#1650ff','#6fe0ff'),tint='#6a30ff',wing=wing_crystal,blade=None,weapon=sword_azure,sky=('#02030c','#070f3c','#020207'),rim=((.25,.45,1),(.45,.35,1)),planet=('#5c78d8','#0a1034','#5f9bff')),
 'void':dict(fem=False,A='#eceaf6',Ash='#6f6a94',A2='#35303f',A2sh='#0e0a14',B='#c01028',Bsh='#3a0410',C='#c8b9a0',Csh='#5c5270',D='#40394a',Dsh='#0c0810',glow='#ff1430',crown=((.30,.034,.5,.155,.0145),(.68,.036,.80,.255,.0185),(1.12,.032,1.2,.20,.0155),(1.55,.012,1.7,.235,.016)),X=('#4a0210','#f0142e','#ffb0a0'),tint='#ff3a7a',wing=wing_void,blade=sword_void,weapon=sword_void,sky=('#05020a','#1c0b34','#040207'),rim=((1,.18,.25),(.55,.25,1)),planet=('#7a78c8','#12102e','#8a8cff')),
 'angel':dict(fem=False,gold=True,A='#f6f2fb',Ash='#9486c8',A2='#ddd4f4',A2sh='#7464b8',B='#7a3cff',Bsh='#200a60',C='#f0b84a',Csh='#7a4210',glow='#9a4dff',edge='C',X=('#2a1078','#8a48ff','#e6c8ff'),tint='#ff7ae0',wing=wing_angel,blade=None,weapon=sword_angel,sky=('#03030f','#140f4a','#030208'),rim=((.6,.35,1),(1,.75,.45)),planet=('#5a78e0','#0c1240','#6fa0ff')),
 'hunter':dict(fem=False,A='#b4b6c8',Ash='#34344e',A2='#3c3b50',A2sh='#0f0e18',B='#c8102a',Bsh='#3a0410',C='#c8b9a0',Csh='#5c5270',D='#39364c',Dsh='#0a0814',glow='#a030ff',crown=((.62,.036,.42,.285,.0205),(1.08,.032,1.1,.150,.0145),(1.50,.014,1.6,.215,.0165)),X=('#1e0660','#9226ff','#f2b8ff'),tint='#d01848',wing=wing_hunter,blade=sword_hunter,weapon=sword_hunter,sky=('#06030f','#2a1258','#05030a'),rim=((.7,.25,1),(.6,.4,1)),planet=('#b48cf0','#2a1454','#c08cff')),
}
STYLE['azure'].update(no=1)
def make(name,pose=pose_hero,sword_=True,more=True):
    st=STYLE[name];stuff2(st);GR.clear();bust=None
    F=figure('HairSample_Female' if st['fem'] else 'HairSample_Male','Vita',legs=1.17,head_k=.93,pose=pose,fine=2,head=False,suitm=MT_D,glove='#0c0d14');F.shells=[];F.ncast=-1;F.air=pose is pose_lunge
    legs2(F,st);torso2(F,st);arms2(F,st);hands(F,st);shoulders2(F,st);helmet2(F,st)
    with part('wing'):st['wing'](F,st)
    if st.get('blade') and sword_:
        with part('sword'):c,a,f,p=grip(F,'R');st['blade'](c,V3(-.52,-.30,-.80),V3(.45,-1,.1),.92)
    return st,F
EXPO=-.45
VW=dict(full=((0,0,1.00),(-1.0,-5.6,.62),27.5,900,1200),head=((.0,0,1.66),(-.62,-1.7,1.60),21.,900,900),body=((0,0,1.20),(-.9,-4.2,1.15),16.,900,900),legs=((0,0,.42),(-.9,-4.2,.7),15.,900,900))
def rend(name,Q,views,tag=''):
    s=scene()
    for v in views:
        at,fr_,fov,wi,he=VW[v];camera(at,fr_,fov);s.render.resolution_x=int(wi*min(Q,1));s.render.resolution_y=int(he*min(Q,1));q='/tmp/sh_%s%s_%s'%(name,tag,v);shot(q+'_raw.png');grade(q+'_raw.png',q+'.png',.30,.80,vig=.25,sat=1.12)
def pose_lunge(arm):
    """flying forward: one knee drawn up, the other leg far behind, the sword arm swung out"""
    T=axis_turn
    T(arm,'J_Bip_L_UpperLeg',(1,0,0),-82);T(arm,'J_Bip_L_UpperLeg',(0,1,0),-14);T(arm,'J_Bip_L_LowerLeg',(1,0,0),98);T(arm,'J_Bip_L_Foot',(1,0,0),28)
    T(arm,'J_Bip_R_UpperLeg',(1,0,0),34);T(arm,'J_Bip_R_UpperLeg',(0,1,0),12);T(arm,'J_Bip_R_LowerLeg',(1,0,0),26);T(arm,'J_Bip_R_Foot',(1,0,0),40)
    T(arm,'J_Bip_R_UpperArm',(0,1,0),34);T(arm,'J_Bip_R_UpperArm',(0,0,1),62);T(arm,'J_Bip_R_LowerArm',(0,0,1),10);T(arm,'J_Bip_R_LowerArm',(1,0,0),-14)
    T(arm,'J_Bip_L_UpperArm',(0,1,0),-22);T(arm,'J_Bip_L_UpperArm',(0,0,1),40);T(arm,'J_Bip_L_LowerArm',(0,1,0),-14);fist(arm,'R');fist(arm,'L',.5,.4);T(arm,'J_Bip_C_Neck',(1,0,0),-14)
def arc(c,r,t0,t1,R,w_,mt='E'):
    t=np.linspace(t0,t1,60);u=np.linspace(0,1,60);wd=w_*np.sin(np.pi*u**1.5)**.8+.0005;f=lambda q:np.asarray(c)+np.column_stack([np.cos(t)*q,np.sin(t)*q,0*t])@np.asarray(R).T;X=np.stack([f(r-wd),f(r)],1);patch(X,MT[mt]);tube(X[:,1],np.interp(u,[0,.5,1],[.0008,.0045,.001]),'W');tube(X[:,0],.0012,'G')
def attack(name,Q):
    st,F=make(name,pose_lunge,sword_=False);c,a,f,p=grip(F,'R')
    E_=M.Euler((math.radians(34),math.radians(0),math.radians(48)));Rw=np.array(E_.to_matrix())
    with part('sword'):st['weapon'](c,Rw.T@unit(V3(.90,-.42,-.06)),Rw.T@V3(.35,-.8,.5),1.0)
    piv=V3(0,0,F.hz);m=M.Matrix.Translation(piv.tolist())@E_.to_matrix().to_4x4()@M.Matrix.Translation((-piv).tolist())
    for o in list(bpy.data.objects):
        if o.type=='MESH':o.matrix_world=m@o.matrix_world
    h=piv+Rw@(c-piv);arc(h+V3(-.55,.15,-.05),1.62,-2.75,.05,rotm(.34,.10,0),.15);arc(h+V3(-.60,.30,.05),1.50,-.5,2.3,rotm(.62,-.05,0),.07)
    a,b,c_=st['sky'];sky(srgb(a),srgb(b),srgb(c_),k=1.);lights(st);area((2.4,-2.8,1.9),(0,0,1.1),1.2,110,(1,.98,1));camera(tuple(piv+V3(.12,0,.10)),tuple(piv+V3(.1,-6.2,-.3)),38.);out(name,'attack',1472,760,Q)
def out(name,tag,wi,he,Q):s=scene();s.render.resolution_x=int(wi*min(Q,1));s.render.resolution_y=int(he*min(Q,1));q='/tmp/sh_%s_%s'%(name,tag);shot(q+'_raw.png');grade(q+'_raw.png',q+'.png',.24,.86,vig=.20,sat=1.10);print('done',tag)
def backdrop(st,k=.8):a,b,c=st['sky'];sky(srgb(a),srgb(b)*k,srgb(c),k=1.)
def turn(name,Q):
    st,F=make(name,pose_plain,sword_=False);backdrop(st);lights(st)
    for tag,p in(('front',(0,-9,1.0)),('back',(0,9,1.0)),('side',(-9,0,1.0))):
        o=camera((0,0,.99 if name!='angel' else 1.12),p,20);o.data.type='ORTHO';o.data.ortho_scale=2.50 if name!='angel' else 2.74;L=[]
        if tag!='front':L=[area((-2.*(1 if tag=='back' else 1.6),3. if tag=='back' else -1.5,2.6),(0,0,1.1),1.2,300 if tag=='back' else 45)]
        out(name,tag,520,600,Q)
        for l in L:bpy.data.objects.remove(l,do_unlink=True)
def arms_only(name,Q):
    st=STYLE[name];stuff2(st);GR.clear();st['weapon'](V3(0,0,0),V3(.0,0,1),V3(0,-1,0),1.);backdrop(st);area((-1.5,-2.5,1.5),(0,0,.4),1.,90);area((1.5,1.,1.),(0,0,.4),1.,60,st['rim'][0]);d=V3(0,0,.40);o=camera(tuple(d),tuple(d+V3(-.5,-3.4,-.2)),24.5);o.rotation_euler.rotate_axis('Z',math.radians(-104));out(name,'weapon',900,530,Q)
    for o in list(bpy.data.objects):
        if o.type in('MESH','CAMERA'):bpy.data.objects.remove(o,do_unlink=True)
def wings_only(name,Q):
    st,F=make(name,pose_plain,sword_=False);keep=set(GR['wing'])|set(GR['back'])
    for o in list(bpy.data.objects):
        if o.type=='MESH' and o not in keep:bpy.data.objects.remove(o,do_unlink=True)
    backdrop(st);lights(st);area((0,3.2,2.2),(0,0,1.3),1.5,130);z=1.12 if name!='angel' else 1.28;camera((0,.1,z),(.55,5.6,z+.25),37.);out(name,'wings',900,530,Q)
def shield_only(name,Q):
    st=STYLE[name];stuff2(st);GR.clear();crystal_shield(V3(0,0,0),V3(-.35,-1,.05),V3(.12,0,1),1.);backdrop(st);area((-1.5,-2.5,1.5),(0,0,0),1.,90);area((1.5,1.,1.),(0,0,0),1.,60,st['rim'][0]);o=camera((0,0,-.08),(0,-3.4,0),24.5);o.rotation_euler.rotate_axis('Z',math.radians(-68));out(name,'shield',900,530,Q)
def main_(name,Q):
    st,F=make(name);place2(st);full=VW['full'];fv=dict(azure=24.5,void=27.,angel=29.5,hunter=28.)[name];camera((0,0,1.02 if name!='angel' else 1.10),full[1],fv);out(name,'full',1000,1300,Q)
    camera(tuple(F.hc+V3(0,0,.045)),tuple(F.hc+V3(-.62,-1.7,-.08)),19.);out(name,'head',900,690,Q)
def begin(Q):fresh(int(12 if Q<1 else 24),900,1200);vs=scene().view_settings;vs.view_transform='Standard';vs.look='None';vs.exposure=EXPO
if __name__=='__main__':
    name,Q=sys.argv[1],float(sys.argv[2])
    for w_ in sys.argv[3].split(','):begin(Q);dict(main=main_,turn=turn,attack=attack,weapon=arms_only,wings=wings_only,shield=shield_only)[w_](name,Q)
