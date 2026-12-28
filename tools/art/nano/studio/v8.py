"""four more in the white-gold / black-gold family. usage: v8.py <Q> rose,crimson,jade,storm"""
import sys
import shard as H
from shard import *
import v2
from v5 import pose5
WHITE=('#f4f1fb','#8a80c8');BLACK=('#6c689a','#1e1c36')
MIX=dict(
 rose=dict(base='angel',white=WHITE,metal=.1,gem=('#ff4f9a','#5a0a30'),gold=('#ffc46a','#8a4a14'),glow='#ff6ab8',wing=[('#5a0630','#ff3f8e','#ffd0e0'),('#4a0a5a','#e44ad0','#ffc8f8'),('#22106e','#8a5cff','#d8c8ff')],sky=('#06030f','#2a0c3c','#050207')),
 crimson=dict(base='void',white=BLACK,metal=.55,gem=('#ff1830','#4a0410'),gold=('#ffb838','#7a3a06'),glow='#ff2438',wing=[('#3a0208','#e8102a','#ff9a70'),('#5a1002','#ff5a10','#ffd080'),('#4a2a00','#ffb000','#fff0a0')],sky=('#08020a','#30081a','#060205')),
 jade=dict(base='hunter',white=WHITE,metal=.1,gem=('#00c884','#04402c'),gold=('#ffc04a','#8a4a0a'),glow='#10e8a0',wing=[('#023a2a','#00c080','#b0ffd8'),('#04385a','#00a8d8','#b0f4ff'),('#2a5a02','#86e020','#eaffa0')],sky=('#020a0c','#06302e','#020506')),
 storm=dict(base='azure',white=BLACK,metal=.55,gem=('#8a3cff','#26085c'),gold=('#e8ecf8','#5a6088'),glow='#3aa8ff',wing=[('#160a60','#4a30ff','#c0b0ff'),('#04286a','#0a9aff','#a0f0ff'),('#3a0a70','#b040ff','#f0c0ff')],sky=('#02030c','#0a1450','#020207')),
)
base_stuff=H.stuff2
def run(key,Q):
    m=MIX[key];name=m['base'];st_=H.STYLE[name]
    st_.update(A=m['white'][0],Ash=m['white'][1],glow=m['glow'],sky=m['sky'],C=m['gold'][0],Csh=m['gold'][1],gold=True,edge=None,rim=(tuple(srgb(m['glow'])),(.6,.45,1)))
    def stuff(st):
        base_stuff(st)
        MT['A']=lacquer('A',*m['white'],.28,m['metal'],.8,.03);MT['A2']=lacquer('A2',*m['gold'],.22,1.,.5,.05);MT['C']=lacquer('C',*m['gold'],.16,1.,.5,.08);MT['B']=lacquer('B',*m['gem'],.16,.5,1.,.3)
    H.stuff2=stuff
    begin(Q);st,F=make(name,pose5,sword_=False)
    if key!='storm' and 'sword' in GR:GR['sword']=[]
    with part('sword'):
        c,a,f,p=grip(F,'R');d=unit(V3(-.55,-.38,-.74))
        if key=='storm':
            # twin blades for this one: one in each hand
            crystal_sword(c,d,V3(.35,-1,.1),.90,True);c2,a2,f2,p2=grip(F,'L');crystal_sword(c2,unit(V3(.55,-.38,-.74)),V3(-.35,-1,.1),.90,True)
        else:st['weapon'](c,d,V3(.35,-1,.1),1.04)
    cols=[crystal_('X%s%d'%(key,i),*w_,power=.80) for i,w_ in enumerate(m['wing'])];nz=F.neck[2]
    for n,l in GR.items():
        for o in l:
            try:
                if o.type!='MESH' or not o.data.materials:continue
                for i,mm in enumerate(o.data.materials):
                    if mm==MT['X'] and n.startswith('wing'):
                        z=np.mean([(o.matrix_world@v.co).z for v in o.data.vertices])-nz;o.data.materials[i]=cols[0 if z<-.32 else 1 if z<.04 else 2]
                    elif mm==MT['X']:o.data.materials[i]=cols[1]
                    elif mm in(MT['G'],MT['W']) and n.startswith(('chest2','sho','crest2')) and len(o.data.vertices)<2500:o.data.materials[i]=MT['C']
            except ReferenceError:pass
    place2(st);camera((0,0,1.07),(-.80,-5.6,.25),31.0);out('v8'+key,'full',1000,1300,Q)
    H.stuff2=base_stuff
if __name__=='__main__':
    for k in sys.argv[2].split(','):run(k,float(sys.argv[1]))
