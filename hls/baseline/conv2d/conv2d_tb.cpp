#include <cmath>
#include <cstdint>
#include <cstdio>

#include "conv2d.h"

static float input[CONV_INPUT_SIZE];
static float weights[CONV_WEIGHT_SIZE];
static float bias[CONV_OUT_CH];
static float output[CONV_OUTPUT_SIZE];

static int input_index(int ic, int y, int x) { return (ic * CONV_H + y) * CONV_W + x; }

static int weight_index(int oc, int ic, int kh, int kw) {
    return ((oc * CONV_IN_CH + ic) * CONV_K + kh) * CONV_K + kw;
}

static int output_index(int oc, int y, int x) { return (oc * CONV_H + y) * CONV_W + x; }

static void clear_all() {
    for (float &v : input) v = 0.0f;
    for (float &v : weights) v = 0.0f;
    for (float &v : bias) v = 0.0f;
}

// Fixed LCG so that results are identical on every host.
static float next_value(uint32_t &state) {
    state = state * 1664525u + 1013904223u;
    return static_cast<float>((state >> 16) & 0xffff) / 32768.0f - 1.0f;
}

static int expect(const char *name, int oc, int y, int x, float expected) {
    const float actual = output[output_index(oc, y, x)];
    if (std::fabs(actual - expected) > 1e-3f) {
        std::printf("%s: out[%d][%d][%d] = %f, expected %f\n", name, oc, y, x, actual, expected);
        return 1;
    }
    return 0;
}

// A centre-tap kernel copies each input channel to an output channel.
static int test_identity() {
    clear_all();
    uint32_t state = 7;
    for (float &v : input) v = next_value(state);
    for (int oc = 0; oc < CONV_OUT_CH; oc++)
        weights[weight_index(oc, oc % CONV_IN_CH, 1, 1)] = 1.0f;

    conv2d(input, weights, bias, output);

    int errors = 0;
    for (int oc = 0; oc < CONV_OUT_CH; oc++)
        for (int y = 0; y < CONV_H; y++)
            for (int x = 0; x < CONV_W; x++)
                errors += expect("identity", oc, y, x,
                                 input[input_index(oc % CONV_IN_CH, y, x)]);
    return errors;
}

// An all-ones kernel on a constant image counts in-bounds pixels: 4 at corners, 6 on edges, 9 in
// the interior. This pins down the zero padding.
static int test_padding() {
    clear_all();
    for (int y = 0; y < CONV_H; y++)
        for (int x = 0; x < CONV_W; x++)
            input[input_index(1, y, x)] = 1.0f;
    for (int kh = 0; kh < CONV_K; kh++)
        for (int kw = 0; kw < CONV_K; kw++)
            weights[weight_index(2, 1, kh, kw)] = 1.0f;
    bias[2] = 0.5f;

    conv2d(input, weights, bias, output);

    int errors = 0;
    errors += expect("padding", 2, 0, 0, 4.5f);
    errors += expect("padding", 2, CONV_H - 1, CONV_W - 1, 4.5f);
    errors += expect("padding", 2, 0, 10, 6.5f);
    errors += expect("padding", 2, 10, CONV_W - 1, 6.5f);
    errors += expect("padding", 2, 10, 10, 9.5f);
    errors += expect("padding", 0, 10, 10, 0.0f);
    return errors;
}

// A single off-centre tap shifts the image, which pins down the tap direction: this is correlation
// (PyTorch's convention), not a flipped-kernel convolution.
static int test_direction() {
    clear_all();
    input[input_index(0, 5, 7)] = 2.0f;
    weights[weight_index(0, 0, 0, 2)] = 3.0f;  // tap at (dy, dx) = (-1, +1)

    conv2d(input, weights, bias, output);

    int errors = 0;
    errors += expect("direction", 0, 6, 6, 6.0f);
    errors += expect("direction", 0, 4, 8, 0.0f);
    return errors;
}

// Random input and weights against the per-pixel definition.
static int test_random() {
    uint32_t state = 11;
    for (float &v : input) v = next_value(state);
    for (float &v : weights) v = next_value(state);
    for (float &v : bias) v = next_value(state);

    conv2d(input, weights, bias, output);

    int errors = 0;
    for (int oc = 0; oc < CONV_OUT_CH; oc++) {
        for (int y = 0; y < CONV_H; y++) {
            for (int x = 0; x < CONV_W; x++) {
                float sum = bias[oc];
                for (int ic = 0; ic < CONV_IN_CH; ic++) {
                    for (int kh = 0; kh < CONV_K; kh++) {
                        for (int kw = 0; kw < CONV_K; kw++) {
                            const int yy = y + kh - 1;
                            const int xx = x + kw - 1;
                            if (yy < 0 || yy >= CONV_H || xx < 0 || xx >= CONV_W)
                                continue;
                            sum += weights[weight_index(oc, ic, kh, kw)] *
                                   input[input_index(ic, yy, xx)];
                        }
                    }
                }
                errors += expect("random", oc, y, x, sum);
            }
        }
    }
    return errors;
}

int main() {
    int errors = 0;
    errors += test_identity();
    errors += test_padding();
    errors += test_direction();
    errors += test_random();

    std::printf("conv2d: %s (%d errors)\n", errors ? "FAIL" : "PASS", errors);
    return errors ? 1 : 0;
}
