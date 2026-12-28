"""The four nano weapons for the game: the suit, its wings and the weapon -> game/*.bin,json. SRC=/tmp/vr/ OUT=/tmp/nano/ python3 togame.py rose crimson jade storm (then --arms for the weapons)
Triangles are flat; every corner: place, normal, smooth way out (for the drawn line), colour (gems) or row of the table, how high it sits and from which side it comes, bones."""
import sys,json,os,ctypes as ct
import v13,v11,v8
import shard as H
from shard import *
from mathutils.bvhtree import BVHTree
import meshoptimizer
from meshoptimizer import simplifier as ms
HERE=os.path.dirname(os.path.abspath(__file__))+'/';OUT=os.environ.get('OUT','/tmp/nano/');os.makedirs(OUT,exist_ok=True)
LEG=1.20 # a suit stands on longer legs, see rig.gd
REST=json.load(open(HERE+'rest.json'));REST['weapon']=REST['shield']=[0,0,0,1,0,0,0,1,0,0,0,1]
def _long():
    up=.88*(LEG-1)
    for b,v in REST.items():
        if b in('wr','weapon','shield') or b[:2] in('sn','ft'):continue
        v[1]+=up
    for s in 'rl':
        a=np.array(REST['th_'+s]);REST['sn_'+s][:3]=(a[:3]-a[6:9]*.44*LEG).tolist();b=np.array(REST['sn_'+s]);REST['ft_'+s][:3]=(b[:3]-b[6:9]*.44*LEG).tolist()
_long();BONES=['pelvis','chest','head','ua_r','ua_l','fa_r','fa_l','th_r','th_l','sn_r','sn_l','ft_r','ft_l','hd_r','hd_l','weapon','shield']
NAME=dict(rose='rose',crimson='flare',jade='demon',storm='volt')
ROW=dict(S2=3,cape=4,cape2=1,A=0,B=1,C=2,A2=2,S=3,D=4,suit=5,E=6,G=7,W=8,eye=8);GEM=9
BUDGET=dict(body=15000,wing=7000,arm=2600)
LIBS=ms.lib.meshopt_simplifyWithAttributes;LIBS.restype=ct.c_size_t;LIBS.argtypes=None
G0=np.array([[-1,0,0],[0,0,1],[0,1,0]],float) # studio -> game
def rest(b):v=np.array(REST[b]);return v[:3],v[3:].reshape(3,3).T
def frame(y,ref):
    y=unit(y);z=unit(ref-y*(ref@y));x=np.cross(y,z);return np.stack([x,y,z],1)
def maps(F):
    """for every bone: studio point -> the same place on the body at rest in the game"""
    J=lambda n:F.J['J_Bip_'+n];M_={};o=lambda b:rest(b)[0]
    hip,nk=J('C_Hips'),J('C_Neck');k=1.12
    def flat(a,b,s):return lambda P,a=a,b=b,s=np.asarray(s,float):((P-a)@G0.T)*s+b
    M_['pelvis']=flat(hip,o('pelvis'),(k,1.15,k));M_['chest']=flat(nk,o('head')+V3(0,.0,.0),(k,1.18,k));M_['head']=flat(nk,o('head'),(1.08,1.08,1.08))
    for s,S in(('r','R'),('l','L')):
        c,a,f,p=grip(F,S);c=np.asarray(c)
        hO,hB=rest('hd_'+s);w_=np.array(REST['wr'][:3] if s=='r' else REST['wr'][3:]);wrist=hO+hB@w_
        seg=dict(ua=(J(S+'_UpperArm'),J(S+'_LowerArm'),o('ua_'+s),o('fa_'+s),1.14),fa=(J(S+'_LowerArm'),J(S+'_Hand'),o('fa_'+s),wrist,1.14),th=(J(S+'_UpperLeg'),J(S+'_LowerLeg'),o('th_'+s),o('sn_'+s),1.12),sn=(J(S+'_LowerLeg'),J(S+'_Foot'),o('sn_'+s),o('ft_'+s),1.12))
        for n,(A,B,a_,b_,wd) in seg.items():
            side=G0.T@np.array([1. if s=='r' else -1.,0,0]) # what points outward keeps doing so
            fr=V3(0,-1,0) if n in('th','sn') else V3(0,-1,0);X=frame(B-A,fr)
            gf=np.array([0,0,-1.])
            Y=frame(b_-a_,gf);L=np.linalg.norm(b_-a_)/np.linalg.norm(B-A)
            M_[n+'_'+s]=lambda P,A=A,a_=a_,X=X,Y=Y,L=L,wd=wd:((P-A)@X)*np.array([wd,L,wd])@Y.T+a_
        # the hand: the handle and the way from the wrist to it
        X=frame(a,unit(c-J(S+'_Hand')));Y=frame(hB[:,1],unit(hO-wrist));M_['hd_'+s]=lambda P,c=c,hO=hO,X=X,Y=Y:((P-c)@X)*1.12@Y.T+hO
        A=J(S+'_Foot');t=J(S+'_ToeBase')-A;t[2]=0;X=np.stack([np.cross(unit(-t),V3(0,0,1)),V3(0,0,1),unit(-t)],1);X[:,0]=np.cross(X[:,1],X[:,2])
        fO,fB=rest('ft_'+s);z=unit(fB[:,2]*np.array([1,0,1]));Y=np.stack([np.cross(np.array([0,1.,0]),z),np.array([0,1.,0]),z],1)
        M_['ft_'+s]=lambda P,A=A,fO=fO,X=X,Y=Y:((P-A)@X)*np.array([1.10,1.05,1.10])@Y.T+fO
    return M_
def binding(n,c,F):
    """which bones carry a piece; c its middle"""
    s='r' if n.endswith('R') else 'l' if n.endswith('L') else ('r' if c[0]<0 else 'l')
    if n.startswith(('wing','back','chest','core','ribs')):return [('chest',1.)]
    if n.startswith(('visor','skull','cheek','crest','ears','mask')):return [('head',1.)]
    if n.startswith('neck'):return [('chest',.5),('head',.5)]
    if n.startswith('belly'):return [('pelvis',.5),('chest',.5)]
    if n.startswith(('skirt','war')):return [('pelvis',.7),('th_'+s,.3)]
    if n.startswith(('pelvis','hip')):return [('pelvis',1.)]
    if n.startswith('sho'):
        s='l' if c[0]>0 else 'r';return [('chest',.55),('ua_'+s,.45)]
    for a,b in(('thi','th'),('kne','sn'),('shi','sn'),('foot','ft'),('uarm','ua'),('elb','fa'),('farm','fa'),('hand','hd')):
        if n.startswith(a):return [(b+'_'+s,1.)]
    return [(('fa_' if c[2]>.80 else 'sn_')+('l' if c[0]>0 else 'r'),1.)] # spikes, scythes and rings: arm or shin
def ramp(cols,t):
    p=np.array([.0,.45,1.]);c=np.array([srgb(x) for x in cols]);t=np.clip(t,0,1);return np.stack([np.interp(t,p,c[:,i]) for i in range(3)],-1)
def pieces(groups,m,F,wing,out_):
    """evaluated pieces without bevels and drawn lines: (points, triangles, row, colour of every corner, binding)"""
    dg=lambda:bpy.context.evaluated_depsgraph_get();L=[];nz=F.neck[2] if F else 0;rg=np.random.default_rng(5)
    for n,objs in groups:
        for o in objs:
            try:
                if o.type!='MESH' or not o.data.materials:continue
            except ReferenceError:continue
            for q in list(o.modifiers):
                if q.type in('BEVEL','SOLIDIFY'):o.modifiers.remove(q)
        dgr=dg()
        for o in objs:
            try:
                if o.type!='MESH' or not o.data.materials:continue
            except ReferenceError:continue
            nm=o.data.materials[0].name.split('.')[0]
            if nm.startswith('ink') or nm=='x':continue
            e=o.evaluated_get(dgr);me=e.to_mesh();mw=np.array(o.matrix_world);P=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',P);P=P.reshape(-1,3)@mw[:3,:3].T+mw[:3,3];me.calc_loop_triangles();T=np.array([t.vertices for t in me.loop_triangles]).reshape(-1,3)
            if np.linalg.det(mw[:3,:3])<0:T=T[:,::-1]
            lu=np.empty(len(P));a=me.attributes.get('lu')
            if a and a.domain=='POINT' and len(a.data)==len(P):a.data.foreach_get('value',lu)
            else:lu[:]=.55
            e.to_mesh_clear()
            if not len(T):continue
            row=ROW.get(nm,None);c=P.mean(0)
            if n.startswith(('chest2','chest','sho','crest')) and nm in('G','W') and key!='storm':row=2
            col=np.ones((len(P),3))
            if nm in('X','Xs') or nm.startswith('X'):
                row=GEM;i=(0 if c[2]-nz<-.32 else 1 if c[2]-nz<.04 else 2) if n.startswith('wing') else 1
                if nm=='Xs':lu[:]=.80
                col=ramp(m['wing'][i],lu*.95+.06*rg.random())
            if n.startswith('wing') and key=='crimson' and nm=='D': # what one sees from behind
                row=GEM;col=ramp(m['wing'][0 if c[2]-nz<-.32 else 1 if c[2]-nz<.04 else 2],np.linalg.norm(P-V3(0,.1,nz-.07),axis=1)/1.05)*.62
            if nm=='cape2' or (key=='rose' and n.startswith('wing') and nm in('G','W') and P[:,2].min()<.95):continue
            if row is None:print('??',nm,n);row=4
            L.append([P,T,row,col,binding(n,c,F) if F else [('weapon',1.)]])
    return L
def outward_(P,T):
    """closed shells turn their faces out"""
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
    k,l=cc(coo_matrix((np.ones(len(T)*2),(T[:,[0,1]].ravel(),T[:,[1,2]].ravel())),(len(P),)*2),False);T=T.copy();tl=l[T[:,0]]
    a=P[T];cen=np.stack([np.bincount(l,P[:,i],k)/np.maximum(np.bincount(l,minlength=k),1) for i in range(3)],1)[tl];v=np.einsum('ij,ij->i',np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),a.mean(1)-cen);s=np.bincount(tl,v,k);bad=s[tl]<0;T[bad]=T[bad][:,[0,2,1]];return T
def weld_(P,C,T):
    k=np.concatenate([np.round(P*2e4),np.round(C*30)],1).astype(np.int64);_,f,i=np.unique(k,axis=0,return_index=True,return_inverse=True);T=i.ravel()[T];ok=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]);return P[f],C[f],T[ok]
def simp(P,C,T,err):
    P=np.ascontiguousarray(P,np.float32);A=np.ascontiguousarray(C,np.float32);w=np.array([.03]*3,np.float32);I=np.ascontiguousarray(T.reshape(-1),np.uint32);o=np.zeros_like(I);e=np.zeros(1,np.float32);p=lambda a,t:a.ctypes.data_as(ct.POINTER(t));z=ct.c_size_t
    n=LIBS(p(o,ct.c_uint),p(I,ct.c_uint),z(len(I)),p(P,ct.c_float),z(len(P)),z(12),p(A,ct.c_float),z(12),p(w,ct.c_float),z(3),None,z(0),ct.c_float(err),ct.c_uint(ms.SIMPLIFY_ERROR_ABSOLUTE|ms.SIMPLIFY_PRUNE),p(e,ct.c_float));return o[:n].reshape(-1,3).astype(int)
def bake(name,L,M_,budget,hide=True,extra=None):
    # one skin per colour and binding
    S={}
    for P,T,row,col,bd in L:S.setdefault((row,str(bd)),[bd,[]])[1].append((P,T,col))
    Q=[]
    for (row,_),(bd,q) in S.items():
        n=0;Ts=[]
        for P,T,c in q:Ts.append(outward_(P,T)+n);n+=len(P)
        P,C,T=weld_(np.concatenate([a[0] for a in q]),np.concatenate([a[2] for a in q]),np.concatenate(Ts));Q.append([row,bd,P,C,T])
    raw=sum(len(q[4]) for q in Q);lo,hi=2e-5,.03
    FC={7:1.6,8:1.6,5:1.5}
    for _ in range(12):
        e=(lo*hi)**.5;r=[simp(q[2],q[3],q[4],e*FC.get(q[0],1.)) for q in Q]
        if sum(map(len,r))>budget:lo=e
        else:hi=e;best=r;be=e
    vs=[];ts=[];o=0
    for q,T in zip(Q,best):vs.append(q[2]);ts.append(T+o);o+=len(q[2])
    B=BVHTree.FromPolygons(np.concatenate(vs).tolist(),np.concatenate(ts).tolist());r=np.random.default_rng(3);dirs=unit(r.normal(size=(22,3)))
    top=max(q[2][:,2].max() for q in Q);out={0:[],1:[]};lost=0
    for (row,bd,P,C,_),T in zip(Q,best):
        a=P[T];n=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]);l=np.linalg.norm(n,axis=1);k=l>1e-10;T=T[k];n=n[k]/l[k][:,None];a=a[k]
        N=np.zeros_like(P)
        for i in range(3):np.add.at(N,T[:,i],n)
        N=unit(N)
        # where it goes: the maps of its bones, mixed
        f=lambda X:sum(w*M_[b](X) for b,w in bd) if M_ else X@G0.T
        GP=f(P);GN=unit(f(P+N*.002)-GP)
        if name[0]=='v':cO,cB=rest('chest');GP=(GP-cO)@cB;GN=GN@cB
        from_=unit(a.mean(1)*[1,1,0]);side=(np.arctan2(a.mean(1)[:,1],-a.mean(1)[:,0])/tau)%1.
        gn=np.cross(GP[T[:,1]]-GP[T[:,0]],GP[T[:,2]]-GP[T[:,0]]);gn=unit(gn);ce=a.mean(1)
        for t in range(len(T)):
            ao=1.
            if M_:
                hit=0.;w=0.
                for d in dirs:
                    d=d if d@n[t]>0 else -d;ww=d@n[t];w+=ww;h=B.ray_cast(M.Vector(ce[t]+n[t]*.002),M.Vector(d),.26)
                    if h[0] is not None:hit+=ww*(1-(h[3]/.26)**.7)
                ao=1-hit/w
                if hide and ao<.045 and row not in(7,8):lost+=1;continue
            hgt=float(np.clip(ce[t][2]/2.1,0,1)) if name[0]=='m' else (float(np.clip(abs(ce[t][0])/1.0,0,1)) if name[0]=='v' else .5)
            for i in(0,2,1): # the engine winds the other way
                v=T[t][i];out[1 if row==GEM else 0].append((GP[v],gn[t],GN[v],(ao,1.,1.,row/255.) if row!=GEM else (*C[v],ao),(.5,.5),(hgt,side[t]),bd))
    hd=[];bl=[]
    for s in(0,1):
        if not out[s]:continue
        ix={};V_=[];I=[]
        for c in out[s]:
            k=(tuple(np.round(c[0],4)),tuple(np.round(c[1],2)),tuple(np.round(c[2],1)),tuple(np.round(c[3],2)),tuple(np.round(c[5],2)),str(c[6]))
            if k not in ix:ix[k]=len(V_);V_.append(c)
            I.append(ix[k])
        g=lambda j:np.array([v[j] for v in V_],np.float32);BI=np.zeros((len(V_),4),np.int32);W=np.zeros((len(V_),4),np.float32)
        for i,v in enumerate(V_):
            for j,(b,w) in enumerate(v[6]):BI[i,j]=BONES.index(b);W[i,j]=w
        A=[g(0),g(1),np.column_stack([g(2),np.ones(len(V_))]).astype(np.float32),g(3),g(4),g(5),BI,W,np.array(I,np.int32)];hd.append([s,len(V_),len(I)]);bl+=[x.tobytes() for x in A]
    if extra is not None:
        P,T,W0=extra;T=T[:,[0,2,1]];n=np.zeros_like(P);fn=np.cross(P[T[:,2]]-P[T[:,0]],P[T[:,1]]-P[T[:,0]])
        for i in range(3):np.add.at(n,T[:,i],fn)
        n=unit(n);I4=np.argsort(-W0,1)[:,:4];W4=np.take_along_axis(W0,I4,1);W4/=W4.sum(1,keepdims=True);m_=len(P)
        A=[P.astype(np.float32),n.astype(np.float32),np.column_stack([n,np.ones(m_)]).astype(np.float32),np.tile(np.float32([.85,1,1,5/255.]),(m_,1)),np.full((m_,2),.5,np.float32),np.column_stack([np.clip(P[:,1]/2.1,0,1),np.zeros(m_)]).astype(np.float32),I4.astype(np.int32),W4.astype(np.float32),T.astype(np.int32)];hd.append([0,m_,T.size]);bl+=[x.tobytes() for x in A]
    json.dump(dict(surf=hd,bones=BONES if M_ else None),open(OUT+name+'.json','w'));open(OUT+name+'.bin','wb').write(b''.join(bl))
    P=np.array([c[0] for s in out.values() for c in s]);print(name,'raw',raw,'->',[(a,b,c//3) for a,b,c in hd],'hidden',lost,'mm',round(be*1000,2),'box',P.min(0).round(2),P.max(0).round(2),flush=True)
def under(F):
    """the dark suit below the plates, soft at the joints"""
    G=lambda *k:sum((F.W.get(q,np.zeros(len(F.P))) for q in k));P=F.P;L=[];hz=F.hz;Zc=(F.J['J_Bip_C_Chest'][2]+hz)/2
    c=1/(1+np.exp(-(P[:,2]-Zc)/.035));W={'pelvis':G('torso','torsoL','torsoR')*(1-c),'chest':G('torso','torsoL','torsoR')*c,'head':G('neck')}
    for s,S in(('r','R'),('l','L')):
        for a,b in(('ua','ua'),('fa','la'),('hd','ha'),('th','ul'),('sn','ll'),('ft','ft')):W[a+'_'+s]=G(b+S)
    A=np.stack([W.get(b,np.zeros(len(P))) for b in BONES],1);A/=A.sum(1,keepdims=True)+1e-9;return P,F.T,A
def bake_under(F,M_):
    """returns it as pieces cut by their strongest pair of bones, so that everything goes through one writer"""
    P,T,A=under(F);best=None;lo,hi=1e-4,.03
    C=A[:,:3]*0
    for _ in range(11):
        e=(lo*hi)**.5;t=simp(P,A[:,[0,1,3]].copy(),T,e)
        if len(t)>2600:lo=e
        else:hi=e;best=t
    u,i=np.unique(best,return_inverse=True);return P[u],i.reshape(-1,3),A[u]
def run(k):
    global key
    key=k;m=v8.MIX[k];name=m['base'];st_=H.STYLE[name];st_.update(A=m['white'][0],Ash=m['white'][1],glow=m['glow'],sky=m['sky'],C=m['gold'][0],Csh=m['gold'][1],gold=True,edge=None,rim=((1,1,1),(1,1,1)));N=NAME[k]
    begin(.1);cap={};old=v8.run;v8.run=lambda a,b:cap.setdefault('m',v8.make);v11.run(k,.1);v8.run=old;st,F=cap['m'](name,pose_plain,sword_=False);bpy.context.view_layer.update();M_=maps(F)
    GR.pop('sword',None);wing=[(n,l) for n,l in GR.items() if n.startswith('wing')];body=[(n,l) for n,l in GR.items() if not n.startswith('wing')]
    if '--arms' not in sys.argv:
        bake('v_'+N,pieces(wing,m,F,True,None),M_,BUDGET['wing'],False);L=pieces(body,m,F,False,None)
        P,T,A=bake_under(F,M_);X=np.stack([M_.get(b,M_['chest'])(P) for b in BONES],1);X=np.einsum('ij,ijk->ik',A,X);bake('m_'+N,L,M_,BUDGET['body'],extra=(X,T,A))
        json.dump(dict(sole=float(min(M_['ft_r'](F.P[F.W['ftR']>.8]).min(0)[1],9))),open(OUT+N+'_x.json','w'))
    # the weapon, handle in the middle of nowhere, blade up
    before=set(bpy.data.objects);GR.clear()
    with part('arm'):(crystal_sword(V3(0,0,0),V3(0,0,1),V3(0,-1,0),1.0,True) if k=='storm' else st['weapon'](V3(0,0,0),V3(0,0,1),V3(0,-1,0),1.0))
    bpy.context.view_layer.update();bake('s_'+N,pieces([('arm',GR['arm'])],m,None,False,None),None,BUDGET['arm'])
    c=lambda x:[float(v) for v in srgb(x)];g=c(m['glow']);w=m['wing'];hot=c(w[1][2]);deep=c(w[1][1])
    wh=('#3a3656','#15131f') if m['white']==v8.BLACK else m['white']
    pal=[c(wh[0])+[0],c(m['gem'][0])+[0],c(m['gold'][0])+[0],c('#aab2c4')+[0],c('#2c2f42')+[0],c('#11131c')+[0],deep+[.62],g+[1.0],hot+[1.0],c(wh[1])+[0],c(m['gold'][1])+[0]]
    json.dump(dict(pal=pal,bones=BONES,at=[[float(x) for x in REST[b]] for b in BONES]),open(OUT+N+'_pal.json','w'))
if __name__=='__main__':run(sys.argv[1])
