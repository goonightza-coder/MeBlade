"""Weapons, shields, armour and jewels of the twelve sets.
python3 make.py -> <tmp>/meblade_art/sets/*.bin, then: godot --headless --script res://tools/art/bake.gd -- that folder sets
One name or more after it makes only those. Armour is made round the resting body of o_m_tank, every piece hangs on one bone."""
import os,sys,json,struct,tempfile
HERE=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[HERE,HERE+'/../forge'];_=os.getcwd();os.chdir(HERE+'/../forge')
import opt
os.chdir(_)
from kit import *
from beasts import *
from colours import SET
opt.FAC.update({'stuff':1.})
OUT=os.path.join(tempfile.gettempdir(),'meblade_art','sets','')
BONES=["pelvis","chest","head","ua_r","ua_l","fa_r","fa_l","th_r","th_l","sn_r","sn_l","ft_r","ft_l","hd_r","hd_l","weapon","shield"]
Bn={n:i for i,n in enumerate(BONES)}
# ---------------------------------------------------------------- output
def soften(q):
    """normals: faces that meet at less than the crease share one"""
    P,T=q['P'],q['T'];a,b,c=P[T[:,0]],P[T[:,1]],P[T[:,2]];fn=np.cross(b-a,c-a);ar=np.linalg.norm(fn,axis=1);ok=ar>1e-11;T=T[ok];fn=fn[ok];ar=ar[ok];u=fn/ar[:,None]
    _,key=np.unique(np.round(P*2e4).astype(int),axis=0,return_inverse=True);key=key.reshape(-1);C=T.reshape(-1);F=np.repeat(np.arange(len(T)),3);K=key[C];o=np.argsort(K,kind='stable');N=np.zeros((len(C),3));lim=cos(np.radians(q['crease']));Ks=K[o];st=np.flatnonzero(np.r_[True,Ks[1:]!=Ks[:-1]]);en=np.r_[st[1:],len(Ks)]
    for s,e in zip(st,en):
        i=o[s:e];f=F[i];m=(u[f]@u[f].T)>=lim;N[i]=m@fn[f]
    N/=np.linalg.norm(N,axis=1)[:,None]+1e-12;return P[C],N,q['g'][C],q['r'][C],q['b'][C],np.arange(len(C)).reshape(-1,3)[:,::-1] # the engine sees a face that runs with the clock
def save(name,m,colours,lods,skin=False):
    used=[];L=[];n=0
    for q in m.L:
        if q['col'] not in used:used.append(q['col'])
        P,N,g,r,b,T=soften(q);k=len(P);L.append(dict(P=P,N=N,A=np.tile([0,0,0,1.],(k,1)),U=np.zeros((k,2)),C=np.column_stack([r,g,b,np.full(k,used.index(q['col'])/255.)]),I=np.tile([q['bone'],0,0,0],(k,1)),W=np.tile([1.,0,0,0],(k,1)),T=T+n));n+=k
    G={k:np.concatenate([q[k] for q in L]) for k in('P','N','A','U','C','I','W','T')};G={'stuff':opt.weld(G)};raw=len(G['stuff']['T']);G,e,c=opt.finish(G,lods)
    q=G['stuff'];hd={'pal':[SET[colours][u] for u in used]}
    if skin:hd|={'bones':BONES,'bind':json.load(open(HERE+'/rest.json'))}
    else:hd|={'lo':q['P'].min(0).tolist(),'hi':q['P'].max(0).tolist()}
    q['T']=opt.cache(q['T'],len(q['P']));q['L']=[(a,opt.cache(t,len(q['P']))) for a,t in q['L']];hd['surf']=[['stuff',len(q['P']),len(q['T'])*3,[[a,len(t)*3] for a,t in q['L']],0,0]]
    bl=[q[k].astype(t).tobytes() for k,t in(('P','<f4'),('N','<f4'),('A','<f4'),('U','<f4'),('C','<f4'),('I','<i4'),('W','<f4'))]+[t.astype('<i4').tobytes() for t in[q['T']]+[t for _,t in q['L']]]
    j=json.dumps(hd).encode();j+=b' '*((4-len(j)%4)%4);os.makedirs(OUT,exist_ok=True);open(OUT+name+'.bin','wb').write(struct.pack('<I',len(j))+j+b''.join(bl));print(name,raw,c,flush=True)
F90=rot('x',-pi/2)
sign=lambda o,k,at,ry=0.:Mesh().put(o,M=rot('y',ry),k=k,at=at) # a sign with its face to -z
def both(o,k,y=0.,z=.02):return sign(o,k,(0,y,-z))+sign(o,k,(0,y,z),pi) # on both faces of a blade
def tassel(at,l,col,c2='glow',n=5):
    M=Mesh()
    for i in range(n):a=tau*i/n;M+=tube(bez(at,V(*at)+V(cos(a)*.012,-l*.4,sin(a)*.012),V(*at)+V(cos(a)*.03,-l*(.85+.15*(i%2)),sin(a)*.03),n=5),[.006,.007,.003],col,4)
    return M+gem(.013,.016,c2,6).move(*at)
# ---------------------------------------------------------------- weapons: handle at the origin, blade up
def w_lion():
    M=blade(np.linspace(.10,1.02,16),lambda t:.066-.012*t+.016*sin(t*pi*2.2)*(1-t) if t<.9 else .056*(1-t)/.1,lambda t:.066-.012*t+.016*sin(t*pi*2.2)*(1-t) if t<.9 else .056*(1-t)/.1,.013,'steel','edge','glow2')
    M+=both(plate([(-.018,0),(0,.42),(.018,0),(0,-.05)],.004,'trim',.004),1.,.20,.012)
    for s in(-1,1):
        M+=tube(bez((.03*s,.06,0),(.10*s,.05,0),(.165*s,.09,0),(.175*s,.15,0),(.14*s,.17,0),n=12),[.020,.019,.015,.012,.003],'trim',8)
        for i in range(3):M+=leaf(bez((.05*s+.03*i*s,.07,0),(.07*s+.03*i*s,.14-.012*i,0),(.095*s+.03*i*s,.19-.02*i,0),n=5),[.014,.018,.002],'trim',up=(0,0,1),thick=.006)
    M+=both(lion(),.066,.075,.012)+grip(-.115,.03,.0165,'wrap','trim')+lathe([[.012,-.115],[.026,-.125],[.031,-.145],[.022,-.165],[.004,-.178]],'trim',10)+gem(.018,.018,'glow',6).move(0,-.148,.0)
    return M+tassel((0,-.175,0),.16,'main2')
def w_moth():
    O=curve2((-.020,.05),(-.052,.16),(-.030,.27),(-.060,.40),(-.030,.55),(.045,.70),(.030,.56),(.052,.44),(.030,.33),(.062,.20),(.026,.05),n=44,close=True)
    M=plate(O,.0065,'steel',.013,'edge')
    for p,c in(([(0,.07),(-.014,.20),(-.006,.36),(-.016,.50),(.026,.64)],.0055),([(-.012,.18),(-.030,.21)],.004),([(-.008,.38),(-.036,.41)],.004),([(-.010,.28),(.030,.22)],.004),([(-.012,.45),(.026,.47)],.004)):
        q=bez(*[(*x,0) for x in p],n=9)
        for z in(-.0066,.0066):M+=tube(q+V(0,0,z),[c*.7,c,c*.5],'glow',4,cap=False,flat=.6)
    m=moth();M+=both(m,.105,.045,.010);M+=grip(-.10,.02,.014,'wrap','main2',n=6)+lathe([[.010,-.10],[.020,-.11],[.012,-.128],[.003,-.150]],'trim',8)+gem(.011,.016,'glow',6).move(0,-.155,0)
    return M+tassel((0,-.16,0),.12,'main2','glow',4)
def shaft(y0,y1,r,col,rings=(),t='trim'):
    M=lathe([[r*.8,y0],[r,y0+.05],[r*.94,(y0+y1)/2],[r,y1-.03],[r*.9,y1]],col,8)
    for y in rings:M+=lathe([[r*1.0,y-.022],[r*1.55,y-.012],[r*1.7,y],[r*1.55,y+.012],[r*1.0,y+.022]],t,10)
    return M
def w_lotus():
    M=shaft(-1.0,.56,.0155,'main2',(-.72,-.20,.22,.46))
    for s in(0,pi):t=np.linspace(0,1,40);M+=tube(np.column_stack([.024*np.cos(t*14+s),.05+.50*t,.024*np.sin(t*14+s)]),.0055,'trim',4,cap=False)
    M+=lotus(tier=((9,1.,.12),(9,.86,.55),(6,.62,1.0))).size(.155).move(0,.585,0)
    for i in range(3):
        a=tau*i/3;M+=leaf(bez((0,.50,0),(.10*cos(a),.50,.10*sin(a)),(.17*cos(a),.40,.17*sin(a)),n=6),[.012,.030,.002],'main2',up=(0,1,0),thick=.004)
    q=ring(.15,.006,'trim',28,5,1.4)
    M+=Mesh().put(q,M=F90@rot('x',.25),at=(0,.70,0))
    for i in range(6):a=tau*i/6;M+=gem(.013,.050,'glow',5,.035).move(.15*cos(a),.70+.037*sin(a),.15*sin(a))
    M+=gem(.034,.11,'glow',6,.06).move(0,.78,0)+gem(.022,.09,'trim',6,.05).move(0,-1.03,0);return M
def w_magma():
    O=[(-.055,.13),(-.13,.22),(-.095,.34),(-.165,.42),(-.12,.60),(-.18,.72),(-.135,.90),(-.20,1.06),(-.15,1.26),(-.10,1.44),(.02,1.62),(.115,1.40),(.165,1.10),(.175,.80),(.150,.50),(.115,.26),(.055,.13)]
    M=plate(O,.030,'main',.040,'steel');M+=plate([(.115,.26),(.150,.50),(.175,.80),(.165,1.10),(.115,1.40),(.02,1.62),(.06,1.36),(.115,1.08),(.125,.80),(.105,.50),(.085,.28)],.016,'edge',.012)
    for z in(-.0305,.0305):
        for p in([(-.02,.16),(.02,.36),(-.05,.56),(.01,.78),(-.05,1.0),(.0,1.2),(-.02,1.42)],[(.02,.36),(.08,.46)],[(-.05,.56),(-.12,.50)],[(.01,.78),(.09,.90)],[(-.05,1.0),(-.13,.94)],[(.0,1.2),(.07,1.26)]):M+=tube([(*x,z) for x in p],[.010,.013,.004],'glow',4,flat=.5,crease=10)
    for s in(-1,1):
        M+=tube(bez((.03*s,.10,0),(.13*s,.07,0),(.23*s,.12,0),(.26*s,.24,0),(.22*s,.34,0),n=12),[.036,.034,.028,.016,.002],'bone',8);M+=tube(bez((.06*s,.06,0),(.14*s,-.0,0),(.17*s,-.07,0),n=7),[.022,.016,.002],'bone',7)
        for i in range(3):M+=ring(.030-.003*i,.006,'trim',12,4).turn('y',pi/2).turn('z',.12*s*i).move((.09+.045*i)*s,.082+.012*i*i,0)
    M+=both(flame(),.085,.12,.030)+grip(-.40,.06,.021,'wrap','trim',n=11)
    for s in(0,2.1,4.2):M+=spike(V(0,-.41,0),V(.05*cos(s),-.50,.05*sin(s)),.016,'steel')
    return M+lathe([[.02,-.40],[.036,-.41],[.036,-.44],[.015,-.46]],'trim',8)+gem(.022,.03,'glow',6).move(0,-.47,0)
def w_tort():
    M=blade(np.linspace(.10,1.04,12),lambda t:.044 if t<.86 else .044*(1-t)/.14,lambda t:.044 if t<.86 else .044*(1-t)/.14,.016,'steel','edge','dark',ridge=.35)
    for i in range(6):M+=both(plate(oval(.024,.024,6,pi/6),.005,'main2',.005,'trim'),1.,.22+.105*i,.0125)+both(plate(oval(.009,.009,6),.005,'glow',.003),1.,.22+.105*i,.017)
    t=np.linspace(0,1,60);a=t*tau*2.6;r=.030+.012*np.sin(t*pi);M+=tube(np.column_stack([r*np.cos(a),-.02+.24*t,r*np.sin(a)*.62]),lambda x:.013*min(1,x*6+.15),'main',7,b=lambda x:.8+.35*(int(x*40)%2))
    M+=Mesh().put(snake(),k=.062,M=rot('x',-1.15),at=(.005,.255,-.040))
    for s in(-1,1):M+=tube(bez((.02*s,.075,0),(.09*s,.07,0),(.14*s,.10,0),(.15*s,.155,0),(.115*s,.165,0),n=12),[.018,.017,.014,.010,.003],'trim',8)
    M+=both(hexa(),.050,.075,.014)+grip(-.125,.03,.0165,'wrap','trim')+lathe([[.013,-.125],[.028,-.14],[.028,-.16],[.012,-.176]],'trim',6)+gem(.015,.02,'glow',6).move(0,-.182,0);return M+tassel((0,-.18,0),.18,'main2')
def w_bird():
    c=lambda t:.10*sin(t*pi*.55)*t-.02*sin(t*pi);M=blade(np.linspace(.06,.72,16),lambda t:(.030+.012*sin(t*pi))*(1 if t<.8 else (1-t)/.2),lambda t:(.018+.010*sin(t*pi))*(1 if t<.8 else (1-t)/.2),.0085,'steel','edge','glow2',bend=c)
    for i in range(6):
        t=.06+.12*i;y=.06+.66*t;x=c(t)-.018;M+=leaf(bez((x,y,0),(x-.050,y+.045,0),(x-.075+.004*i,y+.125,0),n=6),[.008,.017,.013,.001],('main','main2')[i%2],up=(0,0,1),thick=.004,mid='glow')
    for i in range(3):M+=leaf(bez((.01,.05,0),(.05+.012*i,.05-.02*i,0),(.095+.01*i,.09-.035*i,0),n=6),[.008,.016,.001],('trim','main','trim')[i],up=(0,0,1),thick=.005)
    M+=Mesh().put(bird(),k=.055,M=rot('y',pi/2),at=(-.035,.045,0))+grip(-.095,.02,.0135,'wrap','trim',n=6)
    M+=ring(.026,.006,'trim',14,6).move(0,-.125,0)+gem(.010,.012,'glow',6).move(0,-.125,0)
    for i in range(3):M+=leaf(bez((0,-.15,0),(.018*(i-1),-.22,0),(.05*(i-1),-.31+.02*abs(i-1),.01),n=6),[.004,.013,.011,.001],('main2','main','main2')[i],up=(0,0,1),thick=.003,mid='glow')
    return M
def w_drag():
    M=shaft(-1.02,.50,.0165,'dark',(-.76,-.22,.10));t=np.linspace(0,1,64);a=1.2+t*tau*2.25;r=.034+.030*t**2;P=np.column_stack([r*np.cos(a),.02+.50*t,r*np.sin(a)]);P=np.vstack([P,[[.02,.62,-.11],[-.02,.70,-.13]]]);P=bez(*P[::3],n=70)
    M+=tube(P,lambda x:.004+.019*min(1,x*2.2),'main',8,b=lambda x:.82+.32*(int(x*46)%2))
    F=frames(P)
    for i in range(6,66,4):o=V(P[i][0],0,P[i][2]);o/=np.linalg.norm(o)+1e-6;M+=leaf([P[i]+o*.014,P[i]+o*.030+V(0,.008,0),P[i]+o*.040+V(0,.026,0)],[.010,.009,.001],'main2',up=(0,1,.2),thick=.003)
    M+=Mesh().put(dragon(),k=.105,M=rot('x',-.10),at=(-.02,.735,-.17))
    M+=ball(.058,'glow',12,9).move(0,.80,.02)+ring(.088,.007,'trim',28,6).move(0,.80,.02)+ring(.10,.005,'trim',28,5).turn('y',pi/2).move(0,.80,.02)
    for i in range(4):a=tau*i/4+.4;M+=tube(bez((.02*cos(a),.52,.02*sin(a)),(.075*cos(a),.60,.075*sin(a)),(.085*cos(a),.70,.085*sin(a)+.01),(.045*cos(a),.765,.045*sin(a)+.02),n=9),[.013,.011,.008,.001],'trim',6)
    return M+lathe([[.016,.46],[.034,.49],[.030,.53],[.012,.55]],'trim',10)+gem(.024,.11,'trim',6,.05).move(0,-1.05,0)
def w_tiger():
    M=shaft(-1.0,.42,.0185,'dark',(-.80,-.40,.0,.30),'main2')
    O=[(-.045,.46),(-.075,.56),(-.055,.66),(-.105,.74),(-.070,.84),(-.110,.96),(-.050,1.05),(-.075,1.22),(.02,1.17),(.115,1.08),(.185,.92),(.200,.74),(.150,.58),(.060,.46)]
    M+=plate(O,.018,'steel',.022,'steel')+plate([(.060,.46),(.150,.58),(.200,.74),(.185,.92),(.115,1.08),(.02,1.17),(-.075,1.22),(.02,1.10),(.085,1.02),(.140,.90),(.152,.75),(.115,.61),(.055,.50)],.0085,'edge',.008)
    for z in(-.0185,.0185):
        for y,l in((.60,.11),(.70,.155),(.80,.17),(.90,.155),(1.0,.11)):M+=plate([(.02,-.012),(.02+l*.6,-.004),(.02+l*.92,.028),(.02+l*.55,.016),(.02,.014)],.003,'dark',.004).move(-.045,y-.02,z)
    for x,y in((-.088,.75),(-.093,.955),(-.060,.57)):M+=ring(.020,.0045,'trim',14,5).move(x-.012,y-.012,0)
    M+=Mesh().put(tiger(),k=.125,M=rot('x',-pi/2),at=(0,.40,0)) if False else both(tiger(),.105,.44,.014)
    for s in(-1,1):M+=spike(V(.03*s,.40,0),V(.12*s,.33,0),.014,'steel')
    M+=tassel((.0,.34,-.02),.22,'main','glow',7)
    return M+blade(np.linspace(0,.16,6),[.022,.030,.001],[.022,.030,.001],.008,'steel','edge').turn('x',pi).move(0,-1.0,0)
def w_wand():
    M=shaft(-1.02,.52,.0150,'main',(-.80,-.30,.02,.24,.44))
    for i in range(7):M+=lathe([[.0165,-.0],[.0165,.020]],'main2' if i%2 else 'trim',8).move(0,.06+.024*i,0)
    M+=Mesh().put(sun(n=16),k=.135,at=(0,.76,0))+ring(.165,.010,'trim',36,6,arc=tau*.80,start=-pi/2+tau*.10).move(0,.76,0)
    for s in(-1,1):
        for i in range(5):a=.15+.20*i;M+=leaf(bez((.02*s,.55,0),((.09+.01*i)*s,.54+.012*i,0),((.20+.022*i-.006*i*i)*s,.56+.055*i,0),n=7),[.010,.021,.018,.002],('trim','main','main2','main','trim')[i],up=(0,0,1),thick=.004)
        M+=tube(bez((.10*s,.86,0),(.19*s,.95,0),(.16*s,1.06,0),(.08*s,1.10,0),n=8),[.014,.013,.009,.002],'trim',6)
    M+=tube(bez((0,.55,-.02),(0,.60,-.07),(0,.66,-.05),(0,.70,-.085),n=8),[.014,.018,.022,.014],'main2',8)+gem(.012,.014,'glow',5).move(0,.70,-.10)+gem(.030,.06,'glow',6,.03).move(0,.97,0)
    return M+lathe([[.004,-1.09],[.022,-1.05],[.026,-1.02],[.014,-1.0]],'trim',8)
def w_fang():
    c=lambda t:-.075*sin(t*pi*.5)*t+.03*sin(t*pi);M=blade(np.linspace(.05,.70,15),lambda t:(.034-.008*t)*(1 if t<.75 else (1-t)/.25),lambda t:(.026-.006*t)*(1 if t<.75 else (1-t)/.25),.0105,'bone','edge','glow',bend=c)
    for i in range(5):t=.08+.13*i;y=.05+.65*t;x=c(t)+.022;M+=tube(bez((x,y,0),(x+.035,y+.012,0),(x+.055,y+.052,0),n=5),[.009,.007,.001],'bone',5)
    M+=both(skull(),.075,.045,.004)
    for s in(-1,1):M+=tube(bez((.02*s,.03,0),(.075*s,.02,0),(.115*s,.065,0),(.105*s,.12,0),n=8),[.012,.011,.008,.001],'bone',6)
    for i in range(6):M+=lathe([[.010,-.010],[.0175,-.004],[.0175,.004],[.010,.010]],'bone' if i%2 else 'dark',8).move(0,-.0-.021*i,0)
    return M+tube(bez((0,-.115,0),(.02,-.15,0),(.0,-.19,0),(-.03,-.21,0),n=7),[.012,.010,.006,.001],'bone',6)+tassel((0,-.12,0),.13,'main2','glow',4)
# ---------------------------------------------------------------- shields: face to -z
def s_lion():
    M=plate(oval(.34,.34,32),.030,'main',.05,'trim')
    for i in range(16):a=tau*i/16;M+=leaf(bez(V(cos(a),sin(a),0)*.29+V(0,0,-.025),V(cos(a),sin(a),0)*.37+V(0,0,-.045),V(cos(a+.12),sin(a+.12),0)*(.47 if i%2 else .43)+V(0,0,-.02),n=5),[.035,.045,.002],'trim' if i%2 else 'main2',up=(0,0,-1),thick=.010)
    return M+ring(.24,.012,'trim',30,6).move(0,0,-.035)+sign(lion(),.20,(0,0,-.055))
def s_tort():
    M=Mesh();h=lambda r:oval(r,r*1.12,6,pi/6)
    for z,r,c in((0,.40,'dark'),):M+=plate(h(r),.030,c,.03,'trim')
    dome=lambda x,y:-.10*(1-(x*x+y*y)/.17)
    for x,y in[(0,0)]+[(cos(pi/3*i+0)*.20,sin(pi/3*i+0)*.215) for i in range(6)]:M+=plate(oval(.108,.115,6,pi/6),.020,'main' if (x or y) else 'main2',.022,'trim').move(x,y,dome(x,y)-.010)+plate(oval(.045,.048,6,pi/6),.012,'glow' if not(x or y) else 'main2',.012).move(x,y,dome(x,y)-.028)
    for s in(-1,1):
        P=bez((.0,-.40,-.05),(.26*s,-.37,-.05),(.42*s,-.12,-.05),(.40*s,.18,-.06),(.22*s,.40,-.08),(.09*s,.47,-.13),n=30);M+=tube(P,lambda x:.006+.020*min(1,x*3),'main2',7,b=lambda x:.8+.35*(int(x*24)%2));M+=Mesh().put(snake(),k=.085,M=rot('y',.5*s)@rot('x',-.2),at=P[-1]+V(-.01*s,.02,-.03))
    return M
def s_odin():
    M=plate(oval(.37,.37,32),.028,'main',.04,'trim')+ring(.27,.012,'trim',32,6).move(0,0,-.035)
    for i in range(8):
        a=tau*i/8;q=plate([(-.030,.17),(-.042,.33),(0,.40),(.042,.33),(.030,.17)],.016,'main2',.012,'trim').move(0,0,-.026);M+=q.turn('z',a)
        g=tube([(0,.21,-.046),(0,.31,-.046)],.0055,'glow',4)+tube([(0,.29,-.046),(.022 if i%2 else -.022,.265,-.046)],.005,'glow',4)+tube([(0,.25,-.046),(-.02 if i%3 else .02,.225,-.046)],.005,'glow',4);M+=g.turn('z',a)
    return M+plate(oval(.15,.15,20),.05,'dark',.05,'trim')+sign(knot('steel'),.115,(0,-.012,-.075))
# ---------------------------------------------------------------- armour round the resting body
SH=V(.193,1.423,-.018);EL=V(.364,1.227,-.015);WR=V(.532,1.019,-.29);KN=V(.156,.512,-.027);AN=V(.2,.073,-.015)
def shell(A,B,r0,r1,a0,a1,col,edge,n=4,m=9,t=.008,lip=.012,face=(0,0,-1),pts=None):
    """a curved plate lying round a limb from A to B, from angle a0 to a1 seen from its front"""
    A,B=V(*A),V(*B);d=(B-A)/np.linalg.norm(B-A);f=V(*face);f=f-d*(f@d);f/=np.linalg.norm(f);s=np.cross(d,f);a=np.linspace(a0,a1,m);u=np.linspace(0,1,n);M=Mesh();P=[];Q=[]
    for x in u:
        r=r0+(r1-r0)*x
        for j,b in enumerate(a):
            y=x+(pts(j/(m-1),x) if pts else 0);w=cos(b)*f+sin(b)*s;P.append(A+(B-A)*y+w*(r+t+(lip if x in(0,1) else 0)));Q.append(A+(B-A)*y+w*r)
    T=np.array(grid(n,m));g=np.array([1. if i in(0,n-1) or j in(0,m-1) else 0. for i in range(n) for j in range(m)]);T=out(P,T,lambda c:c-A-((c-A)@d)[:,None]*d);M.add(P,T,col,g=g*.0,crease=50);M.add(Q,T[:,::-1],col,b=.7)
    R_=[P[i*m+0] for i in range(n)]+[P[(n-1)*m+j] for j in range(1,m)]+[P[i*m+m-1] for i in range(n-2,-1,-1)]+[P[j] for j in range(m-2,0,-1)];R_=np.array(R_+[R_[0]]);return M+tube(R_,.0065,edge,5,cap=False)
def limb(o):return o # readability
def sleeve(t0,t1,r0,r1,c,c2,e,pts=None):
    """a guard closed all round the forearm, close to the sleeve, with a second plate on its outer side"""
    d=WR-EL;at=lambda t:EL+d*t;M=shell(at(t0),at(t1),r0,r1,-pi,pi,c,e,5,17,face=(.6,.5,.35),t=.006,lip=.004);l=t1-t0;k=lambda t:r0+(r1-r0)*(t-t0)/l
    a,b=t0+l*.10,t0+l*.74;return M+shell(at(a),at(b),k(a)+.013,k(b)+.013,-.80,.80,c2,e,4,9,face=(.6,.5,.35),t=.006,lip=.002,pts=pts or(lambda x,y:.22*y*(1-2*abs(x-.5))))
def dome(col,edge,r,w=1.75,h=.052,n=5,m=11):
    """closes the shoulder above the first plate"""
    d=OUTW;f=V(.75,.62,0);f=f-d*(f@d);f/=np.linalg.norm(f);s=np.cross(d,f);A=SH-OUTW*.040;P=[]
    for u in np.linspace(0,1,n):
        for b in np.linspace(-w,w,m):P.append(A-d*h*sin(u*pi/2)+(cos(b)*f+sin(b)*s)*max(r*cos(u*pi/2),.004))
    P=np.array(P);T=np.array(grid(n,m));T=out(P,T,lambda c:c-(A+d*.05));M=Mesh();M.add(P,T,col,crease=60);M.add(P-(P-A)*.05,T[:,::-1],col,b=.7);return M
def pair(f):
    """a piece for the right side and its mirror for the left"""
    M=Mesh()
    for q in f.L:
        n=BONES[q['bone']];M.L.append(q);l=n[:-2]+'_l' if n.endswith('_r') else n;c=Mesh();c.L=[q];c=c.flip(0);c.L[0]['bone']=Bn[l];M.L+=c.L
    return M
on=lambda o,b:Mesh().put(o,bone=Bn[b])
OUTW=(EL-SH)/np.linalg.norm(EL-SH) # down the arm
def layers(n,col,edge,r=.118,grow=.010,w=1.75,step=.042,pts=None):
    """overlapping plates over the shoulder, the lowest first"""
    M=dome(col,edge,r+grow*n*.6+.004,w)
    for i in range(n):
        a=SH+OUTW*(-.045+step*i);M+=shell(a,a+OUTW*.075,r+grow*(n-i)*.6,r+grow*(n-i)*.9,-w,w,col if i%2==0 else col,edge,3,11,face=(.75,.62,0),pts=pts)
    return M
def top(k=.0):return SH+V(.055,.105,0)+V(.02,.03,0)*k
def armour(n):
    s=Mesh();q=Mesh() # s: one side, q: the middle
    of={'lion':0,'tort':0,'zeus':0,'odin':0,'magma':1,'tiger':1,'moth':1,'bird':1,'lotus':2,'drag':2,'ra':2,'death':2}[n] # who wears it: 0 the sleeve with plates, 1 a narrow sleeve, 2 also a wide one, which begins to open half way down
    fore=lambda c='main',e='trim',pts=None:on(sleeve(*[(.10,.70,.088,.078),(.08,.72,.076,.062),(-.02,.30,.078,.078)][of],c,'main2' if c!='main2' else 'main',e,pts),'fa_r')
    shin=lambda c='main',e='trim',pts=None:on(shell(KN+V(0,-.02,0),KN+(AN-KN)*.80,.098,.076,-1.15,1.15,c,e,4,9,pts=pts),'sn_r')
    tas=lambda c='main',e='trim',l=.24,w=.085,a=.95:on(shell(V(.03,.985,.0),V(.055,.985-l,.0),.205,.245,a-.52,a+.52,c,e,4,7,face=(0,0,-1),pts=lambda x,y:-.16*y*(2*abs(x-.5))**2),'pelvis')
    tip=lambda x,y:.26*y*(1-2*abs(x-.5)) # plates that run out in a point
    collar=lambda c,e:on(tube(bez((-.135,1.475,.075),(-.165,1.485,-.01),(-.10,1.45,-.135),(0,1.405,-.185),(.10,1.45,-.135),(.165,1.485,-.01),(.135,1.475,.075),n=20),[.012,.018,.022,.018,.012],e,6),'chest')
    buckle=lambda o,k,z=-.205,y=1.03:on(sign(o,k,(0,y,z)),'pelvis')
    crest=lambda o,k,z=-.215,y=1.365:on(sign(o,k,(0,y,z)),'chest')
    def gorget(c='main',e='trim'):return on(shell(V(0,1.44,-.02),V(0,1.27,-.02),.185,.200,-.95,.95,c,e,4,13,pts=lambda x,y:.34*y*(1-2*abs(x-.5))-.05),'chest')
    arm=lambda o,k,at,M=None:on(Mesh().put(o,k=k,at=at,M=M),'ua_r')
    if n=='lion':
        s+=on(layers(4,'main','trim'),'ua_r')+arm(lion(),.088,SH+V(.085,.085,-.045),rot('y',-.75)@rot('x',.25));s+=fore()+shin()+tas('main2')+tas('main','trim',.18,a=.0)
        for i in range(4):s+=on(leaf(bez(SH+V(.03,.10,.02*i-.03),SH+V(.10+.02*i,.20,.02*i-.03),SH+V(.20+.02*i,.25-.03*i,.03*i-.02),n=6),[.016,.028,.002],'trim',up=(-.4,1,0),thick=.006),'ua_r')
        q+=gorget()+crest(sun('trim','glow'),.055)+buckle(lion(),.062)+collar('main','trim')
    elif n=='moth':
        for i in range(5):s+=on(leaf(bez(SH+V(.02,.075,-.05+.03*i),SH+V(.11,.17-.03*i,-.09+.045*i),SH+V(.21-.01*i,.27-.075*i,-.13+.075*i),n=8),[.018,.055,.050,.003],('main2','main')[i%2],up=(-.6,1,0),thick=.006,mid='glow',rim='trim'),'ua_r')
        s+=on(layers(2,'main','trim',r=.105),'ua_r')+fore('main','trim',pts=tip)+shin('main','trim',tip)+tas('main2','trim',.30,a=1.05)
        q+=crest(moth(),.105,-.222)+buckle(moth(open_=.6),.075)+collar('main','trim')
    elif n=='lotus':
        for j in range(3):
            for i in range(5):a=-1.15+.575*i;u=V(.62,.55,0);w=cos(a)*u+V(0,0,sin(a))*.95;s+=on(leaf(bez(SH+V(.0,.075-.02*j,0)+w*.05,SH+w*(.125+.016*j)+OUTW*.03*j,SH+w*(.150+.02*j)+OUTW*(.055+.045*j),n=6),[.022,.040,.034,.002],('main','main2','main')[j],up=u,thick=.006,rim='trim',mid='glow' if j==1 else None),'ua_r')
        s+=arm(lotus(),.060,SH+V(.065,.105,0),rot('z',-.6))+fore('main','trim',pts=tip)+shin('main','trim',tip)
        for i in range(3):s+=on(leaf(bez((.10+.06*i,1.0,-.18+.09*i),(.16+.06*i,.86,-.22+.12*i),(.17+.06*i,.70-.03*i,-.20+.13*i),n=6),[.03,.065,.055,.003],('main','main2','main')[i],up=(.3+.3*i,0,-1+.5*i),thick=.005,rim='trim'),'pelvis')
        q+=crest(Mesh().put(lotus(),M=rot('x',-1.35)),.062,-.205)+buckle(Mesh().put(lotus(),M=rot('x',-1.35)),.050,-.20)+collar('main','trim')
    elif n=='magma':
        r=np.random.default_rng(3)
        for i in range(9):a=r.uniform(-1.1,1.1);h_=r.uniform(-.02,.10);w=V(.7*cos(a),.62*cos(a),.95*sin(a));s+=on(gem(.050,.050,'main' if i%3 else 'steel',5,.045).turn('x',r.uniform(0,3)).turn('y',r.uniform(0,3)).move(*(SH+w*.105+OUTW*h_)),'ua_r')
        s+=on(layers(3,'main','glow',r=.112),'ua_r')
        for z,l in((-.05,.9),(.03,1.2)):s+=on(tube(bez(SH+V(.05,.09,z),SH+V(.14*l,.17*l,z*1.4),SH+V(.17*l,.29*l,z*1.2),SH+V(.12*l,.37*l,z),n=9),[.034,.030,.018,.002],'bone',7),'ua_r')
        s+=fore('main','glow',pts=tip)+shin('main','glow',tip)+tas('main','glow',.26)+on(spike(KN+V(0,.0,-.09),KN+V(.0,.09,-.16),.028,'bone'),'sn_r')+on(spike(EL+V(.03,.05,.05),EL+V(.09,.12,.12),.024,'bone'),'fa_r')
        q+=gorget('main','trim')+crest(flame(),.072)+buckle(flame(),.070)+collar('main','trim')
    elif n=='tort':
        s+=on(layers(4,'main','trim',r=.120),'ua_r')
        for i in range(5):a=-1.0+.5*i;w=V(.75*cos(a),.62*cos(a),.95*sin(a));s+=arm(plate(oval(.034,.034,6,pi/6),.010,'main2',.010,'trim')+plate(oval(.012,.012,6),.013,'glow',.005),1.,SH+w*.150+OUTW*.0,rot('y',-pi/2-a*0+a*.9)@rot('z',0)@rot('x',.0))
        s+=arm(snake(),.075,SH+V(.10,.135,-.06),rot('y',-.6))+on(tube(bez(SH+V(-.02,.09,.07),SH+V(.04,.15,.05),SH+V(.09,.125,.0),SH+V(.10,.135,-.03),n=10),[.010,.022,.022,.024],'main2',7),'ua_r')
        s+=fore('main2')+shin('main2')+tas('main','trim',.27)+tas('main2','trim',.20,a=.0)
        q+=gorget()+crest(hexa(),.075)+buckle(hexa(),.060)+collar('main','trim')
    elif n=='bird':
        for i in range(7):
            j=i%2;s+=on(leaf(bez(SH+V(.02,.09,-.07+.022*i),SH+V(.13,.13-.008*i,-.09+.03*i),SH+V(.27-.012*i,.20-.034*i,-.11+.042*i),n=8),[.014,.034,.030,.002],('main','main2')[j],up=(-.35,1,0),thick=.006,mid='glow' if j else None,rim='trim'),'ua_r')
        s+=on(layers(3,'main','trim',r=.108),'ua_r')+arm(bird(),.070,SH+V(.09,.115,-.055),rot('y',-.7))+fore('main','trim',pts=tip)+shin('main','trim',tip)
        for i in range(4):s+=on(leaf(bez((.09+.045*i,1.0,-.19+.07*i),(.15+.05*i,.86,-.24+.10*i),(.20+.05*i,.66+.02*i,-.23+.13*i),n=7),[.02,.045,.038,.002],('main','main2')[i%2],up=(.3+.25*i,0,-1+.4*i),thick=.005,mid='glow',rim='trim'),'pelvis')
        q+=crest(bird(),.070,-.185,1.37)+buckle(sun('trim','glow',8),.050)+collar('main','trim')
        for sg in(-1,1):
            for i in range(3):q+=on(leaf(bez((.03*sg,1.36,-.205),((.09+.01*i)*sg,1.36+.03*i,-.205),((.155+.01*i)*sg,1.40+.035*i-.04*(i==0),-.165),n=6),[.012,.024,.002],('main2','main','trim')[i],up=(0,0,-1),thick=.006),'chest')
    elif n=='drag':
        for j in range(4):
            for i in range(6-j%2):a=-1.2+.48*i+.24*(j%2);u=V(.65,.60,0);w=cos(a)*u+V(0,0,sin(a))*.95;s+=on(leaf([SH+w*(.112+.002*j)+OUTW*(-.05+.046*j),SH+w*(.140)+OUTW*(-.012+.046*j),SH+w*(.136)+OUTW*(.030+.046*j)],[.026,.036,.003],('main','main2')[j%2],up=w,thick=.009,rim='trim'),'ua_r')
        s+=arm(dragon(),.092,SH+V(.10,.125,-.055),rot('y',-.55)@rot('x',.1))+fore('main','trim')+shin('main','trim')+tas('main','trim',.27)+tas('main2','trim',.18,a=.05)
        q+=gorget()+crest(Mesh().put(dragon(),M=rot('x',.35)),.058,-.200,1.37)+buckle(plate(oval(1,1,18),.18,'trim',.15)+ball(.55,'glow',10,7).move(0,0,-.2),.045)+collar('main','trim')
    elif n=='tiger':
        s+=on(dome('main','trim',.134),'ua_r')
        for i in range(3):s+=on(shell(SH+OUTW*(-.055+.05*i),SH+OUTW*(.035+.05*i),.128-.007*i,.142-.007*i,-1.6,1.6,('main','main2','main')[i],'trim',3,9,face=(.75,.62,0),pts=lambda x,y:.5*y*(1-2*abs(x-.5))),'ua_r')
        for i in range(3):z=-.055+.05*i;s+=on(tube(bez(SH+V(.06,.115,z),SH+V(.13,.19,z*1.3),SH+V(.22,.20,z*1.6),SH+V(.27,.13,z*1.7),n=8),[.022,.019,.012,.001],'steel',6),'ua_r')
        s+=arm(tiger(),.090,SH+V(.075,.095,-.085),rot('y',-.45))+fore('main','trim',pts=tip)+shin('main','trim',tip)+tas('main','trim',.24)
        for i in range(3):s+=on(tube(bez(EL+(WR-EL)*.62+V(.038,.045,.025-.026*i),EL+(WR-EL)*.95+V(.050,.045,.026-.030*i),EL+(WR-EL)*1.22+V(.040,.028,.026-.030*i),n=6),[.011,.009,.001],'steel',5),'fa_r')
        q+=gorget()+crest(bolt(),.075,-.232)+buckle(tiger(),.062)+collar('main2','trim')
    elif n=='zeus':
        s+=on(layers(3,'trim','trim',r=.118),'ua_r')
        for i in range(8):a=-1.35+.386*i;u=V(.65,.60,0);w=cos(a)*u+V(0,0,sin(a))*.95;s+=on(leaf([SH+w*.118+OUTW*.06,SH+w*.126+OUTW*.12,SH+w*.122+OUTW*.185],[.020,.021,.012],'main' if i%2 else 'main2',up=w,thick=.005,rim='trim'),'ua_r')
        s+=arm(bolt(),.105,SH+V(.10,.175,-.05),rot('y',-.6)@rot('z',-.45))+fore('trim','main')+shin('trim','main')
        for i in range(5):s+=on(leaf(bez((.035+.045*i,1.0,-.20+.035*i),(.04+.055*i,.88,-.235+.045*i),(.045+.06*i,.76,-.225+.05*i),n=5),[.022,.026,.020,.014],'main' if i%2 else 'main2',up=(.1+.2*i,0,-1),thick=.005,rim='trim'),'pelvis')
        q+=gorget('trim','main')+crest(bolt(),.080,-.232)+buckle(sun('trim','glow',10),.055)+collar('main','trim')
    elif n=='ra':
        s+=on(dome('trim','trim',.142,1.7),'ua_r')
        for j in range(3):s+=on(shell(SH+OUTW*(-.05+.045*j),SH+OUTW*(.03+.045*j),.134-.006*j,.146-.006*j,-1.7,1.7,('trim','main','main2')[j],'trim',3,11,face=(.75,.62,0)),'ua_r')
        for i in range(6):s+=on(leaf(bez(SH+V(.06,.12,-.02),SH+V(.13+.012*i,.17-.012*i,-.02+.012*i),SH+V(.23+.004*i,.26-.055*i,-.02+.03*i),n=6),[.012,.022,.020,.002],('trim','main','main2')[i%3],up=(-.3,.6,-.8),thick=.005),'ua_r')
        s+=fore('trim','main2')+shin('trim','main2')+tas('main','trim',.24)
        q+=on(shell(V(0,1.47,-.01),V(0,1.36,-.01),.165,.205,-1.35,1.35,'trim','main2',3,15),'chest')+on(shell(V(0,1.38,-.01),V(0,1.30,-.01),.205,.222,-1.2,1.2,'main','trim',3,15),'chest')+crest(horus(),.066,-.235,1.32)+buckle(sun('trim','glow',14),.058)
        q+=on(shell(V(0,1.0,-.0),V(0,.66,-.02),.205,.250,-.32,.32,'main2','trim',5,5),'pelvis')
    elif n=='odin':
        r=np.random.default_rng(5)
        for i in range(34):a=r.uniform(-1.5,1.5);h_=r.uniform(-.075,.045);u=V(.62,.62,0);w=cos(a)*u+V(0,0,sin(a))*.95;s+=on(leaf([SH+w*.105+OUTW*h_,SH+w*(.155)+OUTW*(h_+.02),SH+w*(.165)+OUTW*(h_+.075)],[.016,.020,.002],('main2','trim','main2')[i%3],up=w,thick=.006),'ua_r')
        s+=on(layers(2,'main','trim',r=.112),'ua_r')+arm(plate(oval(1,1,16),.16,'main',.15,'trim')+sign(knot('steel'),.62,(0,-.06,-.18)),.060,SH+V(.115,.075,-.075),rot('y',-.95)@rot('x',.15))
        s+=fore('main','trim')+shin('main','trim')+tas('main','trim',.27)+tas('main2','trim',.18,a=.05)
        q+=gorget()+crest(knot('steel'),.075,-.228,1.36)+buckle(plate(oval(1,1,8),.2,'trim',.18)+gem(.5,.3,'glow',8).turn('x',-pi/2).move(0,0,-.2),.048)
        for i in range(16):a=-1.9+.253*i;u=V(sin(a),0,-cos(a));q+=on(leaf([V(0,1.475,-.01)+u*.12,V(0,1.50,-.01)+u*.175,V(0,1.455,-.01)+u*.215],[.030,.034,.003],('main2','trim')[i%2],up=u,thick=.012),'chest')
    elif n=='death':
        s+=on(layers(2,'main','trim',r=.112),'ua_r')+arm(skull(),.105,SH+V(.085,.085,-.05),rot('y',-.7)@rot('x',.15))
        for i in range(4):s+=on(tube(bez(SH+V(.03+.02*i,.12-.01*i,.02+.02*i),SH+V(.12+.02*i,.20-.02*i,.04+.02*i),SH+V(.20+.01*i,.21-.05*i,.05+.03*i),SH+V(.23,.14-.05*i,.05+.03*i),n=8),[.015,.014,.010,.001],'bone',6),'ua_r')
        s+=fore('main','bone',pts=tip)+shin('main','bone',tip)+tas('main2','trim',.30)
        for i in range(4):
            q+=on(mirror(tube(bez((.012,1.40-.045*i,-.222),(.085,1.405-.045*i,-.205),(.150-.008*i,1.37-.045*i,-.12),(.165-.010*i,1.34-.045*i,-.04),n=9),[.012,.012,.010,.002],'bone',6)),'chest')
        q+=on(tube([(0,1.43,-.222),(0,1.23,-.222)],[.016,.013],'bone',6),'chest')+buckle(skull(),.085,-.19)+collar('main','bone')
    small={'moth':.86,'bird':.86,'lotus':.80,'drag':.80,'ra':.88,'death':.88}.get(n,1.) # slighter shoulders for slighter sleeves
    for p in s.L:
        if p['bone']==Bn['ua_r']:p['P']=SH+(p['P']-SH)*small
    q+=on(sign(motif(n),{'lion':.115,'moth':.150,'drag':.115,'bird':.115,'tiger':.12,'death':.14,'ra':.13}.get(n,.125),(0,1.285,.150),pi),'chest') # the sign on the back
    return pair(s)+q
# ---------------------------------------------------------------- what floats behind the back when a set is whole (bone: chest)
BK=V(0,1.36,.24)
def back(n):
    M=Mesh();at=lambda o,k=1.,p=BK,A=None:Mesh().put(o,k=k,at=p,M=A)
    if n=='lion':
        q=ring(.42,.014,'trim',44,6)+ring(.34,.008,'glow',40,5)
        for i in range(20):a=tau*i/20;l=(.74,.60)[i%2];q+=leaf(bez((0,.44,0),(.02,.44+(l-.44)*.5,.02),(0,l,0),n=5),[.018,.036 if i%2==0 else .026,.002],('trim','main2')[i%2],up=(0,0,-1),thick=.008,mid='glow' if i%2==0 else None).turn('z',a)
        return at(q,p=BK+V(0,.10,.02))
    if n=='moth':
        q=moth(b='main').size(.72);return at(q,p=BK+V(0,-.02,.10),A=rot('y',pi))
    if n=='lotus':
        q=ring(.40,.010,'trim',44,6)
        for j,(m,r,l) in enumerate(((12,.40,.24),(12,.40,.36))):
            for i in range(m):a=tau*(i+.5*j)/m;q+=leaf(bez((0,r,.02*j),(0,r+l*.5,.02*j+.02),(0,r+l,.02*j-.03),n=6),[.02,.062,.050,.002],('main2','main')[j],up=(0,0,-1),thick=.006,mid='glow' if j else None,rim='trim' if j else None).turn('z',a)
        for i in range(6):a=tau*(i+.5)/6;q+=gem(.026,.09,'glow',6,.06).turn('z',a).move(-sin(a)*.27,cos(a)*.27,0)
        return at(q,p=BK+V(0,.10,.04))
    if n=='magma':
        r=np.random.default_rng(11);q=Mesh()
        for s in(-1,1):
            for i in range(6):
                a=.30+.30*i;l=(.62,.78,.74,.62,.50,.38)[i];u=V(sin(a)*s,cos(a),.10);b=V(.08*s,.02,0)+u*.08;w=V(cos(a)*s,-sin(a),0)
                q+=tube([b,b+u*l*.35+w*.03,b+u*l*.7-w*.02,b+u*l],[.060,.052,.034,.001],'main',5,crease=10)+tube([b+V(0,0,-.05),b+u*l*.35+w*.045+V(0,0,-.045),b+u*l*.62+V(0,0,-.03),b+u*l*.9],[.010,.013,.009,.002],'glow',4)
                q+=tube([b+V(0,0,.05),b+u*l*.35+w*.045+V(0,0,.045),b+u*l*.62+V(0,0,.03),b+u*l*.9],[.010,.013,.009,.002],'glow',4)
            q+=tube(bez((.06*s,.10,0),(.22*s,.30,.04),(.20*s,.60,.02),(.08*s,.76,-.02),n=10),[.050,.045,.030,.002],'bone',7)
        return at(q)
    if n=='tort':
        q=Mesh()
        for i in range(7):
            x,y=(0,0) if i==0 else (cos(pi/3*i+pi/6)*.235,sin(pi/3*i+pi/6)*.235);q+=plate(oval(.125,.125,6,0),.022,('main','main2')[i%2] if i else 'dark',.030,'trim').move(x,y,.03 if i else -.01)+plate(oval(.05,.05,6),.026,'glow' if i%2==0 else 'dark',.02).move(x,y,.03 if i else -.01)
        for s in(-1,1):
            P=bez((.06*s,-.30,.04),(.34*s,-.26,.06),(.46*s,.02,.06),(.36*s,.30,.05),(.46*s,.52,.02),(.36*s,.66,-.10),n=30);q+=tube(P,lambda x:.010+.034*min(1,x*2.5)*(1-.25*x),'main2',8,b=lambda x:.8+.35*(int(x*22)%2));q+=Mesh().put(snake(),k=.150,M=rot('y',.35*s),at=P[-1]+V(-.01*s,.02,-.06))
        return at(q,p=BK+V(0,.04,.04))
    if n=='bird':
        q=Mesh()
        for s in(-1,1):
            for i in range(9):
                a=.12+.215*i;l=.86-.05*abs(i-2);q+=leaf(bez((.05*s,.02,0),(sin(a)*l*.45*s,cos(a)*l*.45+.03,.10),(sin(a+.10)*l*s,cos(a+.10)*l,.04+.01*i),n=10),[.014,.050,.058,.040,.002],('main','main2')[i%2],up=(0,0,-1),thick=.006,mid='glow',rim='trim' if i%2==0 else None)
                q+=gem(.020,.030,'glow',6).turn('x',pi/2).move(sin(a+.09)*l*.86*s,cos(a+.09)*l*.86,.05+.01*i)
        return at(q,p=BK+V(0,-.04,.0))
    if n=='drag':
        t=np.linspace(0,1,80);a=-pi*.62+t*tau*1.12;r=.52+.05*np.sin(t*tau*4);P=np.column_stack([r*np.cos(a),r*np.sin(a),.05+.07*np.sin(t*tau*3)]);q=tube(P,lambda x:.008+.044*min(1,x*2.4)*(1-.15*x),'main',10,b=lambda x:.82+.30*(int(x*52)%2),up=(0,0,1));o=P/np.linalg.norm(P,axis=1)[:,None]
        for i in range(6,78,4):q+=leaf([P[i]+o[i]*.036,P[i]+o[i]*.075+V(0,0,.0),P[i]+o[i]*.105-(P[min(i+1,79)]-P[i])*.8],[.024,.022,.002],'main2',up=(0,0,1),thick=.006)
        e=P[-1];d=P[-1]-P[-3];q+=Mesh().put(dragon(),k=.20,M=rot('z',0)@rot('y',.55),at=e+V(.06,.02,-.12))
        for i in range(4):b=tau*i/4+.5;q+=gem(.030,.05,'glow',6).move(cos(b)*.34,sin(b)*.34,.04)
        return at(q+ring(.34,.007,'trim',40,5),p=BK+V(0,.10,.06))
    if n=='tiger':
        q=ring(.36,.008,'glow',36,5)
        B=blade(np.linspace(-.02,.62,10),[.030,.050,.044,.001],[.022,.034,.034,.001],.011,'steel','edge','dark')+plate([(-.09,-.045),(0,-.015),(.09,-.045),(.05,-.075),(-.05,-.075)],.016,'main',.012,'trim')+grip(-.20,-.06,.014,'wrap','main2',n=5)+gem(.02,.03,'glow',6).move(0,-.215,0)
        for i in range(6):a=(-1.25+.5*i);q+=Mesh().put(B,k=.86,M=rot('z',-a),at=(sin(a)*.34,cos(a)*.34,.02*i-.05))
        return at(q,p=BK+V(0,.06,.03))
    if n=='zeus':
        q=ring(.38,.016,'trim',44,6)+ring(.30,.006,'glow',36,5)
        for i in range(12):a=tau*i/12;q+=Mesh().put(bolt('glow' if i%2==0 else 'trim'),k=(.20,.24,.8*.2) if i%2 else (.24,.25,.2),M=rot('z',a),at=(-sin(a)*.62,cos(a)*.62,0))
        for i in range(24):a=tau*i/24;q+=gem(.012,.02,'main2',5).move(cos(a)*.38,sin(a)*.38,-.02)
        return at(q,p=BK+V(0,.12,.03))
    if n=='ra':
        q=Mesh().put(sun(n=18),k=.26,at=(0,.42,.03))+ring(.30,.010,'trim',36,6).move(0,.42,.03)
        for s in(-1,1):
            for j,(m,l,c) in enumerate(((9,.92,'main'),(8,.66,'main2'),(6,.42,'trim'))):
                for i in range(m):a=.62+.145*i+.05*j;q+=leaf(bez((.05*s,.10,.02*j),(sin(a)*l*.5*s,.12+cos(a)*l*.5,.06-.02*j),(sin(a+.06)*l*s,.10+cos(a+.06)*l,.03-.02*j),n=7),[.016,.036,.038,.004],c,up=(0,0,-1),thick=.005,rim='trim' if j<2 else None)
            q+=tube(bez((.03*s,.10,-.03),(.22*s,.30,-.02),(.52*s,.40,.02),(.78*s,.42,.03),n=12),[.030,.034,.024,.004],'trim',7)
        return at(q,p=BK+V(0,-.02,.03))
    if n=='odin':
        q=Mesh()
        for s in(-1,1):
            for j,(m,l,c) in enumerate(((8,.98,'main'),(7,.72,'main2'),(5,.46,'steel'))):
                for i in range(m):a=.42+.19*i+.06*j;q+=blade(np.linspace(0,l,7),[.018,.036,.030,.001],[.018,.036,.030,.001],.006,c,'trim').turn('z',-a*s).turn('x',.10-.04*j).move(.07*s,.04,.05-.025*j)
        q+=Mesh().put(ring(.25,.012,'trim',36,6),at=(0,.40,.05))+Mesh().put(knot('steel'),k=.19,at=(0,.38,.05))
        for i in range(8):a=tau*i/8;q+=tube([(cos(a)*.21,.40+sin(a)*.21,.03),(cos(a)*.29,.40+sin(a)*.29,.03)],.007,'glow',4)
        return at(q,p=BK+V(0,-.02,.03))
    if n=='death':
        q=Mesh()
        for s in(-1,1):
            A=bez((.05*s,.05,0),(.20*s,.34,.05),(.36*s,.56,.06),(.60*s,.62,.04),n=14);q+=tube(A,[.034,.030,.024,.014],'bone',7)
            for i in range(6):
                p=A[3+2*i-(i>4)];a=.95+.20*i;l=.62-.055*i;q+=tube(bez(p,p+V(sin(a)*l*.55*s,-cos(a)*l*.30,.05),p+V(sin(a-.35)*l*.75*s,-l*.72,.02),n=9),[.020,.017,.012,.001],'bone',6)
                if i<5:
                    p2=A[5+2*i-(i>3)];q+=leaf(bez((p+p2)/2,(p+p2)/2+V(sin(a)*l*.45*s,-cos(a)*l*.30,.055),(p+p2)/2+V(sin(a-.3)*l*.60*s,-l*.60,.04),n=6),[.03,.055,.048,.002],'main2',up=(0,0,-1),thick=.003,mid='glow')
            q+=gem(.03,.05,'glow',6).move(*A[-1])
        return at(q+Mesh().put(skull(),k=.17,at=(0,.34,-.02)),p=BK+V(0,-.02,.02))
# ---------------------------------------------------------------- jewels: only for their pictures
def motif(n,k=1.):return {'lion':lion,'moth':moth,'lotus':lambda:Mesh().put(lotus(),M=rot('x',-1.25)),'magma':flame,'tort':hexa,'bird':bird,'drag':dragon,'tiger':tiger,'zeus':bolt,'ra':horus,'odin':lambda:knot('steel'),'death':skull}[n]()
def j_ring(n):
    k='bone' if n=='death' else 'steel' if n in('magma','tiger') else 'trim';M=ring(.62,.12,k,30,8,1.25).move(0,-.42,0)+ring(.62,.045,'main2',30,6,3.0).move(0,-.42,0)+plate(oval(.44,.40,18),.16,k,.10).move(0,.24,-.05)
    for s in(-1,1):M+=gem(.10,.12,'glow',6).turn('x',-pi/2).move(.44*s,.06,-.14)
    return M+sign(motif(n),.44,(0,.30,-.30))
def j_neck(n):
    M=Mesh();P=bez((-.66,.95,.10),(-.60,.30,0),(-.32,-.08,-.05),(0,-.20,-.08),(.32,-.08,-.05),(.60,.30,0),(.66,.95,.10),n=25)
    for i in range(24):M+=(ball(.052,'trim' if i%2 else 'main2',8,6) if n not in('death','odin') else gem(.050,.055,'bone' if n=='death' else 'steel',5)).move(*((P[i]+P[i+1])/2))
    return M+plate(oval(.20,.12,12),.05,'trim',.04).move(0,-.22,-.08)+sign(motif(n),.42,(0,-.56,-.16))+gem(.08,.16,'glow',6).turn('x',pi).move(0,-1.02 if n!='zeus' else -1.08,-.10)
def j_ear(n):
    o=ring(.16,.028,'trim',20,6).move(0,.74,0)+gem(.10,.12,'glow',6).move(0,.50,0)+sign(motif(n),.30,(0,.16,-.06))
    for i in range(3):x=.13*(i-1);o+=tube([(x*.7,-.12,0),(x,-.42-.16*(i==1),0)],.014,'trim',4)+gem(.055,.16,'main2' if i!=1 else 'glow',5,.07).move(x,-.52-.16*(i==1),0)
    return o.size(.86).move(-.36,.04,.10)+o.size(.86).move(.36,-.10,-.10)
def j_brace(n):
    k='bone' if n=='death' else 'steel' if n in('magma','tiger') else 'trim';M=Mesh().put(ring(.70,.17,'main',36,8,1.0),k=(1,1,1),M=F90@rot('x',0))+Mesh().put(ring(.74,.055,k,36,6),M=F90,at=(0,.20,0))+Mesh().put(ring(.74,.055,k,36,6),M=F90,at=(0,-.20,0))
    for i in range(10):a=tau*i/10;M+=gem(.055,.09,'glow' if i%2 else 'main2',6).move(sin(a)*.88,0,-cos(a)*.88)
    return Mesh().put(M+sign(motif(n),.40,(0,0,-.98)),M=rot('x',-.42))
# ---------------------------------------------------------------- beings of light for the skills: they look along -z
def f_dragon():
    t=np.linspace(0,1,70);P=np.column_stack([.55*np.sin(t*tau*1.6)*np.minimum(1,t*4),.42*np.sin(t*tau*1.6+1.1)*np.minimum(1,t*4),.6+5.6*t]);M=tube(P,lambda x:.02+.24*(1-x)**.6*min(1,.75+x*4),'main',10)
    for i in range(3,66,4):M+=leaf([P[i]+V(0,.18*(1-t[i]),0),P[i]+V(0,.36*(1-t[i])+.05,.10),P[i]+V(0,.44*(1-t[i])+.06,.32)],[.07,.07,.004],'main2',up=(1,0,0),thick=.01)
    for k in(14,34):
        for sg in(-1,1):M+=tube(bez(P[k],P[k]+V(.35*sg,-.22,-.05),P[k]+V(.42*sg,-.50,-.30),n=6),[.08,.06,.02],'main',6)
    return M+Mesh().put(dragon(),k=.72)
def f_bird():
    M=Mesh().put(bird(),k=.42,at=(0,.05,-.95))+loft([[.55,.0,.12,.10,.12],[.10,.02,.27,.22,.24],[-.40,.04,.25,.22,.22],[-.80,.06,.14,.13,.13]],'main',10)
    for s in(-1,1):
        for j,(m,l,z) in enumerate(((10,2.3,0),(8,1.5,-.10))):
            for i in range(m):a=.20+.135*i;M+=leaf(bez((.18*s,.05,-.30+.04*i),(cos(a*.8)*l*.5*s,.32-.02*i,-.45+sin(a)*l*.45),(cos(a*.8)*l*s,.20-.05*i,-.62+sin(a)*l*.95),n=7),[.05,.13,.12,.01],('main','main2')[j],up=(0,1,0),thick=.015)
        for i in range(3):M+=leaf(bez((.05*s,.0,.5),(.22*s+.10*i*s,-.05,1.4),(.40*s+.24*i*s,.05,2.6-.3*i),n=8),[.04,.10,.14,.01],'main2',up=(0,1,0),thick=.015)
    return M
def f_lion():
    M=lion().move(0,0,-.3)
    for i in range(12):a=tau*i/12;M+=leaf(bez((cos(a)*.55,sin(a)*.55,.1),(cos(a)*.95,sin(a)*.95,.6),(cos(a)*.75,sin(a)*.75,1.7),n=6),[.12,.20,.01],'trim',up=(cos(a),sin(a),0),thick=.02)
    return M
def f_tiger():
    M=tiger().move(0,.1,-.3)+loft([[1.5,.10,.05,.05,.05],[.8,.12,.36,.34,.32],[.0,.10,.46,.42,.40]],'main',10)
    for s in(-1,1):
        M+=tube(bez((.38*s,-.1,.3),(.62*s,-.35,-.1),(.60*s,-.30,-.65),n=7),[.17,.14,.13],'main',8)
        for i in range(3):M+=tube(bez((.60*s+(i-1)*.09,-.28,-.70),(.62*s+(i-1)*.11,-.34,-.92),(.62*s+(i-1)*.12,-.55,-1.0),n=5),[.035,.028,.002],'steel',5)
    return M
def f_snake():
    t=np.linspace(0,1,90);a=t*tau*2.6;r=1.0-.25*t;P=np.column_stack([r*np.cos(a),.15+1.9*t,r*np.sin(a)]);P=np.vstack([P,[P[-1]+V(.12,.35,-.25),P[-1]+V(.05,.55,-.65)]]);P=bez(*P[::3],n=90);return tube(P,lambda x:.03+.17*min(1,x*3),'main',9)+Mesh().put(snake(),k=.62,at=P[-1]+V(0,.03,-.2),M=rot('x',-.35))
def f_shell():
    M=Mesh()
    for th,n in((.0,1),(.52,6),(1.02,11),(1.45,14)):
        for i in range(n):
            ph=tau*i/n+th;d=V(sin(th)*cos(ph),cos(th),sin(th)*sin(ph));u=np.cross(d,(0,0,1.) if abs(d[2])<.9 else (1.,0,0));u/=np.linalg.norm(u);w=np.cross(d,u);M+=Mesh().put(plate(oval(.265,.265,6),.03,'main',.05),M=np.stack([u,w,d],1),at=d)
    return M
def f_claw():
    M=Mesh()
    for i in(-1,0,1):M+=leaf(bez((-1.0+.1*i,.95+.34*i,.12),(-.1,.18+.36*i,-.18),(1.05-.1*abs(i),-.75+.34*i,.10),n=12),[.004,.055,.12,.07,.004],'steel',up=(0,0,-1),thick=.03,fold=.1)
    return M
def f_hand():
    M=tube(bez((0,-.4,0),(0,.35,.05),(0,.8,0),n=6),[.10,.075,.09],'bone',7)+ball(.17,'bone',9,6,(1.2,1,.7)).move(0,.95,0)
    for i in range(5):x=-.24+.12*i;M+=tube(bez((x*.7,1.05,0),(x*1.7,1.42-.04*abs(i-2),.04),(x*1.8,1.62-.06*abs(i-2),-.16),(x*1.5,1.55-.05*abs(i-2),-.42),n=8),[.045,.04,.03,.002],'bone',6)
    return M
LIGHT={'f_dragon':f_dragon,'f_bird':f_bird,'f_lion':f_lion,'f_tiger':f_tiger,'f_snake':f_snake,'f_shell':f_shell,'f_claw':f_claw,'f_hand':f_hand,'f_moth':lambda:Mesh().put(moth(),M=rot('x',-pi/2)),'f_lotus':lambda:lotus(tier=((12,1.,.10),(10,.86,.50),(8,.66,.85),(5,.42,1.15))),'f_petal':lambda:leaf(bez((0,0,.5),(0,.05,0),(0,0,-.5),n=6),[.03,.17,.004],'main',up=(0,1,0),thick=.03),
    'f_feather':lambda:leaf(bez((0,0,.7),(.04,.03,0),(0,0,-.7),n=8),[.02,.13,.11,.004],'main',up=(0,1,0),thick=.03,mid='glow'),'f_sword':lambda:Mesh().put(w_tort(),M=rot('x',-pi/2)),'f_skull':skull,'f_rune':lambda:knot()+ring(1.05,.05,'trim',30,6),'f_drop':lambda:gem(.16,.62,'glow',6,.30).turn('x',-pi/2)}
WEAPON={'w_lion':(w_lion,'lion'),'w_moth':(w_moth,'moth'),'w_lotus':(w_lotus,'lotus'),'w_magma':(w_magma,'magma'),'w_tort':(w_tort,'tort'),'w_bird':(w_bird,'bird'),'w_drag':(w_drag,'drag'),'w_tiger':(w_tiger,'tiger'),'w_wand':(w_wand,'ra'),'w_fang':(w_fang,'death'),'w_s_lion':(s_lion,'lion'),'w_s_tort':(s_tort,'tort'),'w_s_odin':(s_odin,'odin')}
if __name__=='__main__':
    want=sys.argv[1:];ok=lambda n:not want or any(n==w or n.startswith(w+'_') or n.endswith('_'+w) for w in want)
    for n,(f,c) in WEAPON.items():
        if ok(n):save(n,f(),c,(3400,1500,600,240))
    for n,f in LIGHT.items():
        if ok(n):save(n,f(),'zeus',(1900,800,300))
    for n in SET:
        if ok('x_suit_'+n):save('x_suit_'+n,armour(n),n,(5200,2400,1000,420),True)
        if ok('x_whole_'+n):
            m=back(n)
            for q in m.L:q['bone']=Bn['chest']
            save('x_whole_'+n,m,n,(3200,1500,650,280),True)
        for k,f in(('ring',j_ring),('neck',j_neck),('ear',j_ear),('brace',j_brace)):
            if ok('j_%s_%s'%(k,n)):save('j_%s_%s'%(k,n),f(n),n,(6000,3000)) # only for their pictures (icons_sets.gd): take them out of the folder before the last baking
