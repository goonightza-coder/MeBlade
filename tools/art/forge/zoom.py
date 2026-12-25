import cv2,numpy as np
k=3360/1210;R=[]
for n in('tank','swift','mage','great'):
    a=cv2.imread('/tmp/s_%s.png'%n);R.append(np.hstack([cv2.resize(a[int(y*k):int((y+w)*k),int(x*k):int((x+w)*k)],(620,620)) for x,y,w in((100,130,250),(480,130,250),(850,60,270))]))
cv2.imwrite('/tmp/kk.jpg',np.vstack(R))
