"""The four new outfits."""
import numpy as np
from sets import *
from items import ball
from items2 import dragonhead,star,scalebody
import items2
def both(h):return(('r',1),('l',-1))
def tank_n(F,m,h,o):
    """jade dragon guard"""
    m.drop('arms_item','plume','neckguard','fan');wear(F,m,'sword_n','weapon');wear(F,m,'shield_n','shield',.045);handle(F)
    c,n=chestpt(F,.262,0,.046)
    with At(F,'chest'):
        gemset(F,'emerald_glow','gold',c+n*.006,face(n),.030,cl=6,n=10)
        for sg in(1,-1):   # two dragons climb the breastplate
            t=np.linspace(0,1,60);an=np.deg2rad(sg*(4+52*np.sin(t*2.5)));Y=lerp(.055,.345,t);p=np.array([chestpt(F,y,np.rad2deg(a),.036)[0] for y,a in zip(Y,an)]);p=gaussian_filter1d(p,2,axis=0);scalebody(F,'gold',p,.0125*np.clip(t/.3,0.05,1)**.7,12,170);T=p[-1]-p[-5];T/=np.linalg.norm(T);dragonhead(F,p[-1],T*.6+np.array([-sg*.7,.1,-.5]),(0,1,-.3),.042,mat='gold',m2='jade_light',eye='emerald_glow')
    for s,sg in both(h):   # dragon heads on the shoulders, scales down the arm
        c=h.B['ua_'+s][:3,3]+[sg*.050,.088,0]
        with At(F,F.W({'ua_'+s:.5,'chest':.5})):
            dragonhead(F,c+[sg*.010,-.010,-.020],(sg*.75,.20,-.75),(0,1,0),.115)
            for i in range(5):k=i/4;a=np.deg2rad(lerp(-20,75,k));feather(F,'gold' if i%2 else 'jade',c+[sg*.0,.0,.045],(sg*np.cos(a)*.8,np.sin(a),.75),(-sg*.3,.4,-.6),.20*(1-.3*abs(k-.5)),.022,bend=.15*sg,n=11)
    m.flags=[['chest',[0,.375,.155,-7],.40,1.02,1.16,[.018,.115,.070],[.86,.58,.22],.055,.0],['pelvis',[0,.045,-.205,4],.17,.25,.62,[.018,.115,.070],[.86,.58,.22],.02,.0]]
def tufts(F,mat,roots,nrm,flow,L,w,W,seed=1):F.locks(mat,roots,nrm,flow,L,w,segs=5,W=W,seed=seed,fall=.6,curl=.10,lift=.0,tint=(.75,1.2))
def swift_n(F,m,h,o):
    """fire fox"""
    m.drop('arms_item','strap','mask');wear(F,m,'dagger_n','weapon');wear(F,m,'dagger_n','hd_l');r=np.random.default_rng(3)
    # fur over the shoulders
    n=420;a=r.uniform(0,TAU,n);y=.395+.040*r.random(n);A=a;rad=F.radius('chest',['chest','head'],np.stack([A]*5),np.stack([y]*5),smooth=1)[2]+.050;d=np.stack([np.sin(a),0*a,-np.cos(a)],1);R=F.world('chest',d*rad[:,None]+np.stack([0*y,y,.012+0*y],1));wide=np.abs(np.sin(a))
    tufts(F,'fur_n',R,d+[0,.8,0],d*(1.0+.4*wide[:,None])+[0,-.35,0]+r.normal(0,.22,(n,3)),.085+.045*wide,.022,{'chest':.85,'ua_r':.075,'ua_l':.075});k=r.random(n)<.40;tufts(F,'fur_w',R[k]+[0,.010,0],(d+[0,.9,0])[k],(d*.9+[0,.02,0])[k]+r.normal(0,.2,(k.sum(),3)),.062,.018,'chest',seed=2)
    # nine tails, or at least three
    B=h.B['pelvis'][:3,3]
    for j,(sx,up) in enumerate(((-.55,.30),(0,.62),(.55,.30))):
        t=np.linspace(0,1,26);p=B+np.array([0,.02,.135])+np.stack([sx*(.50*t+.10*np.sin(t*4)),-.10*np.sin(t*2.6)+up*t**2*.85,.34*np.sin(t*1.7)],-1);w=.020+.062*np.sin(np.clip(t*.92+.04,0,1)*np.pi)**.8
        T=np.gradient(p,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)
        for i in range(1,26):
            q=30;aa=r.uniform(0,TAU,q);x=np.cross(T[i],[0,0,1.]);x/=np.linalg.norm(x);y_=np.cross(T[i],x);dd=x*np.cos(aa)[:,None]+y_*np.sin(aa)[:,None];F.locks('fur_w' if t[i]>.74 else 'fur_n',p[i]+dd*w[i]*.30,dd,dd*.75+T[i]*1.0+r.normal(0,.12,(q,3)),.055+w[i]*.9,.022,segs=4,W='pelvis',seed=i+j*40,fall=.1,curl=.06,tint=(.7,1.25))
    # fox mask worn on the side of the head
    m.tag='keep';c0=np.array([0,o.ey+.055,o.ez+.060]);Rm=rot((0,1,0),-.95)@rot((1,0,0),.35)
    with At(F,'head'):
        q=c0+np.array([.086,.016,.004]);S=.95;V=lambda x,y,z:q+Rm@(np.array([x,y,-z])*S)
        for s in(1,-1):
            hull(F,'ivory',[V(0,.036,.030),V(0,-.074,.046),V(s*.012,-.070,.040),V(s*.060,.026,.010),V(s*.046,-.024,.012),V(0,.036,.010),V(0,-.070,.024),V(s*.056,.026,.0)])
            hull(F,'red_enamel',[V(0,.052,.020),V(0,.030,.032),V(s*.062,.040,.006),V(s*.060,.022,.012),V(s*.020,.028,.031),V(0,.050,.0),V(s*.058,.036,-.002)])
            hull(F,'red_enamel',[V(s*.010,.044,.018),V(s*.066,.032,.004),V(s*.066,.125,-.002),V(s*.034,.046,.024),V(s*.014,.044,-.002),V(s*.062,.032,-.004)]);hull(F,'gold',[V(s*.028,.050,.026),V(s*.058,.042,.014),V(s*.060,.100,.006),V(s*.040,.052,.027)]);hull(F,'lava_gem',[V(s*.014,-.006,.037),V(s*.046,.014,.023),V(s*.034,-.006,.029),V(s*.026,.010,.035),V(s*.030,.002,.039)])
        hull(F,'gold',[V(0,.040,.034),V(.008,.022,.034),V(-.008,.022,.034),V(0,.002,.037),V(0,.020,.040)]);ball(F,'black_leather',V(0,-.070,.046),.0085,10,7)
        t=np.linspace(-1,1,40);cc=np.array([0,o.ey+.050,o.ez+.075]);aa=t*np.pi*.98;rr,dd=F.sph(cc,np.stack([aa]*5),np.stack([np.deg2rad(18+14*np.cos(aa))]*5),smooth=1.);F.tube('red_leather',cc+dd[2]*(rr[2]+.013)[:,None],.0040,F.W('weapon'),sides=6)
        for i in range(2):p=q+np.array([.018,-.03,.03])+np.stack([.012*np.sin(np.linspace(0,3+i,12)),-np.linspace(0,.16+.04*i,12),.02*np.linspace(0,1,12)+.012*i],-1);F.tube('tassel',p,.0042,F.W('weapon'),sides=6)
    m.tag=''
    with At(F,'chest'):
        c,n_=chestpt(F,.330,0,.070);gemset(F,'lava_gem','gold',c,face(n_),.022,cl=6,n=9)
        for sg in(1,-1):
            for i in range(4):k=i/3;aa=np.deg2rad(lerp(60,125,k));feather(F,'gold' if i%2 else 'red_enamel',c+[sg*.018,0,.004],(sg*np.sin(aa),np.cos(aa),.45),(0,.1,-1),.105*(1-.3*k),.0145,bend=-.25*sg,n=10)
    m.flags=[['pelvis',[0,.02,-.150,4],.12,.16,.56,[.42,.030,.020],[.90,.60,.25],.03,.0],['chest',[-.045,.385,.100,-26],.13,.22,.72,[.42,.030,.020],[.90,.60,.25],.12,.2],['chest',[.055,.385,.100,-20],.11,.18,.60,[.62,.55,.44],[.90,.60,.25],.12,.2]]
def mage_n(F,m,h,o):
    """night of stars"""
    m.drop('arms_item','circlet','book','clasp');wear(F,m,'staff_n','weapon');g=np.random.default_rng(6)
    # stars sewn on the robe: they follow the skirt
    for mat in('cloth','cloth2'):
        for p in list(m.parts.get(mat,[])):
            if p[6] not in('robe','mantle','sleeve'):continue
            cnt=dict(robe=46,mantle=16,sleeve=9)[p[6]];ix=g.integers(0,len(p[0]),cnt)
            for i in ix:
                n=p[1][i];r=g.choice([.006,.008,.012],p=[.5,.35,.15])
                if abs(np.linalg.norm(n)-1)>.2:continue
                F2=F;old=F.W;w=p[4][i];F.W=lambda k,w=w:w;star(F,'starlight',p[0][i]+n*.0035*np.sign(n@(p[0][i]-[0,p[0][i][1],.02])),face(n*np.sign(n@(p[0][i]-[0,p[0][i][1],.02]))),r,4 if r<.012 else 5,k=.34,th=.10);F.W=old
    # crescent halo behind the head and shards of sky
    m.tag='keep';c0=np.array([0,o.ey+.050,o.ez+.115])
    with At(F,'head'):
        a=np.linspace(-2.62,2.62,120);w=np.cos(a/2.62*np.pi/2)**.6;F.tube('gold',c0+np.stack([.225*np.sin(a),-.225*np.cos(a)+.02,.07+0*a],-1),.0135*w+.0008,F.W('weapon'),sides=12,flat=.6);F.tube('starlight',c0+np.stack([.200*np.sin(a*.94),-.200*np.cos(a*.94)+.022,.07+0*a],-1),.0036*w+.0005,F.W('weapon'),sides=7)
        for i in range(9):q=np.deg2rad(lerp(-118,118,i/8));star(F,'starlight' if i%2==0 else 'gold',c0+[.262*np.sin(q),.262*np.cos(q)+.02,.07],FR_,(.030 if i==4 else .019),5)
        c1=np.array([0,o.ey+.004,o.ez+.078]);b=np.linspace(-1.9,1.9,50);rr,dd=F.sph(c1,np.stack([b]*5),np.deg2rad(np.stack([30+4*np.cos(b)]*5)),smooth=2.);p=c1+dd[2]*(np.maximum(rr[2],.082)+.012)[:,None];F.tube('gold',p,.0030,F.W('weapon'),sides=7);star(F,'crystal_star',p[25]+[0,-.004,-.006],FR_,.017)
        for i in(12,18,32,38):star(F,'starlight',p[i]+dd[2][i]*.004,face(dd[2][i]),.0085)
    m.tag=''
    for s,sg in both(h):   # moons on the shoulders
        c=h.B['ua_'+s][:3,3]+[sg*.030,.060,0]
        with At(F,F.W({'ua_'+s:.4,'chest':.6})):
            a=np.linspace(-2.3,2.3,60);w=np.cos(a/2.3*np.pi/2)**.62
            for k,(R_,z0) in enumerate(((.115,.0),(.085,.018))):F.tube('gold',c+np.stack([sg*(.020+.035*np.cos(a)),R_*-np.cos(a)*.75+.035,R_*np.sin(a)],-1),(.0125-.003*k)*w+.0006,F.W('weapon'),sides=11)
            star(F,'crystal_star',c+[sg*.045,.045,0],face((sg*1.,.5,-.2)),.030)
            for i in range(5):k=i/4;aa=np.deg2rad(lerp(-60,60,k));feather(F,'gold',c+[0,.015,0],(sg*np.cos(aa),.35,np.sin(aa)),(sg*.2,1,0),.150*(1-.25*abs(k-.5)),.017,bend=.12*sg,n=10)
    c,n=chestpt(F,.330,0,.075)
    with At(F,'chest'):star(F,'gold',c+n*.004,face(n),.062,8,k=.58,th=.12);gemset(F,'crystal_star','gold',c+n*.012,face(n),.022,cl=4,n=9)
FR_=rot((1,0,0),-np.pi/2)
def great_n(F,m,h,o):
    """thunder"""
    m.drop('arms_item','wheel');wear(F,m,'great_n','weapon')
    for k in('steel','steel2','bronze'):
        for p in [q for q in m.parts.get(k,[]) if q[6]=='shoulder']:m.parts[k].append([p[0]*[-1,1,1],p[1]*[-1,1,1],p[2],p[3].copy(),F.swap(p[4]),p[5][:,::-1],'shoulder'])
    def zig(c,d,x,L,w,mat='gold',th=.010):
        """a cut bolt growing along d"""
        d=np.array(d,float)/np.linalg.norm(d);x=np.array(x,float);x-=d*x.dot(d);x/=np.linalg.norm(x);n=np.cross(d,x);q=[(0,-.5),(0,.5),(.45,.75),(.38,.28),(1.,.10),(.55,-.62),(.60,-.15)]
        for tri in((0,1,3),(1,2,3),(0,3,6),(3,4,6),(4,5,6)):hull(F,mat,[c+d*L*q[i][0]+x*w*q[i][1]+n*s*th*(1-.6*q[i][0]) for i in tri for s in(1,-1)])
    for s,sg in both(h):
        c=h.B['ua_'+s][:3,3]+[sg*.075,.070,0]
        with At(F,F.W({'ua_'+s:.55,'chest':.45})):
            for i,(z,L,up) in enumerate(((-.055,.17,.75),(0,.25,1.0),(.060,.19,.85))):zig(c+[0,0,z],(sg*.65,up,z*3),(0,.0,1.),L,.070,'gold' if i==1 else 'storm_enamel')
            gemset(F,'crystal_star','gold',c+[sg*.015,-.035,-.105],face((sg*.35,.35,-1)),.024,cl=6)
    c,n=chestpt(F,.255,0,.045)
    with At(F,'chest'):
        items.lathe(F,'steel2',[(.076,-.020),(.080,-.004),(.070,.010),(.052,.014),(.046,.004)],at=c-n*.004,R=face(n),nu=36);gemset(F,'crystal_star','gold',c+n*.010,face(n),.040,cl=8,n=10,ph=.39)
        for sg in(1,-1):
            for a_ in(25,75,130):a=np.deg2rad(a_);d=np.array([sg*np.sin(a),np.cos(a),.42]);zig(c+d*.066,d,(sg*np.cos(a),-np.sin(a),0),.115,.040)
        g=np.random.default_rng(8)
        for i in range(7):
            a=i*TAU/7+.3;q=[]
            for j in range(9):
                rr=.080+j*.015;aa=a+(.20 if j%2 else -.20);yy=.255+np.cos(aa)*rr/.9;ang=np.rad2deg(np.sin(aa)*rr/.17)
                if yy>.345 or yy<.02 or abs(ang)>52:break
                q.append(chestpt(F,yy,ang,.0215)[0])
            if len(q)>2:F.tube('glow_bolt',np.array(q),.0030*np.linspace(1,.4,len(q)),F.W('weapon'),sides=5)
    m.flags=[['pelvis',[0,.03,.19,-5],.32,.42,.62,[.020,.045,.140],[.92,.66,.28],.04,.1],['chest',[0,.33,.215,-10],.46,.80,.98,[.020,.045,.140],[.92,.66,.28],.07,.1]]
import sets
for k in('tank_n','swift_n','mage_n','great_n'):setattr(sets,k,globals()[k])
