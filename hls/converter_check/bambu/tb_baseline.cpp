#include <cstdio>
#include <cstdint>
#include "axpy.h"
static float cmp_input(uint32_t i) { uint32_t s = 12345u + i * 2654435761u; s = s * 1664525u + 1013904223u;
    return (float)((s >> 16) & 0xffff) / 32768.0f - 1.0f; }
int main() {
    static float x[32], y[32]; for (int i = 0; i < 32; i++) x[i] = cmp_input(i);
    axpy(2.0f, x, y, 32);
    int err = 0; for (int i = 0; i < 32; i++) if (y[i] != 2.0f * x[i]) err++;
    std::printf("baseline n=32 errors=%d\n", err); return err;
}
