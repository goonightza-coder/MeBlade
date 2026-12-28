"""Icons of the 24 skills of the nano machines (drawn with cairo) and the cards (from tools/view_nano, bust=1). python3 icons.py <folder of the busts>"""
import cairocffi as C,numpy as np,cv2,sys
from math import *
OUT='/home/claude/pet/assets/icons/';S=480
COL=dict(aegis=((.70,.92,1),(.04,.30,1)),shadow=((1,.66,.64),(.95,.02,.10)),divine=((1,.96,.74),(1,.62,.10)),titan=((.88,1,.60),(.22,.85,.05)),meteor=((1,.82,.70),(1,.10,.12)),nexus=((.80,.98,1),(.02,.60,1)))
def draw(k,n):
    a,b=COL[k];s=C.ImageSurface(C.FORMAT_ARGB32,S,S);x=C.Context(s);x.translate(S/2,S/2);x.scale(S/200,S/200);R=np.random.default_rng(hash((k,n))%9999)
    def poly(P,c=(1,1,1),al=1.):
        x.move_to(*P[0]);[x.line_to(*p) for p in P[1:]];x.close_path();x.set_source_rgba(*c,al);x.fill()
    def blade(p,ang,L,w,c0=None,c1=None):
        c0=c0 or a;c1=c1 or b;x.save();x.translate(*p);x.rotate(ang);poly([(0,-L),(w,-L*.72),(w*.8,0),(-w*.8,0),(-w,-L*.72)],c1);poly([(0,-L),(w,-L*.72),(w*.8,0),(0,0)],c0);poly([(0,-L*.92),(w*.28,-L*.70),(w*.25,0),(-w*.25,0),(-w*.28,-L*.70)]);x.restore()
    def ring(p,r,w,c=b,a0=0,a1=tau,al=1.,sq=1.):x.save();x.translate(*p);x.scale(1,sq);x.arc(0,0,r,a0,a1);x.restore();x.set_line_width(w);x.set_source_rgba(*c,al);x.stroke()
    def beam(p,q,w):
        d=np.array(q,float)-p;l=np.hypot(*d);u=d/l;v=np.array([-u[1],u[0]])
        for ww,c,al in((w,b,.55),(w*.62,a,.9),(w*.28,(1,1,1),1)):poly([tuple(np.array(p)+v*ww*.35),tuple(np.array(q)+v*ww),tuple(np.array(q)-v*ww),tuple(np.array(p)-v*ww*.35)],c,al)
    def star(p,r,m=8,c=(1,1,1),k_=.32):poly([(p[0]+cos(i*pi/m)*r*(1 if i%2==0 else k_),p[1]+sin(i*pi/m)*r*(1 if i%2==0 else k_)) for i in range(2*m)],c)
    def drone(p,ang,z=1.):
        x.save();x.translate(*p);x.rotate(ang);x.scale(z,z);poly([(0,-26),(8,-4),(30,12),(7,9),(0,18),(-7,9),(-30,12),(-8,-4)],a);poly([(0,-26),(8,-4),(0,18)],b);x.arc(0,0,4.5,0,tau);x.set_source_rgb(1,1,1);x.fill();x.restore()
    def bolt(P,w):
        for ww,c in((w*2.2,b),(w,a),(w*.45,(1,1,1))):x.move_to(*P[0]);[x.line_to(*p) for p in P[1:]];x.set_line_width(ww);x.set_line_join(C.LINE_JOIN_MITER);x.set_source_rgb(*c);x.stroke()
    def slash(r,a0,a1,w,p=(0,0)):
        t=np.linspace(a0,a1,40);u=np.sin((t-a0)/(a1-a0)*pi);o=[(p[0]+cos(q)*(r+w*h),p[1]+sin(q)*(r+w*h)) for q,h in zip(t,u)];i=[(p[0]+cos(q)*(r-w*h*.5),p[1]+sin(q)*(r-w*h*.5)) for q,h in zip(t,u)];poly(o+i[::-1],b);i=[(p[0]+cos(q)*(r+w*h*.35),p[1]+sin(q)*(r+w*h*.35)) for q,h in zip(t,u)];poly(o+i[::-1],a)
    def fist():
        poly([(-34,-30),(30,-34),(42,-6),(34,26),(-26,30),(-40,4)],a);poly([(-34,-30),(30,-34),(20,-8),(-30,-4)],(1,1,1),.8)
        for i in range(4):poly([(-28+16*i,22),(-15+16*i,21),(-14+16*i,44),(-27+16*i,45)],b)
    id_=k+str(n)
    if id_=='aegis1':slash(70,-2.6,.3,26,(-10,40));slash(70,.6,3.4,20,(10,-40));blade((-46,62),.75,150,11)
    elif id_=='aegis2':beam((-74,40),(88,-46),30);poly([(-92,40),(-40,14),(-34,34),(-84,66)],a);star((-70,40),20)
    elif id_=='aegis3':
        [poly([(cos(i*pi/3+pi/6)*r,sin(i*pi/3+pi/6)*r) for i in range(6)],c,al) for r,c,al in((78,b,.45),(64,a,.5),(30,(1,1,1),.9))];[drone((cos(i*pi/2+pi/4)*78,sin(i*pi/2+pi/4)*78),i*pi/2+pi/4+pi/2,.8) for i in range(4)]
    elif id_=='aegis4':[poly([(-w,-96),(w,-96),(w*.7,56),(-w*.7,56)],c,al) for w,c,al in((40,b,.6),(26,a,.9),(11,(1,1,1),1))];ring((0,58),62,9,a,sq=.32);star((0,56),44)
    elif id_=='shadow1':[blade((-60+34*i,70-8*i),.55,118,9,a if i%2 else b,b if i%2 else (.35,0,.05)) for i in range(4)]
    elif id_=='shadow2':[beam((-70+10*i,60-i*4),(20+22*(i%3),-80+30*i),6) for i in range(6)];[star((20+22*(i%3),-80+30*i),13) for i in range(6)]
    elif id_=='shadow3':[slash(96,-.55+.0*i,.95,12,(-112+24*i,-30+14*i)) for i in range(5)]
    elif id_=='shadow4':poly([(-88,-50),(0,-20),(88,-50),(40,4),(16,-2),(0,20),(-16,-2),(-40,4)],b);poly([(-52,52),(0,30),(52,52),(24,60),(0,84),(-24,60)],b);[poly([(x_-9,-14),(x_+9,-14),(x_,34)],(1,1,1)) for x_ in(-30,30)];star((-44,-30),11);star((44,-30),11)
    elif id_=='divine1':[blade((0,64),q,130-abs(q)*28,10) for q in np.linspace(-1.15,1.15,9)]
    elif id_=='divine2':ring((-14,0),74,10,a,-1.25,1.25);beam((-90,0),(70,0),7);poly([(96,0),(56,-18),(66,0),(56,18)],(1,1,1));poly([(-90,0),(-66,-16),(-52,0),(-66,16)],a)
    elif id_=='divine3':
        for e in(1,-1):[blade((e*10,58),e*q,104-18*abs(q-1),9) for q in np.linspace(.35,1.9,6)]
        x.move_to(0,40);x.curve_to(-46,4,-26,-34,0,-10);x.curve_to(26,-34,46,4,0,40);x.set_source_rgb(1,1,1);x.fill()
    elif id_=='divine4':[poly([(X-w,-96),(X+w,-96),(X+w,40+Y),(X-w,40+Y)],c,al) for X,Y in((-60,0),(60,0),(-30,22),(30,22),(0,36)) for w,c,al in((13,b,.6),(8,a,.9),(3,(1,1,1),1))];ring((0,-66),40,7,a,sq=.35);ring((0,58),76,7,a,sq=.3)
    elif id_=='titan1':poly([(20,-80),(92,0),(20,80),(34,24),(-20,24),(-20,-24),(34,-24)],b);poly([(20,-80),(92,0),(34,-24)],a);[poly([(-90,y-5),(-32,y-9),(-32,y+9),(-90,y+5)],a) for y in(-34,0,34)]
    elif id_=='titan2':[(x.arc(cos(i*pi/3)*46,sin(i*pi/3)*46,22,0,tau),x.set_source_rgb(*b),x.fill(),x.arc(cos(i*pi/3)*46,sin(i*pi/3)*46,13,0,tau),x.set_source_rgb(.04,.08,.02),x.fill()) for i in range(6)];ring((0,0),80,8,a);star((46,0),34);x.arc(0,0,12,0,tau);x.set_source_rgb(*a);x.fill()
    elif id_=='titan3':
        for X,Y,z in((-46,-10,1),(4,-34,1.15),(52,4,.95)):x.save();x.translate(X,Y);x.rotate(.35);x.scale(z,z);poly([(0,46),(14,26),(14,-22),(-14,-22),(-14,26)],a);poly([(0,46),(14,26),(0,26)],(1,1,1));poly([(-14,-22),(-28,-38),(-10,-34),(0,-72),(10,-34),(28,-38),(14,-22)],b);x.restore()
        star((10,76),30,7,(1,.6,.2))
    elif id_=='titan4':x.save();x.translate(0,-30);x.scale(1.2,1.2);fist();x.restore();bolt([(-90,58),(-46,44),(-30,64),(0,40),(26,66),(50,46),(92,60)],7);[poly([(X-10,84),(X+4,60),(X+14,86)],b) for X in(-60,-10,46)]
    elif id_=='meteor1':[poly([(-90,40+i*16),(70-i*14,-60+i*22),(-70,56+i*16)],c) for i,c in enumerate((b,a,b))];blade((-20,30),.95,120,10)
    elif id_=='meteor2':bolt([(-70,-84),(-10,-30),(-34,-14),(30,30),(4,42),(66,92)],10);bolt([(-10,-30),(48,-52),(38,-34),(86,-44)],6);[star(p,15) for p in((-70,-80),(84,-44),(64,86))]
    elif id_=='meteor3':[slash(66,i*pi/2,i*pi/2+1.45,18) for i in range(4)];[drone((cos(i*pi/2+1.5)*70,sin(i*pi/2+1.5)*70),i*pi/2+1.5+pi,.9) for i in range(4)]
    elif id_=='meteor4':[poly([(88-i*10,-96+i*4),(96-i*4,-80+i*8),(-26+i*4,62-i*6),(-44+i*8,34+i*4)],c) for i,c in enumerate((b,(1,.45,.1),a))];x.arc(-34,46,34,0,tau);x.set_source_rgb(*b);x.fill();x.arc(-38,42,22,0,tau);x.set_source_rgb(1,1,1);x.fill()
    elif id_=='nexus1':[slash(40+18*i,i*1.9,i*1.9+3.6,13) for i in range(3)];x.arc(0,0,30,0,tau);x.set_source_rgb(.01,.02,.10);x.fill();ring((0,0),31,5,(1,1,1))
    elif id_=='nexus2':beam((-90,0),(92,0),13);[ring((-58+38*i,0),44-3*i,6,a if i%2 else b,sq=1.) if False else (x.save(),x.translate(-58+38*i,0),x.scale(.35,1),x.arc(0,0,30+9*i,0,tau),x.restore(),x.set_line_width(7),x.set_source_rgb(*(a if i%2 else b)),x.stroke()) for i in range(4)]
    elif id_=='nexus3':[ring((0,0),r,6,c,sq=q) for r,c,q in((84,b,.42),(66,a,.42))];[(x.save(),x.rotate(q),ring((0,0),84,6,c,sq=.36),x.restore()) for q,c in((1.05,a),(-1.05,b))];star((0,0),42);[star((cos(q)*84,sin(q)*36),11) for q in(.3,2.2,4.1)]
    elif id_=='nexus4':ring((0,34),84,8,b,sq=.34);ring((0,34),60,6,a,sq=.34);[beam((X*.4+30,-96),(X,Y),7) or star((X,Y),16) for X,Y in((-58,20),(-18,46),(26,22),(62,40),(0,8))]
    im=np.ndarray((S,S,4),np.uint8,s.get_data()).copy();im=cv2.resize(im,(160,160),interpolation=cv2.INTER_AREA);al=im[...,3:].astype(float)/255;im[...,:3]=np.clip(np.where(al>0,im[...,:3]/np.maximum(al,1e-3),0),0,255);cv2.imwrite(OUT+'sk_n_%s%d.png'%(k,n),im)
if __name__=='__main__':
    for k in COL:
        for n in range(1,5):draw(k,n)
        b=cv2.imread(sys.argv[1]+'/b_%s.png'%k,-1);cv2.imwrite(OUT+'nano_%s.png'%k,cv2.resize(b,(224,224),interpolation=cv2.INTER_AREA))
