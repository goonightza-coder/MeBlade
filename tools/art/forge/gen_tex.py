"""Tiling detail maps: rg = normal, b = height (0 deep .. 1 high), a = roughness factor/2"""
import numpy as np,cv2
rng=np.random.default_rng(3);S=1024
def fft_noise(S,beta,lo=1,hi=1e9,ax=1.,seed=0):
    r=np.random.default_rng(seed);f=np.fft.fftfreq(S)*S;X,Y=np.meshgrid(f,f);k=np.sqrt((X*ax)**2+(Y/ax)**2);k[0,0]=1
    a=k**(-beta/2)*((k>=lo)&(k<=hi));a[0,0]=0;n=np.fft.ifft2(np.fft.fft2(r.normal(size=(S,S)))*a).real;return n/n.std()
def pack(n,h,strength,rough,px=1.):
    """h in pixels of height"""
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2*strength;gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2*strength
    N=np.stack([-gx,gy,np.ones_like(h)],2);N/=np.linalg.norm(N,axis=2,keepdims=True)   # Godot: green up
    lo,hi=np.percentile(h,[1,99]);b=np.clip((h-lo)/(hi-lo+1e-9),0,1)
    o=np.stack([b,N[...,1]*.5+.5,N[...,0]*.5+.5,np.clip(rough,0,2)/2],2)
    cv2.imwrite('tex/%s.png'%n,(o*255+.5).astype(np.uint8))
def wrapline(im,p,q,c,w):
    for dx in(-S,0,S):
        for dy in(-S,0,S):
            cv2.line(im,(int((p[0]+dx)*16),int((p[1]+dy)*16)),(int((q[0]+dx)*16),int((q[1]+dy)*16)),c,w,cv2.LINE_AA,4)
# steel: soft hammering, fine scratches, smudges
h=fft_noise(S,3.4,3,40,seed=1)*1.6;sc=np.zeros((S,S),np.float32)
for i in range(620):
    p=rng.random(2)*S;a=rng.normal(.5,.5) if i%3 else rng.random()*6.28;l=rng.gamma(2,38);wrapline(sc,p,p+np.array([np.cos(a),np.sin(a)])*l,float(rng.uniform(.15,1)),1)
pit=np.clip(fft_noise(S,.6,60,300,seed=4)-2.1,0,2)
sm=fft_noise(S,2.6,1,60,seed=5);r=1+.20*sm+.55*sc+.35*np.clip(pit,0,1)
pack('steel',h-sc*.55-pit*.8,.55,r)
# leather: cells and creases
pts=rng.random((2600,2))*S;q=np.concatenate([pts+[dx,dy] for dx in(-S,0,S) for dy in(-S,0,S)])
from scipy.spatial import cKDTree
X,Y=np.meshgrid(np.arange(S)+.5,np.arange(S)+.5);wx=fft_noise(S,3,2,30,seed=7)*5;wy=fft_noise(S,3,2,30,seed=8)*5
d,_=cKDTree(q).query(np.stack([(X+wx).ravel(),(Y+wy).ravel()],1),k=2);cell=(d[:,1]-d[:,0]).reshape(S,S)
le=np.clip(cell/7,0,1)**.6;cr=np.abs(fft_noise(S,2.6,3,24,ax=1.3,seed=9));cr=np.clip(cr/.12,0,1)**.7
pack('leather',le*2.0+cr*2.4+fft_noise(S,1.5,60,400,seed=10)*.12,.8,1.12-.25*le*cr+.10*fft_noise(S,2.4,1,30,seed=11))
# woven cloth
n=128;u=X/S*n;v=Y/S*n;ov=((np.floor(u)+np.floor(v))%2)
wa=np.sqrt(np.clip(1-((u%1)*2-1)**2*.9,0,1));we=np.sqrt(np.clip(1-((v%1)*2-1)**2*.9,0,1))
A=wa*(.55+.45*np.cos(((v%2)-.5-np.floor(u)%2)*np.pi));B=we*(.55-.45*np.cos(((u%2)-.5-np.floor(v)%2)*np.pi)+.0)
hc=np.maximum(A,B)*2.2+fft_noise(S,2.2,2,200,seed=12)*.35
pack('cloth',hc,.55,1+.08*fft_noise(S,2,1,60,seed=13))
# mail: rows of riveted rings
S2=S;n=16;h=np.zeros((S,S));c=S/n
for row in range(2*n):
    for col in range(-1,n+1):
        cx=(col+(.5 if row%2 else 0))*c+c/2;cy=row*c/2+c/4
        for oy in(0,S,-S):
            x0,x1,y0,y1=[int(t) for t in(cx-c*.75,cx+c*.75,cy+oy-c*.75,cy+oy+c*.75)]
            if y1<0 or y0>=S:continue
            xs=np.arange(x0,x1);ys=np.arange(max(y0,0),min(y1,S));xx,yy=np.meshgrid(xs,ys);dx=xx-cx;dy=(yy-cy-oy)
            rr=np.sqrt(dx**2+(dy*1.08)**2);t=np.clip(1-((rr-c*.46)/(c*.135))**2,0,1);z=np.sqrt(t)*c*.13+np.where(t>0,(dx/c)*(1 if row%2 else -1)*c*.22+c*.2,0)
            if len(ys)==0:continue
            sub=h[ys[0]:ys[-1]+1];ix=xs%S;cur=sub[:,ix];sub[:,ix]=np.where(t>0,np.maximum(cur,z),cur)
pack('mail',h,.95,.9+.25*(h<2)+.08*fft_noise(S,2,1,40,seed=14))
# engraved scrolls, drawn as vines on a band (tiles along u) 
import cairocffi as cairo
def scroll(W,H,fn):
    s=cairo.ImageSurface(cairo.FORMAT_A8,W,H);c=cairo.Context(s);c.set_line_cap(cairo.LINE_CAP_ROUND)
    for dx in(-W,0,W):c.save();c.translate(dx,0);fn(c,W,H);c.restore()
    a=np.frombuffer(s.get_data(),np.uint8).reshape(H,s.get_stride())[:,:W].astype(np.float32)/255;return a
def spiral(c,x,y,r,a0,turns,sgn,w):
    n=60;pr=None
    for i in range(n+1):
        t=i/n;R=r*(1-t)**.85+r*.10;a=a0+sgn*turns*6.283*t;p=(x+R*np.cos(a),y+R*np.sin(a))
        if pr:c.set_line_width(w*(1-.55*t));c.move_to(*pr);c.line_to(*p);c.stroke()
        pr=p
    c.arc(pr[0],pr[1],w*.75,0,6.29);c.fill()
def leaf(c,x,y,a,l,w):
    c.save();c.translate(x,y);c.rotate(a);c.move_to(0,0);c.curve_to(l*.3,-w,l*.8,-w*.7,l,0);c.curve_to(l*.7,w*.25,l*.3,w*.45,0,0);c.fill();c.restore()
def vine(c,W,H):
    m=H/2;per=W/4
    c.set_line_width(H*.045)
    c.move_to(0,m)
    for i in range(4):c.curve_to(i*per+per*.33,m+(H*.42 if i%2 else -H*.42),i*per+per*.67,m+(H*.42 if i%2 else -H*.42),(i+1)*per,m)
    c.stroke()
    for i in range(4):
        g=1 if i%2 else -1;x=i*per+per*.5;spiral(c,x,m-g*H*.02,H*.235,-1.57*g+3.14*(g<0)*0,1.35,g,H*.05)
        for k,(dx,a) in enumerate(((.12,-.9),(.30,-.4),(.72,-2.5),(.90,-2.2))):leaf(c,i*per+per*dx,m+g*H*(.16 if k in(1,2) else .05),-g*a*-1,H*.21,H*.075)
W_,H_=1024,256;a=scroll(W_,H_,vine)
def smooth(a):
    d=cv2.distanceTransform((a>.5).astype(np.uint8),cv2.DIST_L2,5);return np.sqrt(np.clip(d,0,9)/9)*.7+.3*a
b=cv2.GaussianBlur(smooth(a).astype(np.float32),(0,0),1.2)
bd=np.zeros((H_,W_),np.float32);yy=np.arange(H_)[:,None]
for e in(14,H_-15):bd+=np.clip(1-np.abs(yy-e)/6,0,1)
h=np.maximum(b,np.sqrt(bd));full=np.tile(h,(4,1));S=1024
pack('vine',full*5,.9,1.05-.35*full+.1*fft_noise(S,2,1,40,seed=15))
cv2.imwrite('tex/vine_mask.png',(np.clip(full,0,1)*255).astype(np.uint8))
# skin pores
h=-np.clip(fft_noise(S,.2,90,230,seed=20)-.9,0,2)*.9+fft_noise(S,1.4,20,200,seed=21)*.35;pack('skin',h,.5,1+.08*fft_noise(S,2,2,60,seed=22))
# wood
g=fft_noise(S,2.2,1,300,ax=.13,seed=23);pack('wood',g*1.4,.6,1+.1*g)
# hair strands: colour variation in r, alpha in a; four locks side by side
def strands(name,dens,wmin,wmax,fray,seed):
    r=np.random.default_rng(seed);H,W=1024,1024;ss=2;al=np.zeros((H,W),np.float32);sh=np.zeros((H,W),np.float32)
    for k in range(4):
        x0=k*256+128
        for i in range(dens):
            t=r.normal(0,.42);t=np.clip(t,-1,1);x=x0+t*88;ln=H*(1-fray*r.random()**1.6*(.35+.65*abs(t)));am=r.uniform(-16,16);ph=r.uniform(0,6.28);dr=r.uniform(-14,14)-t*26
            ys=np.linspace(r.uniform(0,1)**1.4*150,ln,26);xs=x+am*np.sin(ys/H*r.uniform(2,5)+ph)-am*np.sin(ph)+dr*(ys/H)**2
            v=float(r.uniform(.12,1));w=r.uniform(wmin,wmax)
            for j in range(25):
                th=max(1,int(round(w*(1-.7*(j/25)**2))))
                p,q=(int(xs[j]*16),int(ys[j]*16)),(int(xs[j+1]*16),int(ys[j+1]*16))
                cv2.line(al,p,q,1.,th,cv2.LINE_AA,4);cv2.line(sh,p,q,v,th,cv2.LINE_AA,4)
    y=np.arange(H)[:,None]/H;sh=sh*(.45+.55*np.clip(y*3,0,1));o=np.stack([sh]*3+[al],2);cv2.imwrite('tex/%s.png'%name,(np.clip(o,0,1)*255).astype(np.uint8))
strands('hair',240,1.,2.7,.55,31);strands('fur',170,1.,2.4,.80,32)
