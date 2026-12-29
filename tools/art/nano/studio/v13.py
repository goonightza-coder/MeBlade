"""the v11 suits with new breasts for crimson and jade. usage: v13.py <Q> crimson,jade"""
import sys
import v11
from v11 import *
def outline(pts,r,mt):lit(pts+pts[:1],r,mt)
def chest_crimson(F):
    """flame emperor: a burning gem in a gold frame, three tiers of wings of blades rising from it"""
    S=F.S;c=S.at(.115,0,.082)
    for g in(-1,1):
        for i,(x,z,w_,mt,y) in enumerate(((.205,.130,.040,'C',.020),(.200,.045,.038,'A',.000),(.165,-.035,.032,'B',-.006))):
            a=c+V3(g*.022,-.012,-.018*i)
            blade([a,c+V3(g*x*.55,y-.040,z*.30-.028*i),c+V3(g*x,y+.035,z)],w_,mt,(g*.12,-1,.12),'C' if mt!='C' else 'G',.45)
            blade([a+V3(g*.010,-.010,0),c+V3(g*x*.45,y-.052,z*.24-.028*i),c+V3(g*x*.78,y+.008,z*.74-.008*i)],w_*.36,'X',(g*.12,-1,.12),'W',.6)
        blade([S.at(.150,g*.10,.045),S.at(.190,g*.34,.052),S.at(.245,g*.55,.030)],.024,'C',S.at(.19,g*.34,.1)-S.at(.19,g*.34,0),'G',.4)
    d=[c+V3(x,-.030,z) for x,z in((0,.072),(.042,.006),(0,-.092),(-.042,.006))]
    prism([(0,.072),(.042,.006),(0,-.092),(-.042,.006)],lambda u,v,wd:c+V3(u,-wd-.006,v),.028,'C',edge=[])
    ball(c+V3(0,-.030,-.004),.027,MT['eye'],(.8,.6,1.6));outline([p+V3(0,-.006,0) for p in d],.0040,'G')
    for x,L in((0,.090),(-.030,.052),(.030,.052)):
        blade([c+V3(x,-.022,.045),c+V3(x*1.7,-.030,.045+L*.6),c+V3(x*1.9,-.012,.045+L)],.014,'eye' if x==0 else 'C',(0,-1,0),'G',.7)
def chest_jade(F):
    """jade demon: two white breast blades, a jade orb held in a pair of horns of the moon"""
    S=F.S;c=S.at(.105,0,.090);n=lambda s,q:S.at(s,q,.1)-S.at(s,q,0)
    for g in(-1,1):
        for s0,s1,w_,mt,add in((.040,.075,.052,'A',.050),(.095,.135,.044,'B',.042),(.150,.195,.034,'A',.034)):
            P=[S.at(s1+.030,g*.06,add+.006),S.at(s1,g*.62,add+.014),S.at(s0-.030,g*1.30,add+.008)]
            blade(P,w_,mt,n(s1,g*.55),'C',.22)
            lit([p+unit(n(s1,g*.55))*.014 for p in P],.0034,'G' if mt=='B' else 'C')
    torus(c,(0,1,0),.050,.011,MT['C'],k=56);ball(c+V3(0,-.008,0),.037,MT['eye'],(1,.65,1));torus(c+V3(0,-.014,0),(0,1,0),.064,.0045,MT['A'],k=56)
    for g in(-1,1):
        blade([c+V3(g*.008,-.016,-.070),c+V3(g*.085,-.022,-.045),c+V3(g*.105,-.008,.040),c+V3(g*.070,.010,.115)],.022,'X',(0,-1,0),'W',.5,k=18,prof=([0,.3,.7,1],[.5,1.,.7,0]))
    blade([c+V3(0,-.010,-.060),c+V3(0,-.030,-.125),c+V3(0,-.008,-.205)],.024,'A',(0,-1,0),'C',.4)
CHEST=dict(crimson=chest_crimson,jade=chest_jade)
def change(key,F):
    if key not in CHEST:return
    wipe('chest','core')
    name='chest'+key[0].upper()
    with part(name):CHEST[key](F)
    m=M.Matrix.Translation(F.S.at(.12,0,.03).tolist())@M.Matrix.Scale(1.12,4)@M.Matrix.Translation((-F.S.at(.12,0,.03)).tolist())
    for o in GR[name]:o.matrix_world=m@o.matrix_world
for k_,f_ in list(v11.HOOK.items()):v11.HOOK[k_]=(lambda F,k=k_,f=f_:(f(F),change(k,F)))
if __name__=='__main__':
    for k in sys.argv[2].split(','):run(k,float(sys.argv[1]))
