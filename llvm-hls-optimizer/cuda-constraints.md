# CUDA Program Constraints for HLS Conversion

## Terminology 
### Hardware Equivalency
| CUDA   | CUDA HW | AMD/Xilinx | KR260 HW |
|--------|---------|------------|----------|
| Device | GPU     | PL         | FPGA     |
| Host   | CPU     | PS         | ARM Cortex-A53 CPU |

### Code Equivalency
| CUDA        | AMD/Xilinx  | Runs on        |
|-------------|-------------|----------------|
| Device code | HLS C++     | PL             |
| Host code   | SW (cross-compiled C++) | PS |

## General
These rules apply to both host and device code.
*  The main CUDA program should be a single source file. Multiple sources may be able to be used, but this has not been tested.
*  Any included headers and corresponding libraries must be made known to the HLS compiler.

## Device
This code would normally run on the GPU, but will be converted to HLS to run on the FPGA device.
* Only one kernel function must be defined in the source (this will be marked with the `ptx_kernel` calling convention by LLVM, which the conversion relies upon for several transformations).
* The kernel function must only work within a single thread block. `blockIdx` is not available.
* The kernel function must only work within the `x` dimension of the thread, i.e., only `threadIdx.x` is available. This implies that kernels that use the `y` and/or `z` dimensions must be converted to use `for` loops within the kernel function instead of relying upon `threadIdx.y` or `threadIdx.z`.
* All arguments to the kernel function must be pointers that have been initialized via `cudaMalloc` in the host section.
* All input arguments must be specified first, followed by all output arguments. This must match the ordering defined in the YAML file describing the arguments.
* The kernel function may call other functions that are defined in the same translation unit.
* C/C++ constructs that are not supported in HLS, such as dynamic memory allocation, are not allowed.

## Host
This code would normally run on the CPU of the system that hosts the GPU; it will be adapted to run on the PS (CPU) of the MPSoC.
* The host code may only invoke one device kernel.
* Only the following CUDA builtin functions are supported:
    ```
    cudaMalloc
    cudaFree
    cudaMemcpy
    cudaMemset
    cudaDeviceSynchronize // note: currently unimplemented
    cudaDeviceReset // no-op
    ```
* C++ and C standard library functions may be used as long as the necessary headers and libraries are available in the PS cross-compiler (i.e., Vitis).