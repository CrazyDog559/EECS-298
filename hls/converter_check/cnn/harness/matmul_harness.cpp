#include <cstdint>
#include <cstdio>
#include <cstring>
#include <kernel_bounds.h>
#include "matmul.h"
struct __cuda_kernel_args_info { uint8_t num_in; uint8_t num_out; uint32_t in_sizes[MAX_KERNEL_IN_ARGS]; uint32_t out_sizes[MAX_KERNEL_OUT_ARGS]; unsigned out_start_offset(); };
extern __cuda_kernel_args_info cuda_kernel_args_info;
void __set_cuda_kernel_args_info(){ auto&c=cuda_kernel_args_info; c.num_in=2;c.num_out=1;c.in_sizes[0]=c.in_sizes[1]=c.out_sizes[0]=256*4; }
static float nv(uint32_t &s){ s=s*1664525u+1013904223u; return (float)((s>>16)&0xffff)/32768.0f-1.0f; }
static float a[256],b[256];
void cmp_fill(uint8_t (*in)[MAX_KERNEL_ARG_SIZE]){ uint32_t s=1; for(int i=0;i<256;i++){a[i]=nv(s);b[i]=nv(s);} memcpy(in[0],a,1024); memcpy(in[1],b,1024); }
void cmp_report(uint8_t (*out)[MAX_KERNEL_ARG_SIZE]){ float c[256],o[256]; matmul(a,b,c); memcpy(o,out[0],1024);
  int e=0; for(int i=0;i<256;i++) e+=memcmp(&c[i],&o[i],4)==0; printf("matmul bit_exact=%d/256 c[0]: converter=%g baseline=%g\n",e,o[0],c[0]); }
extern "C" void conv_k(uint32_t,float*,float*,float*) __asm__(KERNEL_SYM);
void __cuda_kernel(uint32_t i,float*x,float*y,float*z){ conv_k(i,x,y,z); }
