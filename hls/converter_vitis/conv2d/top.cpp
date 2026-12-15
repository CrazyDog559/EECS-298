// Synthesis top for the converter's conv2d design. Same name, ports and interfaces as
// hls/baseline/conv2d, so both run against the same testbench (hls/baseline/conv2d/conv2d_tb.cpp).
//
// main.cpp is the converter's output. main_vitis.cpp is that file with two fixes Vitis needs:
// its struct-scope partition pragmas are moved here (Vitis rejects #pragma HLS outside a function),
// and its uint8_t argument buffers hold floats (Vitis cannot partition buffers reached through casts). Its main() cannot be a Vitis top (no ports, and its
// AXI copy functions are stubs), so this top repeats main()'s body with the AXI reads/writes done
// as copies from/to the m_axi ports:
//   copy inputs into the byte buffers in_vals -> run the kernel KERNEL_LOOP_BOUND times with
//   HLS unroll factor=KERNEL_UNROLL_FACTOR -> copy out_vals to the output.
// Build with -DFEATURE_NO_PS -DKERNEL_LOOP_BOUND=1024 -DMAX_KERNEL_ARG_SIZE=32768
//            -DMAX_KERNEL_IN_ARGS=3 -DKERNEL_UNROLL_FACTOR=<U> -DKERNEL_ARRAY_PART_FACTOR=<U> -I../include
#include "../../baseline/conv2d/conv2d.h"
#include "kernel.cpp"
#define main converter_main_unused
#include "main_vitis.cpp"
#undef main

// The converter's generated args_info.cpp sets num_in_args/num_out_args, but the struct in main.cpp
// calls them num_in/num_out (same fix as hls/converter_check/args_info_fixed.cpp). Values unchanged.
void __set_cuda_kernel_args_info() {
  cuda_kernel_args_info.num_in = 3;
  cuda_kernel_args_info.num_out = 1;
  cuda_kernel_args_info.in_sizes[0] = 3072 * sizeof(float);
  cuda_kernel_args_info.in_sizes[1] = 216 * sizeof(float);
  cuda_kernel_args_info.in_sizes[2] = 8 * sizeof(float);
  cuda_kernel_args_info.out_sizes[0] = 8192 * sizeof(float);
}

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
  __set_cuda_kernel_args_info();
  // main() writes "= { &cuda_kernel_args_info, {}, {} }", which zero-fills the whole struct with one
  // byte-level copy; Vitis then cannot partition the struct (HLS 214-171). Every buffer is written
  // before it is read, so the zero-fill is dropped.
  __cuda_kernel_args_axi kernel_args;
  kernel_args.info = &cuda_kernel_args_info;
  // The converter puts these two pragmas inside the struct, which Vitis rejects; same settings here.
  HLS_ARRAY_PARTITON_PRAGMA(kernel_args.in_vals, cyclic, KERNEL_ARRAY_PART_FACTOR, 2)
  HLS_ARRAY_PARTITON_PRAGMA(kernel_args.out_vals, cyclic, KERNEL_ARRAY_PART_FACTOR, 2)

  for (int k = 0; k < 3072; k++) kernel_args.in_vals[0][k] = input[k];
  for (int k = 0; k < 216; k++) kernel_args.in_vals[1][k] = weights[k];
  for (int k = 0; k < 8; k++) kernel_args.in_vals[2][k] = bias[k];

  for (uint32_t i = 0; i < KERNEL_LOOP_BOUND; i++) {
    HLS_LOOP_UNROLL_PRAGMA(KERNEL_UNROLL_FACTOR)
    __cuda_kernel_entry_point(i, &kernel_args);
  }

  for (int k = 0; k < 8192; k++) output[k] = kernel_args.out_vals[0][k];
}
