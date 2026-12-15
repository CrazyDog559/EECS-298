#define __global__ __attribute__((global))
typedef unsigned int uint32_t;
// Modified from LLVM axpy CUDA example to fit constraints


// moved from main() to use for cuda_kernel_args
static const int kDataLen = 4;

__global__ void axpy(float* x, float* y) {
  // moved from main() 
  // kernel may only have cudaMalloc'ed arguments
  const float a = 2.0f;

  // threadIdx.x calls will be replaced during compilation
  // only the x dimension is currently supported
  y[threadIdx.x] = a * x[threadIdx.x];
}

