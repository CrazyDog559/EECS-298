// The CUDA kernel from cuda/cnn_blocks/conv2d/conv2d.cu as the converter emits it: renamed to
// __cuda_kernel, threadIdx.x replaced by a first argument (iterx), always inlined.
// conv2d_hls_ir.ll is this function in LLVM IR. Vitis HLS cannot read that IR (clang 22/23 syntax,
// see hls/converter_check on the vitis-synth-workarounds branch), so the same body is given here as C++.
#include <cstdint>
static const int H = 32, W = 32, IN_CH = 3, OUT_CH = 8, K = 3;
void __cuda_kernel(uint32_t iterx, float *input, float *weights, float *bias, float *output) {
#pragma HLS INLINE
  const int y = iterx / W;
  const int x = iterx % W;
  for (int oc = 0; oc < OUT_CH; oc++) {
    float sum = bias[oc];
    for (int ic = 0; ic < IN_CH; ic++) {
      for (int kh = 0; kh < K; kh++) {
        for (int kw = 0; kw < K; kw++) {
          const int src_y = y + kh - K / 2;
          const int src_x = x + kw - K / 2;
          if (src_y >= 0 && src_y < H && src_x >= 0 && src_x < W) {
            sum += weights[((oc * IN_CH + ic) * K + kh) * K + kw] *
                   input[(ic * H + src_y) * W + src_x];
          }
        }
      }
    }
    output[(oc * H + y) * W + x] = sum;
  }
}
