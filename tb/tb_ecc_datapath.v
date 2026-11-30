`timescale 1ns/1ps
module tb_ecc_datapath;
    reg  [7:0]  d;
    wire [12:0] cw, cw_f, cw_x;
    wire [7:0]  dout;
    wire [3:0]  syn;
    wire en, ep, es, ed, ei, eu, dv;
    reg  [12:0] inj;
    reg  fe, fd; reg [3:0] pa, pb;
    wire fa, fce;

    ecc_encoder enc (.data_in(d), .codeword(cw));
    fault_injector inj_u (.codeword_in(cw), .fault_enable(fe), .fault_double(fd),
        .pos_a(pa), .pos_b(pb), .codeword_out(cw_f), .fault_applied(fa), .fault_cfg_error(fce));
    ecc_decoder dec (.codeword(inj), .data_out(dout), .syndrome(syn), .err_none(en),
        .err_parity(ep), .err_single(es), .err_double(ed), .err_invalid(ei),
        .err_uncorrectable(eu), .data_valid(dv));

    integer errors = 0, checks = 0, a, b, k;
    task chk(input cond, input [255:0] name);
        begin checks = checks + 1; if (!cond) begin errors = errors + 1; $display("FAIL: %0s d=%h inj=%h", name, d, inj); end end
    endtask

    initial begin
        fe = 0; fd = 0; pa = 0; pb = 1;
        // worked example from the board
        d = 8'hA5; #1; inj = cw; #1;
        chk(cw == 13'h0A27, "A5 encodes to 0A27");
        inj = cw ^ (13'd1 << 6); #1;
        chk(inj == 13'h0A67 && syn == 4'd7 && es && dout == 8'hA5, "A5 single fault idx6");
        inj = cw ^ (13'd1 << 6) ^ (13'd1 << 2); #1;
        chk(inj == 13'h0A63 && syn == 4'd4 && ed && eu && !dv && dout == 8'hAC, "A5 double fault idx6+2");

        for (k = 0; k < 256; k = k + 1) begin
            d = k; #1;
            inj = cw; #1;
            chk(en && !ep && !es && !ed && !ei && dv && dout == d && syn == 0, "clean");
            for (a = 0; a < 13; a = a + 1) begin
                inj = cw ^ (13'd1 << a); #1;
                if (a == 12) chk(ep && dv && dout == d && syn == 0, "P0-only flip");
                else         chk(es && dv && dout == d && syn == a + 1, "single corrected");
                for (b = a + 1; b < 13; b = b + 1) begin
                    inj = cw ^ (13'd1 << a) ^ (13'd1 << b); #1;
                    chk(ed && eu && !dv && !es, "double detected");
                end
            end
            // injector module itself: single and double on the read path
            fe = 1; fd = 0; pa = k % 13; #1; inj = cw_f; #1;
            chk(fa && !fce && dout == d && dv, "injector single + decode");
            fd = 1; pb = (k + 5) % 13; if (pb == pa) pb = (pb + 1) % 13; #1; inj = cw_f; #1;
            chk(fa && !fce && eu && !dv, "injector double + decode");
            fe = 1; fd = 0; pa = 4'd13; #1;
            chk(fce && !fa && cw_f == cw, "injector rejects invalid position");
            fe = 0; #1; chk(cw_f == cw && !fa, "injector disabled");
        end
        $display("checks=%0d errors=%0d", checks, errors);
        if (errors == 0) $display("PASS"); else $display("FAIL");
        $finish;
    end
endmodule
