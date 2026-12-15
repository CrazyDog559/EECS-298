// Synthesis top for the converter's matmul. The converter's own main.cpp (from insert_call.rb) is included,
// as main_vitis.cpp, so its argument struct, unrolled loop and kernel call are used as is.
// What it cannot provide is replaced here:
//   - its array_partition pragmas sit inside a struct, which Vitis rejects ("'#pragma HLS' is only
//     allowed in function scope"); main_vitis.cpp drops them and they are applied to kernel_args
//     below, with the same type, factor and dimension.
//   - main() cannot be an HLS top, so this function has the same body with m_axi ports. (main is
//     renamed converter_main; it has no return statement, hence -Wno-return-type in the runner.)
//   - read_cuda_args_axi/write_cuda_args_axi call axi_mem_read/write, which are stubs, so the
//     arguments are copied in and out with loops instead.
//   - the generated args_info.cpp uses field names that do not match main.cpp, so the same
//     values are set below.
//   - main.cpp declares __cuda_kernel with C++ linkage but the IR defines it with C linkage, so
//     main.cpp is included inside extern "C".
#include <cstdint>
#include <cstddef>
#include <kernel_bounds.h>
#include <axi_mem_rw.h>
#define main converter_main
extern "C" {
#include "main_vitis.cpp"
}
#undef main

extern "C" void __set_cuda_kernel_args_info() {
    cuda_kernel_args_info.num_in = 2;
    cuda_kernel_args_info.num_out = 1;
    cuda_kernel_args_info.in_sizes[0] = 256 * sizeof(float);
    cuda_kernel_args_info.in_sizes[1] = 256 * sizeof(float);
    cuda_kernel_args_info.out_sizes[0] = 256 * sizeof(float);
}

// Same interface as hls/baseline/matmul/matmul.cpp.
void matmul_converter(const float *a, const float *b, float *c) {
#pragma HLS INTERFACE mode=m_axi port=a offset=slave bundle=gmem0 depth=256
#pragma HLS INTERFACE mode=m_axi port=b offset=slave bundle=gmem1 depth=256
#pragma HLS INTERFACE mode=m_axi port=c offset=slave bundle=gmem2 depth=256
#pragma HLS INTERFACE mode=s_axilite port=a bundle=control
#pragma HLS INTERFACE mode=s_axilite port=b bundle=control
#pragma HLS INTERFACE mode=s_axilite port=c bundle=control
#pragma HLS INTERFACE mode=s_axilite port=return bundle=control
    __set_cuda_kernel_args_info();
    __cuda_kernel_args_axi kernel_args = { &cuda_kernel_args_info, {}, {} };
    HLS_ARRAY_PARTITON_PRAGMA(kernel_args.in_vals, cyclic, KERNEL_ARRAY_PART_FACTOR, 2)
    HLS_ARRAY_PARTITON_PRAGMA(kernel_args.out_vals, cyclic, KERNEL_ARRAY_PART_FACTOR, 2)
    float *in0 = (float *) kernel_args.in_vals[0];
    float *in1 = (float *) kernel_args.in_vals[1];
    float *out0 = (float *) kernel_args.out_vals[0];

LOAD:
    for (int i = 0; i < 256; i++) {
#pragma HLS PIPELINE II=1
        in0[i] = a[i];
        in1[i] = b[i];
    }
KERNEL:
    for (uint32_t i = 0; i < KERNEL_LOOP_BOUND; i++) {
        HLS_LOOP_UNROLL_PRAGMA(KERNEL_UNROLL_FACTOR)
        __cuda_kernel_entry_point(i, &kernel_args);
    }
STORE:
    for (int i = 0; i < 256; i++) {
#pragma HLS PIPELINE II=1
        c[i] = out0[i];
    }
}
