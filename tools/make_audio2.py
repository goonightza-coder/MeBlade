"""Sounds of version 0.5: gold, forge, one voice for every kind of skill, and the songs of the menu and the lords."""
import os
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"make_audio.py")).read().split('save("swing1"')[0];exec(src)
E=lambda d,k:np.exp(-T(d)*k)
def tone(f0,f1,d,k=4,h=(1,.4,.2)):
    t=T(d);p=np.cumsum(f1+(f0-f1)*np.exp(-t*k))/SR;return sum(a*np.sin(2*np.pi*p*(i+1)) for i,a in enumerate(h))
def bell(f,d,k=4,q=((1,1),(2.76,.5),(5.4,.25),(8.9,.12))):
    t=T(d);return sum(a*np.sin(2*np.pi*f*m*t)*np.exp(-t*k*m**.6) for m,a in q)
def grains(n,d,f,s,a=.06,sd=1):
    q=np.random.default_rng(sd);o=np.zeros(int((d+.3)*SR))
    for _ in range(n):
        x=f(q);i=int(q.uniform(0,1)**s*d*SR);o[i:i+len(x)]+=x[:len(o)-i]*q.uniform(.3,1)
    return o
save("coin",rev(mix(*[at(bell(f,.5,9)*g,t) for f,t,g in((1960,0,.7),(2640,.05,1),(2350,.11,.7),(3140,.16,.9),(2790,.23,.5),(3520,.28,.6))]),.6,.2),.7)
an=lambda f,g:mix(metal(f,.55,1.5,3)*.8,thump(150,.14,2.5),hp(nz(.02),3000)*E(.02,200)*4)*g
save("forge",rev(mix(an(1180,.8),at(an(1240,.85),.167),at(an(1180,1.1),.333)),.7,.2))
save("forge_ok",rev(mix(thump(70,.5,4),metal(1480,1.0,1.6,6)*.6,*[at(bell(f,1.3,3)*.7,.05+i*.07) for i,f in enumerate((587.3,880,1174.7,1480,1760))],at(hp(nz(1.),6000)*E(1.,4)*.12,.1)),1.6,.45))
save("forge_bad",rev(mix(metal(210,.5,.5,7),thump(62,.35,4),tone(330,150,.5,7)*E(.5,6)*.6,at(tone(240,110,.55,6)*E(.55,6)*.6,.16)),.7,.2))
save("slam",rev(mix(thump(38,1.2,10),lp(nz(.5),420)*E(.5,9)*8,grains(40,.7,lambda q:bp(q.normal(size=2200),200+q.uniform(0,500),1400)*np.exp(-np.arange(2200)/300)*3,1.6)),1.6,.35))
t=T(.8);save("shadow",rev(mix(bp(nz(.8),200,900)*np.sin(np.pi*(t/.8)**.4)**2*2,tone(160,520,.8,-1.5 if 0 else 2)*np.sin(np.pi*t/.8)**2*.3,hp(nz(.8),4000)*np.sin(np.pi*t/.8)**4*.5),1.4,.5))
save("ice",rev(mix(grains(46,.42,lambda q:bell(q.uniform(1800,5200),.22,22),1.4,sd=4)*.7,hp(nz(.4),3500)*E(.4,12)*.8,thump(120,.25,2),at(bell(2637,1.2,3.4)*.35,.10),at(bell(3520,1.,4)*.25,.2)),1.6,.45))
t=T(1.9);fall=np.clip(t/.9,0,1);save("meteor",rev(mix(bp(nz(1.9),150,900)*np.where(t<.95,fall**2.2,0)*2.4,tone(900,120,.95,2.2)*np.linspace(.05,.5,int(.95*SR)),at(mix(thump(34,.95,13),lp(nz(.95),500)*E(.95,4.5)*8,hp(nz(.12),900)*E(.12,30)*3),.93)),2.,.35))
save("blades",rev(mix(*[at(mix(whoosh(.13,1200,4600)*1.2,metal(2100+90*i,.22,1.5,i)*.35),i*.075) for i in range(4)]),.6,.25))
save("storm",rev(mix(*[at(whoosh(.24,500+90*i,2700+300*i),i*.13) for i in range(4)],at(metal(900,.7,1.2,3)*.35,.42)),.8,.25))
t=T(1.1);save("poison",rev(mix(grains(34,.8,lambda q:tone(q.uniform(180,420),q.uniform(500,1100),.09,-8 if 0 else 14,(1,.2))*np.sin(np.pi*T(.09)/.09),1.,sd=8)*.8,bp(nz(1.1),2500,7000)*np.sin(np.pi*t/1.1)**2*.5,tone(130,90,1.1,3)*E(1.1,3)*.5),1.,.3))
t=T(1.3);g=tone(70,52,1.3,3,(1,.8,.6,.5,.4,.3))*(1+.7*np.sin(2*np.pi*27*t));save("rage",rev(mix(np.tanh(g*1.8)*np.clip(t*9,0,1)*E(1.3,2.4),thump(48,.7,6),lp(nz(1.3),1100)*np.clip(t*7,0,1)*E(1.3,3.5)*2),1.5,.35))
save("light",rev(mix(*[at(bell(f,1.4,2.6)*.6,i*.045) for i,f in enumerate((523.3,784,1046.5,1318.5,1568,2093))],tone(261.6,523.3,1.2,5)*E(1.2,3)*.4,hp(nz(.9),6000)*E(.9,5)*.2),1.9,.55))
save("wave",rev(mix(whoosh(.55,220,1900)*1.4,tone(520,110,.6,5,(1,.7,.5,.3))*E(.6,5)*.7,metal(740,.7,1.3,5)*.3),1.,.3))
save("bash",rev(mix(metal(330,.6,.9,4)*.9,thump(68,.45,8),lp(nz(.16),1200)*E(.16,28)*6),.9,.25))
t=T(1.3);z=np.sign(np.sin(2*np.pi*np.cumsum(90+r.normal(size=len(t))*900)/SR));save("zap",rev(mix(hp(nz(.05),1500)*E(.05,60)*7,hp(z,1200)*E(1.3,9)*.8*(r.random(len(t))>.3),grains(26,.5,lambda q:hp(q.normal(size=700),2500)*np.exp(-np.arange(700)/90)*3,2.,sd=12),lp(nz(1.3),260)*E(1.3,3)*7,thump(46,.8,5)),1.7,.35))
t=T(1.4);save("burn",rev(mix(lp(nz(1.4),600)*np.clip(t*16,0,1)*E(1.4,2.4)*4,bp(nz(1.4),700,2600)*np.clip(t*12,0,1)*E(1.4,3.4)*1.2,grains(40,1.,lambda q:hp(q.normal(size=300),1800)*np.exp(-np.arange(300)/50)*1.6,1.),thump(44,.8,6),tone(300,60,.5,6)*E(.5,6)*.8),1.,.25))
save("warp",rev(mix(tone(1400,240,.35,9)*E(.35,7)*.5,at(tone(260,1500,.4,-1 if 0 else 6)*E(.4,7)*.4,.12),bp(nz(.5),1500,6000)*E(.5,8)),1.2,.5))
# ---- songs. Tails wrap round so the seam is clean
D=lambda n:146.83*2**(n/12)
class Song:
    def __init__(s,bpm,beats):s.bt=60/bpm;s.L=int(beats*s.bt*SR);s.m=np.zeros(s.L)
    def put(s,x,b,g=1):np.add.at(s.m,(int(b*s.bt*SR)+np.arange(len(x)))%s.L,x*g)
    def done(s,n,d,w):
        ir=lp(nz(d)*np.exp(-T(d)*5/d),3800);ir/=np.sqrt((ir**2).sum());m=s.m+w*np.real(np.fft.ifft(np.fft.fft(s.m)*np.fft.fft(np.r_[ir,np.zeros(s.L-len(ir))])));save(n,m,.8,True)
def pad(fs,d,a,cut=1500):
    t=T(d);o=0
    for f in fs:
        for k in(-.35,.3,0):p=f*(1+k*.006)*t+r.random();o=o+(2*(p%1)-1)
    return lp(o,cut)*np.clip(t/a,0,1)*np.clip((d-t)/(d*.4),0,1)
def voice(f,d):
    t=T(d);v=sum(np.sin(2*np.pi*f*h*t+1.6*np.sin(2*np.pi*4.9*t)*h*.35)/h for h in(1,2,3,4));return bp(v+nz(d)*.1,350,2200)*np.sin(np.pi*np.clip(t/d,0,1))**.7
def harp(f,d=1.9):t=T(d);return sum(np.sin(2*np.pi*f*h*t)*np.exp(-t*(2.2+h*1.1))/h**1.4 for h in range(1,7))*np.clip(t*300,0,1)
def drum(f,d=.9,n=.5):return mix(thump(f,d,1),lp(nz(.2),900)*np.exp(-T(.2)*28)*n)
# menu: slow, open, a harp over the clouds
s=Song(72,64);P=[(0,7,12,15),(-4,3,8,12),(-2,5,10,14),(-5,2,7,10),(0,7,12,15),(-4,3,8,12),(3,7,10,15),(-5,2,7,11)]
A=[0,2,1,3,2,1,3,2];mel=[(0,19,3),(3,17,1),(4,15,3),(7,14,1),(8,15,2),(10,17,2),(12,19,4),(16,22,3),(19,19,1),(20,15,3),(23,17,1),(24,14,2),(26,12,2),(28,14,4)]
for i,ch in enumerate(P):
    s.put(pad([D(n-12) for n in ch[:3]]+[D(ch[0]-24)],8*s.bt+1.5,1.6,900),i*8,.10)
    for q in range(16):s.put(harp(D(ch[A[q%8]]+(12 if q%8>4 else 0))),i*8+q*.5,.17 if q%4==0 else .11)
    s.put(thump(52,1.4,1),i*8,.35)
for b,n,l in mel:
    for o in(0,32):s.put(voice(D(n-12 if o else n-12),l*s.bt+.5),b+o,.10);s.put(harp(D(n),2.6),b+o,.10)
s.done("menu",2.6,.42)
# lords: fast and heavy, a choir over war drums
s=Song(144,96);P=[0,0,1,0,-4,-4,-2,1];C={0:(0,3,7),1:(1,5,8),-4:(-4,0,3),-2:(-2,2,5)}
for rep in range(3):
    for i,n0 in enumerate(P):
        b0=rep*32+i*4;ch=C[n0]
        for q in range(16):
            t=T(.13);n=n0-24+(12 if q%8 in(3,6) else 0);p=D(n)*t;s.put(np.tanh(lp(2*(p%1)-1+.6*(2*((p*1.005)%1)-1),1300)*2)*np.exp(-t*15),b0+q*.25,.26)
        for q,g,f in((0,1,48),(.75,.5,70),(1,.55,86),(1.5,.8,48),(2.25,.5,70),(2.5,.9,52),(3,.6,86),(3.5,.75,60),(3.75,.5,70)):s.put(drum(f,.8,.8),b0+q,g*.55)
        for q in(1,3):s.put(mix(bp(nz(.2),700,4500)*E(.2,20),thump(170,.12,1)),b0+q,.32)
        for q in range(8):s.put(hp(nz(.05),6000)*E(.05,80),b0+q*.5,.07)
        if rep or i>3:
            s.put(pad([D(n) for n in ch]+[D(ch[0]-12)],4*s.bt+.6,.08,1900),b0,.09)
            for n in ch:s.put(voice(D(n+12 if rep==2 else n),4*s.bt+.5),b0,.075)
        if i%4==3:
            for k in range(6):s.put(drum(74+9*k,.3,1),b0+2.5+k*.25,.42)
for b,n,l in((64,12,2),(66,15,2),(68,13,3),(71,12,1),(72,8,2),(74,12,2),(76,10,2),(78,13,2),(80,12,2),(82,15,2),(84,20,3),(87,19,1),(88,15,2),(90,13,2),(92,12,4)):s.put(pad([D(n),D(n-12)],l*s.bt+.35,.05,2600),b,.13)
s.done("boss",1.7,.28)
