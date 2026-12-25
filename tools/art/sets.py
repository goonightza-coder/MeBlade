"""Three outfits for each of the four classes: plain, rare, legendary."""
import sys,warnings;warnings.filterwarnings('ignore')
from human import *;from forge import *;from skin import *
import tank,others,items
from items import feather,gemset,hull,cut,rot,ringpts,shard,TAU
def wear(F,m,name,bone,dz=0.,mirror=False):
    """puts a finished item into a hand"""
    m2,F2=items.new();getattr(items,name)(F2);B=F.h.B[bone];R=B[:3,:3]
    for k,v in m2.parts.items():
        for p in v:
            P=p[0]+[0,0,dz];m.parts.setdefault('i:'+k,[]).append([P@R.T+B[:3,3],p[1]@R.T,p[2],p[3],np.tile(F.W(bone),(len(P),1)),p[5],'item'])
def handle(F):
    F.solid('leather2','shield',lambda u,v:np.stack([.016*np.sin(u*6.283),lerp(-.075,.075,v),.090+.016*np.cos(u*6.283)],-1),10,8)
    for y in(-.085,.085):F.tube('steel',F.world('shield',np.array([[0,y*.88,.090],[0,y,.085],[0,y*1.08,.05],[0,y*1.1,.0]])),.008,F.W('shield'))
class At:
    """lets the item tools (which draw on the weapon bone) work in model space on any bone"""
    def __init__(s,F,bone):s.F=F;s.w=F.W(bone) if not isinstance(bone,np.ndarray) else bone
    def __enter__(s):s.old=s.F.W;w=s.w;s.F.W=lambda k:w if (isinstance(k,str) and k=='weapon') else s.old(k);return s
    def __exit__(s,*a):s.F.W=s.old
def face(n):
    """rotation that turns +y to n"""
    n=np.array(n,float);n/=np.linalg.norm(n);ax=np.cross([0,1.,0],n);
    if np.linalg.norm(ax)<1e-6:return np.eye(3)
    return rot(ax,np.arccos(np.clip(n[1],-1,1)))
def chestpt(F,y,a=0.,off=.02,parts=('chest','pelvis')):
    r=F.radius('chest',list(parts),np.full((5,5),np.deg2rad(a)),np.full((5,5),y),smooth=1)[2,2]+off;A=np.deg2rad(a);return F.world('chest',np.array([np.sin(A)*r,y,-np.cos(A)*r])),np.array([np.sin(A),0,-np.cos(A)])
def rays(F,mat,c,n,r0,l0,l1,cnt,w):
    R=face(n)
    for i in range(cnt):
        a=i*TAU/cnt;d=R@np.array([np.sin(a),0,np.cos(a)]);p=np.cross(d,n);l=l0 if i%2==0 else l1;hull(F,mat,np.array([c+d*r0+p*w,c+d*r0-p*w,c+d*l,c+d*(r0+.006)+np.array(n)*w*.9,c+d*r0-np.array(n)*w*.4]))
def shoulder_wings(F,mat,mat2,L=.24,n=6,w=.026,a0=-10,a1=70,y=.045,out=.085,layers=2,bone={'ua_%s':.5,'chest':.5}):
    for s,sg in(('r',1),('l',-1)):
        c=F.h.B['ua_'+s][:3,3]+[sg*out*.55,y,0.]
        with At(F,F.W({k%s if '%' in k else k:v for k,v in bone.items()})):
            for ly in range(layers):
                for i in range(n):
                    k=i/(n-1);a=np.deg2rad(lerp(a1,a0,k));d=np.array([sg*np.cos(a),np.sin(a),.35]);feather(F,mat if ly==0 else mat2,c+[sg*.012*ly,-.012*ly+.004*i,lerp(-.050,.050,k)],d,(sg*-.25,.55,-.8),L*(1-.30*ly)*(1-.25*k),w,bend=-.20*sg,n=12)
# ---------------------------------------------------------------- tank
def tank_c(F,m,h,o):
    m.drop('plackart','neckguard','fan','brow','plume','arms_item');m.recolor('gold','trim');m.recolor('goldwork','trim')
    m.parts['steel2']=[p for p in m.parts['steel2'] if p[6] not in('belt',)] ;
    wear(F,m,'sword_c','weapon');wear(F,m,'shield_c','shield',.045);m.tag='';handle(F);m.flags=[['pelvis',[0,.045,-.205,4],.17,.24,.52,[.055,.045,.035],[.12,.09,.06],.02,.25]]
def tank_r(F,m,h,o):m.drop('arms_item');wear(F,m,'sword_r','weapon');wear(F,m,'shield_r','shield')
def tank_l(F,m,h,o):
    m.drop('arms_item','plume','neckguard','fan');wear(F,m,'sword_l','weapon');wear(F,m,'shield_l','shield',.045);handle(F)
    c,n=chestpt(F,.265,0,.052)
    with At(F,'chest'):
        rays(F,'gold',c,n,.040,.110,.078,16,.0085)
        gemset(F,'sunstone','gold',c+n*.006,face(n),.034,cl=6,n=10)
        for sg in(1,-1):
            for i in range(6):k=i/5;a=np.deg2rad(lerp(38,112,k));feather(F,'gold' if i%2==0 else 'ivory',c+[sg*.040,0,.004],(sg*np.sin(a),np.cos(a),.38),(0,0,-1),.185*(1-.4*k),.019,bend=-.2*sg,n=11)
    shoulder_wings(F,'gold','ivory',.25,6,.027)
    e=np.array([0,o.ey+.055,o.ez+.055])
    with At(F,'head'):
        for sg in(1,-1):
            for ly,(L,nn,w) in enumerate(((.30,6,.024),(.20,5,.021))):
                for i in range(nn):k=i/(nn-1);a=np.deg2rad(lerp(8,74,k));feather(F,'gold' if ly==0 else 'ivory',e+[sg*(.101+.004*ly),-.012*ly+.008*k,.010-.008*i],(sg*np.sin(a)*.45,np.cos(a),.35+.7*np.sin(a)),(sg*1.,.15,-.25),L*(1-.42*k),w,bend=.22*sg,n=12)
            gemset(F,'sunstone','gold',e+[sg*.106,-.006,.0],face((sg*1.,.1,-.2)),.016,cl=0)
        z=o.ez-.052;feather(F,'gold',(0,o.ey+.055,o.ez-.040),(0,1,.10),(0,0,-1),.170,.024,bend=0,n=12)
        for sg in(1,-1):feather(F,'gold',(sg*.012,o.ey+.052,o.ez-.038),(sg*.34,1,.12),(0,0,-1),.120,.018,bend=-.2*sg,n=11)
        gemset(F,'sunstone','gold',(0,o.ey+.058,o.ez-.050),face((0,.2,-1)),.014,cl=0)
    for s,sg in(('r',1),('l',-1)):
        kc=h.B['sn_'+s][:3,3]+np.array([0,.004,-.098]);
        with At(F,F.W({'sn_'+s:.55,'th_'+s:.45})):gemset(F,'sunstone','gold',kc,face((0,.1,-1)),.016,cl=0);[feather(F,'gold',kc+[0,.012,.012],(q*.6*1.,1,.25),(0,0,-1),.085 if q==0 else .068,.015,bend=-.15*q,n=9) for q in(-1,0,1)]
    m.flags=[['chest',[0,.375,.155,-7],.40,1.02,1.16,[.62,.56,.46],[.86,.56,.20],.055,.0],['pelvis',[0,.045,-.205,4],.17,.25,.62,[.62,.56,.46],[.86,.56,.20],.02,.0]]
# ---------------------------------------------------------------- swift
def swift_c(F,m,h,o):
    m.drop('arms_item','skirt','strap','mask');m.recolor('steel2','leather2');wear(F,m,'dagger_c','weapon');wear(F,m,'dagger_c','hd_l');m.flags=[['pelvis',[0,.030,-.150,4],.13,.17,.42,[.060,.048,.035],[.10,.08,.055],.03,.45],['pelvis',[0,.02,.135,-6],.24,.32,.44,[.060,.048,.035],[.10,.08,.055],.05,.5]]
def swift_r(F,m,h,o):m.drop('arms_item');wear(F,m,'dagger_r','weapon');wear(F,m,'dagger_r','hd_l')
def swift_l(F,m,h,o):
    m.drop('arms_item');wear(F,m,'dagger_l','weapon');wear(F,m,'dagger_l','hd_l')
    # moon brooch on the cowl
    c,n=chestpt(F,.330,0,.068);a=np.linspace(-2.3,2.3,46);w=np.cos(a/2.3*np.pi/2)**.65
    with At(F,'chest'):
        F.tube('silver',c+np.stack([.050*np.sin(a),-.050*np.cos(a),-.004+0*a],-1),.0085*w+.0006,F.W('weapon'),sides=10);gemset(F,'amethyst_glow','silver',c+[0,.010,-.004],face((0,.05,-1)),.020,cl=4,n=9)
        for x in(-.028,0,.028):hull(F,'amethyst',np.concatenate([ringpts(.0065,-.003,6),[[0,-.024,0],[0,.010,0]]]),c+[x,-.072+abs(x)*.4,-.004])
        for sg in(1,-1):
            for i in range(4):k=i/3;aa=np.deg2rad(lerp(62,112,k));feather(F,'silver',c+[sg*.034,.006,.006],(sg*np.sin(aa),np.cos(aa),.55),(0,.1,-1),.100*(1-.35*k),.0125,bend=-.25*sg,n=10)
    shoulder_wings(F,'silver','night',.165,5,.019,-22,52,.035,.075)
    # diadem over the hood
    z=np.linspace(-1,1,31);c0=np.array([0,o.ey+.002,o.ez+.075]);A=z*np.deg2rad(82);E=np.deg2rad(38+7*np.cos(z*np.pi/2));r_,d=F.sph(c0,A[None],E[None],smooth=0.);r_=np.maximum(gaussian_filter1d(r_[0],3),.092)+.041;p=c0+d[0]*r_[:,None]
    with At(F,'head'):
        F.tube('silver',p,.0042,F.W('weapon'),sides=8);q=p[15];a=np.linspace(-2.2,2.2,36);w=np.cos(a/2.2*np.pi/2)**.65;F.tube('silver',q+np.stack([.030*np.sin(a),.026-.030*np.cos(a),-.004+0*a],-1),.0055*w+.0005,F.W('weapon'),sides=9);gemset(F,'amethyst_glow','silver',q+[0,.030,-.004],face((0,.2,-1)),.0125,cl=0)
        for i in(4,8,22,26):gemset(F,'diamond','silver',p[i],face(d[0][i]),.0065,cl=0)
    # glowing lines on bracers and shins
    for s,sg in(('r',1),('l',-1)):
        for bn,y0,y1,aa in(('fa_'+s,-.225,-.075,-180),('sn_'+s,-.36,-.13,0)):
            t=np.linspace(0,1,24);A=np.deg2rad(aa+13*np.sin(t*9));r=F.radius(bn,[bn],np.stack([A]*5),np.stack([lerp(y0,y1,t)]*5),smooth=1)[2]+(.0145 if bn[0]=='f' else .0185);F.tube('rune',F.world(bn,np.stack([np.sin(A)*r,lerp(y0,y1,t),-np.cos(A)*r],-1)),.0018,F.W(bn),sides=5)
    m.flags=[['chest',[-.050,.385,.100,-26],.15,.27,1.20,[.030,.018,.085],[.55,.56,.66],.12,.45],['chest',[.060,.385,.100,-20],.13,.24,1.02,[.120,.045,.260],[.55,.56,.66],.12,.5],['pelvis',[0,.02,.135,-6],.26,.42,.66,[.030,.018,.085],[.55,.56,.66],.05,.3],['pelvis',[0,.030,-.150,4],.12,.15,.56,[.030,.018,.085],[.55,.56,.66],.03,.25]]
# ---------------------------------------------------------------- mage
def mage_c(F,m,h,o):
    m.drop('arms_item','clasp','circlet','book','hem');m.recolor('embroid','cloth2');m.recolor('gold','rope2')
    m.recolor('goldwork','rope2');wear(F,m,'staff_c','weapon')
def mage_r(F,m,h,o):m.drop('arms_item');wear(F,m,'staff_r','weapon')
def mage_l(F,m,h,o):
    m.drop('arms_item','circlet');wear(F,m,'staff_l','weapon')
    # crown of light
    c0=np.array([0,o.ey+.004,o.ez+.078]);a=np.linspace(0,TAU,60,endpoint=False);el=np.deg2rad(25+7*np.cos(a));r_,d=F.sph(c0,np.stack([a]*5),np.stack([el]*5),smooth=2.);r_=np.maximum(r_[2],.082)+.020;p=c0+d[2]*r_[:,None]
    with At(F,'head'):
        F.tube('gold',p,.0050,F.W('weapon'),closed=True,sides=8);F.tube('gold',p+[0,.014,0],.0032,F.W('weapon'),closed=True,sides=7)
        for i in range(0,60,4):
            k=np.cos(a[i]);n=d[2][i]*[1,0,1];n/=np.linalg.norm(n);feather(F,'gold',p[i]+[0,.008,0],n*.22+[0,1,0],n,.050+.050*max(k,0)**2+.012*(i%8==0),.0105,bend=0,n=9)
            if i%8==0:gemset(F,'sapphire' if i else 'crystal','gold',p[i]+n*.004+[0,.006,0],face(n),.0095 if i else .0150,cl=0)
        # small shards floating behind it
        for i in range(7):q=np.deg2rad(lerp(-62,62,i/6));shard(F,'crystal',c0+[.255*np.sin(q),.085+.215*np.cos(q),.085],.0125,.034,.046,rot((0,0,-1),q),seed=i+30)
    # golden shoulders shaped like clouds
    for s,sg in(('r',1),('l',-1)):
        c=h.B['ua_'+s][:3,3]+[sg*.008,.016,0]
        with At(F,F.W({'ua_'+s:.4,'chest':.6})):
            for ly,(L,nn,w) in enumerate(((.215,7,.026),(.150,6,.023),(.100,5,.020))):
                for i in range(nn):k=i/(nn-1);aa=np.deg2rad(lerp(-75,75,k));feather(F,'gold' if ly!=1 else 'ivory',c+[sg*.010*ly,.010*ly,.0],(sg*np.cos(aa)*1.,.20+.12*ly,np.sin(aa)),(sg*.2,1,0),L,w,bend=.12*sg*np.sign(aa),n=11)
            gemset(F,'sapphire','gold',c+[sg*.010,.038,0],face((sg*.25,1,-.3)),.024,cl=6,n=9)
    # collar of feathers, big clasp
    with At(F,'chest'):
        for i in range(15):
            aa=np.deg2rad(lerp(48,312,i/14));q=F.world('chest',np.array([np.sin(aa)*.098,.435,-np.cos(aa)*.105+.012]));feather(F,'ivory' if i%2 else 'gold',q,(np.sin(aa)*.62,1,-np.cos(aa)*.62),(np.sin(aa),-.3,-np.cos(aa)),.135+.045*np.cos(np.deg2rad(lerp(-90,90,i/14))),.0225,bend=0,n=11)
    c,n=chestpt(F,.05,0,.050);
    # long stole down the front
    t=np.linspace(0,1,30)
    m.recolor('leather','sash',tag='belt')
def mage_flags(m):pass
# ---------------------------------------------------------------- great
def great_c(F,m,h,o):
    m.drop('arms_item','fur','shoulder','wheel','braid');m.recolor('bronze','steel2');m.recolor('bronzework','steel2')
    wear(F,m,'great_c','weapon');m.flags=[['pelvis',[0,.03,-.225,5],.17,.20,.40,[.075,.055,.035],[.12,.09,.06],.03,.6],['pelvis',[0,.03,.19,-5],.30,.34,.40,[.075,.055,.035],[.12,.09,.06],.04,.6]]
def great_r(F,m,h,o):m.drop('arms_item');wear(F,m,'great_r','weapon')
def horn(F,mat,c,d0,d1,L,r,rings=2):
    t=np.linspace(0,1,30);d0=np.array(d0,float);d1=np.array(d1,float);v=d0[None]*(1-t)[:,None]+d1[None]*t[:,None];v/=np.linalg.norm(v,axis=1,keepdims=True);p=np.array(c)+np.concatenate([[[0,0,0]],np.cumsum(v[:-1]*L/29,0)]);q=r*(1-t)**.72+.0006;F.tube(mat,p,q*(1+.07*np.sin(t*60)*(t<.8)),F.W('weapon'),sides=12)
    for i in range(rings):j=4+i*5;F.tube('gold_dark',p[j:j+3],q[j:j+3]*1.2,F.W('weapon'),sides=12)
def great_l(F,m,h,o):
    n0={k:len(v) for k,v in m.parts.items()};m.drop('arms_item','wheel');wear(F,m,'great_l','weapon')
    # the second shoulder, horns and burning seams on both
    for k in('steel','steel2','bronze'):
        for p in [q for q in m.parts.get(k,[]) if q[6]=='shoulder']:m.parts[k].append([p[0]*[-1,1,1],p[1]*[-1,1,1],p[2],p[3].copy(),F.swap(p[4]),p[5][:,::-1],'shoulder'])
    for s,sg in(('r',1),('l',-1)):
        c=h.B['ua_'+s][:3,3]+[sg*.070,.078,0]
        with At(F,F.W({'ua_'+s:.55,'chest':.45})):
            horn(F,'horn',c+[0,.010,-.040],(sg*1.,.6,-.25),(-sg*.25,1.,-.15),.30,.026);horn(F,'horn',c+[sg*.018,-.010,.030],(sg*1.,.4,.35),(sg*.1,1.,.3),.23,.022);horn(F,'horn',c+[sg*.045,-.050,-.010],(sg*1.,.1,-.1),(sg*.7,.8,-.1),.15,.018,1)
            gemset(F,'lava_gem','gold_dark',c+[sg*.012,-.030,-.105],face((sg*.35,.35,-1)),.024,cl=6)
    # breastplate: a burning heart in black iron
    c,n=chestpt(F,.255,0,.045)
    with At(F,'chest'):
        rays(F,'gold_dark',c,n,.048,.118,.080,12,.012)
        items.lathe(F,'steel2',[(.074,-.020),(.078,-.004),(.070,.010),(.052,.014),(.046,.004)],at=c-n*.004,R=face(n),nu=36);gemset(F,'lava_gem','gold_dark',c+n*.010,face(n),.042,cl=8,n=10,ph=.39)
        g=np.random.default_rng(5)
        for i in range(9):
            a=i*TAU/9+.2;q=[];y=.255;an=0.
            for j in range(9):
                rr=.075+j*.013;aa=a+.16*np.sin(j*1.3+i);yy=.255+np.cos(aa)*rr/.9;ang=np.rad2deg(np.sin(aa)*rr/.17)
                if yy>.345 or yy<.02 or abs(ang)>52:break
                q.append(chestpt(F,yy,ang,.0215)[0])
            if len(q)>2:F.tube('lava',np.array(q),.0034*np.linspace(1,.4,len(q)),F.W('weapon'),sides=5)
    # crown of horns
    e=np.array([0,o.ey+.050,o.ez+.055])
    c0=np.array([0,o.ey+.004,o.ez+.078]);a=np.linspace(0,TAU,60,endpoint=False);el=np.deg2rad(24+8*np.cos(a));r_,d=F.sph(c0,np.stack([a]*5),np.stack([el]*5),smooth=2.);r_=np.maximum(r_[2],.082)+.020;p=c0+d[2]*r_[:,None]
    with At(F,'head'):
        F.tube('steel2',p,.0085,F.W('weapon'),closed=True,sides=8);F.tube('gold_dark',p+[0,.010,0],.0036,F.W('weapon'),closed=True,sides=7);gemset(F,'lava_gem','gold_dark',p[0]+[0,.004,-.006],face((0,.2,-1)),.0165,cl=4)
        for sg in(1,-1):horn(F,'horn',e+[sg*.088,.030,.010],(sg*1.,.25,-.1),(-sg*.10,1.,-.55),.30,.027,3)
        for i in(6,11,49,54):n_=d[2][i];hull(F,'steel2',np.array([p[i]+[.008,0,0],p[i]-[.008,0,0],p[i]+n_*.010,p[i]-n_*.006,p[i]+[0,.055,0]+n_*.012]))
    m.recolor('leather3','leather2');m.flags=[['pelvis',[0,.03,-.225,5],.18,.22,.58,[.10,.012,.008],[.55,.26,.08],.03,.45],['pelvis',[0,.03,.19,-5],.32,.42,.62,[.10,.012,.008],[.55,.26,.08],.04,.5],['chest',[0,.33,.215,-10],.46,.80,.98,[.10,.012,.008],[.55,.26,.08],.06,.5]]
BASE={'tank':lambda hk,sv:tank.build('tank',hk,sv),'swift':lambda hk,sv:others.swift('swift',hk,sv),'mage':lambda hk,sv:others.mage('mage',hk,sv),'great':lambda hk,sv:others.great('great',hk,sv)}
if __name__=='__main__':
    for n in sys.argv[1:] or [a+b for a in('tank_','swift_','mage_','great_') for b in 'crl']:
        try:BASE[n.split('_')[0]](globals()[n],n)
        except Exception:
            import traceback;print('FAIL',n);traceback.print_exc(limit=-3)
