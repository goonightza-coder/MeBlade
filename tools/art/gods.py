"""The shapes of the gods: suits of armour, crowns, wings and what flies around them, and the weapons that go with them.
python3 gods.py -> <tmp>/meblade_art/gods/*.bin, then: godot --headless --script res://tools/art/bake.gd -- that folder gods
Every figure brings its own short table of colours."""
import slim,os,sys,numpy as np
from slim import *
slim.slack=True
slim.OUT=OUT=os.path.join(tempfile.gettempdir(),'meblade_art','gods','')
def own(G):
    q=G['stuff'];r=np.round(q['C'][:,3]*255).astype(int);u=np.unique(r);q['C'][:,3]=np.searchsorted(u,r)/255.;return [slim.NEW[i] for i in u]
def rig(f,name,lods,sc=1.):
    slim.NEW.clear();h,G=raw(f);G,e,c=finish(one(G),lods);p=own(G);out(name,G,{k:h[k] for k in KEEP}|{'scale':sc,'two':False,'pal':p});print(name,c,len(p),[round(x*1000,1) for x in e],flush=True)
def held(f,name,lods):
    slim.NEW.clear();h,G=raw(f);G,e,c=finish(one(G),lods);p=own(G);P=G['stuff']['P'];out(name,G,{'lo':P.min(0).tolist(),'hi':P.max(0).tolist(),'pal':p});print(name,c,len(p),flush=True)
os.makedirs(OUT,exist_ok=True)
for a in('zeus','odin','anubis','sea','necro','storm'):
    for s in'mf':rig(FIGS+'o_%s_%s.bin'%(s,a),'o_%s_%s'%(s,a),(11000,5400,2500,1100))
for n in sorted(os.listdir(FIGS)):
    if n.startswith('x_'):rig(FIGS+n,n[:-4],{'c':(2200,1100,500,220),'b':(3000,1500,700,300)}.get(n[2],(1800,900,400,200)))
for n in('spear_z','gungnir'):held(FIGS+'w_%s.bin'%n,'w_'+n,(2600,1200,500,200))
for n in('ravenfly','souling'):held(FIGS+'w_%s.bin'%n,'w_'+n,(500,220,110))
