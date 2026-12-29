#include <math.h>
// Fensterfunktion-Sinc, Tiefpass bei fc (Anteil der alten Rate)
void rs(const short*x,int n,double r,double*y,int m){double fc=0.46*(r<1?r:1);int T=24/(r<1?r:1);
for(int j=0;j<m;j++){double c=j/r;int a=(int)floor(c)-T,b=(int)floor(c)+T+1;double s=0,w=0;for(int i=a;i<=b;i++){double d=i-c;if(fabs(d)>=T)continue;double h=(fabs(d)<1e-9?2*fc:sin(2*M_PI*fc*d)/(M_PI*d))*(0.5+0.5*cos(M_PI*d/T));w+=h;if(i>=0&&i<n)s+=h*x[i];}y[j]=s/w;}}
