// Runs the converter's matmul and the baseline matmul on the baseline testbench's random inputs
// (same generator and seed) and counts bit-exact outputs. Returns nonzero on any mismatch.
#include <cstdint>
#include <cstdio>
#include <cstring>
#include "matmul.h"
void matmul_converter(const float *a, const float *b, float *c);
static float next_value(uint32_t &s) { s = s * 1664525u + 1013904223u; return (float)((s >> 16) & 0xffff) / 32768.0f - 1.0f; }
int main() {
    static float a[256], b[256], ref[256], out[256];
    uint32_t s = 1;
    for (int i = 0; i < 256; i++) { a[i] = next_value(s); b[i] = next_value(s); }
    matmul(a, b, ref);
    matmul_converter(a, b, out);
    int exact = 0;
    for (int i = 0; i < 256; i++) exact += std::memcmp(&ref[i], &out[i], sizeof(float)) == 0;
    std::printf("matmul_converter: bit_exact=%d/256 %s\n", exact, exact == 256 ? "PASS" : "FAIL");
    return exact == 256 ? 0 : 1;
}
