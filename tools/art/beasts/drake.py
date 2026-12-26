from heads import *
def drake_face(heavy=0.):
    f=Flesh(.055);f.add((0,.10,.05),(0,-.06,.06),.215,.185,(1.08,1,.92)).add((0,-.10,.045),(0,-.52,.010),.150,.112,(1.05,1,.80)).add((0,-.52,.012),(0,-.74,-.005),.112,.100,(1.12,1,.85)).add((.062,-.745,.030),(.066,-.70,.045),.058,.050,k=.03).add((.155,.02,.120),(.120,-.30,.105),.062,.042,k=.04).add((.185,.06,-.05),(.150,-.12,-.055),.105,.075).add((.095,-.30,-.050),(.082,-.70,-.055),.040,.050,k=.03).add((0,-.24,.100),(0,-.58,.075),.030,.022,k=.03).add((.072,-.795,.038),(.095,-.790,.030),.018,.014,cut=True,k=.014).add((.138,-.185,.058),(.165,-.20,.052),.040,.040,cut=True,k=.022);return f
def drake_jaw():
    f=Flesh(.05);f.add((.125,.02,-.085),(.070,-.36,-.135),.066,.045,k=.05).add((0,-.10,-.125),(0,-.68,-.155),.088,.066,(1.10,1,.55)).add((.050,-.36,-.128),(.052,-.66,-.125),.030,.032,k=.03).add((0,-.69,-.165),(0,-.73,-.195),.040,.020);return f
def turn_jaw(P,a):P=np.asarray(P,float).copy();c=V(0,.04,-.05);q=P-c;P[:,1]=c[1]+q[:,1]*cos(a)-q[:,2]*sin(a);P[:,2]=c[2]+q[:,1]*sin(a)+q[:,2]*cos(a);return P
def drake_head(at,Rm,s,paint,belly,iris,scol,mt,horn,open_=.36,power=3.,seed=2,ssize=.020,mouth='#5a0f14',glowmouth=None):
    f=drake_face();g=drake_jaw();up=solid(f,(-.36,-.90,-.20),(.36,.38,.34),.011,at,Rm,s);p,t=g.skin((-.26,-.82,-.27),(.26,.14,.02),.011);jp=turn_jaw(p,open_);lo=dict(R=p,P=place(jp,at,Rm,s),T=t,K=np.zeros(len(t),int),mats=['j']);bm=mat('dskin',attr='col',rough=.42,coat=.3,bump=(34/s,.35,.012*s))
    for h in(up,lo):mesh('dskin',h['P'],h['T'],bm,col=paint(h['R'],None)*.75)
    dead=lambda r:(np.minimum(*[np.linalg.norm(r-V(.150*q,-.19,.055),axis=1) for q in(-1,1)])>.052)*(np.linalg.norm((np.abs(r)*V(1,0,0)+r*V(0,1,1))-V(.085,-.795,.034),axis=1)>.030)
    scales(up,9000,lambda r:s*ssize*(1+.9*ss(-.45,.1,r[:,1])),lambda r,n:np.column_stack([np.sign(r[:,0])*.25,np.ones(len(r)),0*r[:,0]+.10]),scol,mt,weight=lambda r:dead(r)*(r[:,2]>-.10),seed=seed,gap=.62,lift=.16)
    scales(lo,3500,lambda r:s*ssize*(1+.6*ss(-.45,.1,r[:,1])),lambda r,n:np.column_stack([0*r[:,0],np.ones(len(r)),0*r[:,0]]),scol,mt,weight=lambda r:(np.abs(r[:,0])>.055)*(r[:,2]<-.115)+0.,seed=seed+1,gap=.62,lift=.16)
    dk=mat('lid',(.006,.005,.008),rough=.5);bone=mat('tooth',srgb('#efe4c8'),rough=.22,coat=.4)
    # inside of the mouth
    pal=np.array([[x*.085*w,y,-.062+.0*x+.018*(1-x*x)] for y,w in((-.02,1.3),(-.30,1.1),(-.55,1.),(-.74,.7)) for x in np.linspace(-1,1,7)]);fl_=pal.copy();fl_[:,2]=-.118-.018*(1-np.tile(np.linspace(-1,1,7),4)**2);ix=np.arange(28).reshape(4,7);F=np.stack([ix[:-1,:-1],ix[:-1,1:],ix[1:,1:],ix[1:,:-1]],-1).reshape(-1,4);mm=mat('mouth',srgb(mouth),rough=.25,coat=.6,**(dict(emit=glowmouth,power=6.) if glowmouth is not None else {}));mesh('pal',place(pal,at,Rm,s),F,mm);mesh('flo',place(turn_jaw(fl_,open_),at,Rm,s),F,mm)
    tubes('tongue',place(turn_jaw(spl([V(0,-.05,-.12),V(0,-.30,-.095),V(0,-.55,-.105),V(0,-.74,-.075),V(.01,-.84,-.045)],24),open_*.9),at,Rm,s),np.interp(np.linspace(0,1,24),[0,.6,1],[.045,.036,.006])*s,mat('tongue',srgb('#a8303a'),rough=.25,coat=.6),10)
    def tooth(o,d,l,w,jaw):W=bez(o,o+d*l*.6,o+d*l+V(0,.25,0)*l,n=9);W=turn_jaw(W,open_) if jaw else W;tubes('tooth',place(W,at,Rm,s),np.linspace(w,.0008,9)*s,bone,8)
    for q in(-1,1):
        for y,x,l in((-.745,.055,.10),(-.68,.095,.135),(-.60,.105,.06),(-.52,.108,.075),(-.44,.110,.060),(-.36,.112,.055),(-.28,.116,.045)):tooth(V(x*q,y,-.070),V(.10*q,0,-1),l,.013+.05*l,False)
        for y,x,l in((-.70,.040,.085),(-.635,.075,.115),(-.54,.078,.055),(-.46,.080,.055),(-.38,.084,.045)):tooth(V(x*q,y,-.125),V(.08*q,0,1),l,.012+.05*l,True)
        c=V(.128*q,-.190,.055);nn=V(.92*q,-.52,.14);nn/=np.linalg.norm(nn);a=np.cross(V(0,0,1),nn);a/=np.linalg.norm(a);u=np.cross(nn,a);U,W=np.meshgrid(np.linspace(0,pi,14),np.linspace(0,tau,21));S=np.stack([np.sin(U)*np.cos(W),np.sin(U)*np.sin(W),np.cos(U)],-1).reshape(-1,3);ix=np.arange(21*14).reshape(21,14);Fq=np.stack([ix[:-1,:-1],ix[:-1,1:],ix[1:,1:],ix[1:,:-1]],-1).reshape(-1,4);mesh('ball',place(S*.046+c,at,Rm,s),Fq,mat('ball',(.01,.01,.01),rough=.03,coat=1.));t=np.linspace(0,tau,33)[:-1]
        for nm,rr,o,m,sx in(('rim',.040,.030,glowmat('r',np.asarray(iris)*.22,power),1),('iris',.034,.0345,glowmat('i',iris,power),1),('pup',.030,.0375,mat('p',(.001,.001,.001),rough=.05),.22)):
            Z=np.vstack([c+nn*.0485,c+nn*o*1.0+(np.cos(t)[:,None]*a*sx+np.sin(t)[:,None]*u)*rr]);mesh(nm,place(Z,at,Rm,s),np.array([[0,k+1,(k+1)%32+1] for k in range(32)]),m)
        x=np.linspace(-1,1,13);fr=1 if a[1]<0 else -1;br=np.array([c+nn*(.050-.012*v*v)+a*v*.066+u*(.026-.010*v*v-v*fr*.018) for v in x]);tubes('brow',place(br,at,Rm,s),np.interp(x,[-1,0,1],[.012,.024,.012])*s,mat('brow',np.asarray(horn[0])*.6,rough=.4),8);dn=np.array([c+nn*(.046-.012*v*v)+a*v*.055+u*(-.030+.014*v*v-v*fr*.010) for v in x]);tubes('dn',place(dn,at,Rm,s),np.interp(x,[-1,0,1],[.005,.010,.005])*s,dk,6)
    return f,lambda q:place(np.atleast_2d(q),at,Rm,s)
def tube_body(W,R_,k=48,flat=1.,up=(0,0,1)):
    """a long body along a way: points with (angle round the back, place along, radius) kept as the rest space"""
    n=len(W);D=np.gradient(W,axis=0);D/=np.linalg.norm(D,axis=1)[:,None];U=np.zeros((n,3));u=V(*up)
    for i in range(n):u=u*.86+V(*up)*.14;u=u-D[i]*(u@D[i]);u/=np.linalg.norm(u);U[i]=u
    S=np.cross(D,U);A=np.linspace(0,tau,k,endpoint=False);P=W[:,None]+(np.sin(A)[None,:,None]*S[:,None]+np.cos(A)[None,:,None]*U[:,None]*flat)*R_[:,None,None];L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(W,axis=0),axis=1))];Rr=np.stack([np.broadcast_to(np.sin(A)[None],(n,k))*R_[:,None],np.broadcast_to(L[:,None],(n,k)),np.broadcast_to(np.cos(A)[None],(n,k))*R_[:,None]],-1);ix=np.arange(n*k).reshape(n,k);j=np.roll(ix,-1,1);T=np.concatenate([np.stack([ix[:-1],j[1:],j[:-1]],-1).reshape(-1,3),np.stack([ix[:-1],ix[1:],j[1:]],-1).reshape(-1,3)]);N=normals(P.reshape(-1,3),T)
    if (N*(P-W[:,None]).reshape(-1,3)).sum()<0:T=T[:,::-1]
    return dict(R=Rr.reshape(-1,3),P=P.reshape(-1,3),T=T,K=np.zeros(len(T),int),mats=['t']),D,U,S,L
