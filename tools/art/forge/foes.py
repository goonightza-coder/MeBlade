"""The foes: a gate keeper of black iron and fire, and the knights of ice."""
import sys,warnings;warnings.filterwarnings('ignore')
from sets import *
import tank
def visor(F,m,o,mat,rim,eye,slit=7.,ribs=0,beak=.012):
    """closes the open face of the knight's helmet and lights two eyes behind the slit"""
    for k in('head','eye'):m.parts.pop(k,None)
    c=np.array([0,o.ey+.004,o.ez+.078]);sh=lambda u,v,A,E:beak*np.exp(-(np.rad2deg(A)/13)**2)+(.0035*np.abs(np.sin(np.rad2deg(A)/9*np.pi)) if ribs else 0)
    F.dome(mat,c,lambda u,v:(2*u-1)*lerp(44,50,v),lambda u,v:lerp(-52,-slit*.80-2.0*np.abs(2*u-1)**1.5+5.5*np.exp(-((2*u-1)/.12)**2),v),31,14,.013,smooth=5,rmin=.092,shape=sh,rim=(rim,.0026))
    F.dome(mat,c,lambda u,v:(2*u-1)*50,lambda u,v:lerp(slit*.70+4.5*np.abs(2*u-1)**1.3-2.,24,v),31,8,.017,smooth=5,rmin=.092,shape=lambda u,v,A,E:.004+beak*.8*np.exp(-(np.rad2deg(A)/13)**2)*(1-v),rim=(rim,.0024))
    F.dome('void',c,lambda u,v:(2*u-1)*60,lambda u,v:lerp(-40,30,v),13,9,-.026,smooth=5,rmin=.070)
    with At(F,'head'):
        for sg in(1,-1):
            a=np.deg2rad(np.linspace(9,33,12));e=np.deg2rad(np.linspace(-2.2,3.6,12));r_,_=F.sph(c,np.stack([sg*a]*5),np.stack([e]*5),smooth=3.);p=c+np.stack([sg*np.sin(a)*np.cos(e),np.sin(e),-np.cos(a)*np.cos(e)],-1)*(np.maximum(r_[2],.092)+.0125)[:,None];F.tube(eye,p,.0085*np.sin(np.linspace(.35,2.9,12))**.6,F.W('weapon'),sides=8,flat=.75)
def spikes(F,mat,c,sg,n,L,r):
    for i in range(n):
        k=i/(n-1);a=lerp(-50,60,k);d=np.array([sg*.75,.75,.0])+np.array([0,0,np.sin(np.deg2rad(a))]);d/=np.linalg.norm(d);shard(F,mat,c+[sg*.012,0,lerp(-.055,.060,k)],r,L*.30,L*(1-.5*abs(k-.45)),face(d),n=6,seed=i+3)
def guard(F,m,h,o):
    m.drop('arms_item','plume','brow','fan');wear(F,m,'great_l','weapon');visor(F,m,o,'steel2','gold','ember_eye',ribs=1)
    for s,sg in(('r',1),('l',-1)):
        c=h.B['ua_'+s][:3,3]+[sg*.060,.070,0]
        with At(F,F.W({'ua_'+s:.55,'chest':.45})):
            horn(F,'horn',c+[0,.018,-.045],(sg*1.,.7,-.35),(-sg*.35,1.,-.1),.34,.030,3);horn(F,'horn',c+[sg*.016,.004,.035],(sg*1.,.5,.35),(sg*.0,1.,.35),.26,.025);horn(F,'horn',c+[sg*.045,-.040,-.012],(sg*1.,.15,-.1),(sg*.7,.8,-.1),.17,.019,1)
            gemset(F,'lava_gem','gold_dark',c+[sg*.016,-.020,-.098],face((sg*.35,.35,-1)),.026,cl=6)
    c,n=chestpt(F,.255,0,.052)
    with At(F,'chest'):
        rays(F,'gold_dark',c,n,.050,.128,.084,12,.013);items.lathe(F,'steel2',[(.076,-.020),(.080,-.004),(.072,.010),(.054,.014),(.048,.004)],at=c-n*.004,R=face(n),nu=36);gemset(F,'lava_gem','gold_dark',c+n*.010,face(n),.044,cl=8,n=10,ph=.39)
        g=np.random.default_rng(4)
        for i in range(9):
            a=i*TAU/9+.35;q=[];dr=0.
            for j in range(11):
                rr=.078+j*.013;dr=dr*.6+g.normal(0,.13);aa=a+dr;yy=.255+np.cos(aa)*rr/.9;ang=np.rad2deg(np.sin(aa)*rr/.17)
                if yy>.33 or yy<.0 or abs(ang)>62:break
                q.append(chestpt(F,yy,ang,.0365+.018*np.clip((.24-yy)/.06,0,1))[0])
            if len(q)>2:F.tube('lava',np.array(q),.0055*np.linspace(1,.4,len(q)),F.W('weapon'),sides=5)
    e=np.array([0,o.ey+.050,o.ez+.055])
    with At(F,'head'):
        for sg in(1,-1):horn(F,'horn',e+[sg*.092,.040,.010],(sg*1.,.30,-.35),(-sg*.05,1.,-.75),.42,.034,4)
        for i in range(5):k=i/4;t=np.deg2rad(lerp(52,150,k));hull(F,'steel2',np.array([[.007,0,0],[-.007,0,0],[0,0,.018],[0,0,-.018],[0,.070-.02*abs(k-.4),.020]])@rot((1,0,0),(t-np.pi/2)).T+np.array([0,o.ey+.004,o.ez+.078])+np.array([0,np.sin(t),-np.cos(t)])*.128)
        gemset(F,'lava_gem','gold_dark',np.array([0,o.ey+.050,o.ez-.043]),face((0,.35,-1)),.017,cl=4)
    for s,sg in(('r',1),('l',-1)):
        kc=h.B['sn_'+s][:3,3]+np.array([0,.004,-.098])
        with At(F,F.W({'sn_'+s:.55,'th_'+s:.45})):[horn(F,'horn',kc+[q*.02,.012,.012],(q*.4,.35,-1),(q*.1,1.,-.4),.12 if q==0 else .085,.013,0) for q in(-1,0,1)]
    m.flags=[['chest',[0,.36,.165,-9],.46,.92,1.10,[.055,.012,.008],[.42,.16,.05],.06,.5],['pelvis',[0,.045,-.215,4],.18,.24,.62,[.075,.012,.008],[.42,.16,.05],.03,.5],['pelvis',[0,.03,.17,-5],.30,.40,.60,[.055,.012,.008],[.42,.16,.05],.04,.5]]
def ice_sword(F):
    items.bladeshape(F,lambda y:.050*(1-.10*y)*np.where(y>.86,np.sqrt(np.clip((1-y)/.14,0,1)),1)*(1+.10*np.sin(y*26)*(y<.86)),.085,.93,.016,mat='ice_blade',edge='ice_edge',n=60)
    items.quillon(F,'steel2',.105,.070,.011,droop=-.02);items.grip(F,-.105,.056,.0138,'leather2',turn=9);items.ball(F,'steel2',(0,-.120,0),.021)
    for sg in(1,-1):
        for i in range(3):shard(F,'ice_edge',(sg*(.030+.026*i),.080,0),.0085,.01,.075-.015*i,rot((0,0,1),-sg*(.35+.25*i)),seed=i+8)
    gemset(F,'crystal','steel2',(0,.072,-.012),rot((1,0,0),-np.pi/2),.013,cl=4)
items.ice_sword=ice_sword
def frost(F,m,h,o):
    m.drop('arms_item','plume','brow','fan','neckguard');wear(F,m,'ice_sword','weapon');visor(F,m,o,'steel','silver','ice_eye',beak=.016)
    for s,sg in(('r',1),('l',-1)):
        c=h.B['ua_'+s][:3,3]+[sg*.050,.068,0]
        with At(F,F.W({'ua_'+s:.55,'chest':.45})):
            r=np.random.default_rng(3+(sg>0))
            for i in range(11):
                a=r.uniform(-1.1,1.1);t=r.uniform(-.2,.9);d=np.array([sg*(.35+.5*t),1-.55*t,np.sin(a)*.6]);shard(F,'ice_edge' if i%3 else 'ice_blade',c+[sg*.055*t,-.030*t,.058*np.sin(a)],r.uniform(.011,.020),.03,r.uniform(.07,.20)*(1.2-.5*abs(a)),face(d),n=5+i%2,seed=i)
    c,n=chestpt(F,.255,0,.052)
    with At(F,'chest'):
        for i in range(10):a=i*TAU/10;d=face(n)@np.array([np.sin(a),.25,np.cos(a)]);shard(F,'ice_edge',c+d*.030,.011,.0,.115 if i%2==0 else .070,face(d),n=5,seed=i+40)
        gemset(F,'crystal','silver',c+n*.012,face(n),.032,cl=6,n=8)
    c0=np.array([0,o.ey+.004,o.ez+.078])
    with At(F,'head'):
        for i in range(13):
            a=np.deg2rad(lerp(-120,120,i/12));k=np.cos(a*.75);d=np.array([np.sin(a)*.42,1,-np.cos(a)*.42]);p=c0+np.array([np.sin(a)*np.cos(.50),np.sin(.50),-np.cos(a)*np.cos(.50)])*.124;shard(F,'ice_edge' if i%2 else 'ice_blade',p,.0125,.03,.055+.115*max(k,0)**1.5*(1 if i%2==0 else .62),face(d),n=5,seed=i+60)
    m.flags=[['chest',[0,.36,.165,-9],.40,.72,.98,[.10,.18,.30],[.55,.72,.90],.07,.5],['pelvis',[0,.045,-.205,4],.17,.22,.56,[.10,.18,.30],[.55,.72,.90],.03,.45]]

def ringcrown(F,o,mat,n,h0,h1,r,span=150,lean=.30,w=.012):
    c0=np.array([0,o.ey+.004,o.ez+.078])
    with At(F,'head'):
        for i in range(n):
            a=np.deg2rad(lerp(-span,span,i/(n-1)));k=np.cos(a*.6);d=np.array([np.sin(a)*lean,1,-np.cos(a)*lean]);p=c0+np.array([np.sin(a)*np.cos(.62),np.sin(.62),-np.cos(a)*np.cos(.62)])*r;feather(F,mat,p,d,(np.sin(a),.1,-np.cos(a)),lerp(h0,h1,max(k,0)**1.5)*(1 if i%2==0 else .7),w,bend=0,n=9)
def king(F,m,h,o):
    guard(F,m,h,o);ringcrown(F,o,'crown',13,.07,.20,.120)
    for s,sg in(('r',1),('l',-1)):
        c=h.B['ua_'+s][:3,3]+[sg*.050,.085,.0]
        with At(F,F.W({'ua_'+s:.4,'chest':.6})):
            for i in range(5):k=i/4;a=lerp(-.9,.9,k);shard(F,'lava',c+[sg*.02,.0,.07*np.sin(a)],.011,.02,.16*(1.1-abs(a)*.5),face((sg*.55,1,np.sin(a)*.6)),n=5,seed=i+20)
    m.flags=[['chest',[0,.37,.170,-9],.54,1.20,1.24,[.20,.012,.006],[.85,.48,.12],.07,.18],['pelvis',[0,.045,-.215,4],.20,.28,.70,[.20,.012,.006],[.85,.48,.12],.03,.2],['pelvis',[0,.03,.17,-5],.32,.44,.66,[.10,.010,.006],[.85,.48,.12],.04,.4]]
def queen(F,m,h,o):
    frost(F,m,h,o);c0=np.array([0,o.ey+.004,o.ez+.078])
    with At(F,'head'):
        for i in range(9):
            a=np.deg2rad(lerp(-70,70,i/8));d=np.array([np.sin(a)*.8,1.,.35]);p=c0+np.array([np.sin(a)*.09,.085,.045]);shard(F,'ice_blade' if i%2 else 'ice_edge',p,.0135,.03,.30*(1-.45*abs(np.sin(a)))*(1 if i%2==0 else .7),face(d),n=5,seed=i+90)
    # wings of ice from the back
    with At(F,'chest'):
        for sg in(1,-1):
            for i in range(7):
                k=i/6;a=np.deg2rad(lerp(18,118,k));d=np.array([sg*np.sin(a),np.cos(a),.45]);shard(F,'ice_edge' if i%2 else 'ice_blade',F.world('chest',np.array([sg*.07,.32-.03*i,.15])),.016,.02,.52*(1-.45*k),face(d),n=5,seed=i+120+7*(sg>0))
    m.flags=[['chest',[0,.36,.165,-9],.46,1.05,1.20,[.42,.55,.70],[.80,.90,1.0],.08,.25],['pelvis',[0,.045,-.205,4],.18,.26,.66,[.42,.55,.70],[.80,.90,1.0],.03,.3]]
def stalker(F,m,h,o):
    """blood-red cousin of the shadow blade: closed hood, two burning eyes, spikes on the arms"""
    swift_r(F,m,h,o);m.drop(mats=['hair']) if False else m.parts.pop('hair',None)
    for k in('head','eye'):m.parts.pop(k,None)
    c=np.array([0,o.ey+.004,o.ez+.078]);F.dome('void',c,lambda u,v:(2*u-1)*70,lambda u,v:lerp(-50,40,v),15,11,-.004,smooth=4,rmin=.078)
    F.dome('steel2',c,lambda u,v:(2*u-1)*lerp(20,46,v),lambda u,v:lerp(-56,-9,v)+3*np.exp(-((2*u-1)/.2)**2)*v,25,10,.012,smooth=5,rmin=.09,shape=lambda u,v,A,E:.014*np.exp(-(np.rad2deg(A)/12)**2),rim=('gold',.0022))
    with At(F,'head'):
        for sg in(1,-1):
            a=np.deg2rad(np.linspace(9,30,12));e=np.deg2rad(np.linspace(0.,6.,12));r_,_=F.sph(c,np.stack([sg*a]*5),np.stack([e]*5),smooth=3.);p=c+np.stack([sg*np.sin(a)*np.cos(e),np.sin(e),-np.cos(a)*np.cos(e)],-1)*(np.maximum(r_[2],.084)+.008)[:,None];F.tube('blood_eye',p,.0098*np.sin(np.linspace(.35,2.9,12))**.6,F.W('weapon'),sides=8,flat=.7)
    for s,sg in(('r',1),('l',-1)):
        with At(F,F.W('fa_'+s)):
            for i in range(4):y=-.08-.045*i;hull(F,'steel2',np.concatenate([ringpts(.010,0,5),[[0,.075-.008*i,0]]]),F.world('fa_'+s,np.array([sg*.045,y,.0])),face((sg*1.,.35,.2)))
    m.flags=[['chest',[-.050,.385,.100,-26],.17,.30,1.05,[.20,.006,.012],[.45,.05,.05],.12,.6],['chest',[.060,.385,.100,-20],.15,.27,.90,[.10,.004,.010],[.45,.05,.05],.12,.65],['pelvis',[0,.02,.135,-6],.26,.42,.60,[.10,.004,.010],[.45,.05,.05],.05,.5]]
def brute(F,m,h,o):
    """a wall of black iron with a burning shield"""
    m.drop('arms_item','plume','brow','fan');wear(F,m,'sword_c','weapon');wear(F,m,'shield_l','shield',.045);handle(F);visor(F,m,o,'steel2','gold','ember_eye',ribs=1)
    e=np.array([0,o.ey+.05,o.ez+.055])
    with At(F,'head'):
        for sg in(1,-1):horn(F,'horn',e+[sg*.085,.050,.0],(sg*1.,.1,-.55),(sg*.1,.7,-1.2),.20,.028,2)
    for s,sg in(('r',1),('l',-1)):
        c=h.B['ua_'+s][:3,3]+[sg*.070,.055,0]
        with At(F,F.W({'ua_'+s:.6,'chest':.4})):
            for i in range(5):a=lerp(-1.,1.,i/4);hull(F,'steel',np.concatenate([ringpts(.020,0,6),[[0,.085,0]]]),c+[sg*.01,.02-.02*abs(a),.065*a],face((sg*.8,.8,a*.7)))
    m.flags=[['pelvis',[0,.045,-.205,4],.19,.26,.56,[.16,.050,.010],[.60,.34,.10],.02,.35]]
def ghost_staff(F):
    items.staff_c(F)
def witch(F,m,h,o):
    """an empty robe held up by a green light"""
    mage_c(F,m,h,o);m.parts={k:w for k,w in((k,[p for p in v if p[6]!='item']) for k,v in m.parts.items()) if w};wear(F,m,'staff_r','weapon')
    for k in('head','eye','hair'):m.parts.pop(k,None)
    c=np.array([0,o.ey+.004,o.ez+.078])
    F.dome('void',c,lambda u,v:(2*u-1)*80,lambda u,v:lerp(-60,55,v),17,13,-.004,smooth=5,rmin=.080)
    P=F.dome('cloth2',c,lambda u,v:52+u*256,lambda u,v:lerp(-62,90,v**.9),41,22,.034,smooth=6,rmin=.100,shape=lambda u,v,A,E:.030*np.exp(-((v-.80)/.16)**2)*np.exp(-((u-.5)/.5)**2)+.012*np.abs(np.sin(A*5))*(1-v),rim=None)
    F.dome('cloth2',c,lambda u,v:(2*u-1)*54,lambda u,v:lerp(26,88,v),21,9,.036,smooth=6,rmin=.102,shape=lambda u,v,A,E:.030*(1-v)**1.5+.030*np.exp(-((v-.55)/.3)**2))
    F.dome('bone',c,lambda u,v:(2*u-1)*lerp(18,38,v**.6),lambda u,v:lerp(-50,24,v),25,18,.006,smooth=4,rmin=.086,shape=lambda u,v,A,E:.010*np.exp(-(np.rad2deg(A)/9)**2)*np.exp(-((np.rad2deg(E)+12)/14)**2)-.016*np.exp(-((np.abs(np.rad2deg(A))-19)/9)**2)*np.exp(-((np.rad2deg(E)-3)/7)**2))
    with At(F,'head'):
        for sg in(1,-1):q=np.deg2rad(19);r_,_=F.sph(c,np.full((5,5),sg*q),np.full((5,5),np.deg2rad(3)),smooth=1.);items.ball(F,'ghost_eye',c+np.array([sg*np.sin(q),.052,-np.cos(q)])*(max(r_[2,2],.086)+.004),.0125,14,10)
    m.flags=[['pelvis',[0,.05,.10,-6],.40,.62,.80,[.020,.060,.045],[.10,.35,.22],.07,.65],['chest',[0,.36,.13,-8],.36,.70,.95,[.020,.050,.040],[.10,.35,.22],.08,.65]]
if __name__=='__main__':
    B_={'stalker':lambda f,n:others.swift('swift',f,n),'witch':lambda f,n:others.mage('mage',f,n)}
    for n in sys.argv[1:] or ['guard','frost','king','queen','stalker','brute','witch']:
        try:B_.get(n,lambda f,n:tank.build('tank',f,n))(globals()[n],n)
        except Exception:
            import traceback;print('FAIL',n);traceback.print_exc(limit=-4)
