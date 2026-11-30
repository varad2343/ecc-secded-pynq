`timescale 1ns/1ps
module tb_protected_memory;
    reg clk = 0; always #4 clk = ~clk;
    reg we; reg [3:0] addr; reg [12:0] wdata; wire [12:0] rdata;
    integer err = 0;
    protected_memory m (.clk(clk), .we(we), .addr(addr), .wdata(wdata), .rdata(rdata));
    initial begin
        we = 0; addr = 3; wdata = 0;
        @(posedge clk); #1; if (rdata !== 13'd0) err = err + 1;        // zero init
        we = 1; wdata = 13'h0A27; @(posedge clk); #1;                   // write; read-first gives old value
        if (rdata !== 13'd0) err = err + 1;
        we = 0; @(posedge clk); #1; if (rdata !== 13'h0A27) err = err + 1;
        addr = 4; @(posedge clk); #1; if (rdata !== 13'd0) err = err + 1;
        if (err == 0) $display("PASS memory"); else $display("FAIL memory err=%0d", err);
        $finish;
    end
endmodule
