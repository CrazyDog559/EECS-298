#ifndef AXPY_H
#define AXPY_H

constexpr int AXPY_MAX_N = 1024;

// Hand-written HLS counterpart of the kernel in cuda/examples/toolchain-test/axpy.cu.
void axpy(float a, const float *x, float *y, int n);

#endif
