"""Paints a head texture on the real surface: every pixel knows where on the face it lies."""
import numpy as np,cv2
from human import *
from uvmap import raster
from scipy.spatial import cKDTree
BOX=(.64,.17,1.0,.86);TW,TH=1024,2048
def n2(S,b,lo,hi,seed):
    from gen_noise import fft_noise
    return fft_noise(S,b,lo,hi,seed=seed)
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def srgb(c):return np.array(c,float)
class Head:pass
def head_faces(h):
    f=h.F['body'];uv=h.T[f[:,:,1]];u=uv[:,:,0].mean(1);v=1-uv[:,:,1].mean(1);return (h.W[f[:,:,0],2].mean(1)>.004)&(u>.64)&(v<.86)&(v>.17)
def paint(h,name,tone=(.80,.58,.47),lip=(.66,.34,.30),beard=0.,beardcol=(.16,.12,.10),brow=(.13,.09,.07),browth=1.,age=0.,red=1.,scalp=0.,scalpcol=(.12,.08,.06),paintfn=None,seed=1,lashes=1.,lid=1.,barch=0.):
    f=h.F['body'][head_faces(h)]
    # non-square texture: rasterise with scaled uv
    import copy
    g=copy.copy(h);g.T=h.T.copy();g.T[:,0]=(h.T[:,0]-BOX[0])/(BOX[2]-BOX[0])*.5;g.T[:,1]=1-((1-h.T[:,1])-BOX[1])/(BOX[3]-BOX[1])
    N=np.zeros_like(h.V)
    from pack import normals,tris;N=normals(h.V,tris(h.F['body'][:,:,0]))
    A,M=raster(g,f,TH,np.concatenate([h.V,N],1));A=A[:,:TW];M=M[:,:TW]
    bad=M==0;ix=cv2.distanceTransformWithLabels(bad.astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)[1]
    lab=np.zeros(ix.max()+1,int);yy,xx=np.nonzero(~bad);lab[ix[yy,xx]]=yy*TW+xx;fill=lab[ix];A=A.reshape(-1,6)[fill]
    P=A[...,:3];Nn=A[...,3:]
    def mask(n):
        i=cv2.imread(D+'textures/mpfb_%s.jpg'%n,0).astype(np.float32)/255;s=i.shape[0]
        c=i[int(BOX[1]*s):int(BOX[3]*s),int(BOX[0]*s):];return np.clip(cv2.resize(c,(TW,TH),interpolation=cv2.INTER_CUBIC),0,1)
    lips,ears,lids=mask('lips'),mask('ears'),mask('eyelids')
    eye=(h.V[np.unique(h.F['helper-r-eye'][:,:,0])]).mean(0);ex,ey,ez=abs(eye[0]),eye[1],eye[2]
    m=lips>.5;mouth=P[m].mean(0);front=P[...,2]<ez+.02;nose=P[M>0][P[M>0][:,2].argmin()]
    x=np.abs(P[...,0]);y=P[...,1];z=P[...,2];chin=P[(M>0)&(np.abs(P[...,0])<.004)&(P[...,2]<mouth[2]+.03)&(P[...,1]<mouth[1]-.03)];cy=mouth[1]-.045
    def blob(px,py,sx,sy,pz=None,sz=.03):
        d=((x-px)/sx)**2+((y-py)/sy)**2
        if pz is not None:d=d+((z-pz)/sz)**2
        return np.exp(-d)*(Nn[...,2]<.35)
    r=np.random.default_rng(seed);no=lambda b,lo,hi,s:np.tile(n2(1024,b,lo,hi,s),(2,1))
    C=np.ones((TH,TW,3))*srgb(tone);big=no(2.2,2,14,seed);mid=no(1.6,14,90,seed+1);fine=no(.6,80,400,seed+2)
    C*=(1+.030*big+.028*mid+.022*fine)[...,None]
    # warm and cool regions of a real face
    rd=blob(.040,(ey+mouth[1])/2-.002,.026,.026)*.8+blob(0,nose[1],.022,.018)*1.0+blob(0,cy+.002,.024,.014)*.45+ears*1.0+blob(0,ey+.06,.05,.02)*.15
    C=C*(1-(rd*red*.40)[...,None]*np.array([.10,.42,.38]))
    C*=1+(blob(0,ey+.055,.06,.03)*.05)[...,None]*np.array([1,.95,.6])
    sock=blob(ex-.004,ey+.002,.024,.018)*1.0+blob(ex-.012,ey-.012,.014,.007)*(.35+.6*age);C*=1-(sock*.34*(.4+.6*lid))[...,None]*np.array([.75,1.0,.85])
    rim=smooth(.012,.0,np.abs(np.sqrt(((x-ex)/1.55)**2+((y-ey)*1.35)**2)-.0095)*1.6)*(Nn[...,2]<.4)*front
    C*=1-(rim*.22*lid)[...,None]*np.array([.5,1.,.9])
    # creases
    H=np.zeros((TH,TW));H+=fine*.10+no(1.2,120,500,seed+5)*.10
    pores=np.clip(no(.1,150,330,seed+6)-1.1,0,2);H-=pores*(.35+.65*(blob(0,nose[1],.03,.03)+blob(.03,nose[1],.03,.03)))*.8;C*=(1-pores*.05)[...,None]
    def crease(fn,wd,dep,mk=1.):
        nonlocal H,C
        d=np.abs(fn);k=np.exp(-(d/wd)**2)*mk;H=H-k*dep;C=C*(1-(k*.16*min(dep/2,1))[...,None]*np.array([.7,1,1]))
    wob=big*.0011+mid*.0004;fr=(Nn[...,2]<-.1)
    for i in range(4):crease(y-(ey+.043+i*.0095+(x*x)*(-1.2+.4*i))-wob,.0010,(.25+2.6*age)*(1-.12*i),smooth(.055,.030,x)*fr)
    nl=np.array([[.018,nose[1]+.006],[.030,mouth[1]+.008],[.034,mouth[1]-.012]])
    t=np.clip((nl[0,1]-y)/(nl[0,1]-nl[2,1]),0,1);nx=nl[0,0]+(nl[1,0]-nl[0,0])*np.sin(t*np.pi/2)*1.1;crease((x-nx)-wob,.0018,.7+2.8*age,smooth(nl[2,1]-.004,nl[2,1]+.012,y)*smooth(nl[0,1]+.006,nl[0,1]-.004,y)*fr)
    for i in range(4):crease((y-ey+.001+.0065*(i-1.5))-(x-ex-.02)*(.25*(1.5-i))-wob,.0008,.2+2.0*age,smooth(ex+.018,ex+.024,x)*smooth(ex+.046,ex+.034,x)*front)
    crease(y-(ey-.019-.5*(x-ex)**2*30*-.6)-wob,.0012,.3+1.6*age,smooth(.024,.012,np.abs(x-ex))*fr);crease(x-(.0065+.1*(y-ey))-wob,.0010,.25+2.0*age,smooth(.014,.008,np.abs(y-ey-.027))*fr)
    # lips
    lp=np.clip(cv2.GaussianBlur(lips.astype(np.float32),(0,0),3)*1.05,0,1);LC=srgb(lip)*(1+.05*mid+.06*fine)[...,None];C=C*(1-lp[...,None]*.80)+LC*lp[...,None]*.80
    H+=lp*np.sin(P[...,0]*2600+mid*1.2)*.25
    crease((y-mouth[1])-wob*.3,.0012,1.2,smooth(.030,.022,x)*fr);C*=1-(np.exp(-((y-mouth[1])/.0016)**2)*smooth(.028,.02,x)*fr*.45)[...,None]
    # hair painted on the skin: strokes from point to point on the face
    kd=cKDTree(P[::2,::2].reshape(-1,3));sub=(TH//2,TW//2)
    def uv(p):
        d,i=kd.query(p);return np.stack([(i%sub[1])*2+.5,(i//sub[1])*2+.5],-1),d
    L=np.zeros((TH,TW),np.float32)
    def strokes(p0,p1,w,al):
        a,_=uv(p0);b,_=uv(p1);ok=np.linalg.norm(a-b,axis=1)<90
        for q0,q1,ww,aa in zip(a[ok],b[ok],np.broadcast_to(w,len(a))[ok],np.broadcast_to(al,len(a))[ok]):
            t=np.zeros(1);cv2.line(L,(int(q0[0]*16),int(q0[1]*16)),(int(q1[0]*16),int(q1[1]*16)),float(aa),int(ww),cv2.LINE_AA,4)
    vis=(M>0).reshape(-1);PV=P.reshape(-1,3)[vis];NV=Nn.reshape(-1,3)[vis]
    def sample(den,n):
        w=den.reshape(-1)[vis];w=np.clip(w,0,None);i=r.choice(len(PV),n,p=w/w.sum());return PV[i],NV[i]
    if beard>0:
        jaw=smooth(mouth[1]+.012,mouth[1]-.012,y)+smooth(.020,.012,np.abs(y-(mouth[1]+.015)))*smooth(.034,.022,x)+smooth(ey+.01,ey-.02,y)*smooth(.052,.062,x)*smooth(.02,-.01,z+.0)
        jaw=np.clip(jaw,0,1)*smooth(mouth[1]-.105,mouth[1]-.075,y)*smooth(.05,.02,z+.02)*(1-np.clip(lips*1.6,0,1))*(1-ears);jaw*=1-smooth(.012,.0,np.abs(y-(mouth[1]-.013)))*smooth(.016,.006,x)*.5
        C=C*(1-(jaw*.34*min(beard,1))[...,None]*np.array([1.,.86,.72]));p,n=sample(jaw*(1+.25*mid),int(15000*min(beard,1.6)));d=np.stack([p[:,0]*1.2,-np.ones(len(p))*.6,-np.abs(p[:,0])*0-.1],1)+r.normal(0,.35,(len(p),3));d-=n*(d*n).sum(1,keepdims=True);d/=np.linalg.norm(d,axis=1,keepdims=True)
        strokes(p,p+d*r.uniform(.0010,.0030,(len(p),1))*max(beard,.6),1,r.uniform(.3,.85,len(p)));B1=L.copy();C=C*(1-B1[...,None]*.85)+srgb(beardcol)*B1[...,None]*.85;H+=B1*.5;L[:]=0
    # eyebrows
    n=int(900*browth);t=r.random(n)**.95;sg=np.where(r.random(n)<.5,-1,1);bx=.0135+t*.040;by=ey+.0205+.0085*np.sin(np.clip(t*1.25,0,1)*np.pi*.62)-.010*np.clip(t-.72,0,1)*2.6+barch*(np.minimum(t,.8)-.45);th=.0040*(1-.6*t)*browth**.5
    by=by+r.normal(0,.42,n)*th;p=np.stack([bx,by,np.full(n,nose[2]+.03)],1)
    k2=cKDTree(np.where((fr&(M>0))[...,None],P,9)[::2,::2].reshape(-1,3)[:,:2]*[1,1]);
    def onface(q,s):q=q.copy();q[:,0]*=s;_,i=k2.query(q[:,:2]);return P[::2,::2].reshape(-1,3)[i]
    a0=np.deg2rad(62-78*np.clip(t*1.2,0,1)+r.normal(0,11,n));ln=r.uniform(.005,.0095,n)*(1-.3*t);q=p.copy();q[:,0]+=np.cos(a0)*ln;q[:,1]+=np.sin(a0)*ln*.75
    strokes(onface(p,sg),onface(q,sg),r.choice([1,2],n),r.uniform(.25,.75,n));sh=cv2.GaussianBlur(L,(0,0),7);C=C*(1-np.clip(sh,0,1)[...,None]*.30*(1-srgb(brow)));C=C*(1-L[...,None]*.92)+srgb(brow)*(1+.25*fine)[...,None]*L[...,None]*.92;H+=L*.8;L[:]=0
    # lid line and lashes
    d=np.sqrt(((x-ex)/1.62)**2+((y-ey+.0005)*1.55)**2);up=smooth(-.002,.002,y-ey);C*=1-(np.exp(-((d-.0088)/.0011)**2)*(.35+.45*up)*lashes*fr*front)[...,None]
    if scalp>0:
        hl=smooth(ey+.062,ey+.078,y+.6*np.clip(z-ez-.02,-.02,.05)+.0010*mid*3)*1.0;hl=np.maximum(hl,smooth(ez+.075,ez+.095,z)*smooth(ey-.055,ey-.035,y))*(1-ears);p,n=sample(hl,int(26000*min(scalp,1)));d=np.stack([p[:,0]*2,-.2+0*p[:,0],np.ones(len(p))],1)+r.normal(0,.25,(len(p),3));d-=n*(d*n).sum(1,keepdims=True);d/=np.linalg.norm(d,axis=1,keepdims=True)
        C=C*(1-(hl*.62*scalp)[...,None]*(1-srgb(scalpcol)));strokes(p,p+d*r.uniform(.004,.010,(len(p),1)),1,r.uniform(.3,.8,len(p)));C=C*(1-L[...,None]*.85*scalp)+srgb(scalpcol)*L[...,None]*.85*scalp;H+=L*.6;L[:]=0
    rough=.50+.05*mid*.5-.10*np.clip(blob(0,nose[1]+.02,.02,.04)+blob(0,ey+.06,.04,.02),0,1)-.14*lp+.05*fine*.4
    if paintfn is not None:C,H,rough=paintfn(C,H,rough,dict(x=x,X=P[...,0],y=y,z=z,ex=ex,ey=ey,ez=ez,mouth=mouth,nose=nose,big=big,mid=mid,fine=fine,smooth=smooth,front=fr,blob=blob))
    C=np.clip(C,0,1);k=1.25;gx=(np.roll(H,-1,1)-np.roll(H,1,1))/2*k;gy=(np.roll(H,-1,0)-np.roll(H,1,0))/2*k;Nm=np.stack([-gx,gy,np.ones_like(H)],2);Nm/=np.linalg.norm(Nm,axis=2,keepdims=True)
    # a hidden corner of the sheet keeps plain skin for everything that is not the face
    C[:40,:40]=srgb(tone)*.96;Nm[:40,:40]=(0,0,1);rough[:40,:40]=.55
    cv2.imwrite('tex/head_%s.png'%name,(C[...,::-1]*255).astype(np.uint8));cv2.imwrite('tex/head_%s_n.png'%name,(np.stack([np.clip(rough,0,1),Nm[...,1]*.5+.5,Nm[...,0]*.5+.5],2)*255).astype(np.uint8))
    o=Head();o.ey,o.ex,o.ez,o.mouth,o.nose=ey,ex,ez,mouth,nose;return o
def add_head(m,h,mask=None):
    from pack import skin_part
    k=head_faces(h)
    if mask is not None:k&=mask
    P,Q,U,W,w=skin_part(h,k);U=np.stack([(U[:,0]-BOX[0])/(BOX[2]-BOX[0]),(U[:,1]-BOX[1])/(BOX[3]-BOX[1])],1);m.add('head',P,Q,U,W,weld=w)
    # eyeballs: iris painted by the shader from the direction, stored as uv
    for s in 'rl':
        f=h.F['helper-%s-eye'%s];P,Q,U,W,w=skin_part(h,None,'helper-%s-eye'%s);c=P.mean(0);d=P-c;R=np.linalg.norm(d,axis=1).max();Wh=np.zeros((len(P),17));Wh[:,2]=1;m.add('eye',P,Q,np.stack([d[:,0]/R,-d[:,1]/R],1),Wh,weld=w)
