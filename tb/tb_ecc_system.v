`timescale 1ns/1ps
// System test: repeats the four board demos (A5 at address 3) through ecc_system.
module tb_ecc_system;
    reg clk = 0; always #4 clk = ~clk;                // 125 MHz
    reg soft_reset = 0, write_req = 0, read_req = 0, fault_enable = 0, fault_double = 0;
    reg [7:0] data_in = 0; reg [3:0] addr = 0, pos_a = 0, pos_b = 0;
    wire in_reset, busy, done, read_valid_q, data_valid_q, fault_applied_q, fault_cfg_err_q;
    wire [7:0] data_out_q; wire [3:0] syndrome_q;
    wire err_none_q, err_single_q, err_parity_q, err_double_q, err_uncorr_q;
    wire [12:0] cw_written_q, cw_stored_q, cw_faulty_q;
    integer errors = 0, checks = 0;

    ecc_system dut (.clk(clk), .soft_reset(soft_reset), .write_req(write_req), .read_req(read_req),
        .data_in(data_in), .addr(addr), .fault_enable(fault_enable), .fault_double(fault_double),
        .fault_pos_a(pos_a), .fault_pos_b(pos_b), .in_reset(in_reset), .busy(busy), .done(done),
        .read_valid_q(read_valid_q), .data_out_q(data_out_q), .syndrome_q(syndrome_q),
        .err_none_q(err_none_q), .err_single_q(err_single_q), .err_parity_q(err_parity_q),
        .err_double_q(err_double_q), .err_uncorr_q(err_uncorr_q), .data_valid_q(data_valid_q),
        .fault_applied_q(fault_applied_q), .fault_cfg_err_q(fault_cfg_err_q),
        .cw_written_q(cw_written_q), .cw_stored_q(cw_stored_q), .cw_faulty_q(cw_faulty_q));

    // LED logic exactly as in pynq_z2_ecc_top
    wire led0 = read_valid_q & data_valid_q;
    wire led1 = err_single_q | err_parity_q;
    wire led2 = err_double_q | err_uncorr_q;

    task chk(input c, input [255:0] n); begin checks = checks + 1;
        if (!c) begin errors = errors + 1; $display("FAIL: %0s", n); end end endtask
    task pulse_write; begin write_req = 1; repeat (2) @(posedge clk); write_req = 0; repeat (6) @(posedge clk); end endtask
    task pulse_read;  begin read_req  = 1; repeat (2) @(posedge clk); read_req  = 0; repeat (6) @(posedge clk); end endtask

    initial begin
        repeat (30) @(posedge clk);                                  // power-on reset finishes
        chk(!in_reset, "power-on reset released");
        // Demo 1: write A5 to address 3, read back clean
        data_in = 8'hA5; addr = 4'd3; fault_enable = 0; fault_double = 0;
        pulse_write; pulse_read;
        chk(cw_written_q == 13'h0A27 && cw_stored_q == 13'h0A27 && cw_faulty_q == 13'h0A27, "demo1 codewords 0A27");
        chk(data_out_q == 8'hA5 && syndrome_q == 0 && err_none_q && data_valid_q && read_valid_q, "demo1 data A5, no error");
        chk(led0 && !led1 && !led2, "demo1 LED0 only");
        // Demo 2: single fault at index 6
        pos_a = 4'd6; fault_enable = 1; pulse_read;
        chk(cw_faulty_q == 13'h0A67 && syndrome_q == 4'd7 && err_single_q && data_out_q == 8'hA5 && data_valid_q && fault_applied_q, "demo2 single corrected");
        chk(led0 && led1 && !led2, "demo2 LED0 and LED1");
        // Demo 3: double fault at indices 6 and 2
        pos_b = 4'd2; fault_double = 1; pulse_read;
        chk(cw_faulty_q == 13'h0A63 && syndrome_q == 4'd4 && err_double_q && err_uncorr_q && !data_valid_q && data_out_q == 8'hAC, "demo3 double detected");
        chk(!led0 && !led1 && led2, "demo3 LED2 only");
        // Demo 4: faults off, clean read, stored word intact
        fault_enable = 0; fault_double = 0; pulse_read;
        chk(cw_stored_q == 13'h0A27 && data_out_q == 8'hA5 && err_none_q && led0 && !led1 && !led2, "demo4 clean again");
        // Invalid fault position is rejected
        pos_a = 4'd14; fault_enable = 1; pulse_read;
        chk(fault_cfg_err_q && !fault_applied_q && cw_faulty_q == 13'h0A27, "invalid position injects nothing");
        fault_enable = 0;
        // Soft reset clears results (LED0 off) but keeps memory
        soft_reset = 1; repeat (3) @(posedge clk); soft_reset = 0; repeat (3) @(posedge clk);
        chk(!read_valid_q && !led0, "soft reset clears result registers");
        pulse_read;
        chk(data_out_q == 8'hA5 && led0, "memory content survives soft reset");
        // Unwritten address reads as zero word, no error
        addr = 4'd9; pulse_read;
        chk(cw_stored_q == 0 && err_none_q && data_out_q == 8'h00, "unwritten address is a valid zero word");
        $display("system checks=%0d errors=%0d", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end
endmodule
