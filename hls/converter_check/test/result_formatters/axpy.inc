// Scratch result dump (not part of the repo).
{
    const float* y = (const float*) kernel_args.out_vals[0];
    cmp_report(y, KERNEL_LOOP_BOUND);
}
