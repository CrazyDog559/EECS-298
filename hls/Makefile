BLOCKS := axpy matmul conv2d
BLOCK ?= $(BLOCKS)
BUILD := build
# Vitis HLS 2023.1 runs Tcl with "vitis_hls -f"; 2024.2 and later dropped vitis_hls for
# "vitis-run --mode hls --tcl". Use whichever is on PATH (vitis_hls first).
VITIS_HLS ?= $(or $(firstword $(foreach c,vitis_hls vitis-run,$(if $(shell command -v $(c) 2>/dev/null),$(c)))),vitis_hls)
HLS_TCL = $(if $(filter vitis-run,$(notdir $(firstword $(VITIS_HLS)))),$(VITIS_HLS) --mode hls --tcl,$(VITIS_HLS) -f)

CXX ?= c++
CXXFLAGS ?= -std=c++14 -O1 -g -Wall -Wextra -Werror -Wno-unknown-pragmas -Wno-unused-label

.PHONY: test test-asan csim csynth cosim report sweep sweep-report clean

# Plain C++ run of every testbench. No Vitis install needed.
test: $(BLOCKS:%=$(BUILD)/%_test)
	@set -e; for block in $(BLOCKS); do $(BUILD)/$${block}_test; done

# Same, with memory and undefined-behaviour checks.
test-asan: CXXFLAGS += -fsanitize=address,undefined -fno-sanitize-recover=all
test-asan: clean test

.SECONDEXPANSION:
$(BUILD)/%_test: baseline/$$*/$$*.cpp baseline/$$*/$$*_tb.cpp baseline/$$*/$$*.h
	@mkdir -p $(BUILD)
	$(CXX) $(CXXFLAGS) -Ibaseline/$* baseline/$*/$*.cpp baseline/$*/$*_tb.cpp -o $@

# Vitis HLS targets. Use BLOCK=<name> for one block.
csim csynth cosim:
	@mkdir -p $(BUILD)
	@set -e; for block in $(BLOCK); do \
		(cd $(BUILD) && HLS_BLOCK=$$block HLS_STEPS=$@ $(HLS_TCL) $(CURDIR)/scripts/run_hls.tcl); \
	done

report:
	python3 scripts/extract_reports.py $(BUILD) results/baseline.csv

# Clock and unroll sweeps (about 25 Vitis jobs at once; meant for a many-core server).
sweep:
	bash scripts/run_sweeps.sh $(BUILD)/sweeps

# Co-simulation, clock-sweep and unroll-sweep CSVs. Run after cosim and sweep.
sweep-report:
	python3 scripts/collect_sweeps.py $(BUILD) results

clean:
	rm -rf $(BUILD)
