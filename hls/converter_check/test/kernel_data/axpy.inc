// Scratch test fill (not part of the repo): same inputs as the baseline comparison.
{
    float* x = (float*) kernel_args.in_vals[0];
    for (uint32_t i = 0; i < KERNEL_LOOP_BOUND; i++) x[i] = cmp_input(i);
}
