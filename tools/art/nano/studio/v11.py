"""v8's four, each now with its own shoulders, chest, crown and limb pieces. usage: v11.py <Q> rose,crimson,jade,storm"""
import sys
import shard as H
from shard import *
import v2,v8
from v5 import pose5
from v4 import prism,lit,disc
from v9 import limbs
from v10 import cres,ngon
def wipe(*pre):
    for n,l in GR.items():
        if n.startswith(pre):
            for o in list(l):
                try:bpy.data.objects.remove(o,do_unlink=True)
                except ReferenceError:pass
            l.clear()
def blade(P,w_,mt='A',n=(0,-1,.15),edge='C',th=.36,er=.0024,**k):return leaf(P,w_,n,mt,th,edge=edge,er=er,**k)
flat=lambda c,u,v:(lambda x,y,w_:c+u*x+v*y+np.cross(u,v)*w_)
def sho_base(F,sd,g):
    c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.014,0,.016);return c,(lambda x,y,z:c+V3(g*x,y,z))
# ---------------- rose: tiers of feathers, winged breast, tiara, feather skirt
def rose(F):
    wipe('sho','chest2','crest2')
    for sd,g in S_:
        c,q=sho_base(F,sd,g)
        with part('shoR'+sd):
            for i,(L,up,w_,mt) in enumerate(((.24,.235,.046,'A'),(.27,.135,.050,'B'),(.25,.045,.045,'A'),(.19,-.030,.036,'A2'))):
                z=.075-i*.038;blade([q(-.040,-.040-.006*i,z),q(L*.52,-.085+.008*i,z+up*.25+.025),q(L,-.015,z+up)],w_,mt,(g*.1,-1,.35))
            for i in range(3):blade([q(.00,.05,.05),q(.06+i*.03,.09,.17+i*.02),q(.07+i*.07,.10,.30-i*.03)],.022,'X',(0,-1,.1),'W')
            ball(q(.012,-.105,.040),.024,MT['Xs']);torus(q(.012,-.100,.040),(0,1,0),.034,.005,MT['C'],k=36)
    S=F.S;nz=F.neck[2]
    with part('chestR'):
        c=S.at(.100,0,.070)
        for g in(-1,1):
            for i,(x,z,w_,mt) in enumerate(((.175,.085,.030,'A'),(.165,.020,.028,'B'),(.130,-.040,.022,'A'))):
                blade([c+V3(g*.015,-.004,-.010*i),c+V3(g*x*.55,-.022,z*.35-.012*i),c+V3(g*x,.018,z)],w_,mt,(g*.1,-1,.1))
            blade([S.at(.045,g*.25,.040),S.at(.130,g*.16,.052),S.at(.215,g*.03,.035)],.026,'A',(0,-1,0))
        ball(c+V3(0,-.018,0),.028,MT['Xs'],(1,.6,1.3));torus(c+V3(0,-.014,0),(0,1,0),.038,.006,MT['C'],k=40)
    h=F.hc
    with part('crestR'):
        t=np.linspace(0,tau,64);tube(np.array([h+V3(math.sin(a)*.120,math.cos(a)*.095+.02,.175+math.cos(a)*.035) for a in t]),np.full(64,.0058),'C')
        for i,a in enumerate(np.linspace(-1.1,1.1,5)):
            b=h+V3(math.sin(a)*.120,-math.cos(a)*.095+.02,.175-math.cos(a)*.035);blade([b,b+V3(math.sin(a)*.016,-.004,.045),b+V3(math.sin(a)*.038,0,.105-.038*abs(a))],.014,'C',(0,-1,0))
        for g in(-1,1):
            for i in range(3):blade([h+V3(g*.060,-.035,.020-.028*i),h+V3(g*.130,.010,.050-.030*i),h+V3(g*.185,.075,.135-.055*i)],.022-.003*i,'A' if i!=1 else 'B',(g*.4,-1,0))
    rx,ry,yy=hips_(F);hz=F.hz
    with part('skirtR'):
        for g in(-1,1):
            for i,a in enumerate((.75,1.25,1.75,2.3,2.85)):
                d=V3(g*math.sin(a),-math.cos(a),0);o=V3(0,yy,hz+.045)+V3(d[0]*(rx+.02),d[1]*(ry+.03),0);L=.32+.085*i
                blade([o,o+d*(.11+.02*i)+V3(0,0,-L*.55),o+d*(.15+.05*i)+V3(0,0,-L)],.052,'B' if i%2 else 'A',d,'C',.14)
                blade([o+d*.025,o+d*(.14+.02*i)+V3(0,0,-L*.36),o+d*(.17+.03*i)+V3(0,0,-L*.62)],.026,'X',d,'W',.2)
# ---------------- crimson: dragon maw on the breast, horned mountain shoulders, great horns
def crimson(F):
    wipe('sho','chest2','crest2')
    for sd,g in S_:
        c,q=sho_base(F,sd,g)
        with part('shoC'+sd):
            for x,z,r_,mt in((.010,.040,.105,'A'),(.075,.000,.092,'B'),(.130,-.045,.074,'A')):
                pts=[q(x-.055,0,z-.010),q(x+.005,-r_,z-.020),q(x+.085,0,z-.030),q(x+.005,r_,z-.020),q(x,0,z+.075)]
                T=[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(0,3,2),(0,2,1)];solid(np.array(pts),np.array([[a,b,c_,c_] for a,b,c_ in T]),mt,bev=.004)
            for x,y,L,o in((.020,0,.30,.02),(.085,-.035,.23,.07),(.140,.030,.17,.09)):
                blade([q(x,y,.075),q(x+o*.6,y,.075+L*.70),q(x+o+.085,y+.02,.075+L)],.034,'C' if x>.08 else 'A',(0,-1,0),'G',.5,k=12)
            ball(q(.050,-.095,.020),.022,MT['Xs']);torus(q(.050,-.092,.020),(0,1,0),.032,.005,MT['C'],k=36)
    S=F.S
    with part('chestC'):
        c=S.at(.120,0,.075)
        for g in(-1,1):
            blade([c+V3(g*.160,.030,.085),c+V3(g*.075,-.030,.060),c+V3(g*.008,-.040,.038)],.036,'A',(0,-1,0))
            blade([c+V3(g*.130,.030,-.080),c+V3(g*.065,-.028,-.060),c+V3(g*.008,-.038,-.036)],.030,'B',(0,-1,0))
            blade([c+V3(g*.020,-.052,.036),c+V3(g*.060,-.055,.054),c+V3(g*.108,-.035,.064)],.014,'X',(0,-1,0),'W',.8,cut=False)
            for i,x in enumerate((.022,.055,.088)):
                blade([c+V3(g*x,-.050,.028),c+V3(g*x*.85,-.058,.006),c+V3(g*x*.7,-.052,-.014-.004*i)],.0095,'X',(0,-1,0),None,.8,cut=False)
                blade([c+V3(g*(x+.012),-.048,-.030),c+V3(g*x,-.056,-.008),c+V3(g*x*.85,-.050,.008)],.0085,'X',(0,-1,0),None,.8,cut=False)
        ball(c+V3(0,-.030,-.002),.030,MT['Xs'])
    h=F.hc
    with part('crestC'):
        for g in(-1,1):
            blade([h+V3(g*.060,-.050,.055),h+V3(g*.175,-.015,.085),h+V3(g*.215,.000,.180),h+V3(g*.170,.015,.320)],.036,'C',(0,-1,0),'G',.55,k=18,prof=([0,.3,.7,1],[.8,1.,.55,0]))
            blade([h+V3(g*.070,.010,.000),h+V3(g*.140,.080,.000),h+V3(g*.175,.180,.060)],.026,'A',(g,0,0))
        blade([h+V3(0,-.095,.055),h+V3(0,-.110,.120),h+V3(0,-.070,.230)],.020,'B',(1,0,0),'C',.5)
    rx,ry,yy=hips_(F);hz=F.hz
    with part('warC'):
        o=V3(0,yy-ry-.040,hz+.040)
        blade([o,o+V3(0,-.045,-.14),o+V3(0,-.015,-.36)],.050,'B',(0,-1,0),'C',.3)
        for g in(-1,1):
            blade([o+V3(g*.06,.00,0),o+V3(g*.12,-.040,-.11),o+V3(g*.14,-.005,-.29)],.040,'A',(0,-1,0),'C',.3)
            blade([o+V3(g*.13,.04,.01),o+V3(g*.23,.01,-.07),o+V3(g*.30,.05,-.21)],.036,'C',(g*.3,-1,0),'G',.3)
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g)
        with part('spkC'+sd):
            for i,s in enumerate((.02,.10,.18)):blade([Sh.at(s+.04,g*1.3,.02),Sh.at(s-.02,g*1.45,.085),Sh.at(s-.13,g*1.5,.135-.02*i)],.026-.003*i,'C' if i==0 else 'A',(0,-1,0),'G',.5)
            for s in(.03,.11):blade([Fa.at(s+.05,1.4,.02),Fa.at(s,1.4,.080),Fa.at(s-.09,1.4,.130)],.024,'A',(0,-1,0),'C',.5)
# ---------------- jade: one crescent mantle, long arm scythes, layered leaf breast, swept mane
def jade(F):
    wipe('sho','chest2','crest2')
    cL,qL=sho_base(F,'L',1)
    with part('shoJ_L'):
        for i,(R,w_,mt,y) in enumerate(((.115,.090,'A',-.060),(.190,.075,'B',-.010),(.262,.060,'A',.040))):
            cres(flat(qL(.000,y,-.030),V3(1,0,0),V3(0,0,1)),R,w_,-.20,2.20,mt,th=.028,edge=('C','G','C')[i],er=.0042)
        for i,a in enumerate((.55,.95,1.35)):
            o=qL(math.cos(a)*.27,.045,-.03+math.sin(a)*.27);d=V3(math.cos(a),0,math.sin(a));blade([o,o+d*.085+V3(.02,0,0),o+d*.13+V3(.075,0,-.01)],.019,'C',(0,-1,0),None,.6,cut=False)
        ball(qL(.040,-.095,.030),.030,MT['eye']);torus(qL(.040,-.090,.030),(0,1,0),.044,.007,MT['C'],k=40)
    cR,qR=sho_base(F,'R',-1)
    with part('shoJ_R'):
        for i in range(5):
            z=.085-i*.047;blade([qR(-.030,-.055,z),qR(.060+.006*i,-.090,z-.020),qR(.135-.006*i,-.020,z-.085)],.040-.003*i,'A' if i%2==0 else 'B',(-.3,-1,.3))
    S=F.S;h=S.H
    with part('chestJ'):
        for row,(s,n_) in enumerate(((.048,3),(.095,2),(.142,3),(.188,2))):
            for j in range(n_):
                x=(j-(n_-1)/2)*.62;blade([S.at(s,x,.040),S.at(s+.038,x*.96,.058),S.at(s+.090,x*.82,.046)],.034,'B' if (row+j)%3==0 else 'A',S.at(s,x,.1)-S.at(s,x,0),'C',.24,er=.0022)
        c=S.at(.070,0,.078);prism([(0,.040),(.028,0),(0,-.040),(-.028,0)],lambda u,v,wd:c+V3(u,-wd,v),.022,'X');lit([c+V3(x,-.014,z) for x,z in((0,.040),(.028,0),(0,-.040),(-.028,0),(0,.040))],.0045,'C')
    hc=F.hc
    with part('crestJ'):
        for i,(a,L,up) in enumerate(((0,.34,.16),(.55,.30,.09),(-.55,.30,.09),(1.05,.26,.00),(-1.05,.26,.00))):
            r=hc+V3(math.sin(a)*.070,-math.cos(a)*.080,.065);blade([r,r+V3(math.sin(a)*.10,.09,.075+up*.3),r+V3(math.sin(a)*.16,.27,up)],.026,'A' if i%2==0 else 'B',(math.sin(a),-.3,1),'G' if i else 'C')
        for g in(-1,1):blade([hc+V3(g*.045,-.085,-.045),hc+V3(g*.085,-.100,-.100),hc+V3(g*.050,-.105,-.165)],.018,'C',(0,-1,0),None,.6,cut=False)
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g)
        with part('scyJ'+sd):
            e=Fa.at(Fa.L*.45,1.55,.045);u=unit(Fa.at(.1,1.55,.1)-Fa.at(.1,1.55,0));v=unit(F.J['J_Bip_%s_LowerArm'%sd]-F.J['J_Bip_%s_Hand'%sd])
            cres(flat(e,u,v),.20,.080,-1.0,1.40,'X',th=.012,edge='W',er=.003)
            c=Sh.at(Sh.L*.40,g*1.55,.02);cres(flat(c,unit(V3(g,.35,0)),V3(0,0,1)),.13,.052,-1.2,1.3,'A',th=.012,edge='C')
# ---------------- storm: floating slabs, lightning fins, crossed breast, ringed gauntlets
def bolt(at,pts,mt,th=.014,edge='G'):
    prism(pts,at,th,mt,bev=.002);lit([at(x,y,th/2+.001) for x,y in pts+pts[:1]],.0032,edge)
def storm(F):
    wipe('sho','chest2','crest2')
    for sd,g in S_:
        c,q=sho_base(F,sd,g)
        with part('shoS'+sd):
            for i,(x,z,r_) in enumerate(((.040,.055,.098),(.120,.125,.072),(.185,.205,.050))):
                ngon(q(x,-.020,z),(g*.45,-.55,.72),r_,.030,'A' if i!=1 else 'B','C' if i!=1 else 'G',.0042,rot=math.pi/2)
                ngon(q(x,-.020,z)+unit(V3(g*.45,-.55,.72))*.022,(g*.45,-.55,.72),r_*.48,.014,'X','W',.0026,rot=math.pi/2)
            at=lambda u,v,wd,c=c,g=g:c+V3(g*u,wd+.055,v)
            bolt(at,[(.02,.03),(.11,.15),(.085,.17),(.19,.30),(.16,.315),(.31,.46),(.14,.33),(.17,.31),(.05,.19),(.085,.17),(-.02,.05)],'C')
    S=F.S
    with part('chestS'):
        c=S.at(.115,0,.075)
        for g in(-1,1):
            for s_,mt in((1,'A'),(-1,'B')):
                at=lambda u,v,wd,g=g:c+V3(g*u,-wd+abs(u)*.35,v);z=s_
                prism([(.020,z*.020),(.060,z*.026),(.165,z*.095),(.135,z*.108),(.026,z*.050)],at,.022,mt,bev=.003);lit([at(u,v,.013) for u,v in((.020,z*.020),(.165,z*.095),(.135,z*.108),(.026,z*.050))],.0036,'C')
        ngon(c+V3(0,-.020,0),(0,-1,0),.048,.026,'D','C',.0045);ngon(c+V3(0,-.040,0),(0,-1,0),.026,.014,'Xs','W',.003)
    h=F.hc
    with part('crestS'):
        for g in(-1,1):
            at=lambda u,v,wd,g=g:h+V3(g*(.070+u),-.040+u*.35+wd,v)
            bolt(at,[(0,-.005),(.075,.060),(.055,.075),(.135,.155),(.040,.090),(.060,.072),(-.010,.035)],'C',.012)
            blade([h+V3(g*.085,0,-.010),h+V3(g*.180,.050,-.005),h+V3(g*.265,.140,.020)],.022,'A',(0,-1,.2),'G')
        blade([h+V3(0,-.095,.050),h+V3(0,-.105,.140),h+V3(0,-.050,.270)],.024,'X',(1,0,0),'W',.45)
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g);J=lambda n:F.J['J_Bip_%s_%s'%(sd,n)]
        with part('coilS'+sd):
            d=unit(J('Hand')-J('LowerArm'))
            for t,r_ in((.42,.072),(.62,.082),(.82,.070)):
                p=J('LowerArm')+(J('Hand')-J('LowerArm'))*t;torus(p,d,r_,.009,MT['C'],k=40);torus(p+d*.013,d,r_*.95,.004,MT['G'],k=40)
            for s,o in((.03,0),(.13,.02)):
                c=Sh.at(Sh.L*.45+s,g*1.6,.055+o);ngon(c,(g,-.2,0),.050-o*.6,.016,'A','G',.003,rot=math.pi/2)
HOOK=dict(rose=rose,crimson=crimson,jade=jade,storm=storm)
base_make=H.make;base_out=v8.out;LAST=[None]
base_crystal=v8.crystal_;v8.crystal_=lambda n,*a,power=.8:base_crystal(n,*a,power=.55)
def run(key,Q):
    def make_(name,pose=pose_hero,sword_=True,more=True):
        st,F=base_make(name,pose,sword_=sword_);F.S=torsoS(F,st);HOOK[key](F);LAST[0]=F
        for n,l in GR.items():
            for pre,k in(('sho',1.32),('crest',1.18),('chest'+key[0].upper(),1.14)):
                if not n.startswith(pre):continue
                if pre=='sho':sd='L' if n.endswith(('_L','L')) else 'R';c=sho_base(F,sd,1 if sd=='L' else -1)[0]
                elif pre=='crest':c=F.hc
                else:c=F.S.at(.12,0,.03)
                m=M.Matrix.Translation(c.tolist())@M.Matrix.Scale(k,4)@M.Matrix.Translation((-c).tolist())
                for o in l:
                    try:o.matrix_world=m@o.matrix_world
                    except ReferenceError:pass
        return st,F
    v8.make=make_
    def out_(name,tag,wi,he,Q):
        base_out(name,tag,wi,he,Q);F=LAST[0];t=F.hc+V3(0,0,-.13);camera(tuple(t),tuple(t+V3(-.55,-2.6,-.08)),30.);base_out(name,'up',1000,760,Q)
    v8.out=out_
    v8.run(key,Q)
if __name__=='__main__':
    for k in sys.argv[2].split(','):run(k,float(sys.argv[1]))
