# Converter-output runs for Windows (or any machine) with Vitis HLS 2024.2 or later, matching
# scripts/run_baseline_win.tcl so the results line up with the baseline from the same install.
# Run from the hls folder:
#   vitis-run --mode hls --tcl converter_synth\scripts\run_converter_win.tcl
#
# Optional environment variables (set them in the same Command Prompt first):
#   HLS_ONLY    space-separated runs, e.g. "matmul_x1". Default: matmul and conv2d at x1 x2 x4 x8.
#   HLS_STEPS   any of: csim csynth cosim (default: all three)
#   HLS_PERIOD  clock period in ns (default 5, i.e. 200 MHz, same as the baseline)
#
# Each run builds in build_converter_win\<run>\ and its reports are copied to
#   results\vitis_<version>_converter\<run>\
# results\vitis_<version>_converter\status.txt has one "<run> <step> ok|FAILED|skipped" line per step.
#
# csim and cosim run the converter's design next to the baseline on the same inputs and check
# that every output matches bit for bit. Vitis does not compile .ll files for simulation, so the
# kernel IR is compiled with Vitis's own clang 16 first; if that clang is not found, csim and
# cosim are skipped and only csynth runs.

set root [file normalize [file join [file dirname [info script]] ..]]   ;# hls/converter_synth
set hls_root [file normalize [file join $root ..]]                      ;# hls
set baseline_dir [file join $hls_root baseline]

set part xck26-sfvc784-2LV-c ;# Kria K26 SOM on the KR260
set period_ns 5
if {[info exists ::env(HLS_PERIOD)]} { set period_ns $::env(HLS_PERIOD) }
set steps {csim csynth cosim}
if {[info exists ::env(HLS_STEPS)]} { set steps $::env(HLS_STEPS) }

set runs {matmul_x1 matmul_x2 matmul_x4 matmul_x8 conv2d_x1 conv2d_x2 conv2d_x4 conv2d_x8}
if {[info exists ::env(HLS_ONLY)]} { set runs $::env(HLS_ONLY) }

set version unknown
foreach var {XILINX_HLS XILINX_VITIS} {
    if {$version eq "unknown" && [info exists ::env($var)]} {
        regexp {(20[0-9][0-9]\.[0-9])} $::env($var) -> version
    }
}

set build_dir [file join $hls_root build_converter_win]
set results_dir [file join $hls_root results vitis_${version}_converter]
file mkdir $build_dir $results_dir
set status_file [file join $results_dir status.txt]
close [open $status_file w]

proc log_status {run step result} {
    global status_file
    set f [open $status_file a]
    puts $f "$run $step $result"
    close $f
    puts "=== $run $step $result"
}

# Loop bound = CUDA threads; argument buffer large enough for the biggest argument (bytes).
array set loop_bound {matmul 256 conv2d 1024}
array set arg_bytes {matmul 1024 conv2d 32768}

# Vitis's clang 16, used to compile the kernel IR for simulation.
proc find_clang16 {} {
    foreach var {XILINX_HLS XILINX_VITIS} {
        if {![info exists ::env($var)]} { continue }
        foreach plat {win64 lnx64} {
            foreach exe {clang.exe clang} {
                set c [file join $::env($var) $plat tools clang-16 bin $exe]
                if {[file exists $c]} { return $c }
            }
        }
    }
    return ""
}
set clang16 [find_clang16]
puts "clang 16 for simulation: [expr {$clang16 eq "" ? "not found" : $clang16}]"

proc copy_reports {run block} {
    global build_dir results_dir
    set dest [file join $results_dir $run]
    file mkdir $dest
    set sol [file join $build_dir $run ${block}_converter converter]
    foreach pattern {syn/report/*.xml syn/report/*.rpt sim/report/*.rpt csim/report/*.log} {
        foreach f [glob -nocomplain [file join $sol $pattern]] { file copy -force $f $dest }
    }
    foreach f [glob -nocomplain [file join $build_dir $run *.log] [file join $build_dir $run ${block}_converter *.log]] {
        file copy -force $f $dest
    }
}

foreach run $runs {
    if {![regexp {^(matmul|conv2d)_x([1248])$} $run -> block factor]} {
        log_status $run setup "FAILED (expected a name like matmul_x4)"
        continue
    }
    set src [file join $root src $block]
    set proj_dir [file join $build_dir $run]
    file mkdir $proj_dir
    cd $proj_dir

    set design_flags "-std=c++14 -Wno-return-type -I[file join $root src include] -I$src -DFEATURE_NO_PS\
        -DMAX_KERNEL_ARG_SIZE=$arg_bytes($block) -DKERNEL_LOOP_BOUND=$loop_bound($block)\
        -DKERNEL_UNROLL_FACTOR=$factor -DKERNEL_ARRAY_PART_FACTOR=$factor"
    set tb_flags "-std=c++14 -ffp-contract=off -I[file join $baseline_dir $block]"

    set kernel_obj ""
    if {$clang16 ne ""} {
        set obj [file join $proj_dir kernel.o]
        if {[catch {exec $clang16 -c -x ir [file join $src ${block}_hls_ir_llvm7.ll] -o $obj} err] && ![file exists $obj]} {
            puts "clang 16 could not compile the kernel IR: $err"
        } else {
            set kernel_obj $obj
        }
    }

    open_project -reset ${block}_converter
    set_top ${block}_converter
    add_files [file join $src ${block}_converter_top.cpp] -cflags $design_flags
    add_files [file join $src ${block}_hls_ir_llvm7.ll]
    add_files -tb [file join $src ${block}_converter_tb.cpp] -cflags $tb_flags
    add_files -tb [file join $baseline_dir $block $block.cpp] -cflags $tb_flags
    open_solution -reset converter
    set_part $part
    create_clock -period $period_ns -name default

    set ok 1
    if {"csim" in $steps} {
        if {$kernel_obj eq ""} {
            log_status $run csim "skipped (no clang 16 for the kernel IR)"
        } elseif {[catch {csim_design -ldflags $kernel_obj} err]} {
            log_status $run csim "FAILED"; set ok 0
        } else {
            log_status $run csim ok
        }
    }
    if {$ok && ("csynth" in $steps || "cosim" in $steps)} {
        if {[catch {csynth_design} err]} { log_status $run csynth "FAILED"; set ok 0 } else { log_status $run csynth ok }
    }
    if {$ok && "cosim" in $steps} {
        if {$kernel_obj eq ""} {
            log_status $run cosim "skipped (no clang 16 for the kernel IR)"
        } elseif {[catch {cosim_design -rtl verilog -ldflags $kernel_obj} err]} {
            log_status $run cosim "FAILED"
        } else {
            log_status $run cosim ok
        }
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
