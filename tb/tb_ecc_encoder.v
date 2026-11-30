`timescale 1ns/1ps
// Testbench for ecc_encoder: checks all 256 data values against an independent reference.
module tb_ecc_encoder;
    reg  [7:0]  data_in;
    wire [12:0] codeword;
    integer i, k, n, errors;
    reg  [12:0] expected;
    reg  [3:0]  pos;

    ecc_encoder dut (.data_in(data_in), .codeword(codeword));

    // Reference model: place data at non-power-of-2 positions, then compute each
    // check bit as the XOR of all positions whose binary number has that bit set.
    task make_expected(input [7:0] d, output [12:0] cw);
        integer p, di, kk, nn;
        reg [13:1] w;                       // w[N] = Hamming position N
        reg        par;
        begin
            w = 13'd0; di = 0;
            for (p = 1; p <= 12; p = p + 1)
                if ((p & (p - 1)) != 0) begin w[p] = d[di]; di = di + 1; end   // data positions
            for (kk = 0; kk < 4; kk = kk + 1) begin                           // check bits 1,2,4,8
                par = 1'b0;
                for (nn = 1; nn <= 12; nn = nn + 1)
                    if ((nn >> kk) & 1) par = par ^ w[nn];
                w[1 << kk] = par;
            end
            par = ^w[12:1];                                                    // overall parity P0
            cw = {par, w[12:1]};
        end
    endtask

    initial begin
        errors = 0;
        for (i = 0; i < 256; i = i + 1) begin
            data_in = i[7:0]; #1;
            make_expected(data_in, expected);
            if (codeword !== expected) begin
                errors = errors + 1;
                $display("FAIL data=%h got=%h expected=%h", data_in, codeword, expected);
            end
            if (^codeword !== 1'b0) begin                  // every codeword must have even parity
                errors = errors + 1; $display("FAIL parity data=%h", data_in);
            end
        end
        data_in = 8'hA5; #1;
        $display("A5 -> %h (expected 0A27)", codeword);
        if (codeword !== 13'h0A27) errors = errors + 1;
        data_in = 8'h00; #1; $display("00 -> %h", codeword);
        data_in = 8'hFF; #1; $display("FF -> %h", codeword);
        $display("Encoder test done: 256 values, errors = %0d", errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end
endmodule
