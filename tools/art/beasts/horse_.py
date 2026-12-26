from stage import *
hh=lambda r:ss(-2.35,-2.65,r[:,1])*ss(3.5,3.8,r[:,2])
def horse(action,frame,pose=None,edit=None,name='Horse',sub=2):
    b=beast(name,action,frame,edit=edit,pose=pose,sub=sub);b['ahead']=head_dir(b);return b
def h_flow(r,n):
    y,z=r[:,1],r[:,2];l=(1-ss(1.6,2.3,z))[:,None];d=np.tile(V(0,1,-.35),(len(r),1))*(1-l)+V(0,.1,-1)*l;nk=(ss(-1.2,-1.6,y)*ss(2.8,3.2,z)*(1-hh(r)))[:,None];d=d*(1-nk)+V(0,.75,-.65)*nk;h=hh(r)[:,None];d=d*(1-h)+V(0,.75,.65)*h;return d+noise(r,1.6,3)[:,None]*V(.10,.05,.10)
def mane(b,per,l0,l1,cm,mt,lit=None,seed=3,n=130,side=.35,lift=.55,back=.9,wave=.06,spread=.06,rad=.0040,tail=1.6,ntail=70,tlift=.35,fore=True):
    """streams from the crest of the neck, the forelock, and the tail"""
    r=np.random.default_rng(seed);B_=b['bones'];c=spl([B_['Neck1'][0]+V(0,.10,.42),B_['Neck2'][0]+V(0,.18,.42),B_['Neck3'][0]+V(0,.26,.34),B_['Head'][0]+V(0,.24,.26),B_['Head'][0]+V(0,.02,.40)],60);G=[]
    # onto the crest: the highest skin near each point
    P,R=b['P'],b['R'];
    for k in range(n):
        u=r.random()**.9;p=c[int(u*59)];q=np.where((np.linalg.norm(P-p,axis=1)<.55)&(np.abs(R[:,0])<.07))[0]
        if len(q):
            q=q[np.argsort(-(P[q]@V(0,.75,.65)))[:6]];p=P[q].mean(0)
        l=r.uniform(l0,l1);x=r.normal()*side;G.append(spl([p-V(0,.04,.05),p+V(x*.12,.10,.20*lift)*l,p+V(x*.35,.45*back,.36*lift)*l,p+V(x*.55,.95*back,.22*lift+r.uniform(-.1,.12))*l,p+V(x*.6,1.35*back,-.05+r.uniform(-.15,.15))*l],20))
    if fore:
        h=B_['Head'][0]+V(0,-.05,.42);f=b['ahead']
        for k in range(14):l=r.uniform(.35,.6);x=r.normal()*.5;G.append(spl([h,h+V(x*.2,-.02,.14)*l*1.2,h+f*.28*l+V(x*.5,0,.10)*l,h+f*.75*l+V(x*.7,.1,-.15)*l],20))
    flowing('mane',None,G,int(per*K),spread,rad*RK,cm,mt,seed=seed,wave=wave,lit=lit)
    t0=B_['Tail2'][0];G=[]
    for k in range(ntail):l=tail*r.uniform(.65,1.1);x=r.normal()*.30;G.append(spl([t0+r.normal(size=3)*.04-V(0,.10,.05),t0+V(x*.1,.25,.20*tlift+.10)*l,t0+V(x*.4,.62,.10*tlift)*l,t0+V(x*.8,1.0,-.28+.25*tlift+r.uniform(-.1,.1))*l,t0+V(x*1.0,1.35,-.50+.3*tlift+r.uniform(-.2,.2))*l],20))
    flowing('tail',None,G,int(per*K),spread*1.15,rad*RK,cm,mt,seed=seed+1,wave=wave,lit=lit)
