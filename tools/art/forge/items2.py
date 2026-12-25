"""New weapons and jewels: jade dragon, fire fox, night of stars, thunder."""
from items import *
import items
G_=lambda s:np.random.default_rng(s)
def dragonhead(F,at,d,up,s,mat='jade',m2='gold',eye='topaz'):
    """a small dragon head looking along d"""
    d=np.array(d,float);d/=np.linalg.norm(d);u=np.array(up,float);u-=d*u.dot(d);u/=np.linalg.norm(u);x=np.cross(d,u);at=np.array(at,float);W=lambda a,b,c:at+s*(d*a+u*b+x*c)
    hull(F,mat,[W(0,.30,.26),W(0,.30,-.26),W(0,-.22,.24),W(0,-.22,-.24),W(.55,.34,.25),W(.55,.34,-.25),W(.6,-.05,.27),W(.6,-.05,-.27),W(1.15,.16,.13),W(1.15,.16,-.13),W(1.2,.0,.14),W(1.2,.0,-.14)])
    hull(F,mat,[W(.1,-.24,.18),W(.1,-.24,-.18),W(.1,-.36,.14),W(.1,-.36,-.14),W(1.0,-.34,.10),W(1.0,-.34,-.10),W(1.0,-.42,.08),W(1.0,-.42,-.08)])
    for sg in(1,-1):
        t=np.linspace(0,1,18)[:,None];p=W(.25,.30,sg*.20)+s*(-d*.95*t+u*(.55*t-.1*t**2)+x*sg*(.35*np.sin(t*2.2)));F.tube(m2,p,s*.10*(1-t[:,0])**.7+.0004,F.W(I),sides=8)
        hull(F,m2,[W(.42,.36,sg*.10),W(.75,.30,sg*.12),W(.5,.30,sg*.31),W(.5,.47,sg*.22)]);ball(F,eye,W(.62,.24,sg*.235),s*.062,10,7)
        for i in range(4):q=.55+.15*i;hull(F,'ivory',[W(q-.04,-.03,sg*.17),W(q+.04,-.03,sg*.17),W(q,-.03,sg*.11),W(q,-.17,sg*.15)])
        t=np.linspace(0,1,16)[:,None];p=W(1.08,.05,sg*.13)+s*(-d*(.9*t)+x*sg*(.45*np.sin(t*2.6))+u*(-.15*t));F.tube(m2,p,s*.030*(1-.8*t[:,0]),F.W(I),sides=6)
        for i in range(3):feather(F,mat,W(.05-.1*i,.1-.14*i,sg*.25),-d+x*sg*(.75)+u*(.3-.35*i),x*sg,s*.55,s*.11,bend=.1,n=8)
def scalebody(F,mat,path,r,n=16,step=70):
    p=np.asarray(path);T=np.gradient(p,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True);N=np.cross(T,[0,0,1.]);b=np.linalg.norm(N,axis=1,keepdims=True);N=np.where(b>.05,N/np.maximum(b,1e-6),[1.,0,0]);B=np.cross(T,N);a=np.arange(n)*TAU/n;L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]);s=np.abs(np.sin(L[:,None]*step+a*4))*np.abs(np.sin(L[:,None]*step-a*4));rr=np.broadcast_to(r,len(p))[:,None]*(1+.16*s**.5);F.grid(mat,p[:,None]+rr[...,None]*(N[:,None]*np.cos(a)[None,:,None]+B[:,None]*np.sin(a)[None,:,None]),F.W(I),closed=True)
def star(F,mat,at,R,r,n=5,k=.46,th=.34,seed=0):
    """a real star: n points, each cut from its own block"""
    at=np.array(at,float)
    for i in range(n):
        a=i*TAU/n;t=np.array([np.sin(a),0,np.cos(a)]);b0,b1=[np.array([np.sin(a+q),0,np.cos(a+q)])*k for q in(-np.pi/n,np.pi/n)];hull(F,mat,np.array([t,b0,b1,[0,th,0],[0,-th,0],t*.5+[0,th*.42,0],t*.5-[0,th*.42,0]])*r,at,R,tint=.85+.3*((i*2+seed)%3)/2)
# ---------------------------------------------------------------- jade dragon
def sword_n(F):
    pr=lambda k:.031*(1-.12*k+.30*np.exp(-((k-.80)/.10)**2)+.10*np.exp(-((k-.03)/.05)**2))*np.clip((1-k)/.16,0,1)**.80
    bladeshape(F,pr,.110,1.00,.0120,mat='jadeblade',full=1.,core='glow_jade',corew=.06,bevel=.64)
    for sz in(1,-1):
        t=np.linspace(0,1,60);F.tube('gold',np.stack([.0125*np.sin(t*19),.16+.42*t,0*t+sz*.0072],-1),.0016*(1-.7*t),F.W(I),sides=6)
    for sd in(1,-1):dragonhead(F,(sd*.020,.082,0),(sd*1.,.22,0),(-sd*.15,1,0),.060)
    for sz in(1,-1):gemset(F,'emerald_glow','gold',(0,.086,sz*.017),rot((1,0,0),sz*np.pi/2),.015,cl=4)
    grip(F,-.120,.055,.0140,'jade_leather','gold',turn=12)
    for y in(.048,-.128):lathe(F,'gold',[(.016,0),(.021,.006),(.016,.012)],at=(0,y,0),nu=20)
    lathe(F,'jade',[(.001,-.040),(.013,-.034),(.020,-.018),(.017,-.004),(.012,.0)],at=(0,-.130,0),nu=20,flute=.05,fn=8)
    p=np.stack([.006*np.sin(np.linspace(0,5,30)),np.linspace(-.168,-.30,30),0*np.linspace(0,1,30)],-1);F.tube('tassel',p,.0035,F.W(I),sides=6)
    for i in range(18):a=i*TAU/18;q=p[-1]+np.stack([.010*np.cos(a)*np.linspace(.4,1,8),np.linspace(0,-.10,8),.010*np.sin(a)*np.linspace(.4,1,8)],-1);F.tube('tassel',q,.0022,F.W(I),sides=5)
    torus(F,'jade',(0,-.235,0),.015,.005,nu=26)
def shield_n(F):
    R0=.40;z=lambda r:-.115*(1-(r/R0)**2)**.75-.012;c0=np.array([0,-.06,0])
    def dish(k0,k1,dz,mat,nr=22,uvs=None):
        a,k=np.meshgrid(np.linspace(0,TAU,96,endpoint=False),np.linspace(k0,k1,nr));r=k*R0;P=np.stack([r*np.sin(a),r*np.cos(a),z(np.minimum(r,R0*.9999))-dz],-1)+c0;F.grid(mat,P,F.W(I),closed=True,ref=np.array([[[0,-.06,.6]]]),uv=uvs)
    # scales of lacquered jade, ring over ring
    dish(.02,.90,-.004,'jade_dark')
    for j in range(7):
        r=.335-.040*j;n=int(TAU*r/.052);
        for i in range(n):
            a=(i+.5*(j%2))*TAU/n;d=np.array([np.sin(a),np.cos(a),0]);q=c0+d*(r-.010)+[0,0,z(r-.010)-.002-.0012*j];feather(F,'jade' if (i*3+j)%7 else 'jade_light',q,d+np.array([0,0,.16]),(0,0,-1),.058,.0320,bend=0,n=8)
    for k,dz,r in((.90,.006,.0065),(.995,.004,.0085)):a=np.linspace(0,TAU,96,endpoint=False);F.tube('gold',c0+np.stack([k*R0*np.sin(a),k*R0*np.cos(a),0*a+z(k*R0)-dz],-1),r,F.W(I),closed=True,sides=8)
    a=np.linspace(0,TAU,97);dish(.90,.995,.004,'goldwork',4,np.stack(np.meshgrid(np.linspace(0,14,97),np.linspace(.02,.23,4)),-1))
    gemset(F,'emerald_glow','gold',c0+[0,0,z(0)-.020],rot((1,0,0),-np.pi/2),.040,cl=8,n=10);torus(F,'gold',c0+[0,0,z(.06)-.008],.062,.007)
    # the dragon goes round once and looks out of the middle
    t=np.linspace(0,1,150);an=-2.4+t*TAU*1.32;rr=.285-.170*t**1.5;p=c0+np.stack([rr*np.sin(an),rr*np.cos(an),z(rr)-.030-.035*t**3],-1);w=.030*np.clip(t/.35,0,1)**.8*(1-.12*t);scalebody(F,'gold',p,w,18,110)
    for i in range(8,146,6):T=p[min(i+1,149)]-p[i-1];T/=np.linalg.norm(T);feather(F,'jade_light',p[i]+[0,0,-w[i]*.8],-T*.6+np.array([0,0,-1.]),np.cross(T,[0,0,1.]),.040*np.clip(t[i]/.3,.2,1),.011,bend=.25,n=7)
    for i,sg in((45,1),(95,-1)):
        T=p[i+1]-p[i-1];T/=np.linalg.norm(T);s=np.cross(T,[0,0,1.])*sg
        for k in range(4):b=np.linspace(0,1,12)[:,None];v=s*np.cos(.5*(k-1.5))+T*np.sin(.5*(k-1.5));F.tube('gold',p[i]+s*.018+v*(.070*b)+np.array([0,0,-1.])*(.028*np.sin(b*3.0)-.012),.0085*(1-b[:,0])**.6+.0005,F.W(I),sides=7)
    T=p[-1]-p[-6];T/=np.linalg.norm(T);dragonhead(F,p[-1],T*.35+np.array([0,-.15,-1.]),(0,1,.1),.100,mat='gold',m2='jade_light',eye='emerald_glow')
    F.grid('wood',np.stack([np.stack([r*R0*np.sin(a[:-1]),r*R0*np.cos(a[:-1]),0*a[:-1]+z(r*R0*.999)+.016],-1)+c0 for r in(.02,.4,.7,.97)]),F.W(I),closed=True,ref=np.array([[[0,-.06,-.9]]]))
# ---------------------------------------------------------------- fire fox
def dagger_n(F):
    wv=lambda k:.024*np.sin(k*np.pi*2.2)*(1-.3*k)+.055*k**2
    curved(F,lambda k:.0250*(1-.30*k+.20*np.exp(-((k-.62)/.10)**2))*np.clip((1-k)/.34,0,1)**.75*(1+.07*np.sin(k*38)*(k>.15)*(k<.8)),wv,.060,.66,.0095,mat='emberblade',rune='glow_ember',rk=(.03,.92),n=100)
    for sd in(1,-1):
        for i in range(5):k=i/4;a=np.deg2rad(lerp(35,135,k));feather(F,'gold' if i%2 else 'red_enamel',(sd*.008,.058,-.004+.002*i),(sd*np.sin(a),np.cos(a),0),(0,0,-1),.074*(1-.35*k),.0125,bend=.40*sd,n=10)
    for sz in(1,-1):gemset(F,'lava_gem','gold',(0,.058,sz*.0125),rot((1,0,0),sz*np.pi/2),.0125,cl=4)
    grip(F,-.092,.046,.0128,'red_leather','gold',turn=11)
    for y in(.040,-.098):lathe(F,'gold',[(.014,0),(.0178,.005),(.014,.010)],at=(0,y,0),nu=20)
    t=np.linspace(0,1,40);p=np.stack([.020*np.sin(t*2.4),-.100-.075*t,0*t],-1);F.tube('fur_red',p,.0135*np.sin(np.clip(t*.95+.05,0,1)*np.pi)**.6+.001,F.W(I),sides=10);F.tube('fur_white',p[30:],.0128*np.sin(np.clip(t[30:]*.95+.05,0,1)*np.pi)**.6+.0012,F.W(I),sides=10)
# ---------------------------------------------------------------- night of stars
def staff_n(F):
    sw=shaft(F,-.95,.47,.0145,tw=.003,knots=False,mat='nightwood');c=np.array([0,.700,0])
    a=np.linspace(-2.55,2.55,110);w=np.cos(a/2.55*np.pi/2)**.62;F.tube('silver',c+np.stack([.158*np.sin(a),-.158*np.cos(a),0*a],-1),.0175*w+.0008,F.W(I),sides=14,flat=.7);F.tube('glow_star',c+np.stack([.131*np.sin(a*.93),-.131*np.cos(a*.93)+.004,0*a],-1),.0040*w+.0005,F.W(I),sides=8)
    star(F,'crystal_star',c+[0,.030,0],FR,.078,5)
    for i in range(8):an=i*TAU/8+.39;d=np.array([np.sin(an),np.cos(an),0]);hull(F,'silver',[c+[0,.030,0]+d*.050+[-d[1]*.006,d[0]*.006,0],c+[0,.030,0]+d*.050-[-d[1]*.006,d[0]*.006,0],c+[0,.030,0]+d*(.115 if i%2 else .085),c+[0,.030,.008]+d*.055,c+[0,.030,-.008]+d*.055])
    g=G_(3)
    for r,q,ax,ang in((.215,.0032,(1,0,0),1.15),(.190,.0028,(1,.6,0),1.35)):
        Rm=rot(ax,ang);torus(F,'silver',c,r,q,R=Rm,nu=80,sides=6)
        for k in range(9):an=k*TAU/9+g.uniform(0,.4);p=c+Rm@np.array([r*np.cos(an),r*np.sin(an),0]);star(F,'diamond' if k%3 else 'crystal_star',p,FR,(.012 if k%3 else .022))
    for s in(1,-1):
        for i in range(4):k=i/3;aa=np.deg2rad(lerp(30,108,k));feather(F,'silver',(s*.012,.490,-.005*(i%2)),(s*np.sin(aa),np.cos(aa),0),(0,0,-1),.135*(1-.4*k),.0145,bend=-.25*s,n=11)
    for x,l in((-.10,.10),(-.05,.15),(.05,.13),(.10,.09)):y0=c[1]-np.sqrt(.158**2-x*x)-.016;chain(F,'silver',np.stack([np.full(12,x),np.linspace(y0,y0-l,12),0*np.arange(12)],-1),.0060,.0012);star(F,'crystal_star',(x,y0-l-.014,0),FR,.017)
    for y0 in(.42,-.15,.14):lathe(F,'silver',[(.017,0),(.0245,.006),(.0225,.020),(.0245,.034),(.017,.040)],at=(0,y0,0),nu=26)
    grip(F,-.140,.145,.0180,'night_leather','silver',turn=15,sz=1.);hull(F,'crystal_star',np.concatenate([ringpts(.012,0,6),[[0,-.060,0],[0,.02,0]]]),(0,-.965,0))
# ---------------------------------------------------------------- thunder
def great_n(F):
    pr=lambda k:.074*(1-.10*k+.34*np.exp(-((k-.10)/.07)**2)+.26*np.exp(-((k-.84)/.07)**2))*np.clip((1-k)/.13,0,1)**.85
    bladeshape(F,pr,.170,1.56,.028,mat='stormblade',edge='bolt_edge',n=110,bevel=.76,full=1.,core='storm_core',corew=.15)
    g=G_(9)
    for sz in(1,-1):
        def bolt(p,a,L,w,dep):
            q=[np.array(p,float)]
            while (len(q)-1)*.045<L:a2=a+(1 if len(q)%2 else -1)*g.uniform(.35,.75);q.append(q[-1]+np.array([np.sin(a2),np.cos(a2)])*g.uniform(.030,.060))
            q=np.array(q);q[:,0]=np.clip(q[:,0],-.050,.050);F.tube('glow_bolt',np.stack([q[:,0],q[:,1],0*q[:,0]+sz*.0152],-1),w*np.linspace(1,.4,len(q)),F.W(I),sides=5)
            if dep:
                for k in range(3,len(q)-3,4):bolt(q[k],a+g.choice([-1,1])*g.uniform(.5,.9),.075,w*.55,0)
        bolt((0,.26),0,1.08,.0040,1)
        for i in range(5):y=.40+i*.20;hull(F,'gold',[(sx*.012,y+sy*.022,sz*.0135) for sx,sy in((1,0),(-1,0),(0,1),(0,-1))]+[(0,y,sz*.021)])
    for sd in(1,-1):   # guard shaped like two bolts
        z_=np.array([[.030,.150],[.115,.205],[.100,.160],[.215,.235],[.165,.150],[.255,.165],[.105,.105],[.120,.135],[.030,.095]]);n_=len(z_)
        for a_,b_ in((0,3),(1,5),(2,7),(3,8),(0,8)):pass
        for tri in((0,1,8),(1,2,8),(2,3,6),(3,4,6),(4,5,6),(2,6,8),(6,7,8)):
            q=z_[list(tri)];hull(F,'gold' if tri[0]%2 else 'storm_enamel',[(sd*x,y,s_*.016) for x,y in q for s_ in(1,-1)])
        F.tube('gold',np.stack([sd*z_[[0,1,2,3,4,5,6,7,8],0],z_[:,1],0*z_[:,0]],-1),.0055,F.W(I),sides=7)
    for sz in(1,-1):gemset(F,'crystal_star','gold',(0,.140,sz*.026),rot((1,0,0),sz*np.pi/2),.028,cl=6,n=9)
    lathe(F,'storm_enamel',[(.020,.075),(.040,.095),(.046,.135),(.038,.180),(.020,.205)],nu=26,sz=.62);grip(F,-.385,.080,.0178,'storm_leather','gold',turn=24)
    for y in(.074,-.155,-.392):lathe(F,'gold',[(.0195,0),(.0245,.007),(.0195,.014)],at=(0,y,0),nu=20)
    for i in range(4):a=i*TAU/4+.78;hull(F,'gold',[(.010*np.cos(a),-.392,.010*np.sin(a)),(.026*np.cos(a),-.410,.026*np.sin(a)),(.014*np.cos(a),-.480,.014*np.sin(a)),(.030*np.cos(a+.3),-.430,.030*np.sin(a+.3)),(.016*np.cos(a-.3),-.420,.016*np.sin(a-.3))])
    hull(F,'crystal_star',cut('round',8)*.019,(0,-.432,0))
# ---------------------------------------------------------------- jewels
def ring9(F):   # jade dragon biting its own tail
    band(F,'gold',lambda a:dprof(.018,.011));t=np.linspace(0,1,260);a=.35+t*(TAU-.55);w=.026*np.clip(t/.30,0,1)**.75;p=np.stack([(RR+.022)*np.sin(a),(RR+.022)*np.cos(a),.016*np.sin(a*3)],-1);scalebody(F,'jade',p,w,18,95)
    for i in range(20,256,10):n=np.array([np.sin(a[i]),np.cos(a[i]),0]);T=p[i+1]-p[i-1];T/=np.linalg.norm(T);feather(F,'gold',p[i]+n*w[i]*.8,n-T*.7,np.cross(n,T),.045*np.clip(t[i]/.3,.3,1),.012,bend=.3,n=8)
    T=p[-1]-p[-8];T/=np.linalg.norm(T);n=np.array([np.sin(a[-1]),np.cos(a[-1]),0]);dragonhead(F,p[-1],T+n*.25,n,.082,m2='gold',eye='topaz');gemset(F,'emerald_glow','gold',(.045,RR+.075,0),rot((0,0,-1),.25),.030,cl=5,n=9)
def ring10(F):   # storm core
    band(F,'gold',lambda a:dprof(.024,.014));band(F,'storm_enamel',lambda a:[(p*1.12+.001,q*.55) for p,q in dprof(.024,.014)])
    gemset(F,'crystal_star','gold',(0,RR+.095,0),UP,.050,kind='step',sx=1.,sz=1.,cl=4)
    for i in range(6):
        a=i*TAU/6+.26;d=np.array([np.cos(a),0,np.sin(a)]);x=np.array([-d[2],0,d[0]]);q=np.array([[.052,.045,0],[.090,.080,.016],[.074,.082,-.006],[.118,.128,.010]]);F.tube('gold',np.array([d*r+x*s+[0,RR+y,0] for r,y,s in q]),np.array([.011,.0085,.0075,.0012]),F.W(I),sides=6)
    for sx in(1,-1):
        for i in range(4):t=sx*(.50+i*.17);n=np.array([np.sin(t),np.cos(t),0]);hull(F,'sapphire',cut('step')*(.0135-.0015*i),n*(RR+.019),rot((0,0,-1),t))
def neck7(F):   # fox mask pendant
    chain(F,'gold',hang(),.0165,.0034);bail(F,'gold',-.012,.017,.0046);c=np.array([0,-.125,0])
    c=np.array([0,-.150,0]);V=lambda x,y,z:c+np.array([x,y,-z])*1.35
    for s in(1,-1):
        hull(F,'ivory',[V(0,.036,.030),V(0,-.074,.046),V(s*.012,-.070,.040),V(s*.060,.026,.010),V(s*.046,-.024,.012),V(0,.036,-.006),V(0,-.070,.004),V(s*.056,.026,-.006)])
        hull(F,'red_enamel',[V(0,.052,.020),V(0,.030,.031),V(s*.062,.040,.006),V(s*.060,.022,.012),V(s*.020,.028,.030),V(0,.050,-.006),V(s*.058,.036,-.006)])
        hull(F,'red_enamel',[V(s*.010,.044,.018),V(s*.066,.032,.004),V(s*.066,.122,-.002),V(s*.034,.046,.024),V(s*.014,.044,-.006),V(s*.062,.032,-.008)]);hull(F,'gold',[V(s*.028,.050,.026),V(s*.058,.042,.014),V(s*.060,.098,.006),V(s*.040,.052,.027)])
        hull(F,'lava_gem',[V(s*.014,-.006,.036),V(s*.046,.014,.022),V(s*.034,-.006,.028),V(s*.026,.010,.034),V(s*.030,.002,.038)])
        for i in range(3):F.tube('red_enamel',np.array([V(s*.020,-.034-.010*i,.038),V(s*.042,-.024-.013*i,.018)]),.0030,F.W(I),sides=6)
        for i in range(4):k=i/3;a=np.deg2rad(lerp(100,150,k));feather(F,'gold' if i%2 else 'red_enamel',V(s*.036,-.014,-.004-.002*i),(s*np.sin(a),np.cos(a),0),(0,0,-1),.115*(1-.2*k),.019,bend=.3*s,n=10)
    ball(F,'darkwood',V(0,-.070,.046),.0105,12,8);hull(F,'gold',[V(0,.040,.034),V(.008,.022,.034),V(-.008,.022,.034),V(0,.002,.037),V(0,.020,.040)])
    h=hang()
    for s in(1,-1):
        for q in(.34,.46):gemset(F,'ruby','gold',h[int((s*q+1)/2*159)],FR,.0135,cl=0)
def neck8(F):   # a string of stars
    h=hang(.36,.62,-.02);chain(F,'silver',h,.0125,.0024)
    for q,r in((0,.050),(.15,.026),(-.15,.026),(.28,.034),(-.28,.034),(.41,.022),(-.41,.022),(.53,.026),(-.53,.026)):
        p=h[int((q+1)/2*159)]+[0,-r*1.25,-.004];star(F,'crystal_star' if abs(q) in(0,.28,.53) else 'moonstone',p,FR,r*1.08);a=np.linspace(0,TAU,40,endpoint=False);F.tube('silver',p+np.stack([r*1.14*np.cos(a),r*1.14*np.sin(a),0*a+.004],-1),.0030,F.W(I),closed=True,sides=6)
        for i in range(8):an=i*TAU/8;d=np.array([np.sin(an),np.cos(an),0]);x=np.array([d[1],-d[0],0]);hull(F,'silver',[p+d*r*1.12+x*r*.10+[0,0,.004],p+d*r*1.12-x*r*.10+[0,0,.004],p+d*r*(1.62 if i%2==0 else 1.32)+[0,0,.004],p+d*r*1.16+[0,0,-.002]])
    for x,l in((-.022,.05),(0,.085),(.022,.05)):chain(F,'silver',np.stack([np.full(10,x),np.linspace(-.165,-.165-l,10),0*np.arange(10)],-1),.0058,.0012);hull(F,'crystal_star',np.concatenate([ringpts(.0085,-.004,6),[[0,-.034,0],[0,.012,0]]]),(x,-.177-l,0))
def _pair(F,fn):
    for s in(1,-1):fn(F,s*.13,s)
def ear1(F):   # jade drops
    def one(F,x,s):
        t=np.linspace(0,1,30);F.tube('gold',np.stack([x+.0+.026*np.sin(t*4.2)*-s,.300+.030*np.cos(t*4.2),0*t],-1),.0042,F.W(I),sides=7);gemset(F,'emerald_glow','gold',(x,.250,-.004),FR,.022,cl=4)
        torus(F,'jade',(x,.135,0),.056,.0150,nu=50,sides=14);torus(F,'gold',(x,.135,-.012),.056,.0028,nu=50);t=np.linspace(0,1,60);a=t*5.4+.4;scalebody(F,'gold',np.stack([x+s*.046*np.sin(a),.135+.046*np.cos(a),-.018+0*a],-1),.0085*np.clip(t/.3,0,1)**.6,10,190)
        chain(F,'gold',np.array([[x,.228,0],[x,.198,0]]),.0065,.0015)
        for i,(dx,l) in enumerate(((-.024,.09),(0,.13),(.024,.09))):chain(F,'gold',np.stack([np.full(12,x+dx),np.linspace(.072,.072-l,12),0*np.arange(12)],-1),.0062,.0013);hull(F,'emerald',cut('pear')*.0135,(x+dx,.060-l,0),FR)
    _pair(F,one)
def ear2(F):   # small bolts
    def one(F,x,s):
        gemset(F,'crystal_star','gold',(x,.270,-.004),FR,.026,kind='step',cl=4)
        q=np.array([[.010,.236],[-.034,.130],[.0,.140],[-.030,.020],[.052,.160],[.016,.152],[.040,.232]])*[s,1]+[x,0]
        for tri in((0,1,5),(0,5,6),(1,2,5),(2,3,4),(2,4,5)):hull(F,'storm_enamel',[(q[i][0],q[i][1],z_) for i in tri for z_ in(.007,-.007)])
        F.tube('gold',np.concatenate([q,0*q[:,:1]],1),.0050,F.W(I),closed=True,sides=8);hull(F,'crystal_star',cut('round',7)*.011,(x+s*.008,.160,-.010),FR)
        chain(F,'gold',np.array([[x-s*.030,.014,0],[x-s*.030,-.040,0]]),.0065,.0014);hull(F,'crystal_star',np.concatenate([ringpts(.010,-.004,6),[[0,-.040,0],[0,.014,0]]]),(x-s*.030,-.056,0))
    _pair(F,one)
def brace1(F):   # star bracelet
    a=np.linspace(0,TAU,200,endpoint=False);R0=.170
    for z_,ph in((.030,0),(-.030,np.pi)):F.tube('silver',np.stack([(R0+.006*np.cos(a*12+ph))*np.sin(a),(R0+.006*np.cos(a*12+ph))*np.cos(a),z_*np.cos(a*6)],-1),.0088,F.W(I),closed=True,sides=9)
    band(F,'night_enamel',lambda t:[(.006,q*.024) for q in(-1,-.5,0,.5,1)]+[(-.004,.022),(-.004,-.022)],R0=R0)
    for i in range(12):
        t=i*TAU/12;n=np.array([np.sin(t),np.cos(t),0]);Rm=rot((0,0,-1),t)
        if i==0:gemset(F,'crystal_star','silver',n*(R0+.036),UP,.034,kind='round',cl=0,n=10);star(F,'silver',n*(R0+.020),UP,.082,8,k=.62,th=.10)
        else:star(F,'diamond' if i%2 else 'crystal_star',n*(R0+.018),Rm,(.018 if i%2 else .028))
    for sx in(1,-1):
        aa=np.linspace(-1.7,1.7,40);w=np.cos(aa/1.7*np.pi/2)**.7;F.tube('silver',np.stack([sx*(.060+.036*np.cos(aa)),R0+.020+0*aa-.006*np.cos(aa),.050*np.sin(aa)],-1),.0080*w+.0005,F.W(I),sides=9)
ALL2=['sword_n','shield_n','dagger_n','staff_n','great_n','ring9','ring10','neck7','neck8','ear1','ear2','brace1']
for k in list(globals()):
    if k in ALL2:setattr(items,k,globals()[k])
if __name__=='__main__':
    import warnings;warnings.filterwarnings('ignore')
    for n in sys.argv[1:] or ALL2:
        try:
            m,F=new();globals()[n](F);m.bake(rays=28,dist=.05 if not n.startswith('shield') else .10,skip=());m.save('bin/item_%s.bin'%n,{'sh':.2,'fa':.3})
        except Exception:
            import traceback;print('FAIL',n);traceback.print_exc(limit=-3)
