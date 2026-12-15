#include "axpy.h"

// HLS pragma arguments are literals, so tie them to the header here.
static_assert(AXPY_MAX_N == 1024, "update the depth and tripcount pragmas");

// Computes y[i] = a * x[i]. This deliberately matches axpy.cu, which does not add the old y[i], so
// that the baseline and the generated design implement the same function.
void axpy(float a, const float *x, float *y, int n) {
#pragma HLS INTERFACE mode=m_axi port=x offset=slave bundle=gmem0 depth=1024
#pragma HLS INTERFACE mode=m_axi port=y offset=slave bundle=gmem1 depth=1024
#pragma HLS INTERFACE mode=s_axilite port=a bundle=control
#pragma HLS INTERFACE mode=s_axilite port=x bundle=control
#pragma HLS INTERFACE mode=s_axilite port=y bundle=control
#pragma HLS INTERFACE mode=s_axilite port=n bundle=control
#pragma HLS INTERFACE mode=s_axilite port=return bundle=control

AXPY_LOOP:
    for (int i = 0; i < n; i++) {
#pragma HLS LOOP_TRIPCOUNT min=1 max=1024
#pragma HLS PIPELINE II=1
        y[i] = a * x[i];
    }
}
