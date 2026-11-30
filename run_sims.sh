#!/bin/sh
# Runs all included testbenches with Icarus Verilog (iverilog + vvp).
set -e
R="rtl/ecc_encoder.v rtl/ecc_decoder.v rtl/fault_injector.v rtl/protected_memory.v rtl/ecc_controller.v rtl/ecc_system.v"
for t in tb_ecc_encoder:"rtl/ecc_encoder.v" tb_ecc_decoder:"rtl/ecc_encoder.v rtl/ecc_decoder.v" tb_ecc_datapath:"rtl/ecc_encoder.v rtl/ecc_decoder.v rtl/fault_injector.v" tb_protected_memory:"rtl/protected_memory.v" tb_ecc_system:"$R"; do
  n=${t%%:*}; f=${t#*:}
  iverilog -g2005 -s $n -o /tmp/$n.out $f tb/$n.v && echo "== $n" && vvp /tmp/$n.out | tail -3
done
