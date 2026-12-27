"""The clothes of the six schools for the game: tailored on the game's own bodies, hung by the same cloth, then brought back to the resting pose.
python3 robes.py 1 <which,...> <m,f>  ->  /tmp/meblade_art/robes/*.bin and *.png"""
import sys,os,json,struct,re
sys.argv=sys.argv[:2]+sys.argv[2:]
import dress as D
from dress import *
RST=json.load(open('/home/claude/art/rests.json'));OUT_='/tmp/meblade_art/robes/';os.makedirs(OUT_,exist_ok=True);os.makedirs('/tmp/silk',exist_ok=True)
BN=["pelvis","chest","head","ua_r","ua_l","fa_r","fa_l","th_r","th_l","sn_r","sn_l","ft_r","ft_l","hd_r","hd_l","weapon","shield"];BI={n:i for i,n in enumerate(BN)}
G2B=np.array([[-1,0,0],[0,0,1],[0,1,0.]]) # game -> studio (rows)
def turn_to(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
OB=D.Body
class GBody(OB):
    """the body in a calm pose with the measures of the game's skeleton"""
    def __init__(s,sex='m',**k):
        sex=GBody.sex;m=sex=='m';h=RST['o_%s_mage'%sex];wl=h['wr'][0]
        OB.__init__(s,sex,wr=(-.40,-.13,.99),wl=(.40,-.13,.99),pr=(-1,.7,-.1),pl=(1,.7,-.1),fr=(-.125,.0),fl=(.125,.0))
        s.sh=h['sh'];s.zs=1.435 if m else 1.430;s.head=V(0,-.012,1.545 if m else 1.548)
        for q in(-1,1):
            S=V(q*s.sh,.0,s.zs);W=V(q*(s.sh+.225),-.13,1.00 if m else 1.02);a,b=.30,wl;d=W-S;l=np.linalg.norm(d);l2=min(l,(a+b)*.985);W=S+d/l*l2;x=(a*a-b*b+l2*l2)/(2*l2);hh=math.sqrt(max(a*a-x*x,0));u=d/l;pp=V(q*.8,.7,-.1);pp-=u*(pp@u);pp/=np.linalg.norm(pp);s.L[q]=(S,S+u*x+pp*hh,W)
            Hp=V(q*.105,.0,.930);A=V(q*.150,.02,.088);d=A-Hp;l=np.linalg.norm(d);x=l/2;hh=math.sqrt(max(.44**2-x*x,0));u=d/l;pp=V(q*.25,-1,0);pp-=u*(pp@u);pp/=np.linalg.norm(pp);s.G[q]=(Hp,Hp+u*x+pp*hh,A)
        # what is hung on: again, with these joints
        C=[];ad=lambda a,b,ra,rb:C.append([*a,*b,ra,rb]);k=1. if m else .90
        for z in(.90,.98,1.08,1.18,1.27,1.36,1.42):rx,ry,cy=s.tor(z);r_=min(rx,ry);ad((-(rx-r_),cy,z),((rx-r_),cy,z),r_,r_)
        ad((0,.01,1.44),(0,0,1.56),.058*k,.052*k)
        for q in(-1,1):S,E,W=s.L[q];ad(S,E,.056*k,.043*k);ad(E,W,.043*k,.030*k);ad(W,W+nrm(W-E)*.15,.036*k,.024*k);H,K_,A=s.G[q];ad(H,K_,.088,.060);ad(K_,A,.060,.045);ad(A+V(0,.03,-.045),A+V(q*.02,-.13,-.055),.042,.034)
        s.C=C
        # the bones of the game in this pose: (3x3, place) in studio axes
        T={};R0={};P0={}
        for n,v in h['bind'].items():v=np.array(v).reshape(4,4);B=v[:3,:3];R0[n]=(B/np.linalg.norm(B,axis=1)[:,None]).T;P0[n]=v[3,:3]
        g=lambda p:G2B.T@np.asarray(p,float) # studio -> game place
        T['pelvis']=(np.eye(3),g((0,0,.98)));T['chest']=(np.eye(3),g((0,0,1.130)));T['head']=(np.eye(3),g(s.head))
        for q,c in((-1,'r'),(1,'l')):
            S,E,W=[g(p) for p in s.L[q]];H,K_,A=[g(p) for p in s.G[q]];ru=turn_to(-R0['ua_'+c][:,1],E-S)@R0['ua_'+c];rf=turn_to(-R0['fa_'+c][:,1],W-E)@R0['fa_'+c];T['ua_'+c]=(ru,S);T['fa_'+c]=(rf,E);rh=turn_to(-R0['fa_'+c][:,1],W-E)@R0['hd_'+c];off=np.array(h['wr'][1 if c=='r' else 2]);T['hd_'+c]=(rh,W-rh@off);T['th_'+c]=(turn_to(-R0['th_'+c][:,1],K_-H)@R0['th_'+c],H);T['sn_'+c]=(turn_to(-R0['sn_'+c][:,1],A-K_)@R0['sn_'+c],K_);T['ft_'+c]=(R0['ft_'+c],A)
        T['weapon']=T['hd_r'];T['shield']=T['hd_l'];s.T=T;s.M=[]
        for n in BN:
            b=np.array(h['bind'][n]).reshape(4,4).T;t=np.eye(4);t[:3,:3]=T[n][0];t[:3,3]=T[n][1];s.M.append(t@np.linalg.inv(b))
        s.M=np.array(s.M);s.rest=h;GBody.last=s
    def unpose(s,P,N,W):
        """studio places in this pose -> game places at rest. W: n x bones"""
        g=P@G2B;ng=N@G2B;A=np.einsum('nb,bij->nij',W,s.M);Ai=np.linalg.inv(A[:,:3,:3]);p=np.einsum('nij,nj->ni',Ai,g-A[:,:3,3]);n=np.einsum('nji,nj->ni',A[:,:3,:3],ng);return p,n/(np.linalg.norm(n,axis=1)[:,None]+1e-12)
# ---------------------------------------------------------------- what is taken down while the design runs
REC={};MATS={}
_silk=D.silkmat;_sheet=D.sheet;_run=D.Cloth.run
def silkmat(name,S,**k):
    m=_silk(name,S,**k);n=m.node_tree.nodes;L=[x.image.filepath for x in n if x.type=='TEX_IMAGE'];c=[x for x in L if x.endswith('_c.png')][0];MATS[m.name]=dict(c=c,t=c[:-5]+'t.png',**{q:k.get(q) for q in('lining','alpha','metal','rough')});return m
def sheet(name,X,mt,closed=False,sub=1,uv=None,thick=0.,smooth=2):
    o=_sheet(name,X,mt,closed,0,uv,0.,7 if X.shape[0]*X.shape[1]>4000 else smooth);n,m=X.shape[:2];REC[o.name]=dict(kind=name,n=n+(1 if closed else 0),m=m,closed=closed);return o
def run(s,frames=130,sub=16,wind=(0,0,0),**k):return _run(s,170,sub,(.0,.12,0.),**{**k,'gust':.5})
_skirt=D.skirt
def skirt(c,name,z0,length,full,**k):k['flare']=k.get('flare',.4)*.80;k['train']=k.get('train',0)*.4;return _skirt(c,name,z0,min(length,z0-.075),full*.86,**k)
D.skirt=skirt
D.silkmat=silkmat;D.sheet=sheet;D.Cloth.run=run;D.Body=GBody
def plain(name,c,**k):s=Silk(64,64);s.ground((0,c),(1,c));return silkmat(name,s,**k)
D.plain=plain
import c1 as C1
no=lambda *a,**k:None
def fresh_():
    REC.clear();MATS.clear();fresh(8,64,64)
C1.studio=fresh_;C1.lightset=no;C1.sword_=no;C1.HL=lambda b,y,p,r:(lambda P:np.asarray(P,float)+b.head)
C1.rot=lambda *a:np.eye(3);C1.head=no;C1.point=no;C1.shot=no;C1.ground=no
HAND={};C1.hands=lambda who,A,mt:HAND.update(on=True);C1.grab=lambda b,q,ax,f:((V(0,0,0),np.eye(3)),V(0,0,0));C1.handat=lambda *a:None
def tufts(name,X,R,col,mt,lit=None): # tassels: a few thick strands instead of hair
    X=np.asarray(X);k=np.linspace(0,len(X)-1,10).astype(int);c=np.asarray(col)[0];o=tubes(name,X[k],np.interp(np.linspace(0,1,X.shape[1]),[0,.5,1],[.004,.0065,.002]),mat('tuft%d'%len(bpy.data.materials),c,rough=.6),4);REC[o.name]=dict(kind='tassel');return o
D.hair=tufts
def locks_low(L,mt,seed=0,name='locks2'):
    r=np.random.default_rng(seed);P,F,UV,TN,o=[],[],[],[],0
    for W,w,N0 in L:
        l0=np.linalg.norm(np.diff(np.asarray(W),axis=0),axis=1).sum();n,k=int(np.clip(l0/.060,10,14)),4;W=spl(W,n);T=np.gradient(W,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];N0=np.broadcast_to(N0,(n,3));S=np.cross(T,N0);S/=np.linalg.norm(S,axis=1)[:,None]+1e-9;N=np.cross(S,T);u=np.linspace(0,1,n);x=np.linspace(-1,1,k);wv=w*np.interp(u,[0,.08,.4,.75,1],[.65,.95,1,.75,.03]);g=r.random();X=W[:,None]+S[:,None]*(wv[:,None]*x[None])[...,None]*.5+N[:,None]*((1-x[None]**2)*wv[:,None]*.34)[...,None];i=np.arange(n*k).reshape(n,k)+o;F.append(np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4)[:,::-1]);P.append(X.reshape(-1,3));UV.append(np.stack([np.tile(x*.5*w*3.2,(n,1))+g*3.7,np.tile((u*l0*.35)[:,None],(1,k))+g],-1).reshape(-1,2));TN.append(np.repeat(.02+.30*u**1.2+.10*g,k));o+=n*k
    F=np.vstack(F);m=mesh(name,np.vstack(P),F,mt,tone=np.concatenate(TN));l=m.data.uv_layers.new(name='uv');l.data.foreach_set('uv',np.vstack(UV)[F.ravel()].astype(np.float32).ravel());return m
D.locks=locks_low
_shell=D.faceshell
def shell(who,a,z,off=.006):return np.max([_shell(w,a,z,off) for w in (('mira','aria','lyra','rin','neera') if GBody.sex=='f' else ('rio','kael','leon','dorn','shin'))],0) if False else (lambda L:L[0]*V(0,0,1)+np.stack([max_(L,0),max_(L,1),0*a],-1))([_shell(w,a,z,off) for w in (('mira','aria','lyra','rin','neera') if GBody.sex=='f' else ('rio','kael','leon','dorn','shin'))])
def max_(L,i): # the farthest of all faces
    R=np.array([np.hypot(q[...,0],q[...,1]-.03) for q in L]);j=R.argmax(0);return np.take_along_axis(np.array([q[...,i] for q in L]),j[None],0)[0]
C1.faceshell=shell;_rp=D.ribbonpath
def rpath(name,W,w,mt,*a,**k):
    W=np.asarray(W,float).copy()
    if name=='pibo':W=(W-V(0,0,1.25))*V(.80,1.,.80)+V(0,.06,1.25);w=np.asarray(w)*.9
    if name=='sf':sd=1 if W[-1,2]>1.3 else -1;t=np.linspace(0,1,len(W));W=np.column_stack([.05*sd+.16*sd*t+.03*np.sin(t*7+sd),.095+.30*t**.8,1.53-.62*t**1.15-.04*np.sin(t*8)])
    o=_rp(name,W,w,mt,*a,**k);REC[o.name]['along']=True;return o
C1.ribbonpath=rpath
def longhair_(H,mt,n=46,L=.75,wind=None,spread=1.,seed=1,w=.030,**k):o=D.longhair(H,mt,34,L*.92,V(0,.10,0),spread,seed,w*1.7);REC[o.name]=dict(kind='hair');return o
def lk(f):
    def g(*a,**k):o=f(*a,**k);REC[o.name]=dict(kind='hair');return o
    return g
C1.longhair=longhair_;C1.knot=lk(D.knot);C1.loops=lk(C1.loops);C1.tail=lk(lambda H,mt,at=(0,.095,.300),L=.95,n=44,wind=None,**k:D.tail(H,mt,at,L*.9,26,V(0,.16,0),**{**k,'w':.052}));C1.locks=lk(D.locks)
# ---------------------------------------------------------------- bones
def chainw(P,J,r,names):
    """weights along a chain of joints J (k+1 places), soft over r at the joints between"""
    J=np.asarray(J,float);S=[np.linalg.norm(b-a) for a,b in zip(J[:-1],J[1:])];best=None;s0=0.;bd=np.full(len(P),1e9);t=np.zeros(len(P))
    for a,b,l in zip(J[:-1],J[1:],S):u=np.clip((P-a)@(b-a)/l/l,0,1);d=np.linalg.norm(P-a-u[:,None]*(b-a),axis=1);k=d<bd-1e-6;bd[k]=d[k];t[k]=s0+u[k]*l;s0+=l
    return alongw(t,np.cumsum(S)[:-1],r,names)
def alongw(t,cuts,r,names):
    W=np.zeros((len(t),17));w=np.ones(len(t))
    for i,n in enumerate(names):
        nx=ss(cuts[i]-r[i],cuts[i]+r[i],t) if i<len(cuts) else np.zeros(len(t));W[:,BI[n]]+=w*(1-nx);w=w*nx
    return W
def trunkw(P):
    W=np.zeros((len(P),17));c=ss(.99,1.15,P[:,2]);W[:,0]=1-c;W[:,1]=c;return W
def weigh(kind,name,P,b,rec,uv):
    x,z=P[:,0],P[:,2];n=len(P)
    if kind=='great':W=np.zeros((n,17));W[:,1]=1;return W
    if kind in('hair','head','hood','mask','straw','under','hoop','guan'):
        W=np.zeros((n,17));low=ss(b.head[2]-.02,b.head[2]-.16,z)*ss(.0,.06,P[:,1]);W[:,2]=1-low;W[:,1]=low;return W
    if kind=='sleeve':
        q=1 if x.mean()>0 else -1;s_='l' if q>0 else 'r';S,E,Wr=b.L[q];a=np.linalg.norm(E-S);u=1-uv[:,1];D_=.055+a+np.linalg.norm(Wr-E)+.12;t=u*D_*rec.get('len',1.);W=alongw(t,[.055,.055+a],[.055,.075],['chest','ua_'+s_,'fa_'+s_]);return W
    if kind=='arm':
        q=1 if x.mean()>0 else -1;s_='l' if q>0 else 'r';S,E,Wr=b.L[q];return chainw(P,[S-V(q*.12,0,0),S,E,Wr,Wr+(Wr-E)*.5],[.04,.045,.02],['chest','ua_'+s_,'fa_'+s_,'hd_'+s_])
    if kind=='leg':
        q=1 if x.mean()>0 else -1;s_='l' if q>0 else 'r';H,K_,A=b.G[q];return chainw(P,[H+V(0,0,.12),H,K_,A,A+V(0,-.2,-.06)],[.06,.06,.03],['pelvis','th_'+s_,'sn_'+s_,'ft_'+s_])
    if kind in('skirt','ribbon'):
        W=np.zeros((n,17));d=ss(1.02,.52,z);k=d*.80;side=ss(-.13,.13,x);kn=ss(.60,.20,z)*.45
        for s_,w in(('l',side),('r',1-side)):W[:,BI['th_'+s_]]=k*w*(1-kn);W[:,BI['sn_'+s_]]=k*w*kn
        up=ss(1.03,1.16,z);W[:,0]=(1-k)*(1-up);W[:,1]=(1-k)*up;return W
    if kind=='cape':
        W=np.zeros((n,17));c=ss(.70,1.28,z);W[:,1]=.30+.70*c;W[:,0]=.70*(1-c);return W
    W=trunkw(P)
    for q,s_ in((1,'l'),(-1,'r')): # shoulders go a little with the arms
        S=b.L[q][0];k=ss(.115,.215,q*x)*ss(1.24,1.36,z)*(.45 if kind=='trunk' else 1.);W*=(1-k)[:,None];W[:,BI['ua_'+s_]]+=k
    return W
KIND_={'sl':'sleeve','out':'skirt','in':'skirt','sk':'skirt','sk2':'skirt','rb':'ribbon','cape':'cape','cloak':'cape','pon':'cape','stand':'neck','limb':'limb','shoe':'leg','mask':'mask','hood':'hood','under':'under','straw':'straw','hoop':'hoop','hlock':'hair','locks2':'hair','guan':'guan','st':'head','pins':'head','pibo':'pibo','sf':'cape','tie':'head'}
def base(n):return re.sub(r'\.\d+$','',n)
# ---------------------------------------------------------------- the picture all pieces share
class Atlas:
    def __init__(s,size=1024):s.N=size;s.L={};s.sw={}
    def want(s,path,t,w,h):
        a=s.L.setdefault(path,[t,0,0]);a[1]=max(a[1],w);a[2]=max(a[2],h)
    def colour(s,c,met,glow):
        c=np.clip(c,0,1);c=np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055);k=(tuple(np.round(c*24).astype(int)),round(met,1),tuple(np.round(np.clip(glow,0,1)*10).astype(int)));s.sw.setdefault(k,len(s.sw));return s.sw[k]
    def pack(s):
        N=s.N;rows=math.ceil(len(s.sw)/64);top=rows*8+(4 if rows else 0);it=sorted(s.L.items(),key=lambda q:-q[1][2]);lo,hi=20.,4000.
        def tryit(d):
            x=y=0;hh=0;R={};y=top
            for p,(t,w,h) in it:
                W=int(np.clip(w*d,48,N-4));H=int(np.clip(h*d,24,640))
                if x+W+4>N:x=0;y+=hh+4;hh=0
                if y+H+4>N:return None
                R[p]=(x+2,y+2,W,H);x+=W+4;hh=max(hh,H)
            return R
        best=tryit(lo)
        for _ in range(24):
            m=(lo*hi)**.5;r=tryit(m)
            if r:best=r;lo=m
            else:hi=m
        s.R=best;s.d=lo;return s
    def paint(s,f):
        import cv2
        N=s.N;C=np.zeros((N,N,3),np.uint8)+30;E=np.zeros((N,N,3),np.uint8) # colour; metal, glow, -
        for p,(x,y,w,h) in s.R.items():
            a=cv2.imread(p)[:,:,:3];t=cv2.imread(s.L[p][0])[:,:,:3];q=lambda i:cv2.resize(i,(w,h),interpolation=cv2.INTER_AREA);a=q(a);t=q(t)
            for D_,i in((C,a),(E,np.dstack([0*t[...,0],0*t[...,0],t[...,0]]))):D_[y-2:y+h+2,x-2:x+w+2]=cv2.copyMakeBorder(i,2,2,2,2,cv2.BORDER_REPLICATE)
        enc=lambda c:(np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055)*255).clip(0,255).astype(np.uint8)
        for (c,m,g),i in s.sw.items():x,y=(i%64)*16,(i//64)*8;C[y:y+8,x:x+16]=(np.array(c)/24.*255).clip(0,255).astype(np.uint8)[::-1];E[y:y+8,x:x+16]=(0,int(max(g)/10*255),int(m*255))
        cv2.imwrite(f+'_c.png',C);cv2.imwrite(f+'_e.png',E)
    def uv(s,p,U):x,y,w,h=s.R[p];return np.column_stack([(x+np.clip(U[:,0],0,1)*(w-1)+.5)/s.N,(y+(1-np.clip(U[:,1],0,1))*(h-1)+.5)/s.N])
    def suv(s,i):return np.array([((i%64)*16+8)/s.N,((i//64)*8+4)/s.N])

_bl=D.Sw.blade
def coarse(s,*a,n=0,k=0,**q):return _bl(s,*a,n=27,k=7,**q)
D.Sw.blade=coarse
def skin_arm(b,who,q=(-1,1),mt=None):
    for k in q:S_,E,W=b.L[k];d=nrm(W-E);o=D.limb(np.linspace(E+d*.10,W+d*.030,8),np.linspace(.036,.029,8),mat('skinarm',(.5,.3,.2)),k=12);REC[o.name]=dict(kind='skinarm')
C1.forearm=skin_arm
def matinfo(m):
    """colour, metal, glow factor; None for the colour when it comes from the points"""
    n=m.node_tree.nodes;b=n.get('Principled BSDF')
    if b is None:
        e=[x for x in n if x.type=='EMISSION'][0];return None if e.inputs[0].is_linked else np.array(e.inputs[0].default_value[:3]),0.,1.,True
    c=None if b.inputs['Base Color'].is_linked else np.array(b.inputs['Base Color'].default_value[:3]);e=b.inputs['Emission Strength'].default_value;return c,b.inputs['Metallic'].default_value,(e if b.inputs['Emission Color'].is_linked else 0.),False
def orient(P,F):
    """all faces of a body look out"""
    _,k=np.unique(np.round(P*1e4).astype(int),axis=0,return_inverse=True);k=k.ravel();T=k[F];ok=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]);n=len(F);E={}
    for i in np.flatnonzero(ok):
        a,b,c=T[i]
        for u,v in((a,b),(b,c),(c,a)):E.setdefault((u,v) if u<v else (v,u),[]).append((i,u<v))
    adj=[[] for _ in range(n)]
    for L in E.values():
        if len(L)==2:(i,p),(j,q)=L;adj[i].append((j,p==q));adj[j].append((i,p==q))
    fl=np.full(n,-1);F=F.copy();vol=np.einsum('ij,ij->i',P[F[:,0]],np.cross(P[F[:,1]],P[F[:,2]]))
    for s0 in range(n):
        if fl[s0]>=0:continue
        fl[s0]=0;st=[s0];co=[s0]
        while st:
            i=st.pop()
            for j,same in adj[i]:
                if fl[j]<0:fl[j]=fl[i]^int(same);st.append(j);co.append(j)
        co=np.array(co);c=P[F[co]].mean((0,1));A,B,C=[P[F[co][:,q]]-c for q in range(3)];v=(np.einsum('ij,ij->i',A,np.cross(B,C))*(1-2*fl[co])).sum()
        if v<0:fl[co]^=1
    F[fl==1]=F[fl==1][:,::-1];return F
def smoothn(P,F,flat=False):
    a=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])
    if flat:return None,a/(np.linalg.norm(a,axis=1)[:,None]+1e-12)
    _,k=np.unique(np.round(P*2e4).astype(int),axis=0,return_inverse=True);k=k.ravel();N=np.zeros((k.max()+1,3))
    for i in range(3):np.add.at(N,k[F[:,i]],a)
    N/=np.linalg.norm(N,axis=1)[:,None]+1e-12;return N[k],a/(np.linalg.norm(a,axis=1)[:,None]+1e-12)
def gridnormals(X,closed):
    if closed:X=X[:-1] if np.allclose(X[0],X[-1]) else X
    p=lambda a,i,ax:np.roll(a,i,ax)
    if closed:du=np.roll(X,-1,0)-np.roll(X,1,0)
    else:du=np.gradient(X,axis=0)
    dv=np.gradient(X,axis=1);N=np.cross(du,dv);N/=np.linalg.norm(N,axis=-1)[...,None]+1e-12
    k=3;Y=np.concatenate([X[-k:],X,X[:k]]) if closed else np.concatenate([np.repeat(X[:1],k,0),X,np.repeat(X[-1:],k,0)]);Z=np.concatenate([np.repeat(X[:,:1],k,1),X,np.repeat(X[:,-1:],k,1)],1);m=(Y[2*k:]+Y[:-2*k]+Z[:,2*k:]+Z[:,:-2*k])/4;h=((m-X)*N).sum(-1);sz=np.linalg.norm(Y[2*k:]-Y[:-2*k],axis=-1)/2+1e-6;c=np.clip(h/sz*2.2,-1,1)
    if closed:N=np.concatenate([N,N[:1]]);c=np.concatenate([c,c[:1]])
    return N,c
def harvest(b,at,gauze=()):
    """everything in the scene -> parts {silk, gauze, hair, hand}: P (studio), N, U, C, W, kind"""
    out={k:[] for k in('silk','gauze','hair','hand')};todo=[]
    for o in list(scene().objects):
        if o.type!='MESH' or o.hide_render or base(o.name) in('orb','fire','straw','hoop','under'):continue
        me=o.data;nv=len(me.vertices);P=np.zeros(nv*3,np.float32);me.vertices.foreach_get('co',P);P=P.reshape(-1,3).astype(float);Mw=np.array(o.matrix_world);P=P@Mw[:3,:3].T+Mw[:3,3];rec=REC.get(o.name,{});bn=base(o.name);mt=[m for m in me.materials]
        info=MATS.get(mt[0].name) if len(mt)==1 else None;kind=rec['kind'] if rec.get('kind') in('hair','tassel','skinarm') else KIND_.get(base(rec.get('kind',bn)),KIND_.get(bn,'trunk'))
        if 'n' in rec and nv==rec['n']*rec['m']: # a grid
            n,m=rec['n'],rec['m'];X=P.reshape(n,m,3);cl=rec['closed'];N,cv=gridnormals(X,cl);ul=np.zeros(len(me.loops)*2,np.float32);me.uv_layers['uv'].data.foreach_get('uv',ul);li=np.zeros(len(me.loops),np.int32);me.loops.foreach_get('vertex_index',li);U=np.zeros((nv,2));U[li]=ul.reshape(-1,2);U=U.reshape(n,m,2);pts=lambda L:np.linalg.norm(np.diff(L,axis=0),axis=1).sum()
            w=max(pts(X[:,m//2]),pts(X[:,-1]));h=pts(X[n//3]);st=.024 if kind in('skirt','cape','sleeve') else .016
            pick=lambda k,L:np.unique(np.round(np.linspace(0,k-1,int(np.clip(L/st,3,k)))).astype(int));iu=pick(n,w);iv=pick(m,h)
            if cl and len(iu)<9:iu=np.unique(np.round(np.linspace(0,n-1,min(n,9))).astype(int))
            X,N,cv,U=[a[np.ix_(iu,iv)] for a in(X,N,cv,U)];n,m=len(iu),len(iv);i=np.arange(n*m).reshape(n,m);F=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4);F=np.vstack([F[:,[0,1,2]],F[:,[0,2,3]]]);P=X.reshape(-1,3);N=N.reshape(-1,3);U=U.reshape(-1,2);ao=np.clip(1-np.maximum(cv,0)*1.5,.15,1).ravel()
            fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);s_=np.sign((fn*N[F[:,0]]).sum());N=N*(s_ or 1)
            if kind=='cape':ref=np.zeros_like(P)+V(0,-.15,1.1)
            elif kind=='pibo':ref=P-V(0,1,0)
            elif kind in('sleeve','limb') or rec.get('kind') in('shoe','limb'):ref=np.repeat(X.mean(0)[None],n,0).reshape(-1,3)
            elif kind in('hood','under','mask'):ref=np.zeros_like(P)+(b.head+V(0,.03,.17)) if kind!='under' else P-V(0,0,1)
            else:ref=np.column_stack([0*P[:,0],0*P[:,0]+.01,P[:,2]])
            if ((P-ref)*N).sum()<0:N=-N;F=F[:,::-1]
            # outside is outside
            ce=P.mean(0)*V(1,1,0);ax=np.column_stack([P[:,0],P[:,1]]) if kind in('skirt','trunk','neck') else None
            q=dict(kind=kind,P=P,N=N,F=F,U=U,ao=ao,info=info,mt=mt[0],w=w,h=h,rec=rec,name=o.name)
            if info is None:c,met,gl,li_=matinfo(mt[0]);q['flat']=(c,met)
            todo.append(q);continue
        me.calc_loop_triangles();F=np.zeros(len(me.loop_triangles)*3,np.int32);me.loop_triangles.foreach_get('vertices',F);F=F.reshape(-1,3);mi=np.zeros(len(me.loop_triangles),np.int32);me.loop_triangles.foreach_get('material_index',mi);sm=np.zeros(len(me.polygons),bool);me.polygons.foreach_get('use_smooth',sm)
        at_=lambda a:(lambda z:(me.attributes[a].data.foreach_get('color',z),z.reshape(-1,4)[:,:3])[1])(np.zeros(nv*4,np.float32)) if a in me.attributes else None
        if kind=='hair':
            lt=np.zeros(len(me.loop_triangles)*3,np.int32);me.loop_triangles.foreach_get('loops',lt);ul=np.zeros(len(me.loops)*2,np.float32);me.uv_layers[0].data.foreach_get('uv',ul);tn=np.zeros(nv,np.float32);me.attributes['tone'].data.foreach_get('value',tn);U=np.zeros((nv,2));U[F.ravel()]=ul.reshape(-1,2)[lt];N,_=smoothn(P,F);out['hair'].append(dict(kind=kind,P=P,N=N,F=F,U=U,tone=tn));continue
        F=orient(P,F);col,lit=at_('col'),at_('lit');cw=at_('cw');N,fn=smoothn(P,F,not sm.any());i=F.ravel();P3=P[i];N3=N[i] if N is not None else np.repeat(fn,3,0);sw=np.zeros(len(F),int)
        for k in np.unique(mi):
            c,met,gl,light=matinfo(mt[k]);s_=mi==k;fc=np.tile(c,(s_.sum(),1)) if c is not None else (col if col is not None else cw)[F[s_]].mean(1);gg=(lit[F[s_]].mean(1)*max(gl,1.) if lit is not None else np.zeros((s_.sum(),3)))
            if light:gg=fc.copy()
            tot=np.clip(fc+gg*.9,0,1) if (gg.max()>0) else fc;ids=[at.colour(a,met,g_) for a,g_ in zip(tot,np.repeat(np.minimum(gg.max(1),1)[:,None],3,1))];sw[s_]=ids
        todo.append(dict(kind=kind,P=P3,N=N3,F=np.arange(len(i)).reshape(-1,3),sw=np.repeat(sw,3),ao=np.ones(len(i)),name=o.name,rec=rec))
    for q in todo:
        if len(q['F'])>3500:print('   dense',q['name'],len(q['F']))
        if q.get('info') is not None:
            import cv2
            a=cv2.imread(q['info']['c'])
            if a.shape[0]<=64 and a.shape[1]<=64:c=a[2,2,::-1]/255.;q['flat']=(np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4),0.);q['info']=dict(q['info'],c=None)
            else:at.want(q['info']['c'],q['info']['t'],q['w'],q['h'])
        if 'flat' in q:q['sw']=np.full(len(q['P']),at.colour(q['flat'][0],q['flat'][1],np.zeros(3)))
    at.pack();lin_=[]
    for q in todo:
        g='hand' if q['kind']=='skinarm' or q['name'].startswith('nk') else 'gauze' if q.get('info') and (q['info'].get('alpha') or 1)<1 else 'silk';inf=q.get('info')
        q['UV']=at.uv(inf['c'],q['U']) if inf and inf['c'] else (at.suv(0)*0+np.array([at.suv(i) for i in q['sw']]))
        l=(inf or {}).get('lining');l=l or None
        if l not in lin_:lin_.append(l)
        q['lin']=lin_.index(l);out[g].append(q)
    return out,lin_
def finish_(G,lods):
    sys.path.insert(0,'/home/claude/pet/tools/art/forge');cwd=os.getcwd();os.chdir('/home/claude/pet/tools/art/forge');import opt;os.chdir(cwd);opt.FAC.update({'silk':1.,'gauze':1.,'hand':.6,'hair':1.2});r=opt.finish(G,lods)
    for q in r[0].values():q['T']=opt.cache(q['T'],len(q['P']));q['L']=[(e,opt.cache(t,len(q['P']))) for e,t in q['L']]
    return r
def weld_(g):
    key=np.concatenate([np.round(g['P']*2e4),np.round(g['N']*30),np.round(g['U']*4096),np.round(g['C']*[40,255,40,255]),np.round(g['W']*20),g['I']],1).astype(np.int32);_,f,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);T=inv.reshape(-1)[g['T']];k=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]);T=T[k];u,i=np.unique(T,return_inverse=True);o={k_:g[k_][f][u] for k_ in g if k_!='T'};o['T']=i.reshape(-1,3);return o
def pack(parts,b):
    G={}
    for g,L in parts.items():
        A=[];n=0
        for q in L:
            k=len(q['P']);kd=q['kind']
            if kd=='tassel':kd='ribbon'
            if kd=='limb':
                x=np.abs(q['P'][:,0]).mean();z=q['P'][:,2].mean();kd='arm' if x>b.sh*.9 and z>.95 else 'leg' if z<.95 else 'trunk'
            if kd=='skinarm':kd='arm'
            if kd=='pibo':kd='pibo'
            W=weigh('cape' if kd=='pibo' else kd,q.get('name',''),q['P'],b,q.get('rec',{}),q.get('U'));W=W/W.sum(1)[:,None];o=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,o,1);w/=w.sum(1)[:,None];Wf=np.zeros_like(W);np.put_along_axis(Wf,o,w,1);P,N=b.unpose(q['P'],q['N'],Wf)
            z=q['P'][:,2];hang={'skirt':np.clip((1.02-z)/.95,0,1),'ribbon':np.clip((1.04-z)/.95,0,1),'cape':np.clip((1.42-z)/1.35,0,1),'hair':np.clip((1.60-z)/.95,0,1)*ss(.0,.06,q['P'][:,1])}.get(kd,np.zeros(k))
            if kd=='sleeve':hang=np.zeros(k)
            H=np.column_stack([hang,np.mod(np.arctan2(P[:,0],-P[:,2])/tau,1)*.999])
            if g=='hair':C=np.column_stack([np.clip((q['tone']-.02)/.34,0,1),np.full(k,.5),np.zeros(k),np.ones(k)]);U=q['U']
            elif g=='hand':C=np.column_stack([np.ones(k),np.zeros(k),np.ones(k),np.full(k,0. if q['name'].startswith('nk') else 1/255.)]);U=np.zeros((k,2))
            else:C=np.column_stack([q['ao'],np.full(k,q['lin']/255.),np.ones(k),1-ss(.22,.40,z)*(1. if kd=='leg' else 0)]);U=q['UV'] # a: legs under a skirt, the shader lets them give way
            F=q['F'][:,::-1] # the engine sees a face that runs with the clock
            A.append(dict(P=P,N=N,U=U,H=H,C=C,I=o,W=w,A=np.tile([0,0,0,1.],(k,1)),T=F+n));n+=k
        if g=='hand' and HAND.get('on'):
            f=open('/home/claude/art/dumps/rest_o_%s_mage.bin'%GBody.sex,'rb').read();nv,ni,bw=struct.unpack('<III',f[:12]);a=12
            def tk(t,w,c=nv):
                nonlocal a
                v=np.frombuffer(f,t,c*w,a).reshape(c,w);a+=c*w*4;return v
            P,N,C,I_,W=tk('<f4',3),tk('<f4',3),tk('<f4',4),tk('<i4',bw),tk('<f4',bw);T=tk('<i4',1,ni).reshape(-1,3);hd=(W*np.isin(I_,[BI['hd_r'],BI['hd_l']])).sum(1)>.6;T=T[hd[T].all(1)];u,i=np.unique(T,return_inverse=True);C2=np.zeros((len(u),4));C2[:,0]=C[u,0];C2[:,2]=1;C2[:,3]=1/255.
            A.append(dict(P=P[u].astype(float),N=N[u].astype(float),U=np.zeros((len(u),2)),H=np.zeros((len(u),2)),C=C2,I=I_[u][:,:4].astype(int),W=W[u][:,:4].astype(float),A=np.tile([0,0,0,1.],(len(u),1)),T=i.reshape(-1,3)+n))
        if A:G[g]=weld_({k:np.concatenate([q[k] for q in A]) for k in A[0]})
    return G
def save(name,G,extra):
    hd={'surf':[],**extra};bl=[]
    for g,q in G.items():
        hd['surf'].append([g,len(q['P']),len(q['T'])*3,[[float(e),len(t)*3] for e,t in q['L']]])
        for k,t in(('P','<f4'),('N','<f4'),('U','<f4'),('H','<f4'),('C','<f4'),('I','<i4'),('W','<f4')):bl.append(np.ascontiguousarray(q[k]).astype(t).tobytes())
        for t in[q['T']]+[t for _,t in q['L']]:bl.append(np.ascontiguousarray(t).astype('<i4').tobytes())
    j=json.dumps(hd).encode();j+=b' '*((4-len(j)%4)%4);open(OUT_+name+'.bin','wb').write(struct.pack('<I',len(j))+j+b''.join(bl))
def finish_all(G,lods):
    """each kind of cloth is thinned by itself; H travels along through the nearest point"""
    o={}
    for g,q in G.items():
        H=q.pop('H');P0=q['P'].copy();N0=q['N'].copy();b,e,c=finish_({g:q},lods[g]);r=b[g];from scipy.spatial import cKDTree;_,i=cKDTree(np.hstack([P0,N0*.01])).query(np.hstack([r['P'],r['N']*.01]));r['H']=H[i];o[g]=r;print('  ',g,len(q['T']),c,[round(x*1000,1) for x in e],flush=True)
    return o
GLOVE=dict(demon=[.012,.009,.014],shadow=[.010,.013,.017])
def hat(b):
    S=Silk(1024,512);S.ground((0,'#b98a48'),(.5,'#d8ab62'),(1,'#a87838'));rr=np.random.default_rng(2)
    for k in range(260):x=k/260.;S.pen(lambda q:(q.move_to(0,0),q.line_to(0,1)),['#8c6430','#e8c280','#a07038'][k%3],.0011,.0,at=(x,0),k=1.,asp=2.)
    for y in(.20,.40,.58,.76,.93):S.box(0,y,1,.018,'#7c5426')
    mt=silkmat('hat',S,lining='#4a3418');a=np.linspace(0,tau,41);u=np.linspace(.02,1,9);hh=lambda u:.175*np.clip(1-u,0,1)**1.15-.012*u;t_=np.array(M.Euler((math.radians(-13),math.radians(4),0)).to_matrix());X=np.stack([np.sin(a)[:,None]*u*.335,-np.cos(a)[:,None]*u*.335,np.tile(hh(u),(41,1))],-1)@t_.T+b.head+V(0,.045,.335);o=sheet('hathat',X,mt,smooth=0);q=limb((np.column_stack([np.sin(a)*.112,-np.cos(a)*.112,np.full(41,.132)])@t_.T+b.head+V(0,.045,.335)),.010,plain('hatb','#a8482c'),k=6)
KIND_.update(hathat='under',great='great')
NAME=dict(sword='cloud',demon='fiend',lotus='lily',phoenix='phoen',shadow='shade',wander='roam')
def tailor(k,sex):
    GBody.sex=sex;HAND.clear();C1.D[k]();b=GBody.last
    if k=='wander':hat(b)
    at=Atlas({'demon':1440,'shadow':1024}.get(k,1024));parts,lin_=harvest(b,at);G=pack(parts,b);n='o_%s_%s'%(sex,NAME[k]);G=finish_all(G,{'silk':(12500,6000,2600,1000),'gauze':(4600,2100,800,300),'hair':(2200,1100,450,180),'hand':(1500,700,300)});at.paint(OUT_+n);g=GLOVE.get(k);row=[*(g or [0,0,0]),0. if g else -1.,.9,.9,.9,0,0,0,0,0,.02,.02,.02,0];h=b.rest
    L=[[*(srgb(l) if l else (0,0,0)),1. if l else 0.] for l in lin_][:8];save(n,G,{**{q:h[q] for q in('bones','bind','wr','sh','fa')},'scale':1.,'two':False,'pal':[[0,0,0,-1.,.9,.9,.9,0,0,0,0,0,.02,.02,.02,0],row],'lin':[[float(x) for x in l] for l in L]});print(n,'density',round(at.d),'swatches',len(at.sw),'linings',len(L),flush=True)
if __name__=='__main__':
    import time
    for k in sys.argv[2].split(','):
        for s in sys.argv[3].split(','):t=time.time();tailor(k,s);print(k,s,round(time.time()-t),flush=True)
