"""What is stitched on the silk. Every motif draws a way in units of about -1..1, y down."""
import math,numpy as np
pi=math.pi;tau=2*pi
def way(q,P,close=False):
    q.move_to(*P[0]);[q.line_to(*p) for p in P[1:]]
    if close:q.close_path()
def curl(x,y,r,a0,turns,d=1,n=40,shrink=.12):
    t=np.linspace(0,1,n);a=a0+d*turns*tau*t;R=r*(1-(1-shrink)*t);return np.column_stack([x+R*np.cos(a),y+R*np.sin(a)])
def cs(P,n=40):
    from scipy.interpolate import CubicSpline
    P=np.asarray(P,float);d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];return CubicSpline(d,P)(np.linspace(0,d[-1],n))
def cloud(q):
    """a cloud with three curls and a tail that streams away"""
    for x,y,r,d in((-.45,.02,.26,1),(.0,-.20,.34,-1),(.42,.02,.24,-1)):way(q,curl(x,y,r,pi*.5 if d>0 else pi*.5,1.55,d))
    way(q,cs([(-.45,.28),(-.05,.24),(.42,.26),(.8,.30),(1.25,.18)]));way(q,cs([(-.30,.36),(.1,.36),(.5,.40),(.95,.34)]));way(q,cs([(-1.1,.22),(-.8,.30),(-.45,.28)]))
def scroll(q,n=6):
    """a vine along x from 0 to n"""
    for k in range(n):
        s=1 if k%2 else -1;way(q,cs([(k,0),(k+.25,.28*s),(k+.5,.0),(k+.75,-.28*s),(k+1,0)],30));way(q,curl(k+.5,-.02*s,.24,pi*(.5 if s>0 else 1.5),1.3,s));way(q,cs([(k+.05,.05*s),(k+.0,.35*s),(k+.18,.42*s)],12))
def key(q,n=8):
    """meander along x"""
    for k in range(n):way(q,[(k,.5),(k,-.5),(k+.8,-.5),(k+.8,.25),(k+.35,.25),(k+.35,-.12),(k+.55,-.12)]);way(q,[(k,.5),(k+1,.5)])
def seas(q,nx=8,ny=4):
    """waves like scales of a fish"""
    for j in range(ny):
        for i in range(nx+1):
            for r in(.5,.36,.22):q.new_sub_path();q.arc(i+(j%2)*.5,j*.25*1.0,r,pi,tau)
def petal(q,x,y,a,l,w):
    P=cs([(0,0),(w*.9,-l*.38),(w*.62,-l*.75),(0,-l)],14);P=np.vstack([P,(P*[-1,1])[::-1]]);c,s=math.cos(a),math.sin(a);way(q,np.column_stack([x+P[:,0]*c-P[:,1]*s,y+P[:,0]*s+P[:,1]*c]),True)
def lotus(q):
    for a,l,w in((-1.35,.80,.17),(1.35,.80,.17),(-.95,.90,.20),(.95,.90,.20),(-.5,1.,.22),(.5,1.,.22),(0,1.05,.24)):petal(q,0,.35,a,l,w)
def lotus_line(q):lotus(q);way(q,cs([(-.9,.42),(-.4,.50),(0,.40),(.4,.50),(.9,.42)]))
def plum(q):
    for k in range(5):
        a=k*tau/5;q.new_sub_path();q.arc(.46*math.sin(a),-.46*math.cos(a),.40,0,tau)
def plum_in(q):
    for k in range(9):a=k*tau/9+.2;way(q,[(0,0),(.42*math.sin(a),-.42*math.cos(a))]);q.new_sub_path();q.arc(.45*math.sin(a),-.45*math.cos(a),.05,0,tau)
def branch(q):
    way(q,cs([(-1.2,.9),(-.6,.45),(-.2,.42),(.3,.0),(.6,-.05),(1.1,-.6)]));way(q,cs([(-.2,.42),(.1,.55),(.55,.50)]));way(q,cs([(.3,.0),(.25,-.35),(.45,-.75)]))
def leafs(q,n=9,seed=0):
    r=np.random.default_rng(seed)
    for k in range(n):petal(q,r.uniform(-.7,.7),r.uniform(-.8,.8),r.uniform(1.8,4.4),r.uniform(.45,.75),.055)
def culm(q,n=5):
    for k in range(n):way(q,[(-.05,k),(-.045,k+.94)]);way(q,[(.05,k),(.045,k+.94)]);way(q,[(-.07,k+.95),(.07,k+.95)])
def crane(q):
    way(q,cs([(-1.1,-.30),(-.85,-.36),(-.6,-.20),(-.35,.02),(0,.12),(.35,.10),(.75,.22),(.45,.24),(.05,.30),(-.3,.16),(-.55,-.10),(-.8,-.28),(-1.1,-.30)],70),True)
    for s,x in((-1,0.),(1,.12)):
        for k in range(8):u=k/7;way(q,cs([(x-.25+.45*u,.05+.02*s),(x-.1+.62*u,s*(.35+.10*u)),(x+.10+1.0*u,s*(.98-.35*u))],14))
        way(q,cs([(x-.25,.05),(x-.28,s*.5),(x+.10,s*.98)],20))
    way(q,[(.5,.18),(1.25,.26)]);way(q,[(.5,.21),(1.22,.33)])
def fly(q):
    """butterfly"""
    for s in(-1,1):
        way(q,cs([(0,-.05),(s*.35,-.75),(s*.85,-.85),(s*.98,-.45),(s*.55,-.02),(0,.02)],36),True);way(q,cs([(0,.02),(s*.55,.08),(s*.72,.45),(s*.40,.78),(s*.42,1.05),(s*.26,.72),(0,.10)],36),True)
        q.new_sub_path();q.arc(s*.66,-.52,.13,0,tau);q.new_sub_path();q.arc(s*.45,.40,.10,0,tau);way(q,cs([(0,-.1),(s*.10,-.45),(s*.28,-.62)],12))
    way(q,[(0,-.18),(0,.42)])
def flame(q):
    for x,h,s in((-.5,.8,1),(0,1.2,-1),(.5,.9,1),(-.25,.55,-1),(.27,.6,1)):way(q,cs([(x-.20,.5),(x-.22*s,.1),(x+.08*s,-h*.35),(x-.05*s,-h*.85),(x+.24*s,-h*.25),(x+.20,.5)],34))
def feather(q):
    way(q,cs([(0,1.2),(.05,.4),(0,-.3)]))
    for k in range(12):
        y=1.0-k*.10
        for s in(-1,1):way(q,cs([(0,y),(s*(.12+.012*k),y-.10),(s*(.16+.020*k),y-.26)],8))
    for r in(.34,.22,.10):q.new_sub_path();q.arc(0,-.48,r,0,tau)
    way(q,cs([(-.34,-.40),(-.42,-.8),(0,-1.15),(.42,-.8),(.34,-.40)],24))
def dragon(q,part='line'):
    """a dragon that climbs: the head on top"""
    C=cs([(-.55,1.9),(.25,1.65),(.60,1.2),(.05,.85),(-.60,.60),(-.62,.10),(-.05,-.10),(.50,-.35),(.48,-.85),(.05,-1.05)],220);T=np.gradient(C,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];N=np.column_stack([-T[:,1],T[:,0]]);u=np.linspace(0,1,220);w=np.interp(u,[0,.25,.7,1],[.01,.13,.17,.12]);A,B=C+N*w[:,None],C-N*w[:,None]
    way(q,np.vstack([A,B[::-1]]),True)
    H=C[-1];g=T[-1];n=N[-1];at=lambda x,y:tuple(H+g*x+n*y)
    way(q,[at(*p) for p in cs([(-.05,.14),(.12,.22),(.26,.15),(.48,.16),(.60,.10),(.58,.0),(.36,.0),(.30,-.04),(.46,-.10),(.44,-.17),(.22,-.16),(.06,-.17),(-.05,-.12)],60)],True)
    if part=='fill':return
    for k in range(6,205,5):
        for j in(-1,0,1):
            c=C[k]+N[k]*w[k]*(j*.62+(.31 if k//5%2 else 0)-.15);a=math.atan2(T[k][1],T[k][0]);q.new_sub_path();q.arc(c[0],c[1],w[k]*.42,a-1.4,a+1.4)
    for k in range(10,215,9):way(q,cs([A[k-3],A[k]+N[k]*.10-T[k]*.05,A[min(k+4,219)]],8))
    q.new_sub_path();q.arc(*at(.24,.09),.022,0,tau);q.new_sub_path();q.arc(*at(.53,.08),.018,0,tau)
    for y,l in((.20,.62),(.16,.50)):way(q,[at(*p) for p in cs([(.08,y),(-.15,y+.18),(-.12-l*.6,y+.22),(-.3-l*.6,y+.34)],20)])
    for k in range(7):way(q,[at(*p) for p in cs([(-.02,-.10+.035*k),(-.22,-.22+.06*k),(-.42-.03*k,-.30+.10*k)],10)])
    for s in(1,-1):way(q,[at(*p) for p in cs([(.52,.12*s if s>0 else -.02),(.70,.28*s),(.45,.44*s),(.62,.62*s)],24)])
    for k,s in((62,1),(104,-1),(150,1)):
        b=C[k]+N[k]*w[k]*s;d=N[k]*s
        way(q,cs([b,b+d*.18-T[k]*.10,b+d*.26+T[k]*.10],10));f=b+d*.26+T[k]*.10
        for j in range(4):z=(j-1.5)*.55;e=T[k]*math.cos(z)+d*math.sin(z);way(q,cs([f,f+e*.13,f+e*.18+d*.04],8))
def disc(q):
    q.new_sub_path();q.arc(0,0,1,0,tau);q.new_sub_path();q.arc(0,0,.9,0,tau)
def yin(q):
    q.new_sub_path();q.arc(0,0,1,pi/2,pi*1.5);q.arc(0,-.5,.5,pi*1.5,pi/2);q.arc_negative(0,.5,.5,pi*1.5,pi/2);q.close_path()
def peony(q):
    for r,n,o in((1.,8,0),(.72,7,.3),(.46,5,.1)):
        t=np.linspace(0,tau,160);R=r*(.80+.20*np.abs(np.cos((t+o)*n/2))**.5);way(q,np.column_stack([R*np.cos(t),R*np.sin(t)]),True)
    way(q,curl(0,0,.25,0,1.6,1))
def zig(q,n=16):way(q,[(k*.5,.4 if k%2 else -.4) for k in range(2*n+1)])
def dots(q,n=20):
    for k in range(n):q.new_sub_path();q.arc(k+.5,0,.16,0,tau)
