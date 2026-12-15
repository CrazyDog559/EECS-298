#!/bin/bash
# Runs the CUDA-HLS converter's axpy output against the baseline axpy and compares outputs bit for bit.
#   bash hls/converter_check/run_converter_check.sh local   # clang with address/UB sanitizers (any machine)
#   bash hls/converter_check/run_converter_check.sh vitis   # Vitis 2026.1 C simulation (crystalcove)
# Uses the converter's files from llvm-hls-optimizer/ unchanged, plus the fixes in this folder.
set -u
MODE=${1:-local}
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
EX=$REPO/llvm-hls-optimizer/device_flow/examples/device_main_axpy
W=$(mktemp -d "${TMPDIR:-/tmp}/converter_check.XXXXXX")

# Work copy: converter lib and HLS main, with the empty test fragments filled in, plus the baseline axpy.
cp -r "$REPO/llvm-hls-optimizer/device_flow/lib" "$W/lib"
cp "$HERE/test/kernel_data/axpy.inc" "$W/lib/src/test/kernel_data/axpy.inc"
cp "$HERE/test/result_formatters/axpy.inc" "$W/lib/src/test/result_formatters/axpy.inc"
sed 's#^int main()#float cmp_input(uint32_t);\nvoid cmp_report(const float*, uint32_t);\nint main()#' "$EX/main.cpp" > "$W/main.cpp"
cp "$HERE/args_info_fixed.cpp" "$HERE/cmp_harness.cpp" "$HERE/link_shim.cpp" "$W/"
cp "$REPO/hls/baseline/axpy/axpy.cpp" "$REPO/hls/baseline/axpy/axpy.h" "$W/"
cd "$W"
SRCS="main.cpp args_info_fixed.cpp cmp_harness.cpp axpy.cpp link_shim.cpp"
DEFS="-DFEATURE_NO_PS -DTEST_NO_PS_AXPY"

if [ "$MODE" = local ]; then
    # The original converter IR, as generated.
    clang -c -x ir "$EX/axpy_hls_ir.ll" -o kernel.o 2>/dev/null || { echo "could not compile $EX/axpy_hls_ir.ll"; exit 1; }
    for B in 32 64; do for U in 1 2 4 8; do
        clang++ -std=c++17 -O0 -fsanitize=address,undefined -Ilib/include -Ilib/src -I. $DEFS \
            -DKERNEL_LOOP_BOUND=$B -DKERNEL_UNROLL_FACTOR=$U -DKERNEL_ARRAY_PART_FACTOR=$U $SRCS kernel.o -o run \
            || { echo "bound=$B unroll=$U: build failed"; continue; }
        echo "bound=$B unroll=$U: $(./run 2>&1)"
    done; done
elif [ "$MODE" = vitis ]; then
    # Vitis's compilers do not accept the original IR, so this uses the LLVM 7 rewrite in this folder.
    set +u  # settings64.sh reads unset variables
    source /ecelib/eceware/xilinx_2026.1/2026.1/Vitis/settings64.sh > /dev/null 2>&1
    set -u
    V=/ecelib/eceware/xilinx_2026.1/2026.1/Vitis
    export LD_LIBRARY_PATH=$V/lib/lnx64.o:${LD_LIBRARY_PATH:-}
    "$V/lnx64/tools/clang-16/bin/clang" -c -x ir "$HERE/axpy_hls_ir_llvm7.ll" -o "$W/kernel.o" 2>/dev/null \
        || { echo "Vitis clang 16 could not compile the IR"; exit 1; }
    for B in 32 64; do for U in 1 2 4 8; do
        d=$W/b${B}_x$U; mkdir -p "$d"
        F="-std=c++17 -I$W/lib/include -I$W/lib/src -I$W $DEFS -DKERNEL_LOOP_BOUND=$B -DKERNEL_UNROLL_FACTOR=$U -DKERNEL_ARRAY_PART_FACTOR=$U"
        {
            echo "open_project -reset p"
            echo "set_top __cuda_kernel"
            echo "add_files $HERE/axpy_hls_ir_llvm7.ll"
            for f in $SRCS; do echo "add_files -tb $W/$f -cflags \"$F\""; done
            echo "open_solution -reset s"
            echo "csim_design -ldflags \"$W/kernel.o\""
            echo "exit"
        } > "$d/run.tcl"
        (cd "$d" && vitis-run --mode hls --tcl run.tcl > run.log 2>&1)
        echo "bound=$B unroll=$U: $(grep -h bit_exact "$d/run.log" | head -1) | $(grep -h -m1 -E 'CSim done|ERROR' "$d/run.log")"
    done; done
else
    echo "usage: $0 local|vitis"; exit 2
fi
echo "work folder: $W"
