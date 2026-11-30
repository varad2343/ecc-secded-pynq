// ecc_system.v : power-on reset, request edge detection, and the controller.
module ecc_system (
    input  wire        clk,
    input  wire        soft_reset,
    input  wire        write_req,
    input  wire        read_req,
    input  wire [7:0]  data_in,
    input  wire [3:0]  addr,
    input  wire        fault_enable,
    input  wire        fault_double,
    input  wire [3:0]  fault_pos_a,
    input  wire [3:0]  fault_pos_b,
    output wire        in_reset,
    output wire        busy,
    output wire        done,
    output wire        read_valid_q,
    output wire [7:0]  data_out_q,
    output wire [3:0]  syndrome_q,
    output wire        err_none_q, err_single_q, err_parity_q, err_double_q, err_uncorr_q,
    output wire        data_valid_q, fault_applied_q, fault_cfg_err_q,
    output wire [12:0] cw_written_q, cw_stored_q, cw_faulty_q
);
    // Power-on reset: held for the first 15 clocks after configuration
    reg [3:0] por = 4'd0;
    always @(posedge clk) if (por != 4'hF) por <= por + 4'd1;
    assign in_reset = (por != 4'hF) | soft_reset;

    // Rising-edge detection: one VIO pulse causes exactly one operation
    reg wr_d = 1'b0, rd_d = 1'b0;
    always @(posedge clk) begin wr_d <= write_req; rd_d <= read_req; end
    wire write_start = write_req & ~wr_d;
    wire read_start  = read_req  & ~rd_d;

    ecc_controller ctrl (
        .clk(clk), .rst(in_reset),
        .write_start(write_start), .read_start(read_start),
        .data_in(data_in), .addr(addr),
        .fault_enable(fault_enable), .fault_double(fault_double),
        .fault_pos_a(fault_pos_a), .fault_pos_b(fault_pos_b),
        .busy(busy), .done(done), .read_valid_q(read_valid_q),
        .data_out_q(data_out_q), .syndrome_q(syndrome_q),
        .err_none_q(err_none_q), .err_single_q(err_single_q), .err_parity_q(err_parity_q),
        .err_double_q(err_double_q), .err_uncorr_q(err_uncorr_q), .data_valid_q(data_valid_q),
        .fault_applied_q(fault_applied_q), .fault_cfg_err_q(fault_cfg_err_q),
        .cw_written_q(cw_written_q), .cw_stored_q(cw_stored_q), .cw_faulty_q(cw_faulty_q)
    );
endmodule
