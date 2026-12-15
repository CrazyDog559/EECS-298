// Experiment, not part of the baseline: axpy shaped like the CUDA-HLS converter's output
// (fixed a = 2, 32 elements, local buffers). @U@ is replaced with the unroll factor by
// scripts/make_unroll.py; the compute loop is unrolled and the buffers partitioned by it.
#include "axpy_unroll.h"

void axpy_unroll(const float *x, float *y) {
#pragma HLS INTERFACE mode=m_axi port=x offset=slave bundle=gmem0 depth=32
#pragma HLS INTERFACE mode=m_axi port=y offset=slave bundle=gmem1 depth=32
#pragma HLS INTERFACE mode=s_axilite port=x bundle=control
#pragma HLS INTERFACE mode=s_axilite port=y bundle=control
#pragma HLS INTERFACE mode=s_axilite port=return bundle=control

    float x_buf[AXPY_UNROLL_N];
    float y_buf[AXPY_UNROLL_N];
#pragma HLS ARRAY_PARTITION variable=x_buf type=cyclic factor=@U@
#pragma HLS ARRAY_PARTITION variable=y_buf type=cyclic factor=@U@

LOAD:
    for (int i = 0; i < AXPY_UNROLL_N; i++) {
#pragma HLS PIPELINE II=1
        x_buf[i] = x[i];
    }

COMPUTE:
    for (int i = 0; i < AXPY_UNROLL_N; i++) {
#pragma HLS UNROLL factor=@U@
        y_buf[i] = 2.0f * x_buf[i];
    }

STORE:
    for (int i = 0; i < AXPY_UNROLL_N; i++) {
#pragma HLS PIPELINE II=1
        y[i] = y_buf[i];
    }
}
