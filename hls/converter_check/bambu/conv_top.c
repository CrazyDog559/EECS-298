// Mirrors examples/device_main_axpy/main.cpp: arguments copied into on-chip arrays (in_vals/out_vals),
// the kernel called once per iteration of KERNEL_LOOP_BOUND, outputs copied back (axi_mem_read/write as copies).
extern void __cuda_kernel(unsigned, float*, float*);
void conv_axpy(const float* x, float* y) {
    float in_vals[32], out_vals[32];
    for (unsigned i = 0; i < 32; i++) in_vals[i] = x[i];
    for (unsigned i = 0; i < 32; i++) __cuda_kernel(i, in_vals, out_vals);
    for (unsigned i = 0; i < 32; i++) y[i] = out_vals[i];
}
