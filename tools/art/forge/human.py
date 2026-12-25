"""Real human bodies from the CC0 MakeHuman base mesh, in the space of our 17-bone rig."""
import numpy as np, gzip, json, os
D='/home/claude/makehumancommunity/mpfb2/src/mpfb/data/'
_c={}
def base():
    if 'b' in _c: return _c['b']
    V=[];T=[];F={};g='';G={}
    for l in open(D+'3dobjs/base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v':V.append([float(x) for x in p[1:4]])
        elif p[0]=='vt':T.append([float(x) for x in p[1:3]])
        elif p[0]=='g':g=p[1]
        elif p[0]=='f':
            q=[[int(y) for y in x.split('/')[:2]] for x in p[1:]]
            if len(q)==3:q.append(q[2])
            F.setdefault(g,[]).append([[a-1,b-1] for a,b in q])
    F={k:np.array(v) for k,v in F.items()}
    _c['b']=(np.array(V),np.array(T),F);return _c['b']
def target(n):
    for p in (D+'targets/'+n+'.target.gz',):
        a=np.zeros((19158,3))
        for l in gzip.open(p,'rt'):
            if l[0]=='#' or not l.strip():continue
            q=l.split();a[int(q[0])]=[float(x) for x in q[1:4]]
        return a
def frame(y,front):
    y=y/np.linalg.norm(y);z=-(front-y*front.dot(y));z/=np.linalg.norm(z);return np.array([np.cross(y,z),y,z]).T
def rodr(ax,t):
    ax=ax/np.linalg.norm(ax);K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]);return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
BONES=['pelvis','chest','head','ua_r','ua_l','fa_r','fa_l','th_r','th_l','sn_r','sn_l','ft_r','ft_l','hd_r','hd_l','weapon','shield']
MAP={'Root':'pelvis','pelvis':'pelvis','spine_01':None,'spine_02':None,'spine_03':'chest','neck_01':None,'head':'head'}
class Human: pass
def make(morph,curl=(1.0,1.0),sh_w=.21,fa=.315):
    """morph {target: weight}; returns vertices in metres facing -Z, joints, weights to our bones, bind matrices"""
    V0,T,F=base();V=V0.copy()
    for n,w in morph.items():V=V+target(n)*w
    J={g[6:]:V[np.unique(f[:,:,0])].mean(0) for g,f in F.items() if g.startswith('joint-')}
    rig=json.load(open(D+'rigs/standard/rig.game_engine.json'));rig=rig.get('bones',rig)
    def jp(b,e='head'):
        s=rig[b][e]
        if s['strategy']=='CUBE':return J[s['cube_name'][6:]]
        if s['strategy']=='VERTEX':return V[s['vertex_index']]
        return V[s['vertex_indices']].mean(0)
    W=json.load(open(D+'rigs/standard/weights.game_engine.json'))['weights'];names=list(W)
    M=np.zeros((len(V),len(names)))
    for i,n in enumerate(names):
        a=np.array(W[n]);
        if len(a):M[a[:,0].astype(int),i]=a[:,1]
    # to metres, facing -Z, feet on the floor, legs .88 long
    P={n:jp(n) for n in names if n!='Root'}
    leg=np.linalg.norm(P['thigh_l']-P['calf_l'])+np.linalg.norm(P['calf_l']-P['foot_l']);s=.88/leg
    R=np.diag([-s,s,-s]);V=V@R;P={k:v@R for k,v in P.items()}
    y0=V[np.unique(F['body'][:,:,0])][:,1].min();V[:,1]-=y0
    for k in P:P[k]=P[k]-[0,y0,0]
    # close the hands round a grip: every finger bends joint by joint until it touches the handle
    grip={};fj={}
    from scipy.optimize import minimize
    def seg(p,q,c,ax):
        t=np.linspace(.15,1,12)[:,None];x=p+(q-p)*t-c;x=x-ax*(x@ax)[:,None];return np.linalg.norm(x,axis=1).min()
    for si,sd in(('r',0),('l',1)):
        cu=curl[sd];hand=1 if si=='r' else -1
        H=P['hand_'+si];mid=P['middle_01_'+si];out=(mid-H)/np.linalg.norm(mid-H)
        th=P['index_01_'+si]-P['pinky_01_'+si];th-=out*th.dot(out);th/=np.linalg.norm(th);palm=np.cross(th,out)*hand
        ax=np.cross(out,palm);yy=th*np.cos(.30)+out*np.sin(.30);xx=out*np.cos(.30)-th*np.sin(.30);fr=np.array([xx,yy,np.cross(xx,yy)]).T
        solve=not isinstance(cu,(int,float));Rh=cu[0] if solve else .015
        g=(P['index_01_'+si]+P['pinky_01_'+si]+mid+P['ring_01_'+si])/4+palm*(Rh+.0125)+out*.004
        X={}
        def rotabout(p,ax_,a):
            r=rodr(ax_,a);return r,p-r@p
        def comp(A,B):return A[0]@B[0],A[0]@B[1]+A[1]
        for f,k,thick in(('index',.93,.0088),('middle',1.0,.0090),('ring',1.04,.0086),('pinky',1.05,.0076)):
            n=[f+'_0%d_%s'%(i,si) for i in(1,2,3)];Tm=(np.eye(3),np.zeros(3));p3=P[n[2]]+(P[n[2]]-P[n[1]])*.92;nx=[P[n[1]],P[n[2]],p3]
            for i in range(3):
                pp=Tm[0]@P[n[i]]+Tm[1];axw=Tm[0]@ax;a=0.
                if solve:
                    for a in np.linspace(0,[1.45,1.95,1.30][i],80):
                        t=comp(rotabout(pp,axw,a),Tm);q=t[0]@nx[i]+t[1]
                        if seg(pp,q,g,yy)<=Rh+thick+.0012 and a>[.35,.5,.3][i]:break
                else:a=[1.10,1.55,.75][i]*cu*k
                Tm=comp(rotabout(pp,axw,a),Tm);X[n[i]]=Tm
        n=['thumb_0%d_%s'%(i,si) for i in(1,2,3)];p3=P[n[2]]+(P[n[2]]-P[n[1]])*.95
        def chain(v):
            Tm=(np.eye(3),np.zeros(3));o=[];Ts=[]
            for i in range(3):
                pp=Tm[0]@P[n[i]]+Tm[1];w=np.array(v[i*3:i*3+3]);a=np.linalg.norm(w)
                if a>1e-6:Tm=comp((rodr(w,a),pp-rodr(w,a)@pp),Tm)
                Ts.append(Tm);o.append(Tm[0]@([P[n[1]],P[n[2]],p3][i])+Tm[1])
            return Ts,o
        if solve:   # the thumb crosses on the other side and rests on the first two fingers
            t2=g-out*(Rh+.013)+palm*.006+yy*.036;t3=g-out*(Rh*.35)+palm*(Rh+.018)+yy*.026
            def cost(v):
                _,o=chain(v);e=((o[1]-t2)**2).sum()*3+((o[2]-t3)**2).sum()*4
                for p_,q_ in((o[0],o[1]),(o[1],o[2])):e+=max(0,Rh+.010-seg(p_,q_,g,yy))**2*30
                return e*1e4+(np.array(v)**2).sum()*.03+(np.array(v[6:])**2).sum()*.05
            v=minimize(cost,np.zeros(9)+.01,method='Powell',options=dict(maxiter=6000,xtol=1e-4,ftol=1e-7)).x
        else:
            d=-(out*.9+palm*.45)*hand;d/=np.linalg.norm(d);v=np.concatenate([d*.62*cu,d*.45*cu,d*.55*cu])
        for i,Tm in enumerate(chain(v)[0]):X[n[i]]=Tm
        N=np.zeros_like(V);hit=np.zeros(len(V))
        for m_,(r,t) in X.items():
            w=M[:,names.index(m_)][:,None];N+=w*(V@r.T+t);hit+=w[:,0]
        V=np.where(hit[:,None]>0,N+(1-hit[:,None])*V,V)
        grip[si]=(g,fr,palm,out,th)
        for m_,(r,t) in X.items():fj[m_]=(r@P[m_]+t,r)
    # weights to the rig
    Bw=np.zeros((len(V),17));ix={b:i for i,b in enumerate(BONES)}
    hipc=(P['thigh_r']+P['thigh_l'])/2;pel=hipc+[0,.05,0];she=(P['upperarm_r']+P['upperarm_l'])/2
    cy=pel[1]+.15*(she[1]-pel[1])/.49
    ch=np.array([0,cy,she[2]*.6+pel[2]*.4]);neck=P['head'].copy();neck[0]=0
    nb=P['neck_01'].copy()
    for i,n in enumerate(names):
        w=M[:,i]
        if not w.any():continue
        S='_r' if n.endswith('_r') else '_l'
        if n in('Root','pelvis'):Bw[:,0]+=w
        elif n=='spine_03' or n.startswith('clavicle'):Bw[:,1]+=w
        elif n in('spine_01','spine_02'):
            k=np.clip((V[:,1]-(cy-.10))/.20,0,1);k=k*k*(3-2*k);Bw[:,1]+=w*k;Bw[:,0]+=w*(1-k)
        elif n=='neck_01':
            k=np.clip((V[:,1]-(nb[1]-.01))/(neck[1]-nb[1]+.03),0,1);Bw[:,2]+=w*k;Bw[:,1]+=w*(1-k)
        elif n=='head':Bw[:,2]+=w
        elif n.startswith('upperarm'):Bw[:,ix['ua'+S]]+=w
        elif n.startswith('lowerarm'):Bw[:,ix['fa'+S]]+=w
        elif n.startswith('thigh'):Bw[:,ix['th'+S]]+=w
        elif n.startswith('calf'):Bw[:,ix['sn'+S]]+=w
        elif n.startswith(('foot','ball')):Bw[:,ix['ft'+S]]+=w
        else:Bw[:,ix['hd'+S]]+=w
    # bind matrices: 4x4, bone local -> model. y axis scaled so that our bone lengths hit the real joints
    Bd={};F_=np.array([0,0,-1.]);U=np.array([0,1.,0])
    def mat(o,R,sy=1.,sx=1.):
        m=np.eye(4);m[:3,:3]=R@np.diag([sx,sy,sx]);m[:3,3]=o;return m
    Bd['pelvis']=mat(pel,np.eye(3));Bd['chest']=mat(ch,np.eye(3),(she[1]-cy)/.34);Bd['head']=mat(np.array([0,cy+.43*(she[1]-cy)/.34,ch[2]]),np.eye(3))
    for s_ in'rl':
        a,b_,c=P['upperarm_'+s_],P['lowerarm_'+s_],P['hand_'+s_]
        Bd['ua_'+s_]=mat(a,frame(a-b_,-F_),np.linalg.norm(a-b_)/.30)
        g=grip[s_][0]
        Bd['fa_'+s_]=mat(b_,frame(b_-c,-grip[s_][4]),1.)
        fa_len=np.linalg.norm(b_-c)+np.dot(g-c,(c-b_)/np.linalg.norm(c-b_))
        t,k,f_=P['thigh_'+s_],P['calf_'+s_],P['foot_'+s_]
        Bd['th_'+s_]=mat(t,frame(t-k,F_),np.linalg.norm(t-k)/.44);Bd['sn_'+s_]=mat(k,frame(k-f_,F_),np.linalg.norm(k-f_)/.44)
        toe=P['ball_'+s_]-f_;toe[1]=0;Bd['ft_'+s_]=mat(f_,frame(U,toe));Bd['hd_'+s_]=mat(g,grip[s_][1])
    Bd['weapon']=Bd['hd_r'];Bd['shield']=Bd['hd_l'].copy()
    h=Human();h.wr=[float(np.linalg.norm(P['lowerarm_r']-P['hand_r'])),*[(grip[q][1].T@(P['hand_'+q]-grip[q][0])).round(5).tolist() for q in 'rl']];h.V=V;h.T=T;h.F=F;h.W=Bw/np.maximum(Bw.sum(1,keepdims=True),1e-9);h.B=Bd;h.P=P;h.fj=fj;h.grip=grip;h.fa_len=fa_len;h.sh=abs(P['upperarm_r'][0]);h.height=V[np.unique(F['body'][:,:,0])][:,1].max();h.J={k:(v@R)-[0,y0,0] for k,v in J.items()}
    return h
def macro(sex='male',age='young',race='caucasian',muscle=0,weight=0):
    """muscle, weight -1..1"""
    m={'macrodetails/%s-%s-%s'%(race,sex,age):1.0}
    def pick(x,lo,mid,hi):return ((lo,-x),(mid,1+x)) if x<0 else ((mid,1-x),(hi,x))
    for a,u in pick(muscle,'minmuscle','averagemuscle','maxmuscle'):
        for b,w in pick(weight,'minweight','averageweight','maxweight'):
            if u*w>1e-3:m['macrodetails/universal-%s-%s-%s-%s'%(sex,age,a,b)]=u*w
    return m
if __name__=='__main__':
    h=make(macro(muscle=.8))
    print('height',h.height,'shoulder',h.sh,'fa_len',h.fa_len,{k:v[:3,3].round(3).tolist() for k,v in h.B.items()})
    u=np.unique(h.F['body'][:,:,0]);print(len(u),len(h.F['body']),'head verts',(h.W[u,2]>.5).sum(),'faces head',(h.W[h.F['body'][:,:,0],2].mean(1)>.5).sum())
    t=h.T[h.F['body'][:,:,1]];q=h.W[h.F['body'][:,:,0],2].mean(1)>.5;print('head uv',t[q].reshape(-1,2).min(0),t[q].reshape(-1,2).max(0))
    print([ (g,len(f)) for g,f in h.F.items() if g.startswith('helper')])
