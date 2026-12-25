import struct,json,numpy as np,sys,glob
for f in sys.argv[1:]:
    b=open(f,'rb').read();n=struct.unpack('<I',b[:4])[0];h=json.loads(b[4:4+n]);at=4+n
    for k,nv,ni in h['surf']:
        A=[]
        for c in(3,3,4,2,4):A.append(np.frombuffer(b,'<f4',nv*c,at).reshape(nv,c));at+=nv*c*4
        at+=nv*16;w=np.frombuffer(b,'<f4',nv*4,at).reshape(nv,4);at+=nv*16+ni*4
        P,N,T,U,C=A;ln=np.linalg.norm(N,axis=1);tl=np.linalg.norm(T[:,:3],axis=1);par=np.abs((N*T[:,:3]).sum(1))>.99
        bad=[int((~np.isfinite(x)).any(1).sum()) for x in(P,N,T,U,C,w)]
        if any(bad) or (ln<.5).any() or (tl<.5).any() or par.any():print(f.split('/')[-1],k,'nan',bad,'zeroN',int((ln<.5).sum()),'zeroT',int((tl<.5).sum()),'par',int(par.sum()),'uvmax',np.abs(U).max())
