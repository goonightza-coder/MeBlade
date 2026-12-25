"""python3 monsters.py <out> [names]: every foe and lord of the dungeons. See mon.py."""
from mon import *
import slim,traceback
def near(base,met,edge,wear,glow,e,deep):
    r=[round(float(x),4) for x in [*base,met,*edge,wear,*glow,e,*deep,0]];a=np.array(r)
    for i,q in enumerate(slim.NEW): # nobody could tell these apart
        q=np.array(q)
        if (np.abs(q[:3]-a[:3])<.004+.09*a[:3]).all() and abs(q[3]-a[3])<.2 and (np.abs(q[4:7]-a[4:7])<.02+.22*a[4:7]).all() and abs(q[7]-a[7])<.25 and (np.abs(q[8:12]-a[8:12])<.03+.1*np.abs(a[8:12])).all() and ((q[0]<-.4)==(a[0]<-.4)):return i
    slim.NEW.append(r);return len(slim.NEW)-1
import mon;mon.row=near;slim.row=near;M=lambda *a,**k:mon.M(*a,**k)
F_=(9000,4400,2000,900);B_=(15000,7000,3200,1300)
def hang(g,f,rec=None,S=1.,turn=0.,down=0.,bone='weapon'):
    x=np.eye(4);x[:3,:3]=rot((0,1,0),turn)*S;x[1,3]=-down;g.take(WD+f+'.bin',rec,bone,x)
# ================================================================ the empty station
def rider():
    """a passenger who never got off: long, bent, with a hollow where the face was, still holding the strap"""
    g=person();J=g.J;sk=M('1b2230',0,'5c7aa8',.8);ds=M('0c0f18',0,'3a4a6c',.5);cl=M('2a3a5c',0,'7fa0d8',.7);gl=M('2060a0',0,None,0,'58c8ff',2.2);st=M('8c98a8',.8,'e8f0ff',.6)
    for s in'rl':J['wr'+s]=J['wr'+s]+nz(J['wr'+s]-J['el'+s])*.05
    hc=J['hc']+A(0,.05,-.05)
    f=lambda p:cut(smin(.045,body(J,p,.80,.72,.66,.72,shw=.92),cap(p,J['nec']+A(0,0,-.01),hc-A(0,.06,-.02),.034,.034),ell(p,hc,(.078,.150,.092))),ell(p,hc+A(0,-.015,-.115),(.050,.098,.075)),.02)-.0045*np.maximum(noise(p,32,2),0)*(p[...,1]>.4)
    face_=lambda P,N:np.where(((P-(hc+A(0,-.015,-.115)))/A(.056,.104,.080)*((P-(hc+A(0,-.015,-.115)))/A(.056,.104,.080))).sum(1)<1.05,ds,sk)
    g.sdf(f,(-.62,-.0,-.45),(.62,1.95,.22),.0125,face_,(.03,ALL))
    for i,y in enumerate((.040,.004,-.034)):g.sdf(lambda p:ell(p,hc+A(0,y,-.052),(.028-.004*i,.0075,.010)),hc+A(-.05,y-.03,-.09),hc+A(.05,y+.03,-.02),.006,gl,'head',0)
    fingers(g,'r',sk,.20,.012,claw=ds);fingers(g,'l',sk,.22,.012,claw=ds)
    # what is left of a suit
    c=J['che'];g.sdf(lambda p:np.maximum(np.abs(smin(.05,body(J,p,.80,.72,.66,.72,shw=.92))-.020)-.007,np.maximum(p[...,1]-1.44+.05*noise(p,14,4),np.maximum(-(p[...,1]-1.02)+.06*noise(p,20,5),.045+.28*(p[...,1]-1.05)-np.abs(p[...,0])*(p[...,2]<-.03)*1-9*(p[...,2]>-.03)))),(-.38,.92,-.28),(.38,1.52,.22),.0125,cl,(.03,['chest','pelvis','ua_r','ua_l']))
    rags(g,cl,1.06,.45,.135,.27,12,3,.45,z=.0)
    g.tube([c+A(.0,.27,-.13),c+A(.012,.15,-.15),c+A(-.01,.02,-.155),c+A(.02,-.12,-.150)],[.016,.022,.026,.003],M('6a1c34',0,'c04868',.6),'chest',5,.35)
    # straps of the last train hang from its back like a halo
    for i in range(5):
        a=(i-2)*.36;p0=c+A(.10*np.sin(a),.27,.08);d=A(np.sin(a)*.8,.95*np.cos(a),.42);q=[p0]
        for k in range(9):q.append(q[-1]+nz(d+A(0,-.12*k,.05*k))*.048)
        g.tube(q,.0095,ds,'chest',4,.4);ring(g,np.array(q[-1])+A(0,-.052,.0),.045,.0085,st,'chest',ax=(np.cos(a),0,np.sin(a)),sides=5,seg=14)
    g.save('rider',F_,1.10)
def cap_(g,c,mat,band,vis,badge,S=1.,tilt=.12):
    R=rot((1,0,0),tilt)
    g.sdf(lambda p:smin(.02*S,ell(p,c+A(0,.115,.01)*S,(.118*S,.040*S,.120*S),R),ell(p,c+A(0,.150,-.012)*S,(.150*S,.030*S,.150*S),R)),c+A(-.17,.05,-.20)*S,c+A(.17,.22,.20)*S,.010*S,mat,'head')
    t=np.arange(24)*2*np.pi/24;P=np.stack([np.stack([np.sin(t)*r,0*t+y,-np.cos(t)*r],-1) for r,y in((.108,.085),(.114,.088),(.114,.118),(.108,.121))])*S@R.T+c;g.grid(P,band,'head')
    u,v=np.meshgrid(np.linspace(-1.05,1.05,13),np.linspace(0,1,4));P=np.stack([np.sin(u)*(.108+.075*v*np.cos(u*.9)),.092-.040*v-.012*v*v,-np.cos(u)*(.108+.075*v*np.cos(u*.9))],-1)*S@R.T+c;g.grid(P,vis,'head',closed=False,g=np.where(v>.9,.8,0.),inside=c+A(0,-.4,0));g.grid(P-A(0,.004,0),vis,'head',closed=False,inside=c+A(0,.5,0))
    g.shard(c+R@(A(0,.103,-.114)*S),.020*S,.052*S,R@A(0,1,-.15),badge,'head',5)
def ticket():
    g=person('o_m_coat_swift');c=g.J['hc'];navy=dye(.62,.9,1.0,mix=('24365e',.55));w=M('e6e4da',.1,'ffffff',.5);gl=M('2060a0',0,None,0,'58c8ff',2.4);dk=M('0c0f18',0,'3a4a6c',.5);br=M('b08a3c',.9,'ffe0a0',.7);na=M('1c2a4e',0,'6c8cd0',.7)
    g.take(WD+'o_m_coat_swift.bin',navy)
    g.sdf(lambda p:smin(.02,ell(p,c,(.080,.120,.098)),cap(p,g.J['nec']-A(0,.03,0),c,.045)),c-A(.12,.26,.13),c+A(.12,.15,.13),.011,dk,'head')
    g.sdf(lambda p:np.maximum(np.abs(ell(p,c+A(0,-.006,-.004),(.084,.118,.108)))-.005,np.maximum(p[...,2]-c[2]+.035,-(np.maximum(np.abs(p[...,0]-c[0])-.0075,np.abs(p[...,1]-c[1]+.01)-.070)))),c-A(.11,.14,.14),c+A(.11,.14,.02),.0065,w,'head',1.2)
    g.sdf(lambda p:box(p,c+A(0,-.010,-.098),(.006,.066,.006),.004),c+A(-.03,-.10,-.13),c+A(.03,.08,-.07),.006,gl,'head',0)
    cap_(g,c,na,dk,dk,br);hang(g,'w_dagger_l',dye(.6,.6,1.,glow='58c8ff'),1.25);
    # the ticket punch in the left hand
    st=M('8c98a8',.8,'e8f0ff',.6);h=g.J['hdl'];B=g.B['hd_l'];y=nz(B[:3,1]);z=nz(B[:3,2])
    for sg in(1,-1):g.tube([h-y*.09+z*sg*.030,h+z*sg*.016,h+y*.08+z*sg*.012,h+y*.17+z*sg*.034,h+y*.27+z*sg*.012],[.011,.012,.015,.020,.006],st,'hd_l',6,.6)
    ring(g,h+y*.215,.030,.007,gl,'hd_l',ax=B[:3,0],sides=5,seg=12)
    g.save('ticket',F_,1.06)
def b_station():
    """the master of the last train: a clock for a face, the signal he guards for an axe"""
    g=person('o_m_coat_tank');J=g.J;c=J['hc']+A(0,.050,-.02);na=dye(.625,1.,.85,mix=('1c2a52',.5));g.take(WD+'o_m_coat_tank.bin',na)
    iv=M('e8dfc4',.0,'fff8e0',.5);br=M('a8803a',.95,'ffe2a0',.9);dk=M('0b0d16',.4,'4a5c88',.6);gl=M('2060a0',0,None,0,'58c8ff',2.6);rd=M('a01818',0,None,0,'ff3020',2.8);gr=M('20a040',0,None,0,'30ff80',2.2);st=M('3c4660',.8,'c8d8ff',.9);nv=M('16203e',0,'5c7cc8',.8)
    g.tube([J['nec']-A(0,.05,.0),J['nec']+A(0,.05,-.02),c],.050,dk,{'chest':.4,'head':.6},10)
    g.tube([c+A(0,0,.10),c+A(0,0,.085),c+A(0,0,-.055),c+A(0,0,-.072)],[.10,.150,.160,.150],br,'head',30);g.tube([c+A(0,0,-.060),c+A(0,0,-.0761)],[.139,.139],iv,'head',30);
    t=np.arange(26)*2*np.pi/25;g.grid(np.stack([np.stack([np.cos(t[:25])*r,np.sin(t[:25])*r,0*t[:25]-.0762],-1)+c for r in(.139,.002)]),iv,'head',inside=c+A(0,0,.1))
    for i in range(12):a=i*np.pi/6;d=A(np.sin(a),np.cos(a),0);q=.118;g.hull(c+A(0,0,-.079)+d*q+np.array([[x,y,z] for x in(-.004,.004) for y in(-.012 if i%3==0 else -.006,.012 if i%3==0 else .006) for z in(-.003,.003)])@rot((0,0,1),-a).T,dk,'head')
    for a,L,w_ in((-.52,.100,.010),(2.62,.070,.013),):d=A(np.sin(a),np.cos(a),0);n=A(d[1],-d[0],0);g.hull(np.array([c+A(0,0,-.084)-d*.02+n*w_*.8,c+A(0,0,-.084)-d*.02-n*w_*.8,c+A(0,0,-.084)+d*L*.75+n*w_,c+A(0,0,-.084)+d*L*.75-n*w_,c+A(0,0,-.084)+d*L,c+A(0,0,-.090)]),gl,'head')
    for sg in(1,-1):ring(g,c+A(sg*.055,.034,-.082),.022,.006,rd,'head',sides=5,seg=14)
    cap_(g,c+A(0,.075,.035),nv,br,dk,br,1.22,-.10)
    # signal lamps on the shoulders, rails across the back
    for s,sg,m in(('r',1,rd),('l',-1,gr)):
        p=J['sh'+s]+A(sg*.055,.110,.0);g.tube([p-A(0,.07,0),p-A(0,.06,0),p+A(0,.06,0),p+A(0,.075,0),p+A(0,.12,0)],[.052,.060,.060,.072,.012],dk,{'ua_'+s:.35,'chest':.65},10)
        for q in(A(sg,0,0),A(0,0,-1)):g.tube([p+q*.050,p+q*.074,p+q*.080],[.036,.040,.002],m,{'ua_'+s:.35,'chest':.65},10);ring(g,p+q*.068,.043,.007,br,{'ua_'+s:.35,'chest':.65},ax=q,sides=5,seg=14)
    ch=J['che']
    for i in range(7):
        a=(i-3)*.40;d=A(np.sin(a),np.cos(a),.0);p=ch+A(0,.20,.150);n=A(d[1],-d[0],0);L=.62-.07*abs(i-3);g.hull(np.array([p+n*x+d*y+A(0,0,z) for x,y in((-.020,.08),(.020,.08),(-.028,L*.8),(.028,L*.8),(0,L)) for z in(-.010,.010)]),st if i%2 else nv,'chest',.55);g.shard(p+d*(L-.10)+A(0,0,-.014),.014,.06,d,gl,'chest',4)
    g.tube([ch+A(0,.10,.16),ch+A(0,.30,.16)],[.07,.07],br,'chest',10,.5)
    # the signal: a long pole, a round blade with a lamp in its heart
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3]
    g.tube([T(0,y,0) for y in(-.55,-.2,.3,.95)],.0165,st,'weapon',8);g.tube([T(0,y,0) for y in(-.60,-.55,-.52)],[.004,.030,.018],br,'weapon',8)
    q=lambda p:(p-B[:3,3])@np.linalg.inv(B[:3,:3]).T
    def ax(p):l=q(p)-A(0,.92,0);r=np.linalg.norm(l[...,:2],axis=-1);an=np.arctan2(l[...,0],l[...,1]);R=.235+.022*np.cos(an*8);return np.maximum(np.maximum(r-R,.120-r),np.abs(l[...,2])-np.maximum(.020*(R+.004-r)/.09,.001)-.0008)
    pts=np.array([T(x,y,z) for x in(-.28,.28) for y in(.64,1.2) for z in(-.06,.06)]);g.sdf(ax,pts.min(0),pts.max(0),.0085,lambda P,N:np.where(np.linalg.norm((q(P)-A(0,.92,0))[:,:2],axis=1)>.215,gl,st),'weapon',.4)
    z=B[:3,2];ring(g,T(0,.92,0),.112,.020,br,'weapon',ax=z,sides=6,seg=24);g.sdf(lambda p:ell(p,T(0,.92,0),(.085,.085,.050),np.stack([nz(B[:3,0]),nz(B[:3,1]),nz(B[:3,2])],1)),T(0,.92,0)-.12,T(0,.92,0)+.12,.014,rd,'weapon',0);g.shard(T(0,1.13,0),.030,.26,B[:3,1],st,'weapon',4,g=.5)
    g.save('b_station',B_,1.75)
# ================================================================ the fairy-tale town
def puppet():
    """a doll that was never put back in its box"""
    g=person();J=g.J;wd=M('7c5638',0,'c89c6c',.8);w2=M('4c3020',0,'94683c',.7);rd=M('48143c',0,'b0508c',.7);iv=M('d8ccc0',0,'ffffff',.4);dk=M('1a1016',0,'6c4860',.5);go=M('c89c40',.8,'fff0b0',.8);pk=M('c02878',0,None,0,'ff50b0',2.0)
    gr=lambda P:.86+.14*np.sin(P[:,1]*160+6*noise(P,9,1))
    def part(a,b,ra,rb,m,w):lo=np.minimum(a,b)-max(ra,rb)-.02;hi=np.maximum(a,b)+max(ra,rb)+.02;g.sdf(lambda p:cap(p,a,b,ra,rb),lo,hi,.0105,m,w,tint=gr)
    c=J['che'];pe=J['pel']
    g.sdf(lambda p:smin(.03,ell(p,c+A(0,.18,0),(.150,.150,.105)),cap(p,c+A(0,.04,0),c+A(0,.10,0),.085,.10)),c-A(.2,.1,.15),c+A(.2,.38,.15),.0115,rd,'chest');part(c-A(0,.05,0),c+A(0,.02,0),.058,.058,w2,'chest');part(pe-A(0,.03,0),pe+A(0,.03,0),.115,.095,rd,'pelvis')
    for s,sg in(('r',1),('l',-1)):
        L=lambda a,b,k:a+(b-a)*k
        for a,b,ra,rb,bn in((J['sh'+s],J['el'+s],.040,.032,'ua_'),(J['el'+s],J['wr'+s],.036,.026,'fa_'),(J['hp'+s],J['kn'+s],.060,.042,'th_'),(J['kn'+s],J['an'+s],.046,.032,'sn_')):part(L(a,b,.18),L(a,b,.84),ra,rb,wd,bn+s)
        for p,r,bn in((J['sh'+s],.052,'ua_'),(J['el'+s],.042,'fa_'),(J['wr'+s],.032,'hd_'),(J['hp'+s],.068,'th_'),(J['kn'+s],.050,'sn_'),(J['an'+s],.040,'ft_')):part(p,p+A(0,.001,0),r,r,go if bn in('ua_','th_') else w2,bn+s)
        g.sdf(lambda p:smin(.02,cap(p,J['an'+s]+A(0,-.03,.02),J['to'+s]+A(0,0,-.03),.045,.036),ell(p,J['to'+s]+A(0,.03,-.06),(.022,.022,.022))),J['an'+s]-A(.08,.09,.30),J['an'+s]+A(.08,.05,.10),.0115,dk,'ft_'+s);fingers(g,s,wd,.10,.012,claw=w2)
    h=J['hc']+A(0,.02,0);g.sdf(lambda p:smin(.02,ell(p,h,(.105,.125,.110)),cap(p,h+A(0,-.01,-.105),h+A(0,-.02,-.215),.017,.012)),h-A(.14,.16,.26),h+A(.14,.16,.14),.0095,iv,'head',tint=gr);part(J['nec']-A(0,.02,0),h-A(0,.10,0),.034,.034,w2,'head')
    for sg in(1,-1):
        p=h+A(sg*.046,.022,-.094);ring(g,p,.026,.0075,dk,'head',ax=(sg*.35,0,-1));g.sdf(lambda q:ell(q,p,(.021,.021,.010),face((sg*.35,0,-1))@rot((1,0,0),np.pi/2)),p-.03,p+.03,.0055,pk,'head',0)
        g.tube([h+A(sg*.058,-.030,-.094),h+A(sg*.056,-.085,-.074)],.0042,rd,'head',4)
    t=np.linspace(-1,1,11);g.tube(np.stack([h[0]+t*.055,h[1]-.062+.020*t**2,h[2]-np.sqrt(1-(t*.055/.105)**2)*.092],-1),.0052,dk,'head',5)
    for x in t[1::2]:g.tube([h+A(x*.055,-.050+.02*x*x,-.094),h+A(x*.055,-.074+.02*x*x,-.086)],.0032,dk,'head',4)
    # a crooked hat, a collar of points, the key in the back
    q=[h+A(0,.075,.01),h+A(0,.10,.01),h+A(.01,.20,.02),h+A(.05,.30,.05),h+A(.13,.36,.09),h+A(.20,.33,.12)];g.tube(q,[.112,.100,.068,.042,.022,.010],rd,'head',10);ring(g,h+A(0,.085,.01),.112,.017,go,'head',ax=(0,1,0),seg=22);g.sdf(lambda p:ell(p,q[-1],(.026,.026,.026)),q[-1]-.04,q[-1]+.04,.010,go,'head')
    for i in range(10):a=i*2*np.pi/10;d=A(np.sin(a),0,-np.cos(a));p=c+A(0,.335,0);g.hull(np.array([p+d*.05+rot((0,1,0),.32)@d*.02,p+d*.05+rot((0,1,0),-.32)@d*.02,p+d*.12+np.cross(d,[0,1,0])*.034-A(0,.005,0),p+d*.12-np.cross(d,[0,1,0])*.034-A(0,.005,0),p+d*.205-A(0,.052,0),p+d*.12+A(0,.012,0)]),iv if i%2 else go,'chest')
    k=c+A(0,.18,.10);g.tube([k,k+A(0,0,.13)],.013,go,'chest',7)
    for sg in(1,-1):ring(g,k+A(sg*.048,0,.155),.042,.012,go,'chest',seg=18)
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3];st=M('9aa4b8',.95,'ffffff',.6);g.tube([T(0,y,0) for y in(-.16,-.15,.0,.5,.88,.98)],[.004,.019,.019,.016,.009,.001],st,'weapon',7);ring(g,T(0,-.17,0),.030,.0095,st,'weapon',ax=B[:3,2],seg=16);y=np.linspace(0,1,22);g.tube([T(.03*np.sin(v*26),-.17+v*.32,.03*np.cos(v*26)) for v in y],.0055,rd,'weapon',4)
    g.save('puppet',F_,1.0)
def bramble():
    """bones that the roses have taken over"""
    g=person('skel');J=g.J;g.take(WD+'skel.bin',dye(.08,.55,.62));v1=M('2a3a24',0,'6c8c50',.6);th=M('6c5a3c',0,'d8c090',.5);r1=M('a01840',0,'ff7090',.8);r2=M('6c0c2c',0,'d84068',.8);pk=M('c02878',0,None,0,'ff50b0',2.2);c=J['che'];lf=M('1c3420',0,'5c8848',.6)
    for k,(ph,sg) in enumerate(((0,1),(2.1,-1),(4.2,1))):
        t=np.linspace(0,1,40);a=ph+sg*t*11;R=.135+.030*np.sin(t*9+k);vine(g,np.stack([np.sin(a)*R*1.1,c[1]-.16+t*.52,c[2]+.03-np.cos(a)*R*.85],-1),.0135-.004*t,v1,th,lambda P:g.W((.05,['chest','pelvis']),P),k,.06)
    for s in'rl':
        for a,b,bn,r in((J['sh'+s],J['el'+s],'ua_',.040),(J['el'+s],J['wr'+s],'fa_',.036),(J['hp'+s],J['kn'+s],'th_',.052),(J['kn'+s],J['an'+s],'sn_',.044)):
            t=np.linspace(0,1,20);d=nz(b-a);F=face(d);an=t*13+len(bn);vine(g,a+(b-a)*t[:,None]+(np.cos(an)[:,None]*F[:,0]+np.sin(an)[:,None]*F[:,2])*r,.0095,v1,th,bn+s,3,.07,.024)
        rose(g,J['sh'+s]+A((1 if s=='r' else -1)*.03,.065,0),A((1 if s=='r' else -1)*.6,1,-.2),.075,r1,r2,{'chest':.6,'ua_'+s:.4},5)
    h=J['hc'];rose(g,h+A(.045,.020,-.095),A(.35,.1,-1),.060,r1,r2,'head',2);g.sdf(lambda p:ell(p,h+A(-.034,.012,-.080),(.016,.013,.012)),h+A(-.07,-.02,-.11),h+A(.0,.05,-.05),.006,pk,'head',0)
    rose(g,c+A(0,.17,-.02),A(0,.3,-1),.085,r1,r2,'chest',7);g.sdf(lambda p:ell(p,c+A(0,.17,-.045),(.022,.022,.022)),c+A(-.04,.13,-.09),c+A(.04,.21,-.01),.009,pk,'chest',0)
    for i in range(9):a=(i-4)*.42;d=A(np.sin(a)*.8,1,-.1+.5*np.cos(a)*-.3);g.horn(h+A(np.sin(a)*.078,.075,-np.cos(a)*.055+.0),d,(np.sin(a)*.5,.3,.3),.16-.02*abs(i-4),.012,v1 if i%2 else th,'head',8,5)
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3]
    for k in range(3):t=np.linspace(0,1,26);a=k*2.1+t*9;vine(g,[T(.020*np.sin(q)*(1-v*.7),-.14+v*1.02,.020*np.cos(q)*(1-v*.7)) for q,v in zip(a,t)],.013*(1-t*.8)+.001,v1 if k else th,th,'weapon',k,.08,.045)
    rose(g,T(0,.10,0),B[:3,2],.05,r1,r2,'weapon',9)
    rags(g,lf,1.04,.62,.115,.20,8,5,.4);g.save('bramble',F_,1.03)
def b_tale():
    """the queen of the black roses: a face of porcelain that weeps, thorns for wings"""
    g=person('o_f_mage_n');J=g.J;c=J['hc']+A(0,.02,.0)
    g.take(WD+'o_f_mage_n.bin',dye(lambda h,s,v:.94 if v>.16 else .90,1.,.55,mix=('5c1030',.55),glow='ff50a0'),keep=lambda q,R:~((q['P'][:,1]>J['nec'][1]+.03)&(np.abs(q['P'][:,0])<.32)))
    iv=M('f0e8ea',0,'ffffff',.3);bk=M('160a14',.2,'8c3060',.8);v1=M('241420',.1,'9c4470',.7);th=M('c8a860',.9,'fff0c0',.8);r1=M('6c0c24',0,'ff5078',.8);r2=M('1c0812',0,'b02c58',.9);pk=M('c02878',0,None,0,'ff50b0',2.4);ha=M('1c1018',0,'70304c',.5);lip=M('8c1030',0)
    g.sdf(lambda p:smin(.015,ell(p,c,(.079,.112,.095)),cap(p,c+A(0,-.075,-.055),c+A(0,-.100,-.064),.036,.020),cap(p,c+A(0,.012,-.090),c+A(0,-.024,-.107),.007,.011),cap(p,J['nec']-A(0,.04,-.01),c-A(0,.06,-.01),.038)),c-A(.11,.26,.14),c+A(.11,.14,.12),.0075,iv,'head',.4)
    for sg in(1,-1):
        t=np.linspace(0,1,9);P=np.stack([sg*(.014+.046*t),.006+.010*np.sin(t*3.1)*-1+.010*t,0*t],-1);P[:,2]=-np.sqrt(np.maximum(0,1-(P[:,0]/.079)**2-(P[:,1]/.112)**2))*.095-.001;g.tube(c+P,.0060*np.sin(np.linspace(.3,2.9,9))+.001,pk,'head',5);g.tube(c+P+A(0,.010,0),.0035,bk,'head',4)
        t=np.linspace(0,1,7);P=np.stack([sg*(.036+.004*t),-.010-.085*t,0*t],-1);P[:,2]=-np.sqrt(np.maximum(0,1-(P[:,0]/.079)**2-(P[:,1]/.120)**2))*.095-.0015;g.tube(c+P,.0045*(1-t*.7),r1,'head',4)
    g.tube([c+A(-.020,-.058,-.0835),c+A(0,-.056,-.0925),c+A(.020,-.058,-.0835)],[.002,.0075,.002],lip,'head',5)
    # hair falls long and dark
    r=np.random.default_rng(4)
    for i in range(30):
        a=np.pi+(i/29-.5)*4.3;p=c+A(np.sin(a)*.060,.085,-np.cos(a)*.070+.005);d=A(np.sin(a),.25,-np.cos(a));q=[p]
        for k in range(12):v=nz(d*(1-k/12)**2+A(np.sin(a)*.12+.05*np.sin(k*.9+i),-1.2*min(1,k/3.5),.22*(k<9)-np.cos(a)*.1));q.append(q[-1]+v*(.055+.012*(i%3)))
        g.tube(q,.020*np.sin(np.linspace(.5,3.05,13))**.8,ha,lambda P:np.clip(1-(J['nec'][1]+.06-P[:,1])/.25,0,1)[:,None]*g.W('head',P)+(1-np.clip(1-(J['nec'][1]+.06-P[:,1])/.25,0,1))[:,None]*g.W('chest',P),4,.45,tint=r.uniform(.8,1.1))
    for i in range(13):
        a=(i-6)*.30;k=1-abs(i-6)/8;d=A(np.sin(a)*.75,1,-np.cos(a)*.15+.1);g.horn(c+A(np.sin(a)*.082,.088,-np.cos(a)*.070+.005),d,(-np.sin(a)*.5,.5,0),.10+.22*k**1.5*(1 if i%2==0 else .55),.012,th if i%2==0 else v1,'head',10,5)
    for a in(-1.15,-.55,0,.55,1.15):rose(g,c+A(np.sin(a)*.093,.086,-np.cos(a)*.086),A(np.sin(a),.45,-np.cos(a)),.040 if a else .052,r1,r2,'head',int(a*9)+20)
    ch=J['che']
    # a collar like an open flower
    for i in range(15):
        a=np.pi+(i-7)*.27;d=A(np.sin(a),0,-np.cos(a));u,v=np.meshgrid(np.linspace(-1,1,5),np.linspace(0,1,7));s_=np.cross(d,[0,1,0]);wv=.052*np.sin(np.pi*np.clip(v*.80+.2,0,1))**.8;L=.30-.05*abs(i-7)/7;P=ch+A(0,.30,.0)+d*(.085+.16*v[...,None]**1.4*1)+A(0,1,0)*(L*v**.9)[...,None]+s_*(u*wv)[...,None]+d*(.018*u**2)[...,None];g.grid(P,r2 if i%2 else r1,'chest',closed=False,g=np.where((v>.95)|(np.abs(u)>.9),.75,0),inside=ch+A(0,.35,0))
    for sg in(1,-1):
        for i in range(6):
            k=i/5;a=.35+k*1.75;p=ch+A(sg*.05,.20-.03*i,.13);d=A(sg*np.sin(a),np.cos(a),.35);t=np.linspace(0,1,22);L=.95-.30*k;w=.05*np.sin(t*9+i);Q=p+d*(t*L)[:,None]+A(0,-1,0)*(.30*t**2*L*np.sin(a))[:,None]+np.cross(d,[0,0,1])*w[:,None]*t[:,None];vine(g,Q,.022*(1-t)**.7+.003,v1,th,'chest',i+7*(sg>0),.075,.055)
            if i%2==0:rose(g,Q[12],d+A(0,.2,-.8),.070,r1,r2,'chest',i+3)
            g.shard(Q[-1]-d*.03,.013,.13,d-A(0,.35*np.sin(a),0),pk,'chest',4,seed=i)
    hang(g,'w_scythe',dye(.93,1.,.8,glow='ff50a0'),1.12);g.save('b_tale',B_,1.62)
# ================================================================ the giant forest
def bark(P):return .80+.2*np.abs(np.sin(np.arctan2(P[:,0]%.2-.1,P[:,2]%.2-.1)*3+5*noise(P*[1,.25,1],14,3)))
def ent(big=False):
    g=person();J=g.J;b1=M('5a4430',0,'b09468',.9);b2=M('32261c',0,'7c6444',.7);ms=M('34541f',0,'8cb84c',.8);m2=M('1e3419',0,'5c8038',.7);gl=M('30a040',0,None,0,'70ff70',2.4);c=J['che'];h=J['hc'];k=1.35 if big else 1.
    gro=lambda p:.011*np.abs(np.sin((p[...,0]*34+p[...,2]*27)+3.2*noise(p*A(1,.28,1),13,5)))+.012*noise(p,17,6)
    def f(p):
        d=smin(.07,body(J,p,1.08*k,1.02*k,.98*k,1.12*k,shw=1.12),cap(p,c+A(-.10,.30,.06),c+A(.10,.30,.06),.10*k))
        if not big:d=smin(.05,d,ell(p,h+A(0,.02,.0),(.095,.150,.100)),cap(p,h+A(.02,.12,.02),h+A(.06,.26,.04),.055,.030))
        for s in'rl':
            for i in range(5):a=i*1.257+.4;d=smin(.03,d,cap(p,J['an'+s]+A(0,-.01,0),J['an'+s]+A(np.sin(a)*.17,-.055,-np.cos(a)*.19-.03),.040*k,.012))
        return d-gro(p)
    dark=lambda P,N:np.where(noise(P,11,8)+.9*N[:,1]>1.05,ms,np.where(noise(P*A(1,.3,1),19,9)>.75,b2,b1))
    g.sdf(f,(-.75,-.06,-.52),(.75,2.02,.42),.0140,dark,(.035,ALL),tint=bark)
    for s in'rl':fingers(g,s,b1,.24*k,.017*k,3,.034,.55,claw=b2)
    r=np.random.default_rng(5)
    def twig(p,d,L,R,w,dep=0,n=2):
        q=g.horn(p,d,r.normal(size=3)*.5+A(0,.4,0),L,R,b1 if dep==0 else b2,w,9,6)
        if dep<2:
            for i in range(n):j=r.integers(3,7);twig(q[j],nz(d+r.normal(size=3)*.75+A(0,.25,0)),L*r.uniform(.4,.65),R*.55,w,dep+1,n)
        if dep:
            for i in range(2):
                e=r.normal(size=3);e[1]=abs(e[1]);g.sdf(lambda p_:ell(p_,q[-1]+e*.012,(.042,.026,.042))-.008*noise(p_,60,int(r.integers(99)) if False else 3),q[-1]-.075,q[-1]+.085,.019,ms if i else m2,w)
    if not big:
        for sg in(1,-1):
            p=h+A(sg*.036,.008,-.092);g.sdf(lambda q:ell(q,p,(.020,.014,.014),rot((0,0,1),sg*.5)),p-.04,p+.04,.007,gl,'head',0)
        g.tube([h+A(-.045,-.075,-.088),h+A(-.018,-.062,-.105),h+A(.004,-.078,-.108),h+A(.03,-.060,-.102),h+A(.05,-.074,-.084)],[.003,.008,.010,.008,.003],gl,'head',5)
        for q in(A(.35,1,.2),A(-.6,.9,.1),A(-.1,1,.5)):twig(h+A(q[0]*.10,.11,.02),nz(q),.26,.026,'head',0,2)
        for sg in(1,-1):twig(J['shr' if sg>0 else 'shl']+A(sg*.03,.07,.03),A(sg*.7,1,.25),.22,.028,{'chest':.6,('ua_r' if sg>0 else 'ua_l'):.4},0,1)
        g.save('ent',F_,1.18);return
    # ---- the lord: a stag's skull, antlers like a crown of the wood, a mane of moss
    bn=M('dcd0b0',0,'fffbe8',.8);bd=M('8c7c5c',0,'d8c89c',.6);h=h+A(0,.05,-.06);dk=M('0c120c',0)
    def sk(p):
        d=smin(.03,ell(p,h+A(0,.02,.02),(.088,.085,.105)),cap(p,h+A(0,.0,-.06),h+A(0,-.075,-.265),.058,.036),cap(p,h+A(0,-.045,-.05),h+A(0,-.115,-.235),.040,.026))
        for sg in(1,-1):d=smin(.015,d,cap(p,h+A(sg*.045,.052,-.045),h+A(sg*.088,.030,.02),.020,.018));d=cut(d,ell(p,h+A(sg*.064,.014,-.060),(.030,.024,.034)),.008);d=cut(d,ell(p,h+A(sg*.018,-.050,-.285),(.012,.016,.040)),.006)
        return d
    g.sdf(sk,h-A(.14,.18,.34),h+A(.14,.15,.17),.0085,lambda P,N:np.where(noise(P,30,2)>1.0,bd,bn),'head',1.2)
    g.sdf(lambda p:ell(p,h+A(0,.0,0),(.074,.060,.085)),h-.10,h+.10,.014,dk,'head',0)
    for sg in(1,-1):
        p=h+A(sg*.056,.012,-.062);g.sdf(lambda q:ell(q,p,(.014,.014,.014)),p-.03,p+.03,.007,gl,'head',0)
        q=g.horn(h+A(sg*.050,.080,.030),A(sg*1.0,.75,.25),(-sg*.9,1.3,-.3),.95,.034,bn,'head',16,8,.06)
        for j,L,d in((3,.24,A(sg*.1,.7,-1.)),(6,.32,A(sg*.5,1.,-.5)),(9,.30,A(sg*.9,.9,.1)),(11,.22,A(-sg*.6,1,.1)),(5,.14,A(sg*1.,-.1,.4)),(13,.13,A(sg*.7,.7,-.5))):g.horn(q[j],d,(-sg*.2,.7,0),L,.022*(1-j/22),bn,'head',9,6)
        for j in(5,8,11):
            t=np.linspace(0,1,8);g.tube(q[j]+np.stack([.02*np.sin(t*5+j),-t*.20,.01*np.cos(t*4)],-1),.010*(1-t)+.002,m2 if j%2 else ms,'head',4)
    r2=np.random.default_rng(8)
    for i in range(64):
        a=r2.uniform(0,6.28);u=r2.uniform(0,1);p=c+A(np.sin(a)*(.11+.15*u),.40-.10*u-.03*np.cos(a),-np.cos(a)*(.09+.09*u)+.01);d=A(np.sin(a)*.9,-.5-.3*u,-np.cos(a)*.7);q=[p]
        for k_ in range(6):q.append(q[-1]+nz(d+A(0,-.22*k_,0))*r2.uniform(.035,.055))
        g.tube(q,.030*np.sin(np.linspace(.45,3.0,7))**.8,ms if i%3 else m2,{'chest':.9,'head':.1},4,.45,tint=r2.uniform(.75,1.1))
    for sg in(1,-1):
        s='r' if sg>0 else 'l';W={'chest':.55,'ua_'+s:.45}
        for q in(A(sg*.8,1,-.2),A(sg*1.,.6,.3)):twig(J['sh'+s]+A(sg*.05,.09,.0),q,.34,.044,W,0,2)
    p=c+A(0,.17,-.150);g.sdf(lambda q:ell(q,p,(.045,.075,.030))-.008*noise(q,50,1),p-.10,p+.10,.011,gl,'chest',0);rags(g,m2,1.02,.40,.150,.30,12,4,.5)
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3];iv=np.linalg.inv(B[:3,:3]).T;q=lambda p:(p-B[:3,3])@iv
    def club(p):
        l=q(p);d=smin(.05,cap(l,(0,-.30,0),(.02,.45,0),.026,.050),cap(l,(.02,.45,0),(-.02,.98,.01),.075,.125));return d-.018*np.abs(noise(l*A(1,.3,1),16,4))
    P=np.array([T(x,y,z) for x in(-.2,.2) for y in(-.4,1.2) for z in(-.2,.2)]);g.sdf(club,P.min(0),P.max(0),.0165,dark,'weapon',tint=bark)
    for i in range(11):a=i*2.4;y=.62+.045*i;d=B[:3,:3]@A(np.sin(a),.25,np.cos(a));g.horn(T(.10*np.sin(a),y,.10*np.cos(a)),d,(0,.2,0),.15,.030,bn,'weapon',6,5)
    g.save('b_forest',B_,1.95)
# ================================================================ the land of ice
def b_ice():
    g=person('queen');J=g.J;ic=M('70b8e8',.3,'f0fcff',.9);id_=M('2858a0',.4,'90d0ff',.8);gl=M('60c0f0',0,None,0,'90e8ff',1.6);g.take(WD+'queen.bin',dye(.585,1.15,.62,glow='80e0ff'))
    for s,sg in(('r',1),('l',-1)):
        W={'ua_'+s:.5,'chest':.5};r=np.random.default_rng(3)
        for i in range(12):a=r.uniform(-1.2,1.2);t=r.uniform(0,1);g.shard(J['sh'+s]+A(sg*(.05+.05*t),.08-.04*t,.08*np.sin(a)),r.uniform(.022,.036),r.uniform(.18,.40)*(1.1-.4*abs(a)),A(sg*(.45+.6*t),1-.5*t,np.sin(a)*.6),[ic,id_,gl][i%3],W,5,seed=i)
        for i in range(5):g.shard(J['kn'+s]+A((i-2)*.022,.0,-.075),.018,.15-.02*abs(i-2),A((i-2)*.2,1,-.5),ic,'sn_'+s,5,seed=i)
        for i in range(5):y=-.05-.045*i;p=(g.B['fa_'+s]@A(0,y,0,1))[:3];g.shard(p+A(sg*.03,.02,0),.016,.16-.015*i,A(sg*1,.4,.3),id_ if i%2 else ic,'fa_'+s,5,seed=i)
    c=J['che']
    for i in range(16):a=i*2*np.pi/16;g.shard(J['pel']+A(np.sin(a)*.135,.05,-np.cos(a)*.115),.036,.34+.12*(i%2)+.10*(np.cos(a)<-.3),A(np.sin(a)*.42,-1,-np.cos(a)*.36),[id_,ic][i%2],{'pelvis':.7,'th_r' if np.sin(a)>0 else 'th_l':.3},5,seed=i)
    B=g.B['weapon'];T=lambda x,y,z:B[:3,:3]@A(x,y,z)+B[:3,3]
    for i,(y,L,x) in enumerate(((.10,1.35,0),(.12,.95,.045),(.12,.90,-.045),(.10,.50,.080),(.10,.46,-.080))):g.shard(T(x,y,0),.055-.010*abs(x)*10,L,B[:3,:3]@A(x*1.2,1,0),[gl,ic,ic,id_,id_][i],'weapon',4,low=.15,seed=i,g=.4)
    g.save('b_ice',B_,1.85)
# ================================================================ the temple in the desert
def wraps(P):return .74+.26*(np.abs(np.sin(P[:,1]*78+4*noise(P,7,2)+P[:,0]*22))>.28)
def mummy(lord=False):
    g=person();J=g.J;b1=M('c0a878',0,'f8e8c0',.6);b2=M('8c7448',0,'d0b888',.5);go=M('c88c28',.95,'fff0a0',.9);bl=M('1c4c80',.2,'70b8e8',.7);dk=M('140e0c',0,'5c4830',.4);gl=M('d08020',0,None,0,'ffb030',2.4);h=J['hc'];c=J['che']
    f=lambda p:smin(.045,body(J,p,.98,.95,.92,.90),cap(p,J['nec'],h-A(0,.05,0),.045),ell(p,h,(.082,.122,.100)))-.0045*np.sin(p[...,1]*78+4*noise(p,7,2)+p[...,0]*22)
    eye=lambda P,N:np.where((np.abs(P[:,1]-h[1]-.012-.10*(P[:,0]-h[0]))<.020)&(P[:,2]<h[2]-.045),dk,np.where(noise(P,13,5)>.95,b2,b1))
    g.sdf(f,(-.62,-.02,-.42),(.62,1.86,.20),.0125,eye,(.03,ALL),tint=wraps)
    for s in'rl':fingers(g,s,b1,.12,.013,claw=b2)
    for sg in(1,-1):p=h+A(sg*.032,.015,-.092);g.sdf(lambda q:ell(q,p,(.016,.010,.010)),p-.03,p+.03,.006,gl,'head',0)
    r=np.random.default_rng(2)
    for i in range(9): # loose ends
        s='rl'[i%2];b,bn=[(J['el'+s],'fa_'+s),(J['wr'+s],'fa_'+s),(J['kn'+s],'sn_'+s),(h+A(0,-.02,.09),'head'),(J['sh'+s]+A(0,0,.04),'ua_'+s)][i%5];t=np.linspace(0,1,9);d=A(r.uniform(-.4,.4),-1,.5);g.tube(b+d*(t*.30)[:,None]+np.stack([.035*np.sin(t*8+i),0*t,.02*np.cos(t*7)],-1),.020*(1-.6*t),b1 if i%2 else b2,bn,4,.16)
    # striped cloth and gold round the neck
    for k,(r0,r1,y,m) in enumerate(((.075,.115,.330,go),(.112,.150,.315,bl),(.147,.180,.290,go))):
        t=np.arange(30)*2*np.pi/30;ov=lambda q:np.stack([np.sin(t)*q*1.18,0*t,-np.cos(t)*q*.86],-1);g.grid(np.stack([c+A(0,y+.010,0)+ov(r0),c+A(0,y-.012,0)+ov(r1),c+A(0,y-.028,0)+ov(r1),c+A(0,y-.012,0)+ov(r0)]),m,'chest',g=.5)
    if not lord:
        def nem(p):q=p-h;d=np.maximum(ell(p,h+A(0,.015,.012),(.112,.140,.125)),-ell(p,h+A(0,-.03,-.10),(.074,.115,.10)));return np.maximum(d,-(q[...,1]+.11))
        g.sdf(nem,h-A(.14,.15,.15),h+A(.14,.18,.16),.0095,lambda P,N:np.where(np.sin(P[:,1]*105)>.1,bl,go),'head')
        for sg in(1,-1):u,v=np.meshgrid(np.linspace(-1,1,5),np.linspace(0,1,8));P=np.stack([h[0]+sg*(.088+.012*v)+u*.030,h[1]-.02-.24*v,h[2]-.035-.055*v-.012*(1-u*u)],-1);g.grid(P,lambda P,N:np.where(np.sin(P[:,1]*105)>.1,bl,go),{'head':.5,'chest':.5},closed=False,inside=h+A(0,-.1,.1))
        u,v=np.meshgrid(np.linspace(-1,1,7),np.linspace(0,1,8));g.grid(np.stack([u*(.085+.02*v),J['pel'][1]+.06-.46*v+0*u,-.135-.045*v-.03*(1-u*u)],-1),lambda P,N:np.where(np.abs(P[:,0])>.062,go,bl),lambda P:g.W({'pelvis':.5,'th_r':.25,'th_l':.25},P),closed=False,inside=J['pel']);ring(g,J['pel']+A(0,.065,-.004),.128,.022,go,'pelvis',ax=(0,1,0))
        hang(g,'w_khopesh',None,1.1);g.save('mummy',F_,1.08)
    return g
def b_desert():
    """the pharaoh of the eclipse: his face is the sun that went out"""
    g=person('o_m_anubis');J=g.J;h=J['hc']+A(0,.03,-.01);c=J['che'];rec=dye(lambda h_,s,v:.10 if .04<h_<.2 else .64,1.,.8);g.take(WD+'o_m_anubis.bin',lambda q:rec(q) if not(.02<q[0]<.2 and q[2]>q[0]*2) else dye(.70,.7,.45)(q))
    go=M('d09428',.95,'fff0a0',.9);g2=M('8c5c18',.9,'f0c060',.8);bk=M('100c18',.3,'7050a0',.8);gl=M('e08820',0,None,0,'ffb838',2.6);co=M('f0c060',0,None,0,'ffe090',1.7);nb=M('28204c',.1,'8878d0',.7)
    g.sdf(lambda p:smin(.012,ell(p,h,(.084,.125,.098)),cap(p,h+A(0,-.085,-.050),h+A(0,-.112,-.062),.038,.026),cap(p,h+A(0,.020,-.094),h+A(0,-.026,-.112),.009,.013),cap(p,J['nec']-A(0,.05,0),h-A(0,.05,0),.046)),h-A(.12,.28,.15),h+A(.12,.15,.13),.0080,bk,'head',.7)
    for sg in(1,-1):
        t=np.linspace(0,1,9);P=np.stack([sg*(.014+.056*t),.012-.004*np.sin(t*3.1)+.012*t,0*t],-1);P[:,2]=-np.sqrt(np.maximum(0,1-(P[:,0]/.084)**2-(P[:,1]/.125)**2))*.098-.002;g.tube(h+P,.0070*np.sin(np.linspace(.3,2.9,9))+.001,gl,'head',5)
        P2=np.stack([sg*(.040+.010*t),-.004-.075*t,0*t],-1);P2[:,2]=-np.sqrt(np.maximum(0,1-(P2[:,0]/.084)**2-(P2[:,1]/.13)**2))*.098-.002;g.tube(h+P2,.0040*(1-t*.7),gl,'head',4)
    g.tube([h+A(0,-.105,-.080),h+A(0,-.17,-.105),h+A(0,-.24,-.125),h+A(0,-.265,-.115)],[.016,.018,.022,.006],go,'head',8)
    def nem(p):q=p-h;d=np.maximum(ell(p,h+A(0,.02,.012),(.128,.150,.135)),-ell(p,h+A(0,-.03,-.11),(.080,.120,.11)));return np.maximum(d,-(q[...,1]+.13))
    st=lambda P,N:np.where(np.sin(P[:,1]*92)>.1,nb,go);g.sdf(nem,h-A(.16,.17,.17),h+A(.16,.19,.18),.0095,st,'head')
    for sg in(1,-1):u,v=np.meshgrid(np.linspace(-1,1,5),np.linspace(0,1,10));P=np.stack([h[0]+sg*(.100+.020*v)+u*(.034+.010*v),h[1]-.02-.32*v,h[2]-.035-.075*v-.014*(1-u*u)],-1);g.grid(P,st,{'head':.5,'chest':.5},closed=False,inside=h+A(0,-.1,.1))
    # the dead sun behind the head: black disc, burning corona
    s=h+A(0,.14,.155);t=np.arange(40)*2*np.pi/40;g.tube([s+A(0,0,.020),s+A(0,0,.016),s+A(0,0,-.016),s+A(0,0,-.020)],[.002,.285,.285,.002],bk,'head',40);ring(g,s,.296,.017,co,'head',sides=6,seg=44)
    for i in range(24):a=i*2*np.pi/24;d=A(np.sin(a),np.cos(a),0);n=A(d[1],-d[0],0);L=[.24,.10,.15,.10][i%4];g.hull(np.array([s+d*.302+n*.024,s+d*.302-n*.024,s+d*.32+A(0,0,.012),s+d*.32-A(0,0,.012),s+d*(.302+L)]),[go,gl,g2,gl][i%4],'head',.4)
    for sg in(1,-1):
        w='r' if sg>0 else 'l'
        for i in range(7): # feathers of black glass over the shoulders
            a=.45+.24*i;d=A(sg*np.sin(a),np.cos(a),.30);p=c+A(sg*.10,.25-.02*i,.10);n=nz(np.cross(d,[0,0,1]));L=.62-.045*i;g.hull(np.array([p+n*.020,p-n*.020,p+d*L*.7+n*.050,p+d*L*.7-n*.050,p+d*L,p+d*L*.5+A(0,0,.012),p+d*L*.5-A(0,0,.012)]),[nb,bk][i%2],'chest',.75);g.shard(p+d*(L-.13)-A(0,0,.014),.013,.12,d,gl if i%2 else go,'chest',4)
        rd=J['sh'+w]+A(sg*.05,.05,0);g.sdf(lambda p:np.maximum(np.abs(ell(p,rd,(.120,.105,.115)))-.007,-(p[...,1]-rd[1]+.02)),rd-.15,rd+.15,.0105,g2,{'ua_'+w:.6,'chest':.4},.35)
    u,v=np.meshgrid(np.linspace(-1,1,9),np.linspace(0,1,10));g.grid(np.stack([u*(.100+.035*v),J['pel'][1]+.05-.62*v+0*u,-.155-.055*v-.03*(1-u*u)],-1),lambda P,N:np.where((np.abs(P[:,0])>.085)|(np.sin(P[:,1]*40)>.8),go,nb),lambda P:g.W({'pelvis':.4,'th_r':.3,'th_l':.3},P),closed=False,inside=J['pel'])
    rags(g,nb,1.03,.35,.150,.27,9,3,.8,z=.03);hang(g,'w_khopesh',dye(.1,1.1,1.,glow='ffb838'),1.45);g.save('b_desert',B_,1.80)
# ================================================================ the drowned city
def b_sea():
    """the king of the deep: a fish's jaw for a helmet, a light that calls"""
    g=person('o_m_sea');J=g.J;h=J['hc']+A(0,.03,-.02);c=J['che'];g.take(WD+'o_m_sea.bin',dye(lambda a,s,v:.10 if .03<a<.2 else .53,.9,.60));g.take(WD+'x_back_sea.bin',dye(lambda a,s,v:.10 if .03<a<.2 else .55,.95,.8))
    sk=M('1c4450',.1,'60b0b8',.8);bl=M('0c1c28',.1,'3c7c90',.6);th=M('e8f0dc',0,'ffffff',.4);gl=M('30c0c8',0,None,0,'60fff0',2.6);ye=M('d0c030',0,None,0,'f0ff60',2.0);fi=M('2c7c88',.1,'90f0e8',.7);co=M('b8603c',0,'ffb890',.8);go=M('b08838',.9,'fff0a8',.9)
    def f(p):
        d=smin(.04,ell(p,h+A(0,.035,.01),(.120,.110,.140)),cap(p,h+A(0,-.060,.03),h+A(0,-.105,-.120),.105,.060),cap(p,h+A(0,.03,-.05),h+A(0,-.005,-.150),.085,.055),cap(p,J['nec']-A(0,.04,0),h-A(0,.04,0),.075));d=cut(d,ell(p,h+A(0,-.058,-.175),(.105,.038,.140)),.012)
        for sg in(1,-1):d=cut(d,ell(p,h+A(sg*.092,.045,-.085),(.026,.026,.026)),.01)
        return d-.004*noise(p,45,3)
    g.sdf(f,h-A(.18,.30,.24),h+A(.18,.20,.20),.0105,lambda P,N:np.where((np.abs(P[:,1]-h[1]+.058)<.036)&(P[:,2]<h[2]-.045)&(np.abs(P[:,0])<.09),bl,sk),'head',1.2)
    for up in(1,-1):
        for i in range(11):a=(i-5)*.235;p=h+A(np.sin(a)*.082,-.058+up*(.030 if up>0 else .038),-.045-np.cos(a)*.120);g.horn(p,A(np.sin(a)*.25,-up,-.25),(0,0,.4),(.075 if i%2==0 else .045),.0095,th,'head',7,5)
    for sg in(1,-1):
        p=h+A(sg*.098,.046,-.090);g.sdf(lambda q:ell(q,p,(.021,.021,.021)),p-.035,p+.035,.009,ye,'head',0)
        for i in range(7):a=.5+i*.33;d=A(sg*np.sin(a),np.cos(a),.35);n=A(0,0,1);p=h+A(sg*.085,.03-.02*i,.04);q=p+d*(.30-.02*i);g.tube([p,p+d*.15,q],[.009,.006,.001],fi,'head',4,1.);
        P=np.stack([[h+A(sg*.085,.03-.02*i,.04)+A(sg*np.sin(.5+i*.33),np.cos(.5+i*.33),.35)*L*(1-(.12 if L>.2 else 0)*(1)) for i in range(7)] for L in(.0,.12,.24)]);g.grid(P,fi,'head',closed=False,g=np.array([[0]*7,[0]*7,[.8]*7]),inside=h+A(0,0,-.5))
    t=np.linspace(0,1,14);q=h+np.stack([.02*np.sin(t*4),.130+.34*np.sin(t*2.35)*1.-.0*t,.03-.40*t**1.25],-1);g.tube(q,.013*(1-t*.6),sk,'head',6);g.sdf(lambda p:ell(p,q[-1]+A(0,-.02,0),(.046,.055,.046)),q[-1]-.09,q[-1]+.07,.013,gl,'head',0)
    for a in range(5):d=A(np.sin(a*1.257),-.9,np.cos(a*1.257));g.horn(q[-1]+d*.045,d,(0,-.5,0),.10,.006,sk,'head',6,4)
    r=np.random.default_rng(6)
    for i in range(10): # arms that are no arms
        a=np.pi+(i-4.5)*.36;p=J['pel']+A(np.sin(a)*.12,.06,-np.cos(a)*.10);t=np.linspace(0,1,17);L=r.uniform(.75,1.0);d=A(np.sin(a),0,-np.cos(a));Q=p+d*(.32*t**.7)[:,None]+A(0,-1,0)*(L*t-.18*t**4)[:,None]+np.cross(d,[0,1,0])*(.05*np.sin(t*7+i)*t)[:,None];g.tube(Q,.042*(1-t)**.75+.003,sk if i%2 else fi,lambda P:g.W({'pelvis':1.},P) if False else (lambda k,u:np.stack([1-k,k*u,k*(1-u)],1)@np.eye(len(g.bones))[[g.bones.index(b) for b in('pelvis','th_r','th_l')]])(sst(1.0,.5,P[:,1])*.6,sst(-.1,.1,P[:,0])),7,g=np.where(np.arange(17)%2==0,.55,0)[:,None])
    for sg in(1,-1):
        for i in range(8):s='r' if sg>0 else 'l';d=A(sg*r.uniform(.2,1.),r.uniform(.5,1.2),r.uniform(-.6,.6));q=g.horn(J['sh'+s]+A(sg*.07,.075,r.uniform(-.05,.05)),d,(0,.5,0),r.uniform(.12,.22),.020,co,{'chest':.45,'ua_'+s:.55},7,5);g.horn(q[3],d+r.normal(size=3)*.8,(0,.5,0),.08,.012,co,{'chest':.45,'ua_'+s:.55},5,5)
    hang(g,'w_trident',dye(.53,.9,.9,glow='60fff0'),1.25);g.save('b_sea',B_,1.85)
# ================================================================ the castle: five lords, and the one above
def recast(n,src,sc,lo=F_,f=None,**k):
    g=person(src);g.take(WD+src+'.bin',f);g.save(n,lo,sc,**k)
def golem():
    """second floor: rock that the lava will not let sleep"""
    g=person();J=g.J;rk=M('2c2426',.1,'8c6c64',.9);r2=M('1a1416',.1,'5c4440',.8);la=M('a02c08',0,None,0,'ff4a10',1.5);hot=M('e06818',0,None,0,'ff8424',2.0);c=J['che'];h=J['hc']+A(0,.0,-.07);r=np.random.default_rng(3)
    def rock(p,rad,w,n=11,seed=0,sq=(1,1,1),m=None):
        z=np.random.default_rng(seed);v=nz(z.normal(size=(n+6,3)))*np.asarray(sq)*rad*z.uniform(.85,1.1,(n+6,1));g.hull(np.asarray(p)+v,m or (rk if seed%3 else r2),w,.0)
    core=lambda p:body(J,p,1.05,1.0,.95,1.15,k=.06,shw=1.15);g.sdf(core,(-.70,-.02,-.45),(.70,1.62,.25),.0185,lambda P,N:np.where(noise(P,16,3)>.75,hot,la),(.03,ALL),0)
    for i,(p,s_,q) in enumerate((( c+A(.095,.20,-.085),.125,(1,1,.75)),(c+A(-.095,.20,-.085),.125,(1,1,.75)),(c+A(0,.05,-.095),.095,(1.3,.7,.7)),(c+A(0,.22,.10),.20,(1.1,.95,.6)),(c+A(0,.02,.10),.135,(1.1,.8,.6)),(c+A(.0,.33,.05),.15,(1.35,.7,.8)))):rock(p,s_,'chest',14,i,q)
    for i,(p,s_,q) in enumerate(((J['pel']+A(0,.02,-.085),.105,(1.3,.8,.6)),(J['pel']+A(.11,.02,0),.085,(.7,1,1)),(J['pel']+A(-.11,.02,0),.085,(.7,1,1)),(J['pel']+A(0,.0,.085),.105,(1.3,.9,.6)))):rock(p,s_,'pelvis',12,i+10,q)
    for s,sg in(('r',1),('l',-1)):
        L=lambda a,b,k:J[a+s]+(J[b+s]-J[a+s])*k
        rock(J['sh'+s]+A(sg*.055,.055,0),.165,{'ua_'+s:.7,'chest':.3},16,20,(1.05,.85,1));rock(J['sh'+s]+A(sg*.10,.16,.03),.085,{'ua_'+s:.5,'chest':.5},9,22)
        rock(L('sh','el',.62),.088,'ua_'+s,12,23,(1,1.1,1));rock(L('el','wr',.25),.112,'fa_'+s,14,24,(1,1,1));rock(L('el','wr',.75),.120,'fa_'+s,14,25,(1,1.1,1.1));rock(J['hd'+s]+A(sg*.01,-.01,-.02),.115,'hd_'+s,14,26,(1,1,1.1))
        for i in range(3):rock(J['hd'+s]+A(sg*(-.05+.05*i),-.03,-.105),.045,'hd_'+s,8,30+i)
        rock(L('hp','kn',.30),.115,'th_'+s,13,27,(1,1.3,1));rock(L('hp','kn',.80),.090,'th_'+s,12,28);rock(J['kn'+s]+A(0,.0,-.05),.072,'sn_'+s,10,29);rock(L('kn','an',.45),.092,'sn_'+s,13,31,(1,1.5,1));rock(J['an'+s]+A(0,-.02,-.06),.105,'ft_'+s,13,32,(1,.65,1.5))
        for i in range(4):g.shard(J['sh'+s]+A(sg*(.02+.03*i),.13-.01*i,.05-.04*i),.030,.24-.03*i,A(sg*(.3+.2*i),1,.35-.2*i),r2 if i%2 else rk,{'ua_'+s:.5,'chest':.5},5,seed=i,g=.3)
    rock(h+A(0,.035,.0),.105,'head',15,40,(.95,.80,1));rock(h+A(0,-.075,-.030),.080,'head',12,41,(1.05,.55,1));g.sdf(lambda p:ell(p,h+A(0,-.018,-.015),(.080,.055,.080)),h-.12,h+.10,.0125,la,'head',0)
    for sg in(1,-1):rock(h+A(sg*.050,.052,-.070),.045,'head',8,43+sg,(1.2,.5,.8));p=h+A(sg*.040,.022,-.093);g.sdf(lambda q:ell(q,p,(.022,.012,.014)),p-.035,p+.035,.008,hot,'head',0);g.horn(h+A(sg*.070,.075,.01),A(sg*1,.35,-.15),(-sg*.3,1.2,-.6),.32,.040,r2,'head',10,6,.05)
    g.save('b_lava',B_,2.05)
def lich():
    """third floor: the scholar of the graves"""
    g=person('o_m_necro');J=g.J;h=J['hc']+A(0,.02,-.02);gr=lambda q:dye(lambda a,s,v:.45 if v<.4 else a,1.,.85,mix=('0c2824',.4),glow='50ffa0')(q) if q[0:3].max()<.4 else q;g.take(WD+'o_m_necro.bin',gr);g.take(WD+'x_back_bone.bin',dye(None,1.,.9))
    bn=M('d8d0b0',0,'fffff0',.7);bd=M('6c6448',0,'b8b08c',.5);dk=M('0a1412',0,'2c5c4c',.5);gl=M('30c080',0,None,0,'60ffb0',2.6);cl=M('12302c',0,'4c9c84',.7)
    def f(p):
        d=smin(.02,ell(p,h+A(0,.025,.0),(.080,.092,.102)),cap(p,h+A(0,-.045,-.055),h+A(0,-.095,-.062),.050,.034),cap(p,J['nec']-A(0,.03,0),h-A(0,.05,0),.030))
        for sg in(1,-1):d=smin(.012,d,cap(p,h+A(sg*.040,-.018,-.080),h+A(sg*.074,-.010,-.020),.014,.012));d=cut(d,ell(p,h+A(sg*.034,.012,-.092),(.025,.021,.032)),.007)
        return cut(cut(d,ell(p,h+A(0,-.032,-.108),(.011,.018,.022)),.005),box(p,h+A(0,-.069,-.115),(.032,.003,.03),.002),.004)
    g.sdf(f,h-A(.11,.24,.14),h+A(.11,.14,.12),.0070,bn,'head',1.2);g.sdf(lambda p:ell(p,h+A(0,.02,-.02),(.066,.06,.075)),h-.09,h+.09,.013,dk,'head',0)
    for sg in(1,-1):p=h+A(sg*.034,.012,-.080);g.sdf(lambda q:ell(q,p,(.011,.011,.011)),p-.025,p+.025,.0055,gl,'head',0)
    # a hood that stands open, a crown of candles
    hood=lambda p:np.maximum(np.abs(smin(.03,ell(p,h+A(0,.03,.030),(.128,.150,.140)),cap(p,h+A(0,.08,.10),h+A(0,.10,.22),.06,.02)))-.006,-ell(p,h+A(0,-.02,-.12),(.098,.150,.115)));g.sdf(lambda p:np.maximum(hood(p),-(p[...,1]-h[1]+.17)),h-A(.16,.19,.16),h+A(.16,.21,.27),.0095,cl,'head')
    for i in range(7):
        a=(i-3)*.42;p=h+A(np.sin(a)*.112,.150-.02*abs(i-3)*.5,-np.cos(a)*.085+.02);L=.10+.05*(3-abs(i-3));g.tube([p-A(0,.03,0),p+A(0,L,0)],[.013,.011],bn,'head',7);g.horn(p+A(0,L,0),(0,1,0),(.1,.3,0),.055,.011,gl,'head',6,5)
    hang(g,'w_scythe',None,1.1);g.save('b_grave',B_,1.75)
def thunder():
    """fourth floor: the knight in whom the storm was locked"""
    g=person('o_m_storm');J=g.J;h=J['hc']+A(0,.02,-.02);g.take(WD+'o_m_storm.bin',dye(None,1.,.8));g.take(WD+'x_back_storm.bin');st=M('303c60',.85,'c0d8ff',.9);dk=M('0a0c16',.2);gl=M('4090f0',0,None,0,'80c8ff',2.8);go=M('b08838',.9,'fff0a8',.9);s2=M('1c2440',.7,'7c9ce0',.8)
    helm(g,h,st,dk,gl,1.12,.035,.011,.03,1.05,.016,.060)
    for sg in(1,-1):
        z=h+A(sg*.105,.055,.0);q=[z,z+A(sg*.10,.10,.0),z+A(sg*.075,.15,-.01),z+A(sg*.21,.32,.02),z+A(sg*.17,.36,.02),z+A(sg*.27,.60,.05)];g.tube(q,[.034,.030,.028,.022,.018,.002],go,'head',5,.6,g=.5)
        s='r' if sg>0 else 'l'
        for i in range(5):g.shard(J['sh'+s]+A(sg*(.03+.03*i),.10-.018*i,0),.028,.26-.02*i,A(sg*(.4+.35*i),1,.1),[s2,gl][i%2],{'ua_'+s:.5,'chest':.5},4,seed=i,g=.3)
    g.sdf(lambda p:cap(p,h+A(0,.12,-.10),h+A(0,.19,.12),.012,.020),h-.2,h+A(.05,.25,.2),.011,go,'head')
    rags(g,M('24305c',0,'6c8ce0',.7),1.04,.30,.150,.32,10,6,.7,z=.04);hang(g,'w_hammer',dye(None,1.,.9),1.45);g.save('b_storm',B_,1.85)
def raven():
    """fifth floor: the general whose wings are the night"""
    g=person('o_m_odin');J=g.J;h=J['hc']+A(0,.02,-.015);v=dye(lambda a,s,x:.76,1.8,.62,mix=('2c1848',.45),glow='d060ff');g.take(WD+'o_m_odin.bin',v);g.take(WD+'x_back_raven.bin',dye(.76,1.6,1.1,mix=('241040',.35)))
    st=M('2a1c44',.8,'b890ff',.9);dk=M('08060c',.1);gl=M('a040f0',0,None,0,'d878ff',2.8);si=M('a8a0c0',.95,'ffffff',.8);ft=M('1a1028',.1,'7850b0',.7)
    helm(g,h,st,dk,gl,1.10,.085,.009,.045,1.0,.012,.058)
    for sg in(1,-1):
        for i in range(8):a=.25+.15*i;d=A(sg*np.sin(a)*.8,np.cos(a)*.75,.75);p=h+A(sg*(.082+.004*i),.085-.018*i,.0);n=nz(np.cross(d,[sg,0,.3]));L=.40-.035*i;g.hull(np.array([p+n*.012,p-n*.012,p+d*L*.6+n*.024,p+d*L*.6-n*.024,p+d*L,p+d*L*.5+A(sg*.008,0,0),p+d*L*.5-A(sg*.008,0,0)]),[si,ft,st][i%3],'head',.6)
        s='r' if sg>0 else 'l'
        for i in range(9):a=(i-4)*.25;p=J['sh'+s]+A(sg*.05,.085,.02*(i-4));g.horn(p,A(sg*(.8),.75-.1*abs(i-4),np.sin(a)*1.2),(sg*.2,-.4,.2),.22,.024,ft if i%2 else st,{'chest':.45,'ua_'+s:.55},7,4,flat=.35)
    rags(g,M('301848',0,'9860d8',.7),1.05,.22,.150,.36,12,9,.75,z=.05);hang(g,'w_gungnir',dye(.78,1.5,.9,glow='d878ff'),1.2);g.save('b_raven',B_,1.85)
def demon():
    """the lord of the last throne"""
    g=person('king');J=g.J;h=J['hc']+A(0,.035,-.03);c=J['che'];f=dye(lambda a,s,v:.985,1.1,.75,mix=('30080c',.35),glow='ff4030');g.take(WD+'king.bin',f,keep=lambda q,R:~((q['I'][:,0]==2)&(q['W'][:,0]>.6))&~((q['I'][:,0]>=15)&(q['W'][:,0]>.6)))
    st=M('241418',.7,'d08070',.9);dk=M('060304',.1);gl=M('f03010',0,None,0,'ff4828',3.0);hot=M('ff8020',0,None,0,'ffa040',2.6);bn=M('3a2c2c',.2,'c0a090',.9);go=M('b07828',.95,'ffe8a0',.9);iv=M('d8c8b0',0,'ffffff',.4);cp=M('3c0810',0,'c03040',.8);ci=M('140408',0,'60141c',.6)
    # a face cut out of night: heavy brow, a grin of teeth, four eyes
    def fc(p):
        d=smin(.025,ell(p,h,(.100,.130,.118)),cap(p,h+A(0,-.070,-.045),h+A(0,-.150,-.095),.066,.030),cap(p,h+A(0,.030,-.108),h+A(0,-.030,-.140),.016,.020))
        for sg in(1,-1):d=smin(.014,d,cap(p,h+A(sg*.012,.030,-.125),h+A(sg*.092,.082,-.060),.019,.014),cap(p,h+A(sg*.040,-.030,-.105),h+A(sg*.092,-.015,-.030),.020,.018),cap(p,h+A(sg*.055,-.090,-.050),h+A(sg*.040,-.175,-.080),.020,.006));d=cut(d,ell(p,h+A(sg*.044,.020,-.115),(.032,.015,.028),rot((0,0,1),sg*.42)),.006)
        return cut(d,ell(p,h+A(0,-.082,-.135),(.058,.016,.05)),.007)
    g.sdf(fc,h-A(.15,.22,.20),h+A(.15,.18,.16),.0080,st,'head',1.3);g.sdf(lambda p:ell(p,h+A(0,-.03,-.01),(.080,.095,.095)),h-.14,h+.12,.014,dk,'head',0);g.tube([J['nec']-A(0,.05,0),h-A(0,.06,-.01)],.062,dk,{'head':.6,'chest':.4},9)
    for i in range(9):
        x=(i-4)*.0125
        for up in(1,-1):g.horn(h+A(x,-.082+up*.013,-.128+abs(x)*.55),A(0,-up,-.1),(0,0,0),.026 if i%2 else .034,.0052,iv,'head',5,4)
    for sg in(1,-1):
        p=h+A(sg*.045,.021,-.104);g.sdf(lambda q:ell(q,p,(.027,.0095,.012),rot((0,0,1),sg*.42)),p-.04,p+.04,.0065,gl,'head',0);p2=h+A(sg*.034,.072,-.108);g.sdf(lambda q:ell(q,p2,(.015,.0065,.009),rot((0,0,1),sg*.7)),p2-.03,p2+.03,.0055,hot,'head',0)
        q=g.horn(h+A(sg*.078,.085,-.005),A(sg*1.,.20,.30),(-sg*.95,1.9,-.75),.85,.052,bn,'head',22,9,.05);g.horn(h+A(sg*.095,.040,.030),A(sg*1.,-.15,.2),(sg*.0,-.3,-2.0),.42,.034,bn,'head',14,7,.05);g.horn(h+A(sg*.040,.115,-.04),A(sg*.35,1.,-.1),(-sg*.1,.5,.8),.24,.022,go,'head',9,5)
        for j in(4,8,12):ring(g,q[j],.052*(1-j/21)**.75+.010,.009,go,'head',ax=q[j+1]-q[j-1],sides=5,seg=12)
        # wings: bones of night with fire between
        o=c+A(sg*.07,.24,.13);k0=o+A(sg*.42,.52,.22);tips=[k0+A(sg*.42,.42,.10),k0+A(sg*.66,.02,.16),k0+A(sg*.62,-.42,.20),k0+A(sg*.38,-.80,.20),o+A(sg*.30,-.72,.16)]
        g.tube([o,o+(k0-o)*.5+A(0,.05,.03),k0],[.045,.036,.034],bn,'chest',7);g.horn(k0,A(sg*.1,1,-.3),(-sg*.3,0,-.5),.18,.026,iv,'chest',8,5)
        Lf=[]
        for i,tp in enumerate(tips):
            a=k0 if i<4 else o;t=np.linspace(0,1,9)[:,None];b=a+(tp-a)*t+A(sg*.10,.10,.0)*(np.sin(t*np.pi)*.8);g.tube(b,.022*(1-t[:,0])**.7+.004,bn,'chest',6);Lf.append(b)
        for i in range(4):
            a,b=Lf[i],Lf[i+1];v=np.linspace(0,1,6)[:,None,None];sag=np.sin(v*np.pi)*(np.linspace(0,1,9)[None,:,None]**1.5);P=a[None]*(1-v)+b[None]*v;P=P-(P-k0)*sag*.26+A(0,0,.02)*sag;g.grid(P,lambda P,N:np.where(np.abs(noise(P,15,4))<.10,gl,cp),'chest',closed=False,inside=c+A(0,0,-3.));g.grid(P+A(0,0,.006),lambda P,N:np.where(np.abs(noise(P-A(0,0,.006),15,4))<.10,gl,ci),'chest',closed=False,inside=c+A(0,0,4.))
        s='r' if sg>0 else 'l'
        for i in range(4):g.horn(J['sh'+s]+A(sg*(.05+.02*i),.11-.02*i,.03*(i-1.5)),A(sg*(.7+.2*i),1,(i-1.5)*.4),(-sg*.6,.6,0),.34-.05*i,.038,bn if i%2 else go,{'ua_'+s:.5,'chest':.5},10,6,.06)
    rags(g,cp,1.06,.10,.150,.40,14,11,.8,z=.05);rags(g,ci,1.05,.15,.140,.36,12,12,.8,z=.05)
    p=c+A(0,.18,-.165);g.sdf(lambda q:ell(q,p,(.050,.060,.030)),p-.08,p+.08,.011,gl,'chest',0)
    hang(g,'w_great_n',dye(.99,1.2,.7,glow='ff4828'),1.28);g.save('b_demon',(17000,8000,3600,1500),2.1)
# ================================================================ things that walk on more or fewer than two legs
def beast(bones,legs,**kw):
    """bones: name -> [parent, place]; legs: [[upper, lower, place of the foot], ...]"""
    bind={}
    for b,(p,o) in bones.items():m=np.eye(4);m[:3,3]=o;bind[b]=m.T.ravel().tolist()
    g=Fig(list(bones),bind);g.extra={'beast':{'parent':[(list(bones).index(p) if p else -1) for p,_ in bones.values()],'at':[[float(x) for x in o] for _,o in bones.values()],'legs':[[list(bones).index(a),list(bones).index(b),[float(x) for x in f]] for a,b,f in legs],**kw}};g.at={b:A(*o) for b,(_,o) in bones.items()};return g
def wolf(ice=False):
    L={'fr':(.15,-.46),'fl':(-.15,-.46),'br':(.14,.46),'bl':(-.14,.46)};B={'body':[None,(0,.86,.30)],'chest':['body',(0,.92,-.20)],'neck':['chest',(0,1.02,-.48)],'head':['neck',(0,1.18,-.74)],'jaw':['head',(0,1.13,-.80)],'t1':['body',(0,.92,.62)],'t2':['t1',(0,.86,.92)]};legs=[]
    for k,(x,z) in L.items():
        up=(x,.82,z);kn=(x*1.05,.44,z+(.06 if k[0]=='f' else -.09));ft=(x*1.05,.05,z-(.02 if k[0]=='f' else -.05));B['u'+k]=['chest' if k[0]=='f' else 'body',up];B['l'+k]=['u'+k,kn];legs.append(['u'+k,'l'+k,ft])
    g=beast(B,legs,kind='wolf',height=1.3);a=g.at;F=[A(*f) for _,_,f in legs]
    if ice:fu=M('2c5080',.0,'9cd0f8',.8);f2=M('6098c8',0,'e8faff',.7);dk=M('142440',0,'5c8cc0',.6);sp=M('70b8e8',.3,'f0fcff',.9);s2=M('60c0f0',0,None,0,'90e8ff',1.5);ey=M('60c0f0',0,None,0,'a0f0ff',2.6)
    else:fu=M('28342a',0,'6c8c5c',.8);f2=M('3c5828',0,'94c054',.8);dk=M('241c18',0,'6c5844',.6);sp=M('4a3828',0,'a08458',.9);s2=M('48702c',0,'a8d860',.8);ey=M('d0a020',0,None,0,'ffd840',2.6)
    th=M('ece4cc',0,'ffffff',.4)
    def f(p):
        d=smin(.09,ell(p,a['chest']+A(0,-.02,-.12),(.200,.245,.270)),ell(p,a['body']+A(0,-.02,.08),(.135,.150,.250)),cap(p,a['chest'],a['body'],.165,.122),cap(p,a['chest']+A(0,.08,-.18),a['neck']+A(0,.05,-.10),.170,.120),ell(p,a['head']+A(0,.02,.04),(.098,.092,.115)))
        d=smin(.045,d,cap(p,a['head']+A(0,-.005,-.04),a['head']+A(0,-.035,-.245),.066,.040))
        for i,(u,l,_) in enumerate(legs):fr=u[1]=='f';d=smin(.05,d,cap(p,a[u]+A(0,.02,0),a[l],.105 if not fr else .085,.042),cap(p,a[l],F[i]+A(0,.03,0),.040,.030),cap(p,F[i]+A(0,.0,.02),F[i]+A(0,-.005,-.075),.050,.040))
        return smin(.05,d,cap(p,a['t1'],a['t2'],.036,.062),cap(p,a['t2'],a['t2']+A(0,-.12,.30),.062,.008))-.010*np.abs(np.sin(p[...,1]*30+p[...,2]*22+3*noise(p,9,1)))*(p[...,1]>.55)
    seg={'body':[(a['body'],a['body']+A(0,0,.2),.15)],'chest':[(a['chest']+A(0,0,-.15),a['chest']+A(0,0,.1),.19)],'neck':[(a['neck'],a['neck']+A(0,.10,-.12),.12)],'head':[(a['head']+A(0,0,.05),a['head']+A(0,-.03,-.25),.06)],'t1':[(a['t1'],a['t2'],.05)],'t2':[(a['t2'],a['t2']+A(0,-.10,.26),.05)]}
    for i,(u,l,_) in enumerate(legs):seg[u]=[(a[u],a[l],.07)];seg[l]=[(a[l],F[i],.045),(F[i],F[i]+A(0,0,-.07),.045)]
    g.seg=seg;al=['body','chest','neck','head','t1','t2']+[x for l in legs for x in l[:2]]
    g.sdf(f,(-.34,-.02,-1.10),(.34,1.38,1.28),.0165,lambda P,N:np.where(noise(P,10,7)+1.3*N[:,1]>1.25,f2,np.where((P[:,1]<.34)|(P[:,2]<a['head'][2]-.19),dk,fu)),(.035,al))
    h=a['head'];g.sdf(lambda p:smin(.02,cap(p,h+A(0,-.075,-.02),h+A(0,-.098,-.215),.040,.024)),h-A(.07,.16,.27),h+A(.07,.0,.06),.0115,dk,'jaw')
    for sg in(1,-1):
        e=h+A(sg*.066,.040,-.082);g.sdf(lambda q:ell(q,e,(.020,.013,.032),rot((1,0,0),-.35)),e-.045,e+.045,.0075,ey,'head',0);g.horn(h+A(sg*.055,.070,.050),A(sg*.45,1,.25),(0,0,.4),.17,.040,fu,'head',7,5,flat=.5)
        for i in range(5):z=-.09-.034*i;g.horn(h+A(sg*(.050-.005*i),-.045,z),(0,-1,-.1),(0,0,.4),.060 if i==4 else .034,.0085,th,'head',5,4);g.horn(h+A(sg*(.034-.003*i),-.075,z),(0,1,-.1),(0,0,.3),.045 if i==3 else .026,.0075,th,'jaw',5,4)
    r=np.random.default_rng(4)
    for i in range(46): # the mane
        u=r.uniform(0,1);z=lerp(-.66,.42,u);y=lerp(1.20,1.02,sst(0,.6,u));x=r.normal(0,.045+.03*(u<.4));d=A(x*5,1-.4*u,.9+.5*u);g.horn(A(x,y-.04,z),d,(0,-.3,.6),r.uniform(.12,.24)*(1.15-.5*u),.026,[fu,f2,dk][i%3],lambda P:g.W((.05,['body','chest','neck','head']),P),6,4,flat=.5)
    for i in range(15):
        u=i/14;z=lerp(-.55,.55,u);sg=(-1)**i;d=A(sg*.35,1,.35);p=A(sg*.05,1.13-.10*u,z)
        if ice:g.shard(p,.030,r.uniform(.18,.36)*(1.1-.5*u),d,[sp,s2][i%3==0],lambda P:g.W((.05,['body','chest','neck']),P),5,seed=i)
        elif i%2==0:q=g.horn(p,d,r.normal(size=3)*.6,r.uniform(.16,.30)*(1.1-.4*u),.024,sp,lambda P:g.W((.05,['body','chest','neck']),P),7,5);g.sdf(lambda p_:ell(p_,q[-1],(.045,.028,.045))-.007*noise(p_,60,2),q[-1]-.07,q[-1]+.07,.020,s2,lambda P:g.W((.05,['body','chest','neck']),P))
    for i in range(4):
        for j in(-1,0,1):g.horn(F[i]+A(j*.026,-.010,-.085),(j*.2,-.25,-1),(0,-.6,0),.065,.012,th if ice else dk,legs[i][1],5,4)
    g.save('icewolf' if ice else 'wolf',F_,1.0)
def lerp(a,b,t):return a+(b-a)*t
def crawler(n,z0,z1,w,hy,reach,kn):
    legs=[];B={}
    for i in range(n):
        z=lerp(z0,z1,i/(n-1));f=lerp(-.55,.75,i/(n-1))
        for s,sg in(('r',1),('l',-1)):k=s+str(i);B['u'+k]=['body',(sg*w,hy,z)];B['l'+k]=['u'+k,(sg*(w+kn[0]),hy+kn[1],z+f*.18)];legs.append(['u'+k,'l'+k,(sg*(w+reach),.0,z+f*.42)])
    return B,legs
def scorp():
    B={'body':[None,(0,.42,0)]};b,legs=crawler(4,-.20,.22,.17,.42,.62,(.26,.28));B|=b;t=[(0,.50,.42),(0,.72,.66),(0,1.02,.74),(0,1.30,.62),(0,1.42,.36)]
    for i,p in enumerate(t):B['t%d'%i]=['body' if i==0 else 't%d'%(i-1),p]
    for s,sg in(('r',1),('l',-1)):B['ca'+s]=['body',(sg*.17,.42,-.34)];B['cb'+s]=['ca'+s,(sg*.42,.52,-.62)];B['cc'+s]=['cb'+s,(sg*.40,.48,-.86)]
    g=beast(B,legs,kind='scorp',height=1.0);a=g.at;sh=M('6c3c1c',.2,'f0b060',.9);s2=M('3c2014',.2,'b87838',.8);go=M('c88c28',.9,'fff0a0',.9);gl=M('d08020',0,None,0,'ffb030',2.4);ps=M('90e030',0,None,0,'b0ff50',2.2);dk=M('1c100c',0,'6c4428',.5)
    gr=lambda p:.004*noise(p,40,2)
    for i in range(5):z=-.30+.15*i;w=.215-.012*abs(i-1.5)*1.2;g.sdf(lambda p:np.maximum(ell(p,A(0,.42,z),(w,.150,.150)),-(p[...,1]-.36))-gr(p),A(-.26,.30,z-.18),A(.26,.62,z+.18),.0135,sh if i%2 else s2,'body',1.2);g.horn(A(0,.555,z+.02),(0,.7,.7),(0,.2,.4),.10,.026,go,'body',6,5)
    g.sdf(lambda p:ell(p,A(0,.375,.0),(.185,.085,.40)),A(-.22,.25,-.45),A(.22,.48,.45),.019,dk,'body')
    for sg in(1,-1):
        for x,y,z,r in((.05,.52,-.40,.022),(.095,.500,-.37,.015),(.125,.475,-.33,.012)):p=A(sg*x,y,z);g.sdf(lambda q:ell(q,p,(r,r,r)),p-r*1.8,p+r*1.8,r*.42,gl,'body',0)
        g.horn(A(sg*.055,.40,-.42),(sg*.4,-.4,-1),(-sg*1.2,-.2,0),.14,.024,go,'body',8,5)
    q=[a['t%d'%i] for i in range(5)]+[A(0,1.40,.12)]
    for i in range(5):c=(q[i]+q[i+1])/2;r=.105-.010*i;d=nz(q[i+1]-q[i]);F=face(d);g.sdf(lambda p:ell(p,c,(r,np.linalg.norm(q[i+1]-q[i])*.62,r),F)-gr(p),c-.24,c+.24,.0135,sh if i%2 else s2,'t%d'%i,1.2);ring(g,q[i]+d*.03,r*.80,.014,go,'t%d'%i,ax=d,sides=5,seg=14)
    c=A(0,1.39,.10);g.sdf(lambda p:ell(p,c,(.075,.070,.095)),c-.13,c+.13,.0125,ps,'t4',0);g.horn(c+A(0,.0,-.07),(0,.15,-1),(0,-2.2,.2),.30,.034,s2,'t4',10,6)
    for s,sg in(('r',1),('l',-1)):
        A0,A1,A2=a['ca'+s],a['cb'+s],a['cc'+s];g.sdf(lambda p:cap(p,A0,A1,.050,.060)-gr(p),np.minimum(A0,A1)-.09,np.maximum(A0,A1)+.09,.0125,s2,'ca'+s);g.sdf(lambda p:smin(.03,ell(p,A1+A(0,0,-.13),(.095,.085,.16)),cap(p,A1+A(sg*.05,0,-.22),A1+A(sg*.01,-.01,-.50),.048,.010))-gr(p),A1-A(.16,.14,.55),A1+A(.16,.14,.10),.0125,sh,'cb'+s,1.2);g.sdf(lambda p:cap(p,A2+A(-sg*.03,0,.02),A2+A(-sg*.04,-.01,-.24),.042,.009),A2-A(.12,.10,.28),A2+A(.12,.10,.10),.0125,go,'cc'+s,1.2)
    for u,l,f in legs:f=A(*f);g.tube([a[u],a[u]+(a[l]-a[u])*.5+A(0,.02,0),a[l]],[.042,.040,.030],s2,u,7);g.horn(a[l],f-a[l],(0,-.2,0),np.linalg.norm(f-a[l])*1.03,.033,sh,l,9,6,.04)
    g.save('scorp',F_,1.25)
def crab():
    B={'body':[None,(0,.62,0)]};b,legs=crawler(3,-.12,.26,.30,.56,.52,(.24,.26));B|=b
    for s,sg in(('r',1),('l',-1)):k=1.25 if s=='r' else .9;B['ca'+s]=['body',(sg*.32,.60,-.26)];B['cb'+s]=['ca'+s,(sg*.56,.74,-.52)];B['cc'+s]=['cb'+s,(sg*.50,.74+.05*k,-.52-.26*k)]
    g=beast(B,legs,kind='crab',height=1.15);a=g.at;sh=M('1c5c68',.2,'8cf0e8',.9);s2=M('12343c',.2,'4c98a0',.8);co=M('b8603c',0,'ffb890',.8);c2=M('c8a060',0,'fff0c0',.7);gl=M('30c0c8',0,None,0,'60fff0',2.4);dk=M('0c1c24',0,'3c6c78',.5);wh=M('c8d8d0',0,'ffffff',.6);c=a['body'];r=np.random.default_rng(3)
    f=lambda p:smin(.05,np.maximum(ell(p,c+A(0,.02,.03),(.43,.27,.36)),-(p[...,1]-c[1]+.04)),ell(p,c+A(0,-.06,.02),(.36,.11,.30)))-.014*np.maximum(noise(p,14,2),0)
    g.sdf(f,c-A(.50,.24,.42),c+A(.50,.34,.46),.0175,lambda P,N:np.where(P[:,1]<c[1]-.03,s2,np.where(noise(P,8,5)>.7,s2,sh)),'body',1.2)
    for i in range(13):a_=i*2*np.pi/13;d=A(np.sin(a_),.35,-np.cos(a_));g.horn(c+A(np.sin(a_)*.40,.02,-np.cos(a_)*.33+.03),d,(0,.6,0),.12,.030,c2,'body',7,5)
    for i in range(16):x,z=r.uniform(-.24,.24),r.uniform(-.14,.24);y=c[1]+.02+.27*np.sqrt(max(0,1-(x/.43)**2-((z-.03)/.36)**2));q=g.horn(A(x,y-.02,z),(x*2,1,z),r.normal(size=3)*.5,r.uniform(.14,.30),.030,co if i%3 else c2,'body',7,5);g.horn(q[3],r.normal(size=3)+A(0,.8,0),(0,.4,0),.10,.017,co,'body',5,5)
    for sg in(1,-1):
        p=c+A(sg*.10,.10,-.33);t=p+A(sg*.05,.17,-.06);g.tube([p,t],[.020,.017],s2,'body',6);g.sdf(lambda q:ell(q,t+A(0,.02,0),(.036,.036,.036)),t-.05,t+.07,.012,gl,'body',0)
        for i in range(4):g.tube([c+A(sg*(.03+.045*i),-.03,-.31),c+A(sg*(.03+.045*i),-.13,-.345),c+A(sg*(.02+.04*i),-.18,-.31)],[.016,.013,.003],c2,'body',5)
    for s,sg in(('r',1),('l',-1)):
        k=1.25 if s=='r' else .9;A0,A1=a['ca'+s],a['cb'+s];g.sdf(lambda p:cap(p,A0,A1,.065,.085),np.minimum(A0,A1)-.12,np.maximum(A0,A1)+.12,.0155,s2,'ca'+s)
        g.sdf(lambda p:smin(.04,ell(p,A1+A(-sg*.02,-.01,-.16*k),(.125*k,.150*k,.21*k)),cap(p,A1+A(-sg*.03,-.06*k,-.26*k),A1+A(-sg*.05,-.05*k,-.60*k),.070*k,.012))-.010*np.maximum(noise(p,18,4),0),A1-A(.24,.24,.80),A1+A(.24,.26,.12),.0160,sh,'cb'+s,1.2);A2=a['cc'+s];g.sdf(lambda p:smin(.02,cap(p,A2+A(0,0,.06),A2+A(-sg*.01,.05*k,-.10*k),.062*k,.050*k),cap(p,A2+A(-sg*.01,.05*k,-.10*k),A2+A(-sg*.04,-.02*k,-.32*k),.050*k,.010)),A2-A(.13,.12,.46),A2+A(.13,.20,.16),.0145,co,'cc'+s,1.2)
        for i in range(4):g.horn(A1+A(-sg*.045,.015*k,-(.30+.06*i)*k),(0,1,0),(0,0,0),.035,.013,wh,'cb'+s,4,5)
    for u,l,f in legs:f=A(*f);g.tube([a[u],a[u]+(a[l]-a[u])*.5+A(0,.03,0),a[l]],[.062,.058,.042],s2,u,7);g.horn(a[l],f-a[l],(0,-.2,0),np.linalg.norm(f-a[l])*1.03,.046,sh,l,9,6,.05)
    g.save('crab',F_,1.05)
def jelly():
    B={'body':[None,(0,1.55,0)]}
    for i in range(8):an=i*2*np.pi/8;p=lambda y,r:(np.sin(an)*r,y,-np.cos(an)*r);B['a%d'%i]=['body',p(1.42,.20)];B['b%d'%i]=['a%d'%i,p(1.08,.24)];B['c%d'%i]=['b%d'%i,p(.74,.22)]
    g=beast(B,[],kind='jelly',height=1.9);c=g.at['body'];be=M('3c5cb8',.1,'b0e0ff',.8);b2=M('2c2c78',.1,'9080f0',.8);gl=M('4080e0',0,None,0,'70c8ff',2.0);pk=M('c050d0',0,None,0,'f080ff',2.4);te=M('5c70d0',0,'d0f0ff',.7);dk=M('14143c',0)
    def f(p):q=p-c;an=np.arctan2(q[...,0],q[...,2]);r=np.linalg.norm(q[...,[0,2]],axis=-1);o=ell(p,c+A(0,-.02,0),(.36*1,.34,.36));i=ell(p,c+A(0,-.09,0),(.30,.31,.30));return np.maximum(np.maximum(o,-i),-(q[...,1]+.13+.045*np.cos(an*8)))-.006*np.cos(an*16)*np.clip(r/.3,0,1)
    g.sdf(f,c-A(.42,.24,.42),c+A(.42,.40,.42),.0145,lambda P,N:np.where(np.cos(np.arctan2(P[:,0],P[:,2])*8)>.93,gl,np.where(P[:,1]>c[1]+.20,b2,be)),'body',1.1)
    g.sdf(lambda p:smin(.05,ell(p,c+A(0,.03,0),(.125,.145,.125)),cap(p,c+A(0,.0,0),c+A(0,-.30,0),.085,.040))-.012*noise(p,24,3),c-A(.18,.40,.18),c+A(.18,.22,.18),.0145,b2,'body')
    for sg in(1,-1):e=c+A(sg*.055,-.005,-.120);g.sdf(lambda q:ell(q,e,(.026,.040,.020),rot((0,0,1),sg*.35)),e-.06,e+.06,.010,pk,'body',0)
    for i in range(8):
        an=i*2*np.pi/8;d=A(np.sin(an),0,-np.cos(an));t=np.linspace(0,1,18);P=np.stack([c+d*(.24+.05*np.sin(k*4))+A(0,-.12-1.05*k,0)+np.cross(d,[0,1,0])*.05*np.sin(k*8+i) for k in t]);n=len(g.bones)
        def W(Q,i=i):
            y=Q[:,1];o=np.zeros((len(Q),n));k=[g.bones.index(x+str(i)) for x in'abc'];u=sst(1.22,.98,y);v=sst(.88,.64,y);z=sst(1.50,1.36,y);o[:,0]=1-z;o[:,k[0]]=z*(1-u);o[:,k[1]]=z*u*(1-v);o[:,k[2]]=z*u*v;return o
        if i%2:g.tube(P,.026*(1-t)**.6+.004,te,W,5,g=np.where(np.arange(18)%2,.6,0)[:,None])
        else:
            u,v=np.meshgrid(np.linspace(-1,1,4),t);s_=np.cross(d,[0,1,0]);g.grid(P[:,None]+s_*(u*(.060*np.sin(np.pi*np.clip(v*.9+.1,0,1))**.7+.004)*(1+.3*np.sin(v*30)))[...,None]+d*(.02*np.sin(v*22+u))[...,None],b2 if i%4 else be,W,closed=False,g=np.where(np.abs(u)>.9,.75,0),inside=c)
        g.sdf(lambda q:ell(q,P[-1],(.022,.030,.022)),P[-1]-.045,P[-1]+.045,.013,gl if i%2 else pk,W,0)
    g.save('jelly',F_,1.1)
ALLM={'rider':rider,'ticket':ticket,'b_station':b_station,'puppet':puppet,'bramble':bramble,'b_tale':b_tale,'wolf':wolf,'ent':ent,'b_forest':lambda:ent(True),'icewolf':lambda:wolf(True),'frost':lambda:recast('frost','frost',1.12),'b_ice':b_ice,
 'scorp':scorp,'mummy':mummy,'b_desert':b_desert,'crab':crab,'jelly':jelly,'b_sea':b_sea,'stalker':lambda:recast('stalker','stalker',1.04),'brute':lambda:recast('brute','brute',1.16),'witch':lambda:recast('witch','witch',1.05),
 'b_gate':lambda:recast('b_gate','guard',1.85,B_),'b_lava':golem,'b_grave':lich,'b_storm':thunder,'b_raven':raven,'b_demon':demon}
if __name__=='__main__':
    slim.OUT=os.path.abspath(sys.argv[1])+'/';os.makedirs(slim.OUT,exist_ok=True)
    for n in sys.argv[2:] or ALLM:
        slim.NEW.clear()
        try:ALLM[n]()
        except Exception:print('FAIL',n);traceback.print_exc(limit=-3)
