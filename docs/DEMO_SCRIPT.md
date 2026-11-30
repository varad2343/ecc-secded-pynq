# ECC Demo Script (record this)

Run first, once, in the Vivado Tcl Console after programming the board:

```
set v [get_hw_vios -of_objects [get_hw_devices xc7z020_1] -filter {CELL_NAME=~"u_vio"}]
```

Optional, after any step, to print the numbers on screen:

```
refresh_hw_vio $v
foreach p {cw_written_q cw_stored_q cw_faulty_q data_out_q syndrome_q err_single_q err_double_q err_uncorr_q data_valid_q} {puts "$p = [get_property INPUT_VALUE [get_hw_probes $p -of_objects $v]]"}
```

Do a dry run first without recording. Step 1 (soft reset) has never been observed on the board.

## 1. Reset, so the LEDs start clean
Say: "This clears the result registers."

```
foreach val {1 0} {set_property OUTPUT_VALUE $val [get_hw_probes vio_soft_reset -of_objects $v]; commit_hw_vio [get_hw_probes vio_soft_reset -of_objects $v]}
```

LED0 should go off. If it does not, skip this step and start from step 2.

## 2. Write 0xA5 and read it back normally
Say: "The data is encoded to 13 bits, stored, then decoded. No faults."

```
foreach {n val} {vio_data_in A5 vio_addr 3 vio_fault_enable 0 vio_fault_double 0} {set_property OUTPUT_VALUE $val [get_hw_probes $n -of_objects $v]; commit_hw_vio [get_hw_probes $n -of_objects $v]}
foreach val {1 0} {set_property OUTPUT_VALUE $val [get_hw_probes vio_write_req -of_objects $v]; commit_hw_vio [get_hw_probes vio_write_req -of_objects $v]}
foreach val {1 0} {set_property OUTPUT_VALUE $val [get_hw_probes vio_read_req -of_objects $v]; commit_hw_vio [get_hw_probes vio_read_req -of_objects $v]}
```

LED0 lights. Expect cw_stored_q = 0a27, data_out_q = a5.

## 3. Single-bit fault
Say: "I flip one bit on the read path. The decoder finds and fixes it."

```
foreach {n val} {vio_pos_a 6 vio_fault_enable 1} {set_property OUTPUT_VALUE $val [get_hw_probes $n -of_objects $v]; commit_hw_vio [get_hw_probes $n -of_objects $v]}
foreach val {1 0} {set_property OUTPUT_VALUE $val [get_hw_probes vio_read_req -of_objects $v]; commit_hw_vio [get_hw_probes vio_read_req -of_objects $v]}
```

LED0 and LED1 are on. Expect cw_faulty_q = 0a67, syndrome_q = 7, data_out_q = a5.

## 4. Double-bit fault
Say: "Two bits flipped. It can't fix this, but it knows."

```
foreach {n val} {vio_pos_b 2 vio_fault_double 1} {set_property OUTPUT_VALUE $val [get_hw_probes $n -of_objects $v]; commit_hw_vio [get_hw_probes $n -of_objects $v]}
foreach val {1 0} {set_property OUTPUT_VALUE $val [get_hw_probes vio_read_req -of_objects $v]; commit_hw_vio [get_hw_probes vio_read_req -of_objects $v]}
```

LED2 is on, LED0 and LED1 are off. Expect cw_faulty_q = 0a63, syndrome_q = 4, data_out_q = ac, data_valid_q = 0.

## 5. Fault off, clean read
Say: "The faults only hit the read path, so the stored data is fine."

```
foreach {n val} {vio_fault_enable 0 vio_fault_double 0} {set_property OUTPUT_VALUE $val [get_hw_probes $n -of_objects $v]; commit_hw_vio [get_hw_probes $n -of_objects $v]}
foreach val {1 0} {set_property OUTPUT_VALUE $val [get_hw_probes vio_read_req -of_objects $v]; commit_hw_vio [get_hw_probes vio_read_req -of_objects $v]}
```

LED0 is on again. Expect cw_stored_q = 0a27, data_out_q = a5.

LED3 blinks about once a second throughout.
