// ecc_controller.v : sequences write and read, holds the result registers.
// Contains the four datapath blocks: encoder, memory, fault injector, decoder.
module ecc_controller (
    input  wire        clk,
    input  wire        rst,            // synchronous reset (power-on or soft)
    input  wire        write_start,    // one-clock pulse
    input  wire        read_start,     // one-clock pulse
    input  wire [7:0]  data_in,
    input  wire [3:0]  addr,
    input  wire        fault_enable,
    input  wire        fault_double,
    input  wire [3:0]  fault_pos_a,
    input  wire [3:0]  fault_pos_b,
    output wire        busy,
    output wire        done,
    output reg         read_valid_q,
    output reg  [7:0]  data_out_q,
    output reg  [3:0]  syndrome_q,
    output reg         err_none_q, err_single_q, err_parity_q, err_double_q, err_uncorr_q,
    output reg         data_valid_q, fault_applied_q, fault_cfg_err_q,
    output reg  [12:0] cw_written_q, cw_stored_q, cw_faulty_q
);
    localparam S_IDLE = 3'd0, S_WRITE = 3'd1, S_RD_ADDR = 3'd2, S_RD_CAP = 3'd3, S_DONE = 3'd4;
    reg [2:0] state;

    // ---------------- datapath ----------------
    wire [12:0] cw_enc, cw_mem, cw_inj;
    wire        inj_applied, inj_cfg_err;
    wire [7:0]  dec_data;
    wire [3:0]  dec_syn;
    wire        dec_none, dec_par, dec_single, dec_double, dec_invalid, dec_uncorr, dec_valid;

    ecc_encoder enc (.data_in(data_in), .codeword(cw_enc));

    protected_memory mem (.clk(clk), .we(state == S_WRITE), .addr(addr),
                          .wdata(cw_enc), .rdata(cw_mem));

    fault_injector inj (.codeword_in(cw_mem), .fault_enable(fault_enable),
                        .fault_double(fault_double), .pos_a(fault_pos_a), .pos_b(fault_pos_b),
                        .codeword_out(cw_inj), .fault_applied(inj_applied),
                        .fault_cfg_error(inj_cfg_err));

    ecc_decoder dec (.codeword(cw_inj), .data_out(dec_data), .syndrome(dec_syn),
                     .err_none(dec_none), .err_parity(dec_par), .err_single(dec_single),
                     .err_double(dec_double), .err_invalid(dec_invalid),
                     .err_uncorrectable(dec_uncorr), .data_valid(dec_valid));

    // ---------------- control ----------------
    assign busy = (state != S_IDLE);
    assign done = (state == S_DONE);

    always @(posedge clk) begin
        if (rst) begin
            state <= S_IDLE;
            read_valid_q <= 1'b0;  data_out_q <= 8'd0;  syndrome_q <= 4'd0;
            err_none_q <= 1'b0; err_single_q <= 1'b0; err_parity_q <= 1'b0;
            err_double_q <= 1'b0; err_uncorr_q <= 1'b0; data_valid_q <= 1'b0;
            fault_applied_q <= 1'b0; fault_cfg_err_q <= 1'b0;
            cw_written_q <= 13'd0; cw_stored_q <= 13'd0; cw_faulty_q <= 13'd0;
        end else begin
            case (state)
                S_IDLE: begin
                    if (write_start)     state <= S_WRITE;
                    else if (read_start) state <= S_RD_ADDR;
                end
                S_WRITE: begin                       // memory write enable is high this clock
                    cw_written_q <= cw_enc;
                    state <= S_DONE;
                end
                S_RD_ADDR: state <= S_RD_CAP;        // address presented, memory output registers
                S_RD_CAP: begin                      // memory output now valid: capture results
                    cw_stored_q     <= cw_mem;
                    cw_faulty_q     <= cw_inj;
                    fault_applied_q <= inj_applied;
                    fault_cfg_err_q <= inj_cfg_err;
                    data_out_q      <= dec_data;
                    syndrome_q      <= dec_syn;
                    err_none_q      <= dec_none;
                    err_single_q    <= dec_single;
                    err_parity_q    <= dec_par;
                    err_double_q    <= dec_double;
                    err_uncorr_q    <= dec_uncorr;
                    data_valid_q    <= dec_valid;
                    read_valid_q    <= 1'b1;
                    state <= S_DONE;
                end
                S_DONE: state <= S_IDLE;
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
