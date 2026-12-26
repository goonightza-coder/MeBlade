from dress import *
import motifs as X_
import swords as SW
HL=lambda b,y,p,r:(lambda P:np.asarray(P)@rot(y,p,r).T+b.head)
def trim(n,bg,motif=X_.scroll,rep=26,c='#f0d080',asp=8*.55,edge=True,lw=.0013,**k):
    t=Silk(2048,256).ground((0,bg),(1,bg));t.pen(lambda q:motif(q,rep),c,lw,1.,at=(0,.5),k=1/rep,asp=asp)
    if edge:t.box(0,.02,1,.08,c,1.);t.box(0,.90,1,.08,c,1.)
    return silkmat(n,t,**k)
def sword_(k,m,s=1.):
    o,T=SW.make(k,False);o.matrix_world=M.Matrix((np.asarray(m)@np.diag([s*1.2,s*1.2,s,1.])).tolist());return o
def guan(H,c='#d8e4f0',g='#58b8ff',h=.075,horn=False,at=(0,.035,.340)):
    """the little crown round the knot, with its pin"""
    s=Sw();col=srgb(c);n=9
    s.lathe([(-.014,.044),(-.010,.050),(0,.051),(.008,.047),(.012,.044)],1,col,k=48)
    for k in range(n):
        a=(k-(n-1)/2)*.36;hh=h*(1-.055*abs(k-4)**1.3);d=V(sin(a),-cos(a),0);t=np.linspace(0,1,16);w=.017*np.sin(pi*(.12+.88*(1-t)))**.7*(1-t**3);sd=V(cos(a),sin(a),0);ctr=np.outer(.047+.012*np.sin(t*pi)-.014*t,d)+np.outer(t*hh,V(0,0,1))
        for sg in(1,-1):
            X=ctr[:,None]+(np.linspace(-1,1,5)[None]*w[:,None])[...,None]*sd+d*(.004*sg*(1-np.linspace(-1,1,5)**2))[None,:,None];i=np.arange(80).reshape(16,5);s.add(X.reshape(-1,3),np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4),1,col)
    gc=srgb(g);s.gem((0,-.054,.030),.011,3,gc,gc*.5,(1,.6,1.5));s.tube([(-.13,0,.030),(.13,0,.030)],np.array([.0035,.0035]),1,col)
    for q in(-1,1):s.gem((q*.135,0,.030),.009,3,gc,gc*.25,(1.3,1,1))
    if horn:
        for q in(-1,1):s.tube(spl([V(q*.03,-.045,.01),V(q*.075,-.055,.045),V(q*.11,-.03,.11),V(q*.085,.0,.19)],30),np.linspace(.011,.001,30),1,col);s.tube(spl([V(q*.03,-.045,.0),V(q*.085,-.05,.01),V(q*.15,-.01,.05)],24),np.linspace(.008,.001,24),1,col)
    o=s.data('guan',smat());R=np.column_stack([H([[1,0,0]])[0]-H([[0,0,0]])[0],H([[0,1,0]])[0]-H([[0,0,0]])[0],H([[0,0,1]])[0]-H([[0,0,0]])[0]]);m=np.eye(4);m[:3,:3]=R@np.array(M.Euler((-.25,0,0)).to_matrix());m[:3,3]=H([at])[0];return place(o,m)
def ribs(c,b,name,th,z,w=.05,L=.8,off=.040,d=V(0,-.25,-1),n=8,m=60):
    X,_=onbody(b,[(th-w*3.2,z,0),(th,z,0),(th+w*3.2,z,0)],n,off);d=nrm(d);drape(c,name,X,d,L,1.15,m=m,off=.006,pins=1,bend=6e-7)
def d_sword():
    studio();b=Body('m',wr=(-.47,-.20,.99),wl=(.13,-.36,1.20),pr=(-1,.5,-.2),pl=(1,-.05,-.55),fr=(-.10,.05),fl=(.12,-.10));c=Cloth(b)
    skirt(c,'in',1.06,1.02,3.4,n=280,m=72,off=.012,flare=.20,off0=.012,pleats=34,seed=1)
    skirt(c,'out',1.075,1.02,4.4,n=340,m=74,open_=.38,off=.026,flare=.27,off0=.026,pleats=30,seed=2,train=.22)
    for q in(-1,1):sleeve(c,'s%d'%q,q,W=1.50,n=110,m=72,off=.012,drop=.09,ease=1.14)
    ribs(c,b,'r1',.20,1.07,.055,.86);ribs(c,b,'r2',.42,1.07,.050,.70)
    c.run(150,wind=(1.5,.7,.1),gust=.8);X=c.X
    asp=3.9/1.02;A=Silk(3072,2048).ground((0,'#f2f6fb'),(.50,'#e2ecf6'),(.78,'#9cc6e2'),(1,'#3f82b4'));r=np.random.default_rng(3)
    for y,k,n in((.90,.040,13),(.78,.028,15),(.68,.020,13)):
        for j in range(n):x=(j+.5+.2*r.uniform(-1,1))/n;A.pen(X_.cloud,'#ffffff',.0012,.0,at=(x,y),k=k,asp=asp);A.pen(X_.cloud,'#e8c878',.0007,1.,at=(x+.002,y+.004),k=k,asp=asp)
    for x,y,k,a in((.08,.50,.042,.5),(.92,.48,.042,-2.5),(.30,.52,.036,-.6),(.62,.46,.036,.3)):A.pen(X_.crane,'#ffffff',.0011,0.,at=(x,y),k=k,asp=asp,ang=a);A.pen(X_.crane,'#d8b868',.0006,1.,at=(x+.001,y+.003),k=k,asp=asp,ang=a)
    A.side(.011,'#245f8f');A.box(.0105,0,.0014,1,'#e8c878',1.);A.box(1-.0119,0,.0014,1,'#e8c878',1.);A.box(0,.962,1,.038,'#245f8f');A.box(0,.958,1,.005,'#e8c878',1.);A.pen(lambda q:X_.scroll(q,60),'#e8c878',.0006,1.,at=(0,.981),k=1/60.,asp=asp)
    B=Silk().ground((0,'#ffffff'),(.6,'#e8f0f8'),(1,'#b4d2e8'));B.box(0,.97,1,.006,'#e8c878',1.)
    S=Silk().ground((0,'#f2f6fb'),(.55,'#e4eef8'),(.82,'#8fc0e0'),(1,'#3a7eb0'))
    for k in range(8):S.pen(X_.cloud,'#ffffff',.0024,0.,at=((k+.5)/8,.76+.07*(k%2)),k=.075,asp=2.2);S.pen(X_.cloud,'#e8c878',.0014,1.,at=((k+.5)/8+.003,.768+.07*(k%2)),k=.075,asp=2.2)
    S.box(0,.93,1,.07,'#245f8f');S.box(0,.925,1,.007,'#e8c878',1.);S.pen(lambda q:X_.scroll(q,24),'#e8c878',.0016,1.,at=(0,.965),k=1/24.,asp=2.2)
    sheet('out',X['out'],silkmat('out',A,lining='#8fb8d8'),thick=.003);sheet('in',X['in'],silkmat('in',B),closed=True);ms=silkmat('sl',S,lining='#9cc4e0')
    for q in(-1,1):sheet('sl',X['s%d'%q],ms,closed=True,thick=.0025)
    R=Silk(256,2048).ground((0,'#245f8f'),(1,'#17466e'));R.side(.06,'#e8c878',1.)
    for k in range(9):R.pen(X_.cloud,'#e8c878',.012,1.,at=(.5,.08+k*.105),k=.26,asp=.055/.86)
    mr=silkmat('rib',R);[sheet('rb',X[k],mr,thick=.002) for k in('r1','r2')]
    skinneck(b,'shin',(-14,4,3));w0=plain('w0','#ffffff');p1=plain('p1','#7fb6dc');bodice(b,w0,.004,vz=1.415,z0=1.05);bodice(b,p1,.009,vz=1.385,z0=1.05);bodice(b,plain('ma','#e6eef7'),.016,vz=1.35,z0=1.04);mt=trim('trim','#245f8f')
    for s_,o,st in((-1,0,.5),(1,.005,1.)):collar(b,s_,w0,.036,.010+o,vz=1.42,stop=st);collar(b,s_,p1,.038,.016+o,vz=1.39,stop=st);collar(b,s_,mt,.050,.024+o,vz=1.350,stop=st)
    belt(b,1.085,.095,trim('belt','#17466e',rep=18,asp=8*.4),.040);belt(b,1.085,.030,plain('b2','#e8c878',metal=0),.046)
    s=Sw();s.gem((0,0,0),.030,3,srgb('#8fe0ff'),srgb('#50c0ff')*.022,(1.3,.35,1));s.lathe(np.array([(-.006,.036),(.0,.046),(.006,.036)])*V(1,1),1,GOLD,k=40,axis='y');place(s.data('buckle',smat()),frame(b.skin(np.array(0.),np.array(1.085),.056),(0,0,1)))
    pendant(b.skin(np.array(-.62),np.array(.93),.10),'#7fe8b8','#245f8f',1.15,(.09,0,0))
    h0,g0=grab(b,-1,(-.55,-.35,-1),(-.3,-.8,-.2));hands('shin',{'r':h0,'l':handat(b,1,(-.75,-.45,.30),(0,-.35,1))},mat('sk',lin(WHO['shin'][2])*.95,rough=.5,sss=.2))
    ax=nrm(V(-.55,-.35,-1));sword_('star',frame(g0-ax*(-.115),ax,(1,.0,-.3)),1.02)
    Y=(-14,4,3);head('shin',b.head,rot(*Y)@RN,cut=b.cut);H=HL(b,*Y);lm=lockmat(lin(WHO['shin'][3]),lin(WHO['shin'][4]));forearm(b,'shin');longhair(H,lm,60,.98,V(.36,.12,0));knot(H,lm);guan(H)
    for q in(-1,1):shoe(b,q,plain('sh','#e6eef7'))
    lightset()
def featherset(L,mt,name='fe'):return feathers(name,L,mt)
def d_demon():
    studio();b=Body('m',wr=(-.40,-.34,1.22),wl=(.46,-.12,.98),pr=(-1,-.1,-.7),pl=(1,.5,-.2),fr=(-.11,-.06),fl=(.13,.04));c=Cloth(b);bk='#120d14';cr='#7c0c1c';g='#e0a440'
    skirt(c,'in',1.06,1.03,3.4,n=280,m=72,off=.012,flare=.20,off0=.012,pleats=30,seed=1)
    skirt(c,'out',1.075,1.12,5.0,n=360,m=80,open_=.62,off=.026,flare=.30,off0=.026,pleats=26,seed=4,train=.45)
    for q in(-1,1):sleeve(c,'s%d'%q,q,W=1.75,n=124,m=76,off=.012,drop=.10,ease=1.12)
    e=np.array([b.skin(np.array(a),np.array(1.47-.02*abs(cos(a))),.045)+V(np.sign(sin(a))*.07*abs(sin(a)),.0,0) for a in np.linspace(1.45,tau-1.45,46)]);dr=np.column_stack([np.sin(np.linspace(1.45,tau-1.45,46))*.30,np.full(46,.42),np.full(46,-1.)]);dr/=np.linalg.norm(dr,axis=1)[:,None];drape(c,'cape',e,dr,1.62,3.6,m=100,off=.040,pins=1)
    ribs(c,b,'r1',.0,1.06,.085,.92)
    c.run(150,wind=(-1.9,1.2,.2),gust=.9);X=c.X;asp=4.2/1.1
    A=Silk(3072,2048).ground((0,bk),(.55,'#1a0f18'),(.85,'#3c0a16'),(1,'#7c0c1c'));r=np.random.default_rng(3)
    for x in(.105,.895):A.pen(X_.dragon,g,.0012,1.,at=(x,.55),k=.090,asp=asp)
    for x in(.35,.65):A.pen(X_.dragon,g,.0011,1.,at=(x,.50),k=.080,asp=asp)
    for j in range(22):A.pen(X_.flame,g,.0011,1.,at=((j+.5)/22,.905),k=.030,asp=asp);A.pen(X_.flame,'#e03020',.0009,0.,at=((j+1.)/22,.93),k=.020,asp=asp)
    A.side(.012,cr);A.box(.0115,0,.0016,1,g,1.);A.box(1-.0131,0,.0016,1,g,1.);A.box(0,.968,1,.032,'#0c080c');A.box(0,.964,1,.005,g,1.);A.pen(lambda q:X_.key(q,110),g,.0006,1.,at=(0,.984),k=1/110.,asp=asp)
    B=Silk().ground((0,cr),(.6,'#5c0814'),(1,'#2c040a'));[B.pen(X_.flame,g,.0014,1.,at=((k+.5)/16,.90),k=.034,asp=3.3) for k in range(16)];B.box(0,.965,1,.008,g,1.)
    S=Silk().ground((0,bk),(.5,'#1a0f18'),(.85,'#4c0a16'),(1,'#8c1020'));[S.pen(X_.flame,g,.0022,1.,at=((k+.5)/11,.84),k=.052,asp=2.3) for k in range(11)];S.box(0,.93,1,.07,'#0c080c');S.box(0,.922,1,.010,g,1.);S.pen(lambda q:X_.key(q,40),g,.0014,1.,at=(0,.966),k=1/40.,asp=2.3)
    CP=Silk(2048,3072).ground((0,'#0c080c'),(.6,'#160a12'),(1,'#5c0814'));CP.side(.016,g,1.)
    for x in(.30,.70):CP.pen(X_.dragon,g,.0022,1.,at=(x,.56),k=.19,asp=1.1)
    [CP.pen(X_.flame,g,.0016,1.,at=((k+.5)/14,.94),k=.036,asp=1.1) for k in range(14)]
    sheet('out',X['out'],silkmat('out',A,lining='#8c1020',sheen=.25,rough=.62,spec=.22),thick=.003);sheet('in',X['in'],silkmat('in',B,sheen=.25,rough=.62,spec=.22),closed=True);ms=silkmat('sl',S,lining='#8c1020',sheen=.25,rough=.62,spec=.22);[sheet('sl',X['s%d'%q],ms,closed=True,thick=.0025) for q in(-1,1)];sheet('cape',X['cape'],silkmat('cp',CP,lining='#98142a',sheen=.25,rough=.62,spec=.22),thick=.004)
    R=Silk(256,2048).ground((0,bk),(1,cr));R.side(.05,g,1.);R.pen(X_.dragon,g,.011,1.,at=(.5,.42),k=.36,asp=.085/.92*1.1);R.box(0,.93,1,.02,g,1.);sheet('rb',X['r1'],silkmat('rib',R),thick=.003)
    skinneck(b,'kael',(10,3,-3));p0=plain('p0','#a01428',sheen=.25,rough=.62,spec=.22);bodice(b,p0,.004,vz=1.40,z0=1.05);bodice(b,plain('p1',bk,sheen=.25,rough=.62,spec=.22),.010,vz=1.36,z0=1.05);bodice(b,plain('ma',bk,sheen=.25,rough=.62,spec=.22),.018,vz=1.29,z0=1.04);mt=trim('trim','#7c0c1c',X_.key,46,g)
    for s_,o,st in((1,0,.5),(-1,.005,1.)):collar(b,s_,p0,.038,.012+o,vz=1.40,stop=st);collar(b,s_,trim('t2',bk,rep=30,c=g),.050,.020+o,vz=1.35,stop=st);collar(b,s_,mt,.062,.028+o,vz=1.285,stop=st)
    # the collar that stands up behind the head, like flames
    n,m_=90,16;th=np.linspace(1.05,tau-1.05,n);u=np.linspace(0,1,m_);h=.21*np.abs(np.sin((th-1.05)/(tau-2.1)*pi))**.45*(1+.10*np.abs(np.sin(th*6)));bs=b.skin(th,1.50-.035*np.abs(np.cos(th/2)),.040);out=np.column_stack([np.sin(th),-np.cos(th)*.7+.12,0*th]);Xc=np.stack([bs+out*(.10*z**1.4+.02*z)+V(0,0,1)*(h*z)[:,None] if False else bs+out*(.10*z**1.4+.02*z)+np.outer(h*z,V(0,0,1)) for z in u],1);CS=Silk(2048,512).ground((0,bk),(1,cr));CS.box(0,.0,1,.05,g,1.);CS.box(0,.94,1,.06,g,1.);[CS.pen(X_.flame,g,.0016,1.,at=((k+.5)/18,.55),k=.026,asp=6.) for k in range(18)];mc=silkmat('stand',CS,lining='#98142a',sheen=.25,rough=.62,spec=.22);sheet('stand',Xc[:, ::-1],mc,thick=.006)
    # mantle of black feathers
    L=[];fm=feathermat(0.,.35,.5)
    for q in(-1,1):
        for row in range(5):
            for k in range(15):
                a=(k-7)/7.*1.25;S_=b.L[q][0];p=S_+V(q*(.020+.030*row-.10),0,.075-.026*row+.0*k)+V(q*.045*cos(a),sin(a)*(.070+.014*row),-.02*(1-cos(a)));d=nrm(V(q*(.85+.0*row)*cos(a*.6),sin(a)*.9,-.30-.22*row));N_=nrm(V(q*.35,sin(a)*.4,1.));l=r.uniform(.13,.18)+.012*row;red=(row>=3)*.75;L.append(feather(p,d,N_,l,l*.30,.10,.05,c0=srgb('#0c0a10'),c1=srgb('#1c1822'),c2=mixc(srgb('#241c2c')[None],srgb('#9c1428'),[red])[0]))
    featherset(L,fm)
    belt(b,1.085,.110,trim('belt',bk,X_.key,34,g,asp=8*.4),.044);s=Sw();gc=srgb(g);s.gem((0,-.010,0),.028,3,srgb('#ff3030'),srgb('#ff1010')*.022,(1,.5,1.2));s.lathe(np.array([(-.010,.028),(.0,.046),(.008,.050),(.014,.044)]),1,gc,k=6,axis='y')
    for q in(-1,1):s.tube(spl([V(q*.04,0,.02),V(q*.085,-.005,.045),V(q*.12,0,.02),V(q*.095,.004,-.015)],24),np.linspace(.010,.003,24),1,gc);s.tube(spl([V(q*.04,0,-.02),V(q*.075,-.005,-.05),V(q*.05,0,-.085)],24),np.linspace(.009,.002,24),1,gc)
    place(s.data('buckle',smat()),frame(b.skin(np.array(0.),np.array(1.085),.064),(0,0,1)),1.1)
    hands('kael',{'r':handat(b,-1,(-.15,-1,.35),(-1,0,.1)),'l':handat(b,1,(.35,-.25,-1),(0,-1,0))},mat('gl',srgb('#1a141c'),rough=.35,coat=.4));forearm(b,'kael',mt=mat('gl2',srgb('#1a141c'),rough=.4))
    Y=(10,3,-3);c0,c1=srgb('#0a080c'),srgb('#3a2c38');head('kael',b.head,rot(*Y)@RN,cut=b.cut);H=HL(b,*Y);lm=lockmat(lin(WHO['kael'][3]),lin(WHO['kael'][4]));longhair(H,lm,66,1.15,V(-.52,.16,0),1.2);knot(H,lm);guan(H,g,'#ff3030',.095,True)
    for q in(-1,1):shoe(b,q,plain('sh',bk))
    p=b.L[-1][2]+V(-.03,-.10,.16);s=Sw();s.gem((0,0,0),.034,4,(0,0,0),srgb('#ffb040')*.10,(1,1,1));place(s.data('orb',smat()),frame(p,(0,0,1)));P_=[]
    fs=Sw()
    for k in range(11):a=k*tau/11;t=np.linspace(0,1,16);h_=.13+.07*((k*7)%5)/4;W=p+np.column_stack([np.cos(a+t*1.3)*(.050*(1-t)**.6+.004),np.sin(a+t*1.3)*(.050*(1-t)**.6+.004),-.035+t*h_]);e=mixc(np.tile(srgb('#ff9a20')*.115,(16,1)),srgb('#c80c04')*.09,t);fs.tube(W,np.interp(t,[0,.25,.6,1],[.004,.014,.009,.0004]),4,(0,0,0),e,k=9)
    fs.data('fire',smat());point(p,5,(1,.25,.12),.05);lightset((1,.92,.86),(.80,.55,.85),1.25,1.3)
def flower(k=1.,c0='#ffffff',c1='#f0a8c8',n=8,layers=3):
    s=Sw()
    for j in range(layers):
        for i in range(n):
            a=(i+.5*j)*tau/n;t=np.linspace(0,1,10);op=[1.15,.80,.42][j];R=np.array([.020,.018,.013])[j]*1.9;d=V(cos(a)*sin(op),sin(a)*sin(op),cos(op));sd=V(-sin(a),cos(a),0);w=R*.46*np.sin(pi*np.clip(t*.92+.08,0,1))**.7;ctr=np.outer(t*R,d)+np.outer(-.010*np.sin(t*pi),V(0,0,1));x=np.linspace(-1,1,5);X=ctr[:,None]+(w[:,None]*x[None])[...,None]*sd+np.outer(x**2,V(0,0,1))[None]*.004;ii=np.arange(50).reshape(10,5);s.add(X.reshape(-1,3),np.stack([ii[:-1,:-1],ii[:-1,1:],ii[1:,1:],ii[1:,:-1]],-1).reshape(-1,4),2,np.repeat(mixc(np.tile(srgb(c1),(10,1)),srgb(c0),t),5,0),srgb(c0)*.012)
    s.gem((0,0,.008),.0065,3,srgb('#ffd860'),srgb('#ffd060')*.022,(1,1,1));return s
def loops(H,mt,q,at,r=.055,w=.030,seed=0,n=3):
    """hair wound into a ring that stands up"""
    L=[];at=V(*at)
    for k in range(n):
        for z in range(5):
            t=np.linspace(0,1,9);a=-pi/2+t*tau*.98;rr=r*(1+.22*k);W=at+np.column_stack([q*(rr*.75*np.cos(a)*1.+rr*.25),(z-2)*.007+0*t,rr*1.05*np.sin(a)+rr*1.02]);L.append((H(W),w*.8,nrm(V(0,(z-2.01),0))))
    return locks(L,mt,seed)
def d_lotus():
    studio();b=Body('f',wr=(-.42,-.30,1.16),wl=(.30,-.34,1.30),pr=(-1,.2,-.6),pl=(1,.1,-.5),fr=(-.08,.0),fl=(.09,-.06));c=Cloth(b);zb=1.225
    skirt(c,'in',zb,1.20,4.2,n=330,m=88,off=.012,flare=.20,off0=.010,pleats=40,seed=1,train=.10)
    skirt(c,'out',zb+.01,1.24,5.2,n=360,m=90,open_=.50,off=.030,flare=.30,off0=.022,pleats=30,seed=2,train=.35)
    for q in(-1,1):sleeve(c,'s%d'%q,q,W=1.85,n=130,m=76,off=.012,drop=.08,ease=1.12,w0=.40)
    ribs(c,b,'r1',.10,zb-.02,.045,1.0);ribs(c,b,'r2',-.10,zb-.02,.040,.85)
    c.run(150,wind=(1.6,.9,.25),gust=.9);X=c.X;g='#e8c070';asp=4.2/1.2
    A=Silk(3072,2048).ground((0,'#f6f2ff'),(.45,'#e4dcfa'),(.78,'#c4a8ea'),(1,'#8c68c8'));r=np.random.default_rng(1)
    for j in range(9):A.pen(X_.lotus,None,at=((j+.5)/9,.86+.02*(j%2)),k=.052,asp=asp,fill='#f8c8e0',gold=0.,alpha=.9);A.pen(X_.lotus_line,'#ffffff',.0011,.0,at=((j+.5)/9,.86+.02*(j%2)),k=.052,asp=asp);A.pen(X_.lotus_line,g,.0006,1.,at=((j+.5)/9+.001,.862+.02*(j%2)),k=.052,asp=asp)
    for j in range(14):A.pen(X_.fly,'#ffffff',.0009,0.,at=(r.random(),r.uniform(.35,.7)),k=.014,asp=asp,ang=r.uniform(-.6,.6))
    A.box(0,.965,1,.004,g,1.);A.pen(lambda q:X_.scroll(q,70),g,.0006,1.,at=(0,.982),k=1/70.,asp=asp)
    G_=Silk(3072,2048).ground((0,'#f4faff'),(.6,'#dce8ff'),(1,'#a8b8f4'))
    for j in range(16):G_.pen(X_.cloud,'#ffffff',.0016,.55,at=((j+.5)/16,.88+.03*(j%2)),k=.026,asp=4.2)
    G_.side(.006,g,1.);G_.box(0,.985,1,.007,g,1.)
    S=Silk().ground((0,'#f4faff'),(.5,'#e4ecff'),(1,'#a8a4f0'))
    for j in range(7):S.pen(X_.lotus_line,'#ffffff',.0022,.5,at=((j+.5)/7,.84),k=.055,asp=2.3)
    S.box(0,.975,1,.010,g,1.);S.box(0,.93,1,.004,g,1.)
    sheet('in',X['in'],silkmat('in',A,rough=.38),closed=True);sheet('out',X['out'],silkmat('out',G_,alpha=.34,rough=.3));ms=silkmat('sl',S,alpha=.46,rough=.3);[sheet('sl',X['s%d'%q],ms,closed=True) for q in(-1,1)]
    R=Silk(256,2048).ground((0,'#b494e4'),(1,'#7c58bc'));R.side(.06,g,1.);mr=silkmat('rib',R);[sheet('rb',X[k],mr,thick=.002) for k in('r1','r2')]
    skinneck(b,'neera',(12,5,6));w0=plain('w0','#ffffff');p1=plain('p1','#cdb4f0');bodice(b,w0,.004,vz=1.395,z0=1.2);bodice(b,p1,.010,vz=1.355,z0=1.2);bodice(b,plain('ma','#eef2ff'),.016,vz=1.30,z0=1.19);tight(b,plain('in_s','#f4f0ff'),r=(.060,.048,.042,.034));mt=trim('trim','#9c78d8',c=g)
    for s_,o,st in((-1,0,.5),(1,.004,1.)):collar(b,s_,w0,.032,.008+o,vz=1.40,stop=st,end=1.2);collar(b,s_,p1,.034,.014+o,vz=1.36,stop=st,end=1.2);collar(b,s_,mt,.042,.021+o,vz=1.305,stop=st,end=1.19,endth=.5)
    belt(b,zb+.002,.085,trim('belt','#8c68c8',X_.scroll,16,g,asp=8*.4),.030);s=flower();o=s.data('fl',smat());o.hide_render=True;copy(o,frame(b.skin(np.array(0.),np.array(zb),.040),(0,-1,.1)),1.5)
    pendant(b.skin(np.array(.42),np.array(zb-.20),.085),'#a8e8ff','#9c78d8',1.0,(.10,0,0));forearm(b,'neera')
    hands('neera',{'r':handat(b,-1,(-.75,-.55,.05),(0,.1,1)),'l':handat(b,1,(.30,-.55,.85),(-.9,.1,.3))},mat('sk',lin(WHO['neera'][2])*.95,rough=.5,sss=.2))
    # the ribbon of the heavens, floating behind her and over the arms
    E1,E2=b.L[-1][1],b.L[1][1];W=spl([V(-1.02,-.28,.52),V(-.86,-.10,.86),V(-.62,-.02,.98),E1+V(-.03,.02,-.03),V(-.46,.30,1.42),V(-.34,.36,1.86),V(.10,.42,2.02),V(.50,.36,1.82),V(.52,.24,1.42),E2+V(.03,.02,-.03),V(.62,-.10,.98),V(.92,-.16,.92),V(1.05,-.05,.60)],320);RB=Silk(4096,128).ground((0,'#c4a8ea'),(1,'#f8d8ec'));RB.box(0,0,1,.05,g,1.);RB.box(0,.95,1,.05,g,1.);ribbonpath('pibo',W,.115+.025*np.sin(np.linspace(0,30,320)),silkmat('pb',RB,alpha=.62,rough=.3),(0,-1,.35),1.0,9)
    Y=(12,5,6);head('neera',b.head,rot(*Y)@RN,cut=b.cut);H=HL(b,*Y);lm=lockmat(lin(WHO['neera'][3]),lin(WHO['neera'][4]));longhair(H,lm,64,1.12,V(.42,.15,0),1.1);[loops(H,lm,q,(q*.030,.055,.325),.050) for q in(-1,1)];knot(H,lm,(0,.060,.325),.040,.050)
    for p,d,k in(((-.075,-.030,.325),(-.6,-.6,.6),1.25),((-.105,-.005,.285),(-.9,-.4,.3),1.0),((.075,-.030,.330),(.6,-.6,.6),1.0),((.0,-.035,.352),(0,-.7,.8),1.5)):copy(o,frame(H([p])[0],d),k)
    s=Sw();gc=GOLD
    for q in(-1,1):
        s.tube([(q*.07,.03,.335),(q*.175,.01,.345)],.0028,1,gc);s.gem((q*.18,.01,.346),.008,3,srgb('#d8b8ff'),srgb('#c0a0ff')*.2,(1,1,1))
        for j in range(3):
            x=q*(.115+.022*j);s.tube([(x,.012,.338),(x,.008,.255-.012*j)],.0010,1,gc,k=5);[s.gem((x,.008,.325-.018*i),.0036,3,srgb('#ffffff'),.01,(1,1,1)) for i in range(4)];s.gem((x,.008,.248-.012*j),.0062,3,srgb('#f8b8d8'),srgb('#ff90c0')*.022,(1,1,1.5))
    s.gem((0,-.086,.262),.0068,3,srgb('#c080ff'),srgb('#c080ff')*.022,(1,.4,1.5));ho=s.data('pins',smat());m=np.eye(4);m[:3,:3]=rot(*Y);m[:3,3]=b.head;place(ho,m)
    for q in(-1,1):shoe(b,q,plain('sh','#f4e8f8'))
    lightset((1,.95,.93),(.78,.72,1),.95)
def d_phoenix():
    studio();b=Body('f',wr=(-.50,-.18,1.02),wl=(.36,-.10,1.14),pr=(-1,.5,.0),pl=(1,.6,.1),fr=(-.19,-.02),fl=(.20,.06));c=Cloth(b);rd='#c01420';bk='#17121a';g='#f0b848'
    skirt(c,'out',1.085,.74,3.6,n=300,m=60,open_=.55,off=.024,flare=.38,off0=.026,pleats=22,seed=2,hem=lambda th:1+.42*ss(.2,-.9,np.cos(th))*(1-0*th),train=.15)
    skirt(c,'in',1.075,.50,2.8,n=240,m=42,off=.014,flare=.34,off0=.014,pleats=26,seed=1)
    e=np.array([b.skin(np.array(a),np.array(1.46),.030)+V(np.sign(sin(a))*.055*abs(sin(a)),0,-.01) for a in np.linspace(1.35,pi+.55,34)]);dr=np.column_stack([np.linspace(.75,.1,34),np.linspace(.10,.45,34),np.full(34,-1.)]);dr/=np.linalg.norm(dr,axis=1)[:,None];drape(c,'cape',e,dr,1.12,2.7,m=80,off=.050)
    ribs(c,b,'r1',-.75,1.06,.050,.95);ribs(c,b,'r2',-.95,1.06,.045,.78)
    c.run(150,wind=(2.4,1.0,.3),gust=.9);X=c.X;asp=3.3/.85
    A=Silk(3072,1536).ground((0,rd),(.6,'#a00c18'),(1,'#5c0610'));r=np.random.default_rng(3)
    for x,k,a in((.12,.050,.2),(.88,.050,-.2),(.30,.045,.1),(.50,.055,0.),(.70,.045,-.1)):A.pen(X_.feather,g,.0014,1.,at=(x,.62),k=k,asp=asp,ang=a+pi)
    for x in(.20,.40,.60,.80):A.pen(X_.feather,g,.0011,1.,at=(x,.70),k=.034,asp=asp,ang=pi)
    A.side(.013,bk);A.box(.0125,0,.002,1,g,1.);A.box(1-.0145,0,.002,1,g,1.);A.box(0,.935,1,.065,bk);A.box(0,.928,1,.009,g,1.);A.pen(lambda q:X_.scroll(q,50),g,.0010,1.,at=(0,.968),k=1/50.,asp=asp)
    B=Silk().ground((0,bk),(1,'#2a1c24'));B.box(0,.93,1,.02,g,1.);C_=Silk(2048,2048).ground((0,'#d01c20'),(.5,'#c02818'),(1,'#f08020'))
    for i in range(7):
        for j in range(4):C_.pen(X_.feather,g,.0020,1.,at=((j+.5+.5*(i%2))/4.5,.12+.135*i),k=.075,asp=1.2,ang=pi)
    C_.side(.018,g,1.);C_.box(0,.97,1,.03,g,1.)
    sheet('out',X['out'],silkmat('out',A,lining='#5c0610',rough=.60,spec=.22),thick=.003);sheet('in',X['in'],silkmat('in',B),closed=True);sheet('cape',X['cape'],silkmat('cape',C_,lining='#8c1018',rough=.60,spec=.22),thick=.003)
    R=Silk(256,2048).ground((0,rd),(1,'#7c0a14'));R.side(.07,g,1.);mr=silkmat('rib',R);[sheet('rb',X[k],mr,thick=.002) for k in('r1','r2')]
    skinneck(b,'rin',(-10,3,-4));w0=plain('w0','#fff4ea');rm=plain('rm',rd,rough=.60,spec=.22);bkm=plain('bk',bk);lea=mat('lea',srgb('#1c1418'),rough=.34,coat=.3,bump=(60.,.25,.002));gm=mat('gm',srgb(g),rough=.25,metal=1.);bodice(b,w0,.004,vz=1.415,z0=1.05);bodice(b,bkm,.009,vz=1.385,z0=1.05);bodice(b,rm,.015,vz=1.34,z0=1.04);mt=trim('trim',bk,c=g)
    for s_,o,st in((-1,0,.5),(1,.004,1.)):collar(b,s_,w0,.030,.009+o,vz=1.42,stop=st);collar(b,s_,bkm,.032,.014+o,vz=1.39,stop=st);collar(b,s_,mt,.046,.022+o,vz=1.345,stop=st)
    tight(b,rm,r=(.064,.052,.052,.040));bracer(b,lea,gm,.22,.97,.053,.040);belt(b,1.125,.165,lea,.030,bulge=.004);[belt(b,z,.012,gm,.036) for z in(1.045,1.205)];belt(b,1.085,.034,plain('b2',rd),.038);belt(b,1.150,.020,gm,.036)
    s=Sw();gc=srgb(g);s.gem((0,-.008,0),.022,3,srgb('#ff5020'),srgb('#ff3008')*.022,(1,.5,1.3));s.lathe(np.array([(-.006,.022),(.0,.034),(.008,.030)]),1,gc,k=30,axis='y')
    for q in(-1,1):
        for j in range(4):a=.35+.42*j;t=np.linspace(0,1,16);s.tube(np.column_stack([q*(.025+t*(.085-.010*j)),-.004*np.sin(t*pi),(sin(a)-.35)*t*.085+.010*np.sin(t*pi)]),np.linspace(.0065,.001,16),1,gc)
    place(s.data('buckle',smat()),frame(b.skin(np.array(0.),np.array(1.125),.046),(0,0,1)),1.15)
    trousers(b,plain('tr',bk,rough=.5),1.25);boots(b,lea,.42,trimm=gm)
    # shoulder of feathers in gold
    L=[];q=1;S_=b.L[1][0];fm=feathermat(0.,.3,.1,.8)
    for row in range(4):
        for k in range(11):a=(k-5)/5.*1.2;p=S_+V(-.07+.036*row,0,0.095-.020*row)+V(.040*cos(a),sin(a)*(.060+.012*row),0);d=nrm(V(cos(a*.7),sin(a)*.8,-.10-.25*row));l=.115+.016*row;L.append(feather(p,d,nrm(V(.3,sin(a)*.4,1)),l,l*.34,.10,-.05,c0=srgb('#8c1810'),c1=srgb('#e07020'),c2=srgb('#ffd060')))
    featherset(L,fm)
    h0,g0=grab(b,-1,(-.35,-.55,-1),(-.45,-.8,-.1));hands('rin',{'r':h0,'l':handat(b,1,(-.45,-.35,-.8),(0,-.8,.4))},mat('sk',lin(WHO['rin'][2])*.95,rough=.5,sss=.2));forearm(b,'rin');ax=nrm(V(-.35,-.55,-1));sword_('flame',frame(g0+ax*.115,ax,(1,.0,-.3)),1.0)
    Y=(-10,3,-4);head('rin',b.head,rot(*Y)@RN,cut=b.cut);H=HL(b,*Y);lm=lockmat(lin(WHO['rin'][3]),lin(WHO['rin'][4]));tail(H,lm,(0,.080,.335),1.05,60,V(.62,.15,0),up=.10);s=Sw();s.lathe([(-.022,.030),(-.014,.036),(0,.034),(.014,.036),(.022,.030)],1,gc);s.gem((0,-.036,0),.011,3,srgb('#ff4020'),srgb('#ff3010')*.022,(1,.6,1.4));[s.cry(V(q*.02,-.030,.0),V(q*.75,-.25,.7),.075-.012*j,.009,1,gc) for q in(-1,1) for j in(0,)];s.cry(V(0,-.032,.01),V(0,-.15,1),.075,.009,1,gc);[s.cry(V(q*.012,-.031,.008),V(q*.38,-.2,1),.085,.009,1,gc) for q in(-1,1)];place(s.data('tie',smat()),frame(H([(0,.080,.352)])[0],H([(0,.3,1)])[0]-H([(0,0,0)])[0]));lightset((1,.93,.86),(1,.62,.50),1.05,1.1)
def d_shadow():
    studio();b=Body('f',wr=(-.44,-.24,1.06),wl=(.40,-.30,1.30),pr=(-1,.5,-.2),pl=(1,.1,-.6),fr=(-.17,-.10),fl=(.20,.08));c=Cloth(b);bk='#10161c';tl='#1c8c94';pu='#6a3cc0';g='#9ad8dc'
    skirt(c,'out',1.075,.66,3.0,n=260,m=52,open_=.75,off=.020,flare=.32,off0=.022,pleats=20,seed=2,hem=lambda th:1+.35*np.sin(th*.5+.6)**6+.10*np.abs(np.sin(th*7)))
    e=np.array([b.skin(np.array(a),np.array(1.485),.035)+V(np.sign(sin(a))*.05*abs(sin(a)),0,-.015) for a in np.linspace(1.0,tau-1.0,50)]);t=np.linspace(1.0,tau-1.0,50);dr=np.column_stack([np.sin(t)*.42,-np.cos(t)*.35+.12,np.full(50,-1.)]);dr/=np.linalg.norm(dr,axis=1)[:,None];drape(c,'cloak',e,dr,.98,2.9,m=74,off=.030)
    c.run(150,wind=(2.2,1.1,.3),gust=1.0);X=c.X;A=Silk(2048,1024).ground((0,bk),(.6,'#121c24'),(1,'#0c3a44'));asp=3./.66;A.side(.012,g,1.);[A.pen(X_.feather,tl,.0014,.5,at=((j+.5)/9,.72),k=.034,asp=asp,ang=pi) for j in range(9)];A.box(0,.955,1,.012,g,1.)
    C_=Silk(2048,2048).ground((0,'#0e141a'),(.55,'#10202a'),(1,'#0c5a66'));[C_.pen(X_.feather,'#2ab0b8',.0018,.5,at=((k+.5+.5*(i%2))/8.5,.50+.14*i),k=.055,asp=2.2,ang=pi) for i in range(4) for k in range(8)];C_.side(.012,g,1.);C_.box(0,.975,1,.008,g,1.)
    ml=dict(rough=.62,spec=.22,sheen=.3);sheet('out',X['out'],silkmat('out',A,lining='#3a2470',**ml),thick=.003);sheet('cloak',X['cloak'],silkmat('cl',C_,lining='#4a2c8c',**ml),thick=.003)
    skinneck(b,'mira',(-8,6,-3));bm=plain('bm',bk,**ml);b2=plain('b2',tl,**ml);lea=mat('lea',srgb('#1a2026'),rough=.38,coat=.25,bump=(60.,.25,.002));sm_=mat('sm_',srgb('#b8ccd4'),rough=.22,metal=1.);bodice(b,plain('b0',pu,**ml),.005,vz=1.44,z0=1.05);bodice(b,bm,.012,vz=1.40,z0=1.04);mt=trim('trim','#0c4a54',X_.zig,26,g)
    for s_,o,st in((-1,0,.5),(1,.004,1.)):collar(b,s_,plain('c0',pu,**ml),.034,.010+o,vz=1.445,stop=st);collar(b,s_,mt,.044,.018+o,vz=1.405,stop=st)
    tight(b,bm,r=(.064,.052,.046,.036));W_=Silk(256,1024).ground((0,'#1c2a34'),(1,'#14222c'));[W_.box(0,k/14,1,.010,tl,.3) for k in range(14)];wm=silkmat('wm',W_,**ml);bracer(b,wm,None,.12,1.0,.050,.036);bracer(b,lea,sm_,.40,.86,.053,.045);belt(b,1.10,.105,lea,.034);[belt(b,z,.010,sm_,.040) for z in(1.055,1.145)];band(b,[(-2.2,1.47,.0),(-1.0,1.44,.0),(-.2,1.30,0),(.7,1.14,.0)],.036,lea,.030,.005);tk=trousers(b,plain('tr','#141a22',**ml),1.12);boots(b,lea,.44,trimm=sm_)
    s=Sw();stl=srgb('#c8dce4')
    s.cry((0,0,-.01),(0,0,1),.085,.010,1,stl,srgb('#40d0e0')*.02,4);s.tube([(0,0,-.008),(0,0,-.045)],.0055,2,srgb('#10161c'));s.lathe([(-.045,.003),(-.052,.009),(-.060,.003)],1,stl);kn=s.data('kn',smat());kn.hide_render=True
    for u in np.linspace(.18,.82,5):P,pp=onbody(b,[(-2.2,1.47,.0),(-1.0,1.44,.0),(-.2,1.30,0),(.7,1.14,.0)],60,.044);i_=int(u*59);copy(kn,frame(P[i_],V(-.35,-.05,-1),(1,0,0)),1.)
    H_,K_,A_=b.G[1];[copy(kn,frame(H_*(1-u)+K_*u+V(.085,-.055,0),K_-H_),1.1) for u in(.45,.60)]
    gl=mat('gl',srgb('#161c22'),rough=.4,coat=.3);h0,g0=grab(b,-1,(.45,.30,1),(-.3,-.8,-.4));h1,g1=grab(b,1,(-.55,-.25,.8),(-.2,-.75,.5));hands('mira',{'r':h0,'l':h1},gl);forearm(b,'mira',mt=gl)
    for q0,ax in((g0,nrm(V(-.45,-.30,-1))),(g1,nrm(V(.75,-.20,-.62)))):sword_('ink',frame(q0+ax*.085,ax,(.8,.0,-.5)),.62)
    Y=(-8,6,-3);H=HL(b,*Y);head('mira',b.head,rot(*Y)@RN,cut=b.cut)
    # mask over nose and mouth, hood
    a,z=np.meshgrid(np.linspace(-1.75,1.75,70),np.linspace(.172,.018,30),indexing='ij');z2=np.where(z>.10,z-.030*ss(0,1.2,np.abs(a)),z);Mk=faceshell('mira',a,z2,.0085);Mm=Silk(1024,512).ground((0,'#141c24'),(1,'#0c3a44'));Mm.box(0,.0,1,.035,g,1.);[Mm.pen(X_.flame,'#58d8dc',.003,.6,at=(.5+x*.055,.62),k=.05*(1.2-.12*abs(x)),asp=1.9) for x in range(-3,4)];sheet('mask',H(Mk.reshape(-1,3)).reshape(Mk.shape),silkmat('mask',Mm,**ml),thick=.002,smooth=1)
    n,m_=70,36;th=np.linspace(-2.55,2.55,n);u=np.linspace(0,1,m_);HX=np.zeros((n,m_,3))
    for j in range(m_):
        k=u[j];wd=np.interp(k,[0,.25,.6,1],[.128,.150,.135,.030]);hu=np.interp(k,[0,.25,.6,1],[.178,.195,.170,.045]);y=np.interp(k,[0,1],[-.105,.215]);cz=.205-.050*k**2;peak=np.exp(-(th/.45)**2)*.022*(1-k);low=ss(1.7,2.55,np.abs(th));HX[:,j]=np.column_stack([np.sin(th)*wd*(1-.25*low),np.full(n,y)+.055*low*(1-k)+.030*(1-np.cos(th))*(1-k)*.5,cz+np.cos(th)*hu+peak-.03*low])
    HX+=.0035*np.sin(HX[...,2:3]*70+HX[...,1:2]*50);Hs=Silk(1024,1024).ground((0,'#0c5a66'),(.10,bk),(1,bk));Hs.box(0,.0,1,.030,g,1.);sheet('hood',H(HX.reshape(-1,3)).reshape(HX.shape),silkmat('hood',Hs,lining='#1c1238',**ml),thick=.004)
    # wrap round the neck and two long tails
    for k in range(4):t=np.linspace(0,tau,60);limb(np.column_stack([np.sin(t)*(.098-.006*k),.004-np.cos(t)*(.088-.006*k)-.012,1.500+.024*k+.016*np.sin(t+k*1.7)]),.020+.004*np.sin(t*5+k),plain('sc%d'%k,['#4a2c9c','#5834b0','#6a3cc0','#4a2c9c'][k],**ml))
    R=Silk(4096,128);gr=cairo.LinearGradient(0,0,1,0);[gr.add_color_stop_rgb(p_,*R.rgb(q_)) for p_,q_ in((0,pu),(.5,'#3c5cc8'),(1,'#28c8c8'))];R.c.set_source(gr);R.c.paint();R.box(0,0,1,.06,g,1.);R.box(0,.94,1,.06,g,1.);ms=silkmat('sf',R,rough=.5,glow=.05,lining='#3c2a90')
    for k,(dy,dz) in enumerate(((.0,.0),(.12,-.22))):t=np.linspace(0,1,8);W=spl([V(.06,.10,1.52),V(.22,.22+dy,1.60+dz*.3),V(.45,.26+dy,1.50+dz*.7),V(.66,.20+dy,1.62+dz),V(.88,.24+dy,1.50+dz),V(1.12,.16+dy,1.60+dz*1.1),V(1.40,.2,1.46+dz*1.2)],200);ribbonpath('sf',W,np.interp(np.linspace(0,1,200),[0,.2,1],[.07,.13,.17]),ms,(0,-1,.25),.75,9)
    lightset((.92,.97,1),(.45,.85,1),1.05,1.4)
def d_general():
    import arms2 as W2
    studio();b=Body('m',wr=(-.46,-.22,1.18),wl=(.36,-.12,1.06),pr=(-1,.4,-.4),pl=(1,.6,.0),fr=(-.18,-.08),fl=(.20,.06));c=Cloth(b);g='#f0b440';rd='#a81420';gc=srgb(g)
    skirt(c,'in',1.06,.92,3.8,n=300,m=66,open_=.26,off=.012,flare=.26,off0=.012,pleats=30,seed=1)
    e=np.array([b.skin(np.array(a),np.array(1.475),.055)+V(np.sign(sin(a))*.09*abs(sin(a)),0.01,0) for a in np.linspace(1.45,tau-1.45,46)]);t=np.linspace(1.45,tau-1.45,46);dr=np.column_stack([np.sin(t)*.30,np.full(46,.45),np.full(46,-1.)]);dr/=np.linalg.norm(dr,axis=1)[:,None];drape(c,'cape',e,dr,1.58,3.2,m=100,off=.045)
    c.run(150,wind=(1.9,1.3,.2),gust=.9);X=c.X;ml=dict(rough=.58,spec=.22,sheen=.3);A=Silk(2048,1536).ground((0,rd),(1,'#5c0a12'));[A.pen(X_.cloud,g,.0016,1.,at=((j+.5)/9,.72+.08*(j%2)),k=.045,asp=4.) for j in range(9)];A.box(0,.93,1,.07,'#141016');A.box(0,.922,1,.010,g,1.);A.pen(lambda q:X_.key(q,60),g,.0010,1.,at=(0,.966),k=1/60.,asp=4.);A.side(.012,g,1.);sheet('in',X['in'],silkmat('in',A,lining='#5c0a12',**ml),thick=.003)
    CP=Silk(2048,3072).ground((0,'#b01822'),(1,'#6c0c16'));CP.side(.016,g,1.);CP.pen(X_.dragon,g,.0034,1.,at=(.5,.52),k=.30,asp=1.05);[CP.pen(X_.flame,g,.0020,1.,at=((k+.5)/13,.94),k=.040,asp=1.05) for k in range(13)];CP.box(0,.985,1,.015,g,1.);sheet('cape',X['cape'],silkmat('cape',CP,lining='#c89030',**ml),thick=.004)
    skinneck(b,'dorn',(8,2,3));w0=plain('w0','#f4ead8');rm=plain('rm',rd,**ml);bodice(b,w0,.004,vz=1.42,z0=1.05);bodice(b,rm,.010,vz=1.40,z0=1.05)
    for s_,o,st in((1,0,.5),(-1,.004,1.)):collar(b,s_,w0,.034,.010+o,vz=1.44,stop=st);collar(b,s_,trim('tr','#141016',c=g),.044,.016+o,vz=1.41,stop=st)
    tight(b,rm,r=(.078,.066,.058,.042));mts=smat(power=4.);dk=srgb('#8c5a18')
    # cuirass of scales, two mirrors on the breast
    SC=Silk(2048,1024).ground((0,'#c88a28'),(1,'#a06a1c'));SC.t.set_source_rgb(.55,.55,.55);SC.t.paint()
    SC.pen(lambda q:X_.seas(q,40,64),'#4a2c0c',.0022,.0,at=(0,0),k=1/40.,asp=1/.5);SC.pen(lambda q:X_.seas(q,40,64),'#ffe090',.0009,1.,at=(0,.004),k=1/40.,asp=1/.5);bodice(b,silkmat('scale',SC,rough=.35,sheen=0,metal=1.15,thread=1.6),.030,vz=1.385,vw=.62,z0=1.05,top=1.475)
    gm=mat('gm',gc,rough=.22,metal=1.);bkm=mat('bkm',srgb('#1c1614'),rough=.35,coat=.3)
    for s_ in(-1,1):band(b,[(s_*2.4,1.43,.02),(s_*1.2,1.455,.02),(s_*.62,1.41,.006),(s_*.50,1.30,.004),(s_*.60,1.16,.004)],.038,bkm,.036,.006);band(b,[(s_*2.4,1.43,.026),(s_*1.2,1.455,.026),(s_*.62,1.41,.012),(s_*.50,1.30,.010),(s_*.60,1.16,.010)],.010,gm,.036,.005)
    s=Sw();s.lathe(np.array([(-.018,.0),(-.018,.030),(-.012,.044),(-.014,.056),(-.004,.066),(.004,.066)]),1,gc,k=48,axis='y');s.gem((0,-.016,0),.018,3,srgb('#ff4020'),srgb('#ff2010')*.022,(1,.6,1))
    for k in range(12):a=k*tau/12;s.gem((cos(a)*.052,-.014,sin(a)*.052),.006,1,srgb('#fff0c0'),0,(1,1,1));t=np.linspace(0,1,8);s.tube(np.column_stack([np.cos(a+t*.6)*(.024+.022*t),np.full(8,-.017),np.sin(a+t*.6)*(.024+.022*t)]),np.linspace(.0026,.0008,8),1,srgb('#fff0c0'),k=5)
    mi=s.data('mir',mts);mi.hide_render=True;[copy(mi,frame(b.skin(np.array(q*.50),np.array(1.305),.046),V(0,0,1),V(1,q*.42,0)),1.08) for q in(-1,1)];copy(mi,frame(b.skin(np.array(0.),np.array(1.165),.042),V(0,0,1)),.80)
    [plates(b,mts,(q*.42,q*1.75) if q>0 else (-1.75,-.42),1.015,.66,7,.062,.080,.36,.060,col=gc if True else dk) for q in(-1,1)];plates(b,mts,(1.95,tau-1.95),1.015,.72,6,.062,.080,.30,.060,col=dk)
    belt(b,1.080,.105,trim('belt','#17100c',X_.key,30,g,asp=8*.4),.060);s=Sw() # face of a lion: brow, muzzle, mane of flames
    s.gem((0,.004,.006),.036,1,gc,0,(1.05,.7,1.0));s.gem((0,-.024,-.012),.020,1,gc,0,(1.15,.9,.75));s.gem((0,-.042,-.004),.0065,1,srgb('#5a3408'),0,(1.4,.8,.8));s.tube(spl([V(-.024,-.026,-.026),V(0,-.040,-.032),V(.024,-.026,-.026)],16),.0036,1,srgb('#5a3408'))
    for q in(-1,1):s.gem((q*.017,-.024,.014),.0068,3,srgb('#ff4018'),srgb('#ff2008')*.02,(1,.7,.75));s.tube(spl([V(q*.006,-.030,.018),V(q*.018,-.030,.028),V(q*.034,-.018,.022)],12),np.linspace(.0055,.002,12),1,srgb('#fff0b8'));s.cry(V(q*.012,-.036,-.024),V(0,-.15,-1),.016,.0036,1,srgb('#fff4d8'))
    for ly,(n_,R_,l_) in enumerate(((13,.032,.040),(12,.028,.026))):
        for k in range(n_):
            a=-.55+(k+.5*ly)*(pi+1.1)/(n_-1);d=V(cos(a),0,sin(a));p=d*R_+V(0,.008-.012*ly,.004);ll=l_*(.75+.5*max(0,sin(a)));sw=V(-sin(a),0,cos(a))*(.35 if cos(a)>0 else -.35);s.tube(spl([p,p+(d+sw*.3)*ll*.5,p+(d+sw)*ll],10),np.interp(np.linspace(0,1,10),[0,.35,1],[.0085,.0095,.0008]),1,gc if ly==0 else srgb('#fff0b8'),k=8,flat=.6)
    be=s.data('beast',mts);be.hide_render=True;copy(be,frame(b.skin(np.array(0.),np.array(1.080),.072),V(0,0,1)),1.05)
    # shoulders: three plates like roofs, and the beast on top
    for q in(-1,1):
        S_,E,W=b.L[q];ax=nrm(E-S_)
        for k in range(4):
            c0=S_+V(q*.012,0,.012)+ax*(.052*k-.01);R0=.098+.010*k-.004*k*k;n=34;a=np.linspace(-1.75,1.75,n);x_=nrm(V(q*1.,0,.6)-ax*(V(q*1.,0,.6)@ax));y_=np.cross(ax,x_);u=np.linspace(0,1,10);Xp=np.stack([c0+ax*(z*.085)+(np.cos(a)[:,None]*x_+np.sin(a)[:,None]*y_)*(R0*(.80+.26*z**.8)*(1+.05*np.cos(a*2)))[:,None] if False else c0+ax*(z*.085+.016*np.abs(np.cos(a*2.6))*z)[:,None]+(np.cos(a)[:,None]*x_+np.sin(a)[:,None]*y_)*(R0*(.80+.26*z**.8)) for z in u],1);PL=Silk(1024,256).ground((0,'#a87020'),(1,'#f0c060'));PL.t.set_source_rgb(.8,.8,.8);PL.t.paint();PL.pen(lambda q_:X_.scroll(q_,8),'#5a3408',.004,.0,at=(0,.48),k=1/8.,asp=3.5);PL.box(0,.86,1,.14,'#fff0b8',1.);sheet('pau',Xp,silkmat('pau%d%d'%(q,k),PL,rough=.3,sheen=0,thread=1.5,lining='#3a2208'),thick=.005,smooth=0)
        copy(be,frame(S_+V(q*.045,-.060,.078),V(q*.30,-.15,1),V(1,q*.55,0)),1.35)
    bracer(b,bkm,gm,.22,.97,.060,.044);trousers(b,plain('trs','#1a1214',**ml),1.2);boots(b,bkm,.44,trimm=gm)
    for q in(-1,1):H_,K_,A_=b.G[q];d=nrm(K_-A_);limb(np.linspace(A_+d*.10,K_-d*.03,20),np.interp(np.linspace(0,1,20),[0,.5,1],[.066,.076,.080]),silkmat('gre%d'%q,SC,rough=.35,sheen=0,metal=1.1));[copy(mi,frame(K_+V(0,-.072,.004),K_-A_,(1,0,0)),.72)]
    h0,g0=grab(b,-1,(.05,.0,1),(-.25,-.9,.0));gl=mat('gl',srgb('#201814'),rough=.4,coat=.3);hands('dorn',{'r':h0,'l':handat(b,1,(-.2,-.3,-1),(0,-1,0))},gl);forearm(b,'dorn',mt=gl);sk,m_,_=W2.spear();o=sk.data('spear',m_);place(o,frame(g0+V(.02,0,.56),(.05,.0,1),(1,-.25,0)),1.0)
    Y=(8,2,3);head('dorn',b.head,rot(*Y)@RN,cut=b.cut);H=HL(b,*Y);c0,c1=lin(WHO['dorn'][3]),lin(WHO['dorn'][4])*1.3;lm=lockmat(c0,c1);longhair(H,lm,56,.80,V(.34,.12,0));knot(H,lm);guan(H,g,'#ff3020',.105,True);rm2=lockmat(srgb('#5c0408'),srgb('#e01c20'),'plume');tail(H,rm2,(0,.055,.405),.62,46,V(.42,.16,0),.024,up=.16,seed=9);lightset((1,.93,.82),(1,.72,.52),1.1,1.2)
def butterfly(k,c0,c1,glow=.12):
    out=[]
    for part in(0,1):
        q=type('q',(),{})();P=[]
        A=X_.cs([(0,-.05),(.35,-.75),(.85,-.85),(.98,-.45),(.55,-.02),(0,.02)],36) if part==0 else X_.cs([(0,.02),(.55,.08),(.72,.45),(.40,.78),(.42,1.05),(.26,.72),(0,.10)],36);out.append(A*[1,-1])
    return out
def flies(L,c0,c1,power=1.2):
    """(place, size, turn, how far the wings are up)"""
    P,F,C,o=[],[],[],0
    for p,k,R_,fl in L:
        for A in butterfly(1,0,0):
            for q in(-1,1):
                ce=A.mean(0);u=np.linspace(0,1,7);X=ce+(A-ce)[:,None]*u[None,:,None];x=X[...,0].ravel();z=X[...,1].ravel();Y=np.column_stack([q*x*cos(fl),-x*sin(fl),z])@R_.T*k+V(*p);n,m=len(A),7;i=np.arange(n*m).reshape(n,m);f=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4)+o;P.append(Y);F.append(f);t=np.tile(u,n);vein=np.abs(np.sin(np.arctan2(z,x)*9));c=mixc(np.tile(c1,(n*m,1)),c0,ss(.15,.75,t));c=c*(1-.75*ss(.82,.95,t))[:,None]*(.55+.45*ss(.05,.35,vein))[:,None];C.append(c);o+=n*m
    return mesh('flies',np.vstack(P),np.vstack(F),glowmat('fly',attr='cw',power=power),cw=np.vstack(C))
def d_miao():
    studio();b=Body('f',wr=(-.40,-.30,1.12),wl=(.34,-.32,1.42),pr=(-1,.2,-.5),pl=(1,.1,-.6),fr=(-.10,.02),fl=(.11,-.08));c=Cloth(b);ind='#1c1a4c';pu='#5a2c98';tl='#18a0a8';pk='#a02468';sv='#dfe6f2'
    skirt(c,'sk',1.07,.62,3.5,n=330,m=54,off=.014,flare=.34,off0=.014,pleats=44,seed=1)
    skirt(c,'sk2',1.075,.36,2.3,n=260,m=34,off=.032,flare=.38,off0=.028,pleats=36,seed=3)
    for q in(-1,1):sleeve(c,'s%d'%q,q,W=1.02,n=100,m=50,off=.012,len_=.80,drop=.0,ease=1.06,w0=.40)
    th=np.linspace(-.42,.42,30);drape(c,'apr',b.skin(th,np.full(30,1.065),.040),nrm(V(0,-.22,-1)),.66,1.25,m=56,off=.030)
    ribs(c,b,'r1',2.6,1.06,.05,.95);ribs(c,b,'r2',-2.6,1.06,.05,.95);c.run(140,wind=(1.0,.5,-.2),gust=.6);X=c.X;ml=dict(rough=.62,spec=.25,sheen=.4)
    def bands(n,w,h,L,asp):
        S=Silk(w,h);S.ground((0,ind),(1,ind))
        for y,hh,bg,mo,rep,cc in L:
            S.box(0,y,1,hh,bg);S.box(0,y,1,hh*.07,sv,1.);S.box(0,y+hh*.93,1,hh*.07,sv,1.)
            if mo:
                if rep>0:S.pen(lambda q:mo(q,rep),cc,.0014*2048/w,.35 if cc!=sv else 1.,at=(0,y+hh/2),k=1/rep,asp=asp)
                else:[S.pen(mo,cc,.0014*2048/w,.4,at=((j+.5)/-rep,y+hh/2),k=.42/-rep,asp=asp) for j in range(-rep)]
        if n[:2]=='sk':
            for k in range(70):
                S.c.set_source_rgba(.02,.01,.08,.42);S.c.rectangle((k+.5)/70,0,.0042,1);S.c.fill();S.c.set_source_rgba(1,1,1,.10);S.c.rectangle((k+.5)/70-.0032,0,.0030,1);S.c.fill()
        return silkmat(n,S,lining='#3a2470',**ml)
    sheet('sk',X['sk'],bands('sk',4096,1024,[(.52,.14,pu,X_.zig,60,'#ffd060'),(.68,.20,tl,X_.fly,-26,'#e8ffff'),(.90,.10,pk,X_.dots,90,sv)],4.4/.6),closed=True);sheet('sk2',X['sk2'],bands('sk2',4096,1024,[(.40,.18,pk,X_.zig,50,'#ffe080'),(.62,.26,pu,X_.fly,-20,'#7cf0f0'),(.90,.10,tl,X_.dots,80,sv)],3.6/.4),closed=True)
    ms=bands('sl',2048,1024,[(.44,.12,pk,X_.zig,20,'#ffe080'),(.58,.24,tl,X_.fly,-9,'#ffffff'),(.84,.16,pu,X_.scroll,16,sv)],1.02/.42);[sheet('sl',X['s%d'%q],ms,closed=True,thick=.003) for q in(-1,1)]
    AP=Silk(1024,1536).ground((0,ind),(1,'#2c1c60'));AP.side(.06,sv,1.);AP.pen(X_.fly,'#58e8e8',.006,.5,at=(.5,.42),k=.36,asp=.55/.66);AP.pen(X_.fly,pk,.004,.4,at=(.5,.74),k=.20,asp=.55/.66);AP.pen(X_.peony,'#ffd060',.004,.6,at=(.5,.12),k=.12,asp=.55/.66);AP.box(0,.92,1,.08,pk);AP.box(0,.91,1,.015,sv,1.);sheet('apr',X['apr'],silkmat('apr',AP,lining='#3a2470',**ml),thick=.003);R=Silk(256,2048).ground((0,pk),(1,pu));R.side(.08,sv,1.);[R.pen(X_.fly,'#ffe0f0',.010,.4,at=(.5,.1+.1*k),k=.26,asp=.05/.95) for k in range(9)];mr=silkmat('rib',R,**ml);[sheet('rb',X[k],mr,thick=.002) for k in('r1','r2')]
    skinneck(b,'aria',(-9,2,-5));im=plain('im',ind,**ml);bodice(b,plain('b0',pk,**ml),.005,vz=1.46,z0=1.05);bodice(b,im,.012,vz=1.44,z0=1.04);collar(b,1,bands('cb',2048,256,[(.0,1.,tl,X_.scroll,24,sv)],8*.5),.062,.020,vz=1.42);collar(b,-1,plain('cc',pk,**ml),.040,.012,vz=1.45,stop=.5)
    belt(b,1.085,.090,bands('bb',2048,256,[(0,1.,pk,X_.zig,24,'#ffe080')],8*.4),.034);forearm(b,'aria');SV=srgb(sv);mts=smat(power=4.);skm=mat('sk',lin(WHO['aria'][2])*.95,rough=.5,sss=.2);hands('aria',{'r':handat(b,-1,(-.5,-.8,-.10),(-.3,.2,1)),'l':handat(b,1,(-.10,-.45,.9),(-.9,-.3,.0))},skm)
    s=Sw()
    for q in(-1,1):
        S_,E,W=b.L[q];d=nrm(W-E)
        for k in range(4):p=W-d*(.030+.022*k);x_=nrm(np.cross(d,V(0,1,.1)));y_=np.cross(d,x_);t=np.linspace(0,tau,40);s.tube(p+np.outer(np.cos(t)*(.038+.002*k),x_)+np.outer(np.sin(t)*(.038+.002*k),y_),.0052,1,SV,k=8)
    # neck rings and the big lock with little bells
    for k in range(4):t=np.linspace(-2.75,2.75,90);R_=.100+.026*k;s.tube(np.column_stack([np.sin(t)*R_*1.02,-np.cos(t)*R_*.86-.020-.012*k,1.515-.036*k-.040*(1+np.cos(t))*.5*(1+.55*k)]),.0062+.0012*np.cos(t),1,SV,k=10)
    zc=1.300;pf=lambda x,z:V(x,-.170-.0*z,z);t=np.linspace(-1.35,1.35,50);A=np.column_stack([np.sin(t)*.105,np.full(50,-.172),zc+.055-np.cos(t)*.095]);B=np.column_stack([np.sin(t)*.088,np.full(50,-.172),zc+.060-np.cos(t)*.045]);s.strip(A,B,.008,1,SV)
    for k in range(9):x=(k-4)/4.*.086;zt=zc+.055-math.cos(math.asin(min(1,abs(x)/.105)))*.095;l=.030+.018*(1-abs(k-4)/4);s.tube([(x,-.174,zt),(x,-.176,zt-l)],.0012,1,SV,k=5);s.gem((x,-.176,zt-l-.006),.0066,1,SV,0,(1,1,1.3))
    s.gem((0,-.182,zc-.012),.012,3,srgb('#30e0e0'),srgb('#20ffff')*.022,(1,.5,1))
    for k in range(46):a=-pi+k*tau/46;p=b.skin(np.array(a),np.array(1.040),.052);l=.045+.022*(k%2);s.tube([p,p+V(0,0,-l)],.0011,1,SV,k=5);s.gem(p+V(0,0,-l-.007),.0068,1,SV,0,(1,1,1.35))
    a=np.linspace(-pi,pi,140);s.tube(b.skin(a,np.full(140,1.040),.052),.0045,1,SV,k=8);s.data('silver',mts)
    Lg=Silk(256,1024).ground((0,ind),(1,ind));[Lg.box(0,k/10,1,.022,['#2a2868',sv,'#2a2868',tl][k%4],[0.,1.,0.,.3][k%4]) for k in range(10)];lgm=silkmat('lg',Lg,**ml)
    for q in(-1,1):H_,K_,A_=b.G[q];d=nrm(K_-A_);limb(np.linspace(H_,K_,14),np.linspace(.084,.058,14),skm);limb(np.linspace(K_-d*.02,K_+d*.02,4),.058,skm);limb(np.linspace(K_-d*.03,A_,20),np.interp(np.linspace(0,1,20),[0,.25,1],[.060,.064,.042]),lgm);limb(np.linspace(K_-d*.045,K_-d*.020,5),np.full(5,.066),mat('svm',SV,rough=.2,metal=1.));shoe(b,q,plain('sh%d'%q,ind,**ml))
    Y=(-9,2,-5);H=HL(b,*Y);head('aria',b.head,rot(*Y)@RN,cut=b.cut);lm=lockmat(lin(WHO['aria'][3]),lin(WHO['aria'][4]));longhair(H,lm,40,.55,V(.25,.10,0));knot(H,lm,(0,.050,.335),.044,.05)
    for q in(-1,1): # two braids in front
        W=spl([V(q*.098,-.005,.18),V(q*.120,-.045,.05),V(q*.135,-.120,-.10),V(q*.120,-.165,-.28),V(q*.130,-.170,-.46)],60);L=[]
        for k in range(17):
            u=k/17;i_=int(u*56);T_=nrm(W[min(i_+3,59)]-W[i_])
            for z in(-1,1):L.append((H(np.array([W[i_]+V(z*.022,0,.012),W[i_]+V(z*.018,-.012,-.008)+T_*.012,W[min(i_+3,59)]+V(-z*.004,-.014,0)+T_*.012,W[min(i_+5,59)]+V(-z*.016,-.004,0)+T_*.006])),.030*(1-.35*u),nrm(V(z*.3,-1,0))))
        locks(L,lm,q+4);limb(H(np.array([W[57]+V(0,0,.012),W[59]-V(0,0,.015)])),.015,plain('bt%d'%q,pk));[L.clear()];locks([(H(np.array([W[59],W[59]+V(.012*cos(k),.012*sin(k),-.05),W[59]+V(.016*cos(k),.016*sin(k),-.10)])),.016,nrm(V(cos(k),sin(k),0))) for k in range(8)],lm,8)
    s=Sw() # headdress
    def bandx(z,off,a):return np.column_stack([np.sin(a)*(.112+off),.026-np.cos(a)*(.122+off),z*np.ones_like(a)])
    a=np.linspace(-1.9,1.9,70);A=bandx(.292,.010,a)+np.outer(.018*np.cos(a),V(0,0,1));B=bandx(.258,.012,a)+np.outer(.010*np.cos(a),V(0,0,1));n=70;v=np.linspace(0,1,6);X_b=A[:,None]*(1-v)[None,:,None]+B[:,None]*v[None,:,None];i=np.arange(n*6).reshape(n,6);s.add(X_b.reshape(-1,3),np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4),1,SV);s.tube(A,.0045,1,SV,k=8);s.tube(B,.0045,1,SV,k=8)
    for k in range(17):q=-1.35+k*2.7/16;p=bandx(.262,.016,np.array([q]))[0]+V(0,0,.010*cos(q));l=.020+.012*(k%2);s.tube([p,p-V(0,0,l)],.0010,1,SV,k=5);s.gem(p-V(0,0,l+.005),.0052,1,SV,0,(1,1,1.3))
    for q in(-1,1):
        t=np.linspace(0,1,40);O=spl([V(q*.02,-.075,.305),V(q*.105,-.070,.365),V(q*.185,-.045,.470),V(q*.165,-.02,.610)],40);In=spl([V(q*.02,-.075,.335),V(q*.078,-.070,.390),V(q*.128,-.045,.475),V(q*.165,-.02,.610)],40);s.strip(O,In,.006,1,SV);[s.gem((O[i_]+In[i_])/2+V(0,-.007,0),.0062*(1-.5*i_/40),3,srgb('#40e0e8'),srgb('#20ffff')*.022,(1,.6,1)) for i_ in range(5,34,6)]
    for x,z,k_ in((0,.345,1.25),(-.050,.325,.85),(.050,.325,.85)):
        for j in range(8):a_=j*tau/8;s.gem((x+.016*k_*cos(a_),-.088+.02*abs(x)*5,z+.016*k_*sin(a_)),.0095*k_,1,SV,0,(1,.45,1))
        s.gem((x,-.096+.02*abs(x)*5,z),.0085*k_,3,srgb('#f060a8'),srgb('#ff50a0')*.022,(1,.6,1))
    for q in(-1,1):p=V(q*.112,.02,.235);[s.tube([p+V(q*.008*j,-.01*j,0),p+V(q*(.012+.008*j),-.012*j,-.085-.02*j)],.0011,1,SV,k=5) for j in range(3)];[s.gem(p+V(q*(.012+.008*j),-.012*j,-.092-.02*j),.0068,1,SV,0,(1,1,1.4)) for j in range(3)]
    ho=s.data('crown',mts);m=np.eye(4);m[:3,:3]=rot(*Y);m[:3,3]=b.head;place(ho,m)
    rr=np.random.default_rng(5);E_=lambda *a:np.array(M.Euler([math.radians(x) for x in a]).to_matrix());hp=b.L[1][2]+V(-.02,-.09,.20);flies([(hp,.055,E_(20,-20,25),.9)]+[(V(x,y,z),k,E_(rr.uniform(-20,40),rr.uniform(-40,40),rr.uniform(-60,60)),rr.uniform(.3,1.)) for x,y,z,k in((.66,-.1,1.62,.050),(.60,.2,1.15,.040),(-.68,-.1,1.52,.055),(-.62,.0,.86,.045),(.74,-.2,.62,.050),(-.45,.2,1.86,.036),(.36,.2,1.98,.040),(-.74,-.2,1.18,.036))],srgb('#28e8e8'),srgb('#b050ff'),1.0);lightset((1,.96,.95),(.62,.62,1),1.05,1.1)
def d_wander():
    studio();b=Body('m',wr=(-.20,-.32,1.16),wl=(.40,-.14,1.02),pr=(-1,.2,-.4),pl=(1,.5,-.1),fr=(-.17,-.12),fl=(.17,.08));c=Cloth(b);gy='#4c5a5e';br='#6a4c30';ru='#a8482c';g='#c8a060'
    skirt(c,'out',1.07,.86,3.4,n=290,m=66,open_=.50,off=.022,flare=.30,off0=.022,pleats=22,seed=2,hem=lambda th:1+.10*np.sin(th*3+1)+.05*np.sin(th*11));skirt(c,'in',1.06,.66,2.6,n=240,m=54,off=.012,flare=.26,off0=.012,pleats=22,seed=1)
    for q in(-1,1):sleeve(c,'s%d'%q,q,W=.86,n=88,m=60,off=.012,drop=.02,ease=1.14)
    t=np.linspace(.55,tau-.25,84);e=np.array([b.skin(np.array(a),np.array(1.515),.030) for a in t]);dr=np.column_stack([np.sin(t)*.85,-np.cos(t)*.42,np.full(84,-.62)]);dr/=np.linalg.norm(dr,axis=1)[:,None];drape(c,'pon',e,dr,.80,4.2,m=66,off=.036,bend=5e-7);ribs(c,b,'r1',.55,1.05,.05,.62)
    c.run(150,wind=(-1.9,.8,.1),gust=.9);X=c.X;ml=dict(rough=.80,spec=.12,sheen=.35);r_=np.random.default_rng(2)
    def worn(S,n,c1,c2):
        for k in range(n):x,y=r_.random(2);S.pen(lambda q:X_.way(q,X_.cs([(-1,r_.uniform(-.3,.3)),(0,0),(1,r_.uniform(-.3,.3))],8)),[c1,c2][k%2],.0012,.0,at=(x,y),k=r_.uniform(.01,.05),alpha=.35,ang=r_.uniform(-1.6,1.6))
        return S
    def torn(m,amt=.10): # a frayed edge
        n=m.node_tree.nodes;l=m.node_tree.links;b_=n['Principled BSDF'];u=n.new('ShaderNodeUVMap');u.uv_map='uv';s=n.new('ShaderNodeSeparateXYZ');l.new(u.outputs[0],s.inputs[0]);mp=n.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(42,3.,1);l.new(u.outputs[0],mp.inputs[0]);t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=1.;t.inputs['Detail'].default_value=6;l.new(mp.outputs[0],t.inputs[0]);a=n.new('ShaderNodeMath');a.operation='MULTIPLY_ADD';a.inputs[1].default_value=amt*2.4;a.inputs[2].default_value=-amt*.75;l.new(t.outputs[0],a.inputs[0]);g_=n.new('ShaderNodeMath');g_.operation='GREATER_THAN';l.new(s.outputs[1],g_.inputs[0]);l.new(a.outputs[0],g_.inputs[1]);l.new(g_.outputs[0],b_.inputs['Alpha']);return m
    A=worn(Silk(2048,1536).ground((0,gy),(.7,'#3c484c'),(1,'#2c3230')),260,'#6c7c80','#2c3436');[A.pen(X_.culm,'#7c9088',.0016,.0,at=(x,.30),k=.034,asp=4.) for x in(.10,.16,.86,.93)];[A.pen(lambda q,s_=j:X_.leafs(q,9,s_),None,at=(x,y),k=.075,asp=4.,fill='#7c9088',gold=0.,alpha=.8) for j,(x,y) in enumerate(((.12,.42),(.90,.40),(.17,.62),(.85,.66)))]
    sheet('out',X['out'],torn(silkmat('out',A,lining='#2c3230',**ml),.07),thick=0);sheet('in',X['in'],torn(silkmat('in',worn(Silk(1024,1024).ground((0,'#c8bca4'),(1,'#9c8c70')),160,'#e0d4bc','#8c7c60'),**ml),.05),closed=True);ms=silkmat('sl',worn(Silk(1024,1024).ground((0,gy),(1,'#3c484c')),150,'#6c7c80','#2c3436'),lining='#b8ac94',**ml);[sheet('sl',X['s%d'%q],torn(silkmat('sl%d'%q,worn(Silk(1024,1024).ground((0,gy),(1,'#3c484c')),150,'#6c7c80','#2c3436'),lining='#b8ac94',**ml),.05),closed=True) for q in(-1,1)]
    PN=worn(Silk(3072,1536).ground((0,'#7a5434'),(.6,'#5c3e26'),(1,'#38261a')),420,'#94704a','#3c2818');[PN.box(0,y,1,.012,'#a8845c',.0) for y in(.62,.66,.80)];PN.pen(lambda q:X_.zig(q,60),'#c8a478',.0014,0.,at=(0,.73),k=1/60.,asp=2.6/.8);sheet('pon',X['pon'],torn(silkmat('pon',PN,lining='#3c2a1c',**ml),.10),thick=0);sheet('rb',X['r1'],torn(plain('rib',ru,**ml),.06),thick=0)
    skinneck(b,'rio',(13,4,4));w0=plain('w0','#cfc4ac',**ml);bodice(b,w0,.004,vz=1.38,z0=1.05);bodice(b,plain('ma',gy,**ml),.012,vz=1.30,z0=1.04)
    for s_,o,st in((1,0,.5),(-1,.004,1.)):collar(b,s_,w0,.034,.010+o,vz=1.38,stop=st);collar(b,s_,plain('cl','#2c3638',**ml),.046,.018+o,vz=1.305,stop=st)
    belt(b,1.085,.120,plain('bl',ru,**ml),.032);rope=mat('rope',srgb('#c8a878'),rough=.8,bump=(200.,.6,.003))
    for z in(1.06,1.085,1.11):a=np.linspace(-pi,pi,150);tubes('rope',b.skin(a,z+.006*np.sin(a*2+z*90),.044),.0065,rope,8)
    W_=Silk(256,1024).ground((0,'#c0b498'),(1,'#a89878'));[W_.box(0,k/13,1,.012,'#7c6c50',0.) for k in range(13)];wm=silkmat('wm',W_,**ml);bracer(b,wm,None,.20,1.04,.050,.037);trousers(b,plain('trs','#3a3430',**ml),1.22)
    for q in(-1,1):H_,K_,A_=b.G[q];d=nrm(K_-A_);limb(np.linspace(A_,A_+d*.34,20),np.linspace(.048,.066,20),wm);shoe(b,q,mat('shoe%d'%q,srgb('#8c6c44'),rough=.85,bump=(180.,.8,.004)))
    sk=mat('sk',lin(WHO['rio'][2])*.95,rough=.5,sss=.2);h1,g1=grab(b,1,(.15,-.35,-1),(-.2,-.9,-.2));hands('rio',{'r':handat(b,-1,(.55,-.5,.65),(.2,-.3,1)),'l':h1},sk);forearm(b,'rio')
    # a great blade bound in cloth over the back
    ax=nrm(V(-.62,.0,-1.));p0=V(.30,.26,1.62);s=Sw();w=I((0,.05),(.06,.066),(.75,.092),(.88,.088),(1,.004));s.blade(1.38,w,w,.022,lambda u:0*u,lambda u,x:mixc(np.tile(srgb('#8a7a60'),(len(u),1)),srgb('#d0c4a8'),ss(.0,.5,np.abs(((u*26+x*.55)%1)-.5)*2)),lambda u,x:np.zeros((len(u),3)),0,n=420,k=21,bev=.8,smooth=True);grip(s,.34,.018,srgb('#2a1c14'),srgb(ru),srgb('#8a8c90'),z=-.03);s.lathe([(.02,.03),(.0,.055),(-.012,.055),(-.03,.026)],1,srgb('#5c5e64'),flat=.6);t=np.linspace(0,tau,30);s.tube(np.column_stack([np.sin(t)*.032,0*t,-.41-np.cos(t)*.032]),.007,1,srgb('#8a8c90'));place(s.data('great',smat(mat('cloth_',attr='col',rough=.9))),frame(p0,ax,(1,0,-.6)),1.)
    # the gourd
    s=Sw();s.lathe([(-.075,.0),(-.070,.030),(-.045,.052),(-.015,.050),(.010,.028),(.022,.024),(.040,.034),(.060,.030),(.078,.012),(.095,.009),(.100,.0)],2,srgb('#a8662c'),k=36);s.lathe([(.090,.011),(.104,.012),(.110,.0)],2,srgb(ru));s.tube([(np.cos(a)*.026,np.sin(a)*.026,.022) for a in np.linspace(0,tau,24)],.004,2,srgb('#c02020'));go=s.data('gourd',smat());gp=b.skin(np.array(-.85),np.array(.95),.135);place(go,frame(gp,(.15,0,1)),1.15);tubes('gc',np.array([gp+V(0,0,.03),gp+V(.03,.05,.10),b.skin(np.array(-.8),np.array(1.075),.045)]),.004,mat('gcm',srgb('#c02020'),rough=.6),6)
    Y=(13,4,4);H=HL(b,*Y);head('rio',b.head,rot(*Y)@RN,cut=b.cut);lm=lockmat(lin(WHO['rio'][3]),lin(WHO['rio'][4]));longhair(H,lm,52,.72,V(-.40,.14,0),1.15)
    hat=V(0,.045,.315);tl_=np.array(M.Euler((math.radians(-16),math.radians(5),0)).to_matrix());HT=lambda P:H((np.asarray(P)@tl_.T)+hat);n=150;L=[];rr=np.random.default_rng(4);hh=lambda u:.175*np.clip(1-np.asarray(u),0,1)**1.15-.012*u
    for k in range(n):a=k*tau/n;u=np.linspace(.02,1+rr.uniform(-.01,.035),22);L.append(HT(np.column_stack([np.cos(a)*u*.335,np.sin(a)*u*.335,hh(u)+.0025*(k%2)])))
    tubes('straw',np.array(L),np.linspace(.0022,.0062,22),mat('straw',srgb('#c89a54'),rough=.75,sheen=.2),6);ho=np.linspace(0,tau,140);m2=mat('straw2',srgb('#8c6430'),rough=.8)
    for u in(.20,.38,.56,.74,.90,.985):tubes('hoop',HT(np.column_stack([np.cos(ho)*u*.335,np.sin(ho)*u*.335,hh(u)*np.ones(140)+.006])),.0036 if u<.98 else .0075,m2,6)
    n_=60;u=np.linspace(.0,.99,24);a=np.linspace(0,tau,n_,endpoint=False);UN=np.stack([np.cos(a)[:,None]*u*.33,np.sin(a)[:,None]*u*.33,np.tile(hh(u)-.008,(n_,1))],-1);sheet('under',HT(UN.reshape(-1,3)).reshape(UN.shape),mat('un',srgb('#5c4020'),rough=.9),closed=True,smooth=0);limb(HT(np.column_stack([np.cos(ho)*.115,np.sin(ho)*.115,np.full(140,.128)])),.010,plain('hb',ru,**ml))
    for q in(-1,1):tubes('st',H(np.array([V(q*.135,-.02,.24),V(q*.108,-.05,.12),V(q*.045,-.085,.030),V(0,-.090,.012)])),.0028,mat('stt',srgb(ru),rough=.6),6)
    lightset((1,.92,.80),(.70,.80,.95),1.05,1.1)
DT=dict(sword=[(.0,1.74,.52),(.0,1.14,.50),(.22,.42,.52)],demon=[(.0,1.76,.60),(.0,1.16,.52),(-.12,.36,.56)],lotus=[(.0,1.78,.52),(.05,1.26,.50),(.12,.30,.56)],phoenix=[(.0,1.78,.52),(.0,1.14,.48),(.42,.62,.60)],shadow=[(.0,1.72,.52),(-.05,1.24,.50),(.26,.72,.62)],general=[(.0,1.78,.58),(.0,1.24,.58),(-.26,.78,.50)],miao=[(.0,1.80,.62),(.0,1.32,.50),(.0,.66,.56)],wander=[(.02,1.80,.66),(-.02,1.16,.54),(-.10,.60,.60)])
def details(k):
    s=scene();s.render.resolution_x,s.render.resolution_y=int(400*Q),int(540*Q);s.cycles.samples=36
    for i,(x,z,h) in enumerate(DT[k]):camera((x,0,z),(x*.6,-8.2,z+.10),2*math.degrees(math.atan(h/2/8.2)));s.render.film_transparent=True;shot('/tmp/dr_%s_d%d.png'%(k,i))
D=dict(sword=d_sword,demon=d_demon,lotus=d_lotus,phoenix=d_phoenix,shadow=d_shadow,general=d_general,miao=d_miao,wander=d_wander)
if __name__=='__main__':
    import time,traceback
    for k in sys.argv[2].split(','):
        t=time.time()
        try:D[k]();saveraw(k);details(k)
        except Exception:traceback.print_exc()
        print(k,round(time.time()-t),flush=True)
