#include <cmath>
#include <cstdio>

#include "axpy.h"

static int check(float a, const float *x, const float *expected, int n) {
    float y[AXPY_MAX_N + 1];
    const float guard = -12345.0f;
    for (int i = 0; i <= n; i++)
        y[i] = guard;

    axpy(a, x, y, n);

    int errors = 0;
    for (int i = 0; i < n; i++) {
        if (std::fabs(y[i] - expected[i]) > 1e-6f) {
            std::printf("y[%d] = %f, expected %f\n", i, y[i], expected[i]);
            errors++;
        }
    }
    if (y[n] != guard) {
        std::printf("wrote past y[%d]\n", n - 1);
        errors++;
    }
    return errors;
}

int main() {
    int errors = 0;

    // Same input and expected output as axpy.cu.
    const float x[4] = {1.0f, 2.0f, 3.0f, 4.0f};
    const float expected[4] = {2.0f, 4.0f, 6.0f, 8.0f};
    errors += check(2.0f, x, expected, 4);

    // n = 0 must leave y untouched.
    errors += check(2.0f, x, expected, 0);

    // Largest supported size, with a negative scale.
    static float big_x[AXPY_MAX_N], big_expected[AXPY_MAX_N];
    for (int i = 0; i < AXPY_MAX_N; i++) {
        big_x[i] = static_cast<float>(i) - 512.0f;
        big_expected[i] = -0.5f * big_x[i];
    }
    errors += check(-0.5f, big_x, big_expected, AXPY_MAX_N);

    std::printf("axpy: %s (%d errors)\n", errors ? "FAIL" : "PASS", errors);
    return errors ? 1 : 0;
}
