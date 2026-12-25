import json,struct,sys,glob
for f in sorted(glob.glob(sys.argv[1]+'/vroid/**/*.vrm',recursive=True)):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n])
    m=j['extensions'].get('VRM',{}).get('meta',{})
    print('##',f.split('/')[-1],'|',m.get('title'),'|',m.get('author'),'|',m.get('allowedUserName'),'| com',m.get('commercialUssageName'),'| viol',m.get('violentUssageName'),'|',m.get('licenseName'),'|',m.get('otherLicenseUrl'),'|',m.get('otherPermissionUrl'))
    print('  ',[(x['name'],len(x['primitives'])) for x in j['meshes']], 'joints',len(j['nodes']))
