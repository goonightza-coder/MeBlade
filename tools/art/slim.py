"""Heads, coats, weapons and foes -> small meshes with levels of detail and one short material table.
Reads src.tar.xz (figs: bodies, weapons and wings made by forge/; heads: made by heads/) and unpacks it once into a temporary folder.
python3 slim.py -> <tmp>/meblade_art/people/*.bin and pal.json, then: godot --headless --script res://tools/art/bake.gd -- that folder"""
import sys,json,struct,os,numpy as np
import tarfile,tempfile
HERE=os.path.dirname(os.path.abspath(__file__));SRC=os.path.join(tempfile.gettempdir(),'meblade_art','src','')
if not os.path.exists(SRC+'heads/b4.bin'):
    os.makedirs(SRC,exist_ok=True)
    with tarfile.open(HERE+'/src.tar.xz') as t:t.extractall(SRC,filter='data')
FIGS=SRC+'figs/';sys.path.insert(0,HERE+'/forge');os.chdir(HERE+'/forge')
import opt,opt2
from opt import *
opt.FAC.update({'small':.30,'stuff':1.,'head':.60,'hair':1.})
OUT=os.path.join(tempfile.gettempdir(),'meblade_art','people','')
PALO=json.load(open(FIGS+'pal.json'));NEW=[];slack=False
def row(base,met,edge,wear,glow,e,deep):
    r=[round(float(x),4) for x in [*base,met,*edge,wear,*glow,e,*deep,0]]
    if r not in NEW:NEW.append(r);assert len(NEW)<250 or slack
    return NEW.index(r)
def from_stuff(i):
    q=PALO['stuff'][i];return row(q[0:3],q[3],q[8:11],q[11],q[16:19],q[19],q[4:7])
def from_small(i):
    q=PALO['small'][i];return row(q[0:3],0,[1,1,1],0,q[0:3],.9+q[3],[x*.3 for x in q[0:3]])
def from_hair(i):
    q=PALO['hair'][i];return row([(a+b)/2 for a,b in zip(q[0:3],q[4:7])],0,[1,1,1],0,[0,0,0],0,q[0:3])
def raw(f):
    b=open(f,'rb').read();n=struct.unpack('<I',b[:4])[0];h=json.loads(b[4:4+n]);at=4+n;G={}
    def take(c,t,w):
        nonlocal at
        a=np.frombuffer(b,t,c*w,at).reshape(c,w).copy();at+=c*w*4;return a
    for s in h['surf']:
        nv=s[1];q=dict(P=take(nv,'<f4',3),N=take(nv,'<f4',3),A=take(nv,'<f4',4),U=take(nv,'<f4',2),C=take(nv,'<f4',4),I=take(nv,'<i4',4),W=take(nv,'<f4',4));q['T']=take(s[2],'<i4',1).reshape(-1,3).astype(int)
        for l in s[3]:at+=int(l[1])*4
        G[s[0]]=q
    return h,G
def one(G):
    """every material becomes a row of the one table"""
    L=[]
    for g,q in G.items():
        C=q['C'];ch=3 if g=='stuff' else 1;r=np.round(C[:,ch]*255).astype(int);f={'stuff':from_stuff,'small':from_small,'hair':from_hair}[g];m={i:f(i) for i in np.unique(r)};nr=np.array([m[i] for i in r])/255.
        if g!='stuff':C=np.stack([np.clip(C[:,0],.3,1),0*C[:,0],np.ones(len(C)),nr],1)
        else:C=C.copy();C[:,3]=nr
        q=dict(q);q['C']=C;L.append(q)
    n=0;T=[]
    for q in L:T.append(q['T']+n);n+=len(q['P'])
    o={k:np.concatenate([q[k] for q in L]) for k in 'PNAUCIW'};o['T']=np.concatenate(T);o['U']=o['U']*0;o['A']=o['A']*0;o['A'][:,3]=1;return {'stuff':weld(o)}
def out(name,G,extra,uv=(),tan=()):
    hd={'surf':[],**extra};bl=[]
    for g,q in G.items():
        vc=lambda t:cache(t,len(q['P']));q['T']=vc(q['T']);q['L']=[(e,vc(t)) for e,t in q['L']]
        u,first=np.unique(q['T'].reshape(-1),return_index=True);order=u[np.argsort(first)];new=np.zeros(len(q['P']),int);new[order]=np.arange(len(order))
        for k in'PNAUCIW':q[k]=q[k][order]
        q['T']=new[q['T']];q['L']=[(e,new[t]) for e,t in q['L']]
        hd['surf'].append([g,len(q['P']),len(q['T'])*3,[[e,len(t)*3] for e,t in q['L']],int(g in uv),int(g in tan)])
        for k,t in(('P','<f4'),('N','<f4'),('A','<f4'),('U','<f4'),('C','<f4'),('I','<i4'),('W','<f4')):bl.append(q[k].astype(t).tobytes())
        for t in[q['T']]+[t for _,t in q['L']]:bl.append(t.astype('<i4').tobytes())
    j=json.dumps(hd).encode();j+=b' '*((4-len(j)%4)%4);open(OUT+name+'.bin','wb').write(struct.pack('<I',len(j))+j+b''.join(bl))
KEEP=('bones','bind','wr','sh','fa')
def rig(f,name,lods,sc=1.):
    h,G=raw(f);G,e,c=finish(one(G),lods);out(name,G,{k:h[k] for k in KEEP}|{'scale':sc,'two':h.get('two',False)});print(name,c,[round(x*1000,1) for x in e],flush=True)
def held(f,name,lods):
    h,G=raw(f);G,e,c=finish(one(G),lods);P=G['stuff']['P'];out(name,G,{'lo':P.min(0).tolist(),'hi':P.max(0).tolist()});print(name,c,flush=True)
BIND={}
def head(who,man):
    b=open(SRC+'heads/%s.bin'%who,'rb').read();n=struct.unpack('<I',b[:4])[0];H=json.loads(b[4:4+n]);at=4+n;S={}
    for g,nv,ni in H:
        q={}
        for k,w,t in(('P',3,'<f4'),('N',3,'<f4'),('A',4,'<f4'),('U',2,'<f4'),('C',4,'<f4'),('I',4,'<i4'),('W',4,'<f4')):q[k]=np.frombuffer(b,t,nv*w,at).reshape(nv,w).copy();at+=nv*w*4
        q['T']=np.frombuffer(b,'<i4',ni,at).reshape(-1,3).astype(int).copy();at+=ni*4;S[g]=q
    def join(L):
        n=0;T=[]
        for q in L:T.append(q['T']+n);n+=len(q['P'])
        o={k:np.concatenate([q[k] for q in L]) for k in'PNAUCIW'};o['T']=np.concatenate(T);return o
    for i,g in enumerate(('white','iris','mouth')):S[g]['C'][:,2]=i/2.
    for i,g in enumerate(('line','lash','brow')):S[g]['C'][:,2]=i/2.;S[g]['U'][:,1]=(np.clip(S[g]['U'][:,1],0,1)+i)/3.
    G={'head':weld(S['skin']),'hair':weld(S['hair'])};G,e,c=finish(G,(8200,4200,1900,800))
    E={'small':weld(join([S[g] for g in('white','iris','mouth')])),'stuff':weld(join([S[g] for g in('line','lash','brow')]))};E2,e2,c2=finish(E,(1300,620,260))
    if who not in BIND:
        h,_=raw(FIGS+'p_%s.bin'%('kael' if man else 'aria'));BIND[who]={'bones':h['bones'],'bind':h['bind']}
    out('h_'+who,G,BIND[who],uv=('head','hair'),tan=('hair',));out('e_'+who,E2,BIND[who],uv=('small','stuff'));print(who,c,{g:len(q['T']) for g,q in G.items()},c2,[round(x*1000,1) for x in e],flush=True)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    for s in 'mf':
        for k in('tank','swift','mage','great'):rig(FIGS+'o_%s_coat_%s.bin'%(s,k),'o_%s_%s'%(s,k),(10500,5200,2400,1000))
    for w in('sword','shield','dagger','staff','great'):
        for t in'crln':held(FIGS+'w_%s_%s.bin'%(w,t),'w_%s_%s'%(w,t),(2600,1200,500,200))
    for w in('ava','a2','lyra','a3','a4'):head(w,False)
    for w in('kael','b2','rio','dorn','b4'):head(w,True)
    for a,b in(('hammer','sword_g'),('khopesh','dagger_g'),('scythe','staff_g'),('trident','great_g'),('shield_z','shield_g')):held(FIGS+'w_%s.bin'%a,'w_'+b,(2600,1200,500,200)) # the highest grade
    json.dump(NEW,open(OUT+'pal.json','w'));print('rows',len(NEW))
