"""The ten people of 0.10: heads out of free VRoid models (LICENSES.md) with their own painting. The models themselves are not in the repo.
python3 vroid.py <folder with rin.vrm, neera.vrm ...> <out>  ->  <out>/h_*.bin, e_*.bin for bake_heads.gd, and the pictures straight into assets/people"""
import sys,os,json,struct,hashlib,numpy as np,cv2
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE);sys.path.insert(0,os.path.dirname(HERE))
from vland import V
import slim,opt
from slim import raw,weld,finish,cache,FIGS
from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
import ctypes as ct
from meshoptimizer import simplifier as ms
SRC=sys.argv[1]+'/';OUT=sys.argv[2]+'/';PIC=os.path.abspath(HERE+'/../../../assets/people')+'/'
# skip: hair materials that stay away; big: how large the head is; long: hair that falls outside a collar
WHO={'rin':dict(),'neera':dict(),'aria':dict(long=1),'lyra':dict(skip=('HAIR_12','HAIR_05'),long=1),'mira':dict(),
 'kael':dict(man=1),'leon':dict(man=1),'shin':dict(man=1),'rio':dict(man=1,skip=('HAIR_07',)),'dorn':dict(man=1)}
BIG=(1.135,1.09)
def img(v,m):
    t=m.get('pbrMetallicRoughness',{});f=np.array(t.get('baseColorFactor',[1,1,1,1]));i=t['baseColorTexture']['index']
    q=cv2.imdecode(np.frombuffer(v.bv(v.j['images'][v.j['textures'][i]['source']]['bufferView'])[0],np.uint8),cv2.IMREAD_UNCHANGED)
    if q.shape[2]==3:q=np.dstack([q,np.full(q.shape[:2],255,np.uint8)])
    c=f[:3];c=np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055) # the file has it in linear light
    q=q.astype(float);q[...,:3]*=c[::-1];return np.clip(q,0,255).astype(np.uint8)
def solid(q):
    """colour under the clear places, so that no dark seam comes in when it is made smaller"""
    a=q[...,3]>8
    if a.all() or not a.any():return q
    from scipy.ndimage import distance_transform_edt as d
    i=d(~a,return_distances=False,return_indices=True);q=q.copy();q[...,:3]=q[i[0],i[1],:3];return q
def cut(p,n,uv,t):
    u,i=np.unique(t,return_inverse=True);return p[u],n[u],uv[u],i.reshape(-1,3)
def subdiv(p,n,uv,t):
    e={};P=list(p);N=list(n);U=list(uv);o=[]
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in e:
            e[k]=len(P);m=(n[a]+n[b]);m/=np.linalg.norm(m)+1e-9;q=(p[a]+p[b])/2
            pa=q-n[a]*np.dot(q-p[a],n[a]);pb=q-n[b]*np.dot(q-p[b],n[b]);P.append(q*.4+(pa+pb)*.3);N.append(m);U.append((uv[a]+uv[b])/2) # rounded after its normals
        return e[k]
    for a,b,c in t:x,y,z=mid(a,b),mid(b,c),mid(c,a);o+=[[a,x,z],[x,b,y],[z,y,c],[x,y,z]]
    return np.array(P),np.array(N),np.array(U),np.array(o)
def simp(g,T,err,nw=.35,lock=None,prune=True,target=0):
    """like opt.simp, but the picture on it counts"""
    P=np.ascontiguousarray(g['P'],np.float32);A=np.ascontiguousarray(np.concatenate([g['N'],g['C'][:,:3],g['U']],1),np.float32);w=np.array([.25]*3+[.02,.02,.1]+[g.get('uvw',.25)]*2,np.float32)
    I=np.ascontiguousarray(T.reshape(-1),np.uint32);out=np.zeros_like(I);e=np.zeros(1,np.float32);p=lambda a,t:a.ctypes.data_as(ct.POINTER(t));z=ct.c_size_t
    n=opt.LIB(p(out,ct.c_uint),p(I,ct.c_uint),z(len(I)),p(P,ct.c_float),z(len(P)),z(12),p(A,ct.c_float),z(A.shape[1]*4),p(w,ct.c_float),z(len(w)),None,z(target),ct.c_float(err),ct.c_uint(ms.SIMPLIFY_ERROR_ABSOLUTE|(ms.SIMPLIFY_PRUNE if prune else 0)),p(e,ct.c_float))
    return out[:n].reshape(-1,3).astype(int),float(e[0])
opt.simp=simp
opt.FAC.update({'head':.5,'hair':1.,'small':1.,'stuff':1.})
def build(who):
    K=WHO[who];man=bool(K.get('man'));v=V(SRC+who+'.vrm');j=v.j;turn=-1. if 'VRMC_vrm' in j['extensions'] else 1.
    L=[]
    for m in j['meshes']:
        for p in m['primitives']:
            mt=j['materials'][p['material']];a=p['attributes'];P=v.acc(a['POSITION']).astype(float)*[turn,1,turn];N=v.acc(a['NORMAL']).astype(float)*[turn,1,turn]
            L.append((mt['name'],mt,*cut(P,N,v.acc(a['TEXCOORD_0']).astype(float),v.acc(p['indices']).reshape(-1,3).astype(int))))
    of=lambda s:[x for x in L if s in x[0]]
    w=of('EyeIris')[0][2];r=w[w[:,0]>0];ey=(r[:,1].min()+r[:,1].max())/2;ez=r[:,2].mean()
    S=BIG[man];E0=np.array((0,1.676,-.036) if man else (0,1.738,-.052));zf=-.058*(1.12 if not man else 1.5) # the eyes of the old heads sat here
    S=S*K.get('big',1.);face=of('Face_00_SKIN');hy=face[0][2];tall=hy[:,1].max()-hy[:,1].min();S*=(.232 if man else .236)/tall
    dz=(-.112 if man else -.128)-ez*S # eyes at one depth, whatever the model
    put=lambda p:np.stack([p[:,0]*S,E0[1]+(p[:,1]-ey)*S,p[:,2]*S+dz],1)
    out={}
    def add(g,p,n,uv,t,c):
        y=p[:,1];lo=0. if not man else -.066;h=np.clip((y-lo-(1.44 if g=='hair' else 1.50))/(.16 if g=='hair' else .11),0,1);h=h*h*(3-2*h)
        A=np.zeros((len(p),4));A[:,0]=1;A[:,3]=1;I=np.zeros((len(p),4),np.int32);I[:,0]=2;I[:,1]=1;W=np.zeros((len(p),4));W[:,0]=h;W[:,1]=1-h
        if g=='hair': # a thread runs along v
            e1=p[t[:,1]]-p[t[:,0]];e2=p[t[:,2]]-p[t[:,0]];d1=uv[t[:,1]]-uv[t[:,0]];d2=uv[t[:,2]]-uv[t[:,0]];q=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1];q=np.where(np.abs(q)<1e-14,1e-14,q)[:,None]
            T=(e1*d2[:,1:]-e2*d1[:,1:])/q;B=(e2*d1[:,:1]-e1*d2[:,:1])/q;nr=lambda x:x/(np.linalg.norm(x,axis=1)[:,None]+1e-12);a=np.zeros_like(p);b=np.zeros_like(p)
            for k in range(3):np.add.at(a,t[:,k],nr(T));np.add.at(b,t[:,k],nr(B))
            a=nr(a-n*(a*n).sum(1)[:,None]);b=nr(b);s=np.sign((np.cross(n,a)*b).sum(1));s[s==0]=1;A=np.hstack([a,s[:,None]])
        out.setdefault(g,[]).append(dict(P=p,N=n,A=A,U=uv,C=c,I=I,W=W,T=t[:,[0,2,1]]))
    # the face with its own painting
    F=solid(img(v,face[0][1]));cv2.imwrite(PIC+'face_%s.png'%who,cv2.resize(F[...,:3],(1024,1024),interpolation=cv2.INTER_AREA))
    for x in face:
        p,n,uv,t=x[2:]
        if sum(len(q[5]) for q in face)<2000:p,n,uv,t=subdiv(p,n,uv,t)
        q=put(p);c=np.ones((len(p),4));near=lambda o,r0,r1:np.clip((np.min(np.linalg.norm(q[:,None]-put(o)[None],axis=2),axis=1)-r0)/(r1-r0),0,1)
        c[:,1]=np.minimum(near(of('FaceMouth')[0][2],.006,.014),near(of('EyeWhite')[0][2],.004,.010));add('head',q,n,uv,t,c)
    # neck: as much of the body as looks out of a collar
    chin=hy[:,1].min();floor=1.478 if man else 1.548
    for x in of('Body_00_SKIN'):
        p,n,uv,t=x[2:];q=put(p);lim=E0[1]-.080*S;q[:,1]=np.where(q[:,1]<lim,lim+(q[:,1]-lim)*.80,q[:,1]);k=(q[t][:,:,1].min(1)>floor)&(np.abs(q[t][:,:,0]).max(1)<(.080 if man else .068))&(q[t][:,:,1].max(1)<E0[1]+.02)
        if not k.any():continue
        q,n,uv,t=cut(q,n,uv,t[k]);k=np.clip((lim-q[:,1])/.03,0,1);q[:,0]*=1+(.04 if not man else .10)*k;g=np.clip(((1.535 if man else 1.602)-q[:,1])/.035,0,1);g=g*g*(3-2*g);q[:,0]*=1-.30*g;q[:,2]=.0+(q[:,2]-.0)*(1-.55*g) # inside the clothes further down
        c=np.zeros((len(q),4));c[:,3]=1;c[:,1]=1;add('head',q,n,uv*0,t,c)
    # hair: every painting gets a place in one sheet, twice side by side because the strands run over its edge
    sheet=np.zeros((1024,1024,4),np.uint8);cell={};means=[]
    for x in L:
        nm,m,p,n,uv,t=x;back='HairBack' in nm;frame='GlassesLowFrame' in nm
        if not(back or frame or 'Hair_00_HAIR' in nm) or any(s in nm for s in K.get('skip',())):continue
        im=img(v,m);one=back or frame;h=hashlib.md5(im.tobytes()+bytes([one])).hexdigest()
        if h not in cell:
            i=len(cell);assert i<8,who;cell[h]=i;q=solid(im);q=cv2.resize(q,(250,506),interpolation=cv2.INTER_AREA) if one else np.hstack([cv2.resize(q,(125,506),interpolation=cv2.INTER_AREA)]*2)
            q=cv2.copyMakeBorder(q,3,3,3,3,cv2.BORDER_REPLICATE);X,Y=(i%4)*256,(i//4)*512;sheet[Y:Y+512,X:X+256]=q
        i=cell[h];X,Y=(i%4)*256+3,(i//4)*512+3
        N_,l=cc(coo_matrix((np.ones(len(t)*2),(t[:,[0,1]].ravel(),t[:,[1,2]].ravel())),(len(p),)*2),False);lo=np.full((N_,2),9.);np.minimum.at(lo,l,uv);hi=np.full((N_,2),-9.);np.maximum.at(hi,l,uv)
        uv=uv-np.floor(lo+1e-3)[l];uv=np.clip(uv,0,[1 if one else 2,1]);U=np.stack([(X+uv[:,0]*(250 if one else 125))/1024,(Y+uv[:,1]*506)/1024],1)
        q=put(p);c=np.ones((len(p),4));top=np.full(N_,-9.);np.maximum.at(top,l,q[:,1]);c[:,0]=np.clip((top[l]-q[:,1])/.42,0,1);c[:,1]=np.random.RandomState(7).rand(N_)[l];hue=im[...,:3][im[...,3]>128].reshape(-1,3)
        c[:,2]=1. if back else (.5 if frame or K.get('keep') and any(s in nm for s in K['keep']) else 0.)
        if K.get('long'):k=np.clip(((1.560 if man else 1.625)-q[:,1])/.09,0,1);k=k*k*(3-2*k)*np.clip((q[:,2]+.02)/.05,0,1);q[:,2]+=.050*k
        else:y0=1.500 if man else 1.560;c[:,3]=np.where((q[:,1]<y0+.02*np.sin(q[:,0]*300))&(q[:,2]>-.055)&(np.abs(q[:,0])<.125),0.,1.)
        if back:q=q+n*.0015
        elif not frame:means.append((len(t),hue.mean(0),np.percentile(hue,12,axis=0),np.percentile(hue,85,axis=0)))
        add('hair',q,n,U,t,c)
    cv2.imwrite(PIC+'hair_%s.png'%who,cv2.resize(sheet,(512,512),interpolation=cv2.INTER_AREA))
    # eyes: one sheet for all that is painted there
    E=np.zeros((1024,1024,4),np.uint8);place={'FaceMouth':(0,0,256,256),'EyeWhite':(256,0,512,256),'EyeIris':(0,256,768,384),'EyeHighlight':(0,640,768,384),'FaceEyeline':(768,0,256,256),'FaceEyelash':(768,256,256,256),'FaceBrow':(768,512,256,256)}
    place={'FaceMouth':(768,768,256,256),'EyeWhite':(512,512,512,256),'EyeIris':(0,512,512,256),'EyeHighlight':(0,768,512,256),'FaceEyeline':(0,0,1024,256),'FaceEyelash':(0,256,512,256),'FaceBrow':(512,256,512,256)}
    for nm,(X,Y,w,h) in place.items():
        for x in of(nm):
            p,n,uv,t=x[2:];q=cv2.resize(solid(img(v,x[1])),(w-4,h-4),interpolation=cv2.INTER_AREA);E[Y:Y+h,X:X+w]=cv2.copyMakeBorder(q,2,2,2,2,cv2.BORDER_REPLICATE)
            U=np.stack([(X+2+np.clip(uv[:,0],0,1)*(w-4))/1024,(Y+2+np.clip(uv[:,1],0,1)*(h-4))/1024],1);q=put(p);k={'FaceMouth':1.,'EyeWhite':0.,'EyeIris':.5,'EyeHighlight':.25,'FaceEyeline':0.,'FaceEyelash':.5,'FaceBrow':1.}[nm]
            c=np.ones((len(q),4));c[:,0]=np.clip((q[:,1]-E0[1])/.1+.5,0,1);c[:,1]=np.clip(np.abs(q[:,0])/.1,0,1);c[:,2]=k;add('small' if nm in('FaceMouth','EyeWhite','EyeIris') else 'stuff',q,n,U,t,c)
            if nm=='EyeIris':iris=img(v,x[1])
    cv2.imwrite(PIC+'eyes_%s.png'%who,E)
    def join(L):
        n=0;T=[]
        for q in L:T.append(q['T']+n);n+=len(q['P'])
        o={k:np.concatenate([q[k] for q in L]).astype(np.int32 if k=='I' else np.float32) for k in'PNAUCIW'};o['T']=np.concatenate(T);return o
    fine=lambda g:slim.weld({**g,'U':g['U']*8}) # pictures ask for finer steps than flat colours
    def W(g):q=fine(g);q['U']=q['U']/8;return q
    G={'head':W(join(out['head']))};G,e0,c0=finish(G,(5200,2600,1100,450));H={'hair':W(join(out['hair']))};H,e1,c1=finish(H,(15000,7000,2800,1000));G.update(H)
    E_={'small':W(join(out['small'])),'stuff':W(join(out['stuff']))};E_,e2,c2=finish(E_,(2300,1000,400))
    h,_=raw(FIGS+'p_%s.bin'%('kael' if man else 'aria'));B={'bones':h['bones'],'bind':h['bind']};slim.OUT=OUT
    slim.out('h_'+who,G,B,uv=('head','hair'),tan=('hair',));slim.out('e_'+who,E_,B,uv=('small','stuff'))
    n=sum(m[0] for m in means);tone=lambda i:[round(float(x)/255,3) for x in sum(m[0]*m[i] for m in means)[::-1]/n]
    q=cv2.cvtColor(F[...,:3],cv2.COLOR_BGR2RGB)[int(F.shape[0]*.62):int(F.shape[0]*.70),int(F.shape[1]*.36):int(F.shape[1]*.44)].reshape(-1,3).mean(0)/255
    ir=iris[...,:3][iris[...,3]>128].mean(0)[::-1]/255
    print(who,'head',c0,'hair',c1,'eyes',c2,'cells',len(cell),'S',round(S,3),'skin',q.round(3).tolist(),'hair',tone(2),tone(3),'mean',tone(1),'iris',ir.round(3).tolist(),flush=True)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    for w in (sys.argv[3].split(',') if len(sys.argv)>3 else WHO):build(w)
