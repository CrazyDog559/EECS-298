#include "conv2d.h"

// HLS pragma arguments are literals, so tie them to the header here.
static_assert(CONV_INPUT_SIZE == 3072, "update the input depth pragma");
static_assert(CONV_WEIGHT_SIZE == 216, "update the weights depth pragma");
static_assert(CONV_OUT_CH == 8, "update the bias depth pragma");
static_assert(CONV_OUTPUT_SIZE == 8192, "update the output depth pragma");

void conv2d(const float *input, const float *weights, const float *bias, float *output) {
#pragma HLS INTERFACE mode=m_axi port=input offset=slave bundle=gmem0 depth=3072
#pragma HLS INTERFACE mode=m_axi port=weights offset=slave bundle=gmem1 depth=216
#pragma HLS INTERFACE mode=m_axi port=bias offset=slave bundle=gmem1 depth=8
#pragma HLS INTERFACE mode=m_axi port=output offset=slave bundle=gmem2 depth=8192
#pragma HLS INTERFACE mode=s_axilite port=input bundle=control
#pragma HLS INTERFACE mode=s_axilite port=weights bundle=control
#pragma HLS INTERFACE mode=s_axilite port=bias bundle=control
#pragma HLS INTERFACE mode=s_axilite port=output bundle=control
#pragma HLS INTERFACE mode=s_axilite port=return bundle=control

    float in_buf[CONV_INPUT_SIZE];
    float w_buf[CONV_WEIGHT_SIZE];

LOAD_INPUT:
    for (int i = 0; i < CONV_INPUT_SIZE; i++) {
#pragma HLS PIPELINE II=1
        in_buf[i] = input[i];
    }

LOAD_WEIGHTS:
    for (int i = 0; i < CONV_WEIGHT_SIZE; i++) {
#pragma HLS PIPELINE II=1
        w_buf[i] = weights[i];
    }

OUT_CH:
    for (int oc = 0; oc < CONV_OUT_CH; oc++) {
        float acc[CONV_H * CONV_W];
        const float offset = bias[oc];

    INIT:
        for (int i = 0; i < CONV_H * CONV_W; i++) {
#pragma HLS PIPELINE II=1
            acc[i] = offset;
        }

        // One filter tap is applied to the whole image at a time, which gives every pipeline
        // iteration its own acc element and so allows II=1 with a float accumulation.
    IN_CH:
        for (int ic = 0; ic < CONV_IN_CH; ic++) {
        TAP_Y:
            for (int kh = 0; kh < CONV_K; kh++) {
            TAP_X:
                for (int kw = 0; kw < CONV_K; kw++) {
                    const float w =
                        w_buf[((oc * CONV_IN_CH + ic) * CONV_K + kh) * CONV_K + kw];

                PIXEL_Y:
                    for (int y = 0; y < CONV_H; y++) {
                        // PIXEL_X may merge into PIXEL_Y, where acc indices remain unique, but
                        // not into TAP_X: consecutive taps update the same acc element.
#pragma HLS LOOP_FLATTEN off
                    PIXEL_X:
                        for (int x = 0; x < CONV_W; x++) {
#pragma HLS PIPELINE II=1
#pragma HLS DEPENDENCE variable=acc type=inter false
                            const int src_y = y + kh - CONV_K / 2;
                            const int src_x = x + kw - CONV_K / 2;
                            const bool inside =
                                src_y >= 0 && src_y < CONV_H && src_x >= 0 && src_x < CONV_W;
                            const float pixel =
                                inside ? in_buf[(ic * CONV_H + src_y) * CONV_W + src_x] : 0.0f;
                            acc[y * CONV_W + x] += w * pixel;
                        }
                    }
                }
            }
        }

    STORE:
        for (int i = 0; i < CONV_H * CONV_W; i++) {
#pragma HLS PIPELINE II=1
            output[oc * CONV_H * CONV_W + i] = acc[i];
        }
    }
}
