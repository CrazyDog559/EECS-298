#ifndef MATMUL_H
#define MATMUL_H

constexpr int MATMUL_N = 16;

// c = a * b for MATMUL_N x MATMUL_N matrices stored in row-major order.
void matmul(const float *a, const float *b, float *c);

#endif
