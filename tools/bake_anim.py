"""Turns the CC0 Universal Animation Library clips (Quaternius) into poses for our armour rig.
usage: python3 -I bake_anim.py UAL1.glb UAL2.glb out.bin"""
import json,struct,sys,numpy as np
from numpy.linalg import norm
FPS=30
def load(f):
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);o=20+n;return j,b[o+8:]
CT={5126:('f4',4),5123:('u2',2),5121:('u1',1),5125:('u4',4)};NC={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,B,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];t,s=CT[a['componentType']];c=NC[a['type']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0);return np.frombuffer(B,'<'+t,a['count']*c,o).reshape(a['count'],c).astype(float)
def qm(q):
    x,y,z,w=q/norm(q);return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def mq(m):
    K=np.array([[m[0,0]-m[1,1]-m[2,2],0,0,0],[m[0,1]+m[1,0],m[1,1]-m[0,0]-m[2,2],0,0],[m[0,2]+m[2,0],m[1,2]+m[2,1],m[2,2]-m[0,0]-m[1,1],0],[m[2,1]-m[1,2],m[0,2]-m[2,0],m[1,0]-m[0,1],m[0,0]+m[1,1]+m[2,2]]])/3
    w,v=np.linalg.eigh(K);return v[:,-1]*np.sign(v[3,-1] or 1)
N={'pelvis':('pelvis','DEF-hips'),'chest':('spine_03','DEF-spine.003'),'neck':('neck_01','DEF-neck'),'head':('Head','DEF-head')}
for s,S in(('l','L'),('r','R')):
    for k,a,b in(('ua','upperarm','upper_arm'),('fa','lowerarm','forearm'),('hd','hand','hand'),('mf','middle_01','f_middle.01'),('th','thigh','thigh'),('sn','calf','shin'),('ft','foot','foot'),('tb','ball','toe')):N[k+'_'+s]=(a+'_'+s,'DEF-%s.%s'%(b,S))
ORDER=['pelvis','chest','head','ua_r','ua_l','fa_r','fa_l','hd_r','hd_l','th_r','th_l','sn_r','sn_l','ft_r','ft_l']
FLIP=np.diag([-1.,1,-1])  # they face +Z, we face -Z
def frame(y,front):
    y=y/norm(y);z=-(front-y*front.dot(y));z/=norm(z);return np.array([np.cross(y,z),y,z]).T
clips=[]
for f in sys.argv[1:3]:
    j,B=load(f);nd=j['nodes'];par={c:i for i,n in enumerate(nd) for c in n.get('children',[])};name={n.get('name'):i for i,n in enumerate(nd)}
    ix={k:name[v[0]] if v[0] in name else name[v[1]] for k,v in N.items()}
    order=[];
    def walk(i):
        order.append(i);[walk(c) for c in nd[i].get('children',[])]
    [walk(i) for i in range(len(nd)) if i not in par]
    def fk(T,R):
        P={};Q={}
        for i in order:
            t=T.get(i,np.array(nd[i].get('translation',[0,0,0]),float));r=qm(np.array(R.get(i,nd[i].get('rotation',[0,0,0,1])),float));s=np.array(nd[i].get('scale',[1,1,1]),float)
            if i in par:p=par[i];Q[i]=Q[p]@r;P[i]=P[p]+Q[p]@(t*SC[p]);SC[i]=SC[p]*s
            else:Q[i]=r;P[i]=t;SC[i]=s
        return {k:FLIP@P[v] for k,v in ix.items()},{k:FLIP@Q[v] for k,v in ix.items()}
    SC={}
    # bind pose gives the offset between their bones and our plates
    sk=j['skins'][0];ibm=acc(j,B,sk['inverseBindMatrices']);bind={}
    for J,m in zip(sk['joints'],ibm):bind[J]=np.linalg.inv(m.reshape(4,4).T)
    bp={k:FLIP@bind[v][:3,3] for k,v in ix.items() if v in bind};br={}
    for k,v in ix.items():
        if v in bind:m=bind[v][:3,:3];br[k]=FLIP@(m/norm(m,axis=0))
    F=np.array([0,0,-1.]);U=np.array([0,1.,0]);own={'pelvis':np.eye(3),'chest':np.eye(3),'head':np.eye(3)}
    for s in'rl':
        sd=1 if s=='r' else -1
        own['ua_'+s]=frame(bp['ua_'+s]-bp['fa_'+s],-F);own['fa_'+s]=frame(bp['fa_'+s]-bp['hd_'+s],-F)
        own['th_'+s]=frame(bp['th_'+s]-bp['sn_'+s],F);own['sn_'+s]=frame(bp['sn_'+s]-bp['ft_'+s],F)
        toe=bp['tb_'+s]-bp['ft_'+s];toe[1]=0;own['ft_'+s]=frame(U,toe)
        # a gripped hilt runs across the palm: toward the thumb, tipped a little to the fingers
        out=bp['mf_'+s]-bp['hd_'+s];out/=norm(out);th=F-out*F.dot(out);th/=norm(th);y=th*np.cos(.30)+out*np.sin(.30);x=out*np.cos(.30)-th*np.sin(.30);own['hd_'+s]=np.array([x,y,np.cross(x,y)]).T
    off={k:br[k].T@own[k] for k in ORDER}
    leg=norm(bp['th_r']-bp['sn_r'])+norm(bp['sn_r']-bp['ft_r']);scale=.88/leg;ank=bp['ft_r'][1]
    print(f.split('/')[-1],'leg',round(leg,3),'arm',round(norm(bp['ua_r']-bp['fa_r']),3),round(norm(bp['fa_r']-bp['hd_r']),3),'face',bp['tb_r']-bp['ft_r'],'right x',bp['ua_r'][0])
    for a in j['animations']:
        if a['name'] in('A_TPose','Driving_Loop') or a['name'].startswith(('Pistol','Sitting','Farm','Swim','Zombie','Idle_Rail','Idle_Talk','Climb','Dance','Fixing','Consume','Yes','Idle_No','Walk_Carry','PickUp','Punch','Push','Interact','Idle_Lantern')):continue
        ch=[];D=0
        for c in a['channels']:
            s=a['samplers'][c['sampler']];t=acc(j,B,s['input'])[:,0];v=acc(j,B,s['output']);D=max(D,t[-1])
            if s.get('interpolation')=='CUBICSPLINE':v=v.reshape(len(t),3,-1)[:,1]
            ch.append((c['target']['node'],c['target']['path'],t,v))
        n=int(round(D*FPS))+1;out=np.zeros((n,3+6+4*len(ORDER)));prev=None
        for q in range(n):
            T={};R={};tm=min(q/FPS,D)
            for i,p,t,v in ch:
                k=min(np.searchsorted(t,tm,'right')-1,len(t)-1);k=max(k,0);k2=min(k+1,len(t)-1);u=0 if k2==k else (tm-t[k])/(t[k2]-t[k])
                x,y=v[k],v[k2]
                if p=='rotation':
                    if x.dot(y)<0:y=-y
                    R[i]=x*(1-u)+y*u
                elif p=='translation':T[i]=x*(1-u)+y*u
            SC={};P,Q=fk(T,R)
            hip=(P['th_r']+P['th_l'])/2*scale;hip[1]+=.05+.09-ank*scale
            row=[*hip]
            qs=[Q[k]@off[k] for k in ORDER]
            for s in'rl':row+=[*((qs[1].T@(P['ua_'+s]-P['neck']))*scale)]
            for m in qs:row+=[*mq(m)]
            row=np.array(row)
            if prev is not None:
                for i in range(len(ORDER)):
                    o=9+4*i
                    if row[o:o+4].dot(prev[o:o+4])<0:row[o:o+4]*=-1
            out[q]=row;prev=row
        clips.append((a['name'],out.astype('<f4')))
hd=json.dumps({'fps':FPS,'order':ORDER,'stride':9+4*len(ORDER),'clips':[[n,len(d)] for n,d in clips]}).encode()
open(sys.argv[3],'wb').write(struct.pack('<I',len(hd))+hd+b''.join(d.tobytes() for _,d in clips))
for n,d in clips:print('%-24s %3d f  hip y %.2f..%.2f  move z %.2f x %.2f  shoulderR %s'%(n,len(d),d[:,1].min(),d[:,1].max(),d[-1,2]-d[0,2],d[-1,0]-d[0,0],d[0,3:6].round(2)))
