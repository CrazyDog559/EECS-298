# Test that files compile without syntax/semantic errors
# System clang is sufficient for this
SYS_CXX=/usr/bin/clang++

INCLUDE_DIR=include
SRC_DIR=src
CUDA_INTERPOS=$(SRC_DIR)/cuda_interpos.cpp

COMMON_OPTS=-I$(INCLUDE_DIR) -Wall

all: stub llvm-ir-stub sdk llvm-ir-stub

# Use CUDA type stub header include/cuda_types.h
stub: $(CUDA_INTERPOS) 
	$(SYS_CXX) -c $(COMMON_OPTS) -DINCLUDE_CUDA_STUB $^

# For manually checking LLVM-IR
llvm-ir-stub: $(CUDA_INTERPOS) 
	$(SYS_CXX) -S -emit-llvm $(COMMON_OPTS) -DINCLUDE_CUDA_STUB $^

# Use CUDA SDK header
sdk: $(CUDA_INTERPOS) 
	$(SYS_CXX) -c $(COMMON_OPTS) $^

# For manually checking LLVM-IR
llvm-ir-sdk: $(CUDA_INTERPOS) 
	$(SYS_CXX) -S -emit-llvm $(COMMON_OPTS) $^

clean:
	-rm -i *.o *.ll