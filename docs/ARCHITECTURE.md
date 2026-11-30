# ARCHITECTURE.md — SEC-DED ECC Memory Protection Engine

Board: PYNQ-Z2 (xc7z020clg400-1). Tool: Vivado 2024.2. Language: Verilog.
Clock: 125 MHz PL oscillator on pin H16. The same verified RTL is used in simulation and on hardware.

## 1. Block diagram

```
 laptop (Vivado Hardware Manager, JTAG)
        |  VIO: data_in, addr, pos_a, pos_b, fault_enable, fault_double,
        |       write_req, read_req, soft_reset   (outputs to design)
        |       results / flags (inputs from design)
        v
 +--------------------------- pynq_z2_ecc_top ---------------------------+
 |  vio_ecc  <-->  ecc_system                                            |
 |                  - power-on reset (4-bit counter) + soft_reset        |
 |                  - rising-edge detect on write_req / read_req         |
 |                  +---------------- ecc_controller (FSM) ----------+   |
 |                  | data_in -> ecc_encoder -> protected_memory      |   |
 |                  |   (16 x 13, block RAM)                          |   |
 |                  | memory -> fault_injector -> ecc_decoder -> data |   |
 |                  +-------------------------------------------------+   |
 |  heartbeat counter, LED logic                                         |
 +-----------------------------------------------------------------------+
```

Fault injection is on the READ path only: `codeword_out = codeword_in ^ fault_mask`. The stored word is never modified.

## 2. Modules (rtl/)

| File | Role |
|---|---|
| ecc_encoder.v | 8-bit data to 13-bit extended Hamming codeword |
| ecc_decoder.v | syndrome, overall parity, correct/flag, 8-bit data out |
| fault_injector.v | XOR mask on read path: single or double fault, positions 0..12; invalid request injects nothing and raises `fault_cfg_error` |
| protected_memory.v | 16 x 13 RAM, synchronous read, read-first, initialised to zero, not reset (`ram_style = "block"`) |
| ecc_controller.v | FSM: S_IDLE, S_WRITE, S_RD_ADDR, S_RD_CAP, S_DONE; captures results into registers; ignores starts while busy |
| ecc_system.v | power-on reset, soft reset, edge detection of request levels |
| pynq_z2_ecc_top.v | top level: VIO, heartbeat, LEDs |

Memory read takes one cycle, so the controller waits one cycle (S_RD_ADDR, then S_RD_CAP) before capturing. A reset clears result registers but not memory contents.

## 3. Fault injector rules

- Position index 0..12 (Hamming position = index + 1; index 12 is P0).
- Double mode requires two different valid positions.
- If an index is above 12, or both positions are the same in double mode, no fault is applied and `fault_cfg_error` is raised.
- Settings are read live at the capture clock.

## 4. Interfaces

### VIO outputs (laptop to design). Names as shown in the Hardware Manager panel

| Panel name | Width | Function |
|---|---|---|
| vio_data_in | 8 | data to write |
| vio_addr | 4 | memory address 0..15 |
| vio_pos_a | 4 | first fault position index |
| vio_pos_b | 4 | second fault position index |
| vio_fault_enable | 1 | turn fault injection on |
| vio_fault_double | 1 | 0 = single, 1 = double |
| vio_write_req | 1 | write on 0 to 1 edge |
| vio_read_req | 1 | read on 0 to 1 edge |
| vio_soft_reset | 1 | synchronous reset |

### VIO inputs (design to laptop)

data_out_q (8), syndrome_q (4), cw_written_q (13), cw_stored_q (13), cw_faulty_q (13), err_none_q, err_single_q, err_parity_q, err_double_q, err_uncorr_q, data_valid_q, fault_applied_q, fault_cfg_err_q, busy, read_valid_q, in_reset.

The VIO runs on the same 125 MHz clock as the design (no clock-domain crossing). `dbg_hub` is added automatically.

## 5. Board I/O (constraints/pynq_z2_ecc.xdc)

| Signal | Pin | Standard |
|---|---|---|
| sysclk | H16 | LVCMOS33, 8.00 ns clock |
| led[0] | R14 | LVCMOS33 |
| led[1] | P14 | LVCMOS33 |
| led[2] | N16 | LVCMOS33 |
| led[3] | M14 | LVCMOS33 |

These pins were proven on the board with the earlier LED test.

LED meaning:

- LED0: `read_valid_q & data_valid_q` (good read)
- LED1: `err_single_q | err_parity_q` (a correctable error was fixed)
- LED2: `err_double_q | err_uncorr_q` (uncorrectable error, data untrusted)
- LED3: heartbeat, `hb[26]` of a 27-bit counter. By design this is 2^27 cycles per full blink at 125 MHz, about 1.07 s.

Not used: switches, buttons, RGB LEDs, UART (the USB-UART connects to the PS, not the PL).

## 6. Resets

Power-on reset: 4-bit counter holds the design in reset for the first cycles after configuration. `soft_reset` (VIO) adds a synchronous active-high reset. The board PROG and SRST buttons are hardware resets, not logic resets.

## 7. Build flow

Vivado project: `vivado_proj/vivado_proj.xpr`. Sources are linked, not copied. VIO IP: `vio_ecc` (16 probe inputs, 9 probe outputs). Outputs: bitstream `pynq_z2_ecc_top.bit` and probes file `pynq_z2_ecc_top.ltx` (copies in `hw_results/`).
