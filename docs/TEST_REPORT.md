# TEST_REPORT.md — Simulation and implementation results

Tool: Vivado 2024.2 (build 5239630), Vivado Simulator, behavioural simulation. Date of runs: 16-11-2026.
All testbenches are self-checking (they compare against expected values and print a PASS/FAIL summary).

## 1. Simulation results (all PASS, 0 errors reported)

| Testbench | Reported checks | Note |
|---|---:|---|
| tb_ecc_encoder | 260 | TESTS 260, ERRORS 0, PASS |
| tb_ecc_decoder | 23,552 | 256 clean + 3,328 single-bit (256 x 13) + 19,968 double-bit (256 x 78) |
| tb_fault_injector | 4,494 | PASS |
| tb_ecc_datapath | 46,848 | PASS |
| tb_protected_memory | 61 | PASS |
| tb_ecc_controller | 1,493 | PASS |
| tb_ecc_system | 11 | PASS |
| Total | 76,719 | sum of the reported counts |

The decoder test is exhaustive for clean words, every single-bit error, and every double-bit error over all 256 data values.

Not done: post-synthesis or post-implementation (timing) simulation. All simulation is behavioural.

## 2. Implementation results (routed design, `reports/`)

Device xc7z020clg400-1. Source files: `utilization_impl.rpt`, `timing_summary_impl.rpt`, `drc_impl.rpt` (generated 16-11-2026).

### Utilization

| Resource | Used | Available | % |
|---|---:|---:|---:|
| Slice LUTs | 688 (664 logic + 24 distributed RAM) | 53,200 | 1.29 |
| Slice registers (FF) | 1,368 | 106,400 | 1.29 |
| Block RAM | 1 x RAMB18 (0.5 tile) | 140 tiles | 0.36 |
| DSP | 0 | 220 | 0 |
| Bonded IOB | 5 | 125 | 4.00 |
| BUFG | 2 | 32 | 6.25 |
| BSCANE2 | 1 | 4 | 25.00 |

- The protected memory is real block RAM (the critical path starts at `u_ecc/ctrl/mem/mem_reg`, a RAMB18E1). The 24 distributed-RAM LUTs belong to the debug IP FIFOs.
- The split of LUT/FF count between the ECC logic and the VIO/debug hub was NOT measured (no hierarchical utilization report was run). Most of the flip-flops are probably the debug IP; this is unconfirmed.

### Timing (125 MHz, `sys_clk_pin`, period 8.000 ns)

| Metric | Value |
|---|---|
| WNS (setup) | +1.098 ns (STATS.WNS 1.097860) |
| TNS | 0.000 ns |
| WHS (hold, whole design) | +0.028 ns (STATS.WHS 0.027585), in the debug TCK domain |
| Hold on sys_clk_pin | +0.040 ns |
| THS | 0.000 ns |
| WPWS (pulse width) | +2.750 ns |
| Failing endpoints | 0 |

Vivado states: "All user specified timing constraints are met."

Critical path (sys_clk_pin): `mem_reg` (RAMB18E1, CLKARDCLK) through 3 x LUT6 to `err_single_q_reg/D`. Data path 6.665 ns (logic 2.826 ns, route 3.839 ns), of which the BRAM clock-to-output is 2.454 ns.

Estimated maximum clock: about 145 MHz (8 ns minus 1.098 ns slack is about 6.9 ns). This is arithmetic only; the design was not built or run at that clock.

Debug hub clock: TCK 33 ns (30.3 MHz), worst setup slack +25.761 ns.

### DRC: 0 errors, 5 warnings

| Rule | Count | Meaning here |
|---|---:|---|
| PDCN-1569 | 3 | LUT equation term check, inside `dbg_hub` (Xilinx debug IP) |
| RTSTAT-10 | 1 | 19 nets with no routable loads, inside `dbg_hub` |
| ZPS7-1 | 1 | PS7 block required; the design is PL-only and takes its clock from the H16 oscillator |

### Methodology warnings (from the timing report)

- TIMING-18 (4): no output delay on the 4 LED outputs (expected; LEDs are not timing-critical I/O)
- SYNTH-4 / SYNTH-6 (1 each): the 16-word block RAM is shallow
- LUTAR-1 (4): LUT drives an async reset; origin not traced in this session

## 3. Hardware results

See HARDWARE_VALIDATION.md.
