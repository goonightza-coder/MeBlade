import cv2,numpy as np
def grade(src,dst,bloom=.55,thr=.62,tint=None,vig=.28,sat=1.08,curve=0.):
    a=cv2.imread(src).astype(np.float32)/255;a=a*(1-curve)+curve*np.clip(a*a*(3-2*a)*1.12-.01,0,1) if curve else a;h,w=a.shape[:2];l=np.clip((a-thr)/(1-thr),0,1)*a;o=a.copy()
    for k,g in((8,.5),(24,.35),(70,.25)):o+=cv2.GaussianBlur(l,(0,0),k*w/800)*bloom*g*2
    y,x=np.mgrid[0:h,0:w];r=np.hypot((x/w-.5)*1.1,(y/h-.5));o*=(1-vig*np.clip(r/.7,0,1)**2)[...,None];g=o.mean(2,keepdims=True);o=g+(o-g)*sat;cv2.imwrite(dst,(np.clip(o,0,1)*255).astype(np.uint8))
