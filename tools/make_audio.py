import numpy as np, os, subprocess
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve
SR=44100;r=np.random.default_rng(3);O=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../assets/sfx/")
T=lambda d:np.arange(int(d*SR))/SR
nz=lambda d:r.normal(size=int(d*SR))
def bp(x,a,b,o=2):return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2):return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2):return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def mix(*a):
    n=max(map(len,a));o=np.zeros(n)
    for x in a:o[:len(x)]+=x
    return o
def at(x,t):return np.r_[np.zeros(int(t*SR)),x]
def rev(x,d=1.2,w=.25):
    ir=nz(d)*np.exp(-T(d)*5/d);ir=lp(ir,5000);ir/=np.sqrt((ir**2).sum());y=fftconvolve(x,ir);return mix(x,y*w)
def save(n,x,pk=.89,ogg=False):
    x=x/np.abs(x).max();x=np.tanh(x*1.3);x=x/np.abs(x).max()*pk
    if not ogg:x[-300:]*=np.linspace(1,0,300)
    wavfile.write(O+n+".wav",SR,(x*32767).astype(np.int16))
    if ogg:subprocess.check_call(["ffmpeg","-y","-loglevel","error","-i",O+n+".wav","-c:a","libvorbis","-q:a","4",O+n+".ogg"]);os.remove(O+n+".wav")
def whoosh(d,f0,f1):
    t=T(d);x=nz(d);o=np.zeros_like(x);k=8
    for i in range(k):
        c=i/(k-1);f=f0+(f1-f0)*np.sin(np.pi*c);o+=bp(x,f*.7,f*1.4)*np.exp(-((t/d-c)*k*.75)**2)
    return o*np.sin(np.pi*t/d)**1.5
def metal(base,d,bright=1.,seed=0):
    q=np.random.default_rng(seed);t=T(d);o=np.zeros_like(t)
    for m in[1,1.47,1.93,2.71,3.36,4.18,5.43,6.79,8.21,10.3]:
        f=base*m*q.uniform(.985,1.015)
        for df in(0,q.uniform(1.5,5)):o+=np.sin(2*np.pi*(f+df)*t+q.uniform(0,6))*np.exp(-t*(3.2+m*1.1)/d*1.25)*m**(-.55*(2-bright))
    return mix(o,hp(nz(.03),2500)*np.exp(-T(.03)*160)*3.5)
def thump(f,d,s=1):
    t=T(d);return np.sin(2*np.pi*(f*t+f*.6*(1-np.exp(-t*30))/30*3))*np.exp(-t*6/d)*s
save("swing1",whoosh(.26,500,2600));save("swing2",whoosh(.24,650,3100));save("swing_big",mix(whoosh(.5,150,1100),whoosh(.5,400,1800)*.4))
for i,b in enumerate((640,760,560)):save(f"clang{i+1}",rev(mix(metal(b,.8,1.1,i),thump(110,.18,3)),.8,.2))
save("parry",rev(mix(metal(980,1.5,1.5,9),metal(1470,1.2,1.4,4)*.6,thump(90,.3,5)),1.4,.35))
save("block",rev(mix(metal(260,.5,.7,5)*.8,thump(75,.32,6),lp(nz(.12),900)*np.exp(-T(.12)*40)*5),.7,.2))
def hit(s):return mix(bp(nz(.16),500,3200)*np.exp(-T(.16)*32)*2,thump(95,.24,2.2),metal(420+s*60,.3,.8,s)*.18)
save("hit1",hit(1));save("hit2",hit(2));save("crit",rev(mix(hit(3)*1.2,thump(55,.6,3),metal(700,.6,1,8)*.25),1,.3))
save("hurt",rev(mix(thump(60,.4,3),bp(nz(.2),200,1400)*np.exp(-T(.2)*22)*2),.6,.2))
save("step",mix(thump(52,.32,2.5),bp(nz(.14),150,900)*np.exp(-T(.14)*30),metal(300,.16,.7,2)*.1))
t=T(1.7);f=62+34*np.exp(-((t-.35)/.4)**2)+4*np.sin(2*np.pi*23*t);p=np.cumsum(f)/SR;saw=2*(p%1)-1+.7*(2*((p*.5)%1)-1)
g=(bp(saw,250,700)*1.5+bp(saw,900,1500)*.8+lp(saw,200)+bp(nz(1.7),400,2200)*.5*(1+saw))*np.clip(t/.12,0,1)*np.exp(-np.clip(t-.7,0,9)*3.4)
save("roar",rev(np.tanh(g*2),2,.4))
sh=np.zeros(int(1.1*SR))
for _ in range(38):
    a=r.uniform(0,.45)**1.3;q=metal(r.uniform(1500,4200),.25,1.3,int(r.integers(1e6)))*r.uniform(.1,.6);i=int(a*SR);sh[i:i+len(q)]+=q
save("break",rev(mix(sh,thump(48,.9,9),hp(nz(.25),1200)*np.exp(-T(.25)*16)*3),1.6,.35))
t=T(1.8);save("thunder",rev(mix(hp(nz(.09),900)*np.exp(-T(.09)*45)*5,lp(nz(1.8),320)*np.exp(-t*2.3)*7*(1+.6*np.sin(2*np.pi*7*t)),thump(42,1.1,3)),2,.4))
t=T(1.2);save("fire",mix(lp(nz(1.2),700)*np.clip(t*12,0,1)*np.exp(-t*2.8)*3,bp(nz(1.2),900,3500)*np.exp(-t*4)*np.clip(t*9,0,1),thump(60,.6,1)))
o=np.zeros(1)
for i,f in enumerate((587.3,740,880,1174.7,1480)):tt=T(1.4);o=mix(o,at((np.sin(2*np.pi*f*tt)+.3*np.sin(4*np.pi*f*tt))*np.exp(-tt*3.2),i*.08))
save("heal",rev(o,1.8,.5))
t=T(1);save("charge",rev(mix(np.sin(2*np.pi*(180*t+260*t*t))*t*.6,bp(nz(1),600,4000)*t**2*1.4,at(thump(50,.8,3),.95)),1.5,.35))
save("tap",mix(metal(1300,.12,1,3)*.4,thump(300,.05,.6)),.5)
def chord(fs,d,a=.3):
    t=T(d);o=0
    for f in fs:
        for k in(-.35,.3,0):
            p=(f*(1+k*.006)*t+r.random());o=o+(2*(p%1)-1)
    return lp(o,1500)*np.clip(t/a,0,1)*np.clip((d-t)/(d*.4),0,1)
D=lambda n:146.83*2**(n/12)
save("win",rev(mix(chord([D(-12),D(0),D(7),D(12),D(16)],3.2,.05)*.5,thump(55,1.2,6),at(chord([D(4),D(12),D(19)],2.3,.1)*.35,.7)),2.5,.5))
save("lose",rev(mix(chord([D(-24),D(-12),D(-5),D(-9)],3.4,.2)*.5,thump(45,1.4,6),at(thump(45,1.2,4),1.1)),2.5,.5))
# music, a 32 s loop: 90 bpm, 12 bars; tails wrap round so the seam is clean
bpm=90;bt=60/bpm;L=int(48*bt*SR);m=np.zeros(L)
def put(x,b,g=1):
    i=(int(b*bt*SR)+np.arange(len(x)))%L;np.add.at(m,i,x*g)
def drum(f,d=.9,n=.5):return mix(thump(f,d,1),lp(nz(.2),900)*np.exp(-T(.2)*28)*n)
prog=[(0,3,7),(-4,0,3),(-2,2,5),(0,3,7),(-4,0,3),(-5,-1,2)]
for i,ch in enumerate(prog):
    put(chord([D(n-12) for n in ch]+[D(ch[0]-24)],8*bt+1.2,1.0),i*8,.13)
    t=T(8*bt+1);v=sum(np.sin(2*np.pi*D(n+12)*t+1.5*np.sin(2*np.pi*4.8*t+n)*.7) for n in ch);put(bp(v+nz(8*bt+1)*.12,300,1800)*np.sin(np.pi*t/t[-1])**.8,i*8,.075)
for b in range(12):
    for q,g in((0,1),(.75,.45),(1.5,.7),(2.5,.6),(3,.8),(3.5,.4)):put(drum(58 if q in(0,3) else 82),b*4+q,g*.62)
    for q in range(8):put(hp(nz(.05),5000)*np.exp(-T(.05)*90),b*4+q*.5,.05 if q%2 else .09)
    root=prog[b//2][0]
    for q in range(16):
        t=T(.16);p=D(root-12+(12 if q%4==2 else 0))*t;put(lp(2*(p%1)-1,900)*np.exp(-t*17),b*4+q*.25,.16)
for b in(3.5,7.5,11.5):
    for k in range(4):put(drum(100+12*k,.35),b*4+k*.5-.0,.4)
ir=nz(1.8)*np.exp(-T(1.8)*3);ir=lp(ir,3500);ir/=np.sqrt((ir**2).sum());m=m+.3*np.real(np.fft.ifft(np.fft.fft(m)*np.fft.fft(np.r_[ir,np.zeros(L-len(ir))])))
save("music",m,.8,True)
L2=SR*12;F=np.fft.rfftfreq(L2,1/SR);s=np.fft.irfft(np.fft.rfft(r.normal(size=L2))*np.exp(-((np.log(F+1)-np.log(330))/.75)**2));t=T(12);s*=.6+.4*np.sin(2*np.pi*t/12)*np.sin(2*np.pi*t/4)
save("wind",s,.5,True)
