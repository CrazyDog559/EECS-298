PROJECT_PREFIX=$(PWD)
CXX_PREFIX=$(PROJECT_PREFIX)/clang23

CXX=$(CXX_PREFIX)/bin/clang++

CUDA_SDK=$(PROJECT_PREFIX)/cuda13_sdk
CUDA_LD_PATH=$(CUDA_SDK)/lib64 

APP_NAME=axpy
OFFLOAD_ARCH=sm_80

LLVM_DIS=llvm-dis
LLVM_CXXFILT=llvm-cxxfilt
DEMANGLED_HOST_IR=demangled_host_ir.ll

# CUDA C++ compiler (clang++) options
# --offload-arch is the "compute capcity" specified by NVIDIA for each family
# of GPUS. The default (sm_52) did not work; sm_80 worked during experimentation.
#
# --cuda-path sets the prefix of the installed CUDA SDK and seems to
# automatically set the -I option to include the CUDA headers.
# Optimization level is set to 0 in the effort to prevent optimizations for the
# GPU itself, since this project aims to convert the code to work on an FPGA.
#
# -B makes clang use any available binutils and defines a search path for
# libraries that are in the project toolchain. This curently includes LLVM
# compiler-rt.
CXX_FLAGS=--offload-arch=$(OFFLOAD_ARCH) --cuda-path=$(CUDA_SDK) -O0 -B$(CXX_PREFIX)

# Linker options
LD_FLAGS=-L$(CUDA_LD_PATH) -lcudart_static -ldl -lrt -pthread

all: $(APP_NAME) llvm-ir

$(APP_NAME): $(APP_NAME).cu
	$(CXX) $^ -o $@ $(CXX_FLAGS) $(LD_FLAGS)

llvm-ir: llvm-ir-device llvm-ir-host llvm-ir-host-demangle

llvm-ir-device: $(APP_NAME).cu
	@echo
	@echo "[*] Emitting LLVM-IR for device code sections"
	@echo
	@echo "The next command currently fails due to a potential bug in clang."
	@echo "The LLVM IR is saved as a temporary file in binary format before the"
	@echo "failure (.bc extension). Optionally convert it to human-readable format"
	@echo "for inspection using llvm-dis <file>."
	@echo
	-$(CXX) -save-temps=cwd -S -emit-llvm $^ $(CXX_FLAGS)

llvm-ir-device-ll: $(APP_NAME)-cuda-nvptx64-nvidia-cuda-$(OFFLOAD_ARCH).tmp.bc
	@echo "[*] Converting device LLVM-IR to human-readable format"
	$(LLVM_DIS) $^	
	
llvm-ir-host: $(APP_NAME)-cuda-nvptx64-nvidia-cuda-$(OFFLOAD_ARCH).cui
	@echo "[*] Emitting LLVM-IR for host code sections (main, etc.)"
	$(CXX) -S -emit-llvm $^ $(CXX_FLAGS)

llvm-ir-host-demangle: $(APP_NAME)-cuda-nvptx64-nvidia-cuda-$(OFFLOAD_ARCH).ll
	@echo "[*] Demangling host LLVM-IR"
	$(LLVM_CXXFILT) < $^ > $(DEMANGLED_HOST_IR)
