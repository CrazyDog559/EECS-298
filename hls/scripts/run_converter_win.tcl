# Synthesizes the CUDA-HLS converter's matmul and conv2d designs (hls/converter_vitis/) with the same
# part, clock and tool as the baseline run (run_baseline_win.tcl), at unroll factors 1/2/4/8.
# Run from the hls folder:
#   vitis-run --mode hls --tcl scripts\run_converter_win.tcl
#
# Optional environment variables:
#   HLS_ONLY    space-separated runs, e.g. "matmul_x1" for a quick check
#               (default: matmul and conv2d at x1 x2 x4 x8)
#   HLS_STEPS   any of: csim csynth cosim (default: csim csynth; co-sim of these designs is slow)
#
# Each run builds in build_conv\<run>\ and its reports go to results\vitis_<version>_converter\<run>\.
# The top functions have the same names and ports as the baseline, so the baseline testbenches are
# reused for C simulation and the reports line up with results\vitis_<version>\.

set hls_root [file normalize [file join [file dirname [info script]] ..]]
set part xck26-sfvc784-2LV-c
set period_ns 5
set steps {csim csynth}
if {[info exists ::env(HLS_STEPS)]} { set steps $::env(HLS_STEPS) }
set runs {matmul_x1 matmul_x2 matmul_x4 matmul_x8 conv2d_x1 conv2d_x2 conv2d_x4 conv2d_x8}
if {[info exists ::env(HLS_ONLY)] && $::env(HLS_ONLY) ne ""} { set runs $::env(HLS_ONLY) }

# Per-kernel converter settings (the -D flags the converter's README says to set in Vitis):
# loop bound = CUDA threads, arg size = largest argument in bytes, number of input args.
set loop_bound(matmul) 256;  set arg_size(matmul) 1024;  set in_args(matmul) 2
set loop_bound(conv2d) 1024; set arg_size(conv2d) 32768; set in_args(conv2d) 3

set version unknown
foreach v {XILINX_HLS XILINX_VITIS} {
    if {[info exists ::env($v)] && [regexp {(20[0-9][0-9]\.[0-9])} $::env($v) -> version]} break
}
set build_dir [file join $hls_root build_conv]
set results_dir [file join $hls_root results vitis_${version}_converter]
file mkdir $build_dir $results_dir
set status_file [file join $results_dir status.txt]
close [open $status_file w]

proc log_status {run step result} {
    global status_file
    set f [open $status_file a]; puts $f "$run $step $result"; close $f
    puts "=== $run $step $result"
}

proc copy_reports {run block} {
    global build_dir results_dir
    set dest [file join $results_dir $run]
    file mkdir $dest
    set sol [file join $build_dir $run $block converter]
    foreach pattern {syn/report/*.xml syn/report/*.rpt sim/report/*.rpt csim/report/*.log} {
        foreach f [glob -nocomplain [file join $sol $pattern]] { file copy -force $f $dest }
    }
}

foreach run $runs {
    if {![regexp {^(matmul|conv2d)_x([1248])$} $run -> block factor]} {
        log_status $run setup "FAILED (expected a name like matmul_x4)"
        continue
    }
    set src [file join $hls_root converter_vitis $block]
    set flags "-std=c++14 -DFEATURE_NO_PS -DKERNEL_LOOP_BOUND=$loop_bound($block)\
 -DMAX_KERNEL_ARG_SIZE=$arg_size($block) -DMAX_KERNEL_IN_ARGS=$in_args($block)\
 -DKERNEL_UNROLL_FACTOR=$factor -DKERNEL_ARRAY_PART_FACTOR=$factor\
 -I[file join $hls_root converter_vitis include] -I[file join $hls_root baseline $block]"

    set proj_dir [file join $build_dir $run]
    file mkdir $proj_dir
    cd $proj_dir
    open_project -reset $block
    set_top $block
    add_files [file join $src top.cpp] -cflags $flags
    add_files -tb [file join $hls_root baseline $block ${block}_tb.cpp] -cflags "-std=c++14 -I[file join $hls_root baseline $block]"
    open_solution -reset converter
    set_part $part
    create_clock -period $period_ns -name default

    set ok 1
    if {"csim" in $steps} {
        if {[catch {csim_design} err]} { log_status $run csim FAILED; set ok 0 } else { log_status $run csim ok }
    }
    if {$ok && ("csynth" in $steps || "cosim" in $steps)} {
        if {[catch {csynth_design} err]} { log_status $run csynth FAILED; set ok 0 } else { log_status $run csynth ok }
    }
    if {$ok && "cosim" in $steps} {
        if {[catch {cosim_design -rtl verilog} err]} { log_status $run cosim FAILED } else { log_status $run cosim ok }
    }
    close_project
    cd $hls_root
    copy_reports $run $block
}

log_status ALL done ok
foreach f [glob -nocomplain [file join $hls_root *.log] [file join [pwd] *.log]] {
    file copy -force $f $results_dir
}
exit
