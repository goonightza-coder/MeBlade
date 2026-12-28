"""The machines for the game: one skinned body each, and the four arms -> /tmp/meblade_art/nano. python3 nanogame.py 1 [kinds]"""
import os,sys,json
import numpy as np
from robshow import *
import bmesh
from mathutils.bvhtree import BVHTree
OUT='/tmp/meblade_art/nano/';os.makedirs(OUT,exist_ok=True)
ROW=['A','B','C','S','D','K','E','glow','glow2','glow3','wall'];SOFT=('glow3','wall')
BIND=dict(hips=[('pelvis',1.)],skirt=[('pelvis',1.)],waist=[('pelvis',.5),('chest',.5)],chest=[('chest',1.)],hatch=[('chest',1.)],wing=[('chest',1.)],ring=[('chest',1.)],halo=[('chest',1.)],cannon=[('chest',1.)],head=[('head',1.)],shield=[('fa_l',1.)],gun=[('fa_r',1.)],weapon=[('weapon',1.)])
def bind(b):
    n,_,s=b.rpartition('_')
    if n=='pad':return [('chest',.55),('ua_'+s,.45)]
    if n in('ua','fa','hd','th','sn','ft'):return [(b,1.)]
    return BIND[n if n in BIND else b]
G2=lambda P:np.stack([-P[...,0],P[...,2],P[...,1]],-1)
def outward(P,F):
    """mirrored pieces are inside out and some are wound both ways: every shell gets its faces turned to the outside"""
    key={};ix=[key.setdefault(tuple(p),len(key)) for p in np.round(P,5)];pts=list(key);bm=bmesh.new();vs=[bm.verts.new(p) for p in pts];fs=[]
    for f in F:
        g=[ix[i] for i in f];h=list(dict.fromkeys(g))
        try:fs.append(bm.faces.new([vs[i] for i in h]) if len(h)>2 else None)
        except ValueError:fs.append(None)
    ok=[f for f in fs if f is not None];bmesh.ops.recalc_face_normals(bm,faces=ok);bm.normal_update();o=[]
    # shells: closed ones by the space they hold
    seen={}
    for f in ok:
        if f in seen:continue
        st=[f];L=[];seen[f]=1
        while st:
            a=st.pop();L.append(a)
            for e in a.edges:
                for b in e.link_faces:
                    if b not in seen:seen[b]=1;st.append(b)
        m0=sum((a.calc_center_median() for a in L),M.Vector())/len(L);v=sum((a.calc_center_median()-m0).dot(a.normal)*a.calc_area() for a in L)
        for a in L:seen[a]=-1 if v<0 else 1
    for f,b in zip(F,fs):
        if b is None:o.append(f);continue
        q=P[list(f)];n=np.zeros(3)
        for i in range(len(f)):n+=np.cross(q[i],q[(i+1)%len(f)])
        o.append(tuple(reversed(f)) if np.dot(n,b.normal)*seen[b]<0 else f)
    bm.free();return o
def gather(L,rnd,order,bvh=None):
    """L: [(points in the space of the stage, faces, stuff, binding, points as they are stored)] -> triangles with everything a corner carries"""
    o={0:[],1:[]};r=np.random.default_rng(3);dirs=r.normal(size=(26,3));dirs/=np.linalg.norm(dirs,axis=1)[:,None]
    for P,F,K,bd,Q in L:
        F=outward(P,F)
        c=P.mean(0);rn=(np.arctan2(c[1],-c[0])/tau)%1.;u=order(c);N=np.zeros_like(P)
        fn=[]
        for f in F:
            q=P[list(f)];n=np.zeros(3)
            for i in range(len(f)):n+=np.cross(q[i],q[(i+1)%len(f)])
            fn.append(n)
            for i in f:N[i]+=n
        # points in one place share their direction, or the drawn line opens
        key={}
        for i,p in enumerate(np.round(P,4)):key.setdefault(tuple(p),[]).append(i)
        for ix in key.values():N[ix]=N[ix].sum(0)
        A=np.linalg.lstsq(np.column_stack([P,np.ones(len(P))]),np.column_stack([Q,np.ones(len(Q))]),rcond=None)[0][:3,:3] if bd is not None else None
        tn=(lambda v:nrm3(v@A)) if A is not None else (lambda v:v)
        for f,k,n in zip(F,K,fn):
            l=np.linalg.norm(n)
            if l<1e-9:continue
            n=n/l;q=P[list(f)];ce=q.mean(0);ao=1.
            if bvh is not None:
                d=dirs*np.sign(dirs@n)[:,None];hit=0.;w=0.
                for e in d:
                    ww=e@n;w+=ww;h=bvh.ray_cast(M.Vector(ce+n*.002),M.Vector(e),.30)
                    if h[0] is not None:hit+=ww*(1-(h[3]/.30)**.7)
                ao=1-hit/w
                if ao<.05 and k not in('glow','glow2','E'):continue
            m=len(f);T=[(0,1,2),(0,2,3)] if m==4 else [(0,i,i+1) for i in range(1,m-1)];UV=[(0,0),(1,0),(1,1),(0,1)] if m==4 else [(0,0),(1,0),(0,1)];fl=0. if m==4 else(1. if m==3 else .5)
            for t in T:
                for i in t:
                    v=f[i];Nq=tn(N[v]/(np.linalg.norm(N[v])+1e-9)+1e-6);o[1 if k in SOFT else 0].append((Q[v],tn(n),Nq,(ao,fl,1.,ROW.index(k)/255.),UV[i] if m<5 else(.5,.5),(u,rn),bd))
    return o
def write(name,o,bones,jets=None):
    hd=[];bl=[]
    for s in(0,1,2):
        S=o.get(s) or []
        if not S:continue
        # the same corner is stored once
        ix={};V_=[];I=[]
        for c in S:
            k=(tuple(np.round(c[0],4)),tuple(np.round(c[1],2)),tuple(np.round(c[2],2)),tuple(np.round(c[3],3)),c[4],tuple(np.round(c[5],3)),str(c[6]))
            if k not in ix:ix[k]=len(V_);V_.append(c)
            I.append(ix[k])
        I=np.array(I,np.int32).reshape(-1,3)[:,::-1];g=lambda j:np.array([v[j] for v in V_],np.float32)
        P,N,T=G2(g(0)) if bones is not None or True else 0,G2(g(1)),G2(g(2));B=np.zeros((len(V_),4),np.int32);W=np.zeros((len(V_),4),np.float32)
        if bones is not None:
            for i,v in enumerate(V_):
                for j,(b,w) in enumerate(v[6]):B[i,j]=bones.index(b);W[i,j]=w
        A=[P.astype(np.float32),N.astype(np.float32),np.column_stack([T,np.ones(len(T))]).astype(np.float32),g(3),g(4),g(5),B,W,I]
        hd.append([s,len(V_),I.size]);bl+=[a.tobytes() for a in A]
    json.dump(dict(surf=hd,bones=bones),open(OUT+name+'.json','w'));open(OUT+name+'.bin','wb').write(b''.join(bl));print(name,[(a,b,c//3) for a,b,c in hd],flush=True)
def cone(p,d,r,L,bd,store):
    """a tongue of fire: UV.y runs along it"""
    d=nrm3(V(*d));R=axis_(d);o=[];n=8;a=np.arange(n+1)*tau/n
    for z0,z1 in((0,.25),(.25,1.)):
        for i in range(n):
            q=[]
            for z,j in((z0,i),(z0,i+1),(z1,i+1),(z1,i)):w=r*np.interp(z,[0,.25,1],[.75,1.,.02]);q.append((V(*p)+R@V(cos(a[j])*w,sin(a[j])*w,z*L),R@V(cos(a[j]),sin(a[j]),0),(j/n,z)))
            for t in((0,1,2),(0,2,3)):
                for i_ in t:P,N,uv=q[i_];o.append((store(P),N,N,(1.,0.,1.,7/255.),uv,(.5,.5),bd))
    return o
def machine(k):
    who=WHO_[k];q=Q_[k];build(q);ps=worn(who,k);J=frames(ps,q);G=mx(s=FS);j=json.loads(open('/home/claude/art/pilots/%s_cl.bin'%who,'rb').readline());bones=['pelvis','chest','head','ua_r','ua_l','fa_r','fa_l','hd_r','hd_l','th_r','th_l','sn_r','sn_l','ft_r','ft_l','weapon'];L=[];tris=[];vs=[];o=0
    for b,ps_ in BON.items():
        A=G@J[b]
        for p,f,m in ps_:
            P=p@A[:3,:3].T+A[:3,3]
            if b=='weapon':S=p*.95*FS*V(1,-1,-1) # the blade points up the bone
            else:S=P-V(0,0,LIFT)
            L.append((P,f,m,bind(b),S))
            for g_ in f:tris.append(tuple(i+o for i in g_))
            vs.append(P);o+=len(p)
    bvh=BVHTree.FromPolygons(np.vstack(vs).tolist(),tris);r=gather(L,0,lambda c:float(np.clip(c[2]/2.05,0,1)),bvh)
    st=lambda P:P-V(0,0,LIFT);jets=[]
    for s in('l','r'):
        a=(G@np.r_[J['ft_'+s][:3,3],1])[:3];jets+=cone(a+V(0,.0,-.10),(0,.05,-1),.062,.62,[('ft_'+s,1.)],st)
        jets+=cone(a+V(0,.17,-.06),(0,.7,-1),.030,.32,[('ft_'+s,1.)],st);x=.075 if s=='l' else -.075;c=(G@np.r_[J['chest'][:3,3],1])[:3];jets+=cone(c+V(x,.20,.14),(x*.4,.75,-1),.050,.85,[('chest',1.)],st)
    r[2]=jets;bn=[]
    for b in bones:
        v=j['bones'][b]
        if b=='hd_l': # the left hand of the clips is no mirror of the right one: straight at the end of the forearm as it hangs in the game
            h=json.loads(open('/home/claude/art/pilots/%s_st.bin'%who,'rb').readline())['bones'];mm=lambda v:np.block([[np.array(v[3:12]).reshape(3,3).T,np.array(v[:3])[:,None]],[np.zeros((1,3)),1.]])
            X=mm(j['bones']['fa_l'])@np.linalg.inv(mm(h['fa_l']))@mm(h['hd_l']);v=[*X[:3,3],*X[:3,0],*X[:3,1],*X[:3,2]]
        bn.append(v if b!='weapon' else [0,0,0,1,0,0,0,1,0,0,0,1])
    write('m_'+k,r,bones);json.dump(dict(bones=bones,at=bn),open(OUT+'m_%s_bind.json'%k,'w'))
def arm(name,fn,s=1.,R=None):
    BON.clear();CB[:]=['w'];fn();L=[]
    for p,f,m in BON['w']:
        P=p*s if R is None else (p*s)@R.T;L.append((P,f,m,None,P))
    P=np.vstack([l[0] for l in L]);F=[];o=0
    for l in L:F+=[tuple(i+o for i in g) for g in l[1]];o+=len(l[0])
    write(name,gather(L,0,lambda c:.5,BVHTree.FromPolygons(P.tolist(),F)),None)
def mixc(a,b,t):return '#%02x%02x%02x'%tuple(int(int(a[i:i+2],16)*(1-t)+int(b[i:i+2],16)*t) for i in(1,3,5))
def pal(k):
    q=Q_[k];c=q['col'];e=q['en'];v=q.get('veil',(e[0],e[1]));return [[*map(float,srgb(x)),p] for x,p in((c[0],0),(c[1],0),(c[2],0),('#8d97a8',0),('#23262f',0),('#0a0c12',0),(e[1],.62),(q['glow'],1.05),(mixc(e[2],e[1],.42),.95),(v[1],.55),(e[1],.45))]
if __name__=='__main__':
    ks=sys.argv[2:] or list(Q_);json.dump({k:pal(k) for k in Q_},open(OUT+'pal.json','w'))
    for k in ks:
        machine(k);arm('s_'+k,lambda:q0sword(*(SWD.get(k) or(1.12,.075))),.80,np.diag([1.,-1.,-1.]));arm('g_'+k,lambda:gun_(k),.62 if k!='titan' else .58);arm('e_'+k,lambda:eshield(k),.86);arm('d_'+k,lambda:drone_(k),.85)
