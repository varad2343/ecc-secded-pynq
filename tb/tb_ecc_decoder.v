`timescale 1ns/1ps
// Testbench for ecc_decoder:
//  1) every one of the 8192 possible 13-bit input words is checked against a reference model
//  2) every data value x every single-bit and double-bit flip is checked end to end
module tb_ecc_decoder;
    reg  [12:0] codeword;
    wire [7:0]  data_out;
    wire [3:0]  syndrome;
    wire err_none, err_parity, err_single, err_double, err_invalid, err_uncorrectable, data_valid;
    integer w, a, b, d, errors, checks;

    reg  [7:0]  enc_in;
    wire [12:0] enc_cw;
    ecc_encoder enc (.data_in(enc_in), .codeword(enc_cw));

    ecc_decoder dut (.codeword(codeword), .data_out(data_out), .syndrome(syndrome),
        .err_none(err_none), .err_parity(err_parity), .err_single(err_single),
        .err_double(err_double), .err_invalid(err_invalid),
        .err_uncorrectable(err_uncorrectable), .data_valid(data_valid));

    // Reference model
    reg [3:0] r_syn; reg r_odd; reg [12:0] r_cw; reg [7:0] r_data;
    reg r_none, r_par, r_single, r_double, r_invalid;
    task reference(input [12:0] cw);
        integer n;
        begin
            r_syn = 4'd0;
            for (n = 1; n <= 12; n = n + 1) if (cw[n-1]) r_syn = r_syn ^ n[3:0];   // XOR of set positions
            r_odd = ^cw;
            r_none    = (r_syn == 0) && !r_odd;
            r_par     = (r_syn == 0) &&  r_odd;
            r_single  = (r_syn != 0) &&  r_odd && (r_syn <= 12);
            r_double  = (r_syn != 0) && !r_odd;
            r_invalid = (r_syn != 0) &&  r_odd && (r_syn >= 13);
            r_cw = cw;
            if (r_single) r_cw[r_syn - 1] = ~r_cw[r_syn - 1];
            r_data = {r_cw[11], r_cw[10], r_cw[9], r_cw[8], r_cw[6], r_cw[5], r_cw[4], r_cw[2]};
        end
    endtask

    task check(input [255:0] name);
        begin
            checks = checks + 1;
            if (syndrome !== r_syn || err_none !== r_none || err_parity !== r_par ||
                err_single !== r_single || err_double !== r_double || err_invalid !== r_invalid ||
                err_uncorrectable !== (r_double | r_invalid) || data_valid !== ~(r_double | r_invalid) ||
                data_out !== r_data) begin
                errors = errors + 1;
                $display("FAIL %0s cw=%h syn=%d", name, codeword, syndrome);
            end
        end
    endtask

    initial begin
        errors = 0; checks = 0;
        // 1) all 8192 words against the reference model
        for (w = 0; w < 8192; w = w + 1) begin
            codeword = w[12:0]; #1; reference(codeword); check("all-words");
        end
        // 2) end to end: encode, damage, decode
        for (d = 0; d < 256; d = d + 1) begin
            enc_in = d[7:0]; #1;
            codeword = enc_cw; #1;
            if (!(err_none && data_out === enc_in && data_valid)) begin errors = errors + 1; $display("FAIL clean d=%h", d); end
            for (a = 0; a < 13; a = a + 1) begin
                codeword = enc_cw ^ (13'd1 << a); #1;
                if (a == 12) begin if (!(err_parity && data_out === enc_in && data_valid)) begin errors = errors + 1; $display("FAIL P0 d=%h", d); end end
                else if (!(err_single && data_out === enc_in && data_valid && syndrome === a + 1)) begin errors = errors + 1; $display("FAIL single d=%h a=%0d", d, a); end
                for (b = a + 1; b < 13; b = b + 1) begin
                    codeword = enc_cw ^ (13'd1 << a) ^ (13'd1 << b); #1;
                    if (!(err_double && err_uncorrectable && !data_valid)) begin errors = errors + 1; $display("FAIL double d=%h a=%0d b=%0d", d, a, b); end
                end
            end
        end
        // your board examples
        codeword = 13'h0A27; #1; $display("0A27 : syndrome=%0d data_out=%h none=%b valid=%b", syndrome, data_out, err_none, data_valid);
        codeword = 13'h0A67; #1; $display("0A67 : syndrome=%0d data_out=%h single=%b valid=%b", syndrome, data_out, err_single, data_valid);
        codeword = 13'h0A63; #1; $display("0A63 : syndrome=%0d data_out=%h double=%b uncorr=%b valid=%b", syndrome, data_out, err_double, err_uncorrectable, data_valid);
        $display("Decoder test done: %0d reference checks + end-to-end sweep, errors = %0d", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end
endmodule
