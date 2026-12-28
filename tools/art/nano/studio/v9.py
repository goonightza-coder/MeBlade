"""four suits whose armour differs in build, not just colour. usage: v9.py <Q> war,angel,beast,dome"""
import sys
import shard as H
from shard import *
from v4 import obj,closed,lit,panel,prism,disc,pmat
import v4 as V
from v7 import bulk
def base(key,A,D,au,gem,glow,fem=False,head=False,pose=None,metal=.3,rough=.24,X=None):
    st=dict(H.STYLE['azure']);st.update(glow=glow,A=A,C=au,fem=fem,tint=None,X=X or st['X']);H.stuff2(st);GR.clear()
    MT.update(A=pmat('A'+key,A,metal,rough),D=pmat('D'+key,D,.85,.32,.5),Au=pmat('Au'+key,au,1.,.2,.5),C=pmat('C'+key,gem,.55,.16),S=pmat('S'+key,'#9aa3bd',1.,.22,.3))
    F=figure('HairSample_Female' if fem else 'HairSample_Male','Vita',legs=1.17,head_k=.93,pose=pose or pose9,fine=2,head=head,suitm=H.MT_D,glove='#0c0d14');F.shells=[];F.ncast=-1;F.S=torsoS(F,st);F.st=st
    return st,F
def pose9(arm):
    V.pose4(arm)
    axis_turn(arm,'J_Bip_R_UpperArm',(0,1,0),-4);axis_turn(arm,'J_Bip_L_UpperArm',(0,1,0),4)
def limbs(F,sd,g):
    n=lambda a:'J_Bip_%s_%s'%(sd,a)
    return (limbS(F,n('UpperLeg'),n('LowerLeg'),g,('ul'+sd,'ll'+sd),.075),limbS(F,n('LowerLeg'),n('Foot'),g,('ll'+sd,'ul'+sd),.055),
            limbS(F,n('UpperArm'),n('LowerArm'),g,('ua'+sd,'la'+sd),.042),limbS(F,n('LowerArm'),n('Hand'),g,('la'+sd,'ua'+sd),.036))
def boot(F,sd,g,mt='A',trim='Au',heel=False,claw=False):
    an=F.J['J_Bip_%s_Foot'%sd];f=F.J['J_Bip_%s_ToeBase'%sd]-an;f=unit(V3(f[0],f[1],0));f=unit(f+V3(g*.08,0,0));r=V3(-f[1],f[0],0)*g;r=r if r[0]*g>0 else -r;p=lambda a,b,z:V3(an[0],an[1],0)+f*a+r*b+V3(0,0,z)
    def hull(a_,hw,tp,bt,m):
        P=[];n=8
        for a,h,t,b in zip(a_,hw,tp,bt):P+=[p(a,-h,b),p(a,-h,b+(t-b)*.45),p(a,-h*.55,t),p(a,h*.55,t),p(a,h,b+(t-b)*.45),p(a,h,b),p(a,h*.5,b-.002),p(a,-h*.5,b-.002)]
        Fc=[[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(len(a_)-1) for j in range(n)]+[list(range(n)),list(range((len(a_)-1)*n,len(a_)*n))]
        obj(P,Fc,m,bev=.004,smooth=False)
    w_=.82 if heel else 1.
    hull([-.062,-.020,.050,.120],[.034*w_,.046*w_,.048*w_,.047*w_],[.115,.150,.120,.078],[.022,.022,.018,.006],'D')
    hull([.045,.110,.190,.262 if not heel else .235],[.052*w_,.053*w_,.040*w_,.008],[.088,.092,.056,.020],[.014,.004,.002,.004],mt)
    hull([-.085,-.035,.000],[.026*w_,.050*w_,.052*w_],[.100,.120,.095],[.030,.028,.030],mt)
    for b in(-1,1):lit([p(-.05,b*.052*w_,.062),p(.05,b*.056*w_,.050),p(.17,b*.047*w_,.030),p(.24,b*.018,.020)],.0026,trim)
    if claw:
        for b in(-.035,0,.035):leaf([p(.20,b,.040),p(.27,b*1.3,.040),p(.315,b*1.5,.004)],.013,(0,0,1),'Au',.7,cut=False)
def helm_base(F,sx=.080,sz=.112,mt='A',z0=.124,face=True):
    c=F.headP+V3(0,-.016,z0);F.hc=c
    def f(P):
        x,y,z=P.T;q=P.copy();dn=np.clip(-z,0,1);q[:,0]=x*sx*(1-.45*dn**1.3);q[:,1]=y*np.where(y<0,.104,.108);q[:,2]=z*np.where(z>0,sz,.128);q[:,1]+=np.where(y>0,-.045*dn*y,0);return q*.9
    O=form(c,f,sub=6);mesh('hd',O.P,O.T,MT['D']);return c,O
def bands(S,s0,s1,n,a,b,mt='A',off=.020,flare=.022,trim='Au',er=.0028,m=15):
    """lamellae: rows that each stand out at their lower edge and lie over the next"""
    d=(s1-s0)/n
    for i in range(n):
        s=s0+d*i;T=panel(S,[(s,a,b,0),(s+d*1.22,a,b,flare)],mt,off,.006,0,n=3,m=m);lit(T[-1],er,trim)
# ---------------------------------------------------- 1 warlord: lamellae, slab shoulders, horned helm
def war():
    st,F=base('war','#a01626','#17121a','#e8a83a','#ff3020','#ff5020',metal=.6,rough=.28,X=('#4a0408','#ff2a18','#ffb060'));S=F.S;h=S.H;nz=F.neck[2]
    with part('torso'):
        panel(S,[(.035,-1.3,1.3),(.085,-1.45,1.45),(.150,-1.20,1.20),(.175,-.55,.55)],'A',.034,.012,.020,edge='tblr',er=.003,m=25)
        panel(S,[(.030,1.95,4.33),(.19,2.05,4.23)],'A',.026,.010,.008,edge='tb',m=21)
        bands(S,.185,h-.055,5,-1.35,1.35,'D',.020,.018);bands(S,.20,h-.055,4,1.9,4.38,'D',.018,.016)
        c=S.at(.100,0,.075);disc(c,(0,-1,.1),.038)
        for i in range(3):
            x=(i-1)*.075;prism([(-.020,.012),(.020,.012),(.012,-.022),(0,-.038),(-.012,-.022)],lambda u,v,wd,x=x:S.at(.145+abs(x)*-.2,x/.13,.062)+V3(u,-wd,v),.012,'Au')
        panel(S,[(h-.060,-3.14,3.14),(h-.005,-3.14,3.14)],'Au',.030,.012,0,m=49,edge='tb',er=.002)
    rx,ry,yy=hips_(F);hz=F.hz
    with part('tasset'):
        for ang,wd_,L in((0,.052,.36),(1.15,.062,.30),(-1.15,.062,.30),(2.2,.060,.33),(-2.2,.060,.33)):
            d=V3(math.sin(ang),-math.cos(ang),0);t=V3(math.cos(ang),math.sin(ang),0);o=V3(0,yy,hz+.02)+d*(math.hypot(math.sin(ang)*(rx+.02),math.cos(ang)*(ry+.025)))
            for i in range(4):
                z=-L*i/4;w1=wd_*(1+.16*i);at=lambda u,v,q,o=o,d=d,t=t,z=z,i=i:o+t*u+d*(q+.020*i+max(-v,0)*.20)+V3(0,0,z+v)
                prism([(-w1,.012),(w1,.012),(w1*1.10,-L/4-.012),(0,-L/4-.040 if i==3 else -L/4-.016),(-w1*1.10,-L/4-.012)],at,.014,'A' if i%2==0 else 'D',edge=[(2,3),(3,4)],er=.0001)
                lit([at(-w1*1.10,-L/4-.012,.010),at(0,-L/4-.040 if i==3 else -L/4-.016,.010),at(w1*1.10,-L/4-.012,.010)],.0032,'Au')
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g)
        with part('leg'+sd):
            bands(Th,.07,Th.L*.82,3,-1.9,1.9,'D',.014,.016)
            panel(Sh,[(.02,-1.0,1.0),(.09,-1.7,1.7,.012),(Sh.L*.55,-1.3,1.3,.004),(Sh.L*.95,-1.5,1.5,.014)],'A',.022,.012,.014,edge='tblr',er=.003,m=19)
            lit([Sh.at(s,0,.064) for s in np.linspace(.05,Sh.L*.85,8)],.005,'Au')
            for s in(.11,.22,.33):
                for q in(-.8,.8):ball(Sh.at(s,q,.052),.010,MT['Au'])
            panel(Sh,[(.02,2.1,4.2),(Sh.L*.85,2.5,3.8)],'D',.016,.008,.006)
            kn=F.J['J_Bip_%s_LowerLeg'%sd];c=V3(kn[0],Sh.at(.02,0,0)[1]-.050,kn[2]+.01);disc(c,(0,-1,0),.040)
            for a in np.arange(6)*tau/6:leaf([c+V3(math.cos(a),-.1,math.sin(a))*.040,c+V3(math.cos(a)*.075,-.02,math.sin(a)*.075)],.012,(0,-1,0),'Au',.5,cut=False)
            boot(F,sd,g,'A','Au')
        with part('arm'+sd):
            bands(U,.08,U.L*.85,3,.0,3.14*2,'D',.010,.010,m=31)
            panel(Fa,[(.02,-.2,2.9),(Fa.L*.5,-.5,3.2,.010),(Fa.L*.97,.2,2.5,.004)],'A',.022,.012,.008,edge='tb',er=.003,m=21)
            for q in(.55,1.35,2.15):lit([Fa.at(s,q,.045) for s in np.linspace(.03,Fa.L*.9,6)],.0038,'Au')
        with part('sode'+sd):
            c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.03,0,.035)
            for i in range(4):
                x=.045+i*.045;z=.062-i*.052;w1=.105+i*.006;at=lambda u,v,q,c=c,x=x,z=z,i=i:c+V3(g*(x+v*.62+q*.6),u,z-v*-.0+v*.0+q*.8-(v)*.55*0)+V3(0,0,0)
                pts=[(-w1,-.020),(-w1*.6,.050),(w1*.6,.050),(w1,-.020),(w1*.8,-.045),(-w1*.8,-.045)]
                prism(pts,lambda u,v,q,c=c,x=x,z=z:c+V3(g*(x+v*.75+q*.55),u,z-v*.60+q*.83),.016,'A' if i%2==0 else 'D',edge=[],bev=.004)
                e=lambda u,v:c+V3(g*(x+v*.75+.008),u,z-v*.60+.016)
                lit([e(-w1,-.020),e(-w1*.6,.050),e(w1*.6,.050),e(w1,-.020)],.0036,'Au')
            for s_ in(-1,1):leaf([c+V3(0,s_*.08,.05),c+V3(g*.07,s_*.12,.14),c+V3(g*.17,s_*.11,.19)],.028,(g*.2,-1,.3),'Au',.4,cut=False)
    with part('helm'):
        c,O=helm_base(F,.084,.108)
        shell(O,rmin([(O.L[:,2]/.9)-.022,np.full(len(O.L),1.)]),MT['A'],.006,.008,2,esm=1,rsm=(1,1))
        shell(O,rmin([-(O.L[:,2]/.9)+.020,(O.L[:,2]/.9)+.11,O.L[:,1]/.9+.020]),MT['D'],.012,.008,2,esm=1,rsm=(1,1))
        q=lambda x,y,z:c+V3(x,y,z)
        for g in(-1,1):
            lit([q(g*.008,-.101,.000),q(g*.052,-.090,.014)],.0065,'eye')
            prism([(.012,-.040),(.062,-.026),(.050,-.085),(.020,-.105)],lambda u,v,w_,g=g:q(g*u,-.092+u*.35-w_,v),.014,'A',edge=[(0,1),(1,2)],er=.002)
            leaf([q(g*.014,-.096,-.050),q(g*.022,-.112,-.072),q(g*.040,-.108,-.038)],.009,(0,-1,0),'Au',.7,cut=False)
            leaf([q(g*.055,-.075,.045),q(g*.165,-.055,.095),q(g*.160,-.055,.230)],.030,(0,-1,0),'Au',.35,edge='Au',cut=False,k=14)
            for i in range(3):leaf([q(g*.070,.010+i*.012,.000-i*.035),q(g*.115,.035+i*.012,-.025-i*.035),q(g*.140,.050+i*.01,-.070-i*.038)],.030,(g,-.3,0),'A' if i%2==0 else 'D',.25,cut=False)
        lit([q(math.sin(a)*.086,-math.cos(a)*.100,.030) for a in np.linspace(0,tau,48)],.0045,'Au')
        t=np.linspace(-2.45,.55,24);tube(np.array([q(math.sin(a)*.070,-.095,.150+math.cos(a)*.070) for a in np.linspace(1.9,4.4,24)]),np.r_[np.linspace(.001,.012,12),np.linspace(.012,.001,12)],'Au')
        ball(q(0,-.103,.070),.018,MT['C'],(1,.5,1));torus(q(0,-.100,.070),(0,1,0),.024,.005,MT['Au'],k=32)
    with part('flag'):
        b=back_y(F)+.07
        for i,a in enumerate((-.62,-.22,.22,.62)):
            o=V3(math.sin(a)*.14,b+.015*i,nz-.16);d=V3(math.sin(a),.12,math.cos(a));tip=o+d*.74;tube([o,tip],.009,'D');ball(tip,.016,MT['Au'])
            s_=V3(math.copysign(1,a),0,0);at=lambda u,v,q,tip=tip,d=d,s_=s_:tip-d*v+s_*(u+.012)+V3(0,q+.03*math.sin(u*30),0)
            prism([(0,.02),(.135,.05),(.105,.16),(.140,.26),(.070,.33),(0,.30)],at,.006,'A',edge=[(0,1),(1,2),(2,3),(3,4),(4,5)],er=.001)
            lit([at(u,v,-.006) for u,v in((0,.02),(.135,.05),(.105,.16),(.140,.26),(.070,.33),(0,.30))],.0035,'Au')
    with part('sword'):
        c,a,f,p=grip(F,'R');d=unit(V3(-.20,-.20,.96));tube([c-d*.62,c+d*.62],.013,'D')
        for z in(-.56,-.2,.2,.56):torus(c+d*z,d,.017,.006,MT['Au'],k=24)
        s_=unit(np.cross(d,(0,1,0)));at=lambda u,v,q:c+d*(.60+v)+s_*u*(-1 if s_[0]>0 else 1)+V3(0,q,0)
        prism([(-.015,0),(.085,.02),(.165,.14),(.150,.31),(.055,.46),(.075,.30),(.035,.19),(-.020,.22),(-.045,.09)],at,.018,'A',edge=[(1,2),(2,3),(3,4)],er=.005)
        prism([(.010,.04),(.070,.06),(.110,.16),(.095,.26),(.040,.14)],lambda u,v,q:at(u,v,q-.012),.008,'C');ball(c+d*.60,.030,MT['Au'])
    return st,F
# ---------------------------------------------------- 2 angel: a woman, petals, open face, tiara
def petal(P,w_,n,mt='A',edge='Au'):leaf(P,w_,n,mt,.16,edge=edge,er=.0016,cut=False,k=12,prof=([0,.22,.55,.82,1],[.35,.92,1.,.62,0]))
def angel():
    st,F=base('angel','#f6f2fb','#3a2440','#ffc46a','#ff4f9a','#ff7ac8',fem=True,head=True,metal=.1,X=('#4a0a48','#ff48a8','#ffd8f0'));S=F.S;h=S.H;nz=F.neck[2]
    with part('torso'):
        for g in(-1,1):
            panel(S,[(.085,g*.03,g*.75),(.120,g*.02,g*1.20),(.165,g*.04,g*.95),(.190,g*.10,g*.45)],'A',.010,.006,.008,edge='tb',er=.002)
            panel(S,[(.190,g*.40,g*1.6),(h-.10,g*.75,g*1.55),(h-.03,g*.45,g*1.4)],'A',.008,.005,.003,edge='tbl',er=.0018)
        panel(S,[(.185,-.25,.25),(.26,-.14,.14),(h-.02,-.02,.02)],'C',.016,.006,.004,edge='lr',er=.0016)
        panel(S,[(h-.052,-3.14,3.14),(h-.022,-3.14,3.14)],'Au',.016,.006,0,m=49)
        c=S.at(.150,0,.035);ball(c,.020,MT['Xs'],(1,.5,1.25));torus(c,(0,1,0),.027,.004,MT['Au'],k=32)
        for g in(-1,1):
            for i in range(3):petal([c+V3(g*.022,0,0),c+V3(g*(.055+.02*i),-.004,.020+.012*i-.02*i),c+V3(g*(.090+.015*i),.012,.052-.038*i)],.014,(0,-1,.2),'Au',None)
        lit([S.at(.02,q,.006) for q in np.linspace(-1.5,1.5,16)],.0035,'Au')
    rx,ry,yy=hips_(F);hz=F.hz
    with part('skirt'):
        for i,a in enumerate(np.linspace(.55,tau-.55,13)):
            d=V3(math.sin(a),-math.cos(a),0);o=V3(0,yy,hz+.055)+V3(d[0]*(rx+.01),d[1]*(ry+.02),0);L=.42+.34*(1-math.cos(a))/2
            petal([o,o+d*(.10+L*.10)+V3(0,0,-L*.55),o+d*(.13+L*.28)+V3(0,0,-L)],.070,d,'A' if i%2 else 'A',)
            petal([o+d*.02,o+d*(.085+L*.08)+V3(0,0,-L*.35),o+d*(.11+L*.14)+V3(0,0,-L*.62)],.042,d,'C','Au')
        for g in(-1,1):petal([V3(g*(rx-.02),yy-ry-.005,hz+.05),V3(g*(rx+.075),yy-ry-.05,hz-.04),V3(g*(rx+.11),yy-ry-.02,hz-.20)],.048,(g*.4,-1,0),'C')
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g)
        with part('leg'+sd):
            panel(Sh,[(.015,-.30,.30,.012),(.06,-1.7,1.7),(Sh.L*.6,-2.2,2.2),(Sh.L*.97,-3.14,3.14)],'A',.006,.005,.004,edge='tlr',er=.0026,m=31)
            panel(Sh,[(.05,-.12,.12),(Sh.L*.35,-.20,.20),(Sh.L*.7,-.02,.02)],'C',.018,.004,.003,edge='lr',er=.0016)
            panel(Th,[(Th.L*.62,-.35,.35),(Th.L*.82,-1.5,1.5),(Th.L*.98,-1.2,1.2)],'A',.006,.005,.004,edge='tlr',er=.0024)
            lit([Th.at(Th.L*.30,q,.008) for q in np.linspace(0,tau,32)],.0045,'Au');ball(Th.at(Th.L*.30,0,.016),.012,MT['Xs'])
            for k_ in(-1,1):petal([Sh.at(.06,k_*1.5,.012),Sh.at(.00,k_*1.7,.055),Sh.at(-.10,k_*1.75,.085)],.026,(0,-1,0))
            boot(F,sd,g,'A','Au',heel=True)
        with part('arm'+sd):
            panel(Fa,[(Fa.L*.25,-.3,2.9),(Fa.L*.6,-1.2,3.8),(Fa.L*.97,-.6,3.2)],'A',.008,.006,.004,edge='tblr',er=.0022,m=25)
            for k_,q in enumerate((.6,1.4,2.2)):petal([Fa.at(Fa.L*.55,q,.016),Fa.at(Fa.L*.25,q,.055),Fa.at(-.02,q,.090)],.022,Fa.at(.1,q,.1)-Fa.at(.1,q,0),'A' if k_!=1 else 'C')
            lit([U.at(U.L*.62,q,.006) for q in np.linspace(0,tau,28)],.004,'Au')
        with part('sho'+sd):
            c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.008,0,.018)
            for i,(dz,L,W_) in enumerate(((.115,.155,.052),(.045,.185,.050),(-.025,.150,.040))):
                petal([c+V3(-g*.02,-.02,.030-i*.012),c+V3(g*L*.60,-.050+i*.004,.045+dz*.35),c+V3(g*L,-.01,dz+.02)],W_,(g*.15,-1,.45),'A' if i!=1 else 'C')
            ball(c+V3(g*.012,-.060,.028),.015,MT['Xs']);torus(c+V3(g*.012,-.058,.028),(0,1,0),.021,.0036,MT['Au'],k=30)
    with part('tiara'):
        c=F.headP+V3(0,-.010,.128);F.hc=c;q=lambda x,y,z:c+V3(x,y,z)
        for g in(-1,1):
            petal([q(g*.085,-.020,.030),q(g*.150,.015,.080),q(g*.185,.065,.190)],.026,(g*.3,-1,.1),'A')
            petal([q(g*.085,-.015,.010),q(g*.140,.030,.015),q(g*.190,.085,.070)],.018,(g*.3,-1,.1),'C')
        t=np.linspace(0,tau,64);tube(np.array([q(math.sin(a)*.108,math.cos(a)*.085+.02,.205+math.cos(a)*.028) for a in t]),np.full(64,.0055),'Au')
        for i,a in enumerate(np.linspace(-1.2,1.2,7)):
            b=q(math.sin(a)*.108,-math.cos(a)*.085+.02,.205-math.cos(a)*.028);petal([b,b+V3(math.sin(a)*.012,-.004,.035),b+V3(math.sin(a)*.03,0,.085-.028*abs(a))],.012,(0,-1,0),'Au',None)
    st_=H.STYLE['angel']
    with part('wing'):H.wing_angel(F,st_)
    with part('sword'):
        c,a,f,p=grip(F,'R');d=unit(V3(-.30,-.20,.93));tube([c-d*.55,c+d*.68],.010,'Au')
        top=c+d*.82;torus(top,(0,1,0),.115,.010,MT['Au'],k=64);torus(top,(0,1,0),.085,.003,MT['W'],k=64);ball(top,.042,MT['Xs'])
        for i in range(8):
            a=i*tau/8;e=V3(math.cos(a),0,math.sin(a));petal([top+e*.115,top+e*.170,top+e*(.255 if i%2==0 else .205)],.022,(0,-1,0),'A' if i%2==0 else 'C')
    return st,F
# ---------------------------------------------------- 3 beast: scales, one great fanged shoulder, hood
def scales(S,s0,s1,rows,a,b,cols,mt='A',alt='C',L=.070,W_=.030,off=.004):
    for i in range(rows):
        s=s0+(s1-s0)*i/max(rows-1,1)
        for j in range(cols):
            q=a+(b-a)*(j+(.5 if i%2 else .0))/cols
            n=S.at(s,q,.05)-S.at(s,q,0)
            leaf([S.at(s-.012,q,off),S.at(s+L*.45,q,off+.012),S.at(s+L,q,off+.014)],W_,n,mt if (i+j)%7 else alt,.22,edge='Au' if i==rows-1 else None,cut=False,prof=([0,.25,.6,1],[.75,1.,.75,0]))
def beast():
    st,F=base('beast','#1cac80','#14241e','#e8b850','#8a30ff','#10e8a0',metal=.6,rough=.26,X=('#023a30','#10d890','#c8ffe0'));S=F.S;h=S.H;nz=F.neck[2]
    with part('torso'):
        scales(S,.050,h-.085,7,-1.6,1.6,7,L=.085,W_=.034,off=.008);scales(S,.050,h-.085,7,1.6,4.68,6,L=.085,W_=.034,off=.006)
        panel(S,[(h-.055,-3.14,3.14),(h+.005,-3.14,3.14)],'D',.026,.010,0,m=49,edge='tb',er=.003)
        c=S.at(.115,0,.052);ball(c,.030,MT['Xs'],(1,.55,1.3))
        for g in(-1,1):
            for i in range(3):leaf([c+V3(g*(.075-.008*i),.006,.055-.052*i),c+V3(g*.045,-.026,.035-.035*i),c+V3(g*.012,-.018,.012-.018*i)],.012,(0,-1,0),'Au',.7,cut=False)
        b=S.at(h-.022,0,.045);disc(b,(0,-1,0),.034)
    rx,ry,yy=hips_(F);hz=F.hz
    with part('sash'):
        for g,x,L,w_ in((1,.015,.62,.075),(-1,.055,.44,.055)):
            o=V3(g*x,yy-ry-.030,hz+.010);at=lambda u,v,q,o=o,g=g:o+V3(u+g*v*-.10+math.sin(v*9)*.015,q+v*.10,v)
            prism([(-w_*.7,0),(w_*.7,0),(w_,-L*.55),(w_*.8,-L),(w_*.2,-L*.82),(-w_*.3,-L*1.06),(-w_,-L*.6)],at,.008,'C',edge=[],bev=.002)
            lit([at(u,v,-.007) for u,v in((-w_*.7,0),(-w_,-L*.6),(-w_*.3,-L*1.06),(w_*.2,-L*.82),(w_*.8,-L),(w_,-L*.55),(w_*.7,0))],.003,'Au')
        for i,a in enumerate(np.linspace(.9,tau-.9,9)):
            d=V3(math.sin(a),-math.cos(a),0);o=V3(0,yy,hz+.03)+V3(d[0]*(rx+.015),d[1]*(ry+.02),0)
            leaf([o,o+d*.085+V3(0,0,-.20),o+d*.075+V3(0,0,-.40-.10*(i%2))],.055,d,'D',.12,edge='G',er=.002,cut=False)
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g)
        with part('leg'+sd):
            scales(Th,.09,Th.L*.70,4,-2.2,2.2,5,L=.085,W_=.034);scales(Sh,.08,Sh.L*.80,4,-2.6,2.6,5,L=.095,W_=.030)
            kn=F.J['J_Bip_%s_LowerLeg'%sd];c=V3(kn[0],Sh.at(.02,0,0)[1]-.030,kn[2])
            for x,t in((0,.17),(-.030,.11),(.030,.11)):leaf([c+V3(x,0,-.02),c+V3(x*1.5,-.065,.04),c+V3(x*2.2,-.035,t)],.020,(0,-1,0),'Au' if x==0 else 'A',.6,cut=False)
            ball(c+V3(0,-.032,-.012),.018,MT['Xs'])
            leaf([Sh.at(.20,3.14,.01),Sh.at(.14,3.14,.085),Sh.at(-.01,3.14,.12)],.022,(g,0,0),'A',.3,edge='G',cut=False)
            boot(F,sd,g,'A','Au',claw=True)
        with part('arm'+sd):
            scales(Fa,.02,Fa.L*.70,4,-.3,3.5,4,L=.075,W_=.024)
            for i,s in enumerate((.04,.11,.18)):leaf([Fa.at(s+.05,1.6,.015),Fa.at(s,1.6,.085),Fa.at(s-.10,1.6,.11)],.022,Fa.at(.1,.1,.1)-Fa.at(.1,.1,0),'Au',.25,cut=False)
            if g<0:scales(U,.08,U.L*.75,3,-.5,3.6,4,L=.075,W_=.024)
    with part('beast_sho'):
        sd,g='L',1;c=F.J['J_Bip_L_UpperArm']+V3(.055,0,.030);q=lambda x,y,z:c+V3(x,y,z)
        form_=[(-.075,.020,.075),(.010,.040,.105),(.085,.015,.090),(.140,-.015,.050)]
        for x,z,w_ in((-.01,.040,.095),(.055,.015,.090),(.115,-.020,.070)):
            obj([q(x-.05,-w_,z-.02),q(x+.05,-w_*.75,z-.035),q(x+.05,w_*.75,z-.035),q(x-.05,w_,z-.02),q(x-.035,-w_*.55,z+.075),q(x+.075,-w_*.35,z+.045),q(x+.075,w_*.35,z+.045),q(x-.035,w_*.55,z+.075)],[[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]],'A',bev=.012,smooth=False)
            lit([q(x+.076,-w_*.36,z+.046),q(x+.076,w_*.36,z+.046)],.005,'Au')
        for i,y in enumerate((-.075,-.030,.030,.075)):
            leaf([q(.135,y,.005),q(.200,y*1.1,-.015),q(.185,y*1.1,-.105)],.018,(0,-1,0),'Au',.8,cut=False)
        for x,t,o in((-.03,.19,.00),(.05,.17,.05),(.12,.11,.09)):leaf([q(x,0,.09),q(x+.03+o,.02,.09+t*.6),q(x+.11+o,.05,.09+t)],.030,(0,-1,0),'Au',.5,cut=False,k=10)
        for y in(-1,1):ball(q(.060,y*.093,.045),.016,MT['eye'],(1.3,.6,.8));lit([q(.01,y*.098,.075),q(.10,y*.085,.052)],.007,'Au')
        c2=F.J['J_Bip_R_UpperArm']+V3(-.02,0,.02)
        for i in range(4):petal([c2+V3(.02,-.055+.008*i,.04-.02*i),c2+V3(-.07,-.060,.035-.035*i),c2+V3(-.13,-.020,.02-.062*i)],.030,(-.2,-1,.2),'A','G')
    with part('hood'):
        c,O=helm_base(F,.080,.110);X,Y,Z=O.L.T/.9;az=np.abs(np.arctan2(X,-Y))
        shell(O,rmin([Z+.10,np.maximum((az-.95)*.08,Z-.052)]),MT['D'],.020,.008,3,esm=1,rsm=(1,1))
        q=lambda x,y,z:c+V3(x,y,z)
        lit([q(math.sin(a)*.092,-math.cos(a)*.106+.006,.052+.012*math.cos(a)) for a in np.linspace(-.95,.95,20)],.006,'Au')
        for g in(-1,1):
            lit([q(g*.014,-.100,-.004),q(g*.058,-.084,.022)],.0075,'eye')
            leaf([q(g*.004,-.100,-.045),q(g*.050,-.088,-.040),q(g*.080,-.035,-.008)],.016,(0,-1,0),'A',.4,edge='Au',cut=False)
            for i in range(3):leaf([q(g*.005,-.108,-.062-i*.016),q(g*(.052-i*.008),-.090,-.070-i*.016)],.008,(0,-1,0),'A',.5,cut=False)
            leaf([q(g*.050,-.040,.095),q(g*.110,.055,.150),q(g*.090,.160,.245),q(g*.045,.175,.300)],.028,(g,0,.2),'Au',.6,cut=False,k=18,prof=([0,.4,1],[1,.8,0]))
        leaf([q(0,-.108,.035),q(0,-.105,.090),q(0,-.050,.165)],.016,(0,-1,.3),'A',.6,edge='G',cut=False)
    with part('wing'):H.wing_hunter(F,H.STYLE['hunter'])
    for n_ in list(GR.get('wing',[])):
        if n_.type=='MESH' and any(m and m.name.startswith('cape') for m in n_.data.materials):bpy.data.objects.remove(n_,do_unlink=True);GR['wing'].remove(n_)
    for n_ in list(GR.get('wing',[])):
        try:
            if n_.type=='MESH' and max((n_.matrix_world@v.co).z for v in n_.data.vertices)<.75:GR['wing'].remove(n_);bpy.data.objects.remove(n_,do_unlink=True)
        except ReferenceError:pass
    area((1.6,-3.0,2.2),(0,0,1.0),1.5,70,(.85,1,.95))
    for sd,g in S_:
        with part('claw'+sd):
            J=lambda n:F.J['J_Bip_%s_%s'%(sd,n)];c,a,f,p=grip(F,sd);fw=unit(J('Hand')-J('LowerArm'));out_=V3(g,-.2,0)
            for i in(-1,0,1):
                o=J('Hand')+V3(g*.028,-.012+i*.024,.0)
                leaf([o,o+fw*.22+V3(g*.055,-.03,0),o+fw*.45+V3(g*.015,-.075,0)],.020,(0,-1,.1),'A',.2,edge='W',er=.0022,cut=False,k=14,prof=([0,.3,1],[.8,1.,0]))
    return st,F
# ---------------------------------------------------- 4 dome: round full plate, coils, great helm, tower shield
def dome(c,axis,r,mt='A',k=1.0,trim='Au',squash=1.):
    axis=unit(axis);a=unit(np.cross((0,1,0) if abs(axis[1])<.9 else (1,0,0),axis));b=np.cross(axis,a);n=40
    R=[[c+(a*math.cos(t)+b*math.sin(t)*squash)*r*math.cos(e)+axis*r*math.sin(e)*k for t in np.linspace(0,tau,n,endpoint=False)] for e in np.linspace(-.10,1.50,12)]
    P=[q for ro in R for q in ro];Fc=[[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(11) for j in range(n)]+[list(range(11*n,12*n))]
    obj(P,Fc,mt,bev=0);lit(R[0]+[R[0][0]],.0055,trim);lit(R[4]+[R[4][0]],.0028,'G')
def ring(S,s,mt='Au',r=.0075,add=.022):lit([S.at(s,q,add) for q in np.linspace(0,tau,40)],r,mt)
def domeknight():
    st,F=base('dome','#aeb8d4','#10142a','#7fd4ff','#2440d8','#3aa8ff',metal=.95,rough=.20);S=F.S;h=S.H;nz=F.neck[2]
    with part('torso'):
        panel(S,[(.025,-1.6,1.6),(.075,-1.75,1.75),(.150,-1.55,1.55),(.215,-1.2,1.2)],'A',.038,.014,.036,edge='b',er=.004,n=10,m=33)
        panel(S,[(.030,1.7,4.58),(.20,1.8,4.48)],'A',.030,.012,.016,m=25)
        for i,s in enumerate((.235,.285,.335)):
            if s<h-.07:ring(S,s,'S',.012,.012);ring(S,s+.024,'G',.0028,.012)
        panel(S,[(h-.065,-3.14,3.14),(h+.02,-3.14,3.14)],'A',.024,.012,.010,edge='tb',er=.0035,m=49)
        c=S.at(.105,0,.092);disc(c,(0,-1,.1),.055)
        for i in range(6):a=i*tau/6;ball(c+V3(math.cos(a)*.085,.010,math.sin(a)*.085),.009,MT['Au'])
    rx,ry,yy=hips_(F);hz=F.hz
    with part('faulds'):
        for i in range(3):
            z=hz+.035-i*.052;r=1+.14*i;t=np.linspace(0,tau,60)
            R0=[V3(math.sin(a)*(rx+.012)*r,yy-math.cos(a)*(ry+.022)*r,z) for a in t];R1=[V3(math.sin(a)*(rx+.012)*(r+.13),yy-math.cos(a)*(ry+.022)*(r+.13),z-.064) for a in t]
            keep=[j for j,a in enumerate(t) if i==0 or abs(a-math.pi)<math.pi-.42 and True]
            X=np.array([[R0[j] for j in keep],[R1[j] for j in keep]]);closed(X,unit(X-V3(0,yy,z)),'A' if i%2==0 else 'D',.008);lit(X[1]+unit(X[1]-V3(0,yy,z-.06))*.009,.0038,'Au')
    for sd,g in S_:
        Th,Sh,U,Fa=limbs(F,sd,g)
        with part('leg'+sd):
            panel(Th,[(.16,-2.2,2.2),(Th.L*.55,-2.4,2.4,.008),(Th.L*.86,-1.6,1.6)],'A',.018,.010,.012,edge='tb',er=.003,m=25)
            panel(Sh,[(.05,-3.14,3.14),(Sh.L*.30,-3.14,3.14,.022),(Sh.L*.78,-3.14,3.14),(Sh.L*.97,-3.14,3.14,.020)],'A',.014,.010,0,edge='tb',er=.004,m=49)
            for s in(Sh.L*.55,Sh.L*.66):ring(Sh,s,'G',.0032,.030)
            kn=F.J['J_Bip_%s_LowerLeg'%sd];dome(V3(kn[0],Sh.at(.02,0,0)[1]-.008,kn[2]),(0,-1,0),.062,'A',.75)
            boot(F,sd,g,'A','Au')
        with part('arm'+sd):
            for i,s in enumerate(np.linspace(.09,U.L*.80,3)):ring(U,s,'S',.012,.008)
            panel(Fa,[(.035,-3.14,3.14),(Fa.L*.55,-3.14,3.14,.016),(Fa.L*.99,-3.14,3.14,.034)],'A',.016,.010,0,edge='tb',er=.004,m=49)
            for s in(Fa.L*.62,Fa.L*.76,Fa.L*.90):ring(Fa,s,'G',.0042,.052+(s-Fa.L*.6)*.07)
        with part('sho'+sd):
            c=F.J['J_Bip_%s_UpperArm'%sd]+V3(g*.040,0,.022);dome(c,(g*.55,0,.84),.135,'A',.95)
            dome(c+V3(g*.050,0,-.050),(g*.9,0,.35),.098,'D',.8)
            d=unit(V3(g*.55,0,.84));top=c+d*.130;disc(top,tuple(d),.040)
            for y in(-1,1):
                tube([c+V3(g*.010,y*.070,.095),c+V3(g*.015,y*.080,.215)],[.022,.020],'S');ball(c+V3(g*.015,y*.080,.222),.024,MT['eye'],(1,1,.45))
                for z in(.13,.16,.19):torus(c+V3(g*.0125,y*.074,z),(0,0,1),.025,.005,MT['Au'],k=24)
    with part('helm'):
        c,O=helm_base(F,.090,.110,z0=.128);q=lambda x,y,z:c+V3(x,y,z)
        shell(O,rmin([O.L[:,2]/.9+.13,np.full(len(O.L),1.)]),MT['A'],.008,.008,2,esm=1,rsm=(1,1))
        def front(x,z):
            h_=O.bvh.ray_cast(M.Vector((c+V3(x,-.4,z)).tolist()),M.Vector((0,1,0)));return (np.array(h_[0]) if h_[0] is not None else c+V3(x,-.09,z))+V3(0,-.020,0)
        lit([front(x,.008) for x in np.linspace(-.070,.070,15)],.0105,'eye');lit([front(0,z) for z in np.linspace(-.004,-.085,9)],.0078,'eye')
        for z in(.034,-.016):lit([front(x,z) for x in np.linspace(-.076,.076,15)],.0045,'Au')
        lit([front(0,z) for z in np.linspace(.034,.090,7)],.006,'Au')
        for g in(-1,1):
            disc(q(g*.090,0,0),(g,0,0),.040)
            for i in range(3):lit([front(g*(.028+i*.017),z) for z in(-.040,-.072)],.0035,'S')
        t=np.linspace(-1.15,2.0,28);obj_=[q(0,-math.sin(a)*.115,math.cos(a)*.140) for a in t];tube(np.array(obj_),np.r_[np.linspace(.004,.016,14),np.linspace(.016,.004,14)],'C');tube(np.array(obj_)+V3(0,0,.014),np.full(28,.004),'Au')
    with part('wing'):
        b=back_y(F)+.09;hub=V3(0,b,nz-.10)
        for r,w_ in((.34,.016),(.50,.010)):torus(hub,(0,1,0),r,w_,MT['A'],k=128);torus(hub+V3(0,-.014,0),(0,1,0),r,.004,MT['G'],k=128)
        for i in range(8):
            a=i*tau/8+tau/16;d=V3(math.cos(a),0,math.sin(a));o=hub+d*.50;tube([hub+d*.08,o],.010,'D');dome(o,(0,-1,0),.062,'A',.8);ball(o+V3(0,-.052,0),.028,MT['eye'])
        disc(hub,(0,1,0),.085)
    with part('shield'):
        c,a,f,p=grip(F,'L');o=c+V3(.085,-.10,-.02);at=lambda u,v,q_:o+V3(u*.96+q_*.25,-q_+abs(u)*.45+u*.12,v)
        pts=[(-.14,.26),(0,.32),(.14,.26),(.15,-.18),(0,-.40),(-.15,-.18)]
        prism(pts,at,.030,'A',bev=.008);lit([at(u,v,.020) for u,v in pts+pts[:1]],.0085,'Au')
        prism([(u*.62,v*.66) for u,v in pts],lambda u,v,q_:at(u,v,q_+.022),.014,'C',bev=.006);lit([at(u*.62,v*.66,.032) for u,v in pts+pts[:1]],.0035,'G')
        disc(at(0,.02,.034),(.25,-1,0),.055)
    with part('sword'):
        c,a,f,p=grip(F,'R');d=unit(V3(-.30,-.30,.91));tube([c-d*.16,c+d*.46],.015,'D')
        for z in(-.12,.10,.18,.26):torus(c+d*z,d,.020,.007,MT['Au'],k=24)
        hd=c+d*.52;s_=unit(np.cross(d,(0,1,0)))
        for g in(-1,1):dome(hd+s_*g*.035,s_*g,.078,'A',1.25)
        torus(hd,s_,.084,.012,MT['Au'],k=48);ball(hd,.050,MT['eye'])
    return st,F
SETS=dict(war=(war,('#0a0308','#30101a','#050205'),('#ff5030','#ffb060')),angel=(angel,('#0a0612','#3a1440','#08040a'),('#ff80c0','#ffd0a0')),beast=(beast,('#020a0a','#08302a','#020505'),('#20e8a0','#a060ff')),dome=(domeknight,('#02030c','#0a1a48','#020207'),('#40a8ff','#c0d8ff')))
if __name__=='__main__':
    Q=float(sys.argv[1])
    for k in sys.argv[2].split(','):
        fn,sky_,rim=SETS[k];begin(Q);st,F=fn()
        pst=dict(H.STYLE['azure']);pst.update(sky=sky_,rim=(tuple(srgb(rim[0])),tuple(srgb(rim[1]))),planet=(rim[0],sky_[0],rim[1]))
        place2(pst);camera((0,0,1.08),(-.90,-5.6,.25),31.5);out('v9'+k,'full',1000,1300,Q)
