extern struct __cuda_kernel_args_info cuda_kernel_args_info;

void __set_cuda_kernel_args_info()
{
    cuda_kernel_args_info.num_in_args = NUM_IN_ARGS;
    cuda_kernel_args_info.num_out_args = NUM_OUT_ARGS;