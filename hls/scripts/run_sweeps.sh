#!/bin/bash
# Clock and unroll sweeps, plus the converter-shaped axpy experiment. Needs Vitis HLS on PATH.
#   bash scripts/run_sweeps.sh [output folder]      (default build/sweeps, run from anywhere)
# Every folder runs at once, so expect about 25 Vitis processes; meant for a many-core server.
# logs/status gets one "<run> <exit code>" line per step and ALL_DONE at the end.
set -u
HLS=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:-$HLS/build/sweeps}
mkdir -p "$OUT/logs" && OUT=$(cd "$OUT" && pwd)
: > "$OUT/logs/status"
step() { # name, then the command; records its exit code
    local name=$1; shift
    "$@" > "$OUT/logs/$name.log" 2>&1
    echo "$name $?" >> "$OUT/logs/status"
}

# Clock sweep: synthesis of every block at each target period, one folder per period.
for p in 2.5 3.33 5 10; do
    ( for b in axpy matmul conv2d; do
        step "clock_${p}_$b" env HLS_PERIOD=$p make -C "$HLS" csynth BLOCK=$b BUILD="$OUT/clock_$p"
      done ) &
done

# Unroll sweep: each baseline block at x1, x2, x4, x8 with C simulation and co-simulation, and the
# experiment at the same factors with C simulation and synthesis.
for b in axpy matmul conv2d axpy_unroll; do
    for u in 1 2 4 8; do
        name=unroll_${b}_x$u
        src=$OUT/src/$name
        rm -rf "$src"; mkdir -p "$src"
        if [ $b = axpy_unroll ]; then cp -r "$HLS/experiments/$b" "$src/"; last=csynth
        else cp -r "$HLS/baseline/$b" "$src/"; last=cosim; fi
        python3 "$HLS/scripts/make_unroll.py" "$src/$b/$b.cpp" $b $u || { echo "$name patch_failed" >> "$OUT/logs/status"; continue; }
        ( step "${name}_csim" env HLS_SRC="$src" make -C "$HLS" csim BLOCK=$b BUILD="$OUT/$name"
          step "${name}_$last" env HLS_SRC="$src" make -C "$HLS" $last BLOCK=$b BUILD="$OUT/$name" ) &
    done
done

wait
echo ALL_DONE >> "$OUT/logs/status"
