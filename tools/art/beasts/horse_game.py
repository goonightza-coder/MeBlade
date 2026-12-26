from herd import *
from horse_ import h_flow,hh
import sys
def horsebase(name,pose,edit=None,sub=1):
    fresh(1);b=load(name,edit or (lambda P:P),pose,sub=sub);b['w']=wide(b['w']);return b
def split_legs(b,B_):
    z=b['P'][:,2];w=b['w'];y=b['P'][:,1]
    for q,s_ in(('l','L'),('r','R')):
        for a,(up,lo,ik) in(('f',('FrontUpperLeg.','FrontLowerLeg.','IKFrontLeg.')),):
            i,j,k=[BONES.index(a+q+c) for c in'abc'];zk=B_[ik+s_][0][2];t=1-ss(zk-.10,zk+.12,z);m=w[:,j]+w[:,k];w[:,k]=m*t;w[:,j]=m*(1-t)

import horse_
def horseat(B_,back,wing=None):
    at={'body':V(0,0,2.77*back),'hip':V(0,.2,2.84*back),'chest':V(0,-.17,2.70*back),'n1':B_['Neck1'][0],'n2':B_['Neck2'][0],'n3':B_['Neck3'][0],'head':B_['Head'][0],'t1':B_['Tail1'][0]}
    if 'Tail7' in B_:at.update({'t2':B_['Tail2'][0],'t3':B_['Tail3'][0],'t4':B_['Tail4'][0],'t5':B_['Tail6'][0]})
    feet=[]
    for a,q in(('l',1),('r',-1)):
        s_=a.upper();g=lambda n:B_[n+'.'+s_][0]
        at['f%sa'%a]=g('FrontUpperLeg');at['f%sb'%a]=g('FrontLowerLeg')+V(0,-.03,0);at['f%sc'%a]=g('IKFrontLeg');at['h%sa'%a]=g('BackLeg');at['h%sb'%a]=g('BackUpperLeg');at['h%sc'%a]=g('BackLowerLeg')
        feet+=[['f'+a,g('FF')*V(1,1,0)],['h'+a,g('FFB')*V(1,1,0)]]
    return at,[feet[2],feet[0],feet[3],feet[1]]
def manes(b,*a,**k):
    b=dict(b,ahead=head_dir(b))
    with Cap(horse_) as c:horse_.mane(b,*a,**k)
    return {n:G for n,G in c.G}
def eye_at(b,sel):
    P,R,T=b['P'],b['R'],b['T'];N=normals(P,T);i0=np.unique(T[sel]);O=[]
    for q in(-1,1):i=i0[R[i0][:,0]*q>0];c=P[i].mean(0);n=N[i].mean(0);n/=np.linalg.norm(n);O.append((q,c,n,np.linalg.norm(P[i]-c,axis=1).max()))
    return O
