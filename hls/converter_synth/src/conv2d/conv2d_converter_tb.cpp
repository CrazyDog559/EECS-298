// Runs the converter's conv2d and the baseline conv2d on the baseline testbench's random inputs
// (same generator and seed as test_random) and counts bit-exact outputs. Nonzero on any mismatch.
#include <cstdint>
#include <cstdio>
#include <cstring>
#include "conv2d.h"
void conv2d_converter(const float *input, const float *weights, const float *bias, float *output);
static float next_value(uint32_t &s) { s = s * 1664525u + 1013904223u; return (float)((s >> 16) & 0xffff) / 32768.0f - 1.0f; }
int main() {
    static float in[CONV_INPUT_SIZE], w[CONV_WEIGHT_SIZE], b[CONV_OUT_CH], ref[CONV_OUTPUT_SIZE], out[CONV_OUTPUT_SIZE];
    uint32_t s = 11;
    for (float &v : in) v = next_value(s);
    for (float &v : w) v = next_value(s);
    for (float &v : b) v = next_value(s);
    conv2d(in, w, b, ref);
    conv2d_converter(in, w, b, out);
    int exact = 0;
    for (int i = 0; i < CONV_OUTPUT_SIZE; i++) exact += std::memcmp(&ref[i], &out[i], sizeof(float)) == 0;
    std::printf("conv2d_converter: bit_exact=%d/%d %s\n", exact, CONV_OUTPUT_SIZE, exact == CONV_OUTPUT_SIZE ? "PASS" : "FAIL");
    return exact == CONV_OUTPUT_SIZE ? 0 : 1;
}
