"""clean high-tech redesign: few smooth panels, one language of light, floating blades. usage: v4.py <Q> full,head,back"""
import sys
import shard as H
from shard import *
def pmat(n,c,metal,rough,coat=1.):
    m=mat(n,srgb(c),rough=rough,metal=metal);b=m.node_tree.nodes['Principled BSDF'];b.inputs['Coat Weight'].default_value=coat;b.inputs['Coat Roughness'].default_value=.04;return m
def obj(P,faces,mt,bev=.0016,ink=.0009,smooth=True):
    me=bpy.data.meshes.new('o');me.from_pydata([list(map(float,p)) for p in P],[],[list(map(int,f)) for f in faces]);me.update()
    import bmesh
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
    if smooth:me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool));me.set_sharp_from_angle(angle=.62)
    o=bpy.data.objects.new('o',me);bpy.context.collection.objects.link(o);me.materials.append(MT[mt]);me.materials.append(MT['ink'])
    if bev:q=o.modifiers.new('b','BEVEL');q.width=bev;q.segments=2;q.limit_method='ANGLE';q.angle_limit=.6
    if ink:q=o.modifiers.new('i','SOLIDIFY');q.thickness=ink;q.offset=1;q.use_flip_normals=True;q.material_offset=1;q.use_rim=False;q.use_even_offset=False
    return o
def closed(X,out,mt,th,**k):
    n,m=X.shape[:2];Y=X+out*th;i=np.arange(n*m).reshape(n,m);N=n*m;F=[]
    for a in range(n-1):
        for b in range(m-1):q=[i[a,b],i[a,b+1],i[a+1,b+1],i[a+1,b]];F+=[[v+N for v in q],q[::-1]]
    loop=list(i[0,:])+list(i[1:,-1])+list(i[-1,-2::-1])+list(i[-2:0:-1,0])
    for a,b in zip(loop,loop[1:]+loop[:1]):F.append([a,b,b+N,a+N])
    return obj(np.vstack([X.reshape(-1,3),Y.reshape(-1,3)]),F,mt,**k)
def lit(P,r=.0021,mt='G'):P=np.asarray(P);tube(P,np.full(len(P),r),mt)
def panel(S,rows,mt='A',off=.016,th=.008,crown=.010,edge='',er=.0019,n=8,m=9):
    """a smooth plate with straight cut edges. rows: (s, phi a, phi b[, add]); edge: any of t b l r"""
    r=np.array([list(q)+[0.]*(4-len(q)) for q in rows]);Q=[]
    for i in range(len(r)-1):Q+=[r[i]+(r[i+1]-r[i])*t for t in np.linspace(0,1,n,endpoint=False)]
    Q.append(r[-1]);X=np.array([[S.at(s,a+(b-a)*t,off+ad+crown*(1-abs(2*t-1)**1.6)) for t in np.linspace(0,1,m)] for s,a,b,ad in Q]);O=outward(X,S.A,S.u);closed(X,O,mt,th)
    T=X+O*(th+.0008)
    for c,v in(('t',T[0]),('b',T[-1]),('l',T[:,0]),('r',T[:,-1])):
        if c in edge:lit(v,er)
    return T
def prism(pts,at,th,mt,edge=None,er=.0022,bev=.0035):
    """a flat cut shape: pts (u,v) placed by at(u,v,w)"""
    n=len(pts);P=[at(u,v,-th/2) for u,v in pts]+[at(u,v,th/2) for u,v in pts];F=[list(range(n))[::-1],[i+n for i in range(n)]]+[[i,(i+1)%n,(i+1)%n+n,i+n] for i in range(n)]
    obj(P,F,mt,bev=bev,smooth=False)
    if edge:
        for i,j in edge:lit([at(*pts[i],th/2+.001),at(*pts[j],th/2+.001)],er);lit([at(*pts[i],-th/2-.001),at(*pts[j],-th/2-.001)],er)
def disc(c,n,r,core=True):
    n=V3(*n);lathe([(0,0),(r,0),(r*1.05,.008),(r*.82,.018),(r*.66,.018),(r*.62,.010),(0,.010)],'S',c,tuple(n),48);torus(c+n*.019,n,r*.74,r*.07,MT['G'],k=48)
    if core:ball(c+n*.012,r*.46,MT['W'],(1,.5,1))
def torso4(F,st):
    S=torsoS(F,st);h=S.H;nz=F.neck[2];F.S=S
    gp=(w(F,'torso','ulL','ulR')-.6)*.1;X,Y,Z=F.P.T;hz=F.hz;aX=np.abs(X)
    with part('chest'):
        for g in(-1,1):
            panel(S,[(.050,g*.06,g*.70,.004),(.085,g*.05,g*1.22,.012),(.150,g*.05,g*1.00,.014),(.200,g*.05,g*.34,.004)],'A',.022,.011,.012,edge='b')
            panel(S,[(.012,g*.30,g*1.25),(.040,g*.20,g*1.55),(.060,g*.80,g*1.45)],'D',.016,.008,.004)
            panel(S,[(.092,g*.34,g*.86),(.112,g*.36,g*.92),(.138,g*.34,g*.60)],'C',.046,.004,.003,edge='tbr',er=.0014)
            panel(S,[(.215,g*.45,g*1.45),(.250,g*.36,g*1.35),(.300,g*.62,g*1.20)],'A',.014,.007,.005,edge='l',er=.0015)
            panel(S,[(.300,g*.80,g*1.55),(h-.055,g*.62,g*1.40)],'D',.012,.006,.004,edge='l',er=.0014)
        for i in range(3):
            s=.222+i*(h-.285)/3;d=(h-.285)/3-.012
            panel(S,[(s,-.36+i*.03,.36-i*.03),(s+d*.65,-.40+i*.03,.40-i*.03),(s+d,-.22,.22)],'D',.012,.007,.004,n=4);lit(S_line(S,s+d+.006,-.24,.24,.014),.0016)
        panel(S,[(h-.050,-1.5,1.5),(h-.012,-1.6,1.6)],'A',.018,.008,0,edge='tb',er=.0015,m=25)
        panel(S,[(h-.062,-.34,.34),(h+.020,-.20,.20),(h+.055,-.04,.04)],'A',.030,.008,.008,edge='lr',er=.0015)
        disc(S.at(.102,0,.050),(0,-1,.12),.040)
        lit([S.at(s,0,.040) for s in np.linspace(.140,.205,6)],.0030,'W')
    with part('back'):
        for g in(-1,1):
            panel(S,[(.030,g*1.80,g*3.00),(.130,g*1.70,g*2.95),(.205,g*2.30,g*2.95)],'A',.016,.008,.006,edge='b')
            panel(S,[(.215,g*1.80,g*2.80),(h-.06,g*2.05,g*2.75)],'D',.012,.006,.004,edge='r',er=.0014)
        lit([S.at(s,3.14159,.016) for s in np.linspace(.21,h-.05,10)],.0030)
    with part('pelvis'):
        shell(F,rmin([Z-(hz-.075+.95*aX),(hz+.075-.10*aX)-Z,gp]),MT['D'],.006,.005,5)
        rx,ry,yy=hips_(F)
        for g in(-1,1):
            o=V3(g*(rx+.004),yy-.012,hz+.045)
            at=lambda u,v,wd,o=o,g=g:o+V3(g*(u*.95+wd*.25),-wd*.9+u*.10,v+u*.0)
            prism([(-.010,.030),(.060,.045),(.092,-.075),(.052,-.215),(.020,-.090)],at,.016,'A',edge=[(2,3),(3,4)])
            prism([(.020,.015),(.052,.022),(.070,-.060),(.050,-.125),(.034,-.050)],lambda u,v,wd,a=at:a(u,v,wd+.013),.006,'C')
def S_line(S,s,a,b,add):return [S.at(s,q,add) for q in np.linspace(a,b,9)]
def arms4(F,st):
    for sd,g in S_:
        U=limbS(F,'J_Bip_%s_UpperArm'%sd,'J_Bip_%s_LowerArm'%sd,g,('ua'+sd,'la'+sd),.042);L=U.L;H_=limbS(F,'J_Bip_%s_LowerArm'%sd,'J_Bip_%s_Hand'%sd,g,('la'+sd,'ua'+sd),.036);K=H_.L;o=1.35
        with part('uarm'+sd):
            panel(U,[(.10,o-1.0,o+1.0),(L*.78,o-.75,o+.75),(L*.88,o-.25,o+.25)],'D',.008,.006,.004);lit([U.at(s,o,.022) for s in np.linspace(.12,L*.76,6)],.0018)
        with part('farm'+sd):
            panel(H_,[(.012,o-.35,o+.35,.026),(.045,o-1.5,o+1.5,.012),(K*.62,o-1.35,o+1.35,.004),(K*.96,o-.85,o+.85)],'A',.012,.009,.006,edge='tb',er=.0017)
            panel(H_,[(.040,o-.45,o+.45,.012),(K*.55,o-.34,o+.34,.008),(K*.72,o-.06,o+.06,.006)],'C',.028,.005,.004,edge='lr',er=.0014)
            panel(H_,[(.03,o+1.9,o+4.4),(K*.90,o+2.2,o+4.1)],'D',.008,.006,.003)
        e=F.J['J_Bip_%s_LowerArm'%sd];up=unit(F.J['J_Bip_%s_UpperArm'%sd]-e);bk=unit(H_.at(.05,o,.0)-H_.at(.05,o,-.03))
        with part('elb'+sd):
            at=lambda u,v,wd,e=e,up=up,bk=bk:e+bk*(.040+u)+up*v+np.cross(up,bk)*wd
            prism([(-.004,-.035),(.030,.0),(.052,.120),(.012,.055),(-.006,.020)],at,.012,'A',edge=[(1,2)])
def shoulders4(F,st):
    for sd,g in S_:
        c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.008,0,.006);q=lambda x,y,z:c+V3(g*x,y,z)
        def sec(x,w_,zl,zs,zt):return [q(x,-w_,zl),q(x,-w_*.86,zs),q(x,-w_*.28,zt),q(x,w_*.28,zt),q(x,w_*.86,zs),q(x,w_,zl)]
        def open_(secs,mt,th=.010):
            n=len(secs[0]);inner=[[p+(c-V3(g*.01,0,.035)-p)/np.linalg.norm(c-V3(g*.01,0,.035)-p)*th for p in r] for r in secs]
            loft([o+i[::-1] for o,i in zip(secs,inner)],mt)
        with part('sho'+sd):
            a=[sec(-.035,.068,.030,.066,.082),sec(.050,.098,-.010,.064,.096),sec(.130,.074,.012,.076,.108),sec(.245,.012,.150,.162,.170)]
            open_(a,'A')
            for i in(0,5):lit([r[i] for r in a],.0024)
            lit([r[2]+V3(0,0,.002) for r in a],.0018)
            b=[sec(.005,.090,-.058,-.004,.020),sec(.080,.094,-.060,-.010,.020),sec(.155,.034,-.012,.022,.038)]
            open_(b,'C')
            for i in(0,5):lit([r[i] for r in b],.0018)
            t=[sec(-.030,.040,.078,.098,.112),sec(.060,.050,.094,.120,.132),sec(.175,.006,.200,.208,.212)]
            open_(t,'A',.008);lit([r[0] for r in t],.0018);lit([r[5] for r in t],.0018)
            disc(q(.040,-.104,.012),(g*.25,-1,0),.022)
def legs4(F,st):
    for sd,g in S_:
        U=limbS(F,'J_Bip_%s_UpperLeg'%sd,'J_Bip_%s_LowerLeg'%sd,g,('ul'+sd,'ll'+sd),.075);S=limbS(F,'J_Bip_%s_LowerLeg'%sd,'J_Bip_%s_Foot'%sd,g,('ll'+sd,'ul'+sd),.055);L=U.L;K=S.L;kn=F.J['J_Bip_%s_LowerLeg'%sd];an=F.J['J_Bip_%s_Foot'%sd]
        with part('thi'+sd):
            panel(U,[(.085,.05,1.75),(.125,-.25,2.00),(L*.66,-.55,1.45),(L*.84,-.30,.55)],'A',.010,.008,.005,edge='lb',er=.0016)
            panel(U,[(.115,.75,1.40),(L*.52,.40,.95),(L*.68,.30,.55)],'C',.024,.004,.003,edge='lr',er=.0013)
            panel(U,[(.14,-1.25,-.55),(L*.74,-1.15,-.75)],'D',.008,.006,.003,edge='r',er=.0014)
            panel(U,[(.14,2.45,3.80),(L*.80,2.75,3.55)],'D',.008,.006,.003)
        with part('kne'+sd):
            fy=min(U.at(L*.97,0,0)[1],S.at(.02,0,0)[1]);c=V3(kn[0],fy-.024,kn[2])
            at=lambda u,v,wd,c=c:c+V3(u,-wd-.012*(1-abs(u)/.05),v)
            prism([(0,.085),(.040,.022),(.028,-.040),(0,-.058),(-.028,-.040),(-.040,.022)],at,.016,'A',edge=[(0,1),(5,0)])
            prism([(0,.040),(.014,.006),(0,-.028),(-.014,.006)],lambda u,v,wd,a=at:a(u,v,wd+.014),.006,'C');lit([at(0,.030,.020),at(0,-.020,.020)],.0028,'W')
        with part('shi'+sd):
            panel(S,[(.055,-.55,.55,.012),(.090,-1.35,1.35,.012),(K*.45,-1.05,1.05,.010),(K*.86,-.75,.75),(K*.97,-.20,.20,.008)],'A',.012,.009,.010,edge='b',er=.0017)
            lit([S.at(s,0,.047) for s in np.linspace(.095,K*.84,12)],.0030)
            for m in(1,-1):
                panel(S,[(.06,m*1.55,m*2.95),(K*.30,m*1.45,m*3.05,.014),(K*.72,m*2.00,m*2.90)],'C' if 0 else 'D',.010,.008,.004,edge='l',er=.0017)
            at=lambda u,v,wd,S=S,g=g:S.at(.19,g*1.55,.022)+V3(g*(u+wd*.15),wd+u*.35,v)
            prism([(-.004,-.060),(.022,-.010),(.040,.130),(.006,.060)],at,.012,'A',edge=[(1,2)])
        with part('foot'+sd):
            f=F.J['J_Bip_%s_ToeBase'%sd]-an;f=unit(V3(f[0],f[1],0));f=unit(f+V3(g*.08,0,0));r=V3(-f[1],f[0],0)*g;r=r if r[0]*g>0 else -r;p=lambda a,b,z:V3(an[0],an[1],0)+f*a+r*b+V3(0,0,z)
            def hull(a_,hw,tp,bt,mt):
                P=[];n=8
                for a,h,t,b in zip(a_,hw,tp,bt):P+=[p(a,-h,b),p(a,-h,b+(t-b)*.45),p(a,-h*.55,t),p(a,h*.55,t),p(a,h,b+(t-b)*.45),p(a,h,b),p(a,h*.5,b-.002),p(a,-h*.5,b-.002)]
                Fc=[[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(len(a_)-1) for j in range(n)]+[list(range(n)),list(range((len(a_)-1)*n,len(a_)*n))]
                obj(P,Fc,mt,bev=.004,smooth=False)
            hull([-.062,-.020,.050,.120],[.034,.046,.048,.047],[.115,.150,.120,.078],[.022,.022,.018,.006],'D')
            hull([.045,.110,.190,.262],[.052,.053,.040,.010],[.088,.092,.056,.020],[.014,.004,.002,.004],'A')
            hull([-.085,-.035,.000],[.026,.050,.052],[.100,.120,.095],[.030,.028,.030],'A')
            for b in(-1,1):lit([p(-.05,b*.052,.062),p(.05,b*.056,.050),p(.17,b*.047,.030),p(.245,b*.022,.020)],.0022)
def loft(rings,mt,closed_=True,caps=True,bev=.0022,ink=.0009):
    n=len(rings[0]);P=[q for r in rings for q in r];F=[]
    for i in range(len(rings)-1):
        for j in range(n if closed_ else n-1):k=(j+1)%n;F.append([i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j])
    if caps:F+=[list(range(n))[::-1],list(range((len(rings)-1)*n,len(rings)*n))]
    return obj(P,F,mt,bev=bev,ink=ink,smooth=False)
def helmet4(F,st):
    c=F.headP+V3(0,-.016,.128);F.hc=c;k=.98
    q=lambda x,y,z:c+V3(x*k,y*k,z*k)
    def ring(z,yf,xc,yc,xs,ys,xb,yb,yk):
        h=[(0,yf),(xc,yc),(xs,ys),(xb,yb),(0,yk)];return [q(x,y,z) for x,y in h]+[q(-x,y,z) for x,y in h[-2:0:-1]]
    with part('helm'):
        # white shell above the visor
        loft([ring(.022,-.108,.060,-.082,.082,-.004,.060,.074,.094),ring(.066,-.098,.056,-.074,.078,.002,.056,.076,.096),ring(.104,-.062,.040,-.048,.056,.008,.040,.062,.080),ring(.124,-.018,.018,-.012,.024,.016,.018,.040,.050)],'A')
        # dark face under it
        loft([ring(-.108,-.070,.018,-.062,.034,-.030,.024,.010,.016),ring(-.056,-.096,.048,-.074,.072,-.008,.052,.060,.074),ring(.022,-.100,.056,-.076,.078,-.004,.056,.070,.088)],'D')
        V=lambda u,v,y:q(u,y,v)
        def band(pts,off,mt,th=.006):
            P=[q(x,y-off,z) for x,y,z in pts];Q=[q(x,y-off+th,z) for x,y,z in pts];n=len(pts);obj(P+Q,[list(range(n)),[i+n for i in range(n)][::-1]]+[[i,(i+1)%n,(i+1)%n+n,i+n] for i in range(n)],mt,bev=.001,ink=.0006,smooth=False)
        for g in(-1,1):
            band([(0,-.111,-.014),(g*.060,-.084,.004),(g*.083,-.012,.016),(g*.083,-.012,.030),(g*.060,-.084,.028),(0,-.111,.014)],.003,'eye')
            lit([q(0,-.119,-.001),q(g*.058,-.092,.016),q(g*.084,-.016,.025)],.0022,'W')
            # brow
            band([(0,-.114,.018),(g*.062,-.086,.032),(g*.086,-.010,.034),(g*.082,-.010,.052),(g*.052,-.080,.058),(0,-.106,.040)],.004,'A')
            # jaw guards
            band([(g*.016,-.092,-.110),(g*.048,-.084,-.062),(g*.076,-.020,-.022),(g*.080,-.008,-.060),(g*.052,-.050,-.096)],.004,'A')
            lit([q(g*.020,-.098,-.104),q(g*.051,-.089,-.062),q(g*.079,-.022,-.022)],.0018)
        band([(-.013,-.100,-.040),(.013,-.100,-.040),(.009,-.090,-.104),(0,-.086,-.116),(-.009,-.090,-.104)],.004,'S')
        for z in(-.056,-.070,-.084):lit([q(-.009,-.103,z),q(.009,-.103,z)],.0016)
    with part('helm2'):
        for g in(-1,1):
            e=q(g*.086,.004,.004);disc(e,(g,0,0),.028)
            sw=lambda u,v,wd,e=e,g=g:e+V3(g*(.012+wd+u*.22),u,v+u*.0)
            prism([(-.036,.010),(-.004,.044),(.175,.215),(.070,.040),(.022,-.022)],sw,.009,'A',edge=[(1,2),(2,3)],er=.0019)
            prism([(.000,-.014),(.040,.000),(.150,.062),(.050,-.030)],lambda u,v,wd,a=sw:a(u,v,wd-.006),.006,'C',edge=[(1,2)],er=.0014)
        cr=lambda u,v,wd:q(wd,u,v)
        prism([(-.110,.052),(-.135,.098),(-.070,.150),(.090,.205),(.040,.128),(-.020,.122)],cr,.012,'A',edge=[(1,2),(2,3)],er=.0022)
        prism([(-.108,.075),(-.070,.128),(.020,.158),(-.050,.118)],cr,.018,'C',edge=[(0,1),(1,2)],er=.0016)
    with part('neck'):
        n0=F.neck+V3(0,.006,0);lathe([(.070,-.050),(.056,-.028),(.045,.0),(.042,.030),(.046,.075)],'D',n0,(0,-.12,1),32)
        for z,r in((.000,.049),(.022,.047)):torus(n0+V3(0,-.012*z/.05,z),(0,-.12,1),r,.0030,MT['S'],k=48)
def wings4(F,st):
    b=back_y(F)+.075;nz=F.neck[2];hub=V3(0,b,nz-.115)
    with part('hub'):
        disc(hub,(0,1,0),.062);torus(hub,(0,1,0),.105,.009,MT['A'],k=64);torus(hub+V3(0,.006,0),(0,1,0),.130,.0030,MT['G'],k=96)
    with part('wing'):
        for g in(-1,1):
            for i,(a,L,s0) in enumerate(((40,.66,.22),(15,.80,.24),(-11,.72,.24),(-38,.56,.22))):
                a=math.radians(a);d=V3(g*math.cos(a),0,math.sin(a));up=V3(-g*math.sin(a),0,math.cos(a));o=hub+V3(0,.045+.012*i,0)+d*s0
                at=lambda u,v,wd,o=o,d=d,up=up:o+d*u+up*v+V3(0,.10*(u/L)**2+wd,0)
                prism([(0,-.012),(.055,.034),(L*.62,.038),(L,.004),(L*.66,.000),(.10,-.012)],at,.022,'A',edge=[(1,2),(2,3)])
                prism([(.070,-.024),(L*.64,-.012),(L*1.06,-.006),(L*.74,-.074),(.20,-.066)],at,.008,'X',edge=[(2,3),(3,4),(4,0)],er=.0026)
                prism([(.10,.004),(L*.40,.008),(L*.36,.024),(.13,.024)],lambda u,v,wd,a_=at:a_(u,v,wd-.016),.006,'C')
                lit([at(.12,-.004,-.0135),at(L*.66,.006,-.0135)],.0022)
                prism([(-.050,-.016),(.000,-.028),(.030,-.004),(.000,.022),(-.050,.012)],at,.030,'D')
                lit([hub+d*.135,o-d*.045],.0045,'W')
def sword4(c,d,face):
    d=unit(d);f=unit(np.asarray(face,float)-d*(np.asarray(face,float)@d));s=np.cross(d,f);at=lambda u,v,wd:c+d*v+s*u+f*wd
    cyl(at(0,-.14,0),at(0,.07,0),.0115,'D')
    for z in(-.11,-.07,-.03,.01):lathe([(.0118,-.004),(.0145,0),(.0118,.004)],'S',at(0,z,0),d)
    prism([(-.018,-.13),(.018,-.13),(.024,-.165),(0,-.195),(-.024,-.165)],at,.024,'A')
    prism([(-.075,.055),(-.030,.070),(.030,.070),(.075,.110),(.040,.140),(-.030,.135),(-.060,.100)],at,.034,'A',edge=[(2,3),(6,0)])
    prism([(-.040,.135),(.018,.140),(.040,.20),(.040,.86),(-.040,1.02),(-.052,.30)],at,.007,'Xs',edge=[(3,4),(4,5),(5,0)],er=.0034)
    prism([(-.012,.135),(.040,.16),(.052,.80),(.022,.88),(.004,.30)],at,.018,'A',edge=[(1,2)])
    lit([at(-.020,.19,.006),at(-.022,.90,.006)],.0030,'W');disc(at(0,.103,.017),tuple(f),.022)
def pose4(arm):
    for s,g in S_:
        axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*7);axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,0,1),g*14);axis_turn(arm,'J_Bip_%s_Foot'%s,(0,1,0),g*7);axis_turn(arm,'J_Bip_%s_UpperArm'%s,(0,1,0),g*9);axis_turn(arm,'J_Bip_%s_LowerArm'%s,(1,0,0),-16);axis_turn(arm,'J_Bip_%s_LowerArm'%s,(0,1,0),g*4);fist(arm,s,.95)
    axis_turn(arm,'J_Bip_C_Neck',(1,0,0),6)
def build(sword=True):
    st=dict(H.STYLE['azure']);stuff2(st);GR.clear()
    MT.update(A=pmat('pA','#e9edf7',.30,.24),D=pmat('pD','#252a3c',.85,.30,.5),C=pmat('pC','#1746e6',.55,.16),S=pmat('pS','#9aa3bd',1.,.22,.3))
    F=figure('HairSample_Male','Vita',legs=1.17,head_k=.93,pose=pose4,fine=2,head=False,suitm=H.MT_D,glove='#0c0d14');F.shells=[];F.ncast=-1
    torso4(F,st);arms4(F,st);hands(F,st);shoulders4(F,st);legs4(F,st);helmet4(F,st);wings4(F,st)
    if sword:
        with part('sword'):
            c,a,f,p=grip(F,'R');sword4(c,V3(-.42,-.22,-.88),V3(.15,-1,.1))
    return st,F
if __name__=='__main__':
    Q=float(sys.argv[1])
    for v in sys.argv[2].split(','):
        begin(Q);st,F=build(v!='back');s=scene();wi,he=(1000,1300) if v!='head' else (1000,900)
        if v=='back':backdrop(st);lights(st);camera((0,0,1.04),(1.7,6,1.3),27.)
        else:
            place2(st)
            if v=='full':camera((0,0,1.01),(-1.25,-5.6,.40),26.)
            else:camera(tuple(F.hc+V3(0,0,-.10)),tuple(F.hc+V3(-.72,-2.0,-.16)),23.)
        out('v4',v,wi,he,Q)
