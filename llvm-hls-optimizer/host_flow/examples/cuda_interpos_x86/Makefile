CXX=clang23/bin/clang++

CUDA_INTERPOS_INCLUDE_PATH=../../lib/include
CUDA_INTERPOS_SRC_PATH=../../lib/src/cuda_interpos.cpp

APP_NAME=axpy

$(APP_NAME): axpy_host_x86.ll $(CUDA_INTERPOS_SRC_PATH)
	$(CXX) -I$(CUDA_INTERPOS_INCLUDE_PATH) -DINCLUDE_CUDA_STUB -o $@ $^