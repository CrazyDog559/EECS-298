#ifndef CONV2D_H
#define CONV2D_H

constexpr int CONV_H = 32;
constexpr int CONV_W = 32;
constexpr int CONV_IN_CH = 3;
constexpr int CONV_OUT_CH = 8;
constexpr int CONV_K = 3;

constexpr int CONV_INPUT_SIZE = CONV_IN_CH * CONV_H * CONV_W;
constexpr int CONV_WEIGHT_SIZE = CONV_OUT_CH * CONV_IN_CH * CONV_K * CONV_K;
constexpr int CONV_OUTPUT_SIZE = CONV_OUT_CH * CONV_H * CONV_W;

// 3x3 convolution with stride 1 and zero padding of 1, so the output has the input's height and
// width. Same result as PyTorch Conv2d(3, 8, 3, padding=1).
//   input   [in_ch][h][w]
//   weights [out_ch][in_ch][kh][kw]
//   bias    [out_ch]
//   output  [out_ch][h][w]
// All arrays are flattened in that index order.
void conv2d(const float *input, const float *weights, const float *bias, float *output);

#endif
