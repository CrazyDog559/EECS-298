#!/bin/bash
# Vitis 2026.1 C simulation of the baseline blocks, their unroll variants and the converter-shaped axpy.
# C simulation needs no part, so it runs without a license. Run on crystalcove from anywhere:
#   bash hls/converter_check/vitis_csim_baseline.sh
source /ecelib/eceware/xilinx_2026.1/2026.1/Vitis/settings64.sh > /dev/null 2>&1
HLS=$(cd "$(dirname "$0")/.." && pwd)
R=$(mktemp -d "${TMPDIR:-/tmp}/vitis_csim.XXXXXX"); cd "$R"; mkdir -p logs; : > logs/status
run() { # name, source dir, top, design file, testbench
    local n=$1 d=$2 top=$3 cpp=$4 tb=$5; mkdir -p "work/$n"; cd "work/$n"
    printf 'open_project -reset p\nset_top %s\nadd_files %s -cflags "-std=c++14 -I%s"\nadd_files -tb %s -cflags "-std=c++14 -I%s"\nopen_solution -reset s\ncsim_design\nexit\n' \
        "$top" "$d/$cpp" "$d" "$d/$tb" "$d" > run.tcl
    timeout 900 vitis-run --mode hls --tcl run.tcl > "$R/logs/$n.log" 2>&1; echo "$n $?" >> "$R/logs/status"; cd "$R"
}
for b in axpy matmul conv2d; do run "$b" "$HLS/baseline/$b" "$b" "$b.cpp" "${b}_tb.cpp" & done
for b in axpy matmul conv2d axpy_unroll; do for u in 1 2 4 8; do
    s=$R/src/${b}_x$u; mkdir -p "$s"
    if [ "$b" = axpy_unroll ]; then cp -r "$HLS/experiments/$b" "$s/"; else cp -r "$HLS/baseline/$b" "$s/"; fi
    python3 "$HLS/scripts/make_unroll.py" "$s/$b/$b.cpp" "$b" "$u" > /dev/null
    run "unroll_${b}_x$u" "$s/$b" "$b" "$b.cpp" "${b}_tb.cpp" &
done; done
wait
for f in $(ls "$R"/logs/*.log | sort); do
    echo "$(basename "$f" .log): $(grep -h -E ': (PASS|FAIL)' "$f" | tail -1) | $(grep -h -m1 -E 'CSim done|ERROR' "$f")"
done
echo "logs: $R/logs"
