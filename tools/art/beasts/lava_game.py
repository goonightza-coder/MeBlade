from herd import *
from heads import Flesh
bones(WINGS[0]+['jaw'],WINGS[1]+[6]);fresh(1);r=np.random.default_rng(7);sol=Solids()
OB=srgb('#1b1619');AS=srgb('#413637');EM=srgb('#ff4a06');HO=srgb('#ffa030')
f=Flesh(.16);f.add((0,-.75,2.35),(0,-.05,2.20),.55,.60,(.92,1,1.05)).add((0,-.05,2.20),(0,.95,2.10),.60,.46,(.92,1,1)).add((0,.95,2.10),(0,1.35,1.98),.44,.32)
NK=spl([V(0,-.80,2.55),V(0,-1.22,3.00),V(0,-1.28,3.55),V(0,-1.36,4.02),V(0,-1.72,4.32)],18);nr=np.interp(np.linspace(0,1,18),[0,.3,.7,1],[.44,.32,.245,.25])
for i in range(17):f.add(NK[i],NK[i+1],nr[i],nr[i+1],k=.10)
TL=spl([V(0,1.30,1.98),V(0,2.0,1.60),V(0,2.8,1.15),V(0,3.7,.95),V(0,4.6,1.15)],22);tr_=np.linspace(.34,.03,22)
for i in range(21):f.add(TL[i],TL[i+1],tr_[i],tr_[i+1],k=.08)
JF=[V(.42,-.72,2.30),V(.70,-.52,1.45),V(.66,-.82,.62),V(.68,-.88,.16)];JH=[V(.40,.95,2.05),V(.76,.62,1.30),V(.68,1.28,.72),V(.70,1.02,.16)]
for J,R_ in((JF,[.36,.25,.175,.16]),(JH,[.46,.32,.175,.16])):
    for i in range(3):f.add(J[i],J[i+1],R_[i],R_[i+1],k=.10)
for fy in(-.88,1.02):
    f.add((.69,fy,.12),(.69,fy-.18,.09),.17,.15,k=.08)
    for t in(-1,0,1):f.add((.69+t*.09,fy-.20,.10),(.69+t*.16,fy-.42,.075),.075,.060,k=.04)
P,T=f.skin((-1.35,-2.1,-.02),(1.35,4.9,4.8),.045);P,T=thin(P,T,.30);x,y,z=np.abs(P[:,0]),P[:,1],P[:,2]
at={'body':V(0,0,2.18),'hip':V(0,.16,2.22),'chest':V(0,-.16,2.12),'n1':NK[2],'n2':NK[8],'n3':NK[13],'head':V(0,-1.50,4.14),'t1':TL[0],'t2':TL[5],'t3':TL[10],'t4':TL[15],'t5':TL[19]};feet=[]
for a,q in(('l',1),('r',-1)):
    for k,J in(('f',JF),('h',JH)):
        for c,p in zip('abc',J):at[k+a+c]=p*V(q,1,1)
    feet+=[['f'+a,V(.68*q,-.88,0)],['h'+a,V(.70*q,1.02,0)]]
# weights: trunk by place, neck and tail along their ways, legs by the nearest bone
w=np.zeros((len(P),len(BONES)));ix=BONES.index;neck=(z>2.62)&(y<-.70)&(z-2.62>-(y+.70)*-.9);nk_=ss(-.25,.35,(z-2.75)-(y+1.05)*.9)*(y<-.3);tl=ss(1.15,1.6,y);leg=ss(.34,.52,x)*(1-ss(1.75,2.25,z))*(y<1.9);leg=np.maximum(leg,(z<1.15)*(y<1.9)*(x>.25)*1.)
tb=np.stack([ss(-.2,-.7,y),1-ss(-.2,-.7,y)-ss(.2,.7,y),ss(.2,.7,y)],1)
def along(W_,names,places):
    d=cKDTree(W_).query(P)[1]/(len(W_)-1);p=[cKDTree(W_).query(q)[1]/(len(W_)-1) for q in places];o=np.zeros((len(P),len(names)));g=np.interp(d,p,range(len(names)));i=np.floor(g).astype(int).clip(0,len(names)-1);j=np.minimum(i+1,len(names)-1);u=ss(.1,.9,g-i);np.add.at(o,(np.arange(len(P)),i),1-u);np.add.at(o,(np.arange(len(P)),j),u);return o
for k,n in enumerate(('chest','body','hip')):w[:,ix(n)]=tb[:,k]*(1-nk_)*(1-tl)*(1-leg)
for k,n in enumerate(('n1','n2','n3','head')):w[:,ix(n)]+=along(spl(NK,80),4*[0],[NK[2],NK[8],NK[13],NK[17]])[:,k]*nk_
for k in range(5):w[:,ix('t%d'%(k+1))]+=along(spl(TL,80),5*[0],[TL[0],TL[5],TL[10],TL[15],TL[19]])[:,k]*tl*(1-leg)
for sd,q in(('l',1),('r',-1)):
    for k,J,m in(('f',JF,y<.05),('h',JH,y>=.05)):
        S=np.array([[J[0],J[1]],[J[1],J[2]],[J[2],J[3]*V(1,1,.4)]]);PP=np.column_stack([x,y,z]);D=[]
        for a,b_ in S:d=b_-a;t=np.clip(((PP-a)@d)/(d@d),0,1);D.append(np.linalg.norm(PP-a-t[:,None]*d,axis=1))
        D=np.array(D).T;g=1/(D+.03)**5;g/=g.sum(1)[:,None];s_=(P[:,0]*q>0)*m*leg
        for c,n in enumerate('abc'):w[:,ix(k+sd+n)]+=g[:,c]*s_
w/=w.sum(1)[:,None]+1e-9
sd_=r.uniform((0,-2,0),(1.4,4.8,4.7),(1500,3));Kt=cKDTree(sd_);heat=lambda R:np.clip(-.05+.75*noise(R,.95,8)+1.1*np.exp(-((R[:,1]+1.05)/.45)**2-((R[:,2]-2.75)/.9)**2),.0,1)
parts=[dict(R=P,P=P,T=T,w=w)]
# head with a jaw
hat=V(0,-1.74,4.36);Rm=heads.rotm(0,.02);S_=2.0;OP=.18;scol=lambda q,n:mixc(np.tile(OB*1.1,(len(q),1)),AS*1.1,np.random.default_rng(4).random(len(q)))
with Cap(heads,drake) as cp:_,pl=drake.drake_head(hat,Rm,S_,lambda q,n:np.tile(OB*.8,(len(q),1)),OB,srgb('#ff8a1a'),scol,'x',(srgb('#4a3a34'),AS),open_=OP,power=6.,ssize=.026,glowmouth=srgb('#ff4a0a'))
exec(open('drag_game.py').read().split("def headparts")[1].join(["def headparts",""]).split("up_,lo_=")[0]);up_,lo_=headparts(cp,(.085,.12));sol.caught(cp,'head',skip=('dskin','ball','rim','iris','pup','brow','dn'),jaw='jaw');at['jaw']=pl(V(0,.04,-.05))[0]
for q in(-1,1):c=V(.128*q,-.190,.055);nn=V(.92*q,-.52,.14);nn/=np.linalg.norm(nn);sol_eye(sol,pl(c)[0],Rm@nn,Rm@V(0,-1,0),.062*S_,srgb('#ff8a14'),'head',tilt=.50,off=.62,slit=True,lid=-.16,power=1.3)
parts+=[up_,lo_]
# wings: a hide with veins of fire, painted like the skin
hide=[];bn_=OB*1.2
for q in(-1,1):
    s='l' if q>0 else 'r';sh=V(q*.42,-.34,2.66);el=V(q*1.75,-.42,2.98);wr=V(q*3.10,-.92,3.05);tips=[V(q*6.0,-.75,3.10),V(q*5.4,1.05,2.95),V(q*4.2,2.35,2.85),V(q*2.75,2.85,2.75)];end=V(q*.30,1.35,2.45);at.update({'w%s1'%s:sh,'w%s2'%s:el,'w%s3'%s:wr});B1,B2,B3=[W1(1,'w%s%d'%(s,k))[0] for k in(1,2,3)]
    aw=lambda u:(B1*(1-u)+B2*u);up=V(0,0,.16);F_=[spl([wr,wr*.55+t_*.45+up*1.3,wr*.2+t_*.8+up*1.,t_],9) for t_ in tips]+[spl([el,el*.6+end*.4+up*.6,el*.25+end*.75+up*.3,end],9)]
    FW=[np.tile(B3,(9,1))]*4+[np.array([B2*(1-u)+B1*u for u in ss(0,.9,np.linspace(0,1,9))])]
    aW=spl([sh,sh*.5+el*.5+V(0,0,.10),el,wr],12);sol.tube(aW,np.interp(np.linspace(0,1,12),[0,.35,.45,1],[.22,.14,.155,.10]),bn_,np.array([B1,B1,B1,B1,B1*.75+B2*.25,B1*.4+B2*.6,B2,B2,B2,B2,B2*.7+B3*.3,B2*.4+B3*.6]),k=8,rough=.45)
    for g in F_[:4]:sol.tube(g,np.linspace(.080,.014,9),bn_,'w%s3'%s,k=6,rough=.45)
    sol.tube(spl([wr,wr+V(q*.05,-.30,.10),wr+V(q*.20,-.62,.02)],6),np.linspace(.085,.006,6),grad(np.linspace(0,1,6),(0,OB),(1,srgb('#c8b494'))),'w%s3'%s,k=6,rough=.3)
    for k in range(4):
        a_,b_=F_[k],F_[k+1];wa,wb=FW[k],FW[k+1];n,m=8,10;u=np.linspace(0,1,m);G=np.zeros((m,n,3));Gw=np.zeros((m,n,len(BONES)));RR=np.zeros((m,n,3))
        for j,t in enumerate(np.linspace(0,1,n)):
            sag=1-.24*np.sin(pi*t);i_=np.linspace(0,1,9);A_=np.stack([np.interp(u*sag,i_,a_[:,c]) for c in range(3)],1);C_=np.stack([np.interp(u*sag,i_,b_[:,c]) for c in range(3)],1);G[:,j]=A_*(1-t)+C_*t-up*np.sin(pi*t)*.9*u[:,None];Gw[:,j]=np.stack([np.interp(u*sag,i_,wa[:,c]*(1-t)+wb[:,c]*t) for c in range(len(BONES))],1);RR[:,j]=np.column_stack([u,np.full(m,t),np.full(m,k)])
        I=np.arange(m*n).reshape(m,n);Fq=tri(np.stack([I[:-1,:-1],I[:-1,1:],I[1:,1:],I[1:,:-1]],-1).reshape(-1,4));hide.append((G.reshape(-1,3),RR.reshape(-1,3),Gw.reshape(-1,len(BONES)),Fq))
o=0;HP,HR,HW,HT=[],[],[],[]
for side in(1,-1):
    for p,rr,ww,t in hide:
        n=normals(p,t);fl=n[:,2].mean()*side>0;HP.append(p+V(0,0,.010*side));HR.append(rr);HW.append(ww);HT.append((t if fl else t[:,::-1])+o);o+=len(p)
parts.append(dict(R=np.concatenate(HR),P=np.concatenate(HP),T=np.concatenate(HT),w=np.concatenate(HW),dens=.42))
sk=Skin(parts,size=3072);ao=lambda q:np.clip(.85+.35*q['n'][:,2],.5,1.2)
def plates(part,sz,seed,wide_,heat_):
    """stone that has cooled in plates: every point of the picture knows its plate, the seam between two still burns"""
    q=sk.pick(part,14000,None,seed);z=sz(q['r']);K_=cKDTree(q['p']);dead=np.zeros(len(z),bool);keep=[]
    for i in range(len(z)):
        if not dead[i]:keep.append(i);dead[K_.query_ball_point(q['p'][i],z[i]*.86)]=True
    C_=q['p'][keep];Z_=z[keep];rr=np.random.default_rng(seed);tn=rr.random(len(keep));tl=rr.normal(size=(len(keep),3))*.35;KK=cKDTree(C_)
    def both(R,n,p,m):
        w_=p+.018*np.stack([noise(p,7,1),noise(p,7,4),noise(p,7,7)],1);d,i=KK.query(w_,k=2);j=i[:,0];dc=C_[i[:,1]]-C_[j];e=((w_-(C_[i[:,1]]+C_[j])*.5)*dc).sum(1)/(np.linalg.norm(dc,axis=1)+1e-9);e=-e/Z_[j] # how far from the seam, in sizes of the plate
        v=(w_-C_[j])/Z_[j][:,None];nn=m+tl[j]*.6+v*.9;nn/=np.linalg.norm(nn,axis=1)[:,None];li=np.clip(.45+.62*nn@(V(.15,-.35,.92)),.12,1.2);h=heat_(R);wd=wide_*(.60+.75*h);cr=1-ss(wd*.45,wd,e);rim=np.exp(-((e-wd*1.4)/.05)**2);c=mixc(OB,AS*1.25,tn[j]) if False else OB*(1-tn[j][:,None])+AS*1.25*tn[j][:,None];c=c*(li*(1+.25*noise(p,9,3)))[:,None]*(.45+.55*ss(wd,wd+.16,e))[:,None]*1.25+(rim*.28*li)[:,None]*AS+np.exp(-(e/(wd*2.6))**2)[:,None]*EM*(.10*h)[:,None];hot=(cr*(.25+.75*h))[:,None];core=(1-ss(0,wd*.5,e))[:,None]*(h**2)[:,None]
        return np.clip(c*(1-cr[:,None])+(EM*np.clip(.02+1.1*h[:,None],0,1)+HO*.30*core)*cr[:,None],0,1),cr*np.clip(h*1.25,0,1)
    sk.base(lambda *a:both(*a)[0],part,lambda *a:both(*a)[1])
sz=lambda R:np.interp(R[:,2],[0,.7,1.8,2.6,3.4,4.4],[.10,.115,.175,.19,.135,.11])*(1-.45*ss(1.5,4.4,R[:,1]));fl_=lambda R,n:np.tile(V(0,1,0),(len(R),1))
plates(0,sz,3,.085,heat);hh_=lambda R:np.clip(.05+.7*noise(R*3,1.,3)+.35*(R[:,2]<-.05),.0,1);plates(1,lambda q:.075+.055*ss(-.45,.1,q[:,1]),4,.10,hh_);plates(2,lambda q:.075+.035*ss(-.45,.1,q[:,1]),5,.10,hh_)
def veins(R):u,v,k=R.T;g=np.column_stack([u*2.2,v*1.6,k*3.]);a=np.abs(((v*3+.45*noise(g,1.3,4))%1)-.5)*2;return np.clip((1-ss(.0,.10,a))*ss(.05,.45,u)*.75+(1-ss(.0,.07,np.abs(noise(g,2.6,9))))*ss(.35,.8,u)*.45+ss(.95,1.,u),0,1)
def hidec(R,n,p,m):e=veins(R)[:,None];c=mixc(np.tile(srgb('#1c0c10'),(len(R),1)),srgb('#6a1408'),ss(.1,1.,R[:,0])*(.65+.5*noise(np.column_stack([R[:,0]*2,R[:,1]*2,R[:,2]*5]),1.2,2)));return c*(1-e)+EM*e
sk.base(hidec,3,lambda R,n,p,m:veins(R)*.85+.10*ss(.2,1,R[:,0]));sk.save(OUT+'lava.png',out=2048,alpha=True)
# spines, horns, claws; some thick plates stand out of the back
def horn(W_,r0,hot,bone,k=6):W_=np.asarray(W_);n=len(W_);v=np.linspace(0,1,n);sol.tube(W_,r0*(1-v)**.8+.004,grad(v,(0,OB*.9),(.45,srgb('#4a3a34')*.7),(.75,srgb('#8a7058')*.6),(1,mixc(srgb('#a89474')[None]*.7,EM[None],[hot])[0])),bone,k=k,rough=.3,glow=ss(.55,1.,v)*hot)
way=np.vstack([NK[::-1]+V(0,.24,.10),[V(0,-.35,2.86),V(0,.0,2.83),V(0,.4,2.76),V(0,.8,2.62),V(0,1.15,2.42)],TL+np.outer(tr_,V(0,.35,.9))]);way=spl(way[[0,3,6,9,12,15,17,18,20,22,24,27,31,35,39,43]],64);wd=np.gradient(way,axis=0)
for i in range(1,63,2):
    if 25<i<35:continue # the seat of the rider
    l=np.interp(i,[0,12,28,45,63],[.30,.42,.50,.34,.12]);dn=wd[i]/np.linalg.norm(wd[i]);up=np.cross(V(1,0,0),dn);up=up if up[2]>-.2 else -up
    for q in((-1,1) if i<44 else (0,)):W_=np.array([way[i]+V(q*.09,0,-.06),way[i]+V(q*.13,0,0)+up*l*.55+dn*l*.12,way[i]+V(q*.15,0,0)+up*l*.95+dn*l*.55]);horn(spl(W_,5),.075*(l/.4)**.6,.8,near_w(sk,W_[:1],0),5)
for q in(-1,1):
    s='l' if q>0 else 'r'
    for y_,z_,x_,l in((-.60,2.50,.56,.62),(-.34,2.40,.60,.50),(-.90,2.38,.50,.46)):horn(spl([V(x_*q,y_,z_),V((x_+.20)*q,y_+.10,z_+.22),V((x_+.26)*q,y_+.46,z_+.26+l*.35)],8),.115,.5,'chest')
    for k,J in(('f',JF),('h',JH)):e=J[1]*V(q,1,1);horn(spl([e,e+V(.08*q,.20 if k=='f' else -.2,.05),e+V(.12*q,.50 if k=='f' else -.42,.16)],6),.10,.5,k+s+'b')
    for k,fy in(('f',-.88),('h',1.02)):
        for t in(-1,0,1):e=V((.69+t*.16)*q,fy-.42,.085);horn(spl([e+V(0,.05,.02),e+V(t*.02*q,-.12,.04),e+V(t*.04*q,-.27,-.07)],5),.058,.0,k+s+'c')
    horn(pl(spl([V(.13*q,.04,.15),V(.25*q,.22,.34),V(.33*q,.52,.40),V(.30*q,.82,.62),V(.20*q,.92,.92)],14)),.125,.8,'head',8);horn(pl(spl([V(.20*q,.08,.05),V(.34*q,.22,.10),V(.44*q,.48,.10),V(.46*q,.70,.24)],9)),.080,.7,'head')
    for a,b_,l in((-.02,-.10,.30),(-.14,-.12,.22)):horn(pl(spl([V(.17*q,a,b_),V(.30*q,a+.12,b_-.04),V(.38*q,a+.12+l,b_-.02)],6)),.055,.6,'head',5)
    for k in range(4):horn(pl(spl([V(.10*q*(1-.1*k),-.24-.11*k,.12-.012*k),V(.115*q,-.22-.11*k,.19-.012*k),V(.115*q,-.16-.11*k,.23-.014*k)],5)),.030,.4,'head',5)
horn(pl(spl([V(0,-.70,.07),V(0,-.70,.20),V(0,-.62,.32)],6)),.062,.9,'head')
for k in range(5):horn(pl(drake.turn_jaw(spl([V(.05*(k-2),-.66+.05*abs(k-2),-.18),V(.06*(k-2),-.66+.05*abs(k-2),-.28),V(.06*(k-2),-.58,-.36)],5),OP)),.030,.4,'jaw',5)
q=sk.pick(0,70,lambda R:(R[:,2]>2.0)*(R[:,1]>-1.)*(R[:,1]<1.2)*(np.abs(R[:,0])>.18)*(np.abs(R[:,0])<.62),5);d=sk.flowof(q,fl_);ww=sk.w_at(q)
for k in range(70):
    s=.17*r.uniform(.8,1.2);nn=q['n'][k];x_=np.cross(d[k],nn);a=np.linspace(0,tau,7)[:-1]+r.random();rim=q['p'][k]+(np.sin(a)[:,None]*x_*.62+np.cos(a)[:,None]*d[k]*.80)*s-nn*.03;top=q['p'][k]+(np.sin(a)[:,None]*x_*.36+np.cos(a)[:,None]*d[k]*.48)*s+nn*s*.34+d[k]*s*.2;Z=np.vstack([rim,top,[top.mean(0)+nn*s*.10+d[k]*s*.12]]);F=[g for i in range(6) for g in([i,(i+1)%6,6+(i+1)%6],[i,6+(i+1)%6,6+i],[6+i,6+(i+1)%6,12])];c=AS*r.uniform(.5,.9);sol.add(Z,F,np.vstack([np.tile(OB*.5,(6,1)),np.tile(c,(6,1)),[c*1.4]]),ww[[k]],rough=.55,flat=True)
# tongues of fire along the back of the neck, the elbows and the end of the tail
G=[];bw=[];L=[]
for k in range(110):
    if k<60:i=int(r.uniform(0,22));p=way[i];d_=V(r.normal()*.12,.75,.55)
    else:i=int(r.uniform(52,63));p=way[i];d_=V(r.normal()*.25,.8,.45)
    l=r.uniform(.35,.8);p=p+V(r.normal()*.07,0,-.05);G.append(spl([p,p+d_*.35*l+V(0,0,.12)*l,p+d_*.85*l+V(0,0,.18)*l,p+d_*1.35*l+V(0,.1,.22+r.uniform(-.1,.15))*l],7));bw.append(near_w(sk,p[None],0)[0])
t=np.linspace(0,1,7);X=np.array(G);L.append(strips(X,np.tile(V(1,0,.3),(len(X),1)),r.uniform(.12,.22,len(X)),(4,8),grad(t,(0,srgb('#4a0a02')),(.4,EM*.8),(1,srgb('#ff8a1c')))[None],np.array(bw),wave=1.9,glow=(.15+.55*ss(.2,1.,t))[None],twist=1.3))
write('lava',.55,sk,L,sol,at,{'feet':[feet[2],feet[0],feet[3],feet[1]],'saddle':V(0,.22,2.80),'tip':[0,-.05,-1.0],'wings':'bat'})
