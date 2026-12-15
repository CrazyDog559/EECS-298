# Baseline runs for Windows (or any machine) with Vitis HLS 2024.2 or later. No make, bash or
# Python needed. Run from the hls folder:
#   vitis-run --mode hls --tcl scripts\run_baseline_win.tcl
#
# Optional environment variables (set them in the same Command Prompt first):
#   HLS_ONLY    space-separated runs to do, e.g. "matmul_x1" for a quick check.
#               Default: axpy_x1 plus matmul and conv2d at x1 x2 x4 x8.
#   HLS_STEPS   any of: csim csynth cosim (default: all three)
#   HLS_PERIOD  clock period in ns (default 5, i.e. 200 MHz, same as Andrew's baseline)
#
# Each run builds in build_win\<run>\ and its reports are copied to
#   results\vitis_<version>\<run>\
# which is the only folder you need to bring back. results\vitis_<version>\status.txt has one
# "<run> <step> ok|FAILED" line per step.
#
# The unroll variants apply the same edits as scripts/make_unroll.py, so they match Andrew's
# 2023.1 unroll sweep exactly.

set hls_root [file normalize [file join [file dirname [info script]] ..]]

set part xck26-sfvc784-2LV-c ;# Kria K26 SOM on the KR260
set period_ns 5
if {[info exists ::env(HLS_PERIOD)]} { set period_ns $::env(HLS_PERIOD) }
set steps {csim csynth cosim}
if {[info exists ::env(HLS_STEPS)]} { set steps $::env(HLS_STEPS) }

set runs {axpy_x1 matmul_x1 matmul_x2 matmul_x4 matmul_x8 conv2d_x1 conv2d_x2 conv2d_x4 conv2d_x8}
if {[info exists ::env(HLS_ONLY)]} { set runs $::env(HLS_ONLY) }

# Tool version for the results folder name, e.g. vitis_2025.2.
set version unknown
if {[info exists ::env(XILINX_HLS)]} {
    regexp {(20[0-9][0-9]\.[0-9])} $::env(XILINX_HLS) -> version
} elseif {[info exists ::env(XILINX_VITIS)]} {
    regexp {(20[0-9][0-9]\.[0-9])} $::env(XILINX_VITIS) -> version
}

set build_dir [file join $hls_root build_win]
set results_dir [file join $hls_root results vitis_$version]
file mkdir $build_dir $results_dir
set status_file [file join $results_dir status.txt]
close [open $status_file w] ;# start a fresh status file for this invocation

proc log_status {run step result} {
    global status_file
    set f [open $status_file a]
    puts $f "$run $step $result"
    close $f
    puts "=== $run $step $result"
}

# Same edits as make_unroll.py: (exact line to find, line to insert after it).
proc unroll_edits {block factor} {
    set unroll "#pragma HLS UNROLL factor=$factor"
    set p "#pragma HLS ARRAY_PARTITION variable=%s type=cyclic factor=$factor"
    switch $block {
        axpy {
            return [list [list "#pragma HLS PIPELINE II=1" $unroll]]
        }
        matmul {
            return [list \
                [list "    float b_buf\[MATMUL_N\]\[MATMUL_N\];" "    [format $p b_buf] dim=2"] \
                [list "        float acc\[MATMUL_N\];" "        [format $p acc]"] \
                [list "#pragma HLS DEPENDENCE variable=acc type=inter false" $unroll]]
        }
        conv2d {
            return [list \
                [list "    float in_buf\[CONV_INPUT_SIZE\];" "    [format $p in_buf]"] \
                [list "        float acc\[CONV_H * CONV_W\];" "        [format $p acc]"] \
                [list "#pragma HLS DEPENDENCE variable=acc type=inter false" $unroll]]
        }
    }
    error "unknown block $block"
}

proc make_variant {block factor dest} {
    global hls_root
    file delete -force $dest
    file mkdir $dest
    foreach f [glob -directory [file join $hls_root baseline $block] *] {
        file copy $f $dest
    }
    if {$factor == 1} { return }
    set path [file join $dest $block.cpp]
    set fh [open $path r]
    set lines [split [read $fh] "\n"]
    close $fh
    foreach edit [unroll_edits $block $factor] {
        lassign $edit anchor new
        set hits [lsearch -all -exact $lines $anchor]
        if {[llength $hits] != 1} {
            error "$path: expected one line '$anchor', found [llength $hits]"
        }
        set lines [linsert $lines [expr {[lindex $hits 0] + 1}] $new]
    }
    set fh [open $path w]
    puts -nonewline $fh [join $lines "\n"]
    close $fh
}

proc copy_reports {run block} {
    global build_dir results_dir
    set dest [file join $results_dir $run]
    file mkdir $dest
    set sol [file join $build_dir $run $block baseline]
    foreach pattern {syn/report/*.xml syn/report/*.rpt sim/report/*.rpt csim/report/*.log} {
        foreach f [glob -nocomplain [file join $sol $pattern]] {
            file copy -force $f $dest
        }
    }
    # The synthesis log has the achieved II per loop ("Final II = ...").
    foreach f [glob -nocomplain [file join $build_dir $run *.log] [file join $build_dir $run $block *.log]] {
        file copy -force $f $dest
    }
}

foreach run $runs {
    if {![regexp {^(axpy|matmul|conv2d)_x([1248])$} $run -> block factor]} {
        log_status $run setup "FAILED (expected a name like matmul_x4)"
        continue
    }
    set src [file join $build_dir $run src]
    if {[catch {make_variant $block $factor $src} err]} {
        log_status $run setup "FAILED ($err)"
        continue
    }

    set proj_dir [file join $build_dir $run]
    cd $proj_dir
    open_project -reset $block
    set_top $block
    add_files [file join $src $block.cpp] -cflags "-std=c++14"
    add_files -tb [file join $src ${block}_tb.cpp] -cflags "-std=c++14"
    open_solution -reset baseline
    set_part $part
    create_clock -period $period_ns -name default

    set ok 1
    if {"csim" in $steps} {
        if {[catch {csim_design} err]} { log_status $run csim "FAILED"; set ok 0 } else { log_status $run csim ok }
    }
    if {$ok && ("csynth" in $steps || "cosim" in $steps)} {
        if {[catch {csynth_design} err]} { log_status $run csynth "FAILED"; set ok 0 } else { log_status $run csynth ok }
    }
    if {$ok && "cosim" in $steps} {
        if {[catch {cosim_design -rtl verilog} err]} { log_status $run cosim "FAILED" } else { log_status $run cosim ok }
    }
    close_project
    cd $hls_root
    copy_reports $run $block
}

log_status ALL done ok

# The whole-session Vitis log (with "Final II = ..." lines) lands in the launch folder.
foreach f [glob -nocomplain [file join $hls_root *.log] [file join [pwd] *.log]] {
    file copy -force $f $results_dir
}
exit
