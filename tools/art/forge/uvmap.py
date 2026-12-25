import numpy as np,cv2
from human import *
def raster(h,faces,size,attrs,box=(0,0,1,1)):
    """interpolates per-vertex attributes over the UV square; box = u0,v0,u1,v1 (v down)"""
    H=np.zeros((size,size,attrs.shape[1]),np.float32);M=np.zeros((size,size),np.uint8)
    u0,v0,u1,v1=box
    T=np.stack([(h.T[:,0]-u0)/(u1-u0),((1-h.T[:,1])-v0)/(v1-v0)],1)*size
    for q in faces:
        for t in((0,1,2),(0,2,3)):
            i=q[list(t)];a=T[i[:,1]];x0,y0=np.floor(a.min(0)).astype(int)-1;x1,y1=np.ceil(a.max(0)).astype(int)+2
            x0,y0=max(x0,0),max(y0,0);x1,y1=min(x1,size),min(y1,size)
            if x1<=x0 or y1<=y0:continue
            X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5)
            d=(a[1]-a[0])[0]*(a[2]-a[0])[1]-(a[2]-a[0])[0]*(a[1]-a[0])[1]
            if abs(d)<1e-9:continue
            b1=((X-a[0,0])*(a[2]-a[0])[1]-(a[2]-a[0])[0]*(Y-a[0,1]))/d;b2=((a[1]-a[0])[0]*(Y-a[0,1])-(X-a[0,0])*(a[1]-a[0])[1])/d;b0=1-b1-b2
            e=-1.2/max(np.sqrt(abs(d)),1);k=(b0>=e)&(b1>=e)&(b2>=e)
            if k.any():
                A=attrs[i[:,0]];H[y0:y1,x0:x1][k]=(b0[...,None]*A[0]+b1[...,None]*A[1]+b2[...,None]*A[2])[k];M[y0:y1,x0:x1][k]=1
    return H,M
if __name__=='__main__':
    h=make(macro(muscle=.5));f=h.F['body'];hd=h.W[f[:,:,0],2].mean(1)>.02
    H,M=raster(h,f[hd],1024,h.V)
    face=cv2.imread(D+'textures/mpfb_face.jpg',0);lips=cv2.imread(D+'textures/mpfb_lips.jpg',0);ear=cv2.imread(D+'textures/mpfb_ears.jpg',0);lid=cv2.imread(D+'textures/mpfb_eyelids.jpg',0)
    im=np.clip(np.stack([(H[...,0]+.12)*900,(H[...,1]-1.4)*600,(-H[...,2]+.15)*700],2),0,255)*M[...,None]
    im[cv2.resize(lips,(1024,1024))>90]=(0,0,255);im[cv2.resize(ear,(1024,1024))>90]=(0,255,255);im[cv2.resize(lid,(1024,1024))>90]=(0,255,0)
    im=im*.8+cv2.resize(face,(1024,1024))[...,None]*.2
    cv2.imwrite('/tmp/uv.png',im)
