#!/bin/bash
# Synthesizes the baseline axpy and the converter's axpy IR with Bambu HLS 2024.10 and simulates the generated
# Verilog with Verilator 5.028, on the same 32 inputs. Run on crystalcove:
#   bash hls/converter_check/bambu/run_bambu.sh
# Expects Bambu unpacked in ~/eecs298/tools/squashfs-root and Verilator built in ~/eecs298/tools/verilator-src.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
HLS=$(cd "$HERE/../.." && pwd)
R=$HOME/eecs298/tools/squashfs-root
export APPDIR=$R ARGV0=bambu
export VERILATOR_ROOT=$HOME/eecs298/tools/verilator-src
export PATH=$VERILATOR_ROOT/bin:/opt/rh/gcc-toolset-14/root/usr/bin:$PATH   # Verilator needs a newer g++
export CPATH=$VERILATOR_ROOT/include/vltstd                                  # svdpi.h for Bambu's sim driver
W=$(mktemp -d "${TMPDIR:-/tmp}/bambu_runs.XXXXXX")
COMMON="--compiler=I386_CLANG16 -O2 --clock-period=5 --tb-param-size=x:128,y:128 --simulate --simulator=VERILATOR"

# Baseline: hls/baseline/axpy with the Vitis-only pragmas removed (Bambu rejects m_axi options and loop pipelining)
mkdir -p "$W/base" && cd "$W/base"
grep -v "#pragma HLS" "$HLS/baseline/axpy/axpy.cpp" > axpy.cpp; cp "$HLS/baseline/axpy/axpy.h" "$HERE/tb_baseline.cpp" .
OWD=$PWD "$R/AppRun" axpy.cpp --top-fname=axpy --generate-tb=tb_baseline.cpp $COMMON > bambu.log 2>&1 &

# Converter: its IR plus a C top mirroring main.cpp, at unroll factors 1, 2, 4, 8
for U in 1 2 4 8; do
    mkdir -p "$W/conv_x$U" && cd "$W/conv_x$U"
    cp "$HERE/axpy_hls_ir_llvm16.ll" kernel.ll; cp "$HERE/tb_converter.c" .
    if [ "$U" = 1 ]; then cp "$HERE/conv_top.c" .
    else sed "s#^    for (unsigned i = 0; i < 32; i++) __cuda_kernel#    \#pragma HLS unroll factor=$U\n    for (unsigned i = 0; i < 32; i++) __cuda_kernel#" "$HERE/conv_top.c" > conv_top.c; fi
    OWD=$PWD "$R/AppRun" conv_top.c kernel.ll --top-fname=conv_axpy --generate-tb=tb_converter.c $COMMON > bambu.log 2>&1 &
done
wait
for d in base conv_x1 conv_x2 conv_x4 conv_x8; do
    echo "== $d: $(grep -h 'errors=' "$W/$d/HLS_output/simulation/testbench.log" 2>/dev/null) | $(grep -h 'Average execution' "$W/$d/bambu.log")"
done
echo "work folder: $W"
