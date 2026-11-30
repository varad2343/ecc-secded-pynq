# Opens Hardware Manager, programs the PYNQ-Z2 and loads the demo commands.
set script_dir [file dirname [file normalize [info script]]]
set root       [file dirname $script_dir]
set bit [file join $root hw_results pynq_z2_ecc_top.bit]
set ltx [file join $root hw_results pynq_z2_ecc_top.ltx]
foreach f [list $bit $ltx] { if {![file exists $f]} { error "Missing file: $f" } }

open_hw_manager
connect_hw_server
open_hw_target
set dev [get_hw_devices xc7z020_1]
current_hw_device $dev
set_property PROGRAM.FILE $bit $dev
set_property PROBES.FILE  $ltx $dev
set_property FULL_PROBES.FILE $ltx $dev
program_hw_devices $dev
refresh_hw_device $dev
source [file join $script_dir demo_vio.tcl]
puts "Board programmed. In this Tcl console type: demo1  (then demo2, demo3, demo4)"
