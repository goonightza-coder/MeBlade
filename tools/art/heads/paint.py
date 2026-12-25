import sys;sys.path.insert(0,'/home/claude/anime')
from face1 import *
S=1024
REF=np.array([.925,.775,.705])
def paint(who,face,man=False,C_={}):
    d=np.load('out/%s_skin.npz'%who);uv,t=d['uv'],d['t'];ey,ex=float(d['ey']),float(d['ex']);mo,no=d['mo'],d['no']
    o,m=raster(uv,d['ps'].astype(np.float32),t,S);x,y,z=[o[...,k].astype(np.float64) for k in range(3)]
    my=mo[1]-(.0014 if man else .0045);ny=no[1]-(.0005 if man else .0016);ax=np.abs(x);fr=np.where(z<-.03,1,0)*m
    g=lambda a,s:np.exp(-(a/s)**2)
    rng=np.random.RandomState(3)
    def noise(s):
        n=cv2.GaussianBlur(rng.randn(S,S).astype(np.float32),(0,0),s);return n/n.std()
    C=np.ones((S,S,3))*REF
    def over(col,a):
        a=np.clip(a,0,1)[...,None];C[:]=C*(1-a)+np.array(col)*a
    def mul(col,a):
        a=np.clip(a,0,1)[...,None];C[:]=C*(1-a*(1-np.array(col)))
    C*=(1+.005*noise(26)+.003*noise(5))[...,None]
    # warm places: cheeks, nose tip, chin, lids
    mul([1.0,.80,.79],(.15 if man else .55)*np.exp(-((ax-.043)/.020)**2-((y-(ey-.034))/.015)**2)*fr)
    mul([1.0,.86,.84],.45*np.exp(-(x/.010)**2-((y-ny)/.008)**2)*fr)
    mul([1.0,.90,.88],.40*np.exp(-(x/.015)**2-((y-(my-.026))/.010)**2)*fr)
    mul([.90,.70,.66],.55*np.exp(-((ax-ex)/.030)**2-((y-(ey+.004))/.017)**2)*fr)
    mul([.80,.55,.52],.45*np.exp(-((ax-ex-.016)/.015)**2-((y-(ey+.003))/.010)**2)*fr)  # shade at the outer lid
    # fold of the lid
    fy=ey+.0185+.0025*np.cos((ax-ex)/.026*1.45)-.0035*((ax-ex)/.026)**2-.0030
    k=np.clip(1-((ax-ex-.002)/.027)**2,0,1)**.5
    mul([.60,.38,.34],.75*g(y-fy,.0007)*k*fr);mul([.85,.66,.62],.5*g(y-fy+.0012,.0022)*k*fr)
    # nose: shade under and beside, two soft holes
    mul([.80,.58,.53],.45*np.exp(-(x/.0080)**2-((y-(ny-.0062))/.0028)**2)*fr)
    mul([.45,.24,.21],.80*np.exp(-((ax-.0042)/.0017)**4-((y-(ny-.0046)-.10*(ax-.0042))/.0010)**2)*fr)
    mul([.88,.70,.66],.35*np.exp(-((ax-.0088)/.0016)**2-((y-(ny-.0008))/.0036)**2)*fr)
    mul([.90,.75,.72],.25*np.exp(-((ax-.0075)/.003)**2-((y-(ey-.004))/.012)**2)*fr)
    # lips
    W=.0195 if man else .0168;u=np.clip(ax/W,0,1.5);line=my+.0007*np.cos(u*3.1)-.0002+.0010*u**3
    up=(.0034 if man else .0052)*(1-u**2.1)*(1-.20*g(ax,.0022))*(1+.10*g(ax-.0045,.003));lo=(.0050 if man else .0068)*np.sqrt(np.clip(1-u**2.2,0,1))
    s=.0006
    sm=lambda q:np.clip(.5+q/(2*s),0,1)
    U=sm(line+up-y)*sm(y-line)*np.where(u<1,1,0)*fr;Lw=sm(y-(line-lo))*sm(line-y)*np.where(u<1,1,0)*fr
    streak=1+.05*np.sin(x*2600+6*np.sin(x*700))
    over([.80,.42,.41] if not man else [.82,.60,.54],.88*cv2.GaussianBlur(U,(0,0),2.2));over([.89,.50,.48] if not man else [.89,.67,.61],.86*cv2.GaussianBlur(Lw,(0,0),2.6))
    C[:]*=(1+(streak-1)*np.clip(U+Lw,0,1)*.5)[...,None]
    mul([.38,.15,.15],.92*g(y-line,.00065)*np.clip((1.04-u)/.10,0,1)*fr);mul([.62,.36,.35],.5*g(y-line,.0018)*np.clip((1.08-u)/.2,0,1)*fr)
    mul([.75,.52,.48],.45*np.exp(-((ax-W)/.0022)**2-((y-line)/.0018)**2)*fr)
    mul([.86,.70,.66],.45*np.exp(-(x/.010)**2-((y-(line-lo-.0026))/.0018)**2)*fr)
    if C_.get('stubble'): # a short beard along the jaw and round the mouth
        jaw=np.clip((my+.004-y)/.010,0,1)*np.clip((ax-.006)/.010+.35*(y<my-.012),0,1)+.8*np.exp(-((y-(my+.0085))/.0030)**2)*(ax<.022)
        mul([.52,.46,.45],.55*cv2.GaussianBlur(np.clip(jaw,0,1)*m.astype(float),(0,0),7)*m*np.clip((-.004-z)/.02,0,1)*(1-np.clip(U+Lw,0,1))*(.80+.20*np.clip(noise(1.0),-1,1)))
    # ears keep the first painting
    v=V('view/m/%s.glb'%face);b,_=v.bv(next(x for x in v.j['images'] if '_Face_00' in x['name'] and 'nml' not in x['name'] and 'out' not in x['name'])['bufferView'])
    q=cv2.cvtColor(cv2.imdecode(np.frombuffer(b,np.uint8),1),cv2.COLOR_BGR2RGB)/255.;q=cv2.resize(q,(S,S));base=np.array([.95,.81,.735]);e=~m
    lum=cv2.GaussianBlur(q,(0,0),2.5).mean(2)/base.mean();C[e]=(REF*(np.clip(lum,.5,1.03)[...,None]**np.array([.8,1.5,1.6])))[e]
    im=np.clip(C*255,0,255).astype(np.uint8)
    # bleed a little over the seams of the face
    er=cv2.erode(m.astype(np.uint8),np.ones((3,3)))
    # height, in metres
    H=.0010*cv2.GaussianBlur(U,(0,0),3.2)+.0014*cv2.GaussianBlur(Lw,(0,0),3.6)-.0010*g(y-line,.0010)*np.clip((1.05-u)/.1,0,1)*fr
    H-=.0007*g(y-fy,.0010)*k*fr
    H-=.0010*np.exp(-((ax-.0042)/.0018)**2-((y-(ny-.0046))/.0011)**2)*fr
    H-=.0006*np.exp(-((ax-.0093)/.0011)**2-((y-ny)/.004)**2)*fr
    H+=.0006*np.exp(-((ax-.0018)/.0008)**2-((y-(line+up+.005))/.005)**2)*fr*.6
    H+=np.clip(U+Lw,0,1)*.00006*np.sin(x*2600+6*np.sin(x*700))+.000010*noise(1.2)*m
    gx=cv2.Sobel(H,cv2.CV_64F,1,0,ksize=3)/8;gy=cv2.Sobel(H,cv2.CV_64F,0,1,ksize=3)/8
    du=np.linalg.norm(np.stack([cv2.Sobel(a,cv2.CV_64F,1,0,ksize=3)/8 for a in(x,y,z)]),axis=0);dv=np.linalg.norm(np.stack([cv2.Sobel(a,cv2.CV_64F,0,1,ksize=3)/8 for a in(x,y,z)]),axis=0)
    du=np.clip(du,1e-4,1);dv=np.clip(dv,1e-4,1);nx=np.where(er,-gx/du,0);nyy=np.where(er,-gy/dv,0);l=np.sqrt(nx**2+nyy**2+1)
    R=np.full((S,S),.62);R-=.10*np.exp(-(x/.012)**2-((y-ny-.012)/.03)**2)*fr;lips=cv2.GaussianBlur(np.clip(U+Lw,0,1),(0,0),2);R=R*(1-lips)+.30*lips;R+=.03*noise(3)
    N=np.stack([nx/l*.5+.5,nyy/l*.5+.5,np.clip(R,0,1)],2)
    cv2.imwrite('out/%s_a.png'%who,im[...,::-1]);cv2.imwrite('out/%s_n.png'%who,np.clip(N*255+.5,0,255).astype(np.uint8)[...,::-1])
def iris():
    # value of light in r, ring and pupil in g, two lights in b, shape in alpha
    n=512;Y,X=np.mgrid[0:n,0:n]/(n/2)-1+1/n;r=np.hypot(X,Y);a=np.arctan2(Y,X);rng=np.random.RandomState(5)
    f=np.zeros_like(r)
    for k in range(60):
        w=rng.randint(14,120);f+=np.sin(a*w+rng.rand()*6.28+np.sin(r*6+rng.rand()*6)*.7)*rng.rand()/w**.35
    f/=f.std()
    v=.42+.40*np.clip((Y+.15)/1.0,0,1)**1.1;v+=.20*np.exp(-((r-.60)/.16)**2)*np.clip(Y+.45,0,1);v+=.055*f*np.clip((r-.30)/.2,0,1)
    v*=1-.55*np.clip((-Y-.15)/.7,0,1)                        # shade of the upper lid
    v*=1-.80*np.clip((r-.80)/.17,0,1)**1.5;v*=1-.97*np.clip((.40-r)/.07,0,1);v*=1-.35*np.clip((.52-r)/.16,0,1)
    al=np.clip((1-r)/.05,0,1)
    im=np.stack([np.clip(v,0,1),np.clip((r-.80)/.17,0,1),np.zeros_like(r),al],2);cv2.imwrite('out/iris.png',(im[...,[2,1,0,3]]*255).astype(np.uint8))
if __name__=='__main__':
    from make import CFG
    iris()
    for w in (sys.argv[1:] or CFG):paint(w,CFG[w]['face'],CFG[w].get('man',False),CFG[w])
    for a in ['Eyelash','Eyeline','Brow']:
        import glob;q=cv2.imread(glob.glob('tx/Sendagaya_Shino/*%s_00.png'%a)[0],-1);cv2.imwrite('out/%s.png'%a.lower(),q);q=cv2.imread(glob.glob('tx/Sakurada_Fumiriya/*%s_00.png'%a)[0],-1);cv2.imwrite('out/m_%s.png'%a.lower(),q)
