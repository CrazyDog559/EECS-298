#include "matmul.h"

// HLS pragma arguments are literals, so tie them to the header here.
static_assert(MATMUL_N == 16, "update the depth pragmas");

void matmul(const float *a, const float *b, float *c) {
#pragma HLS INTERFACE mode=m_axi port=a offset=slave bundle=gmem0 depth=256
#pragma HLS INTERFACE mode=m_axi port=b offset=slave bundle=gmem1 depth=256
#pragma HLS INTERFACE mode=m_axi port=c offset=slave bundle=gmem2 depth=256
#pragma HLS INTERFACE mode=s_axilite port=a bundle=control
#pragma HLS INTERFACE mode=s_axilite port=b bundle=control
#pragma HLS INTERFACE mode=s_axilite port=c bundle=control
#pragma HLS INTERFACE mode=s_axilite port=return bundle=control

    float a_buf[MATMUL_N][MATMUL_N];
    float b_buf[MATMUL_N][MATMUL_N];

LOAD_ROW:
    for (int i = 0; i < MATMUL_N; i++) {
    LOAD_COL:
        for (int j = 0; j < MATMUL_N; j++) {
#pragma HLS PIPELINE II=1
            a_buf[i][j] = a[i * MATMUL_N + j];
            b_buf[i][j] = b[i * MATMUL_N + j];
        }
    }

    // i-k-j order: a float accumulator cannot reach II=1 on a single variable, but here each
    // iteration of the inner loop updates a different element of acc.
ROW:
    for (int i = 0; i < MATMUL_N; i++) {
        float acc[MATMUL_N];

    INIT:
        for (int j = 0; j < MATMUL_N; j++) {
#pragma HLS PIPELINE II=1
            acc[j] = 0.0f;
        }

    TERM:
        for (int k = 0; k < MATMUL_N; k++) {
            const float a_ik = a_buf[i][k];

        COL:
            for (int j = 0; j < MATMUL_N; j++) {
                // Flattening COL into TERM would make the DEPENDENCE pragma false: consecutive
                // terms update the same acc[j], so that pipeline must drain between terms.
#pragma HLS LOOP_FLATTEN off
#pragma HLS PIPELINE II=1
#pragma HLS DEPENDENCE variable=acc type=inter false
                acc[j] += a_ik * b_buf[k][j];
            }
        }

    STORE:
        for (int j = 0; j < MATMUL_N; j++) {
#pragma HLS PIPELINE II=1
            c[i * MATMUL_N + j] = acc[j];
        }
    }
}
