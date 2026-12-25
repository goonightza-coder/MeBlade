import sys
from human import *;from forge import *;from skin import *
def finger_plates(F,mat,rim,side,r=.0112,W=None):
    h=F.h
    for fi in('index','middle','ring','pinky'):
        n=[fi+'_0%d_%s'%(i,side) for i in(1,2,3)];p=[h.fj[k][0] for k in n];R3=h.fj[n[2]][1];tip=p[2]+(p[2]-p[1])/np.linalg.norm(p[2]-p[1])*.0+R3@(np.linalg.inv(h.fj[n[1]][1])@(p[2]-p[1]))*.95;p.append(tip);palm=h.grip[side][2]
        sc={'index':1.,'middle':1.03,'ring':.98,'pinky':.86}[fi]
        for i in range(3):
            a,b=p[i],p[i+1];d=(b-a);L=np.linalg.norm(d);d/=L;up=-(h.fj[n[i]][1]@palm);up-=d*up.dot(d);up/=np.linalg.norm(up);sd=np.cross(d,up)
            u,v=np.meshgrid(np.linspace(-1.75,1.75,9),np.linspace(-.10,.96,5));rr=r*sc*(1.12-.10*i-.10*v+.10*(np.abs(v-.0)<.12)+.05*np.sin(np.clip(v,0,1)*3.14))
            P=a+d*(v*L)[...,None]+(up*np.cos(u)[...,None]+sd*np.sin(u)[...,None])*rr[...,None];F.grid(mat,P,F.W('hd_'+side),ref=(a+d*(v*L)[...,None]))
def boots(F,mat,sole,lames=0,rim=None,top=.10,big=1.):
    """a boot over the whole foot; the ankle joint is the origin, the toes point to -z"""
    y0=-F.h.B['ft_r'][1,3]
    def fn(u,v):
        z=lerp(.075,-.205*big,v);t=v;w=curve([(0,.012),(.06,.036),(.25,.041),(.45,.043),(.68,.053),(.86,.047),(.96,.030),(1,.004)],t)*big;H=curve([(0,.050),(.08,.095),(.25,.135),(.40,.118),(.55,.088),(.75,.062),(.9,.047),(1,.022)],t)*big
        a=u*2*np.pi;x=np.sin(a);y=-np.cos(a);sq=(np.abs(x)**2.6+np.abs(y)**2.6)**(-1/2.6);x*=sq;y*=sq
        if lames:st=((1-t)*lames*1.35)%1;H=H*(1+np.where((t>.36),.075*st,0));w=w*(1+np.where((t>.36),.05*st,0))
        return np.stack([x*w+.008*np.sin(t*3.1),y0+.012+(y*.5+.5)*(H),z],-1)
    F.solid(mat,'ft_r',fn,22,34 if lames else 20,mirror=True)
    def so(u,v):
        z=lerp(.079,-.206*big,v);w=curve([(0,.004),(.05,.034),(.3,.040),(.68,.053),(.88,.045),(.96,.029),(1,.002)],v)*big;a=u*2*np.pi;x=np.sin(a);y=-np.cos(a);sq=(np.abs(x)**5+np.abs(y)**5)**(-1/5);return np.stack([x*sq*w+.008*np.sin(v*3.1),y0+.004+(y*sq*.5+.5)*.016*np.clip(np.minimum(v,1-v)/.04,.05,1),z],-1)
    F.solid(sole,'ft_r',so,12,14,mirror=True)
def build(out='tank',hook=None,sv=None):
    mo=macro(muscle=.75,weight=.15);mo.update({'chin/chin-width-incr':.5,'chin/chin-prominent-incr':.4,'nose/nose-hump-incr':.35,'head/head-square':.35,'forehead/forehead-trans-forward':.3,'eyes/r-eye-eyefold-down':.5,'eyes/l-eye-eyefold-down':.5,'mouth/mouth-angles-down':.2})
    h=make(mo,curl=((.0145,),(.0165,)));o=paint(h,out,tone=(.78,.57,.46),beard=.85,beardcol=(.17,.11,.07),brow=(.20,.13,.08),age=.35,scalp=.0,seed=4)
    m=Model(h);F=Forge(m);add_head(m,h)
    G=('gold',.0042);G2=('gold',.0032);S=('steel',.0036)
    arm=lambda W:W[:,[IX[k+s] for k in('ua','fa','hd') for s in('_r','_l')]].sum(1)
    m.tag='suit'
    # mail under everything, gloves
    F.suit('mail',lambda c,W:(c[:,1]<h.B['head'][1,3]+np.where(c[:,2]>o.ez+.085,.135,.050))&(W[:,IX['hd_r']]+W[:,IX['hd_l']]<.5)&(W[:,IX['ft_r']]+W[:,IX['ft_l']]<.5)&(c[:,1]>.40),off=.006,it=14)
    F.suit('leather',lambda c,W:(W[:,IX['hd_r']]+W[:,IX['hd_l']]>=.5),off=.0016,it=1,uvs=2)
    F.suit('leather',lambda c,W:(c[:,1]<=.42)&(W[:,IX['ft_r']]+W[:,IX['ft_l']]<.6),off=.004,it=8)
    m.tag='chest'
    # ---- cuirass
    am=lambda y:curve([(-.05,86),(.10,90),(.19,82),(.25,60),(.31,47),(.40,40),(.45,38)],y)
    neck=lambda s:.408-.060*np.exp(-(s/.42)**2)
    def yf(u,v):s=2*u-1;return lerp(-.035-.022*np.exp(-(s/.35)**2),neck(s),v)
    fl=lambda A,Y:np.exp(-((Y-.13)/.10)**2)*np.clip(np.cos(np.rad2deg(np.abs(A))/9.0*np.pi*(1.15-Y*1.2)),0,1)**3*sst(8,16,np.rad2deg(np.abs(A)))*sst(66,48,np.rad2deg(np.abs(A)))
    F.plate('steel','chest',['chest','pelvis'],lambda u,v:(2*u-1)*am(yf(u,v)),yf,nu=61,nv=30,off=.017,smooth=3.5,stiff=5,rim=G,W=lambda u,v,A,Y,P:F.W('chest'),
      shape=lambda u,v,A,Y:.020*np.exp(-((Y-.20)/.12)**2)*np.cos(A)+.010*np.exp(-(np.rad2deg(A)/6.5)**2)*sst(.40,.30,Y)+.016*(1-v)**5+.0045*fl(A,Y)+.006*v**10)
    m.tag='plackart'
    # raised second plate that climbs to a point: the "plackart"
    top=lambda s:.10+.105*(1-np.abs(s))**1.6
    F.plate('steel2','chest',['chest','pelvis'],lambda u,v:(2*u-1)*84,lambda u,v:lerp(-.040-.022*np.exp(-((2*u-1)/.35)**2),top(2*u-1),v),nu=61,nv=14,off=.0265,smooth=3.5,stiff=5,rim=G2,rows=(0,1,0,0),
      shape=lambda u,v,A,Y:.020*np.exp(-((Y-.20)/.12)**2)*np.cos(A)+.0105*np.exp(-(np.rad2deg(A)/6.5)**2)+.016*np.clip(1-(Y+.05)/.42,0,1)**5+.0045*fl(A,Y))
    ab=lambda y:curve([(-.05,94),(.12,90),(.20,78),(.28,58),(.36,50),(.45,46)],y);yb=lambda u,v:lerp(-.035,.415-.03*np.exp(-((2*u-1)/.5)**2),v)
    F.plate('steel','chest',['chest','pelvis'],lambda u,v:180+(2*u-1)*ab(yb(u,v)),yb,nu=41,nv=20,off=.017,smooth=3.5,stiff=5,rim=G,shape=lambda u,v,A,Y:.016*(1-v)**5-.006*np.exp(-((np.rad2deg(A)-180)/8)**2)+.004*np.exp(-((np.rad2deg(A)-180)%24-12)**2/14)*sst(.3,.1,np.abs(Y-.14)))
    m.tag='collar'
    # collar
    for i,(y0,y1,o_) in enumerate(((.372,.440,.036),(.428,.496,.016))):F.plate('steel' if i else 'steel2','chest',['chest','head'],lambda u,v:u*360,lambda u,v:lerp(y0,y1,v)+.010*np.cos(np.deg2rad(u*360))*(-1),nu=40,nv=5,off=o_,smooth=3,stiff=3,closed=True,rim=G2,rows=(1,1,0,0),W={'chest':.75,'head':.25} if i else 'chest',cz=.012,shape=lambda u,v,A,Y:(1-v)*.030+.004*np.exp(-(np.rad2deg((A+np.pi)%(2*np.pi)-np.pi)/8)**2))
    m.tag='belt'
    # belt, hoops, hanging plates
    for i in range(4):
        y1=.150-i*.052;F.plate('steel' if i%2==0 else 'steel2','pelvis',['pelvis','chest','th_r','th_l'],lambda u,v:u*360,lambda u,v:lerp(y1-.066,y1,v)-.010*np.cos(np.deg2rad(u*360))*(i*.35),nu=48,nv=4,off=.020+.004*i,smooth=4,stiff=7,closed=True,rim=G2,rows=(1,0,0,0),W={'pelvis':1.} if i else {'pelvis':.7,'chest':.3},shape=lambda u,v,A,Y:.011*(1-v)+.003*np.exp(-(np.rad2deg((A+np.pi)%(2*np.pi)-np.pi)/8)**2))
    F.plate('leather2','pelvis',['pelvis','chest'],lambda u,v:u*360,lambda u,v:lerp(.045,.083,v)-.012*np.sin(np.deg2rad(u*360)),nu=48,nv=3,off=.046,smooth=4,stiff=7,closed=True)
    F.solid('gold','pelvis',lambda u,v:np.stack([.036*(1-v**3*.999)*np.sin(u*6.283),.064+.036*(1-v**3*.999)*np.cos(u*6.283),-.205-.010*np.sin(v*1.57)+0*u],-1),20,6,ref=[[[0,.064,0]]])
    for q,(a0,wd,ln) in enumerate(((26,30,.215),(80,24,.185))):
        for i in range(3):
            y1=.030-i*.066;F.plate('steel' if i%2==0 else 'steel2','th_r',['th_r','pelvis'],lambda u,v:a0+(2*u-1)*(wd-2*i),lambda u,v:lerp(y1-.084+(.020*np.abs(2*u-1)**2 if i==2 else 0),y1,v),nu=15,nv=5,off=.040-.004*i,smooth=3,stiff=5,rim=G2,rows=(1,0,1,1),mirror=True,W={'th_r':.35+.2*i,'pelvis':.65-.2*i},shape=lambda u,v,A,Y:.012*(1-v)+.006*np.exp(-((2*u-1)/.18)**2))
    m.tag='shoulder'
    # ---- shoulders: one big shell and three lames, cut away under the arm
    def paul(y0,y1,off,k,mat,W,span=122,flare=.010,rm=G,cr=0.):
        F.plate(mat,'ua_r',['ua_r','chest'],lambda u,v:-90+(2*u-1)*span,lambda u,v:lerp(y0,y1,v)-.02*np.abs(2*u-1)**3*(v<.99),nu=33,nv=10 if k else 14,off=0,rad=lambda u,v,A,Y:None if False else (lerp(.088,.083,v) if k else np.sqrt(np.clip(1-np.clip((Y-y0)/(y1-y0+.004),0,1)**2.4,0,1))*.098+.004)+off,rim=rm,rows=(1,0,.8,.8) ,mirror=True,W=W,shape=lambda u,v,A,Y:flare*(1-v)**3+cr*np.exp(-((2*u-1)/.10)**2)*(1-v**4)+.012*np.cos(A+np.pi/2)*(1 if not k else .6))
    paul(-.035,.105,.016,0,'steel',{'ua_r':.55,'chest':.45},span=128,cr=.009)
    paul(-.085,-.015,.012,1,'steel2',{'ua_r':.72,'chest':.28});paul(-.128,-.066,.006,2,'steel',{'ua_r':.88,'chest':.12});paul(-.170,-.110,.000,3,'steel2',{'ua_r':1.},span=112)
    m.tag='neckguard'
    # upstanding neck guard on the shoulder
    F.solid('steel','ua_r',lambda u,v:np.stack([.030-.050*np.sin(lerp(.3,2.84,u))-.012*v,.088+.055*v-.016*np.abs(2*u-1)**2,-.088*np.cos(lerp(.3,2.84,u))],-1),14,4,mirror=True,closed=False,W={'ua_r':.45,'chest':.55},ref=[[[.10,.06,0]]])
    m.tag='arm'
    # ---- arms
    F.plate('steel','ua_r',['ua_r'],lambda u,v:u*360,lambda u,v:lerp(-.262,-.135,v),nu=22,nv=8,off=.010,closed=True,rim=S,rows=(1,1,0,0),mirror=True,smooth=2,stiff=3)
    def cou(u,v):
        a=u*2*np.pi;r=.058*np.sin(v*np.pi/2*.98+.02)**.8;pt=1-v;return np.stack([r*np.sin(a)*1.02,.004+r*np.cos(a)*1.12,-(.020+.050*pt**.9+0*a)],-1)
    F.solid('steel','fa_r',cou,24,9,mirror=True,W={'fa_r':.6,'ua_r':.4},ref=[[[0,0,.05]]])
    F.tube('gold',F.world('fa_r',cou(np.linspace(0,1,24,endpoint=False),np.ones(24))),.0036,F.W({'fa_r':.6,'ua_r':.4}),closed=True);F.tube('gold',F.world('fa_r',cou(np.linspace(0,1,24,endpoint=False),np.ones(24)))*[-1,1,1],.0036,F.W({'fa_l':.6,'ua_l':.4}),closed=True)
    m.tag='fan'
    # fan at the elbow
    def fan(u,v):
        a=lerp(-1.25,1.25,u);r=lerp(.012,.078,v)*(1+.10*np.cos(a*7)*v);return np.stack([-(.050+.012*v+.010*np.cos(a*7)*.35*v),r*np.sin(a)*1.05,-(.010+r*np.cos(a)*.75-.02)],-1)
    F.solid('steel2','fa_r',fan,29,5,mirror=True,closed=False,W={'fa_r':.6,'ua_r':.4},ref=[[[0,0,0]]])
    q=F.world('fa_r',fan(np.linspace(0,1,29),np.ones(29)));F.tube('gold',q,.0028,F.W({'fa_r':.6,'ua_r':.4}));F.tube('gold',q*[-1,1,1],.0028,F.W({'fa_l':.6,'ua_l':.4}))
    F.plate('steel','fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(-.225,-.050,v),nu=26,nv=12,off=.008,closed=True,rim=S,rows=(1,1,0,0),mirror=True,smooth=2,stiff=3,shape=lambda u,v,A,Y:.004*np.exp(-(((np.rad2deg(A)-0)%360-180)/14)**2)+.003*v**4)
    m.tag='hand'
    # gauntlet: flared cuff, back of the hand, fingers
    F.plate('steel2','fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(-.262,-.150,v)+.012*np.cos(np.deg2rad(u*360)-np.pi/2),nu=26,nv=8,off=.011,closed=True,rim=G2,rows=(0,1,0,0),mirror=True,smooth=2,stiff=3,shape=lambda u,v,A,Y:.016*v**1.6)
    for s_ in 'rl':
        g,fr,palm,ou,th=h.grip[s_];wr=h.P['hand_'+s_];k=[h.fj[f+'_01_'+s_][0] for f in('index','middle','ring','pinky')];
        a=np.stack([lerp(wr+th*.030,k[0]+th*.012,t) for t in np.linspace(.05,1.04,8)]);b=np.stack([lerp(wr-th*.030,k[3]-th*.012,t) for t in np.linspace(.05,1.04,8)]);u=np.linspace(0,1,13)
        P=a[:,None]*(1-u)[None,:,None]+b[:,None]*u[None,:,None]-palm*(.0175+.0075*np.sin(u*np.pi))[None,:,None]+palm*(.030*np.abs(2*u-1)**5)[None,:,None];st=(np.linspace(0,1,8)*3.2%1)[:,None,None];P=P-palm*.0035*st
        F.grid('steel',P,F.W('hd_'+s_),ref=P+palm*.03);F.tube('gold',P[-1]-palm*.001,.0026,F.W('hd_'+s_));finger_plates(F,'steel',None,s_)
        # thumb
        p=[h.fj['thumb_0%d_%s'%(i,s_)][0] for i in(1,2,3)];
        for i in(1,2):
            aa=p[i];d=(p[i]-p[i-1]) if i==2 else p[2]-p[1];L=np.linalg.norm(d);d/=L;up=-(h.fj['thumb_0%d_%s'%(i+1,s_)][1]@palm)+th*.6;up-=d*up.dot(d);up/=np.linalg.norm(up);sd=np.cross(d,up);u,v=np.meshgrid(np.linspace(-1.7,1.7,9),np.linspace(-.1,.95,4));P=aa+d*(v*L)[...,None]+(up*np.cos(u)[...,None]+sd*np.sin(u)[...,None])*.0130;F.grid('steel',P,F.W('hd_'+s_),ref=aa+d*(v*L)[...,None])
    m.tag='leg'
    # ---- legs
    F.plate('steel','th_r',['th_r'],lambda u,v:12+(2*u-1)*128,lambda u,v:lerp(-.385,-.115,v),nu=33,nv=14,off=.012,rim=G2,mirror=True,smooth=2.5,stiff=3,shape=lambda u,v,A,Y:.007*np.exp(-(np.rad2deg(A)/9)**2)+.004*(1-v)**4)
    def knee(u,v):
        a=u*2*np.pi;r=.071*np.sin(v*np.pi/2*.98+.02)**.75;return np.stack([r*np.sin(a)*.98,.006+r*np.cos(a)*1.10,-.030-.058*(1-v)**.85-.010*np.exp(-(r*np.sin(a)/.010)**2)*(1-v)],-1)
    F.solid('steel','sn_r',knee,28,10,mirror=True,W={'sn_r':.55,'th_r':.45},ref=[[[0,0,.05]]]);c=np.linspace(0,1,28,endpoint=False)
    for mr,w in((1,{'sn_r':.55,'th_r':.45}),(-1,{'sn_l':.55,'th_l':.45})):F.tube('gold',F.world('sn_r',knee(c,np.ones(28)))*[mr,1,1],.0038,F.W(w),closed=True)
    def kf(u,v):a=lerp(-1.2,1.2,u);r=lerp(.014,.076,v)*(1+.10*np.cos(a*7)*v);return np.stack([.060+.014*v,.004+r*np.sin(a)*1.05,-.012+r*np.cos(a)*.75],-1)
    F.solid('steel2','sn_r',kf,29,5,mirror=True,closed=False,W={'sn_r':.55,'th_r':.45},ref=[[[0,0,0]]])
    for mr,w in((1,{'sn_r':.55,'th_r':.45}),(-1,{'sn_l':.55,'th_l':.45})):F.tube('gold',F.world('sn_r',kf(np.linspace(0,1,29),np.ones(29)))*[mr,1,1],.0028,F.W(w))
    for y0,y1,o_,mt in((-.082,-.035,.016,'steel2'),(-.115,-.065,.012,'steel')):F.plate(mt,'sn_r',['sn_r'],lambda u,v:(2*u-1)*100,lambda u,v:lerp(y0-.012*np.exp(-((2*u-1)/.3)**2),y1,v),nu=21,nv=4,off=o_,rim=G2,rows=(1,0,0,0),mirror=True,smooth=2,shape=lambda u,v,A,Y:.006*np.exp(-(np.rad2deg(A)/9)**2))
    F.plate('steel','sn_r',['sn_r'],lambda u,v:u*360,lambda u,v:lerp(-.425,-.095,v),nu=32,nv=18,off=.009,closed=True,rim=G2,rows=(1,1,0,0),mirror=True,smooth=2.5,stiff=3,shape=lambda u,v,A,Y:.009*np.exp(-(np.rad2deg((A+np.pi)%(2*np.pi)-np.pi)/9)**2)+.010*(1-v)**6)
    boots(F,'steel2','leather2',lames=6)
    m.tag='helm'
    # ---- helmet: open T face
    c=np.array([0,o.ey+.004,o.ez+.078]);el=lambda v:lerp(-58,90,v**.92)
    ao=lambda e:np.where(e>19,0,np.minimum(curve([(-60,30),(-40,17),(-24,13.5),(-15,15),(-9,30),(-4,40),(4,41),(11,33),(16,14),(19,0)],e),60))
    amp=lambda u,v:ao(el(v))+u*(360-2*ao(el(v)));wd=lambda A:np.rad2deg((A+np.pi)%(2*np.pi)-np.pi)
    P=F.dome('steel',c,lambda u,v:amp((3*u*u-2*u*u*u)*.55+u*.45,v),lambda u,v:el(v),57,46,.0165,smooth=4,rmin=.080,shape=lambda u,v,A,E:.012*np.exp(-((np.sin(A)*np.cos(E))/.10)**2)*sst(.25,.7,E)+.020*sst(-.72,-1.02,E)+.006*np.exp(-(wd(A)/20)**2)*sst(.2,.0,E),rim=None)
    lv=el(np.linspace(0,1,46));k=np.nonzero(lv<17.5)[0];edge=np.concatenate([P[k,0],P[k[::-1],-1]]);F.tube('gold',edge,.0042,F.W('head'),sides=6);F.tube('gold',P[0],.0042,F.W('head'),sides=6)
    m.tag='brow'
    # brow band and nose guard, engraved
    F.dome('goldwork',c,lambda u,v:-122+u*244,lambda u,v:lerp(20.5,31,v)-7*np.abs(2*u-1)**2,41,4,.0205,smooth=4,rmin=.080,rim=('gold',.0026),shape=lambda u,v,A,E:.006*np.exp(-((np.sin(A)*np.cos(E))/.10)**2)*sst(.25,.7,E),uv=np.stack(np.meshgrid(np.linspace(0,3.0,41),np.linspace(.02,.23,4)),-1))
    F.dome('steel2',c,lambda u,v:(2*u-1)*lerp(6.5,9,v),lambda u,v:lerp(-19,22,v),7,12,.010,smooth=1.5,rim=('gold',.0024),shape=lambda u,v,A,E:.004*(1-np.abs(2*u-1))+.008)
    F.dome('goldwork',c,lambda u,v:np.where(v<.5,0,180)+(2*u-1)*curve([(0,6),(.5,60),(1,8)],np.clip(np.where(v<.5,v,1-v)*2*.5,0,.5))*.0+np.where(v<.5,1,-1)*0,lambda u,v:np.where(v<.5,lerp(32,90,v*2),lerp(90,-20,(v-.5)*2)),2,2,.02) if False else None
    m.tag='plume'
    # comb and plume
    t=np.linspace(0,1,26);E_=np.deg2rad(lerp(34,150,t));r_,_=F.sph(c,np.where(E_>np.pi/2,np.pi,0.)[None],np.where(E_>np.pi/2,np.pi-E_,E_)[None],smooth=0.);r_=gaussian_filter1d(np.maximum(r_[0],.08),3);d=np.stack([0*E_,np.sin(E_),-np.cos(E_)],-1);b0=c+d*(r_+.020)[:,None];b1=c+d*(r_+.030+.030*np.sin(t*np.pi)**.6)[:,None];wdt=.0065
    for sx in(1,-1):F.grid('steel2',np.stack([b0+[sx*wdt*1.6,0,0],b1+[sx*wdt,0,0]],1),F.W('head'),ref=np.stack([b0,b1],1))
    F.tube('gold',b1,.0085,F.W('head'),sides=6)
    rt=[];nr=[];fw=[];rg=np.random.default_rng(3)
    for i in range(150):
        k=rg.uniform(.10,.98);j=k*25;i0=int(j);p=lerp(b1[i0],b1[min(i0+1,25)],j-i0);tn=np.array([0,np.cos(np.deg2rad(lerp(34,150,k))),np.sin(np.deg2rad(lerp(34,150,k)))]);dd=np.array([0,np.sin(np.deg2rad(lerp(34,150,k))),-np.cos(np.deg2rad(lerp(34,150,k)))]);rt.append(p+[rg.normal(0,.004),0,0]);nr.append([rg.choice([-1,1])*1.,.25,0]);fw.append(dd*1.0+tn*.9+[rg.normal(0,.16),0,0])
    F.locks('hair_plume',np.array(rt),np.array(nr),np.array(fw),.25,.034,segs=7,fall=1.7,curl=.05,seed=5,tint=(.7,1.2))
    ks=np.linspace(-118,118,17);rv=[];rn=[]
    m.tag='arms_item'
    # ---- sword
    F.blade('blade','weapon',.085,.90,.060,.040,.0115,.10,fuller=.55)
    def guard(u,v):t=2*v-1;a=u*2*np.pi;w=.0105*(1-.25*np.abs(t))+.004*np.exp(-((np.abs(t)-1)/.08)**2);return np.stack([t*.112,.070+.020*np.abs(t)**2.2+w*np.sin(a),w*1.05*np.cos(a)],-1)
    F.solid('gold','weapon',guard,10,17,ref=None);F.solid('goldwork','weapon',lambda u,v:np.stack([.022*np.sin(u*6.283)*(1-.0*v),.052+.046*v,.0165*np.cos(u*6.283)],-1),12,3)
    F.solid('leather2','weapon',lambda u,v:np.stack([(.0150+.0018*np.sin(v*44+u*6.283)+.0025*np.sin(v*np.pi))*np.sin(u*6.283),lerp(-.105,.056,v),(.0125+.0018*np.sin(v*44+u*6.283)+.0025*np.sin(v*np.pi))*np.cos(u*6.283)],-1),12,34)
    F.solid('gold','weapon',lambda u,v:np.stack([.027*np.sin(np.pi*v)**.6*np.sin(u*6.283),-.128+.030*-np.cos(np.pi*v),.019*np.sin(np.pi*v)**.6*np.cos(u*6.283)],-1),16,9)
    shield(F)
    m.flags=[['chest',[0,.375,.155,-7],.40,.92,1.10,[.030,.070,.24],[.80,.56,.22],.055,.0],['pelvis',[0,.045,-.205,4],.17,.24,.60,[.030,.070,.24],[.80,.56,.22],.02,.0]]
    m.tag=''
    if hook:hook(F,m,h,o)
    m.bake();m.save('bin/%s.bin'%(sv or out),{'sh':h.sh,'fa':h.fa_len,'blade':.90,'scale':1.04});return m
def shield(F):
    w0=F.world;F.world=lambda b,P:w0(b,np.asarray(P,float)+np.array([0,0,.045])) if b=='shield' else w0(b,P)
    W=.315;H0,H1=.50,-.60
    def wid(y):return W*np.where(y>-.05,1-.05*((y+.05)/.55)**2,np.sqrt(np.clip(1-(np.clip(-.05-y,0,None)/.56)**2.1,0,1)))
    top=lambda s:.035*(1-np.abs(s)**1.6)
    def sh(s,v,k=1.,dz=0.):
        y=lerp(H1,H0,v);w=wid(y)*k;yy=y*k+(1-k)*(-.03)+top(s)*sst(-.2,.5,y)*k;x=s*w;return np.stack([x,yy,1.05*x*x+.10*(yy-.05)**2-.055-dz],-1)
    s,v=np.meshgrid(np.linspace(-1,1,33),np.linspace(.0,1,41)**.9)
    keel=lambda s,v,P:P+np.stack([0*s,0*s,-.016*np.exp(-(P[...,0]/.022)**2)],-1)
    F_=F;B=F.world('shield',np.array([[[0,0,.6]]]))
    F.grid('enamel',F.world('shield',keel(s,v,sh(s,v,.90,.004))),F.W('shield'),ref=B)
    F.grid('wood',F.world('shield',sh(s[::2,::2],v[::2,::2],.985,-.012)),F.W('shield'),ref=F.world('shield',np.array([[[0,0,-.9]]])))
    # border band with scrolls
    n=121;ang=np.linspace(0,1,n)
    s1=np.concatenate([np.linspace(-1,1,25),np.ones(48),-np.ones(48)]);v1=np.concatenate([np.ones(25),np.linspace(1,0,48)**1.0,np.linspace(0,1,48)])
    ring=lambda k,dz:sh(s1,np.clip(v1,0.002,1)**.9,k,dz)
    R=np.stack([ring(k,dz) for k,dz in((.885,.004),(.89,.011),(.94,.013),(.985,.011),(1.,.002),(.995,-.012))]);L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(R[2],axis=0),axis=1))])
    uv=np.stack([np.broadcast_to(L/L[-1]*13,(6,n)),np.broadcast_to(np.array([.0,.02,.125,.23,.25,.26])[:,None],(6,n))],-1)
    F.grid('goldwork',F.world('shield',R),F.W('shield'),uv=uv,ref=F.world('shield',np.stack([ring(.94,-.10)]*6)));
    for k,dz,r in((.888,.012,.0042),(.99,.010,.0055)):F.tube('gold',F.world('shield',ring(k,dz)),r,F.W('shield'),sides=6)
    # the sun: boss, ring and rays, in relief
    c=np.array([0,.06,0]);z0=-.075
    F.solid('gold','shield',lambda u,v:np.stack([.052*np.sin(v*1.5)*np.sin(u*6.283),.06+.052*np.sin(v*1.5)*np.cos(u*6.283),z0+.012-.040*np.cos(v*1.5)],-1),24,8,ref=[[[0,.06,.2]]])
    F.solid('goldwork','shield',lambda u,v:np.stack([lerp(.056,.082,v)*np.sin(u*6.283),.06+lerp(.056,.082,v)*np.cos(u*6.283),z0+.004-.010*np.sin(v*3.14)+1.05*(lerp(.056,.082,v)*np.sin(u*6.283))**2],-1),40,5,ref=[[[0,.06,.2]]],uv=np.stack(np.meshgrid(np.linspace(0,3,41),np.linspace(.02,.23,5)),-1))
    for i in range(16):
        a=i*np.pi/8;L_=.245 if i%4==0 else (.185 if i%2==0 else .145);w=.020 if i%2==0 else .013
        t=np.linspace(0,1,9);wav=0 if i%2==0 else 1
        d=np.array([np.sin(a),np.cos(a)]);p=np.array([np.cos(a),-np.sin(a)])
        for sg in(1,-1):
            q=c[:2]+d*lerp(.084,L_,t)[:,None]+p*(wav*.006*np.sin(t*7))[:,None];hw=(w*(1-t)**.8)[:,None];o=q+p*hw*sg;zz=lambda P:1.05*P[:,0]**2+.10*(P[:,1]-.05)**2-.059-.016*np.exp(-(P[:,0]/.022)**2)
            G=np.stack([np.concatenate([q,(zz(q)-.0115*(1-t)**.5-.001)[:,None]],1),np.concatenate([o,(zz(o)-.0005)[:,None]],1)],1);F.grid('gold',F.world('shield',G),F.W('shield'),ref=B)
    pr=[];pn=[]
    for k in np.linspace(0,1,26,endpoint=False):
        j=int(k*(n-1));pr.append(F.world('shield',R[2][j]+[0,0,-.001]));pn.append(F.h.B['shield'][:3,:3]@np.array([0,0,-1.]))
    F.rivets('steel',pr,pn,.0085,F.W('shield'))

    # hand grip and forearm strap
    F.solid('leather2','shield',lambda u,v:np.stack([.016*np.sin(u*6.283),lerp(-.075,.075,v),.045+.016*np.cos(u*6.283)+.0*u],-1),10,8)
    for y in(-.085,.085):F.tube('steel',F.world('shield',np.array([[0,y*.88,.045],[0,y,.040],[0,y*1.08,.01],[0,y*1.1,-.04]])),.008,F.W('shield'))
    F.world=w0
if __name__=='__main__':build()
