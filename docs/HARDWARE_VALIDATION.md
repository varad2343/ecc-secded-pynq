# HARDWARE_VALIDATION.md — PYNQ-Z2 on-board results

Date: 16-11-2026, about 15:41 to 15:49 IST. Board: PYNQ-Z2 (xc7z020), JTAG device ID code 23727093.
Bitstream: `hw_results/pynq_z2_ecc_top.bit` (4,045,675 bytes). Probes file: `hw_results/pynq_z2_ecc_top.ltx`.
Control method: Vivado Hardware Manager VIO (`hw_vio_1`) over JTAG, plus the onboard LEDs. No extra hardware.

Programming log: `End of startup status: HIGH`, then "programmed with a design that has 1 VIO core(s)".

## 1. Procedure

Outputs are set with `set_property OUTPUT_VALUE ...` and `commit_hw_vio` on the VIO probes. A write or read is requested by setting `vio_write_req` / `vio_read_req` to 1 and back to 0 (the design reacts to the rising edge). Inputs are read with `refresh_hw_vio` and `get_property INPUT_VALUE`.

Example (single-bit fault read):

```
set v [get_hw_vios -of_objects [get_hw_devices xc7z020_1] -filter {CELL_NAME=~"u_vio"}]
foreach {n val} {vio_pos_a 6 vio_fault_double 0 vio_fault_enable 1} {set_property OUTPUT_VALUE $val [get_hw_probes $n -of_objects $v]; commit_hw_vio [get_hw_probes $n -of_objects $v]}
foreach val {1 0} {set_property OUTPUT_VALUE $val [get_hw_probes vio_read_req -of_objects $v]; commit_hw_vio [get_hw_probes vio_read_req -of_objects $v]}
refresh_hw_vio $v
```

Test data: write 0xA5 to address 3 (codeword 0x0A27), then read it back with different fault settings.

## 2. Results (values as printed by Vivado)

| Probe | 1 Normal | 2 Single-bit fault | 3 Double-bit fault | 4 Clean read after faults |
|---|---|---|---|---|
| Setting | no fault | pos_a = 6 | pos_a = 6, pos_b = 2, double | fault_enable = 0 |
| cw_written_q | 0a27 | 0a27 | 0a27 | 0a27 |
| cw_stored_q | 0a27 | 0a27 | 0a27 | 0a27 |
| cw_faulty_q | 0a27 | 0a67 | 0a63 | 0a27 |
| data_out_q | a5 | a5 | ac | a5 |
| syndrome_q | 0 | 7 | 4 | 0 |
| err_none_q | 1 | 0 | 0 | 1 |
| err_single_q | 0 | 1 | 0 | 0 |
| err_parity_q | 0 | 0 | 0 | 0 |
| err_double_q | 0 | 0 | 1 | 0 |
| err_uncorr_q | 0 | 0 | 1 | 0 |
| data_valid_q | 1 | 1 | 0 | 1 |
| read_valid_q | 1 | 1 | 1 | 1 |
| fault_applied_q | 0 | 1 | 1 | 0 |
| fault_cfg_err_q | 0 | 0 | 0 | 0 |
| busy / in_reset | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |

### LED observations (reported by the operator)

| Demo | LED0 | LED1 | LED2 | LED3 |
|---|---|---|---|---|
| 1 Normal | on | not recorded | not recorded | not recorded |
| 2 Single-bit fault | on | on | off | blinking |
| 3 Double-bit fault | off | off | on | blinking |
| 4 Clean read | on | not recorded | not recorded | blinking |

## 3. Interpretation

- Demo 1: the codeword written, stored and read are identical and the data returns unchanged.
- Demo 2: one bit flipped on the read path (0a27 to 0a67); the syndrome 7 identifies position 7 (D3); data is corrected back to a5; the stored word is unchanged.
- Demo 3: two bits flipped (0a27 to 0a63); syndrome 4 (7 XOR 3) with even overall parity is flagged as a double error. `err_uncorr_q` is also 1 by design (`err_uncorrectable = err_double | err_invalid`), `data_valid_q` is 0, and `data_out_q` = ac is the raw uncorrected data (A5 with D3 and D0 flipped).
- Demo 4: after both faults, with injection off, the stored word is still 0a27 and the read is clean. The fault injector only affects the read path.

## 4. Limits of this evidence

- One data value (A5) and one address (3) were tested on hardware; exhaustive checks were done in simulation only.
- Evidence is the Tcl console output and operator LED observations from the session. Screenshots or photos of the board were not archived.
- The 3-bit and beyond cases, and an invalid fault request (`fault_cfg_err_q`), were not exercised on the board.
- Board pin use: only sysclk and the 4 LEDs.
