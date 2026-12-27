"""The fourteen flying arms for the game: one to hold, a light one for the swarm, one picture each.
python3 gamearms.py 1 -> /tmp/meblade_art/robes/w_*.bin, k_*.bin, *_c.png, *_e.png"""
import sys,os,json,struct,cv2
from swords import *
import swords as S1,arms2 as S2
OUT_='/tmp/meblade_art/robes/';os.makedirs(OUT_,exist_ok=True)
sys.path.insert(0,'/home/claude/pet/tools/art/forge');_c=os.getcwd();os.chdir('/home/claude/pet/tools/art/forge');import opt;os.chdir(_c);opt.FAC.update({'silk':1.})
# name: maker, how it lies in the hand (move z, turned over, size), metal of the blade, light, triangles in the hand
T={'jade':(S1.jade,.135,0,1.0,.45,1.,2400),'star':(S1.star,.135,0,1.45,.35,1.3,2600),'qin':(S2.qin,.0,0,.80,.15,1.,2200),'ink':(S1.ink,.135,0,1.45,.55,1.3,2800),'sickle':(S2.sickle,.26,0,.80,.8,1.2,2200),'ice':(S1.ice,.135,0,1.05,.25,1.,2600),'umb':(lambda:S2.umb(.5),.745,0,.86,.0,.6,2400),
 'flame':(S1.flame,.135,0,.74,.6,1.,2400),'fan':(S2.fan,.0,0,.78,.6,1.,2600),'sun':(S1.sun,.135,0,1.0,.8,1.2,2600),'ring':(S2.ringw,-.315,1,.86,.9,1.2,2400),'storm':(S2.spear,.80,0,1.0,.85,1.2,2800),'bell':(S2.bell,-.165,1,.80,.9,.4,2600),'brush':(S2.brush,.55,0,1.25,.1,.5,2400),'umbo':(lambda:S2.umb(1.),.0,0,1.0,.0,.7,2400)}
enc=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055)
def weld_(P,N,U,F):
    k=np.column_stack([np.round(P*2e4),np.round(N*24),np.round(U*2048)]).astype(np.int64);_,f,i=np.unique(k,axis=0,return_index=True,return_inverse=True);F=i.ravel()[F];F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])];u,i=np.unique(F,return_inverse=True);f=f[u];return P[f],N[f],U[f],i.reshape(-1,3)
def orient(P,F):
    import re
    src=open('/home/claude/art/robes.py').read();a=src.index('def orient');b=src.index('def smoothn');ns={'np':np};exec(src[a:b],ns);return ns['orient'](P,F)
def paint(R,px,py,col,met,glo,view,far):
    """triangles in the plane, the nearest last. px,py in pixels (twice too big)"""
    h,w=R[0].shape[:2]
    for i in np.argsort(-far):
        if not view[i]:continue
        q=np.round(np.column_stack([px[i],py[i]])*16).astype(np.int32)
        cv2.fillConvexPoly(R[0],q,tuple(float(x) for x in col[i][::-1]),cv2.LINE_8,4);cv2.fillConvexPoly(R[1],q,(0.,float(glo[i]),float(met[i])),cv2.LINE_8,4)
_simp=opt.simp
def make(k):
    opt.simp=(lambda g,T_,err,**q:_simp(g,T_,err,prune=False,**q)) if k=='fan' else _simp
    f,dz,over,sc,bm,gk,tri=T[k];s,_,_=f();P=np.vstack(s.P);F=np.vstack(s.F);C=np.vstack(s.C);E=np.vstack(s.E);M_=np.concatenate(s.M);part=np.concatenate([np.full(len(q),i) for i,q in enumerate(s.F)]);pv=np.concatenate([np.full(len(q),i) for i,q in enumerate(s.P)])
    F=orient(P,F)
    if over:P=P*V(-1,1,-1)
    P=(P+V(0,0,dz if not over else -dz if k!='umb' else -dz))*sc if not over else (P-V(0,0,dz*-1 if False else 0)+V(0,0,{'ring':.315,'bell':.165}[k]))*sc
    col=np.clip(C[F].mean(1)+E[F].mean(1)*1.2,0,1);glo=np.clip(E[F].mean(1).max(1)*2.6*gk,0,1);glo[M_==4]=1.;met=np.where(M_==1,1.,np.where(M_==0,bm,0.));fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);U=np.zeros((len(P),2));lo,hi=P.min(0),P.max(0)
    if k=='umbo':
        top=pv<73;Rg=np.abs(P[top][:,:2]).max()*1.01;N_=512;H=N_;W=N_+80;R=[np.zeros((H*2,W*2,3),np.float32),np.zeros((H*2,W*2,3),np.float32)];tt=part<73
        U[top]=(P[top][:,:2]/Rg*.5+.5)*(N_-8)+4;U[top,1]=N_-U[top,1];d=(N_-8)/(hi[2]-lo[2]);sh=~top;U[sh,0]=N_+40+P[sh,0]*d;U[sh,1]=N_-4-(P[sh,2]-lo[2])*d;px,py=U[F][:,:,0]*2,U[F][:,:,1]*2;paint(R,px,py,enc(col),met,glo,tt&(fn[:,2]>0),-P[F][:,:,2].mean(1));paint(R,px,py,enc(col),met,glo,(~tt)&(fn[:,1]<0),P[F][:,:,1].mean(1))
    else:
        d=min(1016/(hi[2]-lo[2]),504/(hi[0]-lo[0]));d=min(d,900.);H=int(math.ceil((hi[2]-lo[2])*d/4)*4)+8;W=int(math.ceil((hi[0]-lo[0])*d/4)*4)+8;R=[np.zeros((H*2,W*2,3),np.float32),np.zeros((H*2,W*2,3),np.float32)];U[:,0]=(P[:,0]-lo[0])*d+4;U[:,1]=H-4-(P[:,2]-lo[2])*d;px,py=U[F][:,:,0]*2,U[F][:,:,1]*2;paint(R,px,py,enc(col),met,glo,fn[:,1]<0,P[F][:,:,1].mean(1))
    mask=(R[0].sum(-1)+R[1].sum(-1)>0).astype(np.uint8);a=R[0];b=R[1]
    for _ in range(5): # colours bleed over the edge
        g=cv2.dilate(mask,np.ones((3,3),np.uint8));n=cv2.blur(mask.astype(np.float32),(3,3));f1=cv2.blur(a*mask[...,None],(3,3))/np.maximum(n,1e-6)[...,None];f2=cv2.blur(b*mask[...,None],(3,3))/np.maximum(n,1e-6)[...,None];new=(g>0)&(mask==0);a[new]=f1[new];b[new]=f2[new];mask=g
    MASK=((R[0].sum(-1)+R[1].sum(-1))>0).astype(np.uint8);WID=MASK>0
    fill=lambda i:cv2.resize(cv2.blur(i*mask[...,None],(121,121))/np.maximum(cv2.blur(mask.astype(np.float32),(121,121)),1e-4)[...,None],(i.shape[1],i.shape[0]))
    a=np.where(mask[...,None]>0,a,fill(a));b=np.where(mask[...,None]>0,b,fill(b))
    a=cv2.resize(a,(W,H),interpolation=cv2.INTER_AREA);b=cv2.resize(b,(W,H),interpolation=cv2.INTER_AREA);cv2.imwrite(OUT_+'w_%s_c.png'%k,(a*255).clip(0,255).astype(np.uint8));cv2.imwrite(OUT_+'w_%s_e.png'%k,(b*255).clip(0,255).astype(np.uint8));U=U/np.array([W,H])
    # normals: faces that meet at less than 50 degrees share one
    _,key=np.unique(np.round(P*2e4).astype(int),axis=0,return_inverse=True);key=key.ravel();ar=np.linalg.norm(fn,axis=1);ok=ar>1e-12;F=F[ok];fn=fn[ok];un=fn/ar[ok][:,None];N0=np.zeros((key.max()+1,3))
    for i in range(3):np.add.at(N0,key[F[:,i]],fn)
    N0/=np.linalg.norm(N0,axis=1)[:,None]+1e-12;i=F.ravel();Nv=N0[key[i]];fl=np.repeat(un,3,0);sm=(Nv*fl).sum(1)>.62;Nv=np.where(sm[:,None],Nv,fl);g=np.array([[-1,0,0],[0,0,1],[0,1,0.]]);Pg=P[i]@g;Ng=Nv@g;Ug=U[i];Fg=np.arange(len(i)).reshape(-1,3)[:,::-1];p,n,u,F2=weld_(Pg,Ng,Ug,Fg)
    def tris(P,U,F): # flat list -> welded, smooth
        P=np.asarray(P,float);F=np.asarray(F);F=orient(P,F) if k in('umb','brush') else F;fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);N=np.zeros_like(P)
        for i in range(3):np.add.at(N,F[:,i],fn)
        N/=np.linalg.norm(N,axis=1)[:,None]+1e-12;return P@g,N@g,np.asarray(U)/np.array([W,H]),F[:,::-1]
    if k in('umb','brush'): # turned from its own outline
        rows=np.unique(np.r_[np.linspace(6,WID.shape[0]-7,30 if k=='umb' else 44),[]].astype(int));P2=[];U2=[];n=12
        for y in rows:
            xs=np.flatnonzero(WID[y]);w=(xs.max()-xs.min())/2 if len(xs) else 1;z=lo[2]+(H-4-y/2)/d
            for j in range(n+1):a_=j*tau/n;P2.append((w/2/d*cos(a_),w/2/d*sin(a_),z));U2.append((-lo[0]*d+4+w/2*cos(a_)*.96,y/2))
        ix=np.arange(len(rows)*(n+1)).reshape(-1,n+1);F3=np.stack([ix[:-1,:-1],ix[:-1,1:],ix[1:,1:],ix[1:,:-1]],-1).reshape(-1,4);p,n,u,F2=tris(P2,U2,np.vstack([F3[:,[0,1,2]],F3[:,[0,2,3]]]))
    fanlow=None
    if k=='fan': # for the swarm: every leaf two triangles
        P2=[];U2=[];F3=[]
        for j in range(15):
            a_=(j-7)*math.radians(148)/14;dd,pp=V(sin(a_),0,cos(a_)),V(cos(a_),0,-sin(a_));b0=len(P2);y_=(j-7.5)*.003
            for l_,w_ in((.02,0),(.40,-.030),(.56,0),(.40,.030)):q_=(dd*l_+pp*w_)*sc+V(0,y_,0);P2.append(q_);U2.append(((q_[0]-lo[0])*d+4,H-4-(q_[2]-lo[2])*d))
            F3+=[(b0,b0+1,b0+2),(b0,b0+2,b0+3)]
        fanlow=tris(P2,U2,F3)
    def puffed(st,th,rim): # cut out along the outline, swollen towards the middle
        import mapbox_earcut as ec
        from scipy.spatial import Delaunay
        dt=cv2.distanceTransform(MASK,cv2.DIST_L2,5);ms=cv2.morphologyEx(MASK,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8));cs,_=cv2.findContours(ms,cv2.RETR_CCOMP,cv2.CHAIN_APPROX_NONE);P2=[]
        for c_ in cs:
            if len(c_)<40:continue
            a_=cv2.approxPolyDP(c_,rim,True)[:,0].astype(float);L_=[]
            for p0_,p1_ in zip(a_,np.roll(a_,-1,0)):n_=max(1,int(np.linalg.norm(p1_-p0_)/(st*2.2)));L_+=[p0_+(p1_-p0_)*t/n_ for t in range(n_)]
            P2.append(np.array(L_))
        nb=sum(len(q_) for q_ in P2);yy,xx=np.mgrid[st//2:MASK.shape[0]:st,st//2:MASK.shape[1]:st];xx=xx+(np.arange(len(xx))%2)[:,None]*st/2;I=np.column_stack([xx.ravel(),yy.ravel()]);I=I[(I[:,0]<MASK.shape[1]-1)];ii=I.astype(int);I=I[dt[ii[:,1],ii[:,0]]>st*.38];A_=np.vstack(P2+[I]);D_=Delaunay(A_).simplices;ce=A_[D_].mean(1).astype(int);D_=D_[ms[ce[:,1],ce[:,0]]>0];ai=A_.astype(int).clip(0,[MASK.shape[1]-1,MASK.shape[0]-1]);hgt=np.clip(dt[ai[:,1],ai[:,0]]/2/d/.030,0,1)**.6*th;hgt[:nb]=0;X=np.column_stack([lo[0]+(A_[:,0]/2-4)/d,np.zeros(len(A_)),lo[2]+(H-4-A_[:,1]/2)/d]);U_=A_/2;q=X[D_];sg=np.sign(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])[:,1]);D_[sg>0]=D_[sg>0][:,::-1];a1=X-np.outer(hgt,V(0,1,0));a2=X+np.outer(hgt,V(0,1,0));n_=len(X);p_,nn,u_,f_=tris(np.vstack([a1,a2]),np.vstack([U_,U_]),np.vstack([D_,D_[:,::-1]+n_]))
        return p_,nn,u_,f_
    if k=='flame':p,n,u,F2=puffed(22,.013,2.2)
    if k=='umbo':
        P2=[(0,0,.07)];U2=[(N_/2,N_/2)];nr=24;rad=[.12,.30,.44,.475]
        for r_ in rad:
            for j in range(nr*2):a_=j*tau/nr/2;P2.append((r_*cos(a_),r_*sin(a_),-.20*(r_/.5)**1.55));U2.append(((r_*cos(a_)/Rg*.5+.5)*(N_-8)+4,N_-((r_*sin(a_)/Rg*.5+.5)*(N_-8)+4)))
        F3=[(0,1+j,1+(j+1)%48) for j in range(48)]
        for q in range(3):
            for j in range(48):a0,b0=1+q*48+j,1+q*48+(j+1)%48;F3+=[(a0,a0+48,b0+48),(a0,b0+48,b0)]
        for j in range(nr):
            a_=j*tau/nr;t_=len(P2);r_=.60;P2.append((r_*cos(a_),r_*sin(a_),-.265));U2.append(((r_*cos(a_)/Rg*.5+.5)*(N_-8)+4,N_-((r_*sin(a_)/Rg*.5+.5)*(N_-8)+4)));F3.append((1+144+(2*j-1)%48,t_,1+144+(2*j+1)%48))
        for y0,y1,rr in((-.02,-.66,.011),(-.66,-.86,.016)): # the stick
            b0=len(P2)
            for z in(y0,y1):
                for j in range(5):a_=j*tau/5;P2.append((rr*cos(a_),rr*sin(a_),z));U2.append((N_+40+rr*cos(a_)*d*.8,N_-4-(z-lo[2])*d))
            for j in range(5):q=(j+1)%5;F3+=[(b0+j,b0+5+j,b0+5+q),(b0+j,b0+5+q,b0+q)]
        p,n,u,F2=tris(P2,U2,F3)
    m=len(p);G=dict(P=p,N=n,U=u,C=np.tile([1,0,1,1.],(m,1)),A=np.tile([0,0,0,1.],(m,1)),I=np.zeros((m,4),int),W=np.tile([1.,0,0,0],(m,1)),T=F2);o=[]
    for nm,l in(('w_'+k,(tri,1100,450,160)),('k_'+k,(440,150) if k not in('qin','bell','fan') else (760,260))):
        if nm=='w_umbo':continue
        q={a_:v.copy() for a_,v in G.items()}
        if nm[0]=='k' and k not in('umb','umbo','qin','bell'):
            p_,n_,u_,f_=fanlow or (puffed(60,.014,5.) if k!='brush' else (p,n,u,F2));m_=len(p_);q=dict(P=p_,N=n_,U=u_,C=np.tile([1,0,1,1.],(m_,1)),A=np.tile([0,0,0,1.],(m_,1)),I=np.zeros((m_,4),int),W=np.tile([1.,0,0,0],(m_,1)),T=f_,L=[]);c=[len(f_)]
        elif k in('umb','umbo','brush','flame') and nm[0]=='w' or k=='umbo':q['L']=[];c=[len(q['T'])]
        else:r,e,c=opt.finish({'silk':q},l if k!='umb' else (260,));assert 'silk' in r,(k,c,e);q=r['silk']
        q['T']=opt.cache(q['T'],len(q['P']));q['L']=[(e_,opt.cache(t,len(q['P']))) for e_,t in q['L']];mm=len(q['P']);q['H']=np.zeros((mm,2))
        hd={'surf':[['silk',mm,len(q['T'])*3,[[float(e_),len(t)*3] for e_,t in q['L']]]],'lo':q['P'].min(0).tolist(),'hi':q['P'].max(0).tolist(),'tex':'w_'+k};bl=[]
        for a_,t in(('P','<f4'),('N','<f4'),('U','<f4'),('H','<f4'),('C','<f4'),('I','<i4'),('W','<f4')):bl.append(np.ascontiguousarray(q[a_]).astype(t).tobytes())
        for t in[q['T']]+[t for _,t in q['L']]:bl.append(np.ascontiguousarray(t).astype('<i4').tobytes())
        j=json.dumps(hd).encode();j+=b' '*((4-len(j)%4)%4);open(OUT_+nm+'.bin','wb').write(struct.pack('<I',len(j))+j+b''.join(bl));o.append(c)
    print(k,len(F2),o,(W,H),lo.round(2),hi.round(2),flush=True)
if __name__=='__main__':
    for k in (sys.argv[2].split(',') if len(sys.argv)>2 else T):make(k)
