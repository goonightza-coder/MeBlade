import numpy as np, cv2, os
from scipy.ndimage import map_coordinates, gaussian_filter
rng=np.random.default_rng(7)
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../assets/tex/")
def sv(n,a): cv2.imwrite(O+n,np.clip(a[...,::-1] if a.ndim==3 else a,0,255).astype(np.uint8))
def fbm_tile(n,base=4,octs=6,gain=.5,seed=0):
    r=np.random.default_rng(seed);o=np.zeros((n,n));amp=1;t=0
    y,x=np.mgrid[0:n,0:n]/n
    for k in range(octs):
        f=base*2**k
        if f>n//2:break
        g=r.random((f,f));o+=amp*map_coordinates(g,[y*f,x*f],order=3,mode='grid-wrap');t+=amp;amp*=gain
    return o/t
def normal(h,s,wrap=True):
    if wrap: dx=np.roll(h,-1,1)-np.roll(h,1,1);dy=np.roll(h,-1,0)-np.roll(h,1,0)
    else: dy,dx=np.gradient(h);dx=dx*2;dy=dy*2
    n=np.dstack([-dx*s,dy*s,np.ones_like(h)]);n/=np.linalg.norm(n,axis=2,keepdims=True)
    return (n*.5+.5)*255
# ---- stone blocks (tile)
N=1024;y,x=np.mgrid[0:N,0:N]
f1=fbm_tile(N,4,7,.55,1);f2=fbm_tile(N,16,5,.6,2);f3=fbm_tile(N,2,4,.5,3)
rows=4;rh=N//rows;h=np.zeros((N,N));tone=np.zeros((N,N))
wx=(f2-.5)*14;wy=(f1-.5)*14
yy=(y+wy)%N;row=(yy//rh).astype(int);fy=yy%rh
r=np.random.default_rng(5);d=np.full((N,N),1e9)
for q in range(rows):
    cuts=np.sort((np.array([0,.27,.55,.8])+r.uniform(-.05,.05,4)+q*.13)%1)*N
    m=row==q;xx=(x+wx)%N
    dd=np.min([np.minimum(abs(xx-c),N-abs(xx-c)) for c in cuts],0);idx=np.searchsorted(cuts,xx)%4
    d=np.where(m,np.minimum(dd,np.minimum(fy,rh-fy)),d);tone=np.where(m,r.uniform(-1,1,4)[idx],tone)
edge=np.clip(d/13,0,1)**.6
crack=np.clip(1-abs(fbm_tile(N,3,6,.6,9)-.5)*55,0,1)*(f3>.52)
h=edge*.55+f1*.35+f2*.18-crack*.12
v=.42+.16*tone*.5+(f1-.5)*.5+(f2-.5)*.25;v*=.35+.65*edge;v*=1-.45*crack
moss=np.clip((f3-.55)*5,0,1)*np.clip(1.4-edge,0,1)
c=np.dstack([v*1.05,v*.99,v*.9]);c=c*(1-moss[...,None]*.6)+np.array([.16,.2,.1])*moss[...,None]*.6
sv("stone_a.png",c*255);sv("stone_n.png",normal(gaussian_filter(h,.8,mode='wrap'),11));sv("stone_r.png",(.95-.25*edge*(f1))*255)
# ---- metal detail
N=512;g=fbm_tile(N,6,6,.6,21);s=np.zeros((N,N),np.float32)
for _ in range(420):
    a=rng.uniform(0,np.pi);L=rng.uniform(8,70);p=rng.uniform(0,N,2);e=p+L*np.array([np.cos(a),np.sin(a)])
    cv2.line(s,tuple(p.astype(int)),tuple(e.astype(int)),float(rng.uniform(.2,1)),1,cv2.LINE_AA)
dent=gaussian_filter(rng.random((N,N)),9,mode='wrap');dent=(dent-dent.min())/np.ptp(dent)
sv("metal_n.png",normal(g*.5+dent*1.1-s*.05,5))
sv("metal_r.png",(.30+.42*np.clip(g-.25,0,1)+.18*s)*255)
grime=np.clip((fbm_tile(N,3,6,.6,33)-.38)*2.6,0,1);sv("metal_a.png",np.dstack([.55+.45*grime]*3)*255)
# ---- cloth
N=256;y,x=np.mgrid[0:N,0:N];w=np.where(((x//4)+(y//4))%2==0,np.sin(x*np.pi/4),np.sin(y*np.pi/4))**2
sv("cloth_n.png",normal(w*.5+fbm_tile(N,4,5,.5,4),2.2))
# ---- arena floor, a carved disc
N=2048;y,x=np.mgrid[0:N,0:N];u=(x-N/2+.5)/(N/2);w=(y-N/2+.5)/(N/2)
n1=np.tile(fbm_tile(1024,4,7,.55,41),(2,2));n2=np.tile(fbm_tile(1024,20,5,.6,42),(2,2));big=cv2.resize(fbm_tile(512,2,5,.5,43),(N,N),interpolation=cv2.INTER_CUBIC)
u2=u+(n1-.5)*.008;w2=w+(n2-.5)*.006
R=np.hypot(u2,w2);A=np.arctan2(w2,u2)%(2*np.pi)
rings=[0,.13,.30,.36,.52,.68,.84,1.0,1.5];cnt=[1,8,48,12,18,24,30,36]
gap=np.full((N,N),9.);tone=np.zeros((N,N));r=np.random.default_rng(11)
for i in range(8):
    a,b=rings[i],rings[i+1];m=(R>=a)&(R<b);k=cnt[i];ph=r.uniform(0,1)
    t=(A/(2*np.pi)*k+ph);da=np.minimum(t%1,1-t%1)/k*2*np.pi*R if k>1 else np.full_like(R,9.)
    dd=np.minimum(np.minimum(R-a if i else 9.,b-R),da);gap=np.where(m,dd,gap);tone=np.where(m,r.uniform(-1,1,k+1)[(t.astype(int))%k],tone)
edge=np.clip(gap/.006,0,1)**.7
# carved marks: star in the middle, strokes in the rune ring (own design)
carve=np.zeros((N,N),np.float32);P=lambda rr,a:(int((N/2+rr*N/2*np.cos(a))*16),int((N/2+rr*N/2*np.sin(a))*16))
def ln(p,q,t=5):cv2.line(carve,p,q,1.,t,cv2.LINE_AA,4)
for k in range(8):
    a=k*np.pi/4;ln(P(.03,a+np.pi/8),P(.27 if k%2==0 else .2,a),5);ln(P(.03,a-np.pi/8),P(.27 if k%2==0 else .2,a),5)
for k in range(48):
    a0=(k+.5)*2*np.pi/48;hh=.05
    pts=[P(.33+r.choice([-1,0,1])*.018,a0+r.choice([-1,0,1])*.035) for _ in range(4)]
    for p,q in zip(pts,pts[1:]):ln(p,q,4)
for rr in(.145,.285):cv2.circle(carve,(N//2,N//2),int(rr*N/2),1.,4,cv2.LINE_AA)
for k in range(24):
    a=k*2*np.pi/24;ln(P(.70,a),P(.82,a+np.pi/24),4);ln(P(.82,a+np.pi/24),P(.70,a+np.pi/12),4)
crack=np.clip(1-abs(n1-.5)*60,0,1)*(big>.5)
v=.40+.07*tone+(n1-.5)*.45+(n2-.5)*.22;v*=.3+.7*edge;v*=1-.45*crack;v*=1-.5*carve;v*=.75+.5*big
moss=np.clip((big-.56)*6,0,1)*np.clip(1.5-edge,0,1)*.6
c=np.dstack([v*1.06,v*.98,v*.88]);c=c*(1-moss[...,None])+np.array([.17,.2,.1])*moss[...,None]
sv("floor_a.png",c*255);h=edge*.5+n1*.32+n2*.16-crack*.12-carve*.35+tone*.05
sv("floor_n.png",normal(gaussian_filter(h,.9),12,False))
wet=np.clip((.48-big)*7,0,1);sv("floor_r.png",(.9-.2*n1-.42*wet)*255);sv("floor_e.png",gaussian_filter(carve,1.2)*(np.hypot(u,w)<.37)*255)
# ---- sky (linear HDR): sunset above a sea of clouds
W,H=2048,1024;V,U=np.mgrid[0:H,0:W];th=(V+.5)/H*np.pi;ph=((U+.5)/W-.5)*2*np.pi
dy=np.cos(th);dx=np.sin(th)*np.sin(ph);dz=-np.sin(th)*np.cos(ph)
el,az=np.radians(11),np.radians(-20);S=np.array([np.cos(el)*np.sin(az),np.sin(el),-np.cos(el)*np.cos(az)])
mu=np.clip(dx*S[0]+dy*S[1]+dz*S[2],-1,1);ang=np.degrees(np.arccos(mu))
lat=rng.random((256,256))
def f2d(px,py,octs=6,g=.55):
    o=0;a=1;t=0
    for k in range(octs):
        o=o+a*map_coordinates(lat,[(py*2**k+37*k)%256,(px*2**k+91*k)%256],order=1,mode='grid-wrap');t+=a;a*=g
    return o/t
L=lambda a,b,t:a+(b-a)*t[...,None]
C=lambda *v:np.array(v,float)
up=np.clip(dy,0,1);sun=np.clip((mu+1)/2,0,1)
hor=L(C(.30,.26,.42),C(1.55,.62,.24),sun**5);zen=L(C(.05,.08,.2),C(.14,.2,.4),sun**2)
sky=hor+(zen-hor)*(1-np.exp(-up*4.2))[...,None]
sky+=C(1.6,.75,.28)*np.exp(-ang/13)[...,None]*1.6+C(3,2,1.1)*np.exp(-ang/3.2)[...,None]*2.2
k=1/(up+.07);cx,cz=dx*k,dz*k
c1=f2d(cx*1.1+3,cz*2.4+5);c1=c1+.25*(f2d(cx*5,cz*9,4)-.5);cov=np.clip((c1-.50)*5,0,1)*np.clip(up*9,0,1)
lit=np.clip((f2d(cx*1.1+3+S[0]*.18,cz*2.4+5+S[2]*.3)-c1)*-4+.5,0,1)
cc=L(C(.17,.12,.22),C(1.7,.72,.36),np.clip(lit*.55+sun**6*.7,0,1))
sky=sky*(1-cov[...,None]*.85)+cc*cov[...,None]*.85
# mountains
def ridge(seed,n,p):
    r=np.random.default_rng(seed);t=(ph/(2*np.pi)+.5)[0];o=0;a=1;s=0
    for k in range(7):
        g=r.random(n*2**k);v=np.interp(t*len(g),np.arange(len(g)+1),np.r_[g,g[0]]);o=o+a*(1-abs(2*v-1));s+=a;a*=.5
    return (o/s)**p
elev=np.degrees(np.arcsin(dy));out=sky
def spires(hh,at,scale):
    d=(np.degrees(ph[0])-at)
    for o,w,ht in[(0,.55,7.5),(-1.3,.4,4.6),(1.2,.45,5.4),(2.3,.3,3.2),(-2.3,.3,2.7)]:
        q=abs(d-o*scale)/(w*scale);hh=np.maximum(hh,np.where(q<1,2.2+ht*scale*(.68+.32*np.clip(1-q*1.05,0,1)),-9))
    return hh
for i,(sd,n,top,col,sp) in enumerate([(3,9,8.5,C(.62,.34,.32),None),(4,12,6.2,C(.36,.21,.27),(27,1.1)),(8,16,3.4,C(.17,.11,.19),None)]):
    hh=ridge(sd,n,1.6)*top*1.35-1.5
    if sp: hh=spires(hh,*sp)
    m=np.clip((hh[None]-elev)/.12,0,1)*(elev>-6)
    warm=np.clip(1-ang/60,0,1)**2;col2=L(col,C(1.25,.55,.27),warm*(.75-.2*i))
    low=np.exp(-np.clip(elev+1,0,99)/2.2);col2=L2=col2+(C(.95,.52,.40)-col2)*(low*.75)[...,None]
    out=out*(1-m[...,None])+col2*m[...,None]
dn=np.clip(-dy,0,1);k=1/(dn+.035);px,pz=dx*k,dz*k
c=f2d(px*.55,pz*.55,6,.5);cs=f2d(px*.55+S[0]*.16,pz*.55+S[2]*.16,6,.5);li=np.clip(.45+(c-cs)*5,0,1)
sea=L(C(.13,.11,.22),C(1.5,.72,.42),np.clip(li*.62+sun**5*.5,0,1));sea*=(.45+1.0*c)[...,None]
sea=sea+(C(1.05,.55,.40)*(.5+.8*sun[...,None]**3)-sea)*np.exp(-dn*11)[...,None]
m=np.clip((-elev-.3+(c-.5)*3)/1.4,0,1)[...,None];out=out*(1-m)+sea*m
cv2.imwrite(O+"sky.hdr",out[...,::-1].astype(np.float32))
sv("_sky_preview.png",255*np.clip(1-np.exp(-out*1.1),0,1)**(1/2.2))
# ---- soft sprites
N=128;y,x=np.mgrid[0:N,0:N];r_=np.hypot(x-63.5,y-63.5)/64
g=np.clip(1-r_,0,1)**2.2*255;cv2.imwrite(O+"glow.png",np.dstack([np.full((N,N),255)]*3+[g]).astype(np.uint8))
N=256;q=fbm_tile(N,3,6,.55,77);y,x=np.mgrid[0:N,0:N];r_=np.hypot(x-127.5,y-127.5)/128
a=np.clip((q-.32)*2.4,0,1)*np.clip(1-r_,0,1)**1.3*255;cv2.imwrite(O+"puff.png",np.dstack([np.full((N,N),255)]*3+[a]).astype(np.uint8))
print("ok")
