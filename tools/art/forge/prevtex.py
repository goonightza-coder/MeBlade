import cv2,numpy as np
a=[]
for n in['steel','leather','cloth','mail','vine','skin','hair','fur']:
    i=cv2.imread('/home/claude/realm/tex/%s.png'%n,-1)
    x=i[:512,:512]
    x=(x[...,:3].astype(float)*(x[...,3:]/255. if n in('hair','fur') else 1)).astype(np.uint8);a.append(x)
cv2.imwrite('/tmp/tx.png',np.vstack([np.hstack(a[:4]),np.hstack(a[4:])]))
