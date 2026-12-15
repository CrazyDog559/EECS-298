// Runs the baseline axpy on the same inputs and compares with the converter output bit for bit.
#include <cstdint>
#include <cstdio>
#include <cstring>
#include "axpy.h"
float cmp_input(uint32_t i) {               // fixed LCG, same as the baseline testbenches
    uint32_t s = 12345u + i * 2654435761u;
    s = s * 1664525u + 1013904223u;
    return (float)((s >> 16) & 0xffff) / 32768.0f - 1.0f;
}
void cmp_report(const float* conv, uint32_t n) {
    static float x[AXPY_MAX_N], base[AXPY_MAX_N];
    for (uint32_t i = 0; i < n; i++) x[i] = cmp_input(i);
    axpy(2.0f, x, base, (int)n);
    unsigned exact = 0;
    for (uint32_t i = 0; i < n; i++) exact += std::memcmp(&conv[i], &base[i], sizeof(float)) == 0;
    std::printf("n=%u bit_exact=%u/%u first: x=%g converter=%g baseline=%g\n", n, exact, n, x[0], conv[0], base[0]);
}
