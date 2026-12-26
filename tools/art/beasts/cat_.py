from stage import *
def cat_edit(P,mane=0.):
    """a wolf becomes a great cat: short broad face, round ears, heavy limbs, a long thin tail"""
    P=P.copy();x,y,z=P.T;sg=np.sign(x)
    ear=ss(2.33,2.42,z)*(y<-1.75);P[:,2]=np.where(ear>0,2.34+(z-2.34)*.40,z);P[:,0]+=sg*.045*ear*(z-2.3)*4;x,y,z=P.T
    h=ss(-1.55,-1.85,y)*(z>1.6);P[:,0]*=1+.26*h;mz=ss(-2.05,-2.25,y)*(z>1.6);P[:,1]=np.where((y<-2.1)&(z>1.6),-2.1+(y+2.1)*.62,y);x,y,z=P.T;P[:,0]*=1+.42*ss(-2.12,-2.28,y)*(z>1.6);P[:,2]=np.where((y<-2.05)&(z>1.6),z+(z-2.02)*.30*ss(-2.05,-2.2,y),z);x,y,z=P.T;P[:,2]+=.05*h*ss(2.1,2.3,z)
    body=ss(1.0,1.4,z)*(1-h)*(y<.95);P[:,0]*=1+.17*body;P[:,2]-=.05*body*(z<1.5)
    for cy in(-.93,.93):
        for q in(-1,1):
            m=(P[:,2]<1.15)&(P[:,0]*q>.05)&(np.abs(P[:,1]-cy)<.62);cx=q*.335
            P[m,0]=cx+(P[m,0]-cx)*(1+.42*(1-ss(.8,1.15,P[m,2])));zz=P[m,2];pw=1-ss(.10,.28,zz);P[m,1]=P[m,1]+0*zz-.05*pw
    t=ss(.85,1.15,y)*(z>1.5);c=np.interp(y,[.8,1.3,1.9,2.4,3],[1.92,1.97,1.90,1.93,2.0]);P[:,2]=P[:,2]*(1-t)+(c+(P[:,2]-c)*.42)*t;P[:,0]*=1-.52*t;P[:,1]=np.where(y>1,1+(y-1)*1.25,P[:,1]);return P
hd=lambda r:ss(-1.60,-1.90,r[:,1])*ss(1.7,1.9,r[:,2])
def cat_flow(r,n):
    y,z=r[:,1],r[:,2];l=(1-ss(.95,1.45,z))[:,None];d=np.tile(V(0,1,-.18),(len(r),1))*(1-l)+V(0,.18,-1)*l;h=hd(r)[:,None];d=d*(1-h)+np.column_stack([np.sign(r[:,0])*.55,np.full(len(r),1.),(z-2.14)*1.4])*h;e=(z>2.36)&(y<-1.75);d[e]=V(0,.2,1);t=ss(1.0,1.2,y)[:,None];d=d*(1-t)+(V(0,1,0)+n*.12)*t;return d+noise(r,2.4,3)[:,None]*V(.12,.05,.08)
def cat_len(r,ruff=.13):
    y,z=r[:,1],r[:,2];L=.075+.03*(1-ss(1.2,1.5,z))*ss(.9,1.1,z);h=hd(r);L=L*(1-h)+h*(.030+ruff*ss(-2.05,-1.80,y)*(1-ss(2.18,2.32,z)*.6));L=L+.11*np.exp(-((y+1.45)/.2)**2)*(1-ss(1.75,2.1,z))*(z>1.2);t=ss(1.1,1.3,y);L=L*(1-t)+t*(.085+.04*ss(2.9,3.4,y));return np.where((z>2.36)&(y<-1.75),.035,L*(.45+.55*ss(.1,.9,z)))
def stripes(r):
    """0..1 dark bands that taper and break as those of a tiger"""
    x,y,z=np.abs(r[:,0]),r[:,1],r[:,2];q=noise(r,1.7,6);q2=noise(r,3.7,9)
    u=y*2.15+.42*q+(1.75-z)*.35*np.sign(y);v=np.abs((u%1)-.5)*2;w=.42+.20*q2;t=ss(.98,1.38,z+.10*q2);s=ss(1-w*t-.04,1-w*t+.06,v)*ss(.0,.15,t)
    u2=z*3.6+.25*q+x*.8;v2=np.abs((u2%1)-.5)*2;leg=(1-ss(1.0,1.35,z))*ss(.18,.4,z);inn=ss(.20,.34,x+0*z);s=np.maximum(s,ss(.72,.86,v2+.10*q2)*leg*inn*.95)
    h=hd(r);b=np.maximum(ss(.60,.78,np.abs((((z-2.25)*7.5+x*2.2)%1)-.5)*2)*ss(2.25,2.31,z)*(x<.17)*ss(-2.22,-2.12,y),ss(.62,.80,np.abs((((y+1.9)*5.2+(z-2.1)*3.2)%1)-.5)*2)*ss(.17,.24,x)*ss(-2.08,-2.0,y));s=s*(1-h)+b*h
    t=ss(1.05,1.15,y);ty=ss(.35,.55,np.abs((((y)*2.6)%1)-.5)*2);s=s*(1-t)+np.maximum(ty*.95,ss(3.1,3.3,y))*t;return np.clip(s,0,1)
