"""Dark modern coats for the anime look: python3 coats.py o:m:tank ..."""
import sys,traceback
from parts import *
from others import belt,pouch,wd,HANDS,FEET,ARMS
from sets import At,face,chestpt
LEGS=lambda W:W[:,[IX[k+s] for k in('th','sn') for s in('_r','_l')]].sum(1)
def skirt(F,mat,y0,y1,r0,r1,nu,nv,am,fn,seed,ph,open_=0.,off=0.,rim=None,rows=(1,0,1,1),hem=None,sway=.78):
    def Wf(u,v,A,Y,P):
        o_=np.zeros(u.shape+(17,));s=np.sin(A);r_=sst(-.45,.45,s);d=sst(.0,.42,y0-Y)*sway;e=sst(.42,.95,y0-Y)*.55;o_[...,IX['pelvis']]=1-d;o_[...,IX['th_r']]=d*r_*(1-e);o_[...,IX['th_l']]=d*(1-r_)*(1-e);o_[...,IX['sn_r']]=d*r_*e;o_[...,IX['sn_l']]=d*(1-r_)*e;return o_
    def rad(u,v,A,Y):
        t=np.clip((y0-Y)/(y0-y1),0,1);b=F.radius('pelvis',['pelvis','chest','th_r','th_l'],A,np.maximum(Y,-.16),smooth=4,stiff=5);f=fn*A+ph+1.2*np.sin(A*3+seed);fold=(np.abs(np.sin(f/2))**1.3*2-1)*am*t**.8
        return lerp(b+.014,lerp(r0,r1,t),sst(.0,.35,t))+fold+off
    h=hem or (lambda A:0*A)
    return F.plate(mat,'pelvis',['pelvis'],lambda u,v:open_+u*(360-2*open_),lambda u,v:lerp(y1+h(np.deg2rad(open_+u*(360-2*open_))),y0,v),nu=nu,nv=nv,off=0,rad=rad,closed=open_==0,W=Wf,rim=rim,rows=rows,smooth=3)
def tallboot(F,top,strap=(-.36,-.26,-.16),big=.95):
    F.plate('boot','sn_r',['sn_r'],lambda u,v:u*360,lambda u,v:lerp(-.440,top,v)+.012*np.cos(np.deg2rad(u*360)),nu=28,nv=16,off=.0085,closed=True,rim=('sole',.0035),rows=(0,1,0,0),mirror=True,smooth=2)
    for y in strap:
        F.plate('strap','sn_r',['sn_r'],lambda u,v:u*360,lambda u,v:lerp(y-.009,y+.009,v),nu=26,nv=3,off=.0145,closed=True,mirror=True,smooth=2,stiff=3)
        F.plate('metal','sn_r',['sn_r'],lambda u,v:42+(2*u-1)*9,lambda u,v:lerp(y-.013,y+.013,v),nu=4,nv=3,off=.0185,mirror=True,smooth=2,stiff=3)
    tank.boots(F,'boot','sole',big=big)
def thighstrap(F,y,mir=False):
    for d in(0,.032):F.plate('strap','th_r',['th_r'],lambda u,v:u*360,lambda u,v:lerp(y-.010,y+.010,v)-d+.006*np.sin(np.deg2rad(u*360)),nu=30,nv=3,off=.008,closed=True,mirror=mir,smooth=2)
    F.plate('metal','th_r',['th_r'],lambda u,v:25+(2*u-1)*6,lambda u,v:lerp(y-.047,y+.015,v),nu=4,nv=4,off=.0115,mirror=mir,smooth=2)
def torso(F,am,y0=-.10,y1=.47,sleeve=True,off=.013,it=20,hy=0,mat='coat'):
    """the body's own shape, lifted and smoothed, open in front inside the angle am(y)"""
    B=F.h.B['chest'];Bi=np.linalg.inv(B)
    def keep(c,W):
        q=c@Bi[:3,:3].T+Bi[:3,3];a=np.abs(np.degrees(np.arctan2(q[:,0],-q[:,2])));arm=ARMS(W)
        k=((q[:,1]>y0)|(arm>.5))&(q[:,1]<y1)&((a>am(q[:,1])-1.5)|(arm>.5))&(HANDS(W)<.35)
        if not sleeve:k&=(arm<.62)
        return k
    F.suit(mat,keep,off=off,it=it)
def lapel(F,am,y0,y1,w,mat='coat',rim=('trim',.0026),off=.027,wide=None):
    """the folded front edge, both sides"""
    ww=wide or (lambda y:0*y+w)
    F.plate(mat,'chest',['chest','pelvis'],lambda u,v:am(lerp(y0,y1,v))-3+u*ww(lerp(y0,y1,v)),lambda u,v:lerp(y0,y1,v),nu=9,nv=26,off=off,mirror=True,smooth=3,stiff=5,rim=rim,rows=(0,0,1,.0),shape=lambda u,v,A,Y:.006*np.sin(np.pi*u)**.6)
def collar(F,h0,h1,flare,open_,mat='coat',rim=('trim',.0030),back=.03,cz=.012,off=.020):
    F.plate(mat,'chest',['chest','head'],lambda u,v:open_+u*(360-2*open_),lambda u,v:lerp(h0,h1,v)-back*np.cos(np.deg2rad(open_+u*(360-2*open_)))*v-.030*np.cos(np.deg2rad(open_+u*(360-2*open_)))*(1-v),nu=46,nv=8,off=off,smooth=4,stiff=5,cz=cz,rim=rim,rows=(0,1,1,1),W={'chest':.85,'head':.15},shape=lambda u,v,A,Y:flare*v**1.4)
    F.plate('lining','chest',['chest','head'],lambda u,v:open_+u*(360-2*open_),lambda u,v:lerp(h0,h1-.002,v)-back*np.cos(np.deg2rad(open_+u*(360-2*open_)))*v-.030*np.cos(np.deg2rad(open_+u*(360-2*open_)))*(1-v),nu=46,nv=8,off=off-.004,smooth=4,stiff=5,cz=cz,W={'chest':.85,'head':.15},shape=lambda u,v,A,Y:flare*v**1.4)
def cuff(F,y0,y1,off,mat='coat2',rim=('trim',.0026),fl=.012,mir=True):
    F.plate(mat,'fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(y0,y1,v),nu=26,nv=7,off=off,closed=True,mirror=mir,smooth=2,rim=rim,rows=(1,1,0,0),shape=lambda u,v,A,Y:fl*(1-v)**1.2)
def cross(F,a0,a1,ya,yb,w=.030,mat='strap',off=.030):
    t=np.linspace(0,1,34);Y=lerp(ya,yb,t);A=np.deg2rad(lerp(a0,a1,t));r=F.radius('chest',['chest','pelvis'],np.stack([A]*5),np.stack([Y]*5),smooth=1)[2]+off;d=np.stack([np.sin(A),0*A,-np.cos(A)],-1);p=F.world('chest',d*r[:,None]+np.stack([0*Y,Y,0*Y],-1));F.ribbon(mat,p,d,w,F.W('chest'))
def pauldron(F,mir=False,n=3,S=1.,mat='plate',rim=('trim',.0030)):
    for i in range(n):F.plate(mat,'ua_r',['ua_r','chest'],lambda u,v:-90+(2*u-1)*(118-9*i),lambda u,v:lerp(-.060-.044*i,.088-.078*i if i==0 else .010-.044*i,v),nu=25,nv=9 if i==0 else 5,off=0,mirror=mir,smooth=2,rim=rim,rows=(1,0,.6,.6),W={'ua_r':.75,'chest':.25} if i==0 else 'ua_r',rad=lambda u,v,A,Y:((np.sqrt(np.clip(1-np.clip((Y+.060)/.150,0,1)**2.3,0,1))*.082+.006 if i==0 else .083-.004*i)+.010*np.abs(np.sin(A))**4*(1-v)+.006*np.exp(-(wd(A+np.pi/2)/10)**2))*S)
def base(F,h,shirt_top=.47,arms=True):
    Bi=np.linalg.inv(h.B['chest'])
    Pi=np.linalg.inv(h.B['pelvis']);low=lambda c,W:((c@Pi[:3,:3].T+Pi[:3,3])[:,1]<.045)&(ARMS(W)<.5)
    F.suit('shirt',lambda c,W:((c@Bi[:3,:3].T+Bi[:3,3])[:,1]<shirt_top)&~low(c,W)&(HANDS(W)<.5)&((ARMS(W)<.5)|arms),off=.006,it=14)
    F.suit('pants',lambda c,W:low(c,W)&(FEET(W)<.5),off=.006,it=16)
    F.suit('glove',lambda c,W:HANDS(W)>=.5,off=.0016,it=1,uvs=2)
# ------------------------------------------------ the four cuts
def c_tank(F,m,h,f):
    base(F,h);am=lambda y:curve([(-.1,16),(.05,13),(.18,16),(.28,24),(.36,30),(.5,40)],y)
    torso(F,am);lapel(F,am,-.03,.440,0,wide=lambda y:curve([(-.03,9),(.12,10),(.26,30),(.33,34),(.385,26),(.45,22)],y),mat='coat2')
    skirt(F,'lining',.00,-.70,.175,.255,60,16,.012,9,1.,0.,open_=15,rows=(0,0,0,0),off=-.014);skirt(F,'coat',.12,-.72,.180,.275,84,22,.014,9,1.,0.,open_=14,rim=('trim',.0030),hem=lambda A:-.07*np.cos(A)*-1*(np.cos(A)<0))
    collar(F,.385,.500,.030,34,back=.012);cuff(F,-.255,-.165,.020)
    belt(F,'strap',.060,.040,.030,.004,buckle='metal',W={'pelvis':.8,'chest':.2});belt(F,'strap',.015,.026,.036,.030,phase=70,buckle='metal',b=False)
    cross(F,-44,70,.40,.05);pauldron(F,n=4,S=1.10);cuffplate(F)
    thighstrap(F,-.19);tallboot(F,-.05);pouch(F,'strap',[-.170,-.005,.03],[.036,.044,.024],1.6,{'pelvis':1.})
def cuffplate(F):
    for i in range(3):F.plate('plate','fa_r',['fa_r'],lambda u,v:-180+(2*u-1)*105,lambda u,v:lerp(-.250+.060*i,-.175+.060*i,v),nu=17,nv=5,off=.030-.002*i,smooth=2,stiff=3,rim=('trim',.0024),rows=(1,0,.6,.6),shape=lambda u,v,A,Y:.006*(1-v))
def c_swift(F,m,h,f):
    base(F,h);am=lambda y:curve([(-.1,9),(.10,9),(.24,14),(.34,30),(.5,46)],y)
    torso(F,am,y0=.045,off=.015);lapel(F,am,.055,.385,0,wide=lambda y:curve([(.05,8),(.22,10),(.30,20),(.385,22)],y),mat='coat2')
    F.plate('coat2','chest',['chest','pelvis'],lambda u,v:8+u*344,lambda u,v:lerp(.035,.085,v),nu=52,nv=5,off=.026,smooth=3,stiff=5,rim=('trim',.0026),rows=(1,1,1,1),shape=lambda u,v,A,Y:.006*np.sin(np.pi*v))
    skirt(F,'lining',.00,-.52,.170,.300,40,14,.010,8,2.,.5,open_=84,rows=(0,0,0,0),off=-.012);skirt(F,'coat',.10,-.54,.175,.315,48,18,.012,8,2.,.5,open_=82,rim=('trim',.0028),hem=lambda A:-.10*np.abs(np.sin(A*1.))**1.5)
    # hood lying on the back, with a deep roll round the neck
    for i,(y0,y1,o_,w) in enumerate(((.345,.440,.044,.022),(.395,.490,.030,.014))):
        F.plate('coat2' if i==0 else 'coat','chest',['chest','head'],lambda u,v:u*360,lambda u,v:lerp(y0,y1,v)-(.050-.020*i)*np.cos(np.deg2rad(u*360)),nu=52,nv=11,off=o_,closed=True,smooth=4,stiff=5,cz=.014,W={'chest':.88,'head':.12},shape=lambda u,v,A,Y:w*np.sin(np.pi*v)+.030*np.clip(-np.cos(A),0,1)**2*np.sin(np.pi*v)*(1-i))
    cuff(F,-.250,-.200,.014,fl=.004);pauldron(F,mir=True,n=1,S=.96)
    belt(F,'strap',.010,.030,.026,.018,phase=30,buckle='metal');belt(F,'strap',-.012,.022,.030,.034,phase=160,buckle='metal',b=False);cross(F,40,-72,.36,.09,w=.024)
    thighstrap(F,-.16,True);tallboot(F,-.02);pouch(F,'strap',[.128,-.215,.010],[.024,.050,.020],-1.35,{'th_r':1.},'th_r');pouch(F,'strap',[-.160,-.010,-.045],[.032,.036,.020],1.2,{'pelvis':1.})
def c_mage(F,m,h,f):
    base(F,h);am=lambda y:curve([(-.1,20),(.05,15),(.20,11),(.30,16),(.38,30),(.5,44)],y)
    torso(F,am,sleeve=True);lapel(F,am,-.03,.385,0,wide=lambda y:curve([(-.03,8),(.20,9),(.30,8),(.385,7)],y),mat='white',rim=('line',.0030))
    skirt(F,'white',.09,-.84,.170,.255,76,24,.014,10,3.,.3,open_=26,rim=('line',.0026),off=-.004);skirt(F,'coat',.12,-.80,.185,.315,96,26,.018,10,3.,.3,open_=22,rim=('line',.0036),hem=lambda A:-.06*np.clip(-np.cos(A),0,1))
    collar(F,.418,.520,.040,40,mat='white',rim=('line',.0032),back=.020)
    # wide sleeves with a lit edge
    def sl(u,v):
        a=u*2*np.pi;r=lerp(.098,.058,v**.8);d=.085*(1-v)**1.6;w=.006*np.sin(a*6+1)*(1-v);return np.stack([(r+w)*np.sin(a),lerp(-.262,.020,v)+0*a,(r+w)*np.cos(a)-d*sst(-.2,1,-np.cos(a))],-1)
    P_=F.solid('coat','fa_r',sl,34,14,mirror=True)
    F.solid('white','fa_r',lambda u,v:sl(u,v)*[.95,1,.95],34,14,mirror=True)
    for mr,s_ in((1,'r'),(-1,'l')):
        for k,r in((0,.0036),(2,.0022)):F.tube('line',P_[k]*[mr,1,1],r,F.W('fa_'+s_),closed=True)
    # short cape over the shoulders
    def cape(y0,y1,off,mat):
        yy=lambda u,v:lerp(y0+.050*np.cos(np.deg2rad(20+u*320))*-1*0-.060*np.clip(-np.cos(np.deg2rad(20+u*320)),0,1),y1,v)
        F.plate(mat,'chest',['chest'],lambda u,v:22+u*316,yy,nu=66,nv=13,off=off,rim=('line',.0030),rows=(1,0,1,1),rad=lambda u,v,A,Y:lerp(.074,lerp(.150,.248,np.abs(np.sin(A))**1.3),sst(0,1,1-v)**.62)+.005*np.sin(A*13)*(1-v),W=lambda u,v,A,Y,P:F.W('chest')*(1-sst(.55,1,np.abs(np.sin(A)))*.45*(1-v))[...,None]+(np.where(np.sin(A)[...,None]>0,F.W('ua_r'),F.W('ua_l')))*(sst(.55,1,np.abs(np.sin(A)))*.45*(1-v))[...,None])
    cape(.235,.440,.018,'coat')
    belt(F,'strap',.070,.050,.032,.004,buckle='metal',W={'pelvis':.8,'chest':.2})
    c,n=chestpt(F,.330,0,.060)
    with At(F,'chest'):
        q=np.linspace(0,TAU_,24,endpoint=False);F.tube('metal',c+np.stack([.030*np.sin(q),.030*np.cos(q),0*q],-1),.0045,F.W('weapon'),closed=True,sides=8);F.tube('line',c+np.stack([.017*np.sin(q),.017*np.cos(q),0*q-.002],-1),.0040,F.W('weapon'),closed=True,sides=8)
    tallboot(F,-.10,strap=(-.30,-.18))
TAU_=2*np.pi
def c_great(F,m,h,f):
    base(F,h,arms=False);am=lambda y:curve([(-.1,24),(.05,20),(.20,24),(.32,32),(.5,46)],y)
    b=h.W[h.F['body'][:,:,0]].mean(1);P,Q,U,W,w=skin_part(h,(ARMS(b)>=.4)&(HANDS(b)<.5));m.add('body',P,Q,U,W,weld=w)
    torso(F,am,sleeve=False,off=.018);lapel(F,am,-.03,.440,0,wide=lambda y:curve([(-.03,10),(.18,12),(.30,34),(.385,28),(.45,24)],y),mat='lining')
    skirt(F,'lining',.00,-.80,.180,.290,60,18,.016,8,4.,.9,open_=25,rows=(0,0,0,0),off=-.014);skirt(F,'coat',.12,-.82,.188,.315,84,24,.018,8,4.,.9,open_=24,rim=('trim',.0034),hem=lambda A:.05*np.sin(A*7)*np.clip(-np.cos(A),0,1))
    # a heavy folded collar that stands round the neck
    collar(F,.350,.500,.058,40,back=.030,off=.030,mat='coat2')
    pauldron(F,mir=True,n=2,S=1.16)
    for y in(-.05,-.10,-.15,-.20,-.245):F.plate('strap' if y!=-.15 else 'coat2','fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(y-.022,y+.022,v),nu=24,nv=4,off=.007,closed=True,mirror=True,smooth=2,shape=lambda u,v,A,Y:.003*np.sin(np.pi*v))
    for i in range(3):F.plate('plate','fa_r',['fa_r'],lambda u,v:-180+(2*u-1)*70,lambda u,v:lerp(-.245+.066*i,-.175+.066*i,v),nu=11,nv=5,off=.017,smooth=2,stiff=3,mirror=True,rim=('trim',.0024),rows=(1,0,.6,.6),shape=lambda u,v,A,Y:.005*(1-v))
    belt(F,'strap',.050,.066,.034,.004,buckle='metal',W={'pelvis':.8,'chest':.2});belt(F,'strap',.010,.028,.040,.026,phase=-60,buckle='metal',b=False);cross(F,48,-66,.40,.08,w=.040);cross(F,-48,66,.40,.08,w=.028,off=.033)
    thighstrap(F,-.18,True);tallboot(F,-.03,big=1.)
def build(sex,k):
    h=body_of('base_'+sex);o=marks('base_'+sex,h);m=Model(h);F=Forge(m);m.tag='coat'
    hy=h.B['head'][1,3];{'tank':c_tank,'swift':c_swift,'mage':c_mage,'great':c_great}[k](F,m,h,sex=='f')
    m.flags=[];m.bake();m.save('bin/o_%s_coat_%s.bin'%(sex,k),{'sh':h.sh,'fa':h.fa_len,'blade':.9,'scale':1.0})
if __name__=='__main__':
    for a in sys.argv[1:]:
        q=a.split(':')
        try:build(*q);print('ok',a,flush=True)
        except Exception:print('FAIL',a);traceback.print_exc(limit=-5)
