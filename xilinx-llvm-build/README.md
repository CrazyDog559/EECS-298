# Xilinx LLVM/Clang Build
This directory contains a Makefile to build the Xilinx fork of LLVM/Clang that supports Vitis HLS C++
pragmas and incorporates any patches from the *patches* subdirectory.

The source for Xilinx LLVM/Clang is located [here](https://github.com/Xilinx/hls-llvm-project).
The reference build system will be one of the EECS Linux Servers (i.e., `bondi.eecs.uci.edu`).

## AMD/Xilinx Toolchain Flow
![Toolchain Diagram from AMD](images/toolchain-diagram.jpg)

*Source: AMD*

The open-source component of this toolchain is based on LLVM/Clang. It takes Vitis HLS C++ as input
and lowers it into LLVM IR. This LLVM IR (which represents the HLS) can then be fed as input into
the proprietary Vitis HLS C++ IDE to produce an RTL design.

More info on the [Xilinx examples](https://github.com/Xilinx/hls-llvm-examples) page.

## Xilinx LLVM/Clang Within CUDA-HLS Toolchain Flow
Building Xilinx LLVM/Clang is primarily to use it to understand how HLS pragmas are represented in
LLVM IR. This information will be used to implement the CUDA-HLS converter/optimizer.* It will also
be used to test the same: the generated LLVM-IR will be fed into Xilinx LLVM/Clang; if it produces
no errors, the pragma implementation is likely correct. This is expected to be quicker than using
the full Vitis IDE for this purpose.

****Update: The current prototype implementation of the CUDA-HLS converter/optimizer does not insert
pragmas directly into the IR; however, it is still useful to understand the pragma representation
for future, more complex implementations and to verify converted code.***

Furthermore, Xilinx LLVM/Clang may produce some optimizations on the converter/optimizer generated
LLVM-IR; if so, it may be included as a stage in the final CUDA-HLS toolchain. From the examples,
it appears that it can even be used as a drop-in compiler within the Vitis HLS C++ IDE, an option
that may also be explored.

## Build and Test Xilinx LLVM-IR Generation
Assuming build is placed in `xilinx-clang` and `hls_program.cpp` is Vitis HLS C++ source code
(pragmas only, no HLS libraries):
```sh
$ make
$ xilinx-clang/bin/clang++ -S -emit-llvm hls_program.cpp # may require more options TBD
$ ls *.ll
hls_program.ll
```
