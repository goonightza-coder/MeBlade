"""Makes the figures fit for a phone: weapons apart from bodies, four materials in all, hidden faces gone, several levels of detail.
reads bin/*.bin, writes mid/*.bin (same layout, plus level-of-detail index lists) and mid/pal.bin"""
import json,struct,sys,re,os,glob
import numpy as np, meshoptimizer as mo
from meshoptimizer import simplifier as ms
import ctypes as ct
LIB=ms.lib.meshopt_simplifyWithAttributes;LIB.restype=ct.c_size_t;LIB.argtypes=None
LAY={n:i for i,n in enumerate(('steel','leather','cloth','mail','wood','vine','skin'))}
def load(n):
    b=open('bin/%s.bin'%n,'rb').read();k=struct.unpack('<I',b[:4])[0];h=json.loads(b[4:4+k]);at=4+k;o=[]
    def take(c,t,w):
        nonlocal at
        a=np.frombuffer(b,t,c*w,at).reshape(c,w) if w>1 else np.frombuffer(b,t,c,at);at+=c*w*4;return a.copy()
    for s,nv,ni in h['surf']:o.append(dict(m=s,P=take(nv,'<f4',3),N=take(nv,'<f4',3),A=take(nv,'<f4',4),U=take(nv,'<f4',2),C=take(nv,'<f4',4),I=take(nv,'<i4',4),W=take(nv,'<f4',4),T=take(ni,'<i4',1).reshape(-1,3)))
    return h,o
src=open('game/palette.gd').read();ns={}
src=re.sub(r'const (\w+) := ',r'\1 = ',src.replace('extends RefCounted',''));exec(src,{'Color':lambda *a:list(a)},ns) if False else exec(src,{'Color':lambda *a:list(a)},ns:=dict())
PAL=ns['P'];gem=re.search(r'const GEM := (\{.*\})',open('game/mats.gd').read()).group(1);GEM=eval(gem,{'Color':lambda *a:list(a)})
lin=lambda c:[(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c[:3]]
IRIS={'tank':[.20,.34,.46],'swift':[.42,.25,.55],'mage':[.25,.50,.62],'great':[.36,.22,.08]}
FOES=('guard','frost','king','queen','stalker','brute','witch');BASE_={'king':'guard','queen':'frost','stalker':'swift','brute':'guard','witch':'mage'}
ROW=[];SMALL=[];HAIR=[]
def idx(L,r):
    r=[round(float(x),5) for x in r]
    if r not in L:L.append(r);assert len(L)<=250
    return L.index(r)
def stuff_row(q):
    d,base,met,ro,sc=q[:5];o=q[5] if len(q)>5 else {}
    g=lambda k,v:o.get(k,v)
    inl=g('inlay',None);gl=g('glow',None)
    return LAY[d],sc,[*lin(base),met,*lin(g('deep',[.02,.016,.012])),ro,*lin(g('edge',[.9,.88,.84])),g('wear',.6),*(lin(inl)+[inl[3]] if inl else [0,0,0,0]),*(lin(gl) if gl else [0,0,0]),g('glow_e',0.),g('nk',1.),g('grime',.75),g('pit',.4),g('sheen',0.),LAY[d],0,0,0]
def resolve(n,k):
    if n.startswith('i:'):
        q=PAL.get(k,{}).get(n)
        if q is None:return resolve(n[2:],'item')
        l,sc,r=stuff_row(q);return 'stuff',sc,idx(ROW,r)
    if n in GEM:return 'small',1.,idx(SMALL,[*lin(GEM[n][0]),GEM[n][1],1. if n in('diamond','moonstone','ice') else 0.,0,0,0])
    bs=k.split('_')[0]
    if n=='head':return 'head',1.,('tank','swift','mage','great').index(BASE_.get(bs,bs))
    if n=='eye':return 'small',1.,idx(SMALL,[*lin(IRIS.get(bs,[.3,.2,.1])),0,0,1,0,0])
    q=PAL.get(k,{}).get(n) or PAL.get(bs,{}).get(n) or PAL.get(BASE_.get(bs,''),{}).get(n) or PAL['all'].get(n)
    if q is None:print('MISSING',n,k);q=['steel',[1,0,1],0.,.5,1.]
    if n.startswith(('hair','fur')):return 'hair',1.,idx(HAIR,[*lin(q[1]),1. if q[0]=='fur' else 0.,*lin(q[2]),0])
    l,sc,r=stuff_row(q);return 'stuff',sc,idx(ROW,r)
def group(S,kind):
    """surfaces -> four groups; the row of the material table travels in the vertex colour"""
    G={}
    for s in S:
        g,sc,r=resolve(s['m'],kind);s=dict(s);s['U']=s['U']*sc;C=s['C'].copy()
        if g in('stuff',):C[:,3]=r/255
        elif g in('hair','small','head'):C[:,1]=r/255
        s['C']=C;G.setdefault(g,[]).append(s)
    o={}
    for g,L in G.items():
        n=0;T=[]
        for s in L:T.append(s['T']+n);n+=len(s['P'])
        o[g]={k:np.concatenate([s[k] for s in L]) for k in'PNAUCIW'};o[g]['T']=np.concatenate(T)
    return o
def compact(g,T):
    u,inv=np.unique(T,return_inverse=True);o={k:g[k][u] for k in'PNAUCIW'};o['T']=inv.reshape(-1,3);return o
def weld(g):
    key=np.concatenate([np.round(g['P']*2e4),np.round(g['N']*40),np.round(g['U']*400),np.round(g['C']*[60,60,60,255]),np.round(g['W']*20),g['I']],1).astype(np.int32)
    _,f,inv=np.unique(key,axis=0,return_index=True,return_inverse=True);T=inv.reshape(-1)[g['T']];k=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]);return compact({k_:g[k_][f] for k_ in'PNAUCIW'},T[k])
def simp(g,T,err,nw=.35,lock=None,prune=True,target=0):
    P=np.ascontiguousarray(g['P'],np.float32);A=np.ascontiguousarray(np.concatenate([g['N'],g['C'][:,:3],g['U']*.5],1),np.float32);w=np.array([nw]*3+[.12,.06,.03]+[.04,.04],np.float32)
    I=np.ascontiguousarray(T.reshape(-1),np.uint32);out=np.zeros_like(I);e=np.zeros(1,np.float32)
    p=lambda a,t:a.ctypes.data_as(ct.POINTER(t));z=ct.c_size_t
    n=LIB(p(out,ct.c_uint),p(I,ct.c_uint),z(len(I)),p(P,ct.c_float),z(len(P)),z(12),p(A,ct.c_float),z(A.shape[1]*4),p(w,ct.c_float),z(len(w)),None,z(target),ct.c_float(err),ct.c_uint(ms.SIMPLIFY_ERROR_ABSOLUTE|(ms.SIMPLIFY_PRUNE if prune else 0)),p(e,ct.c_float))
    return out[:n].reshape(-1,3).astype(int),float(e[0])
FAC={'head':.55,'hair':.8,'small':1.,'stuff':1.}
def level(G,target,lo=.00002,hi=.6):
    best=None
    for _ in range(13):
        m=(lo*hi)**.5;r={g:simp(q,q['T'],m*FAC[g])[0] for g,q in G.items()};n=sum(len(t) for t in r.values())
        if n>target:lo=m
        else:hi=m;best=(r,m,n)
        if best is None:last=(r,m,n)
    return best or last
def finish(G,lods):
    o={};b=level(G,lods[0]);base={g:compact(G[g],t) for g,t in b[0].items() if len(t)}
    for g in base:base[g]['L']=[]
    err=[b[1]];cnt=[b[2]]
    for t in lods[1:]:
        r=level(base,t)
        if r[1]>.14 or r[2]<60:continue
        for g in base:base[g]['L'].append((r[1],r[0][g]))
        err.append(r[1]);cnt.append(r[2])
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
    if 'stuff' in base: # keeps the texture coordinates small, they are stored in 16 bits
        q=base['stuff'];T=q['T'];n=len(q['P']);k,l=cc(coo_matrix((np.ones(len(T)*2),(T[:,[0,1]].ravel(),T[:,[1,2]].ravel())),(n,n)),False);c=np.maximum(np.bincount(l,minlength=k),1)
        for i in(0,1):q['U'][:,i]-=np.round(np.bincount(l,q['U'][:,i],k)/c)[l]
        q['uvr']=float(np.abs(q['U']).max())
    return base,err,cnt
def cache(t,nv):
    I=np.ascontiguousarray(t.reshape(-1),np.uint32);o=np.zeros_like(I);p=lambda a:a.ctypes.data_as(ct.POINTER(ct.c_uint));f=ms.lib.meshopt_optimizeVertexCache;f.argtypes=None;f.restype=None;f(p(o),p(I),ct.c_size_t(len(I)),ct.c_size_t(nv));return o.reshape(-1,3).astype(int)
def write(n,G,extra):
    hd={'surf':[],**extra};bl=[]
    for g,q in G.items():
        # neighbours together: the vertex cache and the tile binner of a phone like that
        vc=lambda t:cache(t,len(q['P']))
        q['T']=vc(q['T']);q['L']=[(e,vc(t)) for e,t in q['L']]
        u,first=np.unique(q['T'].reshape(-1),return_index=True);order=u[np.argsort(first)];new=np.zeros(len(q['P']),int);new[order]=np.arange(len(order))
        for k in'PNAUCIW':q[k]=q[k][order]
        q['T']=new[q['T']];q['L']=[(e,new[t]) for e,t in q['L']]
        hd['surf'].append([g,len(q['P']),len(q['T'])*3,[[e,len(t)*3] for e,t in q['L']]])
        for k,t in(('P','<f4'),('N','<f4'),('A','<f4'),('U','<f4'),('C','<f4'),('I','<i4'),('W','<f4')):bl.append(q[k].astype(t).tobytes())
        for t in[q['T']]+[t for _,t in q['L']]:bl.append(t.astype('<i4').tobytes())
    j=json.dumps(hd).encode();j+=b' '*((4-len(j)%4)%4);open('mid/%s.bin'%n,'wb').write(struct.pack('<I',len(j))+j+b''.join(bl))
def tri_bone(s,b):return (s['W']*(s['I']==b)).sum(1)[s['T']].min(1)>.98
def hidden(s):return s['C'][:,0][s['T']].max(1)<.035
def body(n,lods):
    h,S=load(n);B=h['bones'];k=n;out=[];wp=[];sh=[];foe=n in FOES
    for s in S:
        w=tri_bone(s,B.index('weapon'));q=tri_bone(s,B.index('shield'));d=s['m'].startswith('i:')
        wp.append((s,w));sh.append((s,q));keep=~(w|q|(d&(np.ones(len(w),bool))))
        if foe:keep=np.ones(len(w),bool)
        if s['m'] not in('hair','fur','eye'):keep&=~hidden(s)
        if keep.any():t=compact(s,s['T'][keep]);t['m']=s['m'];out.append(t)
    for t in out:
        if t['m']=='sash':t['P']=t['P']+t['N']*.007
    G={g:weld(q) for g,q in group(out,k).items()};raw=sum(len(q['T']) for q in G.values());G,e,c=finish(G,lods)
    write(n,G,{a:h[a] for a in('bones','bind','flags','wr','sh','fa','blade','scale')}|{'two':h.get('two',False)})
    print(n,'raw',raw,'->',c,'verts',sum(len(q['P']) for q in G.values()),{g:len(q['T']) for g,q in G.items()},'uv',round(G['stuff']['uvr'],1),'err mm',[round(x*1000,2) for x in e],flush=True)
    return h,wp,sh
def item(name,parts,h,bone,k,lods):
    M=np.array(h['bind'][bone]).reshape(4,4).T;I=np.linalg.inv(M);out=[]
    for s,m in parts:
        if m.any():
            t=compact(s,s['T'][m]);t['m']=s['m'];t['P']=t['P']@I[:3,:3].T+I[:3,3];t['N']=t['N']@M[:3,:3];t['A'][:,:3]=t['A'][:,:3]@M[:3,:3];t['I'][:]=0;t['W'][:]=[1,0,0,0];out.append(t)
    G={g:weld(q) for g,q in group(out,k).items()};G,e,c=finish(G,lods);P=np.concatenate([q['P'] for q in G.values()]);write(name,G,{'lo':P.min(0).tolist(),'hi':P.max(0).tolist()})
    print('  ',name,c,'y',P[:,1].min().round(2),P[:,1].max().round(2),[round(x*1000,2) for x in e],flush=True)
if __name__=='__main__':
    for c,wn in(('tank','sword'),('swift','dagger'),('mage','staff'),('great','great')):
        for t in'crl':
            n=c+'_'+t;h,wp,sh=body(n,(22000,11000,5200,2200) if t!='l' else (26000,12000,5600,2400))
            item('w_%s_%s'%(wn,t),wp,h,'weapon',n,(4200,2000,900,350) if t!='l' else (6500,2800,1200,450))
            if c=='tank':item('w_shield_%s'%t,sh,h,'shield',n,(3600,1700,800,300) if t!='l' else (6500,2800,1200,450))
    for n in FOES:body(n,(24000,11500,5200,2200))
    print('rows',len(ROW),'small',len(SMALL),'hair',len(HAIR));A=np.zeros((768,1,4),'<f4')
    json.dump({'stuff':ROW,'small':SMALL,'hair':HAIR},open('mid/pal.json','w'))
