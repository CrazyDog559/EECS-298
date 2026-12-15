// Scratch stand-in for the generated args_info.cpp: same values, field names that match main.cpp.
#include <cstdint>
#include <kernel_bounds.h>
struct __cuda_kernel_args_info { uint8_t num_in; uint8_t num_out; uint32_t in_sizes[MAX_KERNEL_IN_ARGS]; uint32_t out_sizes[MAX_KERNEL_OUT_ARGS]; unsigned out_start_offset(); };
extern __cuda_kernel_args_info cuda_kernel_args_info;
void __set_cuda_kernel_args_info() {
    cuda_kernel_args_info.num_in = 1; cuda_kernel_args_info.num_out = 1;
    cuda_kernel_args_info.in_sizes[0] = KERNEL_LOOP_BOUND * sizeof(float);
    cuda_kernel_args_info.out_sizes[0] = KERNEL_LOOP_BOUND * sizeof(float);
}
