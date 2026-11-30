// 16 x 13-bit memory (infers block RAM): synchronous read, read-first, zero init.
module protected_memory (
    input  wire        clk,
    input  wire        we,
    input  wire [3:0]  addr,
    input  wire [12:0] wdata,
    output reg  [12:0] rdata
);
    reg [12:0] mem [0:15];
    integer i;
    initial for (i = 0; i < 16; i = i + 1) mem[i] = 13'd0;   // zero word is a valid codeword

    always @(posedge clk) begin
        rdata <= mem[addr];            // read-first: returns old value
        if (we) mem[addr] <= wdata;
    end
endmodule
