import numpy as np
def fft_noise(S,beta,lo=1,hi=1e9,ax=1.,seed=0):
    r=np.random.default_rng(seed);f=np.fft.fftfreq(S)*S;X,Y=np.meshgrid(f,f);k=np.sqrt((X*ax)**2+(Y/ax)**2);k[0,0]=1
    a=k**(-beta/2)*((k>=lo)&(k<=hi));a[0,0]=0;n=np.fft.ifft2(np.fft.fft2(r.normal(size=(S,S)))*a).real;return n/n.std()
