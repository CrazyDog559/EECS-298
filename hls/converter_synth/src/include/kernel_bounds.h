#ifndef _EECS298_CUDA_KERNEL_BOUNDS_H
#define _EECS298_CUDA_KERNEL_BOUNDS_H

// Kernel argument defaults result in 1 KB of on-chip memory to store arguments.

// Maximum number of input arguments to CUDA/HLS kernel
// user-configurable at compilation
#ifndef MAX_KERNEL_IN_ARGS
#define MAX_KERNEL_IN_ARGS 4 
#endif

// Maximum number of output arguments to CUDA/HLS kernel
// user-configurable at compilation
#ifndef MAX_KERNEL_OUT_ARGS
#define MAX_KERNEL_OUT_ARGS 1 
#endif

// Maximum size (bytes) of each argument to CUDA/HLS kernel
// user-configurable at compilation
#ifndef MAX_KERNEL_ARG_SIZE
#define MAX_KERNEL_ARG_SIZE 256 
#endif

// Loop bounds for CUDA/HLS kernel
// Equivalent to number of thread blocks times number of threads per block, i.e.,
// the numbers within the CUDA << >> operator.
// user-configurable at compilation
#ifndef KERNEL_LOOP_BOUND
#define KERNEL_LOOP_BOUND (1 * 32) // 1 block, 32 threads
#endif

// Loop unroll factor for CUDA/HLS kernel
// KERNEL_LOOP_BOUND should be evenly divisible by this.
// user-configurable at compilation
#ifndef KERNEL_UNROLL_FACTOR
#define KERNEL_UNROLL_FACTOR 8
#endif

// Array parition factor for CUDA/HLS kernel
// user-configurable at compilation
#ifndef KERNEL_ARRAY_PART_FACTOR 
#define KERNEL_ARRAY_PART_FACTOR 8
#endif

#endif // _EECS298_CUDA_KERNEL_BOUNDS_H