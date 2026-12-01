# SEC-DED ECC Memory with Fault Injection on PYNQ-Z2

![ecc-secded-pynq technical overview](docs/figure.jpg)

A memory that corrects single-bit errors and detects double-bit errors, with real-time fault injection, written in Verilog for the PYNQ-Z2 (xc7z020).

Digital IC Design course project, 2026-27, E&TC, Vishwakarma Institute of Technology, Pune.
**Team:** Varad Bhoir, Ubaid Tukdi, Sammyag Solanki. **Guide:** Prof. Ketan Raut.

## Folders
| Path | Contents |
|---|---|
| `rtl/` | Encoder, decoder, fault injector, memory, controller, system and board top |
| `tb/` | Self-checking testbenches |
| `constraints/`, `scripts/` | Pin constraints and Vivado Tcl helpers |
| `docs/` | Architecture, code mapping, test report, hardware validation |

## Simulate
Needs Icarus Verilog.
```bash
sh run_sims.sh
```

## Results reported by the team (Vivado 2024.2, 16-11-2026)
688 LUTs, 1,368 flip-flops, 1 block RAM, timing met at 125 MHz (WNS +1.098 ns). On the board, a single-bit fault was corrected and a double-bit fault detected. Details in [docs](docs/).

The five testbenches in this repository are the submitted versions. The documents' totals (7 testbenches, 76,719 checks) come from the team's larger set, which is not all included. The bitstream is not included; rebuild it in Vivado with the `vio_ecc` VIO core (16 inputs, 9 outputs). The Tcl scripts were not re-run before publishing.
