#include <cstdio>
#include "axpy_unroll.h"
int main() {
    float x[AXPY_UNROLL_N], y[AXPY_UNROLL_N];
    for (int i = 0; i < AXPY_UNROLL_N; i++) { x[i] = i - 7.5f; y[i] = -1.0f; }
    axpy_unroll(x, y);
    int errors = 0;
    for (int i = 0; i < AXPY_UNROLL_N; i++)
        if (y[i] != 2.0f * x[i]) { std::printf("y[%d] = %f\n", i, y[i]); errors++; }
    std::printf("axpy_unroll: %s (%d errors)\n", errors ? "FAIL" : "PASS", errors);
    return errors ? 1 : 0;
}
