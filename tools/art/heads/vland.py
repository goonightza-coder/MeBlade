import json,struct,sys,numpy as np
CT={5120:np.int8,5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class V:
    def __init__(s,f):
        b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];s.j=json.loads(b[20:20+n]);s.b=b[20+n+8:]
        N=s.j['nodes'];s.par={c:i for i,x in enumerate(N) for c in x.get('children',[])};s.W={}
    def bv(s,i):
        v=s.j['bufferViews'][i];o=v.get('byteOffset',0);return s.b[o:o+v['byteLength']],v.get('byteStride')
    def acc(s,i):
        a=s.j['accessors'][i];c=NC[a['type']];d=np.dtype(CT[a['componentType']])
        if 'bufferView' not in a: r=np.zeros((a['count'],c),d)
        else:
            q,st=s.bv(a['bufferView']);st=st or c*d.itemsize;o=a.get('byteOffset',0)
            r=np.stack([np.frombuffer(q[o+k*d.itemsize:],np.uint8)[:0]]) if 0 else np.lib.stride_tricks.as_strided(np.frombuffer(q[o:],np.uint8),(a['count'],c*d.itemsize),(st,1)).copy().view(d).reshape(a['count'],c)
        if 'sparse' in a:
            z=a['sparse'];ix=np.frombuffer(s.bv(z['indices']['bufferView'])[0][z['indices'].get('byteOffset',0):],CT[z['indices']['componentType']],z['count']);va=np.frombuffer(s.bv(z['values']['bufferView'])[0][z['values'].get('byteOffset',0):],d,z['count']*c).reshape(-1,c);r=r.copy();r[ix]=va
        return r
    def at(s,i):
        o=np.zeros(3)
        while i is not None: o+=np.array(s.j['nodes'][i].get('translation',[0,0,0]));i=s.par.get(i)
        return o
    def node(s,n): return next(i for i,x in enumerate(s.j['nodes']) if x['name']==n)
if __name__=='__main__':
    for f in sys.argv[1:]:
        v=V(f);print(f.split('/')[-1],{n[8:]:v.at(v.node(n)).round(3).tolist() for n in ['J_Bip_C_Head','J_Bip_C_Neck','J_Bip_C_UpperChest','J_Adj_L_FaceEye']})
        print(any('rotation' in x and np.abs(np.array(x['rotation'][:3])).max()>1e-4 for x in v.j['nodes']))
        for m in v.j['meshes']:
            for p in m['primitives'][:10]:
                q=v.acc(p['attributes']['POSITION'])[np.unique(v.acc(p['indices']))];print('  ',v.j['materials'][p['material']]['name'][:34],q.min(0).round(3),q.max(0).round(3))
