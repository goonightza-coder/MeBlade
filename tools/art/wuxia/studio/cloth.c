// small steps XPBD: distance, bending, capsules, ground, touching cloth, wind
#include <math.h>
#include <stdlib.h>
#include <string.h>
typedef float f;
static f nz(f x,f y,f z){return sinf(x*1.7f+1.3f*sinf(y*1.1f+z))*.6f+sinf(y*2.3f+z*1.9f+1.7f*sinf(x*1.3f))*.4f;}
void run(int n,f*X,f*V,const f*w,const f*off,const int*layer,int m,const int*E,const f*L,const f*K,int nt,const int*T,int nc,const f*C,int frames,int sub,f dt,f gz,const f*wind,f gust,f drag,f damp,f thick,f ground,f fric){
 f*P=malloc(12L*n),*N=malloc(12L*n);f h=dt/sub;int H=1;while(H<n*2)H*=2;int*hd=malloc(4L*H),*nx=malloc(4L*n);f cs=thick;f*R0=malloc(12L*n);memcpy(R0,X,12L*n);f*A=calloc(n,4);
 for(int t=0;t<nt;t++){const int*q=T+3*t;f a[3],b[3];for(int k=0;k<3;k++){a[k]=X[3*q[1]+k]-X[3*q[0]+k];b[k]=X[3*q[2]+k]-X[3*q[0]+k];}f c0=a[1]*b[2]-a[2]*b[1],c1=a[2]*b[0]-a[0]*b[2],c2=a[0]*b[1]-a[1]*b[0];f s=.5f*sqrtf(c0*c0+c1*c1+c2*c2)/3;for(int k=0;k<3;k++)A[q[k]]+=s;}
 for(int fr=0;fr<frames;fr++){f tm=fr*dt;
  memset(N,0,12L*n);for(int t=0;t<nt;t++){const int*q=T+3*t;f a[3],b[3];for(int k=0;k<3;k++){a[k]=X[3*q[1]+k]-X[3*q[0]+k];b[k]=X[3*q[2]+k]-X[3*q[0]+k];}f c[3]={a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]};for(int k=0;k<3;k++)for(int j=0;j<3;j++)N[3*q[k]+j]+=c[j];}
  for(int i=0;i<n;i++){f*p=N+3*i;f l=1.f/(sqrtf(p[0]*p[0]+p[1]*p[1]+p[2]*p[2])+1e-12f);p[0]*=l;p[1]*=l;p[2]*=l;}
  for(int s=0;s<sub;s++){
   for(int i=0;i<n;i++){f*x=X+3*i,*v=V+3*i,*p=P+3*i;if(w[i]==0){memcpy(p,x,12);continue;}
    f g=1+gust*nz(x[0]*2.2f-tm*2.6f,x[1]*2.2f+tm*1.1f,x[2]*2.f+tm*.9f),g2=gust*nz(x[2]*2.5f+tm*1.7f,x[0]*2.f-tm*2.f,x[1]*2.f);f u[3]={wind[0]*g-v[0]+.35f*g2*fabsf(wind[1]),wind[1]*g-v[1]+.35f*g2*fabsf(wind[0]),wind[2]*g-v[2]};f*nn=N+3*i;f d=u[0]*nn[0]+u[1]*nn[1]+u[2]*nn[2];
    for(int k=0;k<3;k++){f a=(drag*d*nn[k]+.06f*drag*u[k]);v[k]+=h*a;}v[2]+=h*gz;for(int k=0;k<3;k++){v[k]*=1-damp*h;p[k]=x[k]+h*v[k];}}
   for(int e=0;e<m;e++){int a=E[2*e],b=E[2*e+1];f ws=w[a]+w[b];if(ws==0)continue;f d[3];for(int k=0;k<3;k++)d[k]=P[3*a+k]-P[3*b+k];f l=sqrtf(d[0]*d[0]+d[1]*d[1]+d[2]*d[2])+1e-9f;f al=K[e]/(h*h);f c=(l-L[e])/(ws+al)/l;for(int k=0;k<3;k++){P[3*a+k]-=w[a]*c*d[k];P[3*b+k]+=w[b]*c*d[k];}}
   if(thick>0&&(s%2==0)){memset(hd,-1,4L*H);
    #define HS(a,b,c) (((unsigned)((a)*73856093)^(unsigned)((b)*19349663)^(unsigned)((c)*83492791))&(H-1))
    for(int i=0;i<n;i++){int a=floorf(P[3*i]/cs),b=floorf(P[3*i+1]/cs),c=floorf(P[3*i+2]/cs);unsigned q=HS(a,b,c);nx[i]=hd[q];hd[q]=i;}
    for(int i=0;i<n;i++){int a=floorf(P[3*i]/cs),b=floorf(P[3*i+1]/cs),c=floorf(P[3*i+2]/cs);for(int x=-1;x<2;x++)for(int y=-1;y<2;y++)for(int z=-1;z<2;z++)for(int j=hd[HS(a+x,b+y,c+z)];j>=0;j=nx[j])if(j>i&&w[i]+w[j]>0){f d[3],r=0;for(int k=0;k<3;k++){d[k]=P[3*i+k]-P[3*j+k];r+=d[k]*d[k];}if(r>=thick*thick||r<1e-12f)continue;
       f th=thick;if(layer[i]==layer[j]){f q=0;for(int k=0;k<3;k++){f z_=R0[3*i+k]-R0[3*j+k];q+=z_*z_;}q=sqrtf(q);if(q<th*1.5f)continue;}
       f l=sqrtf(r);f c_=.5f*(l-th)/l/(w[i]+w[j]);for(int k=0;k<3;k++){P[3*i+k]-=w[i]*c_*d[k];P[3*j+k]+=w[j]*c_*d[k];}}}}
   for(int i=0;i<n;i++){if(w[i]==0)continue;f*p=P+3*i;for(int c=0;c<nc;c++){const f*q=C+8*c;f ab[3],ap[3],t=0,ll=0;for(int k=0;k<3;k++){ab[k]=q[3+k]-q[k];ap[k]=p[k]-q[k];t+=ab[k]*ap[k];ll+=ab[k]*ab[k];}t=ll>0?t/ll:0;t=t<0?0:t>1?1:t;f d[3],r=0;for(int k=0;k<3;k++){d[k]=ap[k]-t*ab[k];r+=d[k]*d[k];}r=sqrtf(r)+1e-9f;f rr=q[6]+(q[7]-q[6])*t+off[i];if(r<rr){f a=(rr-r)/r;for(int k=0;k<3;k++)p[k]+=a*d[k];for(int k=0;k<3;k++)p[k]-=(p[k]-X[3*i+k])*fric;f z_=0;for(int k=0;k<3;k++){d[k]=p[k]-q[k]-t*ab[k];z_+=d[k]*d[k];}z_=sqrtf(z_)+1e-9f;if(z_<rr){a=(rr-z_)/z_;for(int k=0;k<3;k++)p[k]+=a*d[k];}}}
     if(p[2]<ground+off[i]*.3f){p[2]=ground+off[i]*.3f;p[0]-=(p[0]-X[3*i])*.3f;p[1]-=(p[1]-X[3*i+1])*.3f;}}
   for(int i=0;i<n;i++){if(w[i]==0)continue;f s2=0;for(int k=0;k<3;k++){V[3*i+k]=(P[3*i+k]-X[3*i+k])/h;s2+=V[3*i+k]*V[3*i+k];}s2=sqrtf(s2);if(s2>8){for(int k=0;k<3;k++)V[3*i+k]*=8/s2;}memcpy(X+3*i,P+3*i,12);}
  }}
 free(P);free(N);free(hd);free(nx);free(R0);free(A);}
