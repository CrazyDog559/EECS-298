#ifndef AXPY_UNROLL_H
#define AXPY_UNROLL_H
constexpr int AXPY_UNROLL_N = 32;
void axpy_unroll(const float *x, float *y);
#endif
