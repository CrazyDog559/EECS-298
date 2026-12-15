extern struct __cuda_kernel_args_info cuda_kernel_args_info;

void __set_cuda_kernel_args_info()
{
    cuda_kernel_args_info.num_in_args = 2;
    cuda_kernel_args_info.num_out_args = 1;
    cuda_kernel_args_info.in_sizes[0] = 256 * sizeof(float);
    cuda_kernel_args_info.in_sizes[1] = 256 * sizeof(float);
    cuda_kernel_args_info.out_sizes[0] = 256 * sizeof(float);
}