# CUDA LLVM Toolchain and Deep Learning Test Models
## CNN Blocks 
The *cnn_blocks* directory contains the test CUDA programs that will be read into the HLS converter-optimizer. Each one will be in a subdirectory of *cnn_blocks*. These must adhere to the constraints specified [here](/llvm-hls-optimizer/cuda-constraints.md).

## CUDA Toolchain Setup
This toolchain should be used to test compile the CNN blocks, since the same toolchain will be used by the HLS converter.
The standard test system is the EECS Linux Servers (`crystalcove.eecs.uci.edu`, et al.).

### LLVM/Clang
Compilation was previously tested w/ Clang ver. 23.0.0 (built from source). Build or download a
version that is at least as recent (the system `clang++` is too old), then symlink the toolchain 
directory into the directory of the CUDA test program you want to build. For example:
```
ln -s <path to new llvm toolchain> cnn_blocks/matmul/clang23
```
This symlink must be named `clang23` for the Makefile template to work out of the box.

### CUDA SDK
Download the CUDA SDK (ver. 13) and install to a location of your choosing. Do not commit the SDK to
this repository (it is very large). Pass the `--toolkit` and `--no-man-pages` options to the install
script. Symlink the SDK into the directory of the CUDA test program you want to build. For example:
```
ln -s <cuda-sdk-path> cnn_blocks/matmul/cuda13_sdk
```
This symlink must be named `cuda13_sdk` for the Makefile template to work out of the box.

### Utilities 
Lowering CUDA to LLVM-IR requires `llvm-dis` and `llvm-cxxfilt`. GNU `make` is also required. The
toolchain test example also requires a linker. The system ones work fine for all of these.

### Toolchain Test
After installing the full toolchain, try compiling the `axpy` example to ensure the toolchain works
as expected:
```
cd examples/toolchain-test
ln -s <llvm-toolchain-path>
ln -s <cuda-sdk-path>
make
```
This should generate 6 files:
```
axpy
axpy-*.cui
axpy-*.ll
axpy-*.tmp.bc
axpy-*.tmp.ll
demangled_host_ir.ll
```
Revert any changes in this directory to leave the original files as a reference:
```
git restore .
```

### Makefile Template
A Makefile is provided for adding new CNN blocks. Copy *Makefile.template* to the block's build
directory and set `APP_NAME` to the name of the CNN block.
```
cd cnn_blocks
cp Makefile.template <block-name>/Makefile
```
Add the necessary symlinks from the setup steps, then execute `make`.