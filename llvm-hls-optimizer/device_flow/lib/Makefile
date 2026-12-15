# Test that files compile without syntax/semantic errors
# System clang is sufficient for this
SYS_CXX=/usr/bin/clang++

INCLUDE_DIR=include
SRC_DIR=src
SRCS := $(wildcard $(SRC_DIR)/*.cpp)
PREPROC_FILE=main_preprocessed
PREPROC_FILE_NO_PS=main_preprocessed_no_ps

DEFINES=-DDO_NOT_INSERT_CUDA_KERNEL_CALL
COMMON_OPTS=-I$(INCLUDE_DIR) -Wall -Wno-unknown-pragmas $(DEFINES)

all: main pre llvm-ir no-ps

main: $(SRCS)
	$(SYS_CXX) $(COMMON_OPTS) -o $@.o $^

# Generate preprocessor output to inspect HLS pragmas
pre: $(SRCS)
	$(SYS_CXX) -E $(COMMON_OPTS) $^ > $(PREPROC_FILE)

# Generate human-readable LLVM-IR
llvm-ir: $(SRCS)
	$(SYS_CXX) -S -emit-llvm $(COMMON_OPTS) $^

# Compile w/ no PS available (removes AXI read/writes)
no-ps: main-no-ps pre-no-ps

main-no-ps: $(SRCS)
	$(SYS_CXX) $(COMMON_OPTS) -DFEATURE_NO_PS -o $@.o $^

# Generate preprocessor output to inspect HLS pragmas
pre-no-ps: $(SRCS)
	$(SYS_CXX) -E $(COMMON_OPTS) -DFEATURE_NO_PS $^ > $(PREPROC_FILE_NO_PS)

clean:
	-rm -i *.o *.ll $(PREPROC_FILE) $(PREPROC_FILE_NO_PS)