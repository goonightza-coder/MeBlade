"""Foes and lords for the plain of ice, the fallen city and the drowned capital. python3 scripts/world/foes_src/foes_world.py <out> [names]
Made with the same clay as MeBlade's own (mon.py, monsters.py); the four-legged ones move by the rules of the wolf."""
import os as _o,sys as _s;_s.path.insert(0,_o.path.join(_o.path.dirname(_o.path.abspath(__file__)),"..","..","..","tools","art"))
from monsters import *
import monsters
def quad(sh,hp,L,neck,head,jaw,t1,t2,kn=.52,knf=.05,knb=-.10,fx=1.05,ff=-.02,fb=.05,**k):
    """sh, hp: places of the chest and the hips; L: x of the legs in front and behind, z of both, height where they begin"""
    B={'body':[None,hp],'chest':['body',sh],'neck':['chest',neck],'head':['neck',head],'jaw':['head',jaw],'t1':['body',t1],'t2':['t1',t2]};legs=[]
    xf,xb,zf,zb,yf,yb=L
    for n,x,z,y,q,e in(('fr',xf,zf,yf,knf,ff),('fl',-xf,zf,yf,knf,ff),('br',xb,zb,yb,knb,fb),('bl',-xb,zb,yb,knb,fb)):
        B['u'+n]=['chest' if n[0]=='f' else 'body',(x,y,z)];B['l'+n]=['u'+n,(x*fx,y*kn,z+q)];legs.append(['u'+n,'l'+n,(x*fx,.05,z+e)])
    g=beast(B,legs,kind='wolf',**k);g.F=[A(*f) for _,_,f in legs];g.legs=legs;return g
def segs(g,rb=.15,rc=.19,rl=.07,rn=.12):
    a=g.at;s={'body':[(a['body'],a['body']+A(0,0,.15),rb)],'chest':[(a['chest']+A(0,0,-.12),a['chest']+A(0,0,.1),rc)],'neck':[(a['neck'],(a['neck']+a['head'])/2,rn)],'head':[(a['head']+A(0,0,.04),a['head']+A(0,-.03,-.22),.07)],'t1':[(a['t1'],a['t2'],.05)],'t2':[(a['t2'],a['t2']+A(0,-.10,.26),.05)]}
    for i,(u,l,_) in enumerate(g.legs):s[u]=[(a[u],a[l],rl)];s[l]=[(a[l],g.F[i],rl*.7),(g.F[i],g.F[i]+A(0,0,-.09),rl*.7)]
    g.seg=s;return ['body','chest','neck','head','t1','t2']+[x for l in g.legs for x in l[:2]]
def ball(g,p,r,m,w,h=None,R=None):
    r=A(*r) if np.ndim(r) else A(r,r,r);h=h or r.min()*.42;p=A(*p);k=r.max()+h*2;g.sdf(lambda q:ell(q,p,r,R),p-k,p+k,h,m,w,0)
def vein(g,f,p,d,n,step,rad,m,w,seed=0,fork=1):
    """a crack of light that runs over the skin of f"""
    z=np.random.default_rng(seed);E=np.eye(3)*.004;gr=lambda q:nz(np.array([f((q+e)[None])[0]-f((q-e)[None])[0] for e in E]));p=A(*p);d=nz(A(*d));Q=[]
    for i in range(n):
        for _ in range(4):p=p-gr(p)*f(p[None])[0]*.9
        N=gr(p);Q.append(p);d=nz(d+z.normal(size=3)*.75);d=nz(d-N*(d@N));p=p+d*step
        if fork and i==n//2:vein(g,f,p,nz(d+np.cross(N,d)*1.2),n//2,step*.9,rad*.75,m,w,seed+50,0)
    g.tube(Q,rad*np.sin(np.linspace(.35,2.9,len(Q)))**.6,m,w,4)
def soft(g,s,al):return lambda P:g.W((s,al),P)
# ================================================================ the plain of the ice beasts
def icebear():
    """a bear that has slept under the glacier so long that it grew on him"""
    g=quad((0,1.02,-.34),(0,.92,.42),(.27,.24,-.50,.55,.92,.80),(0,1.06,-.66),(0,1.02,-.94),(0,.95,-1.00),(0,.98,.80),(0,.90,.92),kn=.50,knf=.05,knb=-.10,height=1.5);a=g.at;F=g.F
    fu=M('b4cfec',0,'eef7ff',.45);f2=M('86aedb',0,'d2eaff',.6);dk=M('16294a',0,'7fb0de',.6);ic=M('6fb9ec',.25,'f2fdff',.9);i2=M('3a7cc4',.3,'a8e0ff',.8);gl=M('1890e8',0,None,0,'30c0ff',2.2);th=M('f4f0de',0,'ffffff',.3)
    def f(p):
        d=smin(.12,ell(p,a['chest']+A(0,.02,-.06),(.34,.37,.36)),ell(p,a['body']+A(0,.0,.06),(.33,.33,.40)),ell(p,a['chest']+A(0,.24,.02),(.21,.20,.26)),cap(p,a['neck']+A(0,.02,.05),a['head']+A(0,.02,.05),.235,.170))
        d=smin(.06,d,ell(p,a['head']+A(0,.02,.0),(.165,.150,.170)));d=smin(.05,d,cap(p,a['head']+A(0,-.035,-.10),a['head']+A(0,-.060,-.255),.092,.066))
        for i,(u,l,_) in enumerate(g.legs):b=u[1]=='b';d=smin(.07,d,cap(p,a[u]+A(0,.04,0),a[l],.165 if b else .150,.110),cap(p,a[l],F[i]+A(0,.06,0),.112,.098),ell(p,F[i]+A(0,.015,-.055),(.115,.070,.150)))
        return smin(.05,d,ell(p,a['t2'],(.06,.07,.07)))-.014*np.abs(np.sin(p[...,1]*21+p[...,2]*13+3*noise(p,8,1)))*sst(.25,.6,p[...,1])
    al=segs(g,.28,.30,.12,.18)
    g.sdf(f,(-.55,-.04,-1.36),(.55,1.60,1.06),.0205,fu,(.05,al),tint=lambda P:np.clip(.50+.55*sst(.10,1.0,P[:,1])+.10*noise(P,6,7),.4,1.1)*(1-.62*sst(.20,.05,np.linalg.norm((P-a['head']-A(0,.03,-.17))*A(1.15,1.7,1),axis=1))))
    h=a['head'];ball(g,h+A(0,-.005,-.315),(.052,.034,.030),dk,'head',.011)
    g.sdf(lambda p:cap(p,h+A(0,-.115,-.05),h+A(0,-.140,-.225),.070,.042),h-A(.10,.23,.30),h+A(.10,.0,.06),.013,f2,'jaw')
    g.sdf(lambda p:cap(p,h+A(0,-.085,-.06),h+A(0,-.105,-.225),.050,.036),h-A(.10,.18,.30),h+A(.10,.0,.06),.012,dk,'jaw',0)
    for sg in(1,-1):
        ball(g,h+A(sg*.082,.052,-.136),(.046,.030,.030),dk,'head',.009,rot((0,0,1),sg*.45));ball(g,h+A(sg*.080,.050,-.156),(.032,.017,.020),gl,'head',.007,rot((0,0,1),sg*.45));g.tube([h+A(sg*.022,.062,-.185),h+A(sg*.075,.098,-.160),h+A(sg*.135,.125,-.085)],[.014,.030,.010],i2,'head',6,.7)
        ball(g,h+A(sg*.125,.140,.025),(.055,.060,.030),fu,'head',.014);ball(g,h+A(sg*.127,.140,.005),(.032,.038,.020),dk,'head',.012)
        g.horn(h+A(sg*.050,-.080,-.230),(sg*.25,1.,-.25),(-sg*.1,.2,.5),.145,.021,th,'jaw',8,6);g.horn(h+A(sg*.034,-.085,-.265),(0,-1,0),(0,0,.4),.050,.012,th,'head',5,5)
    # the glacier on his back: plates that lie over each other, and shards between them
    W=soft(g,.07,['body','chest','neck']);r=np.random.default_rng(5)
    for i in range(6):
        z=-.62+.215*i;y=1.36-.075*abs(i-1.6)**1.25;wd=.27-.018*abs(i-2);n=9;t=np.linspace(-1.12,1.12,n);O=np.stack([np.sin(t)*wd*1.18,y-.33+np.cos(t)*.33,0*t],-1)
        P=np.concatenate([O+A(0,.015,z-.12),O*A(1.12,1.0,1)+A(0,.065,z+.13),O*A(.93,.98,1)+A(0,-.04,z+.10)]);g.hull(P,[ic,i2][i%2],W,.25)
    for i in range(17):
        u=i/16;sg=(-1)**i;z=lerp(-.60,.62,u);k=1-abs(u-.32)*.95;p=A(sg*r.uniform(.03,.15),1.30-.13*abs(u-.3)*1.5,z);g.shard(p,.050*r.uniform(.8,1.3),r.uniform(.26,.46)*k+.08,A(sg*r.uniform(.1,.55),1,.30+.4*u),[ic,i2,gl][0 if i%5==0 else (1 if i%3 else 2)],W,5,seed=i,g=.2)
    for k,(u,l,_) in enumerate(g.legs[:2]): # armour of ice on the forelegs
        sg=1 if k==0 else -1;p=a[u];w={u:.65,'chest':.35}
        for j,(dy,L,q) in enumerate(((.17,.40,.5),(.09,.34,.95),(.0,.27,1.5))):g.shard(p+A(sg*.09,dy,-.02+.04*j),.085-.012*j,L,A(sg*(.35+q*.7),1-.25*q,.10),[ic,i2,ic][j],w,6,seed=j+k*7,g=.3)
        n=7;t=np.arange(n)*2*np.pi/n;R=lambda rr,y:np.stack([np.cos(t)*rr,0*t+y,np.sin(t)*rr],-1)+A(F[k][0],0,F[k][2]+.0);g.hull(np.concatenate([R(.150,.20),R(.172,.36),R(.125,.44)]),i2,l,.35)
        for j in range(3):g.shard(A(F[k][0]+sg*.11,.27+.02*j,F[k][2]+.06-.09*j),.034,.20,A(sg*.9,.7,.25-.3*j),ic,l,5,seed=j,g=.3)
    for i in range(4):
        for j in(-1.5,-.5,.5,1.5):g.horn(F[i]+A(j*.046,-.005,-.175),(j*.12,-.10,-1),(0,-.55,0),.115,.020,i2,g.legs[i][1],6,5)
    for i in range(12): # icicles in the beard
        t=(i-5.5)/5.5;g.shard(a['neck']+A(t*.17,-.13-.05*(1-t*t),-.10-.02*(i%2)),.022,.15+.10*(1-abs(t)),A(t*.12,-1,.10),[ic,gl,i2][i%3],{'neck':.7,'chest':.3},4,seed=i)
    g.save('icebear',F_,1.10)
def b_icebeast():
    """the first beast of the plain: fangs like swords, antlers that the northern lights have grown"""
    g=quad((0,1.18,-.24),(0,1.00,.44),(.27,.20,-.40,.54,1.06,.88),(0,1.26,-.58),(0,1.38,-.88),(0,1.32,-.94),(0,1.04,.72),(0,1.12,1.02),kn=.50,knf=.07,knb=-.13,height=1.9);a=g.at;F=g.F
    sn=M('dceafa',0,'ffffff',.4);fu=M('a0c4f0',0,'eef7ff',.45);f2=M('5f97d8',0,'c4e6ff',.6);dk=M('142c5c',0,'6caaf0',.7);ic=M('74c4f4',.25,'f4feff',.9);i2=M('2b80b4',.3,'9ce8ff',.8);gl=M('1890e8',0,None,0,'30c8ff',2.4);au=M('20d8a0',0,None,0,'40ffc0',1.8);th=M('eaf6ff',.1,'ffffff',.4);go=M('c8d8ec',.8,'ffffff',.7)
    def f(p):
        d=smin(.10,ell(p,a['chest']+A(0,-.02,-.06),(.335,.385,.340)),ell(p,a['chest']+A(0,.27,.04),(.22,.19,.27)),ell(p,a['body']+A(0,.02,.04),(.225,.235,.310)),cap(p,a['chest'],a['body'],.275,.200),cap(p,a['chest']+A(0,.10,-.16),a['head']+A(0,-.02,.05),.215,.115))
        d=smin(.05,d,ell(p,a['head']+A(0,.02,-.01),(.118,.110,.130)));d=smin(.04,d,cap(p,a['head']+A(0,-.005,-.06),a['head']+A(0,-.035,-.225),.082,.062))
        for i,(u,l,_) in enumerate(g.legs):b=u[1]=='b';d=smin(.06,d,cap(p,a[u]+A(0,.05,.0),a[l],.170 if b else .185,.088 if b else .118),cap(p,a[l],F[i]+A(0,.05,0),.080 if b else .112,.064 if b else .098),ell(p,F[i]+A(0,.012,-.045),(.092,.058,.125) if b else (.125,.066,.150)))
        d=smin(.05,d,cap(p,a['t1'],a['t2'],.060,.045),cap(p,a['t2'],a['t2']+A(0,.12,.28),.045,.030));return d-.009*np.abs(np.sin(p[...,1]*30+p[...,2]*20+3*noise(p,9,1)))*sst(.45,.8,p[...,1])
    al=segs(g,.20,.25,.09,.15);g.seg['t2']=[(a['t2'],a['t2']+A(0,.12,.28),.04)]
    stripe=lambda P,N:np.where((P[:,2]<a['head'][2]-.215)&(np.abs(P[:,1]-a['head'][1])<.05),dk,np.where((P[:,1]<.30),dk,np.where((np.sin(P[:,2]*21+2.2*noise(P,5,4)+P[:,1]*5)>.62)&(P[:,1]>.55)&(P[:,1]<1.42),dk,np.where(noise(P,8,7)-1.0*N[:,1]>.9,f2,fu))))
    def shade(P): # night blue with paler rings; the face and the throat are snow
        q=P-a['head'];face_=sst(.36,.20,np.linalg.norm(q*A(1,1,.8),axis=1));s_=np.sin(P[:,2]*23+2.2*noise(P,5,4)+P[:,1]*5);ring_=sst(.55,.92,s_)*sst(.55,.8,P[:,1])
        d=.17+.12*sst(.4,1.2,P[:,1])+.55*ring_-.07*sst(.5,.2,P[:,1]);mask=sst(.05,.02,np.abs(q[:,1]-.028))*sst(.02,-.04,q[:,2])*sst(.03,.05,np.abs(P[:,0]))
        return np.clip(d*(1-face_)+.95*face_-.6*mask*face_,.08,1.)
    co=M('6f9cc8',0,'d8ecff',.5);g.sdf(f,(-.60,-.04,-1.26),(.60,1.84,1.40),.0190,lambda P,N:np.where(np.linalg.norm((P-a['head']-A(0,-.02,.0))*A(1,.9,.95),axis=1)<.29,fu,co),(.045,al),tint=shade)
    h=a['head'];g.sdf(lambda p:cap(p,h+A(0,-.085,-.05),h+A(0,-.110,-.215),.055,.036),h-A(.08,.18,.28),h+A(.08,.0,.05),.0115,f2,'jaw');g.sdf(lambda p:cap(p,h+A(0,-.060,-.05),h+A(0,-.080,-.205),.042,.030),h-A(.08,.14,.28),h+A(.08,.0,.05),.0110,dk,'jaw',0)
    for sg in(1,-1):
        ball(g,h+A(sg*.066,.040,-.108),(.044,.028,.030),dk,'head',.008,rot((0,0,1),sg*.60));ball(g,h+A(sg*.066,.038,-.126),(.034,.016,.020),gl,'head',.0065,rot((0,0,1),sg*.60));g.tube([h+A(sg*.012,.036,-.160),h+A(sg*.060,.082,-.135),h+A(sg*.122,.140,-.040)],[.012,.027,.007],i2,'head',6,.7)
        # fangs like swords
        q=g.horn(h+A(sg*.043,-.030,-.225),(sg*.10,-1,-.30),(0,-.1,.75),.46,.030,th,'head',14,8,flat=.6);g.tube([q[0]+A(0,.012,0),q[1]],[.040,.036],go,'head',8)
        for i in range(3):g.horn(h+A(sg*(.03-.008*i),-.080,-.16-.028*i),(0,1,-.1),(0,0,.3),.045,.011,th,'jaw',5,4)
        g.horn(h+A(sg*.090,.085,.045),A(sg*1,.55,.35),(0,.2,.3),.20,.042,fu,'head',8,6,flat=.45)
        for i in range(4):g.horn(h+A(sg*.095,-.02-.025*i,.02),A(sg*.8,-.45-.15*i,.7),(0,-.3,.4),.20-.02*i,.026,[f2,fu][i%2],'head',7,5,flat=.5)
        # the antlers: a trunk of deep ice, tines that shine at the tip
        t=np.linspace(0,1,18);T=h+A(sg*.050,.100,.015)+np.stack([sg*(.62*t**.85-.10*np.sin(t*3.1)),.84*t**1.05+.05*np.sin(t*6),.30*np.sin(t*2.7)-.10*t],-1);g.tube(T,.036*(1-t)**.7+.006,i2,'head',7,.75,g=np.where(np.arange(18)%2,.5,0)[:,None])
        for j,L,d in((3,.24,(sg*.05,.75,-1.)),(5,.27,(-sg*.35,1,-.35)),(7,.33,(sg*.9,.7,-.35)),(9,.34,(-sg*.25,1,.10)),(11,.32,(sg*1,.75,.10)),(13,.28,(-sg*.1,1,.2)),(15,.23,(sg*.9,.8,.2))):
            g.shard(T[j]-nz(A(*d))*.02,.027,L,d,ic,'head',5,seed=j,g=.35);g.shard(T[j]+nz(A(*d))*L*.62,.0150,L*.44,d,au if j%4==1 else gl,'head',4,seed=j+3)
        g.shard(T[-1]-A(0,.05,0),.026,.24,(sg*.35,1,.1),gl,'head',5,seed=2)
    ball(g,h+A(0,.012,-.285),(.034,.024,.024),dk,'head',.008)
    # a crown stone between them
    g.shard(h+A(0,.095,-.055),.036,.20,(0,1,-.25),au,'head',6,seed=9);g.shard(h+A(.045,.095,-.035),.022,.12,(.35,1,-.2),ic,'head',5,seed=4);g.shard(h+A(-.045,.095,-.035),.022,.12,(-.35,1,-.2),ic,'head',5,seed=5)
    r=np.random.default_rng(4);Wm=soft(g,.06,['chest','neck','head'])
    for i in range(170): # the mane: long locks that end in ice
        an=r.uniform(-2.75,2.75);u=r.uniform(0,1);c=h*(1-u)+(a['chest']+A(0,.02,-.05))*u;c=c+A(0,0,.05);R=lerp(.115,.235,u);d=A(np.sin(an),np.cos(an),0);p=c+d*R*A(1,1.05,1);L=r.uniform(.24,.40)*(1.15 if abs(an)>1.7 else .95)
        q=g.horn(p,d*.75+A(0,-.15,.85),(d[0]*.1,-.9,.25),L,.044,[fu,sn,f2,sn][i%4],Wm,7,5,flat=.45)
        if i%4==0:g.shard(q[-3],.014,.10,q[-1]-q[-3],[ic,gl][i%8==0],Wm,4,seed=i)
    Wl=soft(g,.06,al);rr=np.random.default_rng(12)
    for i in range(330): # a heavy coat, long at the shoulders and the forelegs
        for _ in range(9):
            q=A(rr.uniform(-.5,.5),rr.uniform(.35,1.75),rr.uniform(-.80,.80))
            for _ in range(4):e=.01;gr=nz(A(*[(f((q+d)[None])[0]-f((q-d)[None])[0]) for d in np.eye(3)*e]));q=q-gr*f(q[None])[0]*.9
            if np.linalg.norm(q-h)>.27 and q[1]>.30:break
        L=rr.uniform(.13,.24)*(1.35 if q[2]<.0 else .85);d=nz(gr*.40+A(0,-1,.30)+rr.normal(size=3)*.12);sd=nz(np.cross(d,gr))*rr.uniform(.030,.048);mid=q+d*L*.55+gr*.022;end=q+nz(d+A(0,-.35,0))*L
        g.grid(np.stack([np.stack([q-sd*.9-gr*.01,q-gr*.004,q+sd*.9-gr*.01]),np.stack([mid-sd,mid+gr*.012,mid+sd]),np.stack([end-sd*.04,end+gr*.003,end+sd*.04])]),[co,fu,co,f2][i%4],Wl,closed=False,g=.15,tint=float(shade(q[None])[0])*rr.uniform(.9,1.5)+.05,inside=q-gr)
    W=soft(g,.06,['body','chest','t1'])
    for i in range(15): # a glacier over the shoulders
        u=i/14;sg=(-1)**i;x=rr.uniform(.02,.20);z=lerp(-.42,.30,u);k=np.exp(-((u-.40)/.33)**2);g.shard(A(sg*x,1.46-.55*x*x-.10*abs(u-.4),z),.052+.030*k,.34+.62*k*rr.uniform(.75,1.1),A(sg*x*2.6,1,.34+.35*u),[ic,i2,ic,gl][i%4],W,6,seed=i+20,g=.35)
    for i in range(9):
        u=.45+.55*i/8;sg=(-1)**i;z=lerp(-.20,.74,u);g.shard(A(sg*.045,1.34-.17*u,z),.036,(r.uniform(.24,.38))*(1.1-.35*abs(u-.25)),A(sg*.40,1,.55),[ic,i2,gl][i%3],W,5,seed=i,g=.3)
    for i in range(11): # the end of the tail
        an=i*2.4;t=i/10;p=a['t2']+A(0,.06,.16)+A(0,.06,.13)*t;g.shard(p,.026,.26-.10*t,A(np.sin(an)*.9*(1-t*.6),np.cos(an)*.9*(1-t*.6)+.3,1),[ic,gl,i2][i%3],'t2',5,seed=i,g=.3)
    for k,(u,l,_) in enumerate(g.legs):
        sg=1 if u[2]=='r' else -1;b=u[1]=='b'
        for j in range(4 if not b else 3):g.shard(a[u]+A(sg*(.085 if b else .150),.12-.075*j,.02+.03*j),.046-.005*j,.30-.045*j,A(sg*(.45+.3*j),1-.22*j,.45),[i2,ic][j%2],{u:.7,('chest' if not b else 'body'):.3},5,seed=j+k*5,g=.3)
        for j in range(3):g.shard(a[l]+A(sg*(.02 if b else .06),-.02-.09*j,.075),.020,.15-.02*j,A(sg*.25,.45,1),ic,l,4,seed=j,g=.3)
        for j in(-1,0,1):g.horn(F[k]+A(j*.038,-.005,-.135),(j*.15,-.12,-1),(0,-.6,0),.115,.018,ic,l,6,5)
    for i in range(9): # light that runs along his sides
        for sg in(1,-1):
            z=-.10+.085*i;x=np.interp(z,(-.3,.0,.3,.7),(.345,.325,.255,.200));p=A(sg*x,1.02+.05*np.sin(i*1.9),z);g.shard(p-A(0,.05,0),.017,.13,(sg*.05,1,.5),gl if i%2 else au,'body' if z>.1 else 'chest',4,seed=i)
    g.save('b_ice',B_,2.15)
def coat(g,f,n,lo,hi,skip,mats,w,L,wd,shade=lambda q:1.,seed=1,fall=(0,-1,.12)):
    """locks of fur on the skin of f, combed down"""
    z=np.random.default_rng(seed);E=np.eye(3)*.01;gr=lambda q:nz(A(*[(f((q+d)[None])[0]-f((q-d)[None])[0]) for d in E]))
    for i in range(n):
        for _ in range(14):
            q=A(*[z.uniform(a,b) for a,b in zip(lo,hi)])
            if abs(f(q[None])[0])>.22:continue
            for _ in range(5):v=gr(q);q=q-v*f(q[None])[0]*.9
            if abs(f(q[None])[0])<.01 and not skip(q):break
        else:continue
        v=gr(q);l=(L(q) if callable(L) else L)*z.uniform(.7,1.25);d=nz(v*.38+A(*fall)+z.normal(size=3)*.10);sd=nz(np.cross(d,v))*wd*z.uniform(.75,1.25);m=q+d*l*.55+v*l*.10;e=q+nz(d+A(0,-.4,0))*l
        t=np.clip(np.array([.72,.72,.72,.95,.95,.95,1.35,1.35,1.35])*shade(q)*z.uniform(.85,1.15),0,1)
        g.grid(np.stack([np.stack([q-sd*.9-v*.012,q-v*.004,q+sd*.9-v*.012]),np.stack([m-sd,m+v*.016,m+sd]),np.stack([e-sd*.05,e+v*.004,e+sd*.05])]),mats[i%len(mats)],w,closed=False,g=.12,tint=t,inside=q-v)
def b_glacier():
    """the giant under the mountain: a ram's horns of old ice, a frozen waterfall for a cloak, fists that were boulders of the glacier"""
    g=person();J=g.J;c=J['che'];pe=J['pel'];h=J['hc']+A(0,-.045,-.135);r=np.random.default_rng(9)
    fu=M('6484a0',0,'d4e6f6',.35);f2=M('43607c',0,'a8c4dc',.4);sk=M('27324a',0,'6c86b4',.7);sn=M('e6f0fa',0,'ffffff',.3);ic=M('6cc4e8',.25,'f4feff',.9);i2=M('2a84b4',.3,'a0ecff',.8);i3=M('15506f',.3,'64b8dc',.8);gl=M('10a0e0',0,None,0,'30e0ff',2.6);ho=M('1c2436',.2,'5c7ca8',.6);te=M('f0f4ee',0,'ffffff',.3)
    def f(p):
        d=smin(.09,cap(p,pe+A(0,-.02,.0),pe+A(0,.12,0),.185,.200),ell(p,c+A(0,.13,.0),(.265,.255,.215)),ell(p,c+A(0,.31,.075),(.275,.170,.190)),cap(p,J['shl']+A(-.03,.02,.02),J['shr']+A(.03,.02,.02),.135),cap(p,c+A(0,.30,.0),h+A(0,.0,.05),.150,.105))
        for s in'rl':
            sg=1 if s=='r' else -1
            d=smin(.06,d,ell(p,J['sh'+s]+A(sg*.055,.0,.01),(.150,.165,.155)),cap(p,J['sh'+s]+A(sg*.03,0,0),J['el'+s],.128,.098),cap(p,J['el'+s],J['wr'+s],.118,.140),cap(p,J['hp'+s]+A(sg*.035,0,0),J['kn'+s]+A(sg*.03,0,0),.150,.105),cap(p,J['kn'+s]+A(sg*.03,0,0),J['an'+s]+A(sg*.02,.02,0),.108,.088))
        return d-.010*np.abs(np.sin(p[...,1]*24+3*noise(p,7,1)))
    W=soft(g,.05,ALL);shade=lambda P:np.clip(.55+.42*sst(.3,1.5,P[...,1]),.3,1.)
    g.sdf(f,(-.86,-.02,-.50),(.86,1.72,.42),.0215,f2,(.05,ALL),tint=lambda P:shade(P)*.8)
    # the head hangs low before the shoulders: a long dark face, a white beard
    def fh(p):
        d=smin(.04,ell(p,h+A(0,.02,.015),(.112,.112,.125)),cap(p,h+A(0,-.010,-.070),h+A(0,-.105,-.185),.078,.056),cap(p,h+A(0,.055,-.085),h+A(0,-.045,-.180),.034,.030))
        for sg in(1,-1):d=smin(.022,d,cap(p,h+A(sg*.020,.055,-.112),h+A(sg*.098,.070,-.055),.026,.022));d=cut(d,ell(p,h+A(sg*.058,.022,-.100),(.030,.020,.026)),.008);d=cut(d,ell(p,h+A(sg*.026,-.092,-.236),(.012,.010,.018)),.005)
        return cut(d,box(p,h+A(0,-.142,-.205),(.045,.006,.06),.003),.006)
    g.sdf(fh,h-A(.17,.22,.30),h+A(.17,.18,.17),.0098,sk,'head',1.2,tint=lambda P:np.clip(1.-.3*noise(P,16,3),.6,1.))
    for sg in(1,-1):
        ball(g,h+A(sg*.060,.020,-.112),(.030,.0155,.016),gl,'head',.0058,rot((0,0,1),sg*.42));g.tube([h+A(sg*.012,.056,-.140),h+A(sg*.055,.078,-.126),h+A(sg*.118,.116,-.058)],[.012,.021,.008],f2,'head',6,.7)
        g.horn(h+A(sg*.036,-.128,-.175),(sg*.45,1,-.35),(-sg*.2,.4,.2),.085,.014,te,'head',7,6)
        g.horn(h+A(sg*.100,.030,.040),(sg*1,-.30,.35),(0,-.5,.2),.17,.036,f2,'head',8,6,flat=.4) # an ear under the horn
        n=40;t=np.linspace(0,1,n);a_=-.15+t*5.5;R=.235*(1-.45*t);Q=h+np.stack([sg*(.075+.42*t**.80),.030+np.cos(a_)*R-.05*t,.070+np.sin(a_)*R],-1);w_=sst(-.02,.17,t)[:,None];Q=(h+A(sg*.045,.045,-.015))*(1-w_)+Q*w_;k=np.arange(n)%4
        g.tube(Q,(.070*(1-t)**.60+.006)*(1+.20*(k<2)),lambda P,N,q=Q:np.where(np.argmin(np.linalg.norm(P[:,None]-q[None],axis=2),1)>27,ic,np.where(np.argmin(np.linalg.norm(P[:,None]-q[None],axis=2),1)%4<2,i2,i3)),'head',9,g=np.where(k<2,.7,0)[:,None])
        g.shard(Q[-1]-nz(Q[-1]-Q[-3])*.02,.012,.13,nz(Q[-1]-Q[-3]),gl,'head',5,seed=3)
        for j in(5,9,13,17,21):g.shard(Q[j]-A(0,.04,0),.013,.10+.03*(j%3),(sg*.1,-1,0),ic,'head',4,seed=j)
    for i in range(46): # beard and forelock
        up=i>=30;u=((i-30)/15 if up else i/29)*2-1
        if up:p=h+A(u*.085,.118-.03*abs(u),.010);d=A(u*1.1,.25,-.45);L_=.10+.04*r.uniform()
        else:p=h+A(u*.075,-.135-.02*(1-u*u),-.150+.10*u*u);d=A(u*.25,-1,-.08);L_=.20+.20*(1-u*u)+.05*r.uniform()
        q=[p]
        for k_ in range(7):q.append(q[-1]+nz(d+A(0,-.16*k_,.05*k_))*L_/7)
        g.tube(q,.021*np.sin(np.linspace(.6,3.05,8))**.8,[sn,fu,sn][i%3],lambda P:(lambda v:v[:,None]*g.W('chest',P)+(1-v)[:,None]*g.W('head',P))(sst(h[1]-.18,h[1]-.38,P[:,1])*.6),4,.5)
    # the coat: longest on the arms and round the hips
    hands=[J['wrr'],J['wrl']]
    skip=lambda q:np.linalg.norm(q-h)<.17 or q[1]<.13 or min(np.linalg.norm(q-w) for w in hands)<.09
    coat(g,f,1050,(-.85,.10,-.45),(.85,1.70,.40),skip,[fu,f2,fu,f2,f2,fu,sn],W,lambda q:.16+.07*(q[1]<1.12)+.06*(abs(q[0])>.30),.029,shade,5)
    for i in range(34): # a skirt of long locks
        a_=2*np.pi*i/34;d=A(np.sin(a_),0,-np.cos(a_));p=pe+A(np.sin(a_)*.195,.03,-np.cos(a_)*.190);L_=.34+.14*r.uniform();q=[p]
        for k_ in range(7):q.append(q[-1]+nz(d*.45*(1-k_/7)+A(0,-1,0))*L_/7)
        s_='r' if d[0]>0 else 'l';g.tube(q,.046*np.sin(np.linspace(.55,3.05,8))**.8,[fu,f2,f2,fu][i%4],lambda P,s_=s_:(lambda v:(1-v)[:,None]*g.W('pelvis',P)+v[:,None]*g.W('th_'+s_,P))(sst(.98,.62,P[:,1])*.8),5,.45)
    # slabs of glacier on the shoulders, snow on top, icicles under the rim
    for s,sg in(('r',1),('l',-1)):
        Wp={'ua_'+s:.45,'chest':.55};b0=J['sh'+s]+A(sg*.055,.110,.015)
        for j in range(4):
            n=8;an=np.arange(n)*2*np.pi/n+r.uniform(0,1);R=(.215-.034*j)*r.uniform(.86,1.14,n);T=rot((0,0,1),-sg*(.42-.10*j))@rot((1,0,0),r.uniform(-.12,.12));y=.050*j;o=b0+A(-sg*.018*j,y,.004*j)
            P=np.concatenate([np.stack([np.cos(an)*R*k_,0*an+z_,np.sin(an)*R*k_],-1) for k_,z_ in((.80,-.030),(1.,.0),(.94,.026))]);g.hull(o+P@T.T,[i3,i2,ic,i2][j],Wp,.35)
            if j in(1,3):P=np.concatenate([np.stack([np.cos(an)*R*k_,0*an+z_,np.sin(an)*R*k_],-1) for k_,z_ in((.90,.020),(.80,.045),(.45,.058))]);g.hull(o+P@T.T,sn,Wp,.1)
            if j<2:
                for i in range(9):a_=an[i%n]+.4*(i//n)+.2;q=o+T@A(np.cos(a_)*R[i%n]*.88,-.012,np.sin(a_)*R[i%n]*.88);g.shard(q,.0155,r.uniform(.10,.25),(sg*.06,-1,0),[ic,gl,i2][i%3 if i%5 else 0],Wp,4,seed=i+j*9)
        for i in range(3):g.shard(b0+A(sg*(-.02+.075*i),.15-.05*i,.03),.040-.006*i,.24-.05*i,(sg*(.35+.4*i),1,.25),[i2,ic,i2][i],Wp,6,seed=i+3,g=.3)
        # fists: boulders of ice frozen round the hands
        hd=J['hd'+s];wr=J['wr'+s];el=J['el'+s];ax=nz(hd-wr);F=face(ax)
        v=nz(r.normal(size=(20,3)))*A(.190,.205,.190)*r.uniform(.88,1.08,(20,1));g.hull(hd+ax*.035+v@F.T,i2,'hd_'+s,.35);v=nz(r.normal(size=(16,3)))*A(.120,.105,.120);g.hull(wr-ax*.015+v@F.T,i3,'hd_'+s,.35)
        for i in range(9):a_=i*2*np.pi/9;d=nz(F@A(np.cos(a_),.35+.5*(i%2),np.sin(a_)));g.shard(hd+ax*.035+d*.130,.056,.175+.06*(i%3),d,[ic,i2,ic,i3][i%4],'hd_'+s,5,seed=i+20,g=.35)
        for i in range(4):e=F@A(np.cos(i*1.57+.6),0,np.sin(i*1.57+.6));g.tube([hd+ax*.17+e*.05,hd+ax*.10+e*.150,hd-ax*.03+e*.168],[.004,.011,.004],gl,'hd_'+s,5)
        for i in range(7):a_=i*.9;e=F@A(np.cos(a_),0,np.sin(a_));p=el+(wr-el)*(.55+.055*i);g.shard(p+e*.085,.026,.17,nz(e-ax*.9),[ic,i2][i%2],'fa_'+s,5,seed=i+5,g=.3)
        # hooves
        an_=J['an'+s]+A(sg*.02,0,0)
        for q in(1,-1):g.hull(an_+A(q*.052,-.045,-.055)+np.array([[x*.046,y,z] for x in(-1,1) for y,z in((-.045,.085),(-.045,-.115),(.030,.070),(.035,-.050))]),ho,'ft_'+s,.5)
        for i in range(12):a_=i*.5236;d=A(np.sin(a_),0,-np.cos(a_));p=an_+d*A(.085,1,.085)+A(0,.095,0);g.tube([p,p+d*.035-A(0,.06,0),p+d*.045-A(0,.130+.02*(i%2),0)],[.020,.030,.002],[fu,sn,f2][i%3],{'sn_'+s:.6,'ft_'+s:.4},4,.5)
    # the frozen waterfall that hangs from his back
    Wc=lambda P:(lambda v:(1-v)[:,None]*g.W('chest',P)+v[:,None]*g.W('pelvis',P))(sst(1.25,.75,P[:,1]))
    for row in range(3):
        n=(13,11,8)[row]
        for i in range(n):
            u=i/(n-1)*2-1;a_=np.pi+u*(1.15-.10*row);d=A(np.sin(a_),0,-np.cos(a_));y=c[1]+.43-.10*row-.10*u*u;L_=(.62,.80,.95)[row]*(1-.30*u*u)*r.uniform(.78,1.1);p=A(d[0]*.27,y,.045+d[2]*(.215+.035*row));t=np.linspace(0,1,8);Q=p+d*(.10*np.sin(t*2.2)+.05*t)[:,None]+A(0,-1,0)*(L_*t)[:,None]
            g.tube(Q,(.058-.006*row)*(1-t)**.75*(1+.14*(np.arange(8)%2))+.003,[i2,ic,i3,ic][(i+row)%4],Wc,6,.75,g=np.where(np.arange(8)%2,.6,0)[:,None])
    for i in range(9):u=i/8*2-1;a_=np.pi+u*1.1;d=A(np.sin(a_),0,-np.cos(a_));v=nz(r.normal(size=(12,3)))*A(.085,.05,.07);p=A(d[0]*.25,c[1]+.455-.09*u*u,.045+d[2]*.20);g.hull(p+v,i2,'chest',.35);g.hull(p+A(0,.035,0)+v*A(.9,.7,.9),sn,'chest',.1)
    # light that beats behind the ribs, seen through cracks in the hide
    al=soft(g,.05,ALL)
    for i,(p,d) in enumerate(((c+A(.05,.20,-.26),(.6,-1,0)),(c+A(-.06,.18,-.26),(-.6,-1,0)),(c+A(.0,.06,-.26),(.3,-1,0)),(c+A(.12,.10,-.24),(1,-.3,0)),(c+A(-.13,.08,-.24),(-1,-.4,0)))):vein(g,f,p,d,9,.030,.0105,gl,al,i)
    g.save('b_ice',(22000,10000,4200,1700),3.25)
# ================================================================ the city that fell
SANDS=lambda P,s=9,k=3:.80+.20*noise(P,s,k)
def catstone():
    """one of the stone cats that sat along the way: somebody has woken it"""
    g=quad((0,.86,-.24),(0,.83,.34),(.115,.105,-.34,.44,.76,.74),(0,1.02,-.44),(0,1.24,-.60),(0,1.18,-.65),(0,.90,.54),(0,1.16,.72),kn=.50,knf=.05,knb=-.10,ff=-.03,fb=.03,height=1.4);a=g.at;F=g.F
    st=M('4a4668',.25,'b8b0e0',.8);s2=M('2c2842',.25,'8c84b8',.8);go=M('e0a030',.95,'fff0a8',.9);am=M('f08010',0,None,0,'ffa020',2.4);bl=M('2090b0',.3,'90f0ff',.7);dk=M('14101c',0,'4c4468',.4)
    def f(p):
        d=smin(.08,ell(p,a['chest']+A(0,.0,-.05),(.155,.210,.200)),ell(p,a['body']+A(0,.0,.02),(.130,.150,.230)),cap(p,a['chest'],a['body'],.145,.120),cap(p,a['chest']+A(0,.08,-.12),a['head']+A(0,-.05,.03),.115,.070))
        d=smin(.035,d,ell(p,a['head']+A(0,.0,.0),(.098,.092,.105)));d=smin(.025,d,ell(p,a['head']+A(0,-.030,-.085),(.050,.038,.060)))
        for i,(u,l,_) in enumerate(g.legs):b=u[1]=='b';d=smin(.05,d,cap(p,a[u]+A(0,.04,0),a[l],.095 if b else .070,.044),cap(p,a[l],F[i]+A(0,.04,0),.042,.036),ell(p,F[i]+A(0,.008,-.040),(.048,.036,.078)))
        return smin(.03,d,cap(p,a['t1'],a['t2'],.040,.034))
    al=segs(g,.14,.17,.07,.09);g.seg['t2']=[(a['t2'],a['t2']+A(0,.22,-.02),.035)]
    g.sdf(f,(-.32,-.03,-.92),(.32,1.42,.82),.0135,st,(.03,al),worn=.8,tint=lambda P:np.clip(.62+.4*noise(P,6,2),.42,1.))
    h=a['head'];g.sdf(lambda p:cap(p,h+A(0,-.062,-.02),h+A(0,-.076,-.115),.032,.022),h-A(.06,.12,.16),h+A(.06,.0,.04),.0095,s2,'jaw')
    t=np.linspace(0,1,14);T=a['t2']+np.stack([.03*np.sin(t*5),.42*t,.10*np.sin(t*4.2)-.02*t],-1);g.tube(T,.036*(1-.35*t),st,'t2',9);
    for j in(3,7,11):g.tube([T[j]-nz(T[j+1]-T[j])*.022,T[j]+nz(T[j+1]-T[j])*.022],[.044,.044],go,'t2',10)
    ball(g,T[-1],(.034,.040,.034),go,'t2',.011)
    for sg in(1,-1):
        e=h+A(sg*.046,.016,-.082);ball(g,e,(.030,.024,.018),dk,'head',.007,rot((0,0,1),sg*.4));ball(g,e+A(0,0,-.012),(.024,.017,.014),am,'head',.0055,rot((0,0,1),sg*.4))
        g.tube([h+A(sg*.012,.028,-.100),h+A(sg*.046,.052,-.092),h+A(sg*.090,.050,-.045),h+A(sg*.118,.030,-.005)],[.005,.010,.009,.003],go,'head',6,.7)
        if sg>0:ear=[(-.012,0,.0),(.074,-.012,.0),(.040,.180,.020),(.030,.02,.050),(.030,.02,-.022)]
        else:ear=[(-.012,0,0),(.074,-.012,.0),(.012,.100,.014),(.060,.062,.014),(.030,.02,.050),(.030,.02,-.022)] # chipped
        E_=h+np.array([[sg*(.030+x),.062+y,.012+z] for x,y,z in ear]);g.hull(E_,st,'head',.3)
        if sg>0:g.tube([h+A(.070,.135,.022),h+A(.088,.125,.018),h+A(.094,.108,.012)],.006,go,'head',5);g.hull(h+np.array([[.030+x,.066+y,-.012+z] for x,y,z in((.014,.01,-.016),(.044,.01,-.016),(.030,.14,.006),(.030,.02,.01))]),go,'head',.3)
        for i in range(2):g.horn(h+A(sg*(.018-.006*i),-.052,-.120),(0,-1,-.1),(0,0,.4),.040,.0085,go,'head',5,5)
        for i,(p,b) in enumerate(((a['chest']+A(sg*.150,.05,-.10),'chest'),(a['body']+A(sg*.125,.05,.05),'body'))): # wings of gold laid into the stone
            for j in range(5):d=A(sg*.10,.55-.32*j,1);q=p+A(0,.05-.030*j,-.05);n=nz(np.cross(d,[1,0,0]));L=.21-.022*j;g.hull(np.array([q+n*.012,q-n*.012,q+nz(d)*L*.7+n*.018,q+nz(d)*L*.7-n*.018,q+nz(d)*L,q+nz(d)*L*.5+A(sg*.016,0,0)]),go if j%2==0 else bl,b,.3)
    al2=soft(g,.03,al)
    for i,(p,d) in enumerate((((.16,.95,-.30),(0,-1,.3)),((-.16,.80,-.20),(0,.5,1)),((.13,.90,.25),(0,-.6,1)),((-.13,.92,.40),(0,-1,-.2)),((.0,1.05,.10),(1,0,.5)),((.10,.62,-.36),(0,-1,0)),((-.10,.55,.44),(0,-1,.2)),((.10,.60,.42),(.3,-1,0)),((-.12,.60,-.34),(0,-1,0)),((.05,1.10,-.52),(1,.6,0)),((-.04,1.28,-.62),(-.4,-1,.4)))):vein(g,f,p,d,9,.036,.0085,am,al2,i)
    # the collar: rows of gold and blue, a sun at the breast
    n0=a['neck']+A(0,.00,.010);ax=nz(a['head']-a['chest']+A(0,.10,0));Fc=face(ax);tt=np.arange(28)*2*np.pi/28
    for k,(y0,r0,r1,m) in enumerate(((.045,.092,.118,go),(.020,.114,.142,bl),(-.010,.138,.166,go))):
        O=lambda y,r_:n0+ax*y+(np.cos(tt)[:,None]*Fc[:,0]+np.sin(tt)[:,None]*Fc[:,2])*r_;g.grid(np.stack([O(y0+.010,r0),O(y0-.006,r1),O(y0-.030,r1),O(y0-.020,r0)]),m,{'neck':.6,'chest':.4},g=.4)
    c=a['chest']+A(0,.02,-.265);g.tube([c+A(0,0,.02),c+A(0,0,.014),c+A(0,0,-.010),c+A(0,0,-.016)],[.005,.060,.060,.004],go,'chest',18);ball(g,c+A(0,0,-.016),(.032,.032,.014),am,'chest',.009)
    for i,(u,l,_) in enumerate(g.legs):
        for y,r_ in((.17,.050),(.145,.050)):g.tube([A(F[i][0],y-.010,F[i][2]+.004),A(F[i][0],y+.010,F[i][2]+.004)],[r_,r_],go,l,12)
        for j in(-1,0,1):g.horn(F[i]+A(j*.026,-.008,-.095),(j*.1,-.12,-1),(0,-.5,0),.055,.010,go,l,5,5)
    r=np.random.default_rng(3)
    for i in range(9): # pieces that broke off still keep their place in the air
        sg=(-1)**i;p=A(sg*r.uniform(.14,.24),r.uniform(1.02,1.24),r.uniform(-.25,.50));v=nz(r.normal(size=(9,3)))*r.uniform(.020,.046);g.hull(p+v,[st,s2][i%2],'chest' if p[2]<.1 else 'body',.2)
    g.save('catstone',F_,1.32)
def b_fallen():
    """the king whose head lies in the sand: his stone has come together again, though not all of it, and light holds what is missing"""
    g=person();J=g.J;c=J['che'];h=J['hc']+A(0,.07,-.02);pe=J['pel'];r=np.random.default_rng(3)
    st=M('c89456',0,'f4cc90',.8);s2=M('9c6838',0,'d8a464',.8);s3=M('6c4430',0,'b07c50',.7);go=M('e0a030',.95,'fff0a8',.9);bl=M('2c78a8',.2,'90d8ff',.8);am=M('e04808',0,None,0,'ff5c08',1.9);hot=M('f08010',0,None,0,'ff9818',2.6);dk=M('3c2818',0,'8c6848',.4)
    g.sdf(lambda p:body(J,p,.98,.92,.88,1.0,k=.06,shw=1.12),(-.70,-.02,-.45),(.70,1.62,.25),.0185,lambda P,N:np.where(noise(P,16,3)>.8,hot,am),(.03,ALL),0)
    def block(p,hs,w,R=None,m=None,seed=0,ch=.16,g_=.25):
        """a cut stone with knocked-off corners"""
        z=np.random.default_rng(seed);hs=A(*hs);v=[]
        for x in(-1,1):
            for y in(-1,1):
                for q in(-1,1):
                    k=ch*(1+2.0*(z.uniform()<.22));e=A(x,y,q)*hs
                    for ax in range(3):d=e.copy();d[ax]*=1-k*hs.min()/hs[ax]*2;v.append(d)
        v=np.array(v);v=v@R.T if R is not None else v;g.hull(A(*p)+v,m if m is not None else [st,st,s2][seed%3],w,g_)
    # the trunk: two halves of the breast, broken across; a belt of gold
    for sg in(1,-1):block(c+A(sg*.098,.215,-.055),(.096,.098,.110),'chest',rot((0,0,1),-sg*.10),st,seed=3+sg,ch=.20);block(c+A(sg*.095,.205,.085),(.098,.120,.070),'chest',rot((0,0,1),-sg*.08),s2,seed=6+sg)
    for i,(y,w_,d_) in enumerate(((.075,.125,.100),(-.005,.110,.092))):
        for sg in(1,-1):block(c+A(sg*w_*.52,y,-.010),(w_*.50,.034,d_),'chest',rot((0,1,0),sg*.12),[st,s2][(i+(sg>0))%2],seed=10+i*2+(sg>0),ch=.2)
    block(c+A(0,.335,.02),(.125,.040,.085),'chest',None,s2,14)
    block(pe+A(0,.045,-.005),(.150,.038,.122),'pelvis',None,go,2,.12,.5);block(pe+A(0,-.050,.0),(.140,.052,.112),'pelvis',None,st,4)
    for i in range(7): # the apron, stripes of gold and blue
        x=(i-3)*.034;u=abs(i-3);block(pe+A(x,-.21+.012*u,-.125-.004*(3-u)),(.0155,.200-.020*u,.012),{'pelvis':.75,'th_r':.125,'th_l':.125},rot((1,0,0),-.10),[go,bl][i%2],i,.1,.4)
    # the breast collar and the sun that still burns under it
    for k,(R_,m) in enumerate(((.120,go),(.158,bl),(.196,go))):
        for i in range(9):an=(i-4)*.30;block(c+A(np.sin(an)*R_*1.12,.365-np.cos(an)*R_*.95,-.130-.022*np.cos(an)-.004*k),(.021+.004*k,.016,.012),'chest',rot((0,0,1),an),m,i+k,.12,.5)
    p=c+A(0,.150,-.172);g.tube([p+A(0,0,.02),p+A(0,0,.012),p+A(0,0,-.010),p+A(0,0,-.018)],[.004,.056,.056,.004],go,'chest',20);ball(g,p+A(0,0,-.018),(.034,.034,.016),hot,'chest',.009)
    for s,sg in(('r',1),('l',-1)):
        L=lambda a_,b,k:J[a_+s]+(J[b+s]-J[a_+s])*k
        big=1.32 if s=='l' else 1.0 # one arm was made anew from what lay about
        W={'ua_'+s:.7,'chest':.3};D=lambda a_,b:face(nz(J[b+s]-J[a_+s]))
        k_=1.1 if s=='l' else 1.;Rs=rot((0,0,1),-sg*.42);[g.hull(J['sh'+s]+A(sg*.045,.035,0)+(np.array([[np.sin(a_)*x*k_,y*k_,np.cos(a_)*x*k_*1.05] for x,y in q_ for a_ in np.arange(10)*.6283])@Rs.T),m_,W,g_) for q_,m_,g_ in((((.095,-.075),(.120,-.02),(.112,.045),(.070,.088)),st if s=='r' else s2,.2),(((.126,.004),(.130,.014),(.126,.026)),go,.5),(((.074,.080),(.050,.108),(.002,.122)),go,.4))]
        block(L('sh','el',.58),A(.062,.082,.066)*big,'ua_'+s,D('sh','el'),s2 if s=='r' else s3,23,.2)
        block(L('el','wr',.30),A(.070,.078,.074)*big,'fa_'+s,D('el','wr'),st,25,.2);block(L('el','wr',.78),A(.074,.036,.078)*big,'fa_'+s,D('el','wr'),go if s=='r' else s2,2,.12,.4)
        block(J['hd'+s]+A(0,.0,-.01),A(.056,.060,.066)*(big**1.35),'hd_'+s,D('el','wr'),st if s=='r' else s3,28,.22)
        for i in range(4):
            q=J['wr'+s]+nz(J['hd'+s]-J['wr'+s])*(.13*big);e=nz(g.B['hd_'+s][:3,1]);pl=nz(np.cross(e,J['hd'+s]-J['wr'+s]))*sg*-1;b0=q+e*(i-1.5)*.030*big
            for j in range(2):block(b0+nz(J['hd'+s]-J['wr'+s])*(.010+.034*j)*big+pl*.016*j,A(.0125,.021,.0145)*big,'hd_'+s,D('el','wr'),[st,s2][(i+j)%2],i+j,.2)
        block(L('hp','kn',.42),(.082,.128,.088),'th_'+s,D('hp','kn'),st if s=='r' else s2,31,.18);block(L('hp','kn',.96)+A(0,0,-.022),(.066,.048,.074),'sn_'+s,None,go if s=='r' else s2,2,.16,.4)
        block(L('kn','an',.46),(.070,.108,.076),'sn_'+s,D('kn','an'),s2 if s=='r' else st,34,.2);block(L('kn','an',.86),(.074,.026,.080),'sn_'+s,None,go,2,.12,.5);block(J['an'+s]+A(0,-.045,-.055),(.070,.038,.135),'ft_'+s,None,st,36,.2)
        for i in range(4):block(J['an'+s]+A((i-1.5)*.034,-.055,-.200),(.0145,.022,.030),'ft_'+s,None,[s2,st][i%2],i,.2)
    # the head: half of the face is gone and burns
    edge=lambda p:(p[...,0]-h[0])*-1.0-.018+.30*(p[...,1]-h[1]-.05)+.020*np.sin((p[...,1]-h[1])*58)+.012*np.sin((p[...,2]-h[2])*47)
    def fc(p):
        d=smin(.020,ell(p,h,(.098,.135,.108)),cap(p,h+A(0,-.090,-.050),h+A(0,-.122,-.062),.050,.036),cap(p,h+A(0,.030,-.104),h+A(0,-.030,-.130),.011,.019))
        for sg in(1,-1):d=smin(.012,d,cap(p,h+A(sg*.014,.040,-.106),h+A(sg*.072,.046,-.082),.013,.010));d=cut(d,ell(p,h+A(sg*.040,.012,-.104),(.027,.014,.022)),.007)
        d=smin(.010,d,cap(p,h+A(-.026,-.070,-.098),h+A(.026,-.070,-.098),.011,.011));d=cut(d,box(p,h+A(0,-.070,-.120),(.034,.0026,.03),.002),.003);return d
    g.sdf(lambda p:np.maximum(fc(p),edge(p)),h-A(.14,.20,.17),h+A(.14,.17,.14),.0078,st,'head',.7,tint=lambda P:np.clip(.85+.2*noise(P,20,2),.6,1.))
    for i,(p,d) in enumerate(((h+A(-.02,.07,-.10),(1,.2,0)),(h+A(.01,-.03,-.12),(1,-.6,0)),(h+A(.03,.10,-.08),(.3,-1,0)))):vein(g,fc,p,d,8,.016,.0042,am,'head',i,0)
    g.sdf(lambda p:ell(p,h+A(0,.005,.004),(.080,.115,.088)),h-.14,h+.14,.0125,lambda P,N:np.where(noise(P-h,28,3)>.45,hot,am),'head',0)
    for sg in(1,-1):ball(g,h+A(sg*.040,.012,-.090),(.020,.011,.010),hot,'head',.0055)
    for i in range(6):v=nz(r.normal(size=(9,3)))*r.uniform(.012,.028);g.hull(h+A(-.10-.05*r.uniform(),.09-.045*i,-.06+.03*r.normal())+v,[st,s2][i%2],'head',.2) # what is left of the other half
    g.hull(h+A(0,-.150,-.080)+np.array([[x*.020,y,z*.018] for x in(-1,1) for y in(.03,-.0) for z in(-1,1)]+[[x*.028,-.115,z*.020-.028] for x in(-1,1) for z in(-1,1)]),go,'head',.4)
    # the striped cloth of stone and the high crown, snapped off
    def nem(p):q=p-h;d=np.maximum(ell(p,h+A(0,.020,.016),(.142,.160,.142)),-ell(p,h+A(0,-.04,-.115),(.094,.140,.115)));return np.maximum(d,-(q[...,1]+.12))
    g.sdf(nem,h-A(.17,.16,.17),h+A(.17,.20,.18),.0105,go,'head',1.2,tint=lambda P:np.where(np.sin(P[:,1]*105)>0,1.,.45))
    for sg in(1,-1):
        for i in range(6):block(h+A(sg*(.122+.006*i),-.055-.040*i,-.040-.007*i),(.034+.002*i,.0165,.020),{'head':.5,'chest':.5},rot((0,0,1),sg*.08),[go,bl][i%2],i,.12,.4)
    n=16;t=np.arange(n)*2*np.pi/n;R=lambda rr,y,z=0.:h+np.stack([np.cos(t)*rr,0*t+y,np.sin(t)*rr+z],-1)
    g.grid(np.stack([R(.128,.085),R(.140,.090),R(.140,.125),R(.128,.130)]),go,'head',g=.5)
    y1=.30+.085*np.sin(t*1.+.6)+.035*np.sin(t*5);top=h+np.stack([np.cos(t)*.165,y1,np.sin(t)*.165+.035],-1);g.grid(np.stack([R(.118,.125),R(.128,.17,.006),R(.146,.235,.018),top,h+np.stack([np.cos(t)*.120,y1-.03,np.sin(t)*.120+.03],-1),h+np.stack([np.cos(t)*.004,0*t+.20,np.sin(t)*.004+.02],-1)]),s2,'head',g=.35)
    ball(g,h+A(0,.205,.02),(.10,.030,.10),am,'head',.018)
    for i in range(7):an=i*.9;v=nz(r.normal(size=(10,3)))*r.uniform(.018,.040);g.hull(h+A(.15*np.cos(an),.44+.035*i,.15*np.sin(an)+.05)+v,[s2,st,go][i%3],'head',.2)
    g.hull(h+np.array([[x*.012,.105+y,-.150-z] for x,y,z in((-1,0,0),(1,0,0),(-1,.05,.03),(1,.05,.03),(-1.8,.085,.012),(1.8,.085,.012),(0,.11,.03),(0,.03,-.02))]),go,'head',.5)
    # the disc of the sun behind him, broken in three
    s=c+A(0,.40,.235)
    for k,(a0,a1,off) in enumerate(((.15,1.75,(.030,.020,0)),(1.95,3.30,(.035,-.050,.01)),(3.60,5.95,(-.030,.010,0)))):
        m=int((a1-a0)/.16);an=np.linspace(a0,a1,m);ri,ro=.300,.395;o=s+A(*off);dd=np.stack([np.sin(an),np.cos(an),0*an],-1);zz=A(0,0,.020);g.grid(np.stack([np.concatenate([(o+dd*ri-zz),(o+dd*ro-zz)[::-1]]),np.concatenate([(o+dd*ri+zz),(o+dd*ro+zz)[::-1]])]),go,'chest',g=.5,inside=o+dd.mean(0)*.35)
        for z_ in(-1,1):g.grid(np.stack([o+dd*ri+zz*z_,o+dd*ro+zz*z_]),go,'chest',closed=False,g=.2,inside=s-zz*z_*9)
        for j in range(0,m-1,2):d=dd[j]*.5+dd[j+1]*.5;g.shard(o+d*.385,.030,.16 if j%4 else .24,d,go if j%4 else am,'chest',4,seed=j)
    for sg in(1,-1):
        for i in range(5):v=nz(r.normal(size=(11,3)))*r.uniform(.030,.058);g.hull(J['shr' if sg>0 else 'shl']+A(sg*(.10+.07*i),.27+.05*np.sin(i*2),.10+.04*i)+v,[st,s2,s3][i%3],'chest',.2)
    # he swings a column of his own hall
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3];n=12;t=np.arange(n*2)*2*np.pi/(n*2)
    def ringp(rr,y,fl=0.):q=rr*(1-fl*(np.arange(n*2)%2));return np.stack([T(np.cos(u)*k,y,np.sin(u)*k) for u,k in zip(t,q)])
    g.grid(np.stack([ringp(.002,-.32),ringp(.050,-.32),ringp(.056,-.26),ringp(.046,-.20),ringp(.046,.10)]),go,'weapon',g=.3)
    g.grid(np.stack([ringp(.046,.10),ringp(.100,.12),ringp(.104,.17),ringp(.082,.20,.12),ringp(.088,.52,.12),ringp(.086,.84,.12),ringp(.110,.87),ringp(.112,.93),ringp(.150,1.00),ringp(.165,1.05),ringp(.160,1.12),ringp(.004,1.13)]),st,'weapon',g=.3)
    for y in(.145,.90):g.grid(np.stack([ringp(.100,y-.014),ringp(.122,y-.010),ringp(.122,y+.010),ringp(.100,y+.014)]),go,'weapon',g=.5)
    for i in range(8):an=i*2.4;d=B[:3,:3]@A(np.sin(an),.4,np.cos(an));v=nz(r.normal(size=(9,3)))*r.uniform(.020,.045);g.hull(T(.15*np.sin(an),1.16+.012*i,.15*np.cos(an))+v,[st,s2][i%2],'weapon',.2)
    ball(g,T(0,1.12,0),(.115,.05,.115),am,'weapon',.017,np.stack([nz(B[:3,0]),nz(B[:3,1]),nz(B[:3,2])],1))
    g.save('b_desert',B_,2.15)
# ================================================================ the drowned capital
def seaguard():
    """a guard of the pearl way: the riders of stone beside it were carved after him"""
    g=person('o_m_coat_tank');J=g.J;c=J['che'];h=J['hc']+A(0,.03,.0);pe=J['pel']
    pl=M('e8e0ea',.15,'ffffff',.7);p2=M('8c9cc8',.2,'e0ecff',.7);te=M('1c7c90',.1,'80f0f0',.8);t2=M('0c3c58',.1,'4cb0d0',.7);go=M('e4aa3c',.95,'fff4b8',.9);gl=M('10b0c0',0,None,0,'20f0f0',2.3);co=M('e86a78',0,'ffc0c0',.7);dk=M('0c1c30',0,'3c6c94',.5)
    f=lambda p:body(J,p,.94,.86,.86,.86,k=.05,shw=1.0)-.0035*np.abs(np.sin(p[...,1]*70+4*noise(p,6,2)))
    g.sdf(f,(-.62,-.02,-.45),(.62,1.62,.22),.0135,te,(.03,ALL),tint=lambda P:np.clip(.75+.3*noise(P,7,3),.45,1.))
    # the head of a sea horse: a long pipe of a mouth, a crown of fins
    q=lambda p:p-h
    def fh(p):
        d=smin(.030,ell(p,h+A(0,.045,.012),(.082,.100,.112)),cap(p,J['nec']-A(0,.03,-.01),h+A(0,-.01,.03),.074,.066),cap(p,h+A(0,.010,-.070),h+A(0,-.085,-.215),.048,.026),ell(p,h+A(0,-.092,-.232),(.034,.030,.026)))
        for sg in(1,-1):d=smin(.014,d,cap(p,h+A(sg*.050,.090,-.075),h+A(sg*.076,.070,-.010),.020,.016));d=cut(d,ell(p,h+A(sg*.072,.048,-.062),(.022,.026,.028)),.007)
        return d-.0045*np.abs(np.sin((p[...,1]-h[1])*92+(p[...,2]-h[2])*60))*(p[...,2]>h[2]-.05)
    g.sdf(fh,h-A(.13,.24,.29),h+A(.13,.19,.17),.0085,te,'head',1.1,tint=lambda P:np.clip(1.0-.5*sst(.0,.12,P[:,2]-h[2])+.1*noise(P,14,3),.45,1.))
    for sg in(1,-1):
        ball(g,h+A(sg*.074,.048,-.064),(.018,.023,.024),dk,'head',.008);ball(g,h+A(sg*.084,.050,-.070),(.011,.016,.016),gl,'head',.0055)
        for k in range(3):t=np.linspace(0,1,7);L=.17-.035*k;d=nz(A(sg*.85,.55-.55*k,.75));b0=h+A(sg*.080,.050-.045*k,.030);u=nz(np.cross(d,(0,0,1)));g.grid(np.stack([b0+u*x*(.012+.050*0)+d*0 for x in np.linspace(-1,1,5)]+[b0+d*L*(.80+.20*np.cos(x*3.14))+u*x*.055 for x in np.linspace(-1,1,5)]).reshape(2,5,3),co if k%2 else go,'head',closed=False,g=np.array([[0]*5,[.8]*5]),inside=h-d)
    t=np.linspace(0,1,9)
    for i in range(8): # the crest runs from the brow down the neck
        a_=-.55+i*.40;d=A(0,np.cos(a_),np.sin(a_));p=h+A(0,.045,.012)+d*A(1,.095,.108);L=(.13,.19,.23,.22,.19,.16,.13,.10)[i];n=nz(np.cross(d,(1,0,0)));P=np.array([[p-n*.030,p+n*.030],[p-n*.034+d*L*.5,p+n*.034+d*L*.55],[p+n*.012+d*L*.98,p+n*.018+d*L]])
        for z in(-1,1):g.grid(P+A(z*.0035,0,0),go if i%2==0 else co,'head',closed=False,g=np.array([[0,0],[.3,.3],[.8,.8]]),inside=p-A(z*.4,0,0))
    ring(g,h+A(0,-.045,-.140),.040,.0095,go,'head',ax=(0,.55,1),seg=18)
    # plates of mother-of-pearl, edged with gold: every one a shell
    def shell(p,d,up,R_,w,m=pl,ribs=9,op=1.15,cup=.30,rim=True):
        d=nz(A(*d));up=nz(A(*up)-d*(A(*up)@d));sd=np.cross(up,d);u,v=np.meshgrid(np.linspace(-1,1,ribs*2-1),np.linspace(.04,1,7));a_=u*op;k=np.abs(np.sin(np.arange(ribs*2-1)*np.pi/2))[None];rr=v*R_*(1+.07*k*v**2)
        P=A(*p)+(up*(np.cos(a_)*rr)[...,None]+sd*(np.sin(a_)*rr)[...,None])+d*(R_*cup*np.sin(v*2.4)*np.cos(a_*.6)+R_*.055*k*v)[...,None]
        for z in(1,-1):g.grid(P+d*z*.004,m,w,closed=False,g=np.where(v>.92,.9,.10*k),tint=np.clip(.70+.30*np.broadcast_to(k,v.shape),0,1).ravel(),inside=A(*p)-d*z*.6)
        if rim:g.tube(P[-1]+d*.002,.0085,go,w,5)
        ball(g,A(*p)+d*.012,(.022,)*3,go,w,.010)
    shell(c+A(0,.055,-.118),(0,.12,-1),(0,1,0),.255,'chest',cup=.12,op=1.05);shell(c+A(0,.060,.120),(0,.1,1),(0,1,0),.240,'chest',p2,cup=.12,op=1.0)
    ball(g,c+A(0,.085,-.172),(.030,)*3,gl,'chest',.010)
    for s,sg in(('r',1),('l',-1)):
        W={'ua_'+s:.7,'chest':.3};shell(J['sh'+s]+A(sg*.120,-.030,0),(sg*1,.35,0),(-sg*.25,1,0),.175,W,cup=.45,op=1.25);shell(J['sh'+s]+A(sg*.130,-.095,0),(sg*1,.2,0),(-sg*.1,1,0),.120,W,p2,cup=.45,op=1.25)
        el=J['el'+s];wr=J['wr'+s];m_=el+(wr-el)*.52;D_=face(nz(wr-el));n=12;tt=np.arange(n)*2*np.pi/n
        g.grid(np.stack([el+(wr-el)*k+(np.cos(tt)[:,None]*D_[:,0]+np.sin(tt)[:,None]*D_[:,2])*q_ for k,q_ in((.16,.050),(.18,.066),(.60,.052),(.90,.050),(.92,.038))]),pl,'fa_'+s,g=.25)
        for k in(.18,.90):ring(g,el+(wr-el)*k,.062 if k<.5 else .050,.0085,go,'fa_'+s,ax=wr-el,seg=16)
        for j in range(3):p=el+(wr-el)*(.25+.2*j);g.horn(p+A(sg*.05,0,.01),(sg*.8,.55,.6),(0,.5,.3),.13-.02*j,.020,go if j%2 else co,'fa_'+s,6,5,flat=.35)
        shell(J['kn'+s]+A(0,-.055,-.055),(0,.15,-1),(0,1,0),.110,'sn_'+s,cup=.40,op=1.2);an=J['an'+s];kn=J['kn'+s]
        g.grid(np.stack([kn+(an-kn)*k+np.stack([np.cos(tt)*q_,0*tt,np.sin(tt)*q_],-1) for k,q_ in((.22,.058),(.24,.074),(.55,.068),(.92,.052),(.94,.042))]),pl,'sn_'+s,g=.25);ring(g,kn+(an-kn)*.92,.054,.0085,go,'sn_'+s,ax=(0,1,0),seg=16)
        g.sdf(lambda p:smin(.02,ell(p,an+A(0,-.030,-.02),(.058,.050,.075)),cap(p,an+A(0,-.045,-.06),J['to'+s],.046,.026)),an-A(.10,.11,.27),an+A(.10,.06,.09),.0125,p2,'ft_'+s);fingers(g,s,te,.12,.012,claw=t2)
    # a skirt of scales, sashes that swim behind
    for k in range(3):
        n=13;
        for i in range(n):a_=2*np.pi*(i+.5*(k%2))/n;d=A(np.sin(a_),0,-np.cos(a_));p=pe+A(np.sin(a_)*(.135+.018*k),.075-.080*k,-np.cos(a_)*(.110+.018*k));shell(p+A(0,-.115,0)+d*.035,nz(d+A(0,.30,0)),(0,-1,0),.0001+.0,'pelvis') if False else g.hull(p+np.array([x*np.cross(d,(0,1,0))*w_+A(0,-y,0)+d*z for x in(-1,1) for w_,y,z in((.034,.0,.004),(.038,.060,.024),(.018,.102,.034))]+[A(0,-.03,0)+d*.028]),[pl,p2,go][k],{'pelvis':.8,'th_r':.2} if d[0]>.3 else ({'pelvis':.8,'th_l':.2} if d[0]<-.3 else 'pelvis'),.35)
    ring(g,pe+A(0,.085,0),.128,.019,go,'pelvis',ax=(0,1,0),seg=26);ball(g,pe+A(0,.080,-.128),(.030,)*3,gl,'pelvis',.010)
    for i in range(5):a_=np.pi+(i-2)*.38;t=np.linspace(0,1,12);d=A(np.sin(a_),0,-np.cos(a_));Q=pe+A(np.sin(a_)*.12,.05,-np.cos(a_)*.10)+d*(.42*t**.8)[:,None]+A(0,-1,0)*(.62*t-.20*t**3)[:,None];w_=.045*(1-t)**.5+.008;g.grid(np.stack([Q+np.cross(d,(0,1,0))*(w_*x)[:,None]+d*(.02*np.sin(t*9+x+i))[:,None] for x in(-1,0,1)],1),[te,co,te,co,te][i],lambda P:(lambda k,u:np.stack([1-k,k*u,k*(1-u)],1)@np.eye(len(g.bones))[[g.bones.index(b) for b in('pelvis','th_r','th_l')]])(sst(1.0,.5,P[:,1])*.5,sst(-.1,.1,P[:,0])),closed=False,g=np.array([.6,0,.6])[None],inside=pe)
    # a trident of coral and gold
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3];g.tube([T(0,y,0) for y in(-.60,-.56,-.1,.4,.80)],[.004,.017,.016,.016,.017],pl,'weapon',8);z=B[:3,2]
    t=np.linspace(0,1,30);g.tube([T(np.sin(k*19)*.021,-.5+1.25*k,np.cos(k*19)*.021) for k in t],.0065,go,'weapon',4)
    for x in(-1,0,1):t=np.linspace(0,1,9);g.tube([T(x*.135*np.sin(min(k*2.2,1.57)),.78+.40*k+(.06*k if x==0 else 0),0) for k in t],[.018]*7+[.014,.001],go,'weapon',6,.7);g.shard(T(x*.135,1.10+(.08 if x==0 else 0),0),.026,.17,B[:3,:3]@A(0,1,0),gl if x==0 else co,'weapon',4,seed=1)
    shell(T(0,.70,-.016),-z,B[:3,1],.115,'weapon',cup=.25,op=1.2);g.save('seaguard',F_,1.10)
def b_conch():
    """the king of the capital: nobody has seen a face in the shell, only the light"""
    g=person();J=g.J;c=J['che'];h=J['hc']+A(0,.075,.0);pe=J['pel']
    pl=M('ece2e6',.15,'ffffff',.8);p2=M('a8a0d8',.2,'f0ecff',.8);ro=M('f09a94',.05,'ffe0d0',.8);te=M('147088',.1,'70f0f0',.8);t2=M('0a2c50',.1,'3c94cc',.8);go=M('e8aa34',.95,'fff4b8',.9);gl=M('10b8d0',0,None,0,'28f4ff',2.8);vi=M('6040c0',0,None,0,'a070ff',1.7);dk=M('060c1c',0,'284870',.5);co=M('e86a78',0,'ffc0c0',.7)
    f=lambda p:body(J,p,1.12,1.0,.98,1.0,k=.05,shw=1.12)-.004*np.abs(np.sin(p[...,1]*64+4*noise(p,6,2)));g.sdf(f,(-.70,-.02,-.45),(.70,1.62,.25),.0165,t2,(.03,ALL),tint=lambda P:np.clip(.8+.3*noise(P,7,3),.5,1.))
    def shell(p,d,up,R_,w,m=pl,m2=None,ribs=11,op=1.15,cup=.30,rim=.0095,rows=8,wave=.07):
        d=nz(A(*d));up=nz(A(*up)-d*(A(*up)@d));sd=np.cross(up,d);u,v=np.meshgrid(np.linspace(-1,1,ribs*2-1),np.linspace(.03,1,rows));a_=u*op;k=np.abs(np.sin(np.arange(ribs*2-1)*np.pi/2))[None];rr=v*R_*(1+wave*k*v**2)
        P=A(*p)+(up*(np.cos(a_)*rr)[...,None]+sd*(np.sin(a_)*rr)[...,None])+d*(R_*cup*np.sin(v*2.4)*np.cos(a_*.6)+R_*.055*k*v)[...,None]
        for z in(1,-1):g.grid(P+d*z*.004,(m if z>0 or m2 is None else m2),w,closed=False,g=np.where(v>.92,.9,.12*k),tint=np.clip(.62+.38*np.broadcast_to(k,v.shape),0,1).ravel(),inside=A(*p)-d*z*.9)
        if rim:g.tube(P[-1]+d*.002,rim,go,w,5)
        return P
    # the head: a conch that stands on its mouth. In its dark there are two lights
    H=.62;tr=5.2;n=150;t=np.linspace(0,1,n);ns=13;an=np.arange(ns)*2*np.pi/ns;tilt=rot((1,0,0),.16);top=h+A(0,-.035,.015)
    rad=lambda k:.128*(1-k)**.92+.004
    y=lambda k:.02+H*(1-(1-k)**1.25);P=[]
    for k in t:
        a_=k*tr*2*np.pi+np.pi;R0=rad(k);w_=R0*.72+.004;ce=A(np.sin(a_)*R0*.55,y(k),np.cos(a_)*R0*.55);e=A(np.sin(a_),0,np.cos(a_));P.append(ce+(np.cos(an)[:,None]*e+np.sin(an)[:,None]*A(0,1,0)*.78)*w_)
    P=np.array(P)@tilt.T+top;g.grid(P,lambda Q,N:np.where((Q[:,1]-h[1])>.44,ro,pl),'head',tint=np.repeat(np.clip(.80+.2*np.sin(t*tr*2*np.pi*3),.55,1.)[:,None],ns,1).ravel(),g=.18)
    q=np.array([A(np.sin(k*tr*2*np.pi+np.pi)*(rad(k)*1.27+.004),y(k)+.02*(1-k),np.cos(k*tr*2*np.pi+np.pi)*(rad(k)*1.27+.004)) for k in t])@tilt.T+top;g.tube(q,.0125*(1-t*.75)+.002,go,'head',5)
    for i in range(0,n-34,8):e=nz((q[i]-top-(0,(q[i]-top)[1],0))+A(0,.05,0));g.horn(q[i],e,(0,.6,0),.115*(1-t[i])+.02,.020*(1-t[i])+.005,ro if (i//8)%2 else go,'head',6,5)
    g.sdf(lambda p:np.maximum(np.abs(smin(.03,ell(p,h+A(0,-.030,.006),(.142,.140,.132)),cap(p,h+A(0,-.12,-.02),h+A(0,-.15,-.03),.10,.08)))-.010,-ell(p,h+A(0,-.055,-.135),(.088,.105,.090))),h-A(.18,.27,.17),h+A(.18,.14,.17),.0105,pl,'head',1.)
    g.sdf(lambda p:ell(p,h+A(0,-.045,.0),(.122,.118,.108)),h-A(.15,.19,.15),h+A(.15,.10,.13),.0140,dk,'head',0);g.tube([J['nec']-A(0,.06,-.01),h-A(0,.08,0)],[.070,.080],t2,{'head':.5,'chest':.5},10)
    for sg in(1,-1):ball(g,h+A(sg*.040,-.030,-.104),(.026,.012,.012),gl,'head',.0060,rot((0,0,1),sg*.38))
    aa=np.linspace(0,2*np.pi,25);g.tube(np.stack([h[0]+np.sin(aa)*.090,h[1]-.055+np.cos(aa)*.107,h[2]-.094-.026*np.cos(aa)*.6-.018*np.cos(aa*2)],-1),.0125,go,'head',6)
    for i in range(7):k=(i-3)/3;b=h+A(k*.082,-.125-.03*(1-k*k),-.095+.03*k*k);tt=np.linspace(0,1,12);Q=b+np.stack([k*.05*tt+.022*np.sin(tt*7+i),-(.30-.07*abs(k))*tt,-.05*np.sin(tt*2.6)],-1);g.tube(Q,.0215*(1-tt)**.7+.003,te if i%2 else vi,lambda P:(lambda u:u[:,None]*g.W('chest',P)+(1-u)[:,None]*g.W('head',P))(sst(h[1]-.16,h[1]-.34,P[:,1])),6)
    # the great scallop behind him, as over his palace
    sc=c+A(0,.02,.205);shell(sc,(0,.10,-1),(0,1,.20),.90,'chest',M('f2b4a4',.1,'ffe8dc',.8),ro,17,1.42,.10,.014,10,.09)
    for i in range(8):a_=(i-3.5)*.352;ball(g,sc+(A(0,1,.2)*np.cos(a_)+A(1,0,0)*np.sin(a_))*.965+A(0,0,-.02),(.030,)*3,gl if i%2 else vi,'chest',.013)
    for sg in(1,-1):shell(sc+A(sg*.05,-.05,.030),(sg*.25,.0,-1),(sg*1,.12,.15),.62,'chest',p2,ro,11,.62,.10,.011,8,.09)
    # armour of pearl
    shell(c+A(0,.030,-.128),(0,.14,-1),(0,1,0),.310,'chest',pl,None,13,1.08,.13);p=c+A(0,.085,-.205);g.shard(p+A(0,-.05,0),.040,.135,(0,1,-.05),gl,'chest',6,seed=3);ring(g,p+A(0,.010,.010),.062,.012,go,'chest',ax=(0,0,1),seg=20)
    for i in range(11):a_=(i-5)*.27;ball(g,c+A(np.sin(a_)*.185,.375-.060*np.cos(a_),-.075-.085*np.cos(a_)),(.0195,)*3,pl if i%2 else go,'chest',.0095)
    for s,sg in(('r',1),('l',-1)):
        W={'ua_'+s:.6,'chest':.4}
        for k,(R_,dy,m) in enumerate(((.265,.0,pl),(.205,-.055,p2),(.150,-.105,pl))):shell(J['sh'+s]+A(sg*(.105+.012*k),-.045+dy,0),(sg*1,.42-.1*k,-.05),(-sg*.30,1,0),R_,W,m,None,11,1.28,.42)
        for i in range(4):g.horn(J['sh'+s]+A(sg*(.10+.035*i),.150-.030*i,.03),(sg*(.45+.3*i),1,.15),(sg*.2,.5,0),.21-.025*i,.026,ro if i%2 else go,W,8,6,.10)
        el=J['el'+s];wr=J['wr'+s];D_=face(nz(wr-el));m_=14;tt=np.arange(m_)*2*np.pi/m_
        g.grid(np.stack([el+(wr-el)*k+(np.cos(tt)[:,None]*D_[:,0]+np.sin(tt)[:,None]*D_[:,2])*q_ for k,q_ in((.08,.056),(.10,.082),(.55,.064),(.92,.060),(.94,.044))]),pl,'fa_'+s,g=.25)
        for k,q_ in((.10,.078),(.50,.064),(.92,.060)):ring(g,el+(wr-el)*k,q_,.0105,go,'fa_'+s,ax=wr-el,seg=18)
        for j in range(4):g.horn(el+(wr-el)*(.18+.2*j)+A(sg*.055,0,.02),(sg*.8,.5,.7),(0,.5,.3),.19-.025*j,.026,ro if j%2 else go,'fa_'+s,7,5,flat=.35)
        fingers(g,s,te,.17,.0155,claw=go);kn=J['kn'+s];an_=J['an'+s];shell(kn+A(0,-.065,-.062),(0,.15,-1),(0,1,0),.145,'sn_'+s,pl,None,9,1.2,.40)
        g.grid(np.stack([kn+(an_-kn)*k+np.stack([np.cos(tt)*q_,0*tt,np.sin(tt)*q_],-1) for k,q_ in((.18,.064),(.20,.086),(.55,.078),(.92,.060),(.94,.046))]),pl,'sn_'+s,g=.25)
        for k,q_ in((.22,.084),(.92,.060)):ring(g,kn+(an_-kn)*k,q_,.0105,go,'sn_'+s,ax=(0,1,0),seg=18)
        g.sdf(lambda p:smin(.02,ell(p,an_+A(0,-.030,-.02),(.066,.054,.085)),cap(p,an_+A(0,-.045,-.06),J['to'+s]+A(0,0,-.02),.052,.026)),an_-A(.11,.11,.29),an_+A(.11,.06,.10),.0135,p2,'ft_'+s);g.horn(J['to'+s]+A(0,.01,-.02),(0,.5,-1),(0,1.4,.4),.12,.026,go,'ft_'+s,8,6)
    # a robe of arms that swim, and a belt of shells
    ring(g,pe+A(0,.080,0),.142,.024,go,'pelvis',ax=(0,1,0),seg=28)
    for i in range(9):a_=(i-4)*.52;d=A(np.sin(a_),0,-np.cos(a_));shell(pe+A(np.sin(a_)*.142,.075,-np.cos(a_)*.118)+d*.012,nz(d+A(0,.22,0)),(0,-1,0),.185 if i%2==0 else .145,'pelvis',pl if i%2==0 else p2,None,7,.95,.18,.0075,6)
    r=np.random.default_rng(6);WL=lambda P:(lambda k,u:np.stack([1-k,k*u,k*(1-u)],1)@np.eye(len(g.bones))[[g.bones.index(b) for b in('pelvis','th_r','th_l')]])(sst(1.0,.5,P[:,1])*.6,sst(-.1,.1,P[:,0]))
    for i in range(12):
        a_=np.pi+(i-5.5)*.36;d=A(np.sin(a_),0,-np.cos(a_));tt=np.linspace(0,1,20);L=r.uniform(.80,1.0);Q=pe+A(np.sin(a_)*.12,.06,-np.cos(a_)*.10)+d*(.40*tt**.7+.10*tt**4)[:,None]+A(0,-1,0)*(L*tt-.26*tt**5)[:,None]+np.cross(d,(0,1,0))*(.06*np.sin(tt*7+i)*tt)[:,None];g.tube(Q,.050*(1-tt)**.75+.004,[te,ro,t2][i%3],WL,8)
        for j in range(4,17,3):ball(g,Q[j]-d*(.050*(1-tt[j])**.75),(.014*(1-tt[j]*.5),)*3,gl if j%2 else pl,WL,.0085)
    # his spear is the spire of his own house
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3];g.tube([T(0,y,0) for y in(-.66,-.60,-.1,.42)],[.004,.022,.020,.022],pl,'weapon',9);tt=np.linspace(0,1,34);g.tube([T(np.sin(k*20)*.026,-.55+.95*k,np.cos(k*20)*.026) for k in tt],.0080,go,'weapon',4)
    tt=np.linspace(0,1,92);P=[]
    for k in tt:a_=k*7*2*np.pi;R0=.076*(1-k)**.8+.002;ce=A(np.sin(a_)*R0*.5,.42+.86*k,np.cos(a_)*R0*.5);e=A(np.sin(a_),0,np.cos(a_));P.append(ce+(np.cos(an)[:,None]*e+np.sin(an)[:,None]*A(0,1,0))*(R0*.66+.002))
    P=np.array(P)@B[:3,:3].T+B[:3,3];g.grid(P,lambda Q,N:np.where((Q-T(0,1.02,0))@B[:3,1]>0,ro,pl),'weapon',g=.2);g.tube([T(np.sin(k*44)*(.076*(1-k)**.8+.002)*1.18,.43+.86*k,np.cos(k*44)*(.076*(1-k)**.8+.002)*1.18) for k in np.linspace(0,1,110)],np.linspace(.0085,.0015,110),go,'weapon',4)
    g.shard(T(0,1.24,0),.026,.22,B[:3,1],gl,'weapon',5,seed=2);z=B[:3,2]
    for sg in(1,-1):shell(T(sg*.012,.40,0),B[:3,0]*sg*.2-z,B[:3,0]*sg+B[:3,1]*.55,.175,'weapon',pl,ro,7,.62,.12,.008,6)
    g.save('b_sea',B_,2.0)
# ================================================================ the other worlds, as strong as the plain of ice
def stone(g,p,hs,w,m,R=None,seed=0,ch=.16,g_=.25):
    """a block with knocked-off corners"""
    z=np.random.default_rng(seed);hs=A(*hs);v=[]
    for x in(-1,1):
        for y in(-1,1):
            for q in(-1,1):
                k=ch*(1+2.*(z.uniform()<.25));e=A(x,y,q)*hs
                for ax in range(3):d=e.copy();d[ax]*=1-k*hs.min()/hs[ax]*2;v.append(d)
    v=np.array(v);g.hull(A(*p)+(v@R.T if R is not None else v),m,w,g_)
def lump(g,p,r,w,m,n=14,seed=0,R=None,g_=.2):
    z=np.random.default_rng(seed);v=nz(z.normal(size=(n+6,3)))*A(*r)*z.uniform(.86,1.1,(n+6,1));g.hull(A(*p)+(v@R.T if R is not None else v),m,w,g_)
def hulk(J,p,h,wide=1.,arm=1.,leg=1.,belly=1.):
    c=J['che'];pe=J['pel'];d=smin(.09,cap(p,pe+A(0,-.02,.0),pe+A(0,.12,0),.185*belly,.200*belly),ell(p,c+A(0,.13,.0),(.265*wide,.255,.215)),ell(p,c+A(0,.31,.075),(.275*wide,.170,.190)),cap(p,J['shl']+A(-.03,.02,.02),J['shr']+A(.03,.02,.02),.135),cap(p,c+A(0,.30,.0),h+A(0,.0,.05),.140,.095))
    for s in'rl':
        sg=1 if s=='r' else -1
        d=smin(.06,d,ell(p,J['sh'+s]+A(sg*.055,.0,.01),(.150*wide,.160,.150)),cap(p,J['sh'+s]+A(sg*.03,0,0),J['el'+s],.120*arm,.092*arm),cap(p,J['el'+s],J['wr'+s],.105*arm,.125*arm),cap(p,J['hp'+s]+A(sg*.035,0,0),J['kn'+s]+A(sg*.03,0,0),.145*leg,.100*leg),cap(p,J['kn'+s]+A(sg*.03,0,0),J['an'+s]+A(sg*.02,.02,0),.102*leg,.085*leg))
    return d
def base(fn,*a):
    """a finished figure of the game, open for more"""
    got=[];was=Fig.save;Fig.save=lambda s,*q,**k:got.append(s)
    try:fn(*a)
    finally:Fig.save=was
    return got[0]
H_=(22000,10000,4200,1700)
def dire(ice):
    """a wolf as high as a horse; the plain gave one its ice, the wood gave the other its moss"""
    g=quad((0,1.00,-.22),(0,.86,.36),(.175,.145,-.34,.44,.88,.80),(0,1.10,-.50),(0,1.20,-.80),(0,1.13,-.86),(0,.90,.60),(0,.82,.94),kn=.52,knf=.06,knb=-.11,height=1.5);a=g.at;F=g.F
    if ice:fu,f2,sn,dk=M('5f86a8',0,'d8eaf8',.4),M('38567a',0,'a0c4e4',.4),M('dce9f6',0,'ffffff',.3),M('14223c',0,'5c86b4',.6);c1,c2,gl=M('74c8ec',.25,'f4feff',.9),M('2c84b8',.3,'a0ecff',.8),M('10a0e0',0,None,0,'30e0ff',2.5)
    else:fu,f2,sn,dk=M('4c5a34',0,'a8c070',.4),M('2c3a26',0,'748c50',.4),M('86a844',0,'dcf49c',.4),M('1a1812',0,'6c5c44',.6);c1,c2,gl=M('6c5238',0,'c8a878',.9),M('3c2c1e',0,'94785a',.8),M('e0a010',0,None,0,'ffc820',2.5)
    te=M('f2f0e0',0,'ffffff',.3)
    def f(p):
        d=smin(.09,ell(p,a['chest']+A(0,-.02,-.06),(.225,.280,.290)),ell(p,a['chest']+A(0,.17,.02),(.150,.13,.22)),ell(p,a['body']+A(0,.0,.04),(.155,.180,.270)),cap(p,a['chest'],a['body'],.200,.150),cap(p,a['chest']+A(0,.08,-.14),a['head']+A(0,-.01,.06),.200,.118))
        d=smin(.045,d,ell(p,a['head']+A(0,.015,.0),(.108,.098,.122)));d=smin(.035,d,cap(p,a['head']+A(0,-.005,-.06),a['head']+A(0,-.040,-.265),.070,.043))
        for i,(u,l,_) in enumerate(g.legs):b=u[1]=='b';d=smin(.055,d,cap(p,a[u]+A(0,.05,0),a[l],.128 if b else .112,.066),cap(p,a[l],F[i]+A(0,.04,0),.062,.050),ell(p,F[i]+A(0,.010,-.045),(.074,.048,.105)))
        return smin(.05,d,cap(p,a['t1'],a['t2'],.050,.075),cap(p,a['t2'],a['t2']+A(0,-.02,.30),.080,.020))
    al=segs(g,.17,.22,.08,.13);g.seg['t2']=[(a['t2'],a['t2']+A(0,-.02,.28),.06)];h=a['head'];face_=lambda P:np.linalg.norm((P-h-A(0,-.01,-.10))*A(1,1,.72),axis=-1)
    sh=lambda P:np.clip(.45+.55*sst(.25,1.1,P[...,1]),.3,1.)*(1-.55*sst(.13,.07,np.abs(face_(P)-.02)))
    g.sdf(f,(-.42,-.04,-1.16),(.42,1.50,1.34),.0178,f2,(.045,al),tint=sh)
    g.sdf(lambda p:cap(p,h+A(0,-.085,-.03),h+A(0,-.115,-.235),.046,.030),h-A(.08,.18,.30),h+A(.08,.0,.06),.011,f2,'jaw');g.sdf(lambda p:cap(p,h+A(0,-.062,-.05),h+A(0,-.085,-.225),.036,.026),h-A(.07,.14,.28),h+A(.07,.0,.04),.0105,dk,'jaw',0);ball(g,h+A(0,-.025,-.305),(.034,.026,.024),dk,'head',.008)
    for sg in(1,-1):
        ball(g,h+A(sg*.064,.036,-.106),(.034,.020,.024),dk,'head',.008,rot((0,0,1),sg*.55));ball(g,h+A(sg*.066,.035,-.120),(.029,.0125,.017),gl,'head',.0058,rot((0,0,1),sg*.55));g.tube([h+A(sg*.010,.040,-.165),h+A(sg*.060,.076,-.138),h+A(sg*.122,.130,-.040)],[.012,.025,.006],c2 if ice else f2,'head',6,.7)
        g.horn(h+A(sg*.066,.080,.045),(sg*.40,1,.45),(sg*.1,.1,.5),.24,.050,fu,'head',9,6,flat=.45)
        for i in range(4):z=-.115-.045*i;L=(.040,.034,.030,.085)[i];g.horn(h+A(sg*(.050-.006*i),-.055,z),(0,-1,-.1),(0,0,.5),L,.0095,te,'head',6,5);g.horn(h+A(sg*(.034-.004*i),-.090,z+.01),(0,1,-.1),(0,0,.3),L*.7,.0085,te,'jaw',5,5)
    skip=lambda q:q[1]<.16 or np.linalg.norm((q-h-A(0,-.01,-.12))*A(1,1,.8))<.155
    coat(g,f,520,(-.40,.10,-1.1),(.40,1.45,1.30),skip,[fu,f2,fu,f2,sn],soft(g,.05,al),lambda q:.10+.07*(q[2]<.0)+.05*(q[2]>.75)+.03*(q[1]<.85),.024,lambda q:float(np.clip(.5+.5*sst(.3,1.1,q[1]),.3,1)),4,(0,-.75,.75))
    r=np.random.default_rng(6);Wm=soft(g,.05,['chest','neck','head','body'])
    for i in range(70): # the ruff
        an=r.uniform(-2.7,2.7);u=r.uniform(.1,1);c=h*(1-u)+(a['chest']+A(0,.04,-.05))*u;d=A(np.sin(an),np.cos(an),0);p=c+d*lerp(.10,.215,u);g.horn(p,d*.7+A(0,-.1,.9),(d[0]*.1,-.8,.25),r.uniform(.17,.29),.034,[fu,sn,f2][i%3],Wm,7,5,flat=.45)
    W=soft(g,.05,['body','chest','neck'])
    if ice:
        for i in range(17):u=i/16;sg=(-1)**i;z=lerp(-.44,.58,u);k=np.exp(-((u-.24)/.26)**2);x=r.uniform(.02,.12);g.shard(A(sg*x,1.20-.20*u-.35*x,z),.030+.020*k,.17+.34*k*r.uniform(.8,1.15),(sg*x*3.5,1,.45+.4*u),[c1,c2,c1,gl][i%4],W,5,seed=i,g=.35)
        for sg in(1,-1):
            for i in range(4):g.shard(a['ufr' if sg>0 else 'ufl']+A(sg*.095,.10-.065*i,.0),.036-.004*i,.24-.035*i,(sg*(.6+.35*i),.9-.25*i,.45),[c2,c1][i%2],{('ufr' if sg>0 else 'ufl'):.7,'chest':.3},5,seed=i,g=.3)
            g.shard(h+A(sg*.030,.085,-.075),.020,.12,(sg*.35,1,.25),c1,'head',5,seed=2)
        for i in range(7):g.shard(a['t2']+A(0,.0,.04+.045*i),.020,.15-.012*i,(np.sin(i*2.4)*.8,np.cos(i*2.4)*.8+.3,1),[c1,gl][i%3==2],'t2',4,seed=i)
        for k,(u,l,_) in enumerate(g.legs):
            for j in(-1,0,1):g.horn(F[k]+A(j*.034,-.004,-.120),(j*.15,-.1,-1),(0,-.6,0),.095,.014,c1,l,6,5)
    else:
        for i in range(9): # a small wood on his back: twigs, toadstools
            u=i/8;sg=(-1)**i;p=A(sg*(.03+.05*(i%3)),1.19-.17*u,lerp(-.40,.52,u))
            if i%2==0:
                q=g.horn(p,(sg*.5,1,.4),r.normal(size=3)*.5,.30-.10*u,.024,c1,W,9,6)
                for j in(4,6):e=g.horn(q[j],(-sg*.7,.8,.3*(j-5)),r.normal(size=3)*.5,.13,.012,c2,W,6,5);g.sdf(lambda p_:ell(p_,e[-1],(.050,.034,.050))-.007*noise(p_,55,2),e[-1]-.08,e[-1]+.08,.017,sn,W)
                g.sdf(lambda p_:ell(p_,q[-1],(.060,.040,.060))-.008*noise(p_,50,3),q[-1]-.09,q[-1]+.09,.018,sn,W)
            else:
                R=.060-.018*u;g.tube([p,p+A(sg*.02,.10,.01)],[.020,.016],M('e0d4b8',0,'ffffff',.3),W,7);n=12;t=np.arange(n)*2*np.pi/n;o=p+A(sg*.02,.10,.01);g.grid(np.stack([o+np.stack([np.cos(t)*k_*R,0*t+y_*R,np.sin(t)*k_*R],-1) for k_,y_ in((.25,-.05),(1.,-.10),(1.05,.12),(.72,.62),(.02,.82))]),M('c86a28',0,'ffc080',.6),W,g=.2)
                for j in range(5):an=j*1.3;ball(g,o+A(np.cos(an)*.62*R,.62*R,np.sin(an)*.62*R),(.010,)*3,gl,W,.0065)
        for sg in(1,-1):
            for i in range(3):lump(g,a['ufr' if sg>0 else 'ufl']+A(sg*(.095+.005*i),.12-.085*i,.0),(.040,.060,.095-.012*i),{('ufr' if sg>0 else 'ufl'):.7,'chest':.3},c1 if i%2 else c2,10,i,None,.5)
            q=g.horn(h+A(sg*.050,.095,.02),(sg*.9,1,.35),(-sg*.3,.9,.1),.30,.022,c1,'head',11,6,.05)
            for j in(4,6,8):g.horn(q[j],(sg*.2,.8,-.7+.35*(j-4)),(0,.4,0),.12,.012,c1,'head',7,5)
        for i in range(12):an=r.uniform(-1.4,1.4);p=a['chest']+A(np.sin(an)*.20,.02+.10*np.cos(an),r.uniform(-.2,.6));t=np.linspace(0,1,7);g.tube(p+np.stack([.02*np.sin(t*5+i),-t*.26,.02*t],-1),.011*(1-t)+.002,sn,W,4)
        for k,(u,l,_) in enumerate(g.legs):
            for j in(-1,0,1):g.horn(F[k]+A(j*.034,-.004,-.120),(j*.15,-.1,-1),(0,-.6,0),.085,.014,c2,l,6,5)
    g.save('icewolf' if ice else 'wolf',(11000,5200,2400,1000),1.18)
def b_wood():
    """the first tree that rose to walk: it carries its own hill, its own wood, and the light that made it grow"""
    g=person();J=g.J;c=J['che'];pe=J['pel'];h=J['hc']+A(0,-.02,-.150);r=np.random.default_rng(4)
    b1,b2=M('6a4c34',0,'c8a478',.9),M('3a2a1e',0,'8c6c4c',.8);ms,m2,m3=M('5c8c2c',0,'bce46c',.6),M('2f5420',0,'7cac48',.6),M('9cc848',0,'ecff9c',.5);gl,am=M('20b040',0,None,0,'60ff70',2.6),M('e0a010',0,None,0,'ffd040',2.2);bn,bd=M('e4d8b8',0,'fffdf0',.8),M('94805c',0,'dcc8a0',.6);dk=M('0c120c',0);pk=M('e88cb0',0,'ffd8e8',.5)
    hole=lambda p:ell(p,c+A(0,.10,-.205),(.105,.165,.13))
    f=lambda p:cut(hulk(J,p,h,1.06,1.05,1.12,1.02)-.013*np.abs(np.sin((p[...,0]*30+p[...,2]*24)+3.2*noise(p*A(1,.28,1),12,5)))-.012*noise(p,15,6),hole(p),.03)
    al=soft(g,.05,ALL);g.sdf(f,(-.90,-.04,-.52),(.90,1.76,.44),.0215,lambda P,N:np.where(noise(P*A(1,.3,1),17,9)>.8,b2,b1),(.05,ALL),tint=lambda P:np.clip(bark(P)*(.55+.45*sst(.0,1.3,P[:,1])),.25,1.))
    ball(g,c+A(0,.10,-.150),(.085,.135,.060),gl,'chest',.018)
    for i in range(7):x=(i-3)/3;t=np.linspace(0,1,9);g.tube(np.stack([c[0]+x*.105*(1-.5*np.abs(t-.5)*2)+.02*np.sin(t*7+i),c[1]+.30-.40*t,c[2]-.215-.035*np.sin(t*3.1)],-1),.017*(1-.4*t),b2 if i%2 else b1,'chest',6)
    # the skull of a stag, antlers like a crown of the wood
    def sk(p):
        d=smin(.03,ell(p,h+A(0,.03,.02),(.100,.095,.115)),cap(p,h+A(0,.0,-.06),h+A(0,-.110,-.265),.066,.040),cap(p,h+A(0,-.060,-.05),h+A(0,-.150,-.235),.044,.028))
        for sg in(1,-1):d=smin(.015,d,cap(p,h+A(sg*.050,.060,-.050),h+A(sg*.100,.034,.02),.023,.020));d=cut(d,ell(p,h+A(sg*.070,.016,-.066),(.034,.027,.038)),.008);d=cut(d,ell(p,h+A(sg*.020,-.085,-.290),(.013,.018,.044)),.006)
        return d
    g.sdf(sk,h-A(.16,.21,.35),h+A(.16,.16,.18),.0092,lambda P,N:np.where(noise(P,28,2)>1.0,bd,bn),'head',1.1);ball(g,h,(.080,.068,.092),dk,'head',.015)
    for sg in(1,-1):
        ball(g,h+A(sg*.064,.014,-.064),(.018,.016,.018),gl,'head',.007)
        t=np.linspace(0,1,26);Q=h+A(sg*.055,.095,.035)+np.stack([sg*(.72*t**.8-.16*np.sin(t*3.1)),.88*t**1.1,.30*np.sin(t*3.0)-.10*t],-1);g.tube(Q,(.046*(1-t)**.65+.006)*(1+.10*(np.arange(26)%2)),bn,'head',9,g=np.where(np.arange(26)%2,.5,0)[:,None])
        for j,L,d in((3,.26,(sg*.05,.6,-1)),(6,.32,(-sg*.4,1,-.4)),(9,.38,(sg*.9,.6,-.4)),(12,.36,(-sg*.3,1,.15)),(15,.34,(sg*1,.7,.15)),(18,.28,(-sg*.1,1,.2)),(21,.22,(sg*.9,.7,.2))):
            e=g.horn(Q[j],d,(-sg*.2,.7,0),L,.030*(1-j/34),bn,'head',10,6)
            if j in(9,15,18):
                for k in range(3):o=e[-2]+r.normal(size=3)*.045;g.sdf(lambda p_:ell(p_,o,(.060,.040,.060))-.009*noise(p_,50,k),o-.10,o+.10,.019,[ms,m3,pk][k],'head')
        for j in(5,8,11,14,17):t_=np.linspace(0,1,7);g.tube(Q[j]+np.stack([.02*np.sin(t_*5+j),-t_*(.16+.05*(j%3)),0*t_],-1),.011*(1-t_)+.002,m2 if j%2 else ms,'head',4)
    # moss hangs from him like a coat
    skip=lambda q:np.linalg.norm(q-h)<.20 or q[1]<.45 or hole(q[None])[0]<.05 or(abs(q[0])<.16 and q[2]<-.1 and q[1]>1.1)
    coat(g,f,520,(-.80,.45,-.45),(.80,1.72,.42),skip,[ms,m2,m2,ms,m3],al,lambda q:.15+.10*(q[1]>1.25),.036,lambda q:float(np.clip(.5+.5*sst(.4,1.5,q[1]),.35,1)),7)
    for i in range(40):a_=np.pi+(i/39-.5)*5.0;d=A(np.sin(a_),0,-np.cos(a_));p=c+A(d[0]*.19,.38+.03*np.cos(i),d[2]*.16-.02);t=np.linspace(0,1,8);L=r.uniform(.26,.44);g.tube(p+d*(.12*np.sin(t*2))[:,None]+A(0,-1,0)*(L*t)[:,None],.040*np.sin(np.linspace(.6,3.05,8))**.8,[ms,m2,m3][i%3],{'chest':.9,'head':.1},5,.45,tint=r.uniform(.75,1.))
    # the hill on his back
    for i in range(26):a_=r.uniform(-1.5,1.5);u=r.uniform(0,1);p=c+A(np.sin(a_)*.30*(1-.2*u),.50-.45*u**1.3,.13+.17*np.cos(a_)*(.6+.5*u));lump(g,p,(.095,.075,.085),'chest',[m2,ms,b2][i%3],9,i,None,.15)
    for i,(x,z,H,L) in enumerate(((-.20,.20,.34,1.),(.05,.27,.50,1.25),(.24,.16,.30,.9),(-.05,.12,.24,.7))): # trees
        o=c+A(x,.50,z);q=g.horn(o,(x*.6,1,.25),r.normal(size=3)*.35,H,.030*L,b1,'chest',9,7)
        for k in range(7):e=q[-1]+r.normal(size=3)*A(.075,.045,.075)*L;g.sdf(lambda p_:ell(p_,e,(.085*L,.062*L,.085*L))-.012*noise(p_,38,k),e-.14*L,e+.14*L,.026,[ms,m3,m2][k%3] if i!=1 else [pk,ms,pk][k%3],'chest')
    for i in range(8): # shelves of toadstools
        s='rl'[i%2];sg=1 if s=='r' else -1;o=J['sh'+s]+A(sg*(.10+.03*(i//2)),.14-.075*(i//2),.03*(i%3)-.03);R=.075-.008*(i//2);n=14;t=np.arange(n)*2*np.pi/n;W={'ua_'+s:.6,'chest':.4};g.grid(np.stack([o+np.stack([np.cos(t)*k_*R,0*t+y_*R,np.sin(t)*k_*R],-1) for k_,y_ in((.2,-.28),(1.,-.10),(1.06,.08),(.72,.40),(.02,.52))]),M('c8602c',0,'ffb878',.6),W,g=.25);ball(g,o-A(0,.018,0),(R*.75,.010,R*.75),am,W,.010)
    for s,sg in(('r',1),('l',-1)):
        wr,hd,el=J['wr'+s],J['hd'+s],J['el'+s];ax=nz(hd-wr);Fc=face(ax);W={'ua_'+s:.6,'chest':.4}
        for i in range(5):g.horn(J['sh'+s]+A(sg*(.02+.04*i),.13-.02*i,.05-.02*i),(sg*(.3+.3*i),1-.1*i,.35),r.normal(size=3)*.5+A(0,.4,0),.34-.04*i,.042,b1 if i%2 else b2,W,10,7,.05)
        lump(g,hd+ax*.02,(.135,.150,.135),'hd_'+s,b1,16,3,Fc,.5)
        for i in range(5):a_=i*1.257+.3;e=Fc@A(np.cos(a_),0,np.sin(a_));g.horn(hd+ax*.08+e*.085,nz(ax*1.0+e*.55),-e*1.1+ax*.2,.34,.044,b1 if i%2 else b2,'hd_'+s,11,7,.06)
        for i in range(6):a_=i*1.05;e=Fc@A(np.cos(a_),0,np.sin(a_));g.horn(el+(wr-el)*.35+e*.10,nz(e*.8-ax*.4),(0,.6,0),.18,.026,b2,'fa_'+s,8,5)
        for i in range(3):e=Fc@A(np.cos(i*2.1),0,np.sin(i*2.1));vein(g,f,el+(wr-el)*.2+e*.10,ax,10,.030,.0095,gl,al,i+5*(sg>0),0)
        an_=J['an'+s]
        for i in range(8):a_=i*.785;d=A(np.sin(a_),0,-np.cos(a_));t=np.linspace(0,1,8);g.tube(an_+d*(.05+.24*t)[:,None]+np.stack([0*t,.06-.125*t**.7+.02*np.sin(t*9+i),0*t],-1),.050*(1-t)**.7+.006,b2 if i%2 else b1,'ft_'+s,6)
    for i in range(15):a_=i*.42;d=A(np.sin(a_),0,-np.cos(a_));t=np.linspace(0,1,9);p=pe+A(d[0]*.19,.05,d[2]*.18);sd='r' if d[0]>0 else 'l';g.tube(p+d*(.07*np.sin(t*2.4))[:,None]+A(0,-1,0)*(t*r.uniform(.34,.55))[:,None],.034*(1-t)**.6+.004,[b1,m2,ms][i%3],lambda P,sd=sd:(lambda v:(1-v)[:,None]*g.W('pelvis',P)+v[:,None]*g.W('th_'+sd,P))(sst(.98,.55,P[:,1])*.8),6)
    g.save('b_forest',H_,2.6)
def b_magma():
    """second floor: a volcano that got up. The rock is only what has cooled"""
    g=person();J=g.J;c=J['che'];pe=J['pel'];h=J['hc']+A(0,-.010,-.165);r=np.random.default_rng(3)
    rk,r2,r3=M('3a3036',.15,'a88c88',.9),M('221c22',.2,'74605e',.8),M('5a4844',.1,'d0b0a0',.8);la,hot,wh=M('c03008',0,None,0,'ff4408',1.7),M('f07010',0,None,0,'ff8c18',2.4),M('ffc040',0,None,0,'ffd860',2.9);ob=M('16121c',.6,'9080b0',.9)
    f=lambda p:hulk(J,p,h,1.05,1.08,1.08,1.02);al=soft(g,.05,ALL);g.sdf(f,(-.86,-.02,-.50),(.86,1.72,.42),.0235,lambda P,N:np.where(noise(P,14,3)>1.05,hot,la),(.05,ALL),0)
    E=np.eye(3)*.01;gr=lambda q:nz(A(*[(f((q+d)[None])[0]-f((q-d)[None])[0]) for d in E]));put=[]
    for i in range(30000): # plates of cooled rock, with fire between
        q=A(r.uniform(-.82,.82),r.uniform(.05,1.70),r.uniform(-.42,.42))
        if abs(f(q[None])[0])>.12:continue
        for _ in range(4):v=gr(q);q=q-v*f(q[None])[0]*.9
        if np.linalg.norm(q-h)<.16 or any(np.linalg.norm(q-k)<.092 for k in put):continue
        put.append(q);R=face(v);n=r.integers(5,8);an=np.sort(r.uniform(0,6.28,n));k=r.uniform(.062,.076);P=np.concatenate([np.stack([np.cos(an)*k*s_,0*an+y,np.sin(an)*k*s_],-1) for s_,y in((1.,-.02),(1.02,.018),(.72,.040+.018*r.uniform()))]);g.hull(q+P@R.T,[rk,r2,rk,r3][i%4],al,.35)
        if len(put)>300:break
    # a low head like an anvil, a mouth of fire
    lump(g,h+A(0,.055,.010),(.125,.075,.130),'head',rk,16,4);lump(g,h+A(0,-.110,-.050),(.105,.045,.110),'head',r2,14,5);ball(g,h+A(0,-.030,-.020),(.100,.062,.105),wh,'head',.014)
    for i in range(7):x=(i-3)*.030;g.shard(h+A(x,.005-.004*abs(i-3),-.115+.010*abs(i-3)),.013,.050,(0,-1,-.1),ob,'head',4,seed=i);g.shard(h+A(x+.012,-.088,-.120+.010*abs(i-3)),.012,.045,(0,1,-.1),ob,'head',4,seed=i+9)
    for sg in(1,-1):
        lump(g,h+A(sg*.058,.062,-.098),(.055,.026,.045),'head',r2,9,6+sg);ball(g,h+A(sg*.052,.030,-.122),(.024,.011,.012),wh,'head',.006,rot((0,0,1),sg*.4))
        t=np.linspace(0,1,14);Q=h+A(sg*.095,.070,.02)+np.stack([sg*(.30*np.sin(t*1.9)),.44*t**1.5-.05*np.sin(t*3),-.24*np.sin(t*2.2)],-1);g.tube(Q,(.066*(1-t)**.6+.004)*(1+.10*(np.arange(14)%2)),lambda P,N,Q=Q:np.where(np.linalg.norm(P-Q[-1],axis=1)<.16,hot,ob),'head',8,g=np.where(np.arange(14)%2,.6,0)[:,None])
    # the crater between his shoulders
    o=c+A(0,.29,.205);n=18;t=np.arange(n)*2*np.pi/n;j_=1+.12*np.sin(t*5+1)+.08*np.sin(t*3);T=rot((1,0,0),.72);cone=lambda k,y,jj=1.:o+np.stack([np.cos(t)*k*(1+(j_-1)*jj),0*t+y,np.sin(t)*k*(1+(j_-1)*jj)*.92],-1)@T.T
    g.grid(np.stack([cone(.370,-.12),cone(.315,.03),cone(.255,.13),cone(.215,.195,1.8),cone(.175,.200,1.8),cone(.140,.12)]),lambda P,N:np.where(noise(P*A(1,.35,1),20,4)>.75,la,np.where(noise(P,14,2)>.4,r2,rk)),'chest',g=.35);g.grid(np.stack([cone(.160,.145,1.),cone(.07,.16,0),cone(.004,.16,0)]),wh,'chest',inside=o-A(0,.3,0))
    for i in range(9):an=i*.70;q=o+T@A(np.cos(an)*.185,.20,np.sin(an)*.17);d=nz(T@A(np.cos(an),-.9,np.sin(an)));t_=np.linspace(0,1,8);g.tube(q+d*(t_*r.uniform(.20,.36))[:,None]+r.normal(size=3)*.02*np.sin(t_*6)[:,None],.022*(1-t_*.6),hot if i%2 else wh,'chest',6)
    for i in range(12):an=i*2.4;k=r.uniform(.1,.55);v=o+T@A(np.cos(an)*(.10+.22*k),.30+.45*k,np.sin(an)*(.10+.2*k));lump(g,v,(.030*(1.2-k),)*3,'chest',[hot,r2,wh][i%3],8,i)
    for s,sg in(('r',1),('l',-1)):
        W={'ua_'+s:.55,'chest':.45};sh=J['sh'+s]
        for i in range(5):g.shard(sh+A(sg*(.0+.055*i),.12-.022*i,.05-.02*i),.062-.006*i,.38-.045*i,(sg*(.25+.32*i),1,.25),[ob,r2,hot,ob,r2][i],W,6,seed=i,g=.35)
        lump(g,sh+A(sg*.075,.075,.0),(.165,.105,.165),W,rk,16,2)
        wr,hd,el=J['wr'+s],J['hd'+s],J['el'+s];ax=nz(hd-wr);Fc=face(ax);lump(g,hd+ax*.04,(.185,.190,.185),'hd_'+s,r2,18,7,Fc,.4);lump(g,wr-ax*.03,(.150,.090,.150),'fa_'+s,rk,14,8,Fc,.35)
        for i in range(4):e=Fc@A(np.cos(i*1.57+.8),0,np.sin(i*1.57+.8));lump(g,hd+ax*.17+e*.085,(.070,.065,.070),'hd_'+s,rk if i%2 else r3,10,i)
        for i in range(5):an=i*1.257;e=Fc@A(np.cos(an),0,np.sin(an));g.tube([hd+ax*.18+e*.03,hd+ax*.12+e*.150,hd-ax*.02+e*.188,hd-ax*.12+e*.165],[.006,.017,.017,.005],hot if i%2 else wh,'hd_'+s,5)
        for i in range(4):an=i*1.57+.4;e=Fc@A(np.cos(an),0,np.sin(an));g.shard(el+(wr-el)*.5+e*.10,.040,.22,nz(e-ax*.6),ob,'fa_'+s,5,seed=i,g=.35)
        an_=J['an'+s]+A(sg*.02,0,0);lump(g,an_+A(0,-.035,-.045),(.120,.060,.165),'ft_'+s,rk,16,9)
        for i in range(3):lump(g,an_+A((i-1)*.065,-.045,-.195),(.040,.035,.045),'ft_'+s,ob,9,i)
    g.save('b_lava',H_,3.1)
def b_train():
    """the last train itself: it waited so long for its passengers that it stood up to look for them"""
    g=person();J=g.J;c=J['che'];pe=J['pel'];r=np.random.default_rng(2)
    nv,n2,dk=M('24407c',.5,'8cb4ff',.9),M('16264c',.5,'5c84d8',.8),M('10121c',.5,'5c6c94',.8);br,b2=M('d09a3c',.95,'fff0b0',.9),M('8c5c24',.9,'e8b868',.8);st=M('7c8cac',.85,'f0f8ff',.9);gl,wh=M('1080d0',0,None,0,'38c8ff',2.6),M('80d0ff',0,None,0,'c0f0ff',3.2);rd=M('c01818',.2,'ff7060',.8);rg=M('c01010',0,None,0,'ff2818',2.8);iv=M('ece4cc',0,'fffbe8',.4);co=M('182448',0,'5074c0',.5)
    def drum(a,b,prof,m,w,n=26,g_=0.):
        a=A(*a);b=A(*b);d=b-a;F_c=face(d);t=np.arange(n)*2*np.pi/n;g.grid(np.stack([a+d*k+(np.cos(t)[:,None]*F_c[:,0]+np.sin(t)[:,None]*F_c[:,2])*q for k,q in prof]),m,w,g=g_)
    def wheel(o,ax,R,w,m=nv,spokes=8):
        ax=nz(A(*ax));F_c=face(ax);ring(g,o,R,R*.13,m,w,ax=ax,sides=8,seg=30);ring(g,o,R*1.10,R*.045,br,w,ax=ax,sides=6,seg=30);drum(o-ax*R*.16,o+ax*R*.22,((0,.02),(.02,R*.30),(.8,R*.27),(.86,R*.20),(1,.004)),br,w,16)
        for i in range(spokes):a_=i*2*np.pi/spokes;e=F_c[:,0]*np.cos(a_)+F_c[:,2]*np.sin(a_);g.tube([o+e*R*.2,o+e*R*.95],[R*.070,R*.050],st,w,5)
    # the boiler is his breast: its door looks forward
    o=c+A(0,.130,.0);drum(o+A(0,0,.26),o+A(0,0,-.30),((0,.01),(.0,.20),(.06,.245),(.30,.255),(.32,.268),(.36,.268),(.38,.255),(.70,.255),(.72,.268),(.76,.268),(.78,.255),(.90,.250),(.94,.232),(.96,.01)),nv,'chest',34,.15)
    for z in(-.10,.075):ring(g,o+A(0,0,z),.262,.014,br,'chest',ax=(0,0,1),seg=34)
    f_=o+A(0,0,-.285);drum(f_,f_+A(0,0,-.045),((0,.01),(0,.195),(.5,.205),(.8,.185),(1,.150),(1.05,.004)),n2,'chest',30,.3);ring(g,f_+A(0,0,-.020),.205,.013,br,'chest',ax=(0,0,1),seg=30)
    drum(f_+A(0,.0,-.040),f_+A(0,.0,-.125),((0,.01),(0,.085),(.7,.105),(1,.108),(1.02,.085)),br,'chest',22,.4);ball(g,f_+A(0,0,-.112),(.084,.084,.028),wh,'chest',.013) # the lamp
    for i in range(12):a_=i*np.pi/6;ball(g,f_+A(np.cos(a_)*.170,np.sin(a_)*.170,-.045),(.0135,)*3,br,'chest',.0085)
    for sg in(1,-1):drum(f_+A(sg*.150,-.165,.03),f_+A(sg*.150,-.165,-.10),((0,.03),(.6,.03),(.62,.052),(.95,.056),(1,.01)),st,'chest',14)
    for i in range(9): # the cow-catcher hangs before his belly
        x=(i-4)/4;g.hull(np.array([[x*.20+q*.013,pe[1]+.17,-.235+z] for q in(-1,1) for z in(0,.024)]+[[x*.27+q*.012,pe[1]-.19+.09*abs(x),-.335+.13*abs(x)+z] for q in(-1,1) for z in(0,.022)]),rd if i%2 else st,'pelvis',.5)
    g.tube([pe+A(-.27,-.105,-.215),pe+A(-.13,-.150,-.300),pe+A(0,-.185,-.335),pe+A(.13,-.150,-.300),pe+A(.27,-.105,-.215)],.018,br,'pelvis',7);stone(g,pe+A(0,.03,0),(.185,.085,.150),'pelvis',n2,None,1,.12,.4)
    # chimneys, dome and whistle on his back, and the ghost of steam
    for x,H,R in((-.135,.42,.070),(.135,.42,.070)):q=o+A(x,.21,.10);drum(q,q+A(x*.35,H,.10),((0,R*1.25),(.06,R*1.2),(.12,R*.92),(.74,R*.92),(.78,R*1.3),(.94,R*1.45),(1,R*1.4),(1.0,R*.95),(.86,R*.85)),dk,'chest',18,.3);ring(g,q+A(x*.35,H,.10)*.80,R*1.32,.012,br,'chest',ax=(x*.35,H,.10),seg=20);ball(g,q+A(x*.35,H,.10)*.95,(R*.9,.02,R*.9),gl,'chest',.012)
    for i in range(16):sg=(-1)**i;k=i/15;p=o+A(sg*.18+.10*np.sin(i*2.1),.66+.50*k,.22+.16*k);t=np.linspace(0,1,7);g.tube(p+np.stack([.05*np.sin(t*4+i),t*.20,.05*t],-1),(.055+.02*np.sin(i))*(1-k*.5)*np.sin(np.linspace(.3,3.0,7)),gl if i%3 else wh,'chest',6)
    drum(o+A(0,.22,.04),o+A(0,.38,.05),((0,.085),(.1,.085),(.6,.078),(.85,.05),(1,.01)),br,'chest',18,.3)
    # the head: the clock that never came round, under the cap of his rank
    h=J['hc']+A(0,.075,-.075);g.tube([J['nec']-A(0,.08,0),h+A(0,-.05,.03)],[.085,.070],dk,{'chest':.4,'head':.6},12);drum(h+A(0,0,.09),h+A(0,0,-.085),((0,.01),(.05,.10),(.18,.150),(.80,.160),(.92,.168),(1,.150)),br,'head',30,.3)
    t=np.arange(30)*2*np.pi/30;g.grid(np.stack([h+np.stack([np.cos(t)*q,np.sin(t)*q,0*t-.0835],-1) for q in(.148,.003)]),iv,'head',inside=h)
    for i in range(12):a_=i*np.pi/6;d=A(np.sin(a_),np.cos(a_),0);L=.020 if i%3 else .034;g.tube([h+d*.140+A(0,0,-.088),h+d*(.140-L)+A(0,0,-.088)],.0055 if i%3 else .009,dk,'head',4)
    for a_,L in((-.62,.100),(.62,.100)):d=A(np.sin(a_),np.cos(a_),0);g.tube([h+A(0,-.030,-.094),h+A(0,-.030,-.094)+d*L],[.013,.003],dk,'head',4)
    for sg in(1,-1):ball(g,h+A(sg*.056,.020,-.090),(.030,.014,.012),rg,'head',.0068,rot((0,0,1),sg*.40))
    q=np.linspace(-1,1,13);g.tube(np.stack([h[0]+q*.080,h[1]-.070+.020*np.cos(q*12.5),0*q+h[2]-.092],-1),.0060,rg,'head',5)
    cap_(g,h+A(0,.085,.030),co,br,dk,br,1.42,-.06)
    for s,sg in(('r',1),('l',-1)):
        W={'ua_'+s:.6,'chest':.4};sh,el,wr,hd=J['sh'+s],J['el'+s],J['wr'+s],J['hd'+s];wheel(sh+A(sg*.125,.035,.0),(sg*1,.18,-.12),.225,W);stone(g,sh+A(sg*.02,.02,0),(.110,.095,.110),W,n2,None,3)
        q=sh+A(sg*.06,.255,.0);drum(q-A(0,.06,0),q+A(0,.10,0),((0,.045),(.2,.060),(.75,.060),(.85,.075),(1,.01)),dk,W,14);[ball(g,q+A(np.sin(a_)*.052,.02,-np.cos(a_)*.052),(.032,.036,.022),rg if s=='r' else gl,W,.010,face((np.sin(a_),0,-np.cos(a_)))@rot((1,0,0),np.pi/2)) for a_ in(0,sg*1.57)]
        for a_,b_,bn,R in((sh,el,'ua_',.078),(el,wr,'fa_',.092)):
            drum(a_+(b_-a_)*.10,a_+(b_-a_)*.92,((0,.02),(0,R*.80),(.12,R),(.30,R),(.33,R*1.15),(.42,R*1.15),(.45,R),(.86,R),(.90,R*1.18),(1,R*1.1),(1,.02)),nv if bn=='ua_' else n2,bn+s,18,.25);D_=face(nz(b_-a_))
            for k in(.375,.95):ring(g,a_+(b_-a_)*(.10+.82*k),R*1.16,.0105,br,bn+s,ax=b_-a_,seg=20)
            for e in(D_[:,0],-D_[:,0]):g.tube([a_+(b_-a_)*.12+e*R*1.35,a_+(b_-a_)*.60+e*R*1.35],.017,st,bn+s,7);g.tube([a_+(b_-a_)*.50+e*R*1.35,a_+(b_-a_)*.98+e*R*1.2],.010,br,bn+s,6)
        ball(g,el,(.080,)*3,b2,'fa_'+s,.017);ax=nz(hd-wr);Fc=face(ax);wheel(wr+ax*.03,ax,.120,'hd_'+s,dk,6);stone(g,hd+ax*.055,(.095,.090,.080),'hd_'+s,n2,Fc,4,.2,.4)
        for i in range(4):
            x=(i-1.5)*.048;q0=hd+ax*.13+Fc[:,0]*x
            for j in range(3):stone(g,q0+ax*(.022+.036*j)-Fc[:,2]*(.016*j*j-.03),(.0195,.021,.026),'hd_'+s,[st,br,st][j],Fc,i+j,.2,.5)
        kn,hp,an_=J['kn'+s],J['hp'+s],J['an'+s]
        for a_,b_,bn,R in((hp+A(sg*.03,0,0),kn,'th_',.098),(kn,an_,'sn_',.088)):D_=face(nz(b_-a_));stone(g,(a_+b_)/2,(R,np.linalg.norm(b_-a_)*.40,R),bn+s,nv if bn=='th_' else n2,D_,5,.12,.4);[g.tube([a_+(b_-a_)*.05+D_[:,0]*x*R*1.1,a_+(b_-a_)*.95+D_[:,0]*x*R*1.1],.020,st,bn+s,6) for x in(1,-1)]
        wheel(kn+A(sg*.085,.0,-.01),(sg*1,0,0),.125,'sn_'+s,dk,6);ball(g,kn+A(0,0,-.075),(.062,)*3,br,'sn_'+s,.014)
        stone(g,an_+A(0,-.040,-.055),(.095,.048,.165),'ft_'+s,dk,None,6,.16,.5);g.tube([an_+A(-.09,-.03,-.225),an_+A(.09,-.03,-.225)],.026,br,'ft_'+s,8)
    # coat tails of old carriages: plates with lit windows
    for i in range(7):
        a_=np.pi+(i-3)*.42;d=A(np.sin(a_),0,-np.cos(a_));R=face(d)@rot((1,0,0),np.pi/2);sd='r' if d[0]>0 else 'l'
        for j in range(3):q=pe+A(d[0]*(.20+.035*j),.02-.155*j,-0.+d[2]*(.18+.045*j));w={'pelvis':1-.28*j,'th_'+sd:.28*j} if j else 'pelvis';Q=np.stack([np.cross((0,1,0),d),A(0,1,0),d],1);stone(g,q,(.066,.070,.012),w,co if (i+j)%2 else nv,Q,i+j,.1,.5);g.hull(q+(np.array([[x,y,z] for x in(-.036,.036) for y in(-.026,.030) for z in(.010,.016)])@Q.T),wh if (i*3+j)%4 else gl,w,0)
    # the signal he still guards, tall as a mast
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3];g.tube([T(0,y,0) for y in(-.62,-.58,.2,1.08)],[.006,.021,.021,.017],st,'weapon',9)
    for y in(-.30,.10,.50):g.tube([T(0,y-.012,0),T(0,y+.012,0)],.028,br,'weapon',10)
    z=B[:3,2];q=T(0,.98,0);ring(g,q,.195,.030,dk,'weapon',ax=z,sides=8,seg=30);ring(g,q,.232,.014,br,'weapon',ax=z,sides=6,seg=30);ball(g,q,(.150,.150,.050),rg,'weapon',.020,np.stack([nz(B[:3,0]),nz(B[:3,1]),nz(B[:3,2])],1))
    for sg in(1,-1):
        P=np.array([T(sg*x,y,z_) for x,y,z_ in((.20,.86,.02),(.20,.86,-.02),(.20,1.10,.02),(.20,1.10,-.02),(.42,.80,0),(.50,.98,0),(.42,1.17,0))]);g.hull(P,st if sg>0 else rd,'weapon',.6)
    g.shard(T(0,1.18,0),.032,.26,B[:3,1],gl,'weapon',5,seed=1);g.save('b_station',H_,2.75)
def petal(g,p,out,up,L,wd,m,w,curl=.5,g_=.8,n=7,rows=8,back=None,cup=.35):
    """one petal: grows from p along up, opens towards out"""
    out=nz(A(*out));up=nz(A(*up)-out*(A(*up)@out));sd=np.cross(up,out);u,v=np.meshgrid(np.linspace(-1,1,n),np.linspace(0,1,rows));wv=wd*np.sin(np.pi*np.clip(v*.80+.17,0,1))**.75*(1+.06*np.sin(v*9));y=L*np.sin(v*1.35)/np.sin(1.35);z=L*curl*v**2.2-wd*cup*u*u*np.sin(np.pi*np.clip(v+.05,0,1))
    P=A(*p)+sd*(u*wv)[...,None]+up*y[...,None]+out*z[...,None]
    for k in(1,-1):g.grid(P+out*k*.004,(m if k>0 or back is None else back),w,closed=False,g=np.where((v>.90)|(np.abs(u)>.95),g_,.08),tint=np.clip(.55+.45*v,0,1).ravel(),inside=A(*p)-out*k*.9+up*L*.4)
def b_rose():
    """the queen of the black roses has grown into her own garden: the rose she sits in walks on thorns"""
    g=base(monsters.b_tale);J=g.J;c=J['che'];pe=J['pel'];r=np.random.default_rng(5)
    bk,b2,r1,r2=M('241028',.1,'b04880',.9),M('3c1430',.1,'e0609c',.9),M('7c1038',0,'ff80a8',.9),M('4a0a2c',0,'e04c80',.9);v1,v2=M('2c1c2c',.1,'a05080',.7),M('1c281c',0,'6c8c5c',.6);th,go=M('d8b468',.9,'fff4cc',.8),M('d8a03c',.95,'fff4b8',.9);pk,hp=M('d01878',0,None,0,'ff3ca0',2.4),M('ff80c0',0,None,0,'ffb0e0',2.6)
    WP=lambda P:(lambda k,u:np.stack([1-k,k*u,k*(1-u)],1)@np.eye(len(g.bones))[[g.bones.index(b) for b in('pelvis','th_r','th_l')]])(sst(1.0,.35,P[:,1])*.35,sst(-.15,.15,P[:,0]))
    # the rose: rows of petals that fall over each other down to the ground
    for row,(n,y,R,L,wd,op) in enumerate(((7,.10,.135,.36,.150,.42),(9,.05,.165,.50,.175,.62),(11,.00,.185,.64,.195,.85),(12,-.04,.195,.80,.205,1.12))):
        for i in range(n):a_=2*np.pi*(i+.5*(row%2))/n;d=A(np.sin(a_),0,-np.cos(a_));up=nz(A(0,-1,0)+d*op*.62);petal(g,pe+d*R*A(1,1,.9)+A(0,y,0),nz(d+A(0,.45,0)),up,L*r.uniform(.92,1.08),wd,[r1,bk,r2,bk][row] if i%3 else [r2,b2,bk,b2][row],WP,.30,back=pk if row==3 else r1)
    ring(g,pe+A(0,.115,0),.150,.024,go,'pelvis',ax=(0,1,0),seg=30)
    for i in range(9):a_=2*np.pi*i/9;d=A(np.sin(a_),0,-np.cos(a_));g.shard(pe+d*.158+A(0,.10,0),.021,.095,(d[0]*.3,-1,d[2]*.3),pk if i%2 else go,'pelvis',5,seed=i)
    # thorned roots it walks on
    for i in range(10):
        a_=2*np.pi*(i+.5)/10;d=A(np.sin(a_),0,-np.cos(a_));sd='r' if d[0]>0 else 'l';t=np.linspace(0,1,20);Q=pe+A(0,-.12,0)+d*(.16+.66*t)[:,None]+A(0,1,0)*(.30*np.sin(t*2.75)-.86*t**2.0)[:,None]+np.cross(d,(0,1,0))*(.06*np.sin(t*8+i)*t)[:,None]
        W=lambda P,sd=sd:np.stack([1-(k:=sst(.95,.35,P[:,1])*.55),k],1)@np.eye(len(g.bones))[[g.bones.index('pelvis'),g.bones.index('th_'+sd)]]
        vine(g,Q,.042*(1-t)**.55+.006,v1 if i%2 else v2,th,W,i,.075,.070);rose(g,Q[8]+A(0,.03,0),d+A(0,1.2,0),.062,r1,r2,W,i+30) if i%2 else None
    # behind her stands the window of a chapel, made of petals and thorns
    s_=c+A(0,.33,.185)
    for row,(n,R,L,wd) in enumerate(((13,.20,.52,.105),(12,.16,.36,.095))):
        for i in range(n):a_=(i-(n-1)/2)*(.335 if row==0 else .33);d=A(np.sin(a_),np.cos(a_),.10-.05*row);petal(g,s_+d*R+A(0,0,.03-.04*row),(0,.10,-1),d,L*(1-.035*abs(i-(n-1)/2)),wd,[bk,r2][row] if i%2 else [b2,r1][row],'chest',.10,.9,back=v1,cup=.20)
    ring(g,s_+A(0,.02,-.035),.205,.020,go,'chest',ax=(0,.05,1),seg=34)
    for i in range(16):a_=i*2*np.pi/16;d=A(np.sin(a_),np.cos(a_),0);g.shard(s_+d*.212+A(0,.02,-.04),.018,.115 if i%2 else .19,d,go if i%2 else hp,'chest',4,seed=i,g=.4)
    for sg in(1,-1):
        for k in range(4):
            a_=.95+.36*k;t=np.linspace(0,1,26);d=A(sg*np.sin(a_),np.cos(a_),.28);L=1.05-.12*k;Q=c+A(sg*.07,.22-.05*k,.15)+d*(t*L)[:,None]+A(0,-1,0)*(.34*t**2.3*L)[:,None]+np.cross(d,(0,0,1))*(.07*np.sin(t*7+k)*t)[:,None];vine(g,Q,.032*(1-t)**.6+.005,v1,th,'chest',k+5,.065,.060)
            for j in(9,16,22):rose(g,Q[j],d+A(0,.3,-1.),.074-.012*(j//9),r1 if (j+k)%2 else bk,r2,'chest',k*3+j)
            g.shard(Q[-1]-d*.02,.017,.16,d,hp,'chest',4,seed=k)
    g.save('b_tale',H_,2.25)
def b_iron():
    """first floor: the gate itself put its armour on. What burns behind the bars is what it was built to keep in"""
    g=base(lambda:monsters.recast('x','guard',1.,B_));J=g.J;c=J['che'];pe=J['pel'];h=J['hc'];r=np.random.default_rng(6)
    ir,i2,i3=M('4e4450',.7,'a88c84',.5),M('2c2630',.7,'80686c',.5),M('6c5650',.6,'c09880',.5);br=M('b87838',.95,'ffe0a0',.9);la,hot=M('d03808',0,None,0,'ff5410',2.1),M('ff9020',0,None,0,'ffb038',2.8);rd=M('781820',0,'e05848',.6)
    # his back is a tower gate: two round towers, a pointed arch, the portcullis with fire behind it
    o=c+A(0,-.02,.255)
    P=[A(sg*.205,y,0) for sg,y in((1,-.12),(1,.30))]+[A(.205*np.cos(a),.30+.30*np.sin(a),0) for a in np.linspace(.12,np.pi-.12,9)]+[A(-.205,y,0) for y in(.30,-.12)]
    g.tube(np.array(P)+o,.046,ir,'chest',7,.8);g.grid(np.stack([np.array(P)*A(.92,.95,1)+o+A(0,0,.012),np.array([[q[0]*.02,.22,0] for q in P])+o+A(0,0,.012)]),la,'chest',closed=False,inside=o-A(0,0,.6));g.grid(np.stack([np.array(P)*A(.92,.95,1)+o+A(0,0,.020),np.array([[q[0]*.02,.22,0] for q in P])+o+A(0,0,.020)]),hot,'chest',closed=False,inside=o+A(0,0,.6)*-1+A(0,0,2))
    for i in range(6):x=(i-2.5)*.066;top=.30+.30*np.sqrt(max(0,1-(x/.205)**2));g.tube([o+A(x,-.20,.035),o+A(x,top,.035)],.0135,i2,'chest',5);g.shard(o+A(x,-.19,.035),.016,.085,(0,-1,0),i3,'chest',4,seed=i)
    for y in(-.05,.10,.25,.40):g.tube([o+A(-.185,y,.035),o+A(.185,y,.035)],.0120,i2,'chest',5)
    for sg in(1,-1):
        q=o+A(sg*.285,-.18,.0);n=16;t=np.arange(n)*2*np.pi/n;R=lambda k,y:q+np.stack([np.cos(t)*k,0*t+y,np.sin(t)*k],-1);g.grid(np.stack([R(.075,-.03),R(.092,.0),R(.082,.06),R(.078,.66),R(.105,.71),R(.108,.80),R(.080,.80)]),i2,'chest',g=.3)
        for i in range(8):a_=i*.785;stone(g,q+A(np.cos(a_)*.092,.83,np.sin(a_)*.092),(.022,.036,.018),'chest',ir,rot((0,1,0),-a_+np.pi/2),i)
        g.grid(np.stack([R(.085,.80),R(.060,.93),R(.030,1.08),R(.003,1.22)]),rd,'chest',g=.3);g.shard(q+A(0,1.19,0),.016,.12,(0,1,0),hot,'chest',4)
        for y in(.18,.36,.54):g.hull(q+A(0,y,0)+np.array([[x,y_,z] for x in(-.014,.014) for y_ in(-.036,.036) for z in(.070,.092)]),hot,'chest',0)
        s='r' if sg>0 else 'l';W={'ua_'+s:.6,'chest':.4};sh=J['sh'+s]
        for j in range(4):stone(g,sh+A(sg*(.05+.052*j),.105-.050*j,.0),(.092-.006*j,.032,.150-.012*j),W,[ir,i2,ir,i3][j],rot((0,0,1),-sg*(.25+.26*j)),j,.16,.15)
        for i in range(4):g.horn(sh+A(sg*(.04+.055*i),.145-.045*i,.0),(sg*(.35+.35*i),1,0),(sg*.1,.6,0),.30-.04*i,.036,i2,W,9,6,.06)
        for i in range(5):a_=(i-2)*.5;ball(g,sh+A(sg*.105,.10,.0)+A(0,-.02*abs(i-2),np.sin(a_)*.13),(.017,)*3,br,W,.009)
        el,wr,hd=J['el'+s],J['wr'+s],J['hd'+s];ax=nz(wr-el);Fc=face(ax);n=14;t=np.arange(n)*2*np.pi/n;g.grid(np.stack([el+(wr-el)*k+(np.cos(t)[:,None]*Fc[:,0]+np.sin(t)[:,None]*Fc[:,2])*q_ for k,q_ in((.05,.060),(.08,.105),(.20,.098),(.55,.078),(.92,.090),(.96,.070))]),ir,'fa_'+s,g=.4)
        for k,q_ in((.08,.104),(.92,.088)):ring(g,el+(wr-el)*k,q_,.012,br,'fa_'+s,ax=ax,seg=18)
        for i in range(4):e=Fc@A(np.cos(i*1.57),0,np.sin(i*1.57));g.shard(el+(wr-el)*.5+e*.080,.024,.13,nz(e-ax*.5),i2,'fa_'+s,5,seed=i,g=.4)
        t_=np.linspace(0,1,24) # a chain hangs from the shoulder
        for i in range(12):k=i/11;q_=sh+A(sg*.10,.02,.16)+A(sg*.10*np.sin(k*3.1),-.62*k,.06*np.sin(k*3.1));ring(g,q_,.026,.0085,i3,{'chest':1-.6*k,'pelvis':.6*k},ax=(1,0,0) if i%2 else (0,0,1),sides=5,seg=10)
        kn=J['kn'+s];stone(g,kn+A(0,.01,-.060),(.066,.080,.040),'sn_'+s,ir,rot((1,0,0),-.15),4,.22,.6);g.shard(kn+A(0,.03,-.085),.026,.16,(0,.6,-1),i2,'sn_'+s,5,seed=2,g=.4)
    # the crown of battlements and the great horns
    for i in range(9):a_=(i-4)*.40;d=A(np.sin(a_),0,-np.cos(a_));g.shard(h+A(d[0]*.105,.085,d[2]*.110),.021,.17-.018*abs(i-4),(d[0]*.45,1,d[2]*.35),br if i%2 else i2,'head',5,seed=i,g=.5)
    for sg in(1,-1):t=np.linspace(0,1,16);Q=h+A(sg*.090,.060,.01)+np.stack([sg*(.36*np.sin(t*2.0)),.40*t**1.6-.07*np.sin(t*3),-.22*np.sin(t*2.4)],-1);g.tube(Q,(.048*(1-t)**.6+.004)*(1+.12*(np.arange(16)%2)),i2,'head',8,g=np.where(np.arange(16)%2,.7,0)[:,None]);g.shard(Q[-1]-A(0,.02,0),.012,.10,(0,1,0),hot,'head',4)
    al=soft(g,.05,ALL);rags(g,rd,1.03,.22,.170,.40,13,6,.7,z=.03);rags(g,i2,1.05,.55,.160,.28,9,7,.7,z=.02)
    for i in range(9):x=(i-4)*.040;stone(g,pe+A(x,-.03-.012*(4-abs(i-4)),-.150+.010*abs(i-4)),(.017,.085+.012*(4-abs(i-4)),.012),'pelvis',ir if i%2 else br,rot((1,0,0),-.12),i,.14,.6)
    lump(g,c+A(0,.17,-.165),(.075,.080,.035),'chest',hot,12,3);ring(g,c+A(0,.17,-.170),.088,.020,br,'chest',ax=(0,0,1),seg=24)
    for i in range(8):a_=i*.785;d=A(np.sin(a_),np.cos(a_),0);g.shard(c+A(0,.17,-.170)+d*.090,.018,.10,d+A(0,0,-.2),i2,'chest',4,seed=i,g=.4)
    g.save('b_gate',H_,2.35)
def shade_():
    """the blood shadow: a hunter in feathers of night; only the mask and the blades are ever seen"""
    g=base(lambda:monsters.recast('x','stalker',1.));J=g.J;c=J['che'];pe=J['pel'];h=J['hc'];r=np.random.default_rng(8)
    nt,n2,cr=M('3a2236',.1,'b01c30',.5),M('241630',.1,'7c2038',.5),M('a01424',0,'ff3444',.5);bn=M('ece0d4',0,'ffffff',.5);gl,hp=M('e01028',0,None,0,'ff2840',2.6),M('ff6070',0,None,0,'ff98a0',2.4);st=M('9ca4bc',.95,'ffffff',.8);go=M('c89040',.95,'ffe8a8',.8)
    # a mask of a bird of prey
    g.sdf(lambda p:np.maximum(np.abs(smin(.02,ell(p,h+A(0,.005,-.004),(.092,.122,.112)),cap(p,h+A(0,-.005,-.095),h+A(0,-.085,-.190),.034,.006)))-.007,p[...,2]-h[2]+.018),h-A(.12,.15,.22),h+A(.12,.15,.02),.0075,bn,'head',1.2)
    for sg in(1,-1):
        g.tube([h+A(sg*.012,.004,-.118),h+A(sg*.040,.020,-.112),h+A(sg*.078,.052,-.070)],[.006,.0135,.004],gl,'head',6,.8);g.tube([h+A(sg*.040,-.012,-.110),h+A(sg*.046,-.075,-.085)],[.0065,.001],cr,'head',4)
        for i in range(6):a_=.35+.24*i;d=A(sg*np.sin(a_)*.8,np.cos(a_)*.9,.55);p=h+A(sg*(.075+.005*i),.090-.028*i,-.02);petal(g,p,(sg*.4,.1,-1),d,.30-.03*i,.034,[cr,nt,n2][i%3],'head',.10,.8,5,5,cup=.2)
    for i in range(3):petal(g,h+A((i-1)*.030,.110,-.03),(0,.2,-1),((i-1)*.35,1,.45),.32-.05*abs(i-1),.034,cr if i==1 else nt,'head',.12,.9,5,5,cup=.2)
    # a cloak of feathers, longest behind; its tips still burn
    for row in range(4):
        n=(9,11,12,12)[row]
        for i in range(n):
            u=i/(n-1)*2-1;a_=np.pi+u*(2.05-.22*row);d=A(np.sin(a_),0,-np.cos(a_));y=c[1]+.34-.135*row-.05*(1-abs(u))*0;R=.150+.040*row;L=(.26,.36,.48,.62)[row]*r.uniform(.88,1.12);p=A(d[0]*R*1.15,y,c[2]+.02+d[2]*R)
            W=(lambda P:(lambda k:np.stack([1-k,k],1)@np.eye(len(g.bones))[[g.bones.index('chest'),g.bones.index('pelvis')]])(sst(1.25,.85,P[:,1])*.8));petal(g,p,nz(d+A(0,.4,0)),nz(A(0,-1,0)+d*(.30+.10*row)),L,.050+.006*row,[nt,n2,nt,cr][(i+row)%4],W,.10,.9,5,6,back=cr,cup=.25)
            if row==3 and i%2:g.shard(p+nz(A(0,-1,0)+d*.60)*L*.93,.011,.10,A(d[0]*.6,-1,d[2]*.6),hp,W,4,seed=i)
    for s,sg in(('r',1),('l',-1)):
        W={'ua_'+s:.6,'chest':.4}
        for i in range(7):a_=.25+.26*i;petal(g,J['sh'+s]+A(sg*.03,.055,.02*(i%3)-.02),(sg*.3,.6,-.5),(sg*np.sin(a_),np.cos(a_)*.8,.40),.30-.02*i,.044,[cr,nt,n2][i%3],W,.12,.9,5,6,cup=.22)
        el,wr=J['el'+s],J['wr'+s]
        for j in range(4):petal(g,el+(wr-el)*(.15+.2*j),(sg*.4,.4,-.7),nz(-(wr-el)*2+A(sg*.6,.35,.4)),.19-.02*j,.028,cr if j%2 else nt,'fa_'+s,.10,.8,5,5,cup=.2)
        B=g.B['weapon' if s=='r' else 'hd_l'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3];bn_='weapon' if s=='r' else 'hd_l' # blades like a new moon
        t=np.linspace(-1.05,1.35,22);Q=np.array([[.04+.36*(1-np.cos(k))*-1+.10,.34+.42*np.sin(k*.95),0] for k in t]);wd=.062*np.maximum(np.sin((t+1.05)/2.4*np.pi),0)**.6+.002;N_=nz(np.gradient(Q,axis=0));N_=np.stack([N_[:,1],-N_[:,0],0*t],-1);G_=np.stack([np.array([T(*q) for q in Q+N_*(wd*k)[:,None]+A(0,0,z)]) for k,z in((0,.010),(1,0),(0,-.010),(-.35,0))],1);g.grid(G_,st,bn_,g=np.array([.2,1,.2,.5])[None]);g.tube([T(*q) for q in Q[2:-1]+A(0,0,.0)-N_[2:-1]*.012],.0075,gl,bn_,5)
    lump(g,c+A(0,.20,-.130),(.034,.044,.022),'chest',gl,9,3);ring(g,c+A(0,.20,-.135),.044,.010,go,'chest',ax=(0,0,1),seg=18);ring(g,pe+A(0,.07,0),.140,.013,go,'pelvis',ax=(0,1,0),seg=24)
    g.save('stalker',(11000,5200,2400,1000),1.08)
def wisp():
    """the ghost of a court magician: his books still read themselves"""
    g=base(lambda:monsters.recast('x','witch',1.));J=g.J;c=J['che'];pe=J['pel'];h=J['hc'];r=np.random.default_rng(9)
    cl,c2,c3=M('2f6a64',0,'80f0c0',.6),M('1c4048',0,'50c0a0',.6),M('74c4a4',0,'d0ffe8',.6);bn=M('e4e0c8',0,'fffff0',.6);go=M('d0a040',.95,'fff0b0',.9);gl,hp=M('10c070',0,None,0,'30ffa0',2.5),M('90ffc0',0,None,0,'c8ffe0',2.8);pg=M('f0e4c4',0,'ffffff',.3);le=M('5c2c5c',.1,'d080c8',.7)
    # antlers of candles, a wide collar, a halo of signs
    for sg in(1,-1):
        t=np.linspace(0,1,15);Q=h+A(sg*.055,.105,.0)+np.stack([sg*(.34*t**.9),.40*t-.08*np.sin(t*3.1),.10*np.sin(t*3)],-1);g.tube(Q,.021*(1-t)**.6+.004,bn,'head',7,g=np.where(np.arange(15)%2,.6,0)[:,None])
        for j,L in((4,.10),(7,.13),(10,.12),(13,.09)):g.tube([Q[j],Q[j]+A(sg*.02,L*.6,-.02),Q[j]+A(sg*.02,L,-.02)],[.012,.0105,.010],bn,'head',6);g.horn(Q[j]+A(sg*.02,L,-.02),(0,1,0),(.1,.3,0),.075,.015,hp if j%2 else gl,'head',6,5)
        ball(g,h+A(sg*.034,.005,-.092),(.019,.013,.014),hp,'head',.006,rot((0,0,1),sg*.35))
    for i in range(9):a_=np.pi+(i-4)*.36;d=A(np.sin(a_),0,-np.cos(a_));petal(g,c+A(d[0]*.11,.27,d[2]*.09+.02),nz(-d+A(0,.25,0)),nz(A(0,1,0)+d*.55),.27-.015*abs(i-4),.066,cl if i%2 else c2,'chest',-.05,.9,5,6,back=c3,cup=.2)
    s_=c+A(0,.40,.21);ring(g,s_,.36,.0095,gl,'chest',ax=(0,.1,1),seg=40);ring(g,s_,.305,.0065,go,'chest',ax=(0,.1,1),seg=40)
    for i in range(12):
        a_=i*np.pi/6;d=A(np.sin(a_),np.cos(a_),0);q=s_+d*.333;x=A(d[1],-d[0],0)
        if i%3==0:g.shard(q-d*.03,.022,.13,d,hp,'chest',4,seed=i)
        elif i%3==1:ring(g,q,.017,.0055,hp,'chest',ax=(0,.1,1),sides=5,seg=10)
        else:g.tube([q-x*.018-d*.014,q+d*.018,q+x*.018-d*.014],.0055,hp,'chest',4)
    # a robe in tatters that end in light
    WP=lambda P:(lambda k,u:np.stack([1-k,k*u,k*(1-u)],1)@np.eye(len(g.bones))[[g.bones.index(b) for b in('pelvis','th_r','th_l')]])(sst(1.0,.5,P[:,1])*.5,sst(-.1,.1,P[:,0]))
    for row in range(3):
        n=(9,11,13)[row]
        for i in range(n):a_=2*np.pi*(i+.5*(row%2))/n;d=A(np.sin(a_),0,-np.cos(a_));p=pe+A(d[0]*(.135+.02*row),.08-.09*row,d[2]*(.125+.02*row));L=(.38,.56,.72)[row]*r.uniform(.85,1.1);u=nz(A(0,-1,0)+d*(.42+.12*row));petal(g,p,nz(d+A(0,.4,0)),u,L,.078+.010*row,[cl,c3,c2][(i+row)%3],WP,.16,.9,5,7,back=c2,cup=.3);(g.shard(p+u*L*.94+d*.10,.012,.12,A(d[0]*.6,-1,d[2]*.6),gl,WP,4,seed=i) if row==2 else None)
    for s,sg in(('r',1),('l',-1)):
        el,wr=J['el'+s],J['wr'+s]
        for i in range(6):a_=i*1.05;Fc=face(nz(wr-el));e=Fc@A(np.cos(a_),0,np.sin(a_));petal(g,el+(wr-el)*.35+e*.04,nz(e+A(0,.2,0)),nz((wr-el)*3+e*.55+A(0,-.55,0)),.34,.055,[cl,c2,c3][i%3],'fa_'+s,.14,.9,5,6,back=c2,cup=.25)
        lump(g,J['sh'+s]+A(sg*.04,.075,0),(.075,.050,.080),{'ua_'+s:.5,'chest':.5},go,12,3,None,.6);g.shard(J['sh'+s]+A(sg*.05,.105,0),.024,.17,(sg*.6,1,.1),gl,{'ua_'+s:.5,'chest':.5},5,seed=1)
    # three open books that float round him
    for i,(x,y,z) in enumerate(((-.48,.10,-.14),(.50,.30,.02),(-.40,.52,.16))):
        o=c+A(x,y,z);R=rot((0,1,0),(-.7,.8,-.3)[i])@rot((1,0,0),.55)@rot((0,0,1),(.15,-.2,.25)[i])
        for sg in(1,-1):
            u,v=np.meshgrid(np.linspace(0,1,6),np.linspace(-1,1,2));P=np.stack([sg*u*.105,.030*np.sin(u*2.6),v*.078],-1)@R.T+o;g.grid(P,pg,'chest',closed=False,g=.3,inside=o-R@A(0,.4,0));g.grid(P*1-R@A(0,.014,0)*1,le,'chest',closed=False,g=.6,inside=o+R@A(0,.4,0))
            for k in range(4):g.tube([o+R@A(sg*.022,.024,-.05+.03*k),o+R@A(sg*(.060+.02*(k%2)),.036,-.05+.03*k)],.0042,gl,'chest',4)
        g.shard(o+R@A(0,.05,0),.018,.11,R@A(0,1,0),hp,'chest',4,seed=i)
    g.save('witch',(11000,5200,2400,1000),1.10)
MINE={'icebear':icebear,'b_ice':b_glacier,'catstone':catstone,'b_desert':b_fallen,'seaguard':seaguard,'b_sea':b_conch,'icewolf':lambda:dire(True),'wolf':lambda:dire(False),'b_forest':b_wood,'b_lava':b_magma,'b_station':b_train,'b_tale':b_rose,'b_gate':b_iron,'stalker':shade_,'witch':wisp} # b_icebeast: an earlier lord of the plain, on four legs
def main():
    slim.OUT=os.path.abspath(sys.argv[1])+'/';os.makedirs(slim.OUT,exist_ok=True)
    for n in sys.argv[2:] or MINE:
        slim.NEW.clear()
        try:MINE[n]()
        except Exception:print('FAIL',n);traceback.print_exc(limit=-3)
if __name__=='__main__':main()
