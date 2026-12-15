# Limited CUDA-HLS Converter/Optimizer
This documents the model and prototype implementation of the [limited CUDA C++](cuda-constraints.md)
to Vitis HLS C++ converter/optimizer.

## Objective
Transform unified CUDA C++ to standard C++ and Vitis HLS C++ with loop unrolling and corresponding
array partitioning for the kernel input and output arguments to run on the AMD KR260 development kit.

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

## Compiler Flow                                                        
### Device Flow
#### Prototype Implementation: Upstream LLVM/Clang, Ruby, and Vitis
![Prototype Device Flow](images/CUDA-HLS_Prototype_Device_Flow.png)
```
CUDA C++ (combined host and device)
    .cu ==> clang++ (upstream, arch-agnostic)
         => LLVM IR (CUDA host) ... (see below)
         => LLVM IR (CUDA device)
            device.ll 
            set argument info in .yml
            device.ll .yml => (Ruby converter scripts)
                => device.ll (HLS LLVM IR)
            device_main.cpp .yml => (insert_call.rb) 
                => main.cpp (HLS C++ w/ configurable pragmas)
                        set board parameters (defaults in kernel_bounds.h)
                        device.ll main.cpp ==> Vitis IDE (optimization/synthesis)
                                                    => RTL (KR260/K26 Zync UltraScale+)
```
In the prototype implementation, upstream (unmodified) LLVM/Clang is used to separate the CUDA
device code and lower it to LLVM IR. Ruby scripts paired with a YAML configuration file are then
used to convert this IR to IR compatible with HLS C++ and insert a call to the kernel into a
pre-exsiting HLS main C++ source file, which is pre-programmed to transfer the kernel arguments
to/from the PS via AXI. These files are then imported into a Vitis project for optimization and
synthesis. Parameters related to the selected board, such kernel loop bounds and loop unroll
factor, are set via compile-time options (`-D` flags). 


#### Ideal Model: LLVM/Clang Integrated with Vitis 
```
CUDA C++ (combined host and device)
    set modified clang++ as Vitis IDE compiler driver
    set board parameters on command-line
    .cu device_main.cpp ==> clang++ (modified, ARM cross-compiler)
                            => LLVM IR (CUDA host) ... (see below)
                            => LLVM IR (CUDA device)
                                => LLVM IR (HLS device via custom pass)
                                => LLVM IR (HLS main w/ pragmas)
                                    => linked object file (HLS device and main)
                                        ==> Vitis synthesis backend
                                            => RTL (KR260/K26 Zync UltraScale+)

```
In this flow, upstream LLVM/Clang (which already supports lowering CUDA to LLVM IR) will be modified
to enable a custom pass that converts the CUDA IR to HLS IR and insert the appropriate code into the
device main C++ (replacing the Ruby scripts in the current prototype). It would then be merged with
the Xilinx LLVM/Clang [fork](/xilinx-llvm-build/README.md) to enable HLS pragma processing and
optimization. This version of `clang++` would be set as the compiler driver in the Vitis IDE. This,
when combined with the Vitis model for the host flow (see below), results in a CUDA-HLS flow that is
nearly fully integrated with the Vitis development environment.

### Host Flow 
#### Prototype Implementation
![Prototype Host Flow](images/CUDA-HLS_Prototype_Host_Flow.png)
```    
CUDA C++ (combined host and device)
    .cu ==> clang++ (upstream, ARM cross-compiler)
            => LLVM IR (CUDA device) ... (see above)
            => LLVM IR (CUDA host)
                => host.ll
                   host.ll cuda_interpos.cpp ==> Vitis clang++ (ARM cross-compiler)
                                                    => binary (KR260/K26 ARM Cortex-A53 Linux)
```
The prototype implementation uses upstream LLVM/Clang and Vitis separately to convert the CUDA
host code to embedded SW to run on the KR260 PS. The intermediary file is the host LLVM IR.

#### Ideal Model: LLVM/Clang Integrated with Vitis
```
CUDA C++ (combined host and device)
    set modified clang++ as Vitis IDE compiler driver
    .cu cuda_interpos.cpp ==> clang++ (modified, ARM cross-compiler)
                                => LLVM IR (CUDA device) ... (see above)
                                => LLVM IR (CUDA host)
                                => LLVM IR (ARM host, interposed) 
                                => binary (KR260/K26 ARM Cortex-A53 Linux)
```
The above is a model where the modified `clang++` from the ideal device flow model is used as the
Vitis IDE compiler driver. This version of clang would be capable of separating the CUDA host code,
lowering it to IR, then compiling the result (with CUDA calls interposed) to a Linux binary, all
within the Vitis IDE.

## Execution Flow
### CONOP
![Prototype CONOP](images/CUDA-HLS_Prototype_CONOP.png)
### PL-only
For PL-only execution, set `-DFEATURE_NO_PS` and add [code fragments](device_flow/lib/src/test) to
fill the kernel arguments with test data and optionally print results. PL-only can run entirely
in simulation within Vitis.
```
PL ACTIONS:
    Read input data from local buffers 
    Execute kernel on input data
    Write output data to local buffers
    Print output data (optional)
```

### PS-PL
For PS-PL execution, test on KR260 or QEMU/SystemC virtual platform:
```
PS <= AXI (MMIO) => PL

PS ACTIONS:
    Copy input data to PL-accessible memory (AXI)
    Wait for PL
    Copy output data back (AXI)

PL ACTIONS:
    Read input data from AXI (from PS)
    Execute kernel on input data
    Write output data to AXI (to PS)        
```
Vitis is not capable of simulating PS-PL execution on its own.

### Examples
| AXPY (Basic Example) |
|----------------------|
| [HLS](device_flow/examples/device_main_axpy/Makefile) |
| [SW (C++)](host_flow/examples/cuda_interpos_x86/Makefile) |
