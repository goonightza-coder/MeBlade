"""hi-tech, second pass: heavier armour, two-tier wings, white-gold-blue, bigger sword, heroic stance. usage: v7.py <Q> full,head,back"""
import sys
import shard as H
from shard import *
import v4 as V
from v4 import obj,closed,lit,panel,prism,disc,pmat
old=dict(torso=V.torso4,legs=V.legs4,arms=V.arms4,helm=V.helmet4,sho=V.shoulders4,stuff=V.stuff2)
def stuff(st):
    old['stuff'](st)
def gold_mats():
    MT['Au']=pmat('pAu','#f0b445',1.,.20,.5)
def bulk(k_off,k_w):
    """make the smooth plates stand further from the body while f runs"""
    class B:
        def __enter__(s):s.p=V.panel;V.panel=lambda S,rows,mt='A',off=.016,th=.008,crown=.010,**k:s.p(S,rows,mt,off*k_off,th*1.15,crown*k_w,**k)
        def __exit__(s,*a):V.panel=s.p
    return B()
def torso7(F,st):
    gold_mats()
    with bulk(1.30,1.6):old['torso'](F,st)
    S=F.S;h=S.H
    with part('chest7'):
        for g in(-1,1):
            panel(S,[(.038,g*.14,g*.60),(.070,g*.20,g*1.12),(.096,g*.36,g*1.02)],'A',.046,.010,.008,edge='b')
            lit([S.at(s,g*q,.064) for s,q in((.048,.20),(.082,1.06),(.108,.98))],.0030,'Au')
            lit([S.at(s,g*q,.050) for s,q in((.165,.95),(.200,.38),(.225,.05))],.0030,'Au')
            panel(S,[(.225,g*.55,g*1.55),(.275,g*.45,g*1.45),(.325,g*.80,g*1.40)],'A',.030,.010,.008,edge='b')
            panel(S,[(.175,g*1.25,g*1.90),(.260,g*1.55,g*2.10)],'C',.030,.008,.004,edge='l')
def pelvis7(F,st):
    rx,ry,yy=hips_(F);hz=F.hz
    with part('skirt'):
        for g in(-1,1):
            o=V3(g*(rx+.022),yy-.004,hz+.050)
            at=lambda u,v,wd,o=o,g=g:o+V3(g*(u*.96+wd*.28+max(-v,0)*.10),-wd*.9+u*.22,v)
            prism([(-.006,.040),(.075,.058),(.135,-.085),(.092,-.300),(.040,-.130)],at,.018,'A',edge=[(2,3),(3,4)])
            prism([(.030,.020),(.070,.030),(.105,-.085),(.084,-.200),(.052,-.085)],lambda u,v,wd,a=at:a(u,v,wd+.014),.007,'C',edge=[(2,3)],er=.0016)
            lit([at(-.006,.040,.012),at(.075,.058,.012),at(.135,-.085,.012)],.0032,'Au')
            b=V3(g*.055,yy+ry+.030,hz+.040);bt=lambda u,v,wd,b=b,g=g:b+V3(g*u,wd-v*.22,v)
            prism([(-.030,.030),(.050,.040),(.095,-.180),(.070,-.390),(.000,-.160)],bt,.016,'A',edge=[(2,3),(3,4)])
def legs7(F,st):
    with bulk(1.45,1.9):old['legs'](F,st)
    for sd,g in S_:
        U=limbS(F,'J_Bip_%s_UpperLeg'%sd,'J_Bip_%s_LowerLeg'%sd,g,('ul'+sd,'ll'+sd),.075);S=limbS(F,'J_Bip_%s_LowerLeg'%sd,'J_Bip_%s_Foot'%sd,g,('ll'+sd,'ul'+sd),.055);L=U.L;K=S.L
        with part('thi7'+sd):
            panel(U,[(.10,2.20,4.10),(L*.55,2.35,3.95),(L*.82,2.90,3.40)],'A',.022,.009,.008,edge='b')
            lit([U.at(s,q,.052) for s,q in((.092,.05),(.130,2.02),(L*.66,1.47))],.0030,'Au')
        with part('shi7'+sd):
            panel(S,[(.045,2.35,3.95),(K*.22,2.00,4.30,.016),(K*.55,2.50,3.80,.006),(K*.80,3.00,3.30)],'A',.022,.010,.008,edge='b')
            panel(S,[(K*.12,2.95,3.35),(K*.40,2.95,3.35)],'C',.048,.005,.003,edge='tblr',er=.0016)
            panel(S,[(K*.82,-1.25,1.25),(K*.90,-1.55,1.55),(K*.97,-.60,.60)],'A',.034,.010,.006,edge='tb',er=.0018)
            lit([S.at(s,q,.050) for s,q in((.050,-.56),(.090,-1.36),(K*.45,-1.06),(K*.84,-.76))],.0030,'Au')
            lit([S.at(s,q,.050) for s,q in((.050,.56),(.090,1.36),(K*.45,1.06),(K*.84,.76))],.0030,'Au')
def arms7(F,st):
    with bulk(1.5,1.8):old['arms'](F,st)
    for sd,g in S_:
        U=limbS(F,'J_Bip_%s_UpperArm'%sd,'J_Bip_%s_LowerArm'%sd,g,('ua'+sd,'la'+sd),.042);H_=limbS(F,'J_Bip_%s_LowerArm'%sd,'J_Bip_%s_Hand'%sd,g,('la'+sd,'ua'+sd),.036);K=H_.L;o=1.35
        with part('uarm7'+sd):panel(U,[(.085,o-1.3,o+1.3),(U.L*.55,o-.9,o+.9),(U.L*.72,o-.15,o+.15)],'A',.022,.008,.006,edge='b')
        with part('farm7'+sd):
            panel(H_,[(K*.40,o-1.7,o+1.7),(K*.72,o-1.9,o+1.9),(K*.98,o-1.1,o+1.1)],'A',.030,.009,.006,edge='t',er=.0018)
            lit([H_.at(s,o+q,.047) for s,q in((K*.40,-1.7),(K*.72,-1.9),(K*.98,-1.1))],.0030,'Au')
def shoulders7(F,st):
    J=dict(F.J);before=set(bpy.data.objects);old['sho'](F,st)
    new=[o for o in bpy.data.objects if o not in before]
    for sd,g in S_:
        c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.008,0,.006);m=M.Matrix.Translation(c.tolist())@M.Matrix.Scale(1.16,4)@M.Matrix.Translation((-c).tolist())
        for o in new:
            if np.mean([v.co.x for v in o.data.vertices])*g>0 if o.type=='MESH' else False:o.matrix_world=m@o.matrix_world
        with part('sho7'+sd):
            q=lambda x,y,z:c+V3(g*x*1.16,y*1.16,z*1.16)
            for yy_ in(-.100,.100):lit([q(-.035,yy_*.68,.030),q(.050,yy_,-.010),q(.130,yy_*.76,.012),q(.245,yy_*.13,.150)],.0042,'Au')
            lit([q(-.030,-.040,.098),q(.060,-.050,.120),q(.175,-.006,.208)],.0036,'Au')
def helmet7(F,st):
    before=set(bpy.data.objects);old['helm'](F,st)
    c=F.hc;m=M.Matrix.Translation(c.tolist())@M.Matrix.Scale(1.07,4)@M.Matrix.Translation((-c).tolist())
    for o in set(bpy.data.objects)-before:o.matrix_world=m@o.matrix_world
    k=1.05;q=lambda x,y,z:c+V3(x*k,y*k,z*k)
    with part('crown'):
        # one crest running front to back, gold edged
        ridge=lambda u,v,wd:q(wd,u,v)
        prism([(-.108,.050),(-.080,.130),(.010,.182),(.140,.196),(.052,.140),(-.030,.122)],ridge,.020,'Au',edge=[(1,2),(2,3)],er=.0020)
        for g in(-1,1):lit([q(0,-.122,.040),q(g*.063,-.092,.056),q(g*.090,-.012,.054),q(g*.070,.060,.080)],.0026,'Au')
        ball(q(0,-.121,.040),.010,MT['W'],(1,.5,1))
def wings7(F,st):
    b=back_y(F)+.080;nz=F.neck[2];hub=V3(0,b,nz-.115)
    cols=[crystal_('w%d'%i,*c_,power=1.15) for i,c_ in enumerate((('#06205e','#1478ff','#8ae8ff'),('#1c0c6e','#6a3cff','#d0b8ff'),('#3a0660','#c62cf0','#ffb8f4')))]
    for i,c_ in enumerate(cols):MT['w%d'%i]=c_
    with part('hub'):
        disc(hub,(0,1,0),.066);torus(hub,(0,1,0),.110,.010,MT['Au'],k=64);torus(hub+V3(0,.008,0),(0,1,0),.138,.0034,MT['G'],k=96)
        hc=V3(0,b+.03,nz+.13)
        torus(hc,(0,1,0),.235,.0065,MT['Au'],k=128);torus(hc,(0,1,0),.262,.0030,MT['G'],k=128)
        for i in range(8):
            a=i*tau/8+tau/16;d=V3(math.cos(a),0,math.sin(a));s_=np.cross(d,(0,1,0))
            prism([(.270,0),(.305,.016),(.372,0),(.305,-.016)],lambda u,v,wd,d=d,s_=s_:hc+d*u+s_*v+V3(0,wd,0),.008,'w1' if i%2 else 'w0')
    with part('wing'):
        for g in(-1,1):
            for i,(a,L,s0,ci,W_) in enumerate(((50,.74,.20,0,1.15),(23,.96,.23,1,1.30),(-5,.86,.24,1,1.15),(-33,.66,.23,2,1.0),(-60,.52,.20,2,.85))):
                a=math.radians(a);d=V3(g*math.cos(a),0,math.sin(a));up=V3(-g*math.sin(a),0,math.cos(a));o=hub+V3(0,.050+.012*i,0)+d*s0
                at=lambda u,v,wd,o=o,d=d,up=up,L=L,W_=W_:o+d*u+up*v*W_+V3(0,.12*(u/L)**2+wd,0)
                prism([(0,-.014),(.070,.040),(L*.40,.052),(L*.46,.030),(L*.72,.040),(L*1.02,.006),(L*.64,.000),(.11,-.014)],at,.024,'A')
                lit([at(.070,.040,-.015),at(L*.40,.052,-.015),at(L*.46,.030,-.015),at(L*.72,.040,-.015),at(L*1.02,.006,-.015)],.0036,'Au')
                prism([(.075,-.026),(L*.64,-.014),(L*1.14,-.004),(L*.86,-.060),(L*.80,-.048),(L*.62,-.098),(.22,-.078)],at,.010,'w%d'%ci,edge=[(2,3),(4,5),(5,6),(6,0)],er=.0030)
                lit([at(.12,-.040,-.008),at(L*1.02,-.014,-.008)],.0028,'W')
                prism([(.11,.006),(L*.36,.012),(L*.32,.036),(.15,.034)],lambda u,v,wd,a_=at:a_(u,v,wd-.018),.007,'C',edge=[(0,1)],er=.0016)
                prism([(-.050,-.018),(.000,-.032),(.034,-.004),(.000,.026),(-.050,.014)],at,.032,'D')
                lit([hub+d*.142,o-d*.045],.0048,'W')
def sword7(c,d,face):
    d=unit(d);f=unit(np.asarray(face,float)-d*(np.asarray(face,float)@d));s=np.cross(d,f);at=lambda u,v,wd:c+d*v+s*u*1.35+f*wd
    cyl(at(0,-.15,0),at(0,.07,0),.012,'D')
    for z in(-.12,-.08,-.04,.00):lathe([(.0122,-.004),(.0152,0),(.0122,.004)],'Au',at(0,z,0),d)
    prism([(-.018,-.14),(.018,-.14),(.030,-.185),(0,-.235),(-.030,-.185)],at,.026,'Au')
    for g in(-1,1):prism([(g*.012,.045),(g*.075,.060),(g*.135,.190),(g*.070,.135),(g*.030,.130)],at,.022,'A',edge=[(1,2)])
    prism([(-.040,.050),(.040,.050),(.050,.120),(0,.160),(-.050,.120)],at,.040,'Au')
    prism([(-.040,.140),(.022,.150),(.042,.24),(.026,.30),(.052,.34),(.052,.90),(-.002,1.12),(-.048,.94),(-.058,.34)],at,.008,'w1',edge=[(5,6),(6,7),(7,8),(8,0),(3,4),(4,5)],er=.0036)
    prism([(-.014,.150),(.014,.160),(.020,.80),(0,.96),(-.020,.80)],at,.022,'A',edge=[(0,4),(1,2)],er=.0022)
    lit([at(0,.19,.013),at(0,.90,.013)],.0046,'W');lit([at(0,.19,-.013),at(0,.90,-.013)],.0046,'W')
    disc(at(0,.100,.022),tuple(f),.026)
def pose7(arm):
    T=axis_turn
    for s,g in S_:
        T(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*11);T(arm,'J_Bip_%s_UpperLeg'%s,(0,0,1),g*20);T(arm,'J_Bip_%s_Foot'%s,(0,1,0),g*11);fist(arm,s,.95)
    T(arm,'J_Bip_R_UpperArm',(0,1,0),-1);T(arm,'J_Bip_R_LowerArm',(1,0,0),-24);T(arm,'J_Bip_R_LowerArm',(0,1,0),6)
    T(arm,'J_Bip_L_UpperArm',(0,1,0),3);T(arm,'J_Bip_L_LowerArm',(1,0,0),-30);T(arm,'J_Bip_L_LowerArm',(0,1,0),-6)
    T(arm,'J_Bip_L_UpperLeg',(1,0,0),-10);T(arm,'J_Bip_L_LowerLeg',(1,0,0),10);T(arm,'J_Bip_C_Neck',(1,0,0),7)
def torso_all(F,st):torso7(F,st);pelvis7(F,st)
V.torso4=torso_all;V.legs4=legs7;V.arms4=arms7;V.shoulders4=shoulders7;V.helmet4=helmet7;V.wings4=wings7;V.sword4=lambda *a:None;V.pose4=pose7
if __name__=='__main__':
    Q=float(sys.argv[1])
    for v in sys.argv[2].split(','):
        begin(Q);st,F=V.build(False)
        if v!='back':
            with part('sword'):
                c,a,f,p=grip(F,'R');sword7(c,V3(-.44,-.36,-.82),V3(.25,-1,.1))
        wi,he=(1000,1300) if v!='head' else (1000,900)
        if v=='back':backdrop(st);lights(st);camera((0,0,1.04),(1.7,6,1.3),28.)
        else:
            place2(st)
            if v=='full':camera((0,0,1.04),(-1.0,-5.6,.22),30.0)
            else:camera(tuple(F.hc+V3(0,0,-.07)),tuple(F.hc+V3(-.72,-2.0,-.18)),24.)
        out('v7',v,wi,he,Q)
