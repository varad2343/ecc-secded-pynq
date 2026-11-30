# Recreates the ECC Vivado project from the source files, using paths relative to this script.
# Usage:
#   vivado -mode batch -source scripts/create_project.tcl                 (create only)
#   vivado -mode batch -source scripts/create_project.tcl -tclargs build  (create, build, write reports)
set script_dir [file dirname [file normalize [info script]]]
set root       [file dirname $script_dir]
set proj_dir   [file join $root vivado_proj]
set part       xc7z020clg400-1
set top        pynq_z2_ecc_top

foreach d {rtl tb constraints} {
    if {![file isdirectory [file join $root $d]]} { error "Missing folder: [file join $root $d]" }
}
set xdc [file join $root constraints pynq_z2_ecc.xdc]
if {![file exists $xdc]} { error "Missing constraints file: $xdc" }

create_project vivado_proj $proj_dir -part $part -force
set_property target_language Verilog [current_project]

add_files -norecurse [glob -directory [file join $root rtl] *.v]
add_files -fileset constrs_1 -norecurse $xdc
add_files -fileset sim_1 -norecurse [glob -directory [file join $root tb] *.v]
set_property top $top [current_fileset]
set_property top tb_ecc_system [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

# VIO IP (16 probe inputs, 9 probe outputs), same configuration as the verified design
create_ip -name vio -vendor xilinx.com -library ip -module_name vio_ecc
set_property -dict [list \
    CONFIG.C_NUM_PROBE_IN {16} \
    CONFIG.C_NUM_PROBE_OUT {9} \
    CONFIG.C_EN_PROBE_IN_ACTIVITY {0} \
    CONFIG.C_PROBE_IN0_WIDTH {8} \
    CONFIG.C_PROBE_IN1_WIDTH {4} \
    CONFIG.C_PROBE_IN2_WIDTH {13} \
    CONFIG.C_PROBE_IN3_WIDTH {13} \
    CONFIG.C_PROBE_IN4_WIDTH {13} \
    CONFIG.C_PROBE_OUT0_WIDTH {8} \
    CONFIG.C_PROBE_OUT1_WIDTH {4} \
    CONFIG.C_PROBE_OUT2_WIDTH {4} \
    CONFIG.C_PROBE_OUT3_WIDTH {4} \
] [get_ips vio_ecc]
generate_target all [get_ips vio_ecc]
if {[llength [get_runs -quiet vio_ecc_synth_1]] == 0} {
    create_ip_run [get_files vio_ecc.xci]
}
update_compile_order -fileset sources_1

puts "INFO: Project created at $proj_dir"

if {[lsearch -exact $argv build] >= 0} {
    file mkdir [file join $root reports]
    file mkdir [file join $root hw_results]

    launch_runs synth_1 -jobs 4
    wait_on_runs synth_1
    if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} { error "Synthesis did not complete: [get_property STATUS [get_runs synth_1]]" }

    launch_runs impl_1 -to_step write_bitstream -jobs 4
    wait_on_runs impl_1
    if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} { error "Implementation did not complete: [get_property STATUS [get_runs impl_1]]" }

    open_run impl_1
    report_utilization     -file [file join $root reports utilization_impl.rpt]
    report_timing_summary  -max_paths 10 -file [file join $root reports timing_summary_impl.rpt]
    report_drc             -file [file join $root reports drc_impl.rpt]

    set run_dir [file join $proj_dir vivado_proj.runs impl_1]
    foreach ext {bit ltx} {
        set src [file join $run_dir $top.$ext]
        if {![file exists $src]} { error "Expected build output not found: $src" }
        file copy -force $src [file join $root hw_results $top.$ext]
    }
    puts "INFO: WNS = [get_property STATS.WNS [get_runs impl_1]] ns, WHS = [get_property STATS.WHS [get_runs impl_1]] ns"
    puts "INFO: Bitstream and probes file copied to [file join $root hw_results]"
}
