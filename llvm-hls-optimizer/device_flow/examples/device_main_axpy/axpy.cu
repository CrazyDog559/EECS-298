// Modified from LLVM axpy CUDA example to fit constraints

#include <iostream>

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

int main(int argc, char* argv[]) {
  float host_x[kDataLen] = {1.0f, 2.0f, 3.0f, 4.0f};
  float host_y[kDataLen];

  // Copy input data to device.
  float* device_x;
  float* device_y;
  cudaMalloc(&device_x, kDataLen * sizeof(float));
  cudaMalloc(&device_y, kDataLen * sizeof(float));
  cudaMemcpy(device_x, host_x, kDataLen * sizeof(float),
             cudaMemcpyHostToDevice);

  // Launch the kernel.
  // 1 thread block, kDataLen threads each
  axpy<<<1, kDataLen>>>(device_x, device_y);

  // Copy output data to host.
  cudaDeviceSynchronize();
  cudaMemcpy(host_y, device_y, kDataLen * sizeof(float),
             cudaMemcpyDeviceToHost);

  // Print the results.
  for (int i = 0; i < kDataLen; ++i) {
    std::cout << "y[" << i << "] = " << host_y[i] << "\n";
  }

  cudaDeviceReset();
  return 0;
}
