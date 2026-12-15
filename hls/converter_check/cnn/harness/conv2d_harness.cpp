#include <cstdint>
#include <cstdio>
#include <cstring>
#include <kernel_bounds.h>
#include "conv2d.h"
struct __cuda_kernel_args_info { uint8_t num_in; uint8_t num_out; uint32_t in_sizes[MAX_KERNEL_IN_ARGS]; uint32_t out_sizes[MAX_KERNEL_OUT_ARGS]; unsigned out_start_offset(); };
extern __cuda_kernel_args_info cuda_kernel_args_info;
void __set_cuda_kernel_args_info(){ auto&c=cuda_kernel_args_info; c.num_in=3;c.num_out=1;c.in_sizes[0]=CONV_INPUT_SIZE*4;c.in_sizes[1]=CONV_WEIGHT_SIZE*4;c.in_sizes[2]=CONV_OUT_CH*4;c.out_sizes[0]=CONV_OUTPUT_SIZE*4; }
static float nv(uint32_t &s){ s=s*1664525u+1013904223u; return (float)((s>>16)&0xffff)/32768.0f-1.0f; }
static float in_[CONV_INPUT_SIZE],w[CONV_WEIGHT_SIZE],bi[CONV_OUT_CH];
void cmp_fill(uint8_t (*in)[MAX_KERNEL_ARG_SIZE]){ uint32_t s=11; for(auto&v:in_)v=nv(s); for(auto&v:w)v=nv(s); for(auto&v:bi)v=nv(s);
  memcpy(in[0],in_,sizeof in_); memcpy(in[1],w,sizeof w); memcpy(in[2],bi,sizeof bi); }
void cmp_report(uint8_t (*out)[MAX_KERNEL_ARG_SIZE]){ static float c[CONV_OUTPUT_SIZE],o[CONV_OUTPUT_SIZE]; conv2d(in_,w,bi,c); memcpy(o,out[0],sizeof o);
  int e=0; for(int i=0;i<CONV_OUTPUT_SIZE;i++) e+=memcmp(&c[i],&o[i],4)==0; printf("conv2d bit_exact=%d/%d out[0]: converter=%g baseline=%g\n",e,CONV_OUTPUT_SIZE,o[0],c[0]); }
extern "C" void conv_k(uint32_t,float*,float*,float*,float*) __asm__(KERNEL_SYM);
void __cuda_kernel(uint32_t i,float*x,float*y,float*z,float*o){ conv_k(i,x,y,z,o); }
