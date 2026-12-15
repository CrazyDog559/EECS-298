#include <cstdint>
#include "matmul.h"
extern "C" void conv_k(uint32_t,float*,float*,float*) __asm__("___cuda_kernel");
void matmul(const float *a, const float *b, float *c){ for(uint32_t i=0;i<256;i++) conv_k(i,(float*)a,(float*)b,c); }
