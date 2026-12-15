# Runs one block through Vitis HLS. Normally started by the Makefile, from its build folder.
#   HLS_BLOCK  block name, also the top function
#   HLS_STEPS  any of: csim csynth cosim
#   HLS_PERIOD optional clock period in ns (default 5, i.e. 200 MHz)
#   HLS_SRC    optional folder holding <block>/ sources (default ../baseline)
# Environment variables are used because argument passing differs between Vitis releases.

set block $::env(HLS_BLOCK)
set steps $::env(HLS_STEPS)

set part xck26-sfvc784-2LV-c ;# Kria K26 SOM on the KR260
set period_ns 5              ;# 200 MHz
if {[info exists ::env(HLS_PERIOD)]} { set period_ns $::env(HLS_PERIOD) }

set src [file normalize [file join [file dirname [info script]] .. baseline $block]]
if {[info exists ::env(HLS_SRC)]} { set src [file normalize [file join $::env(HLS_SRC) $block]] }

open_project -reset $block
set_top $block
add_files [file join $src $block.cpp] -cflags "-std=c++14"
add_files -tb [file join $src ${block}_tb.cpp] -cflags "-std=c++14"

open_solution -reset baseline ;# Vivado IP flow, the default target
set_part $part
create_clock -period $period_ns -name default

if {"csim" in $steps} { csim_design }
if {"csynth" in $steps || "cosim" in $steps} { csynth_design }
if {"cosim" in $steps} { cosim_design -rtl verilog }

exit
