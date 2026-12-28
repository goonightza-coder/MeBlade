"""azure, second design: few big shapes. usage: v2.py <Q> full,head,back"""
import sys
import shard as H
from shard import *
def line(pts,r=.0024,mt='G'):tube(np.array(pts),np.linspace(r,r*.6,len(pts)),mt)
def plate(S,rows,mt,off,ridge=.012,edge='G',mid=.5,er=.0022):
    """rows: (s, phi inner, phi outer, add)"""
    X=np.array([[S.at(s,a+(b-a)*t,off+ad+rg) for t,rg in((0,0),(mid,ridge),(1,0))] for s,a,b,ad in rows]);O=outward(X,S.A,S.u);skinplate(X,O,mt,.006)
    if edge:
        top=X+O*.0068
        for c in(top[:,0],top[:,2],top[0],top[-1]):line(c,er,edge)
def torso_v2(F,st):
    old_torso(F,dict(st))
    for o in list(bpy.data.objects):
        if getattr(o,'name','').startswith('chest'):pass
    S=F.S
    with part('chest2'):
        for g in(-1,1):
            plate(S,[(.030,g*.10,g*.95,.052),(.075,g*.03,g*1.25,.056),(.140,g*.04,g*1.02,.052),(.195,g*.04,g*.34,.044)],'A',.016,.018)
            plate(S,[(.070,g*.26,g*.88,.072),(.112,g*.30,g*.72,.074),(.150,g*.32,g*.42,.066)],'B',.016,.006,'W',er=.0013)
            plate(S,[(.180,g*.55,g*1.15,.036),(.225,g*.30,g*1.00,.038),(.270,g*.10,g*.34,.034)],'A2',.012,.008)
        c=S.at(.092,0,.090);lathe([(0,0),(.038,0),(.044,.010),(.033,.022),(.026,.020),(0,.020)],'C' if st.get('gold') else 'A',c,(0,-1,0),8);ball(c+V3(0,-.024,0),.021,MT['W'],(1,.45,1));torus(c+V3(0,-.020,0),(0,1,0),.029,.003,MT['G'],k=48)
def plane_plate(rows,mt,th=.009,edge='G',er=.0026):
    X=np.array(rows);nn=np.cross(np.gradient(X,axis=0),np.gradient(X,axis=1));nn=unit(nn);nn*=np.sign((nn*np.array([0,-.5,1.])).sum(-1,keepdims=True)+1e-9);skinplate(X,nn,mt,th)
    T=X+nn*(th+.001)
    for c in(T[:,0],T[:,-1],T[0],T[-1]):line(c,er,edge)
def shoulders_v2(F,st):
    for sd,g in S_:
        c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.014,0,.014);q=lambda x,y,z:c+V3(g*x*1.18,y*1.05,z*1.18)
        with part('sho'+sd):
            # crown layer: one long wing of plate that sweeps up and out
            plane_plate([[q(-.035,-.075,.050),q(-.040,0,.085),q(-.035,.070,.050)],[q(.060,-.095,.055),q(.060,0,.115),q(.060,.080,.055)],[q(.140,-.070,.075),q(.145,0,.130),q(.140,.060,.075)],[q(.262,-.006,.200),q(.264,0,.206),q(.262,.006,.200)]],'A')
            plane_plate([[q(.000,-.088,.010),q(.010,-.060,.050),q(.000,-.030,.082)],[q(.085,-.100,.005),q(.090,-.072,.045),q(.090,-.040,.085)],[q(.200,-.036,.070),q(.201,-.032,.074),q(.202,-.028,.078)]],'B',er=.0018,edge='W')
            plane_plate([[q(-.005,-.082,-.040),q(.000,-.088,-.005),q(.000,-.085,.020)],[q(.080,-.078,-.045),q(.088,-.090,-.008),q(.085,-.085,.022)],[q(.165,-.030,-.020),q(.167,-.030,-.016),q(.165,-.030,-.012)]],'A2')
            leaf([q(-.030,.0,.095),q(.015,.010,.185),q(.090,.035,.285)],.030,(0,-1,.2),'A',.4,edge='G',er=.002)
            ball(q(.012,-.100,.022),.017,MT['W'],(1,.5,1));torus(q(.012,-.100,.022),(0,1,0),.025,.004,MT['C' if st.get('gold') else 'D'],k=40)
def helmet_v2(F,st):
    old_helmet(F,dict(st,crown=((.55,.030,.55,.175,.0150),(1.25,.022,1.25,.130,.0120))))
    c=F.hc
    with part('crest2'):
        for g in(-1,1):
            leaf([c+V3(g*.052,-.060,.052),c+V3(g*.120,-.040,.110),c+V3(g*.165,.030,.225)],.021,(g*.3,-1,.1),'A',.4,edge='G',er=.0022)
def wing_v2(F,st):
    b=back_y(F)+.05;nz=nz_(F)
    for g in(-1,1):
        h=V3(g*.085,b+.03,nz-.085)
        for i,(a,L,W_) in enumerate(((54,.74,.050),(27,1.02,.064),(1,1.12,.070),(-26,1.02,.064),(-53,.86,.054))):
            a=math.radians(a);d=V3(g*math.cos(a),.16+.04*i,math.sin(a));up=V3(-g*math.sin(a),0,math.cos(a));r=h+V3(g*.012*i,.014*i,-.018*i)
            p=lambda t,o=0.,y=0.:r+d*L*t+up*(o-.075*L*t*t)+V3(0,y,0)
            face=(g*-.12,-1,.05)
            leaf([p(.20),p(.62,-.004),p(1.02,-.010)],W_,face,'X',.14,edge='W',er=.0026,core='W')
            # white spine along the top edge, in two pieces with a gap
            leaf([p(.04,.020,-.022),p(.24,W_*.95,-.024),p(.54,W_*.78,-.022)],W_*.42,face,'A',.45,edge='G',er=.0022)
            leaf([p(.52,W_*.50,-.012),p(.66,W_*.90,-.014),p(.86,W_*.55,-.012)],W_*.22,face,'A2',.45,edge='G',er=.0016)
            for y_,o in((-.030,-.006),):leaf([p(.02,o,y_),p(.13,o+.004,y_-.008),p(.30,o,y_)],W_*.46,face,'D',.6,edge='G',er=.0018)
            m=p(.135,0,-.060);ball(m,.014,MT['W'],(1,.5,1));torus(m,(0,1,0),.022,.0045,MT['C' if st.get('gold') else 'A'],k=36)
        for k_,(x,L) in enumerate(((.05,.62),(.11,.48))):
            o=V3(g*x,b+.01,F.hz+.10);leaf([o,o+V3(g*(.10+.10*k_),.10,-L*.5),o+V3(g*(.20+.20*k_),.20,-L)],.040,(g*.2,-1,.1),'X',.16,edge='W',er=.002);leaf([o+V3(0,-.015,.02),o+V3(g*(.05+.05*k_),.03,-L*.22),o+V3(g*(.10+.10*k_),.08,-L*.45)],.030,(g*.2,-1,.1),'A',.45,edge='G')
    hc=V3(0,b+.11,nz+.17)
    for rr,tr,m in((.355,.0055,'G'),(.325,.0022,'W'),(.385,.0016,'W')):torus(hc,(0,1,0),rr,tr,MT[m],k=128)
    for i in range(12):
        a=i*tau/12+tau/24;d=V3(math.cos(a),0,math.sin(a));leaf([hc+d*.39,hc+d*.43,hc+d*(.53 if i%2 else .47)],.012,(0,1,0),'Xs',.5,edge='W',er=.0011)
old_torso,old_helmet=H.torso2,H.helmet2
H.torso2=torso_v2;H.shoulders2=shoulders_v2;H.helmet2=helmet_v2;H.STYLE['azure']['wing']=wing_v2
if __name__=='__main__':
    Q=float(sys.argv[1]);views=sys.argv[2].split(',')
    for v in views:
        begin(Q);st,F=make('azure',pose_hero if v!='back' else pose_plain,sword_=False)
        if v=='back':backdrop(st);lights(st);camera((0,0,1.08),(1.6,6,1.35),27.)
        else:
            place2(st);VW['full']=((0,0,1.06),(-.75,-5.6,.50),28.0,900,1200);VW['head']=((0,0,1.62),(-.55,-1.9,1.56),25.,900,900)
        if v=='back':out('v2','back',900,1200,Q)
        else:rend('v2',Q,[v]);print('done',v)
