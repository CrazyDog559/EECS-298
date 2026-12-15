#include <cstdio>
#include <cstdint>
#include <cstring>
#include "matmul.h"
#include "conv2d.h"
extern "C" void mm_kernel(uint32_t, float*, float*, float*);
extern "C" void cv_kernel(uint32_t, float*, float*, float*, float*);
static float nv(uint32_t &s){ s = s*1664525u+1013904223u; return (float)((s>>16)&0xffff)/32768.0f-1.0f; }
int main(){
  int bad=0;
  // matmul: same inputs as hls/baseline/matmul/matmul_tb.cpp
  static float a[256],b[256],g[256],h[256]; uint32_t s=1;
  for(int i=0;i<256;i++){a[i]=nv(s);b[i]=nv(s);}
  for(uint32_t t=0;t<256;t++) mm_kernel(t,a,b,g);           // converter IR, one call per CUDA thread
  matmul(a,b,h);                                              // hand-tuned baseline
  int e=0; for(int i=0;i<256;i++) e+= memcmp(&g[i],&h[i],4)!=0;
  printf("matmul: converter IR vs hand-tuned baseline: %d/256 outputs differ (bitwise)\n",e); bad+=e;
  // conv2d: same random test as hls/baseline/conv2d/conv2d_tb.cpp
  static float in[3072],w[216],bi[8],o1[8192],o2[8192]; s=11;
  for(auto&v:in)v=nv(s); for(auto&v:w)v=nv(s); for(auto&v:bi)v=nv(s);
  for(uint32_t t=0;t<1024;t++) cv_kernel(t,in,w,bi,o1);
  conv2d(in,w,bi,o2);
  e=0; for(int i=0;i<8192;i++) e+= memcmp(&o1[i],&o2[i],4)!=0;
  printf("conv2d: converter IR vs hand-tuned baseline: %d/8192 outputs differ (bitwise)\n",e); bad+=e;
  return bad!=0;
}
