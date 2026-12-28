"""four nano suits with different construction. usage: v10.py <Q> hex,moon,fort,swift"""
import sys
import shard as H
from shard import *
import v9
from v9 import base,limbs,boot,helm_base,ring
from v4 import obj,closed,lit,panel,prism,disc,pmat
def normal(S,s,q):
    n=S.at(s,q,.06)-S.at(s,q,0);return unit(n)
def frame(n,up=(0,0,1)):
    n=unit(n);u=np.cross(up,n);u=unit(u) if np.linalg.norm(u)>1e-3 else V3(1,0,0);return u,np.cross(n,u),n
def ngon(c,n,r,th,mt,edge=None,er=.0022,k=6,rot=0.,up=(0,0,1),sy=1.):
    u,v,n=frame(n,up);pts=[(math.cos(rot+i*tau/k)*r,math.sin(rot+i*tau/k)*r*sy) for i in range(k)];at=lambda x,y,w_:c+u*x+v*y+n*w_
    prism(pts,at,th,mt,bev=.0025)
    if edge:lit([at(x,y,th/2+.001) for x,y in pts+pts[:1]],er,edge)
def tiles(S,s0,s1,a,b,r,mt='A',off=.022,edge='G',alt='C',every=5):
    ds=r*1.62;i=0;s=s0
    while s<=s1:
        rad=np.linalg.norm(S.at(s,0,off)-S.at(s,math.pi,off))/2;dq=r*1.82/max(rad,.03);q=a+(dq/2 if i%2 else 0);j=0
        while q<=b+1e-6:
            alt_=(i*3+j)%every==0;n=normal(S,s,q);ngon(S.at(s,q,off+(.006 if alt_ else 0)),n,r*.98,.010,alt if alt_ else mt,edge if alt_ else None,rot=math.pi/2);q+=dq;j+=1
        s+=ds*.93;i+=1
def crystal(c,d,L,r,mt='X',k=6,edge='W'):
    d=unit(d);a=unit(np.cross((0,1,0) if abs(d[1])<.9 else (1,0,0),d));b=np.cross(d,a);ring_=lambda z,rr:[c+d*z+(a*math.cos(i*tau/k)+b*math.sin(i*tau/k))*rr for i in range(k)]
    R=[ring_(0,r*.7),ring_(L*.72,r),ring_(L,r*.04)];P=[q for x in R for q in x];F=[[i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j] for i in range(2) for j in range(k)]+[list(range(k))[::-1],list(range(2*k,3*k))]
    obj(P,F,mt,bev=.001,smooth=False)
    if edge:
        for j in range(0,k,2):lit([R[1][j],R[2][j]],.0016,edge);lit([R[0][j],R[1][j]],.0012,edge)
BK=[1.]
def box(c,u,v,w_,a,b,d,mt='A',bev=.012,taper=1.):
    u,v,w_=unit(u),unit(v),unit(w_);a*=BK[0];b*=BK[0];P=[]
    for z,t in((-d/2,1.),(d/2,taper)):
        for x,y in((-a/2,-b/2),(a/2,-b/2),(a/2,b/2),(-a/2,b/2)):P.append(c+u*x*t+v*y*t+w_*z)
    obj(P,[[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]],mt,bev=bev,smooth=False)
def cres(at,R,w_,a0,a1,mt,th=.016,edge='G',er=.0028,off=.55):
    """a crescent in the plane at(x,y,w): thick in the middle, pointed at both ends"""
    t=np.linspace(0,1,22);a=a0+(a1-a0)*t;W_=w_*np.sin(np.pi*t)**.85;out_=[(math.cos(x)*(R+y*(1-off)),math.sin(x)*(R+y*(1-off))) for x,y in zip(a,W_)];in_=[(math.cos(x)*(R-y*off),math.sin(x)*(R-y*off)) for x,y in zip(a,W_)]
    pts=out_+in_[::-1][1:-1];prism(pts,at,th,mt,bev=.002)
    lit([at(x,y,th/2+.001) for x,y in out_],er,edge);lit([at(x,y,-th/2-.001) for x,y in out_],er,edge)
def visor_head(F,sx,sz,shell_mt='A'):
    c,O=helm_base(F,sx,sz);shell(O,rmin([O.L[:,2]/.9+.13,np.full(len(O.L),1.)]),MT['D'],.006,.006,2,esm=1,rsm=(1,1))
    def front(x,z,o=.012):
        h=O.bvh.ray_cast(M.Vector((c+V3(x,-.4,z)).tolist()),M.Vector((0,1,0)));return (np.array(h[0]) if h[0] is not None else c+V3(x,-.08,z))+V3(0,-o,0)
    return c,O,front,lambda x,y,z:c+V3(x,y,z)
# ------------------------------------------------ 1 honeycomb crystal
def hexsuit():
    st,F=base('hex','#eef2fc','#141a34','#cfe4ff','#8a3cff','#38d8ff',metal=.35,rough=.22,X=('#08306a','#10b8ff','#c8fbff'));S=F.S;h=S.H;nz=F.neck[2]
    with part('torso'):
        tiles(S,.050,.200,-1.35,1.35,.040,off=.030);tiles(S,.245,h-.02,-1.6,1.6,.027,off=.018);tiles(S,.050,h-.02,1.9,4.4,.036,off=.020)
        c=S.at(.105,0,.072);ngon(c,(0,-1,.1),.062,.022,'D','G',.004,rot=math.pi/2);ngon(c+V3(0,-.018,0),(0,-1,.1),.038,.014,'X','W',.003,rot=math.pi/2)
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g)
        with part('leg'+sd):
            tiles(Th,.11,Th.L*.82,-1.7,1.7,.033,off=.018);tiles(Sh,.07,Sh.L*.90,-2.0,2.0,.029,off=.022)
            kn=F.J['J_Bip_%s_LowerLeg'%sd];crystal(V3(kn[0],Sh.at(.02,0,0)[1]-.030,kn[2]-.03),(0,-.35,1),.15,.032)
            for i,z in enumerate((.12,.22)):crystal(Sh.at(z,g*1.7,.02),V3(g*.7,.25,1),.14-.03*i,.022)
            boot(F,sd,g,'A','G')
        with part('arm'+sd):
            tiles(Fa,.04,Fa.L*.92,-.6,3.4,.025,off=.018);tiles(U,.10,U.L*.70,.3,2.8,.024,off=.012)
            for i,s in enumerate((.06,.13)):crystal(Fa.at(s,1.4,.02),Fa.at(.1,1.4,.1)-Fa.at(.1,1.4,0)+(F.J['J_Bip_%s_LowerArm'%sd]-F.J['J_Bip_%s_Hand'%sd])*.6,.13,.022)
        with part('sho'+sd):
            c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.025,0,.020)
            ngon(c+V3(g*.02,0,.055),(g*.5,-.1,1),.105,.030,'A','G',.004,up=(0,1,0))
            for d,L,r,o in(((.45,0,1),.30,.042,(0,0)),((.9,.1,.75),.24,.036,(.04,0)),((.2,-.3,1),.18,.028,(-.02,-.05)),((.3,.4,1),.20,.030,(-.01,.05)),((1,-.2,.25),.17,.030,(.07,-.01)),((.75,-.5,.5),.13,.022,(.04,-.06))):
                crystal(c+V3(g*o[0],o[1],.035),V3(g*d[0],d[1],d[2]),L,r)
    with part('helm'):
        c,O,front,q=visor_head(F,.082,.112)
        for x,z,r in((0,.085,.036),(-.050,.062,.030),(.050,.062,.030)):
            p=front(x,z,.006);ngon(p,(x*8,-1,(z-.01)*6),r,.012,'A','G',.0018,rot=math.pi/2)
        lit([front(x,.012) for x in np.linspace(-.072,.072,17)],.0125,'eye');lit([front(x,.012,.022) for x in np.linspace(-.05,.05,11)],.0035,'W')
        for g in(-1,1):
            ngon(q(g*.090,0,0),(g,0,0),.046,.022,'A','G',.003);ngon(front(g*.038,-.066,.006),(g*.5,-1,-.3),.030,.012,'A',None,rot=math.pi/2)
            for d,L in(((.35,.2,1),.19),((.7,.4,.8),.13)):crystal(q(g*.075,.01,.04),V3(g*d[0],d[1],d[2]),L,.022)
        crystal(q(0,-.075,.085),(0,-.15,1),.15,.020)
    with part('wing'):
        b=back_y(F)+.14;hub=V3(0,b,nz-.10);ngon(hub,(0,1,0),.085,.04,'D','G',.004);ngon(hub+V3(0,.03,0),(0,1,0),.045,.02,'X','W')
        for g in(-1,1):
            for i,(a,n_,r0) in enumerate(((52,5,.062),(22,6,.068),(-8,5,.062),(-38,4,.054))):
                a=math.radians(a);d=V3(g*math.cos(a),0,math.sin(a));x=.16
                for j in range(n_):
                    r=r0*(1-.11*j);x+=r*1.95;ngon(hub+d*x+V3(0,.012*j,0),(0,-1,0),r,.014,'X' if (i+j)%3 else 'A','W' if (i+j)%3 else 'G',.0026,rot=a if g>0 else math.pi-a)
                    x+=.004
    with part('sword'):
        c,a,f,p=grip(F,'R');d=unit(V3(-.45,-.35,-.82));cyl(c-d*.14,c+d*.07,.012,'D');ngon(c+d*.10,(0,-1,.1),.055,.03,'A','G')
        crystal(c+d*.12,d,.92,.055)
    return st,F
# ------------------------------------------------ 2 crescent
def moonsuit():
    st,F=base('moon','#6658b0','#0c0a1c','#f4bc48','#b040ff','#b86cff',metal=.6,rough=.22,X=('#2a0868','#a048ff','#f4d8ff'));S=F.S;h=S.H;nz=F.neck[2]
    flat=lambda c,u,v:(lambda x,y,w_:c+u*x+v*y+np.cross(u,v)*w_)
    with part('torso'):
        for g in(-1,1):
            panel(S,[(.045,g*.05,g*1.2),(.110,g*.03,g*1.4),(.190,g*.04,g*.7)],'A',.022,.010,.016,edge='b',er=.003)
            for i,(s0,w_) in enumerate(((.030,.030),(.135,.022),(.215,.016))):
                P=[S.at(s0+.095*math.sin(t*math.pi/2),g*1.55*(1-t),.050+.006*i) for t in np.linspace(0,1,18)]
                tube(np.array(P),np.sin(np.linspace(.05,.95,18)*np.pi)*w_*.55+.001,'Au' if i<2 else 'X')
        c=S.at(.095,0,.078);ball(c,.030,MT['Xs'],(1,.5,1));cres(flat(c,V3(1,0,0),V3(0,0,1)),.055,.030,math.pi*.8,math.pi*2.2,'Au',edge='W',er=.0018)
        for i in range(3):
            s=.235+i*(h-.27)/3
            for g in(-1,1):panel(S,[(s-.012,g*.55,g*1.5),(s+.025,g*.05,g*1.2),(s+.052,g*.05,g*.45)],'A',.014,.007,.006,edge='b',er=.002)
    rx,ry,yy=hips_(F);hz=F.hz
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g)
        with part('hip'+sd):
            o=V3(g*(rx+.015),yy,hz+.04)
            for i,(R,w_,dy) in enumerate(((.20,.075,-.03),(.30,.065,.02))):
                cres(flat(o+V3(g*.02*i,dy,-R*.6),V3(g,0,0),V3(0,0,1)),R,w_,-.55,1.75,'A' if i==0 else 'D',edge='Au' if i==0 else 'G')
        with part('leg'+sd):
            panel(Th,[(.12,-1.2,1.2),(Th.L*.55,-1.6,1.6,.012),(Th.L*.86,-.3,.3)],'A',.016,.009,.012,edge='tblr',er=.0022)
            panel(Sh,[(.02,-.3,.3,.03),(.09,-1.6,1.6),(Sh.L*.6,-1.1,1.1),(Sh.L*.95,-2.0,2.0,.02)],'A',.016,.010,.014,edge='tblr',er=.0025)
            kn=F.J['J_Bip_%s_LowerLeg'%sd];c=V3(kn[0],Sh.at(.02,0,0)[1]-.052,kn[2]-.02);cres(flat(c,V3(1,0,0),V3(0,0,1)),.075,.050,.1,math.pi-.1,'Au',edge='W',er=.002);ball(c+V3(0,0,.035),.018,MT['Xs'])
            s_=V3(g,.25,0);s_=unit(s_);c=Sh.at(Sh.L*.45,g*1.57,.02)
            cres(flat(c,s_,V3(0,0,1)),.14,.070,-1.15,1.25,'X',th=.012,edge='W')
            c=Th.at(Th.L*.5,g*1.57,.01);cres(flat(c,s_,V3(0,0,1)),.11,.050,-1.1,1.1,'A',th=.012,edge='Au')
            boot(F,sd,g,'A','Au')
        with part('arm'+sd):
            panel(Fa,[(.03,-.4,3.1),(Fa.L*.6,-1.2,3.9,.012),(Fa.L*.98,.3,2.4)],'A',.018,.010,.010,edge='tblr',er=.0022,m=21)
            e=Fa.at(Fa.L*.38,1.5,.03);u=unit(Fa.at(.1,1.5,.1)-Fa.at(.1,1.5,0));v=unit(F.J['J_Bip_%s_LowerArm'%sd]-F.J['J_Bip_%s_Hand'%sd])
            cres(flat(e,u,v),.15,.065,-1.0,1.35,'X',th=.012,edge='W')
        with part('sho'+sd):
            c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.015,0,.015)
            disc(c+V3(g*.04,-.075,0),(g*.3,-1,0),.040)
            for i,(R,w_,mt,y) in enumerate(((.105,.085,'A',-.045),(.165,.070,'D',0),(.228,.055,'A',.045))):
                cres(flat(c+V3(g*.0,y,-.02),V3(g,0,0),V3(0,0,1)),R,w_,-.15,2.25,mt,th=.030 if i==0 else .018,edge=('Au','G','Au')[i],er=.0036)
    with part('helm'):
        c,O,front,q=visor_head(F,.082,.110)
        for g in(-1,1):
            panel_=[front(g*x,z) for x,z in((.006,-.006),(.030,.000),(.055,.018),(.072,.040))];tube(np.array(panel_),[.003,.012,.009,.001],'eye')
            prism([(.012,-.030),(.075,-.012),(.070,-.085),(.014,-.115)],lambda u,v,w_,g=g:q(g*u,-.092+u*.45-w_,v),.012,'A')
        cres(flat(q(0,-.092,.165),V3(1,0,0),V3(0,0,1)),.112,.055,math.pi+.15,tau-.15,'Au',th=.016,edge='W',er=.0018)
        for g in(-1,1):cres(flat(q(g*.070,.02,.02),V3(0,1,0),V3(0,0,1)),.12,.048,-.1,1.7,'X',th=.010,edge='W',er=.0016)
        ball(q(0,-.108,.058),.014,MT['Xs'])
    with part('wing'):
        b=back_y(F)+.11;hub=V3(0,b,nz-.09);disc(hub,(0,1,0),.075)
        for g in(-1,1):
            for i,(R,w_,dz,a0,a1,mt) in enumerate(((.46,.14,.02,-.35,1.75,'X'),(.66,.12,-.04,-.55,1.30,'A'),(.84,.10,-.10,-.75,.85,'X'))):
                cres(flat(hub+V3(g*.02,.025*i,dz),V3(g,0,0),V3(0,0,1)),R,w_,a0,a1,mt,th=.016,edge='W' if mt=='X' else 'Au',er=.0038)
    with part('sword'):
        for sd,g in S_:
            c,a,f,p=grip(F,sd);cyl(c-V3(0,0,.06),c+V3(0,0,.06),.012,'D')
            cres(flat(c+V3(g*.13,-.02,-.10),V3(g,0,0),V3(0,0,1)),.20,.085,-2.3,1.75,'X',th=.014,edge='W',er=.003)
    return st,F
# ------------------------------------------------ 3 fortress
def fortsuit():
    st,F=base('fort','#e4e6ee','#20242e','#ff9a20','#ff6a00','#ff8a10',metal=.35,rough=.32,X=('#5a1c02','#ff7a0a','#ffe0a0'));S=F.S;h=S.H;nz=F.neck[2]
    BK[0]=1.18;X_,Y_,Z_=V3(1,0,0),V3(0,1,0),V3(0,0,1)
    with part('torso'):
        yf=S.at(.10,0,0)[1]
        for g in(-1,1):
            box(V3(g*.085,yf-.038,nz-.100),V3(1,g*.30,0),Z_,(g*.30,-1,.12),.150,.125,.085,'A',.020,.82)
            for i in range(3):lit([V3(g*(.045+i*.001),yf-.095,nz-.075-i*.022),V3(g*.115,yf-.085,nz-.068-i*.022)],.0048)
            box(V3(g*.092,yf+.01,nz-.215),X_,Z_,-Y_,.070,.100,.060,'D',.012)
        box(V3(0,yf-.075,nz-.100),X_,Z_,-Y_,.052,.165,.060,'C',.014,.7);disc(V3(0,yf-.112,nz-.105),(0,-1,0),.040)
        for i in range(3):box(V3(0,S.at(.25+i*.055,0,0)[1]-.012,nz-.25-i*.055),X_,Z_,-Y_,.135-.012*i,.042,.040,'A' if i!=1 else 'D',.008)
        panel(S,[(h-.06,-3.14,3.14),(h+.01,-3.14,3.14)],'D',.030,.014,0,m=49,edge='tb',er=.0026)
    rx,ry,yy=hips_(F);hz=F.hz
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g);J=lambda n:F.J['J_Bip_%s_%s'%(sd,n)]
        def seg(a,b,t,off=(0,0,0)):
            d=unit(b-a);u=unit(np.cross(d,(0,1,0)));v=np.cross(u,d);return a+(b-a)*t+V3(*off),u,v,d
        with part('hip'+sd):box(V3(g*(rx+.075),yy,hz-.055),V3(1,0,0),V3(0,1,0),(g*.22,0,1),.065,.160,.220,'A',.016,.75);lit([V3(g*(rx+.115),yy-.06,hz-.09),V3(g*(rx+.115),yy+.06,hz-.09)],.008)
        with part('leg'+sd):
            a,b=J('UpperLeg'),J('LowerLeg');c,u,v,d=seg(a,b,.56)
            box(c+V3(g*.008,-.050,0),u,d,np.cross(u,d)*(1 if np.cross(u,d)[1]<0 else -1),.130,.230,.070,'A',.022,.8);box(c+V3(g*.072,0,-.02),V3(0,1,0),d,V3(g,0,0),.100,.200,.050,'D',.014,.8)
            lit([c+V3(g*.008,-.090,.09),c+V3(g*.008,-.090,-.07)],.006)
            a,b=J('LowerLeg'),J('Foot');c,u,v,d=seg(a,b,.55)
            box(c+V3(0,-.012,-.01),u,d,V3(0,-1,0),.155,.300,.140,'A',.030,.78);box(c+V3(0,.062,-.02),u,d,V3(0,1,0),.110,.240,.085,'D',.018,.8)
            box(c+V3(g*.004,-.088,.0),u,d,V3(0,-1,0),.052,.200,.024,'C',.008,.7)
            for i in range(3):lit([c+V3(-.040,-.089,-.05-i*.030),c+V3(.040,-.089,-.05-i*.030)],.0050)
            for x in(-.035,.035):
                n0=c+V3(x,.110,-.05);lathe([(.020,.06),(.034,-.05),(.026,-.05),(.016,.01)],'S',n0,(0,0,1),24);ball(n0+V3(0,0,-.042),.022,MT['eye'],(1,1,.4))
            k_=J('LowerLeg');box(k_+V3(0,-.092,.01),V3(1,0,0),V3(0,0,1),V3(0,-1,0),.095,.095,.055,'D',.022,.6);disc(k_+V3(0,-.122,.01),(0,-1,0),.030)
            boot(F,sd,g,'A','G')
        with part('arm'+sd):
            a,b=J('LowerArm'),J('Hand');c,u,v,d=seg(a,b,.55)
            box(c,u,v,d,.150,.150,.240,'A',.032,.82);box(c+unit(V3(g,0,.4))*.082,d,np.cross(d,V3(g,0,.4)),V3(g,0,.4),.180,.075,.030,'D',.008,.8)
            for t in(.90,):
                p_=a+(b-a)*t;torus(p_,d,.080,.012,MT['D'],k=40);torus(p_+d*.012,d,.072,.005,MT['G'],k=40)
            box(a+(b-a)*.35+V3(0,-.078,0),V3(1,0,0),d,V3(0,-1,0),.040,.130,.020,'C',.006)
        with part('sho'+sd):
            c=J('UpperArm')+V3(g*.075,0,.050)
            box(c,(g,0,.30),(0,1,0),(-.30*g,0,1),.210,.210,.130,'A',.045,.72)
            box(c+V3(g*.055,0,-.075),(g,0,-.15),(0,1,0),(.15*g,0,1),.130,.230,.050,'D',.014)
            box(c+V3(g*.02,-.108,-.005),(g,0,.30),(-.30*g,0,1),(0,-1,0),.130,.062,.028,'C',.008)
            for i in range(3):ball(c+V3(g*(-.02+i*.036),-.126,-.015+i*.011),.013,MT['eye'])
            lit([c+V3(-g*.085,-.076,.045),c+V3(g*.085,-.076,.095)],.0055)
    with part('helm'):
        c,O,front,q=visor_head(F,.088,.102)
        box(q(0,.012,.078),(1,0,0),(0,1,0),(0,0,1),.150,.170,.062,'A',.024,.70);box(q(0,-.075,.052),(1,0,0),(0,0,1),(0,-1,.2),.150,.030,.050,'A',.008)
        lit([front(x,.008) for x in np.linspace(-.064,.064,13)],.0125,'eye')
        box(q(0,-.084,-.070),(1,0,0),(0,0,1),(0,-1,0),.090,.085,.060,'A',.020,.65)
        for i in range(3):lit([q(-.024,-.118,-.054-i*.016),q(.024,-.118,-.054-i*.016)],.0032)
        for g in(-1,1):
            box(q(g*.098,.008,-.008),(0,1,0),(0,0,1),(g,0,0),.085,.100,.036,'D',.014);disc(q(g*.117,.008,-.008),(g,0,0),.026)
            tube([q(g*.108,.02,.02),q(g*.116,.04,.19)],[.008,.004],'S');ball(q(g*.116,.04,.19),.009,MT['eye'])
        box(q(0,-.035,.118),(1,0,0),(0,1,0),(0,0,1),.030,.090,.030,'C',.008)
    with part('wing'):
        b=back_y(F)+.10;box(V3(0,b,nz-.14),X_,Z_,Y_,.230,.250,.120,'D',.030,.8);disc(V3(0,b+.07,nz-.14),(0,1,0),.070)
        for g in(-1,1):
            o=V3(g*.20,b+.03,nz-.02);d=unit(V3(g*.46,-.05,1));u=unit(np.cross(d,(0,1,0)));v=np.cross(u,d)
            box(o+d*.16,u,v,d,.135,.135,.360,'A',.030,.90);box(o+d*.44,u,v,d,.105,.105,.200,'D',.022)
            for z,r in((.34,.078),(.56,.066),(.62,.062)):torus(o+d*z,d,r,.009,MT['Au'],k=40)
            torus(o+d*.66,d,.040,.013,MT['D'],k=32);ball(o+d*.655,.036,MT['eye'],(1,1,1))
            box(o+d*.16+u*(.085 if u[0]*g>0 else -.085),d,v,u,.250,.050,.030,'C',.008)
            o=V3(g*.14,b+.02,nz-.20);d=unit(V3(g*1,.10,-.55));u=unit(np.cross(d,(0,1,0)))
            for i in range(3):
                c=o+d*(.22+.20*i);box(c,d,u,np.cross(d,u),.185,.130-.02*i,.040,'A' if i%2==0 else 'D',.014,.8);lit([c-d*.07+V3(0,-.022,0),c+d*.07+V3(0,-.022,0)],.008)
    with part('sword'):
        c,a,f,p=grip(F,'R');d=unit(V3(-.40,-.50,-.62));u=unit(np.cross(d,(0,1,0)));v=np.cross(u,d)
        cyl(c-d*.06,c+d*.04,.016,'D');o=c+d*.20+V3(0,0,.01);box(o,u,v,d,.095,.120,.280,'A',.022,.9);box(o+d*.24,u,v,d,.062,.070,.220,'D',.014)
        for z in(.20,.26,.32):torus(o+d*z,d,.048,.008,MT['Au'],k=32)
        ball(o+d*.36,.032,MT['eye']);box(o+v*.075 if v[2]>0 else o-v*.075,d,u,v,.200,.030,.030,'C',.008)
    return st,F
# ------------------------------------------------ 4 swift
def swiftsuit():
    st,F=base('swift','#f4f2f8','#1a0a14','#ff2848','#d80c30','#ff2040',metal=.4,rough=.18,X=('#5a0418','#ff1840','#ffc0c8'));S=F.S;h=S.H;nz=F.neck[2]
    def fin(o,back,up,L,w_,mt='A',edge='G',curve=.0,er=.0028):
        back=unit(back);up=unit(np.asarray(up,float)-back*(np.asarray(up,float)@back));n=np.cross(back,up)
        at=lambda x,y,z:o+back*x+up*(y+curve*(x/L)**2*L)+n*z
        pts=[(0,-w_*.55),(L*.10,w_*.55),(L*.55,w_*.36),(L,0),(L*.42,-w_*.10),(L*.20,-w_*.42)]
        prism(pts,at,.010,mt,bev=.0016);lit([at(*p,.006) for p in pts[:4]],er,edge);lit([at(*p,-.006) for p in pts[:4]],er,edge)
    with part('torso'):
        for g in(-1,1):
            panel(S,[(.045,g*.45,g*1.5),(.095,g*.05,g*1.0),(.215,g*.02,g*.10)],'A',.014,.008,.010,edge='lr',er=.0026)
            panel(S,[(.135,g*1.35,g*1.85),(.235,g*.65,g*1.45),(h-.03,g*.10,g*.35)],'C',.010,.006,.004,edge='lr',er=.002)
            for i in range(3):lit([S.at(s,g*q,.012) for s,q in((.19+i*.045,1.9),(.25+i*.045,1.2),(.30+i*.045,.45))],.0034)
        c=S.at(.090,0,.045);prism([(0,.035),(.022,0),(0,-.055),(-.022,0)],lambda u,v,w_:c+V3(u,-w_,v),.022,'X');lit([c+V3(0,-.014,.035),c+V3(0,-.014,-.055)],.004,'W')
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g);J=lambda n:F.J['J_Bip_%s_%s'%(sd,n)]
        with part('leg'+sd):
            panel(Th,[(.10,g*.4,g*2.4),(Th.L*.5,g*.6,g*1.9),(Th.L*.94,g*.0,g*.25)],'A',.010,.007,.006,edge='lr',er=.0024)
            panel(Sh,[(.02,-.15,.15,.045),(.12,-1.0,1.0),(Sh.L*.65,-.55,.55),(Sh.L*.98,-1.3,1.3,.008)],'A',.012,.008,.010,edge='lr',er=.0026)
            lit([Sh.at(s,0,.035) for s in np.linspace(.10,Sh.L*.9,10)],.0046)
            kn=J('LowerLeg');fin(V3(kn[0],Sh.at(.02,0,0)[1]-.02,kn[2]-.02),(0,-.22,1),(0,-1,0),.17,.050,'C')
            fin(Sh.at(Sh.L*.30,g*1.9,.02),(g*.45,1,.55),(0,0,1),.36,.085,'A',curve=.12)
            an=J('Foot');fin(an+V3(g*.045,.02,.01),(g*.35,1,.45),(0,0,1),.27,.075,'C',curve=.15);fin(an+V3(g*.050,.02,-.02),(g*.5,1,.0),(0,0,1),.18,.050)
            boot(F,sd,g,'A','G',heel=True)
        with part('arm'+sd):
            panel(Fa,[(.05,g*0+1.0,1.7),(Fa.L*.55,.1,2.6),(Fa.L*.98,.6,2.1)],'A',.012,.008,.008,edge='lr',er=.0024)
            e=Fa.at(Fa.L*.42,1.4,.035);dirn=unit(J('LowerArm')-J('Hand'));fin(e-dirn*.05,dirn+V3(g*.1,.2,0),Fa.at(.1,1.4,.1)-Fa.at(.1,1.4,0),.34,.085,'X','W')
        with part('sho'+sd):
            c=J('UpperArm')+V3(g*.030,0,.025)
            panel(U,[(-.01,1.0,1.9),(.06,.1,2.8),(.13,1.2,1.7)],'A',.030,.010,.012,edge='tblr',er=.0026,m=21)
            for i,(L,w_,z,mt) in enumerate(((.44,.085,.050,'A'),(.34,.065,.005,'C'),(.24,.048,-.035,'A'))):
                fin(c+V3(-g*.02,-.035+.03*i,z),(g*.85,.45,.55-.20*i),(0,0,1),L,w_,mt,curve=.16)
    with part('helm'):
        c,O,front,q=visor_head(F,.074,.108)
        for g in(-1,1):
            tube(np.array([front(g*x,z) for x,z in((.000,-.012),(.026,.004),(.052,.022),(.070,.040))]),[.006,.009,.007,.001],'eye')
            prism([(.006,-.026),(.070,.006),(.055,-.070),(.006,-.118)],lambda u,v,w_,g=g:q(g*u,-.090+u*.55-w_,v),.010,'A')
            fin(q(g*.072,-.01,-.02),(g*.45,.9,.65),(0,0,1),.32,.060,'A',curve=.1,er=.0018);fin(q(g*.070,-.02,-.055),(g*.6,.8,.15),(0,0,1),.19,.034,'C',er=.0014)
        fin(q(0,-.098,.060),(0,.60,1),(0,-1,.6),.34,.072,'C',curve=-.05,er=.002);fin(q(0,-.040,.085),(0,1,.55),(0,0,1),.36,.060,'A',curve=.05,er=.0018)
    with part('wing'):
        b=back_y(F)+.06;hub=V3(0,b,nz-.09);disc(hub,(0,1,0),.050)
        for g in(-1,1):
            o=hub+V3(g*.06,.02,.0)
            for i,(a,L,w_,mt) in enumerate(((48,1.10,.150,'X'),(31,.88,.095,'A'),(16,.66,.070,'X'),(-38,.82,.100,'X'),(-54,.56,.066,'A'))):
                a=math.radians(a);fin(o+V3(0,.015*i,-.02*i),(g*math.cos(a),.12,math.sin(a)),(0,0,1),L,w_,mt,'W' if mt=='X' else 'G',curve=.10 if a>0 else -.10,er=.0036)
        for sg in(-1,1):
            t=np.linspace(0,1,50);P=np.array([hub+V3(sg*(.08+.55*x+.08*math.sin(x*7)),.05+.2*x,-.05-.85*x+.06*math.sin(x*9+sg)) for x in t]);X=np.stack([P,P+np.outer(.050*np.sin(np.pi*t)+.002,V3(sg,0,.45))],1);patch(X,MT['E']);lit(X[:,0],.0024,'G');lit(X[:,1],.0016,'W')
    with part('sword'):
        for sd,g in S_:
            c,a,f,p=grip(F,sd);d=unit(V3(g*.50,-.34,-.78));cyl(c-d*.09,c+d*.05,.011,'D');fin(c+d*.06,d,(g,0,.6),.55,.090,'X','W',curve=.08);fin(c+d*.02,unit(np.cross(d,(0,1,0))),d,.09,.030,'A')
    return st,F
SETS=dict(hex=(hexsuit,('#02080f','#08263e','#020406'),('#40d8ff','#a070ff')),moon=(moonsuit,('#06030f','#24104a','#040208'),('#c080ff','#ffd080')),fort=(fortsuit,('#0a0604','#32180a','#050302'),('#ffa040','#80b0ff')),swift=(swiftsuit,('#0a0206','#300a18','#050204'),('#ff4060','#a0c0ff')))
if __name__=='__main__':
    Q=float(sys.argv[1])
    for k in sys.argv[2].split(','):
        fn,sky_,rim=SETS[k];begin(Q);st,F=fn()
        pst=dict(H.STYLE['azure']);pst.update(sky=sky_,rim=(tuple(srgb(rim[0])),tuple(srgb(rim[1]))),planet=(rim[0],sky_[0],rim[1]))
        place2(pst);area((-.6,-3.2,1.6),(0,0,1.0),1.8,45,(1,.98,1));camera((0,0,1.08),(-.90,-5.6,.25),31.5);out('v10'+k,'full',1000,1300,Q)
