# Demo commands for the ECC engine, used from the Vivado Tcl console while the board is programmed.
# Source this file, then call demo1 ... demo4. Names match the VIO probes shown in Hardware Manager.

proc ecc_vio {} {
    return [get_hw_vios -of_objects [get_hw_devices xc7z020_1] -filter {CELL_NAME=~"u_vio"}]
}
proc ecc_set {probe value} {
    set v [ecc_vio]
    set_property OUTPUT_VALUE $value [get_hw_probes $probe -of_objects $v]
    commit_hw_vio [get_hw_probes $probe -of_objects $v]
}
proc ecc_pulse {probe} {
    ecc_set $probe 1
    ecc_set $probe 0
}
proc ecc_show {} {
    set v [ecc_vio]
    refresh_hw_vio $v
    foreach p {cw_written_q cw_stored_q cw_faulty_q data_out_q syndrome_q err_none_q err_single_q err_parity_q err_double_q err_uncorr_q data_valid_q read_valid_q fault_applied_q fault_cfg_err_q busy in_reset} {
        puts [format "%-16s = %s" $p [get_property INPUT_VALUE [get_hw_probes $p -of_objects $v]]]
    }
}
proc ecc_write {data addr} {
    ecc_set vio_data_in $data
    ecc_set vio_addr $addr
    ecc_pulse vio_write_req
}
proc ecc_read {} {
    ecc_pulse vio_read_req
    ecc_show
}
proc ecc_faults_off {} {
    ecc_set vio_fault_enable 0
    ecc_set vio_fault_double 0
}
# Soft reset: clears result registers (and LEDs); memory contents are kept. Not yet exercised on the board.
proc ecc_reset {} {
    ecc_pulse vio_soft_reset
}

proc demo1 {} {
    puts "== Demo 1: normal write 0xA5 to address 3, then read =="
    ecc_faults_off
    ecc_write A5 3
    ecc_read
    puts "Expect: cw_* = 0a27, data_out_q = a5, syndrome 0, err_none_q 1, data_valid_q 1. LED0 on."
}
proc demo2 {} {
    puts "== Demo 2: single-bit fault (index 6) on the read path =="
    ecc_set vio_pos_a 6
    ecc_set vio_fault_double 0
    ecc_set vio_fault_enable 1
    ecc_read
    puts "Expect: cw_faulty_q = 0a67, syndrome 7, err_single_q 1, data_out_q = a5. LED0 and LED1 on."
}
proc demo3 {} {
    puts "== Demo 3: double-bit fault (indices 6 and 2) on the read path =="
    ecc_set vio_pos_a 6
    ecc_set vio_pos_b 2
    ecc_set vio_fault_double 1
    ecc_set vio_fault_enable 1
    ecc_read
    puts "Expect: cw_faulty_q = 0a63, syndrome 4, err_double_q 1, err_uncorr_q 1, data_valid_q 0. LED2 on."
}
proc demo4 {} {
    puts "== Demo 4: faults off, clean read; stored word must still be intact =="
    ecc_faults_off
    ecc_read
    puts "Expect: cw_stored_q = 0a27, data_out_q = a5, err_none_q 1, data_valid_q 1. LED0 on."
}
puts "ECC demo commands loaded. Run: demo1, demo2, demo3, demo4 (in order). Also: ecc_show, ecc_faults_off, ecc_reset"
