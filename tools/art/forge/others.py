import sys
from human import *;from forge import *;from skin import *
from tank import finger_plates,boots
ARMS=lambda W:W[:,[IX[k+s] for k in('ua','fa','hd') for s in('_r','_l')]].sum(1)
HANDS=lambda W:W[:,IX['hd_r']]+W[:,IX['hd_l']]
FEET=lambda W:W[:,IX['ft_r']]+W[:,IX['ft_l']]
wd=lambda A:np.rad2deg((A+np.pi)%(2*np.pi)-np.pi)
def scalp(o,V,N,r,n,extra=0.):
    x,y,z=np.abs(V[:,0]),V[:,1],V[:,2]
    k=((y+.6*np.clip(z-o.ez-.02,-.02,.05)>o.ey+.070+extra)|((z>o.ez+.085)&(y>o.ey-.050)))
    ear=(x>.068)&(np.abs(y-o.ey+.018)<.036)&(z<o.ez+.115);k&=~ear;i=np.nonzero(k)[0]
    # even cover: farthest-ish picking
    p=V[i];pick=[r.integers(len(i))];d=np.full(len(i),9.)
    c=r.uniform(.6,1.4,len(i))
    for _ in range(min(n,len(i))-1):d=np.minimum(d,np.linalg.norm(p-p[pick[-1]],axis=1));pick.append(int((d*c).argmax()));
    j=i[pick];return V[j]+r.normal(0,.0015,(len(j),3)),N[j]
def lowcol(F,o,add=.03,y0=None):
    col,V,N=F.head_shell();yn=F.h.B['head'][1,3] if y0 is None else y0
    def c(q,l):
        if l is None:return col(q,None)
        return col(q,l+add*sst(yn+.085,yn-.05,q[1]))
    return c,V,N
def beard(F,o,mat,n,length,width,seed,spread=1.,down=.35,fall=1.4,tash=True,add=.03,curl=.05):
    r=np.random.default_rng(seed);col,V,N=lowcol(F,o,add);x,y,z=np.abs(V[:,0]),V[:,1],V[:,2];my=o.mouth[1]
    k=(((y<my-.010)&(y>my-.085)&(z<o.ez+.055)&(z<.02+o.mouth[2]+.075))|((y<o.ey-.028)&(y>my-.05)&(x>.056)&(z<o.ez+.072)&(z>o.ez+.012)))&~((x<.022)&(np.abs(y-my)<.013))
    i=np.nonzero(k)[0];i=r.choice(i,n,p=(1/(1+0*i))/len(i));R=V[i]+r.normal(0,.002,(n,3));Nn=N[i];side=np.clip(np.abs(R[:,0])/.06,0,1)
    L=length*(1.05-.62*side)*np.where(R[:,1]>my-.02,.8,1.);fl=Nn*.55+np.array([0,-1.,0])*down*2+np.stack([-np.sign(R[:,0])*side*.10*spread,0*side,-.25*(1-side)],1)
    F.locks(mat,R,Nn,fl,L,np.where((R[:,1]>my-.012)|(np.abs(R[:,0])>.055),.010,width),segs=8,fall=fall,curl=curl,collide=col,seed=seed+1,lift=.006,tint=(.7,1.15))
    if tash:
        m=60;t=r.random(m);sg=np.where(r.random(m)<.5,-1.,1.);P=np.stack([sg*(.004+.020*t),my+.014-.004*t+r.normal(0,.0018,m),np.full(m,o.mouth[2]-.02)],1)
        P=np.array([col(p,.003) for p in P]);n_=col(P,None);F.locks(mat,P,n_,np.stack([sg*(.9+.2*t),-.55-.3*t,-.25+0*t],1),(.045+.030*(1-t))*(1.+.5*(length>.25)),width*.55,segs=6,fall=1.3,curl=.04,collide=col,seed=seed+2,lift=.005,tint=(.75,1.15))
def dagger(F,bone,side):
    n=22;y=np.linspace(0,1,n);Y=lerp(.075,.56,y);bend=lambda y:.050*y**2.1
    hw=.0190*(1-.25*y)*np.clip((1-y)/.22,0,1)**.55;W=F.W(bone)
    for sz in(1,-1):
        L=[np.stack([bend(y)+a*hw,Y,sz*b*(.35+.65*np.clip((1-y)/.3,0,1))],-1) for a,b in((-1.,.0),(-.45,.0030),(.10,.0042),(.55,.0026),(1.,.0))]
        rf=F.world(bone,np.stack([bend(y),Y,0*Y],-1))[:,None]
        for j in range(4):F.grid('blade_edge' if j in(0,3) else 'blade',F.world(bone,np.stack([L[j],L[j+1]],1)),W,ref=rf)
        F.grid('rune',F.world(bone,np.stack([L[2][3:15]+[-.0022,0,sz*.0004],L[2][3:15]+[.0010,0,sz*.0003]],1)),W,ref=rf[3:15])
    F.solid('steel2',bone,lambda u,v:np.stack([(2*v-1)*.050,.066+.020*(2*v-1)**2*np.sign(2*v-1)+(.0085-.003*np.abs(2*v-1))*np.sin(u*6.283),.0105*np.cos(u*6.283)*(1-.4*np.abs(2*v-1))],-1),10,11)
    F.solid('leather2',bone,lambda u,v:np.stack([(.0135+.0014*np.sin(v*50+u*6.283))*np.sin(u*6.283),lerp(-.075,.058,v),(.0115+.0014*np.sin(v*50+u*6.283))*np.cos(u*6.283)],-1),10,24)
    F.solid('steel2',bone,lambda u,v:np.stack([.019*np.sin(np.pi*v)**.6*np.sin(u*6.283),-.088-.017*np.cos(np.pi*v),.016*np.sin(np.pi*v)**.6*np.cos(u*6.283)],-1),10,7)
def belt(F,mat,y0,h_,off,tilt=0.,bone='pelvis',buckle='steel',phase=0.,parts=('pelvis','chest','th_r','th_l'),W=None,b=True,sm=4):
    F.plate(mat,bone,list(parts),lambda u,v:u*360,lambda u,v:lerp(y0,y0+h_,v)+tilt*np.sin(np.deg2rad(u*360+phase)),nu=48,nv=5,off=off,smooth=sm,stiff=5,closed=True,W=W,shape=lambda u,v,A,Y:.0025*np.sin(np.clip(v,0,1)*np.pi)**.4)
    if b:
        A=np.array([[0.]]);r=F.radius(bone,list(parts),np.zeros((5,5)),np.full((5,5),y0+h_/2),smooth=1)[2,2]+off+.006;hh=h_*.62
        q=np.linspace(0,2*np.pi,20,endpoint=False);sq=(np.abs(np.sin(q))**4+np.abs(np.cos(q))**4)**(-.25);yy=y0+h_/2+tilt*np.sin(np.deg2rad(phase))
        F.tube(buckle,F.world(bone,np.stack([np.sin(q)*sq*hh*1.05,yy+np.cos(q)*sq*hh,-r-0*q],-1)),.0042,F.W(W or bone),closed=True,sides=6);F.tube(buckle,F.world(bone,np.array([[0,yy,-r-.002],[hh,yy,-r-.004]])),.003,F.W(W or bone))
def pouch(F,mat,c,sz,yaw,W,bone='pelvis'):
    """a small bag with a flap"""
    B=rodr(np.array([0,1.,0]),yaw);sx,sy,sz_=sz
    def bx(u,v,k=1.,y0=-1.,y1=1.):
        a=u*2*np.pi;x,z=np.sin(a),np.cos(a);q=(np.abs(x)**4+np.abs(z)**4)**(-.25);e=(1-np.abs(2*v-1)**5)**.5*.98+.02;return (np.stack([x*q*sx*k*e,lerp(y0,y1,v)*sy,z*q*sz_*k*e*(1.1-.25*v)],-1))@B.T+np.array(c)
    F.solid(mat,bone,lambda u,v:bx(u,v),20,9,W=W);F.solid('leather2',bone,lambda u,v:bx(u,v,1.09,.05,1.08),20,6,W=W);p=(np.array([[0,.05*sy,-sz_*1.22]]))@B.T+np.array(c);F.rivets('steel',F.world(bone,p),[F.h.B[bone][:3,:3]@(B@np.array([0,0,-1.]))],.006,F.W(W))
# ------------------------------------------------------------------ the quick one
def swift(out='swift',hook=None,sv=None):
    mo=macro('female',muscle=.35,weight=-.35);mo.update({'cheek/r-cheek-bones-incr':.5,'cheek/l-cheek-bones-incr':.5,'eyes/r-eye-scale-incr':.35,'eyes/l-eye-scale-incr':.35,'eyes/r-eye-corner1-up':.4,'eyes/l-eye-corner1-up':.4,'chin/chin-width-decr':.3,'nose/nose-scale-horiz-decr':.3})
    h=make(mo,curl=((.0132,),(.0132,)))
    def pf(C,H,R,g):   # kohl round the eyes
        d=np.sqrt(((g['x']-g['ex']-.002)/1.9)**2+((g['y']-g['ey'])*1.25)**2);k=np.exp(-(d/.0125)**4)*g['front']*.80;return C*(1-k[...,None]*np.array([.88,.93,.86])),H,R
    o=paint(h,out,tone=(.82,.62,.52),lip=(.62,.30,.30),brow=(.10,.07,.07),browth=.75,red=.7,scalp=.9,scalpcol=(.05,.035,.05),paintfn=pf,seed=9,lashes=1.6)
    m=Model(h);F=Forge(m);add_head(m,h);hy=h.B['head'][1,3]
    F.suit('suit',lambda c,W:(c[:,1]<hy+.045)&(HANDS(W)<.5)&(FEET(W)<.5),off=.003,it=22)
    F.suit('leather2',lambda c,W:HANDS(W)>=.5,off=.0014,it=1,uvs=2)
    S=('leather2',.0030);SS=('steel2',.0026)
    m.tag='body'
    # layered leather body: three overlapping bands, then a fitted breast piece with seams
    am=lambda y:curve([(-.05,90),(.14,90),(.22,72),(.29,52),(.36,42),(.45,36)],y);yf=lambda u,v:lerp(.045+.030*np.abs(2*u-1),.372-.075*np.exp(-((2*u-1)/.38)**2),v)
    F.plate('leather','chest',['chest','pelvis'],lambda u,v:(2*u-1)*am(yf(u,v)),yf,nu=49,nv=24,off=.019,smooth=5,stiff=11,rim=S,shape=lambda u,v,A,Y:-.0030*np.exp(-((np.abs(wd(A))-34-30*(.2-Y))/2.2)**2)+.003*np.exp(-(wd(A)/3)**2))
    yb=lambda u,v:lerp(.045,.40-.02*np.exp(-((2*u-1)/.5)**2),v);F.plate('leather','chest',['chest','pelvis'],lambda u,v:180+(2*u-1)*am(yb(u,v)),yb,nu=37,nv=18,off=.0085,smooth=2.5,rim=S)
    for i in range(3):
        y1=.085-i*.050;F.plate('leather' if i%2 else 'leather3','chest',['chest','pelvis'],lambda u,v:u*360,lambda u,v:lerp(y1-.066-.018*np.exp(-(wd(np.deg2rad(u*360))/26)**2),y1,v),nu=48,nv=5,off=.012+.002*i,closed=True,smooth=3,stiff=3,rim=SS,rows=(1,0,0,0),W={'chest':.75-.35*i,'pelvis':.25+.35*i},shape=lambda u,v,A,Y:.005*(1-v))
    belt(F,'leather2',.045,.036,.026,.012,phase=40,W={'pelvis':1.},buckle='steel2');belt(F,'leather3',.010,.024,.032,.030,phase=100,buckle='steel2',b=False)
    m.tag='skirt'
    # skirt of leather scales, split at the front
    for i in range(3):
        for k,(a0,sp) in enumerate(((52,26),(100,24),(150,26))):
            y1=.030-.058*i;F.plate('leather3' if (i+k)%2 else 'leather','pelvis',['pelvis','th_r'],lambda u,v:a0+(2*u-1)*sp,lambda u,v:lerp(y1-.078-.016*(1-np.abs(2*u-1)),y1,v),nu=11,nv=5,off=.022+.004*(2-i),smooth=3,stiff=5,rim=SS,rows=(1,0,.7,.7),mirror=True,W={'pelvis':.75-.22*i,'th_r':.25+.22*i},shape=lambda u,v,A,Y:.012*(1-v))
    m.tag='strap'
    # strap across the chest with throwing knives
    t=np.linspace(0,1,34);Y=lerp(.375,.02,t);A=np.deg2rad(lerp(-38,78,t));r=F.radius('chest',['chest','pelvis'],np.stack([A]*5),np.stack([Y]*5),smooth=1)[2]+.034;d=np.stack([np.sin(A),0*A,-np.cos(A)],-1);p=F.world('chest',d*r[:,None]+np.stack([0*Y,Y,0*Y],-1));F.ribbon('leather3',p,d,.034,F.W('chest'))
    for k in(7,11,15,19):
        dn=np.array([.55,-.80,0]);q=p[k]+d[k]*.004;sd=np.cross(dn,d[k]);sd/=np.linalg.norm(sd);dn=np.cross(d[k],sd)*1.;dn*=-1 if dn[1]>0 else 1
        G=np.stack([np.stack([q+dn*y_-sd*w_,q+dn*y_+d[k]*.004,q+dn*y_+sd*w_]) for y_,w_ in((-.044,.004),(-.012,.004),(-.010,.010),(.0,.011),(.050,.009),(.078,.0005))]);F.grid('steel2',G,F.W('chest'),ref=G-d[k]*.02);F.tube('leather2',np.stack([q+dn*-.050,q+dn*-.012])+d[k]*.002,.0042,F.W('chest'))
    m.tag='shoulder'
    # shoulders
    for i in range(3):F.plate('leather' if i%2==0 else 'leather3','ua_r',['ua_r','chest'],lambda u,v:-90+(2*u-1)*(112-8*i),lambda u,v:lerp(-.050-.042*i,.082-.075*i if i==0 else .012-.042*i+.0,v),nu=25,nv=9 if i==0 else 5,off=0,rad=lambda u,v,A,Y:(np.sqrt(np.clip(1-np.clip((Y+.050)/.136,0,1)**2.3,0,1))*.068+.004 if i==0 else .068-.004*i+0*u)+.008,rim=SS,rows=(1,0,.8,.8),mirror=True,W={'ua_r':.6+.2*i,'chest':.4-.2*i},shape=lambda u,v,A,Y:.007*(1-v)**2+.007*np.cos(A+np.pi/2))
    m.tag='arm'
    # bracers with steel splints and straps
    F.plate('leather','fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(-.245,-.050,v),nu=24,nv=10,off=.005,closed=True,rim=S,rows=(1,1,0,0),mirror=True,smooth=2)
    for a in(-150,-180,-210):F.plate('steel2','fa_r',['fa_r'],lambda u,v:a+(2*u-1)*12,lambda u,v:lerp(-.232+.012*np.abs(2*u-1),-.068-.012*np.abs(2*u-1),v),nu=5,nv=8,off=.0095,mirror=True,smooth=1.5,shape=lambda u,v,A,Y:.003*(1-np.abs(2*u-1)))
    for y in(-.215,-.150,-.085):F.plate('leather3','fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(y-.008,y+.008,v),nu=24,nv=3,off=.013,closed=True,mirror=True,smooth=2,stiff=3)
    m.tag='leg'
    # legs: strapped thighs, knee pieces, tall boots
    for y,t_ in((-.17,.006),(-.23,-.006)):F.plate('leather3','th_r',['th_r'],lambda u,v:u*360,lambda u,v:lerp(y-.014,y+.014,v)+t_*np.sin(np.deg2rad(u*360)),nu=30,nv=3,off=.007,closed=True,mirror=True,smooth=2)
    pouch(F,'leather',[.118,-.200,.010],[.026,.046,.022],-1.35,{'th_r':1.},'th_r');pouch(F,'leather',[-.150,-.005,-.055],[.036,.040,.022],1.1,{'pelvis':1.});pouch(F,'leather3',[-.155,.0,.045],[.030,.034,.020],1.9,{'pelvis':1.})
    F.plate('leather3','sn_r',['sn_r'],lambda u,v:(2*u-1)*78,lambda u,v:lerp(-.080-.03*(1-np.abs(2*u-1)),.060,v),nu=19,nv=11,off=.012,mirror=True,smooth=2,rim=SS,W={'sn_r':.55,'th_r':.45},shape=lambda u,v,A,Y:.010*np.cos(A)*np.exp(-(Y/.04)**2)+.003*np.exp(-(wd(A)/7)**2))
    F.plate('leather2','sn_r',['sn_r'],lambda u,v:u*360,lambda u,v:lerp(-.440,-.085+.0,v)-.02*np.cos(np.deg2rad(u*360))*0,nu=28,nv=18,off=.0075,closed=True,rim=S,rows=(0,1,0,0),mirror=True,smooth=2,shape=lambda u,v,A,Y:.0025*noise(u*2,v*4))
    F.plate('leather','sn_r',['sn_r'],lambda u,v:(2*u-1)*62,lambda u,v:lerp(-.36,-.12,v),nu=15,nv=12,off=.012,mirror=True,smooth=2,rim=SS,shape=lambda u,v,A,Y:.005*np.exp(-(wd(A)/8)**2))
    for y in(-.37,-.30,-.23,-.16):F.plate('leather3','sn_r',['sn_r'],lambda u,v:u*360,lambda u,v:lerp(y-.008,y+.008,v),nu=26,nv=3,off=.0165,closed=True,mirror=True,smooth=2,stiff=3)
    boots(F,'leather2','leather3',big=.93)
    m.tag='hood'
    # cowl, hood, mask
    for i,(y0,y1,o_) in enumerate(((.335,.445,.040),(.395,.500,.026))):
        F.plate('cloth','chest',['chest','head'],lambda u,v:u*360,lambda u,v:lerp(y0,y1,v)+(-.035 if i==0 else -.012)*np.cos(np.deg2rad(u*360))+.006*np.sin(np.deg2rad(u*360*3+40)),nu=56,nv=13,off=o_,closed=True,smooth=4,stiff=5,cz=.012,W={'chest':.8,'head':.2},shape=lambda u,v,A,Y:.018*np.sin(np.pi*v)+.006*np.sin(v*17+np.sin(A*2+i)*2.2+A)+.004*noise(u*3,v)-.012*(1-v)**3)
    c=np.array([0,o.ey+.002,o.ez+.075]);el=lambda v:lerp(-66,90,v**.95);ao=lambda e:np.where(e>47,0,curve([(-70,24),(-45,38),(-20,50),(5,55),(25,49),(38,34),(45,14),(47,0)],e))
    P=F.dome('cloth',c,lambda u,v:ao(el(v))+((3*u*u-2*u*u*u)*.4+u*.6)*(360-2*ao(el(v))),lambda u,v:el(v),53,38,.020,smooth=4,rmin=.092,shape=lambda u,v,A,E:.026*np.exp(-((np.abs(wd(A))-180)/46)**2)*np.exp(-((E-.55)/.55)**2)+.0035*np.sin(E*15+np.sin(A*2)*2)*sst(20,75,np.abs(wd(A)))+.012*np.exp(-(np.sin(A)*np.cos(E)/.12)**2)*sst(.2,.8,E)+.010*np.exp(-((u-.0)/.05)**2)+.010*np.exp(-((u-1)/.05)**2))
    k=np.nonzero(el(np.linspace(0,1,38))<46)[0];F.tube('cloth',np.concatenate([P[k,0],P[k[::-1],-1]]),.0058,F.W('head'),sides=6)
    m.tag='mask';F.dome('mask',c,lambda u,v:(2*u-1)*(78),lambda u,v:lerp(-62,-15-7*np.abs(2*u-1)**1.5+3.5*np.exp(-((2*u-1)/.12)**2),v),41,24,.0040,smooth=1.1,stiff=3,rim=('leather2',.0018),edges=(0,1,0,0),shape=lambda u,v,A,E:.0014*np.sin(v*22+np.abs(2*u-1)*5)*np.abs(2*u-1))
    m.tag='fringe'
    # some hair falling out of the hood
    r=np.random.default_rng(5);col,V,N=lowcol(F,o);n=26;sg=np.where(r.random(n)<.5,-1.,1.);a=r.uniform(.25,.95,n);R=np.stack([sg*(.012+.052*a),o.ey+.078-.030*a**2,np.full(n,o.ez-.0)+.012*a],1);R=np.array([col(q,.004) for q in R]);F.locks('hair',R,col(R,None),np.stack([sg*(.55+.3*a),-.55-.3*a,-.35+0*a],1),.10+.07*a,.020,segs=7,fall=1.3,curl=.07,collide=col,seed=8,lift=.007)
    m.tag='arms_item';dagger(F,'weapon','r');dagger(F,'hd_l','l')
    m.flags=[['chest',[-.045,.385,.100,-26],.13,.22,1.02,[.110,.022,.125],[.30,.08,.32],.12,.45],['chest',[.055,.385,.100,-20],.11,.18,.82,[.110,.022,.125],[.30,.08,.32],.12,.5],['pelvis',[0,.02,.135,-6],.24,.34,.56,[.050,.018,.062],[.22,.07,.24],.05,.35],['pelvis',[0,.030,-.150,4],.11,.13,.50,[.050,.018,.062],[.22,.07,.24],.03,.35]]
    m.tag=''
    if hook:hook(F,m,h,o)
    m.bake();m.save('bin/%s.bin'%(sv or out),{'sh':h.sh,'fa':h.fa_len,'blade':.56,'scale':.97})
# ------------------------------------------------------------------ the old wizard
def mage(out='mage',hook=None,sv=None):
    mo=macro('male','old',muscle=-.2,weight=-.4);mo2=macro('male','young',muscle=-.2,weight=-.3);mm={}
    for k,w in mo.items():mm[k]=mm.get(k,0)+w*.72
    for k,w in mo2.items():mm[k]=mm.get(k,0)+w*.28
    mm.update({'nose/nose-hump-incr':.6,'nose/nose-scale-vert-incr':.35,'cheek/r-cheek-bones-incr':.5,'cheek/l-cheek-bones-incr':.5,'eyes/r-eye-eyefold-down':.5,'eyes/l-eye-eyefold-down':.5})
    h=make(mm,curl=((.0190,),.42));o=paint(h,out,tone=(.80,.61,.52),lip=(.62,.38,.35),beard=1.1,beardcol=(.66,.65,.64),brow=(.86,.85,.83),browth=2.0,age=.95,red=1.1,scalp=.85,scalpcol=(.62,.61,.60),seed=12)
    m=Model(h);F=Forge(m);add_head(m,h);hy=h.B['head'][1,3];E=('gold',.0030)
    k=h.W[h.F['body'][:,:,0]].mean(1);P,Q,U,W,w=skin_part(h,(HANDS(k)>=.4));m.add('body',P,Q,U,W,weld=w)
    F.suit('cloth2',lambda c,W:(ARMS(W)<.5)&(c[:,1]<hy+.030)&(c[:,1]>.95),off=.006,it=14,uvs=1.6)
    m.tag='robe'
    # robe: bodice and a skirt that swings with the legs
    tr=lambda n,a,b:np.stack(np.meshgrid(np.linspace(0,a,n),b),-1)
    F.plate('cloth','chest',['chest','pelvis'],lambda u,v:u*360,lambda u,v:lerp(-.03,.375+.02*np.abs(np.sin(np.deg2rad(u*360))),v),nu=64,nv=22,off=.016,closed=True,smooth=4,stiff=3,shape=lambda u,v,A,Y:.0035*np.sin(A*11+np.sin(Y*13)*1.4)*(1-v)**1.2+.003*noise(u*4,v*2)+.004)
    def sk(y0,y1,r0,r1,mat,nu,nv,am,fn,seed,ph,rim=None,open_=0.,off=0.):
        def Wf(u,v,A,Y,P):
            o_=np.zeros(u.shape+(17,));s=np.sin(A);r_=sst(-.45,.45,s);d=sst(.0,.42,y0-Y)*.78;e=sst(.42,.95,y0-Y)*.55;o_[...,IX['pelvis']]=1-d;o_[...,IX['th_r']]=d*r_*(1-e);o_[...,IX['th_l']]=d*(1-r_)*(1-e);o_[...,IX['sn_r']]=d*r_*e;o_[...,IX['sn_l']]=d*(1-r_)*e;return o_
        def rad(u,v,A,Y):
            t=(y0-Y)/(y0-y1);b=F.radius('pelvis',['pelvis','chest','th_r','th_l'],A,np.maximum(Y,-.16),smooth=4,stiff=5);f=fn*A+ph+1.3*np.sin(A*3+seed);fold=(np.abs(np.sin(f/2))**1.4*2-1)*am*t**.75+.35*am*np.sin(A*fn*.53+seed*2+t*2)*t+.007*noise(u*3+seed,v*2)*t
            return lerp(b+.014,lerp(r0,r1,t),sst(.0,.30,t))+fold+off
        return F.plate(mat,'pelvis',['pelvis'],lambda u,v:open_+u*(360-2*open_),lambda u,v:lerp(y1,y0,v)+.010*np.sin(u*40)*(1-v)**6,nu=nu,nv=nv,off=0,rad=rad,closed=open_==0,W=Wf,rim=rim,rows=(1,0,1,1),smooth=3)
    sk(.12,-.945,.17,.285,'cloth2',88,30,.018,19,1.,0.);sk(.12,-.90,.20,.345,'cloth',110,34,.026,23,2.,.6,rim=('gold',.0035),open_=17,off=.012)
    m.tag='hem'
    # embroidered border along the hem and the front edges of the over-robe
    def band(yv,av,uv,mat='embroid'):pass
    (P1,),(L,Ww)=sk(.12,-.90,.20,.345,'none',110,34,.026,23,2.,.6,open_=17,off=.0155);del m.parts['none']
    nh=4;F.grid('embroid',P1[:nh],Ww[:nh],uv=np.stack(np.meshgrid(np.linspace(0,14,110),np.linspace(.245,.005,nh)),-1),ref=P1[:nh]*[0,1,0])
    for s_ in(0,1):
        q=P1[:,:6] if s_==0 else P1[:,-6:];w=Ww[:,:6] if s_==0 else Ww[:,-6:];F.grid('embroid',q,w,uv=np.stack(np.meshgrid(np.linspace(.245,.005,6),np.linspace(0,7.5,34)),-1)[...,::-1],ref=q*[0,1,0])
    m.tag='belt'
    # sash and belt
    F.plate('sash','pelvis',['pelvis','chest'],lambda u,v:u*360,lambda u,v:lerp(.055,.165,v)-.008*np.cos(np.deg2rad(u*360)),nu=60,nv=17,off=.030,closed=True,smooth=4,stiff=5,shape=lambda u,v,A,Y:.0045*np.sin(v*26+np.sin(A*2)*1.6)+.006*np.sin(np.pi*v))
    belt(F,'leather',.085,.040,.042,.006,buckle='gold',W={'pelvis':.8,'chest':.2})
    pouch(F,'leather',[.185,.035,-.045],[.040,.048,.026],-1.1,{'pelvis':1.});pouch(F,'leather2',[.185,.030,.055],[.032,.040,.022],-1.8,{'pelvis':1.})
    m.tag='book'
    # book on a chain at the left hip
    B=rodr(np.array([0,1.,0]),1.25)
    for mt,k in(('leather',1.),('page',.93)):F.solid(mt,'pelvis',lambda u,v:(np.stack([np.sign(np.sin(u*6.283+.001))*np.minimum(np.abs(np.sin(u*6.283))*1.6,1)*.062*k,(2*v-1)*.085*k,np.sign(np.cos(u*6.283+.001))*np.minimum(np.abs(np.cos(u*6.283))*1.6,1)*(.018 if k==1 else .015)],-1))@B.T+np.array([-.215,-.045,-.02]),16,2,W={'pelvis':.8,'th_l':.2})
    F.tube('gold',F.world('pelvis',np.array([[-.165,.10,-.05],[-.20,.07,-.045],[-.215,.04,-.02]])),.003,F.W('pelvis'))
    m.tag='sleeve'
    # wide sleeves over tight ones
    F.suit('cloth2',lambda c,W:(W[:,IX['fa_r']]+W[:,IX['fa_l']]>.45),off=.005,it=8,uvs=1.6)
    F.plate('cloth','ua_r',['ua_r','chest'],lambda u,v:u*360,lambda u,v:lerp(-.31,.085,v),nu=32,nv=18,off=0,closed=True,mirror=True,W=lambda u,v,A,Y,P:(F.W('ua_r')*sst(.11,.0,Y)[...,None]+F.W('chest')*(1-sst(.11,.0,Y))[...,None])*sst(-.33,-.24,Y)[...,None]+F.W('fa_r')*(1-sst(-.33,-.24,Y))[...,None],rad=lambda u,v,A,Y:.066+.010*(1-v)-.030*sst(.02,.085,Y)+.0035*np.sin(Y*70+np.sin(A*2)*2)+.004*noise(u*2,v*3))
    def sl(u,v):
        a=u*2*np.pi;r=lerp(.112,.066,v**.8);d=.13*(1-v)**1.5;f=.010*np.sin(a*7+1)*(1-v)**.7;hang=np.clip(-np.cos(a+.0),0,1)*0
        return np.stack([(r+f)*np.sin(a),lerp(-.265,.045,v)+0*a-.05*(1-v)**2*np.clip(np.cos(a)*0+np.sin(a)*0,0,1),(r+f)*np.cos(a)-d*sst(-.2,1,-np.cos(a))],-1)
    P_=F.solid('cloth','fa_r',sl,40,16,mirror=True);q=P_[0];
    for mr,s_ in((1,'r'),(-1,'l')):
        z=P_*[mr,1,1];F.grid('embroid',z[:4]+normals(z.reshape(-1,3),tris(np.stack([np.arange(39),np.arange(1,40),np.arange(41,80),np.arange(40,79)],1))).reshape(16,40,3)[1:2]*0,F.W('fa_'+s_),closed=True,uv=np.stack(np.meshgrid(np.linspace(0,5,41),np.linspace(.005,.245,4)),-1)) if False else None
        F.tube('gold',z[0],.0036,F.W('fa_'+s_),closed=True);F.tube('gold',z[3],.0022,F.W('fa_'+s_),closed=True)
    m.tag='mantle'
    # mantle: two layers over the shoulders
    def man(y0,y1,off,k,mat):
        yy=lambda u,v:lerp(y0-.05*np.exp(-(wd(np.deg2rad(u*360))/34)**2)-.05*np.exp(-((np.abs(wd(np.deg2rad(u*360)))-180)/40)**2),y1,v)
        def rad(u,v,A,Y):
            t=1-v;w_=np.abs(np.sin(A));return lerp(.070,lerp(.165,.262,w_**1.3)*k,sst(0,1,t)**.62)+.006*np.sin(A*17+1.2*np.sin(A*3))*t+.003*noise(u*3,v*2)
        (p,),(L,w)=F.plate(mat,'chest',['chest'],lambda u,v:u*360,lambda u,v:yy(u,v)+.0,nu=72,nv=16,off=off,rad=rad,closed=True,rim=E,rows=(1,0,0,0),W=lambda u,v,A,Y,P:F.W('chest')*(1-sst(.55,1,np.abs(np.sin(A)))*.45*(1-v))[...,None]+(np.where(np.sin(A)[...,None]>0,F.W('ua_r'),F.W('ua_l')))*(sst(.55,1,np.abs(np.sin(A)))*.45*(1-v))[...,None])
        n=normals(p.reshape(-1,3),tris(np.array([[i*72+j,i*72+(j+1)%72,(i+1)*72+(j+1)%72,(i+1)*72+j] for i in range(15) for j in range(72)]))).reshape(16,72,3);n*=np.sign((n*(p-[0,1.2,0])).sum());b=p[:3]+n[:3]*.0022
        F.grid('embroid',b,w[:3],closed=True,uv=np.stack(np.meshgrid(np.linspace(0,9,73),np.linspace(.005,.245,3)),-1),ref=p[:3]-n[:3]*.02);return p
    man(.170,.440,.010,1.06,'cloth');man(.255,.448,.024,.98,'cloth2')
    F.plate('cloth2','chest',['chest','head'],lambda u,v:u*360,lambda u,v:lerp(.420,.500,v)+.012*-np.cos(np.deg2rad(u*360)),nu=40,nv=5,off=.016,closed=True,smooth=3,stiff=3,cz=.012,rim=E,rows=(0,1,0,0),W={'chest':.7,'head':.3},shape=lambda u,v,A,Y:.010*(1-v)+.004)
    m.tag='clasp'
    # clasp with a stone
    F.solid('goldwork','chest',lambda u,v:np.stack([.034*np.sin(v*1.57)*np.sin(u*6.283),.345+.034*np.sin(v*1.57)*np.cos(u*6.283),-.176-.014*np.cos(v*1.57)],-1),20,6,ref=[[[0,.345,.1]]]);F.solid('gem','chest',lambda u,v:np.stack([.019*np.sin(v*1.57)*np.sin(u*6.283),.345+.023*np.sin(v*1.57)*np.cos(u*6.283),-.186-.014*np.cos(v*1.57)],-1),14,6,ref=[[[0,.345,.1]]])
    boots(F,'leather','leather2')
    m.tag='hair'
    # hair, beard, circlet
    r=np.random.default_rng(2);col,V,N=lowcol(F,o,.050);R,Nn=scalp(o,V,N,r,640,-.006);s=np.sign(R[:,0]+r.normal(0,.004,len(R)));up=np.clip((R[:,1]-o.ey-.05)/.07,0,1)
    fl=Nn*.18+np.stack([s*(.55*up+.25),-.75+.55*up,.55*up+.45],1);LL=np.minimum(.30-.05*r.random(len(R)),np.where(R[:,2]>o.ez+.10,.30,(R[:,1]-h.B['ua_r'][1,3]-.055)*1.12));F.locks('hair',R,Nn,fl,LL,np.where(R[:,2]<o.ez+.035,.019,.028),segs=9,fall=2.6,curl=.045,collide=col,seed=3,lift=.008,tint=(.75,1.12))
    beard(F,o,'hair',330,.36,.026,7,fall=.9,down=.5,add=.050)
    m.tag='circlet';c=np.array([0,o.ey+.004,o.ez+.078]);F.dome('gold',c,lambda u,v:u*360,lambda u,v:lerp(21,26,v)+9*np.cos(np.deg2rad(u*360))-6,48,3,.0165,closed=True,smooth=3,rmin=.08,shape=lambda u,v,A,E:.002*np.sin(v*3.14));p=P_=None
    rr,_=F.sph(c,np.zeros((3,3)),np.full((3,3),np.deg2rad(27)),smooth=1);z=-np.cos(np.deg2rad(27))*(rr[1,1]+.018)+c[2];y=c[1]+np.sin(np.deg2rad(27))*(rr[1,1]+.018)
    F.solid('gold','head',lambda u,v:np.stack([.015*np.sin(v*1.57)*np.sin(u*6.283),y+.021*np.sin(v*1.57)*np.cos(u*6.283),z-.005*np.cos(v*1.57)],-1),14,5,model=True,ref=[[[0,y,z+.1]]]);F.solid('gem','head',lambda u,v:np.stack([.0095*np.sin(v*1.57)*np.sin(u*6.283),y+.0145*np.sin(v*1.57)*np.cos(u*6.283),z-.003-.008*np.cos(v*1.57)],-1),12,5,model=True,ref=[[[0,y,z+.1]]])
    m.tag='arms_item'
    # staff: twisted wood holding a crystal
    sw=lambda y:np.stack([.007*np.sin(y*7),0*y+y,.006*np.cos(y*5.3)],-1)
    y=np.linspace(-.98,.50,40);F.tube('wood',F.world('weapon',sw(y)),.0150+.0035*np.sin(y*21)+.004*sst(.3,.5,y),F.W('weapon'),sides=9);
    for i in range(5):
        a=i*2*np.pi/5;t=np.linspace(0,1,16);R_=.016+.062*np.sin(t*2.75)**1.0;an=a+t*1.5;F.tube('wood',F.world('weapon',np.stack([R_*np.cos(an),.47+.36*t,R_*np.sin(an)],-1)+sw(np.array(.5))*[1,0,1]),.0105*(1-.75*t)+.001,F.W('weapon'),sides=6)
    for y0,h_ in((.455,.030),(-.12,.014),(.13,.014),(-.97,.05)):F.solid('gold','weapon',lambda u,v:sw(lerp(y0,y0+h_,v))+np.stack([(.0225+.003*np.sin(v*3.14))*np.sin(u*6.283),0*u,(.0225+.003*np.sin(v*3.14))*np.cos(u*6.283)],-1),14,4)
    F.solid('leather','weapon',lambda u,v:sw(lerp(-.105,.13,v))+np.stack([(.0185+.0015*np.sin(v*60+u*6.283))*np.sin(u*6.283),0*u,(.0185+.0015*np.sin(v*60+u*6.283))*np.cos(u*6.283)],-1),12,30)
    # crystal, flat faces
    cy=.655
    for j in range(6):
        a0,a1=j*np.pi/3,(j+1)*np.pi/3;q=lambda a,r,y_:F.world('weapon',np.array([r*np.cos(a),y_,r*np.sin(a)])+sw(np.array(.5))*[1,0,1])
        for (r0,y0),(r1,y1) in(((.001,cy-.115),(.036,cy-.035)),((.036,cy-.035),(.032,cy+.030)),((.032,cy+.030),(.001,cy+.125))):F.grid('crystal',np.array([[q(a0,r0,y0),q(a1,r0,y0)],[q(a0,r1,y1),q(a1,r1,y1)]]),F.W('weapon'),ref=F.world('weapon',np.array([[[0,cy,0]]])),tint=.8+.1*(j%3))
    m.tag=''
    if hook:hook(F,m,h,o)
    m.bake();m.save('bin/%s.bin'%(sv or out),{'sh':h.sh,'fa':h.fa_len,'blade':.66,'scale':1.0})
# ------------------------------------------------------------------ the greatsword
def great(out='great',hook=None,sv=None):
    mo=macro(muscle=1.,weight=.45);mo.update({'head/head-square':.5,'chin/chin-width-incr':.6,'chin/chin-prominent-incr':.5,'nose/nose-width2-incr':.4,'nose/nose-hump-incr':.5,'forehead/forehead-trans-forward':.6,'eyes/r-eye-eyefold-down':.7,'eyes/l-eye-eyefold-down':.7,'eyebrows/eyebrows-trans-down':.6,'torso/torso-vshape-incr':.4})
    h=make(mo,curl=((.0178,),(.0178,)))
    def pf(C,H,R,g):  # war paint and a scar
        S_=g['smooth'];x,X,y=g['x'],g['X'],g['y'];n=g['mid']*.0010+g['fine']*.0006;b=S_(.0165,.0125,np.abs(y-(g['ey']-.003))+n*2.5)*S_(.082,.070,x)*(np.clip(1.05+.22*g['mid']+.18*g['fine'],.25,1))*(g['z']<g['ez']+.06)
        for q in(.030,.040):b=np.maximum(b,S_(.0036,.0022,np.abs(x-q-(g['ey']-.02-y)*.10)+n)*S_(g['ey']-.066,g['ey']-.052,y)*S_(g['ey']-.012,g['ey']-.018,y)*np.clip(.9+.25*g['mid'],.2,1)*g['front'])
        b=b*(1-.75*np.exp(-(((x-g['ex'])/.017)**2+((y-g['ey'])/.0075)**2)**2));C=C*(1-b[...,None]*.74)+np.array([.10,.05,.05])*b[...,None]*.74
        d=np.abs((X+.036)-(y-g['ey'])*.22)+n*.6;k=np.exp(-(d/.0016)**2)*S_(g['ey']-.045,g['ey']-.030,y)*S_(g['ey']+.052,g['ey']+.040,y)*g['front'];C=C*(1-k[...,None]*.45)+np.array([.86,.60,.54])*k[...,None]*.45;H=H-k*2.2;return C,H,R+.10*b
    o=paint(h,out,tone=(.74,.52,.41),beard=1.2,beardcol=(.26,.12,.06),brow=(.24,.11,.06),browth=1.5,age=.55,red=1.25,scalp=.95,scalpcol=(.20,.09,.045),paintfn=pf,seed=21)
    m=Model(h);F=Forge(m);add_head(m,h);hy=h.B['head'][1,3];G=('bronze',.0040);S=('leather2',.0042)
    k=h.W[h.F['body'][:,:,0]].mean(1);c_=h.V[h.F['body'][:,:,0]].mean(1);P,Q,U,W,w=skin_part(h,((ARMS(k)>.25)|(c_[:,1]>hy-.10))&~head_faces(h)&(FEET(k)<.5)&(c_[:,1]>.8)&(HANDS(k)<.5));tn=1+.05*noise(U[:,0]*3,U[:,1]*3);C=np.ones((len(P),4));C[:,1]=0;C[:,2]=tn;m.add('body',P,Q,U,W,weld=w,C=C)
    F.suit('mail',lambda c,W:(ARMS(W)<.35)&(c[:,1]<hy-.02)&(c[:,1]>.80),off=.006,it=12);F.suit('trouser',lambda c,W:(c[:,1]<=.98)&(FEET(W)<.6)&(ARMS(W)<.4),off=.010,it=12,puff=lambda V:.007+.006*np.sin(V[:,1]*46+np.sin(V[:,0]*30)*1.5+V[:,2]*22)*sst(.62,.50,V[:,1])+.003*np.sin(V[:,1]*70+V[:,2]*40))
    F.suit('leather2',lambda c,W:HANDS(W)>=.5,off=.0018,it=1,uvs=2)
    m.tag='chest'
    # riveted leather coat front and back
    am=lambda y:curve([(-.05,92),(.12,92),(.20,80),(.27,58),(.34,46),(.45,42)],y);yf=lambda u,v:lerp(-.03,.392-.085*np.exp(-((2*u-1)/.34)**2),v)
    (p,),(L,_)=F.plate('leather','chest',['chest','pelvis'],lambda u,v:(2*u-1)*am(yf(u,v)),yf,nu=49,nv=26,off=.015,smooth=3,stiff=3,rim=S,shape=lambda u,v,A,Y:-.004*np.exp(-(wd(A)/2.2)**2)+.0025*np.sin(np.clip(((Y+.03)/.062)%1,0,1)*np.pi)**.5)
    yb=lambda u,v:lerp(-.03,.40,v);F.plate('leather','chest',['chest','pelvis'],lambda u,v:180+(2*u-1)*am(yb(u,v)),yb,nu=37,nv=18,off=.015,smooth=3,stiff=3,rim=S)
    rv=[];rn=[]
    for i in range(3,24,4):
        for j in range(3,47,5):q=p[i,j];n=np.cross(p[i,j+1]-p[i,j-1],p[i+1,j]-p[i-1,j]);n*=np.sign(n@(q-[0,q[1],.02]));rv.append(q);rn.append(n)
    F.rivets('bronze',rv,rn,.0068,F.W('chest'))
    m.tag='wheel'
    # steel plate over the heart hung from crossed straps, with an engraved wheel
    for sg in(1,-1):
        t=np.linspace(0,1,30);Y=lerp(.405,.03,t);A=np.deg2rad(sg*lerp(-34,84,t));r=F.radius('chest',['chest','pelvis'],np.stack([A]*5),np.stack([Y]*5),smooth=1)[2]+.0245+.003*(sg>0);d=np.stack([np.sin(A),0*A,-np.cos(A)],-1);F.ribbon('leather2',F.world('chest',d*r[:,None]+np.stack([0*Y,Y,0*Y],-1)),d,.046,F.W('chest'),thick=.0035)
    y0=.262;r=F.radius('chest',['chest'],np.zeros((5,5)),np.full((5,5),y0),smooth=1)[2,2]+.031
    F.solid('steel','chest',lambda u,v:np.stack([.066*np.sin(v*1.57)*np.sin(u*6.283),y0+.066*np.sin(v*1.57)*np.cos(u*6.283),-r-.004-.018*np.cos(v*1.57)],-1),32,9,ref=[[[0,y0,.1]]]);F.solid('bronzework','chest',lambda u,v:np.stack([lerp(.050,.074,v)*np.sin(u*6.283),y0+lerp(.050,.074,v)*np.cos(u*6.283),-r-.006-.011*np.sin(v*3.14)],-1),40,5,ref=[[[0,y0,.1]]],uv=np.stack(np.meshgrid(np.linspace(0,3,41),np.linspace(.02,.23,5)),-1))
    m.tag='girdle'
    # girdle
    F.plate('leather2','pelvis',['pelvis','chest'],lambda u,v:u*360,lambda u,v:lerp(.030,.140,v)-.010*np.cos(np.deg2rad(u*360)),nu=56,nv=9,off=.028,closed=True,smooth=4,stiff=5,rim=G,rows=(1,1,0,0),shape=lambda u,v,A,Y:.004*np.sin(np.pi*v))
    belt(F,'leather',.062,.046,.038,.0,buckle='bronze',b=False);rb=F.radius('pelvis',['pelvis','chest'],np.zeros((5,5)),np.full((5,5),.085),smooth=1)[2,2]+.058
    F.solid('bronzework','pelvis',lambda u,v:np.stack([lerp(.0,.060,v)*np.sin(u*6.283)+.0,.084+lerp(.0,.060,v)*np.cos(u*6.283),-rb-.012*np.cos(v*1.57)],-1),32,6,ref=[[[0,.084,.1]]],uv=np.stack(np.meshgrid(np.linspace(0,2,33),np.linspace(.02,.23,6)),-1));F.solid('bronze','pelvis',lambda u,v:np.stack([.022*np.sin(v*1.57)*np.sin(u*6.283),.084+.022*np.sin(v*1.57)*np.cos(u*6.283),-rb-.010-.016*np.cos(v*1.57)],-1),18,6,ref=[[[0,.084,.1]]])
    m.tag='kilt'
    # kilt of studded straps over pelts
    for k_ in range(15):
        a=24+k_*22.3;sr=np.sin(np.deg2rad(a));wt={'pelvis':.42,('th_r' if sr>0 else 'th_l'):.58} if abs(sr)>.3 else {'pelvis':.5,'th_r':.25,'th_l':.25};ln=.27+.03*np.sin(k_*2.3)
        (p,),_=F.plate('leather' if k_%2 else 'leather3','pelvis',['pelvis','th_r','th_l'],lambda u,v:a+(2*u-1)*10.2,lambda u,v:lerp(.045-ln,.045,v)-.012*(1-np.abs(2*u-1))*(v<.1),nu=5,nv=9,off=.034+.004*(k_%2),smooth=3,stiff=7,rim=('leather2',.0024),rows=(1,0,1,1),W=wt,shape=lambda u,v,A,Y:.030*(1-v)**1.2)
        q=p[1:8:2,2];F.rivets('bronze',q+(q-[0,0,.0])*[1,0,1]*.012,(q*[1,0,1]),.0075,F.W(wt))
    m.tag='fur'
    # fur over the shoulders, lying on a hide
    def hide(u,v,A,Y):t=1-v;s=np.abs(np.sin(A));return lerp(.078,lerp(.185,.285,s**1.4),np.clip(t,0,1)**.62)
    hy_=lambda u,v:lerp(.262-.055*np.exp(-((np.abs(wd(np.deg2rad(u*360)))-180)/60)**2),.462,v)
    Wh=lambda u,v,A,Y,P:F.W('chest')*(1-sst(.6,1,np.abs(np.sin(A)))*.5*(1-v))[...,None]+np.where(np.sin(A)[...,None]>0,F.W('ua_r'),F.W('ua_l'))*(sst(.6,1,np.abs(np.sin(A)))*.5*(1-v))[...,None]
    (p,),(L,ww)=F.plate('leather3','chest',['chest'],lambda u,v:44+u*272,hy_,nu=60,nv=10,off=.0,rad=hide,W=Wh)
    r=np.random.default_rng(9);n=820;i=np.sort(9*r.random(n)**.95)[::1];j=r.random(n)*59;i0,j0=i.astype(int).clip(0,8),j.astype(int).clip(0,58);fi,fj=(i-i0)[:,None],(j-j0)[:,None];pt=(p[i0,j0]*(1-fj)+p[i0,j0+1]*fj)*(1-fi)+(p[i0+1,j0]*(1-fj)+p[i0+1,j0+1]*fj)*fi;dn=p[i0,j0]-p[i0+1,j0];dn/=np.linalg.norm(dn,axis=1,keepdims=True);du=p[i0,j0+1]-p[i0,j0];nn=np.cross(du,dn);nn/=np.linalg.norm(nn,axis=1,keepdims=True);nn*=np.sign((nn*(pt-[0,1.2,0])).sum(1))[:,None]
    wj=ww[i0,j0]
    for k_ in range(n):F.locks('fur',pt[k_:k_+1],nn[k_:k_+1],(dn[k_]*1.0+nn[k_]*.55+r.normal(0,.25,3))[None],.080,.036,segs=3,fall=.9,curl=.08,seed=int(k_),tint=(.62,1.2),W={b:wj[k_][IX[b]] for b in('chest','ua_r','ua_l')})
    m.tag='shoulder'
    # one armoured shoulder on the left, spiked lames
    ml=lambda fn:fn
    n0={k_:len(v) for k_,v in m.parts.items()}
    for i in range(4):F.plate('steel' if i%2==0 else 'steel2','ua_r',['ua_r','chest'],lambda u,v:-90+(2*u-1)*(118-6*i),lambda u,v:lerp(-.060-.046*i,.098 if i==0 else .010-.046*i,v),nu=31,nv=12 if i==0 else 5,off=0,rad=lambda u,v,A,Y:(np.sqrt(np.clip(1-np.clip((Y+.060)/.162,0,1)**2.4,0,1))*.108+.004 if i==0 else .110-.008*i+0*u)+.014,rim=G,rows=(1,0,.8,.8),mirror=True,W={'ua_r':.55+.15*i,'chest':.45-.15*i},shape=lambda u,v,A,Y:.010*(1-v)**2+.012*np.cos(A+np.pi/2)+.006*np.exp(-((2*u-1)/.08)**2))
    for k_ in('steel','steel2','bronze'):   # keep only the left one
        v=m.parts[k_];new=v[n0.get(k_,0):];m.parts[k_]=v[:n0.get(k_,0)]+[q for q in new if q[0][:,0].mean()<0]
    m.tag='arm'
    # bracers: bronze-edged steel over fur cuffs, arm rings
    F.plate('leather','fa_r',['fa_r'],lambda u,v:u*360,lambda u,v:lerp(-.250,-.055,v),nu=26,nv=9,off=.006,closed=True,rim=S,rows=(1,1,0,0),mirror=True,smooth=2);F.plate('steel','fa_r',['fa_r'],lambda u,v:-180+(2*u-1)*74,lambda u,v:lerp(-.238,-.075,v)+.02*(np.abs(2*u-1)**2)*np.where(v>.5,-1,1),nu=19,nv=9,off=.014,mirror=True,rim=('bronze',.0032),smooth=2,shape=lambda u,v,A,Y:.006*np.exp(-((2*u-1)/.16)**2))
    F.plate('bronzework','ua_r',['ua_r'],lambda u,v:u*360,lambda u,v:lerp(-.205,-.170,v),nu=31,nv=4,off=.004,closed=True,mirror=False,rim=('bronze',.003),rows=(1,1,0,0),smooth=1.5,uv=np.stack(np.meshgrid(np.linspace(0,3,32),np.linspace(.02,.23,4)),-1))
    m.tag='boot'
    # boots wrapped in fur and straps, steel shins
    F.plate('leather2','sn_r',['sn_r'],lambda u,v:u*360,lambda u,v:lerp(-.44,-.10,v),nu=28,nv=14,off=.012,closed=True,mirror=True,smooth=2.5,shape=lambda u,v,A,Y:.003*noise(u*2,v*3));F.plate('steel','sn_r',['sn_r'],lambda u,v:(2*u-1)*70,lambda u,v:lerp(-.40,-.055+.03*(1-np.abs(2*u-1)),v),nu=23,nv=16,off=.022,mirror=True,rim=('bronze',.0036),smooth=2.5,shape=lambda u,v,A,Y:.009*np.exp(-(wd(A)/9)**2)+.012*np.exp(-((Y+.055)/.03)**2))
    for y in(-.34,-.24,-.14):F.plate('leather3','sn_r',['sn_r'],lambda u,v:u*360,lambda u,v:lerp(y-.011,y+.011,v),nu=26,nv=3,off=.030,closed=True,mirror=True,smooth=2,stiff=3)
    a=r.random(260)*2*np.pi;B=h.B['sn_r'];ra=.075+0*a;pt=F.world('sn_r',np.stack([np.sin(a)*ra,-.055-.03*r.random(260),-np.cos(a)*ra-.0],-1));nn=(np.stack([np.sin(a),0*a,-np.cos(a)],-1))@B[:3,:3].T
    F.locks('fur',pt,nn,nn*.6+[0,-1.,0],.075,.034,segs=3,fall=.6,seed=4,W='sn_r',tint=(.62,1.15));F.locks('fur',pt*[-1,1,1],nn*[-1,1,1],(nn*.6+[0,-1.,0])*[-1,1,1],.075,.034,segs=3,fall=.6,seed=5,W='sn_l',tint=(.62,1.15))
    boots(F,'leather2','leather3',big=1.10)
    m.tag='hair'
    # mane and beard
    r=np.random.default_rng(6);col,V,N=lowcol(F,o,.075,hy-.02);R,Nn=scalp(o,V,N,r,520);up=np.clip((R[:,1]-o.ey-.05)/.07,0,1);s=np.sign(R[:,0]);fl=Nn*.30+np.stack([s*.28*(1-up)+r.normal(0,.12,len(R)),-.35+.35*up,1.0+0*up],1)
    F.locks('hair',R,Nn,fl,np.minimum(.27,np.where(R[:,2]>o.ez+.10,.27,(R[:,1]-h.B['ua_r'][1,3]-.060)*1.15)),np.where(R[:,2]<o.ez+.030,.012,.028),segs=8,fall=3.0,curl=.09,collide=col,seed=2,lift=.012,tint=(.65,1.15));beard(F,o,'hair',330,.115,.020,17,fall=.8,down=.35,add=.075,curl=.10)
    m.tag='braid'
    # two braids at the temples with bronze rings
    for sg in(1,-1):
        q0=col(np.array([sg*.074,o.ey+.028,o.ez+.040]),.010);pts=[q0]
        for k_ in range(16):pts.append(col(pts[-1]+np.array([sg*.001,-.0165,-.0015]),.013))
        pts=np.array(pts);t=np.linspace(0,1,60);C0=np.stack([np.interp(t,np.linspace(0,1,17),gaussian_filter1d(pts[:,i],1.5)) for i in range(3)],-1)
        for k_ in range(3):ph=k_*2*np.pi/3;F.tube('hair_solid',C0+np.stack([.0055*np.sin(t*44+ph)*sg,0*t,.0042*np.sin(2*(t*44+ph))],-1),.0056*(1-.35*t),F.W('head'),sides=6)
        F.tube('bronze',np.stack([C0[55],C0[59]+[0,-.004,0]]),.0105,F.W('head'),sides=10)
    m.tag='arms_item'
    # the sword
    F.blade('blade','weapon',.16,1.52,.150,.128,.024,.17,fuller=.62,n=30,prof=lambda y:1-.10*np.sin(np.clip(y*1.25,0,1)*np.pi)+.10*np.exp(-((y-.03)/.05)**2))
    def runes(sz):
        r_=np.random.default_rng(3)
        for i in range(9):
            y=.34+i*.088
            for _ in range(3):
                a=r_.uniform(-.011,.011,2);b=r_.uniform(-.026,.026,2);q=np.array([[a[0],y+b[0],sz*.0072],[a[1],y+b[1],sz*.0072]]);F.tube('rune',F.world('weapon',q),.0017,F.W('weapon'),sides=4)
            F.tube('rune',F.world('weapon',np.array([[0,y-.028,sz*.0072],[0,y+.028,sz*.0072]])),.0019,F.W('weapon'),sides=4)
    runes(1);runes(-1)
    F.solid('steel2','weapon',lambda u,v:np.stack([(2*v-1)*.150,.130+.030*np.abs(2*v-1)**2*1.+(.019*(1-.45*np.abs(2*v-1))+.010*np.exp(-((np.abs(2*v-1)-1)/.10)**2))*np.sin(u*6.283),(.021-.006*np.abs(2*v-1))*np.cos(u*6.283)],-1),12,21);F.solid('bronzework','weapon',lambda u,v:np.stack([.040*np.sin(u*6.283)*(1-.25*v),lerp(.095,.205,v),.026*np.cos(u*6.283)*(1-.3*v)],-1),20,5,uv=np.stack(np.meshgrid(np.linspace(0,2,21),np.linspace(.02,.23,5)),-1))
    F.solid('leather2','weapon',lambda u,v:np.stack([(.0165+.0016*np.sin(v*90+u*6.283))*np.sin(u*6.283),lerp(-.36,.105,v),(.0150+.0016*np.sin(v*90+u*6.283))*np.cos(u*6.283)],-1),12,60);F.solid('steel2','weapon',lambda u,v:np.stack([.036*np.sin(np.pi*v)**.55*np.sin(u*6.283),-.395-.040*np.cos(np.pi*v),.026*np.sin(np.pi*v)**.55*np.cos(u*6.283)],-1),16,9)
    m.flags=[['pelvis',[0,.03,-.225,5],.17,.20,.50,[.20,.055,.025],[.45,.25,.10],.03,.45],['pelvis',[0,.03,.19,-5],.30,.36,.52,[.20,.055,.025],[.45,.25,.10],.04,.5]]
    m.tag=''
    if hook:hook(F,m,h,o)
    m.bake();m.save('bin/%s.bin'%(sv or out),{'sh':h.sh,'fa':h.fa_len,'blade':1.48,'scale':1.05,'two':True})
if __name__=='__main__':
    for n in sys.argv[1:]:globals()[n]()
