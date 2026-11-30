// Flips chosen bit(s) of the codeword. Used on the READ path only,
// so the stored word in memory is never damaged.
module fault_injector (
    input  wire [12:0] codeword_in,
    input  wire        fault_enable,
    input  wire        fault_double,   // 0: flip pos_a only, 1: flip pos_a and pos_b
    input  wire [3:0]  pos_a,
    input  wire [3:0]  pos_b,
    output wire [12:0] codeword_out,
    output wire        fault_applied,
    output wire        fault_cfg_error
);
    wire a_bad = (pos_a > 4'd12);
    wire b_bad = fault_double & ((pos_b > 4'd12) | (pos_b == pos_a));

    assign fault_cfg_error = fault_enable & (a_bad | b_bad);
    assign fault_applied   = fault_enable & ~fault_cfg_error;

    wire [12:0] mask_a = 13'd1 << pos_a;
    wire [12:0] mask_b = fault_double ? (13'd1 << pos_b) : 13'd0;
    wire [12:0] fault_mask = fault_applied ? (mask_a | mask_b) : 13'd0;

    assign codeword_out = codeword_in ^ fault_mask;   // XOR flips the chosen bits
endmodule
