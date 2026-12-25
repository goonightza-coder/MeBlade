import json,struct,sys
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n])
print([ (m['name'],m.get('alphaMode'),m.get('pbrMetallicRoughness',{}).get('baseColorTexture')) for m in j['materials']][:30])
for m in j['meshes']:
    print(m['name']); 
    for p in m['primitives'][:12]: print('  ',j['materials'][p['material']]['name'],j['accessors'][p['indices']]['count']//3,j['accessors'][p['attributes']['POSITION']]['count'],len(p.get('targets',[])))
    print('  tot',sum(j['accessors'][p['indices']]['count']//3 for p in m['primitives']))
print([(i,x['name'],x.get('mimeType')) for i,x in enumerate(j['images'])])
h=[ (x['bone'],j['nodes'][x['node']]['name']) for x in j['extensions']['VRM']['humanoid']['humanBones']]; print(h)
