#include <cmath>
#include <cstdint>
#include <cstdio>

#include "matmul.h"

static const int N = MATMUL_N;
static const int SIZE = MATMUL_N * MATMUL_N;

// Fixed LCG so that results are identical on every host.
static float next_value(uint32_t &state) {
    state = state * 1664525u + 1013904223u;
    return static_cast<float>((state >> 16) & 0xffff) / 32768.0f - 1.0f;
}

static int compare(const char *name, const float *actual, const float *expected) {
    int errors = 0;
    for (int i = 0; i < SIZE; i++) {
        if (std::fabs(actual[i] - expected[i]) > 1e-4f) {
            std::printf("%s: c[%d] = %f, expected %f\n", name, i, actual[i], expected[i]);
            errors++;
        }
    }
    return errors;
}

int main() {
    static float a[SIZE], b[SIZE], c[SIZE], expected[SIZE], identity[SIZE];
    uint32_t state = 1;
    for (int i = 0; i < SIZE; i++) {
        a[i] = next_value(state);
        b[i] = next_value(state);
    }
    for (int i = 0; i < N; i++)
        identity[i * N + i] = 1.0f;

    int errors = 0;

    // A * I = A
    matmul(a, identity, c);
    errors += compare("A*I", c, a);

    // I * B = B
    matmul(identity, b, c);
    errors += compare("I*B", c, b);

    // Hand-checkable asymmetric case: only a[0][1] and b[1][2] are set, so only c[0][2] is nonzero.
    static float sparse_a[SIZE], sparse_b[SIZE], sparse_expected[SIZE];
    sparse_a[0 * N + 1] = 3.0f;
    sparse_b[1 * N + 2] = 5.0f;
    sparse_expected[0 * N + 2] = 15.0f;
    matmul(sparse_a, sparse_b, c);
    errors += compare("sparse", c, sparse_expected);

    // Random matrices against the textbook i-j-k definition.
    for (int i = 0; i < N; i++) {
        for (int j = 0; j < N; j++) {
            float sum = 0.0f;
            for (int k = 0; k < N; k++)
                sum += a[i * N + k] * b[k * N + j];
            expected[i * N + j] = sum;
        }
    }
    matmul(a, b, c);
    errors += compare("random", c, expected);

    std::printf("matmul: %s (%d errors)\n", errors ? "FAIL" : "PASS", errors);
    return errors ? 1 : 0;
}
