APP_NAME=matmul
OFFLOAD_ARCH=sm_80
PROJECT_PREFIX=$(PWD)
CUDA_CXX_PREFIX=$(PROJECT_PREFIX)/clang23
CUDA_CXX=$(CUDA_CXX_PREFIX)/bin/clang++
CUDA_CXX_FLAGS=--offload-arch=$(OFFLOAD_ARCH) --cuda-path=$(CUDA_SDK) -O0 -B$(CUDA_CXX_PREFIX)

CUDA_SDK=$(PROJECT_PREFIX)/cuda13_sdk
LLVM_DIS=llvm-dis

RUBY=ruby
RUBY_BIN_DIR=bin
MOD_IR=$(RUBY_BIN_DIR)/mod_ir.rb
MOD_IR_OUT_NAME=$(APP_NAME)_hls_ir.ll
MOD_IR_OUT_CHK_NAME=$(APP_NAME)_hls_ir_check.ll

INSERT_CUDA_ARGS_INFO=$(RUBY_BIN_DIR)/insert_args_info.rb
CUDA_ARGS_CFG=args_info.yml
CUDA_ARGS_TMPL=$(RUBY_BIN_DIR)/args_info_tmpl.cpp
CUDA_ARGS_OUT=args_info.cpp

INSERT_KERNEL_CALL=$(RUBY_BIN_DIR)/insert_call.rb
DEVICE_MAIN_CPP_TMPL=../../lib/src/device_main.cpp
DEVICE_MAIN_CPP=main.cpp

all: cuda-ir hls-ir hls-ir-check cuda-args-info hls-main-cpp vitis

cuda-ir: cuda-ir-device cuda-ir-device-ll

cuda-ir-device: $(APP_NAME).cu
	@echo
	@echo "[*] Emitting LLVM-IR for device code sections"
	@echo
	@echo "The next command currently fails due to a potential bug in clang."
	@echo "The LLVM IR is saved as a temporary file in binary format before the"
	@echo "failure (.bc extension). Optionally convert it to human-readable format"
	@echo "for inspection using llvm-dis <file>."
	@echo
	-$(CUDA_CXX) -save-temps=cwd -S -emit-llvm $(CUDA_CXX_FLAGS) $^

cuda-ir-device-ll: $(APP_NAME)-cuda-nvptx64-nvidia-cuda-$(OFFLOAD_ARCH).tmp.bc
	@echo "[*] Putting device LLVM-IR in human-readable format."
	$(LLVM_DIS) $^	

hls-ir: $(APP_NAME)-cuda-nvptx64-nvidia-cuda-$(OFFLOAD_ARCH).tmp.ll
	@echo "[*] Modifying IR to allow input into Vitis HLS C++ compiler."
	$(RUBY) $(MOD_IR) $^ $(MOD_IR_OUT_NAME)

hls-ir-check: $(MOD_IR_OUT_NAME)
	@echo "[*] Checking modified IR for errors."
	$(CUDA_CXX) -S -emit-llvm $^ -o $(MOD_IR_OUT_CHK_NAME)

cuda-args-info: $(CUDA_ARGS_CFG)
	@echo "[*] Generating arguments info function for converted CUDA kernel."
	$(RUBY) $(INSERT_CUDA_ARGS_INFO) $(CUDA_ARGS_TMPL) $(CUDA_ARGS_OUT) $^

hls-main-cpp: $(DEVICE_MAIN_CPP_TMPL) $(CUDA_ARGS_CFG)
	@echo "[*] Generating HLS main source file."
	$(RUBY) $(INSERT_KERNEL_CALL) $(DEVICE_MAIN_CPP_TMPL) $(DEVICE_MAIN_CPP) $(CUDA_ARGS_CFG)

vitis: hls-main-cpp hls-ir
	@echo "[*] Steps to build and run resulting HLS in Vitis IDE:"
	@echo "[1] Import main.cpp and axpy_hls_ir.ll file into a Vitis project."
	@echo "[2] Configure include path in Vitis to include device_flow/lib/include."
	@echo "[3] Set compile-time flags (-D options) to configure loop bounds and unrolling. See"
	@echo "    device_flow/lib/include/kernel_bounds.h."
	@echo "[3a] If not using the PS (likely for prototyping), set -DFEATURE_NO_PS, and add code"
	@echo "     fragments to fill kernel arguments array(s) and print results under
	@echo "     device_flow/lib/src/test. Refer to axpy examples."
	@echo "[4] Build HLS program in Vitis. Note: C Synthesis is faster than HLS Synthesis."
	@echo "[5] Run C or HLS simulation from Vitis."
