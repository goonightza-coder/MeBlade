import sys;sys.path.insert(0,'/home/claude/anime')
from face1 import *
import json,struct
G=lambda d2,s:np.exp(-d2/(2*s*s))
R=lambda a,b:list(range(a,b))
MALE=dict(eye=(1.02,1.0),lip=.35,jaw=1.0,long=.0025,chin=.10,S=1.045,E0=(0,1.676,-.036),low=-.066,neck=1.22,man=True)
CFG={
 'ava':dict(face='Sendagaya_Shino',hair=[('Sendagaya_Shino',R(12,46),1,1),('HairSample_Female',R(6,22),1,0)],eye=(.93,.84),lip=1.,jaw=.97),
 'a2':dict(face='Darkness_Shibu',hair=[('Darkness_Shibu',R(0,40)+R(43,46),1,1)],eye=(.96,.74),lip=1.25,jaw=.95,tilt=.0034,brow=(-.0020,.0016)),
 'lyra':dict(face='Sendagaya_Shibu',hair=[('Victoria_Rubin',R(0,15)+R(25,53)+R(58,60),1,1),('HairSample_Female',R(6,14),1,0)],eye=(.90,.86),lip=.9,jaw=.99,tilt=.0004,brow=(.0014,-.0006)),
 'a3':dict(face='Vita',hair=[('Vita',[k for k in R(0,64) if k not in(51,52,56)],1,1)],eye=(.95,.78),lip=.8,jaw=1.02,tilt=.0024),
 'a4':dict(face='Sendagaya_Shino',hair=[('Sendagaya_Shino',R(0,46),1,1)],eye=(.98,.72),lip=1.1,jaw=.94,tilt=.0022,brow=(-.0008,.0008)),
 'kael':dict(MALE,face='HairSample_Male',hair=[('HairSample_Male',R(0,23)+R(24,114),1,1)],eye=(1.02,.96),tilt=.0020),
 'b2':dict(MALE,face='Sakurada_Fumiriya',flip=1,hair=[('Sakurada_Fumiriya',R(0,83),.80,1)],eye=(1.0,1.06),jaw=1.02,tilt=.0006,brow=(.0012,-.0004),hs=1.03),
 'rio':dict(MALE,face='Sakurada_Fumiriya',hair=[('Sakurada_Fumiriya',R(0,83),0,1)]),
 'dorn':dict(MALE,face='HairSample_Male',hair=[('HairSample_Male',R(24,51)+R(67,114),1,1),('HairSample_Male',[0,1,2,3,5,10],.60,0)],eye=(.94,.86),jaw=1.09,chin=.24,tilt=.0010,brow=(-.0022,.0004),neck=1.36,stubble=1),
 'b4':dict(MALE,face='HairSample_Male',hair=[('Sendagaya_Shino',R(19,43),1,1),('HairSample_Male',R(0,23),1,0)],eye=(1.06,.80),jaw=.97,tilt=.0036,brow=(-.0012,.0018),hs2=1.04)}
def subdiv(p,uv,t):
    # split every triangle in four; points shared by place and by uv
    e={};P=list(p);U=list(uv);o=[]
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in e: e[k]=len(P);P.append((P[a]+P[b])/2);U.append((U[a]+U[b])/2)
        return e[k]
    for a,b,c in t:
        x,y,z=mid(a,b),mid(b,c),mid(c,a);o+=[[a,x,z],[x,b,y],[z,y,c],[x,y,z]]
    return np.array(P),np.array(U),np.array(o)
def weld(p):
    q,i=np.unique(np.round(p,6),axis=0,return_inverse=True);return i.ravel()
def smooth(p,t,it,k=.5,hold=None):
    w=weld(p);n=w.max()+1;q=np.zeros((n,3));q[w]=p
    E=np.unique(np.sort(np.vstack([w[t[:,[0,1]]],w[t[:,[1,2]]],w[t[:,[2,0]]]]),1),axis=0);cnt=np.zeros(n)
    np.add.at(cnt,E[:,0],1);np.add.at(cnt,E[:,1],1)
    # border stays
    ed=np.sort(np.vstack([w[t[:,[0,1]]],w[t[:,[1,2]]],w[t[:,[2,0]]]]),1);u,c=np.unique(ed,axis=0,return_counts=True);b=np.zeros(n,bool);b[u[c==1].ravel()]=1
    for _ in range(it):
        for kk in (k,-k*1.04):
            s=np.zeros((n,3));np.add.at(s,E[:,0],q[E[:,1]]);np.add.at(s,E[:,1],q[E[:,0]])
            d=(s/np.maximum(cnt,1)[:,None]-q)*kk;d[b]=0;q=q+d
    return q[w]
def normals(p,t):
    w=weld(p);f=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]);n=np.zeros((w.max()+1,3))
    for k in range(3):np.add.at(n,w[t[:,k]],f)
    n/=np.linalg.norm(n,axis=1)[:,None]+1e-12;return n[w]
def tangents(p,n,uv,t):
    e1=p[t[:,1]]-p[t[:,0]];e2=p[t[:,2]]-p[t[:,0]];d1=uv[t[:,1]]-uv[t[:,0]];d2=uv[t[:,2]]-uv[t[:,0]]
    r=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1];r=np.where(np.abs(r)<1e-14,1e-14,r)[:,None]
    T=(e1*d2[:,1:]-e2*d1[:,1:])/r;B=(e2*d1[:,:1]-e1*d2[:,:1])/r
    a=np.zeros_like(p);b=np.zeros_like(p)
    nr=lambda x:x/(np.linalg.norm(x,axis=1)[:,None]+1e-12)
    T=nr(T);B=nr(B)
    for k in range(3):np.add.at(a,t[:,k],T);np.add.at(b,t[:,k],B)
    a=nr(a-n*(a*n).sum(1)[:,None]);b=nr(b-n*(b*n).sum(1)[:,None]);return a,b
def build(who):
    C=CFG[who];MAN=C.get('man',False);v=V('view/m/%s.glb'%C['face']);P=parts(v);D={}
    for n,p,nn,uv,t in P:
        k=next((a for a in ['Mouth','EyeWhite','Eyeline','Eyelash','Brow','Iris','Highlight','Face_00_SKIN','EyeExtra'] if a in n))
        if k=='Face_00_SKIN' and 'skin' in D: D['ear']=(p,uv,t);continue
        D['skin' if k=='Face_00_SKIN' else k]=(p,uv,t)
    # keep only the points used
    def cut(p,uv,t):
        u,i=np.unique(t,return_inverse=True);return p[u].copy(),uv[u].copy(),i.reshape(-1,3)
    D={k:cut(*x) for k,x in D.items()}
    ir=D['Iris'][0];L=ir[ir[:,0]>0];ec=(L.min(0)+L.max(0))/2;ey=ec[1];ex=ec[0]
    o,m=raster(D['skin'][1],D['skin'][0].astype(np.float32),D['skin'][2],512);mo=o[386,256].astype(float);no=o[338,256].astype(float);ch=D['skin'][0][:,1].min()
    print(who,'eye',ec.round(4),'mouth',mo.round(4),'nose',no.round(4),'chin',ch.round(4))
    def warp(p):
        p=p.astype(float).copy();x,y,z=p.T;s=np.sign(x);fr=1/(1+np.exp((z+.035)/.008))
        d=((np.abs(x)-ex)/.040)**2+((y-ey)/.034)**2;w=np.where(d<1,1,np.exp(-(d-1)*1.6))*fr
        x=x+s*(np.abs(x)-ex)*(C['eye'][0]-1)*w;y=y+(y-ey-.002)*(C['eye'][1]-1)*w
        # outer corner a touch higher
        y=y+C.get('tilt',.0016)*w*np.clip((np.abs(x)-ex)/.03,-1,1)
        # longer lower face, slimmer cheeks, a chin
        k=np.clip((ey-.018-y)/.08,0,1.2);y=y-C.get('long',.0085)*k**1.1
        x=x*(1-(1-C['jaw'])*np.exp(-((y-(ey-.05))/.04)**2))
        # a rounder chin and a softer corner of the jaw
        cy=ch+(.0004 if MAN else .0028);dn=np.clip((y-cy)/.045,0,1);x=x*(1+C.get('chin',.20)*np.exp(-((y-cy-.004)/.012)**2)*np.exp(-(x/.022)**2)+.05*np.exp(-((y-cy-.026)/.012)**2))
        y=y+.0042*np.exp(-((y-cy)/.007)**2)*np.exp(-(x/.010)**2)*(z<-.02)
        # nose: bridge, tip, wings
        t=np.clip((y-(no[1]))/(ey-no[1]),-.6,1.4);br=np.exp(-(x/.0065)**2)*np.exp(-((t-.45)/.6)**2)*fr
        z=z-.0034*br-.0022*np.exp(-(x/.0055)**2-((y-no[1])/.006)**2)*fr-.0012*np.exp(-((np.abs(x)-.0068)/.0032)**2-((y-no[1]+.002)/.004)**2)*fr
        # lips
        my=mo[1]-(.0014 if MAN else .0045);lw=np.exp(-(np.abs(x)/.0145)**4)*fr
        z=z-C['lip']*lw*(.0021*np.exp(-((y-my-.0032)/.0032)**2)+.0028*np.exp(-((y-my+.0046)/.0038)**2)-.0014*np.exp(-((y-my)/.0011)**2))
        z=z+.0010*np.exp(-(x/.012)**2-((y-my+.0125)/.004)**2)*fr # dip under the lip
        return np.stack([x,y,z],1)
    S=C.get('S',1.065);E0=np.array(C.get('E0',(0,1.738,-.052)));LO=C.get('low',0.)
    def place(p,neck=False):
        x,y,z=p.T;yy=E0[1]+(y-ey)*S;lim=ey-.0757;k=np.clip(lim-y,0,None) if neck else 0*y;yy=yy-k*.75
        return np.stack([x*S,yy,z*S+E0[2]],1)
    out=[]
    def add(name,p,uv,t,n=None,col=None):
        n=normals(p,t) if n is None else n;a,b=tangents(p,n,uv,t)
        w=np.sign((np.cross(n,a)*b).sum(1));w[w==0]=1
        c=np.ones((len(p),4)) if col is None else col
        y=p[:,1];hd=np.clip((y-LO-1.50)/.11,0,1);hd=hd*hd*(3-2*hd)
        if name=='hair': hd=np.clip((y-LO-1.44)/.16,0,1);hd=hd*hd*(3-2*hd)
        bi=np.zeros((len(p),4),np.int32);bi[:,0]=2;bi[:,1]=1;bw=np.zeros((len(p),4),np.float32);bw[:,0]=hd;bw[:,1]=1-hd
        # the engine winds the other way
        out.append((name,p,n,np.hstack([a,w[:,None]]),uv,c,bi,bw,t))
    # skin: finer, then shaped, then made round
    p,uv,t=D['skin'];p0=p
    for _ in range(2):p,uv,t=subdiv(p,uv,t);p=smooth(p,t,6,.5)
    ps=warp(p);np.savez('out/%s_skin.npz'%who,p=p,ps=ps,uv=uv,t=t,ey=ey,ex=ex,mo=mo,no=no)
    q=place(ps);c=np.ones((len(q),4));add('skin',q,uv,t,col=c)
    p,uv,t=D['ear'];p,uv,t=subdiv(p,uv,t);p=smooth(p,t,3);add('skin',place(p),uv,t)
    for a,b in [('Mouth','mouth'),('EyeWhite','white'),('Iris','iris'),('Highlight','glint'),('Eyeline','line'),('Eyelash','lash'),('Brow','brow')]:
        p,uv,t=D[a]
        if a in('Eyeline','Eyelash','Brow'):p,uv,t=subdiv(p,uv,t)
        q=warp(p)
        if a=='Mouth':q[:,2]+=.0035
        if a=='Brow' and 'brow' in C:k=np.clip((np.abs(q[:,0])-.012)/.055,0,1);q[:,1]+=C['brow'][0]*(1-k)+C['brow'][1]*k
        if a=='Iris':
            for g in(-1,1):
                k=q[:,0]*g>0;m0=(q[k].min(0)+q[k].max(0))/2;q[k,:2]=m0[:2]+(q[k,:2]-m0[:2])*1.09
        if a=='Iris': # a true round disc on the same surface, so nothing has to be cut away
            P2=[];U2=[];T2=[]
            for g in(-1,1):
                k=q[:,0]*g>0;Q=q[k];Uu=uv[k];cu=np.array([.25 if Uu[:,0].mean()<.5 else .75,.5])
                fit=lambda X,Y:np.linalg.lstsq(np.stack([np.ones(len(X)),X[:,0],X[:,1],X[:,0]**2,X[:,1]**2,X[:,0]*X[:,1]],1),Y,rcond=None)[0]
                L_=(Uu-cu)/[.1145,.258];Cc=fit(L_,Q);R,Nn=8,40;an=np.arange(Nn)/Nn*2*np.pi;l=[[0,0]]+[[r/R*np.cos(z),r/R*np.sin(z)] for r in range(1,R+1) for z in an];l=np.array(l)
                o0=len(P2) and sum(map(len,P2));P2.append(np.stack([np.ones(len(l)),l[:,0],l[:,1],l[:,0]**2,l[:,1]**2,l[:,0]*l[:,1]],1)@Cc);U2.append(cu+l*[.1145,.258])
                tt=[[0,1+i,1+(i+1)%Nn] for i in range(Nn)]
                for r in range(R-1):
                    for i in range(Nn):
                        i0=1+r*Nn+i;i1=1+r*Nn+(i+1)%Nn;tt+=[[i0,i0+Nn,i1+Nn],[i0,i1+Nn,i1]]
                tt=np.array(tt);w=P2[-1][tt[0]];
                if np.cross(w[1]-w[0],w[2]-w[0])[2]>0:tt=tt[:,[0,2,1]]
                T2.append(tt+o0)
            q=np.vstack(P2);uv=np.vstack(U2);t=np.vstack(T2)
        Q=place(q);cc=np.ones((len(Q),4));cc[:,0]=np.clip((Q[:,1]-E0[1])/.1+.5,0,1);cc[:,1]=np.clip(np.abs(Q[:,0])/.1,0,1);add(b,Q,uv,t,col=cc)
    # neck
    B=next(m for m in v.j['meshes'] if m['name'].startswith('Body'))
    pr=[p for p in B['primitives'] if 'Body_00_SKIN' in v.j['materials'][p['material']]['name']][0]
    p=v.acc(pr['attributes']['POSITION']).astype(float);uv=v.acc(pr['attributes']['TEXCOORD_0']).astype(float);t=v.acc(pr['indices']).reshape(-1,3).astype(int)
    k=(p[t][:,:,1].min(1)>ey-.2157-(.03 if MAN else 0))&(np.abs(p[t][:,:,0]).max(1)<.085);p,uv,t=cut(p,uv,t[k]);p,uv,t=subdiv(p,uv,t);p=smooth(p,t,3)
    c=np.zeros((len(p),4));c[:,3]=1;z0=.012;w=np.clip((ey-.0777-p[:,1])/.03,0,1);p[:,0]*=1+(C.get('neck',1.10)-1)*w;p[:,2]=z0+(p[:,2]-z0)*(1+.10*w);q=place(p,True);k=q[t][:,:,1].min(1)>(1.470 if MAN else 1.548);q,uv,t=cut(q,uv,t[k]);c=c[:len(q)];add('skin',q,uv,t,col=c)
    # hair
    hv=v.at(v.node('J_Bip_C_Head'))
    for f,ids,lift,sh in C['hair']:
        h=V('view/m/%s.glb'%f);h0=h.at(h.node('J_Bip_C_Head'));off=hv-h0;M=next(m for m in h.j['meshes'] if m['name'].startswith('Hair'))
        fm=f in('HairSample_Male','Sakurada_Fumiriya');sc=1.0 if fm==MAN else (1.03 if MAN else .975);mv=lambda p:(p-h0-[0,.09,.01])*sc+[0,.09,.01]+hv+([0,.0035,0] if MAN and not fm else [0,0,0])
        for i in ids:
            a=M['primitives'][i];A=a['attributes'];p=h.acc(A['POSITION']).astype(float);n=h.acc(A['NORMAL']).astype(float);uv=h.acc(A['TEXCOORD_0']).astype(float);t=h.acc(a['indices']).reshape(-1,3).astype(int)
            u,ii=np.unique(t,return_inverse=True);t=ii.reshape(-1,3);p=mv(p[u]);n=n[u];uv=uv[u]
            if C.get('flip'):p=p*[-1,1,1];n=n*[-1,1,1];t=t[:,[0,2,1]]
            if lift:
                lo=p[:,1].argmin();tx=abs(p[lo,0]);y1=p[:,1].max();aim=ey+.010-.045*np.clip((tx-.030)/.035,0,1)
                if p[lo,2]-hv[2]<-.082 and tx<.066 and p[lo,1]>ey-.075:
                    F=min(1,(y1-aim)/(y1-p[lo,1]))*(lift if lift<1 else 1);b=np.clip((y1-p[:,1])/(y1-p[lo,1]),0,1);p[:,1]=y1-(y1-p[:,1])*F
                    if F<.999:p[:,0]+=np.sign(p[lo,0]+.004)*.010*b**2*(1 if tx<.045 else 0);p[:,2]-=.003*b+(.012*b**2 if lift<1 else 0)
            c=np.ones((len(p),4));y=p[:,1];c[:,0]=np.clip((p[:,1].max()-y)/.42,0,1);c[:,1]=np.random.RandomState(i*7+len(f)).rand();c[:,2]=0
            add('hair',place2(p,ey,S,E0),uv,t,n=n,col=c)
        if sh:
            B=next(m for m in h.j['meshes'] if m['name'].startswith('Body'))
            a=[p for p in B['primitives'] if 'HairBack' in h.j['materials'][p['material']]['name']]
            if not a:continue
            a=a[0];A=a['attributes']
            p=h.acc(A['POSITION']).astype(float);n=h.acc(A['NORMAL']).astype(float);uv=h.acc(A['TEXCOORD_0']).astype(float);t=h.acc(a['indices']).reshape(-1,3).astype(int)
            u,ii=np.unique(t,return_inverse=True);t=ii.reshape(-1,3);c=np.ones((len(u),4));c[:,0]=.2;c[:,1]=.3;c[:,2]=1
            add('hair',place2(mv(p[u])+n[u]*.0022,ey,S,E0),uv[u],t,n=n[u],col=c)
    tucked(out,MAN,who in('ava','a4','b4'))
    # join by surface
    names=[];[names.append(x[0]) for x in out if x[0] not in names];H=[];bb=b''
    for n in names:
        q=[x for x in out if x[0]==n];o0=0;T=[]
        for x in q:T.append(x[8]+o0);o0+=len(x[1])
        cat=lambda k,d:np.concatenate([x[k] for x in q]).astype(d).tobytes()
        t=np.concatenate(T).astype(np.int32)[:,[0,2,1]];H.append([n,o0,t.size]);bb+=cat(1,'f4')+cat(2,'f4')+cat(3,'f4')+cat(4,'f4')+cat(5,'f4')+cat(6,'i4')+cat(7,'f4')+t.tobytes()
    h=json.dumps(H).encode();h+=b' '*(-len(h)%4);open('out/%s.bin'%who,'wb').write(struct.pack('<I',len(h))+h+bb);print([(a,b,c//3) for a,b,c in H])
def tucked(out,MAN,long=False):
    for x in out:
        if x[0]=='hair':
            p=x[1];
            if long: # long hair falls outside a standing collar
                k=np.clip(((1.560 if MAN else 1.625)-p[:,1])/.09,0,1);k=k*k*(3-2*k)*np.clip((p[:,2]+.02)/.05,0,1);p[:,2]+=.062*k;continue
            c=x[5];y0=1.500 if MAN else 1.560;x[5][:,3]=np.where((p[:,1]<y0+.02*np.sin(p[:,0]*300))&(p[:,2]>-.055)&(np.abs(p[:,0])<.125),0.,1.)
def place2(p,ey,S,E0): # hair keeps its own fall
    return np.stack([p[:,0]*S,E0[1]+(p[:,1]-ey)*S,p[:,2]*S+E0[2]],1)
if __name__=='__main__':
    for w in sys.argv[1:]:build(w)
