#include <cstdint>
#include "conv2d.h"
extern "C" void conv_k(uint32_t,float*,float*,float*,float*) __asm__("___cuda_kernel");
void conv2d(const float *in, const float *w, const float *b, float *o){ for(uint32_t i=0;i<1024;i++) conv_k(i,(float*)in,(float*)w,(float*)b,o); }
