// pynq_z2_ecc_top.v : PYNQ-Z2 top level, ecc_system + VIO + status LEDs
module pynq_z2_ecc_top (
    input  wire       sysclk,      // 125 MHz, pin H16
    output wire [3:0] led          // LD0..LD3
);
    // Controls from the VIO (set from Hardware Manager)
    wire [7:0] vio_data_in;
    wire [3:0] vio_addr, vio_pos_a, vio_pos_b;
    wire       vio_fault_enable, vio_fault_double;
    wire       vio_write_req, vio_read_req, vio_soft_reset;

    // Results from the ECC system
    wire        in_reset, busy, done, read_valid_q;
    wire [7:0]  data_out_q;
    wire [3:0]  syndrome_q;
    wire        err_none_q, err_single_q, err_parity_q, err_double_q, err_uncorr_q;
    wire        data_valid_q, fault_applied_q, fault_cfg_err_q;
    wire [12:0] cw_written_q, cw_stored_q, cw_faulty_q;

    ecc_system u_ecc (
        .clk(sysclk), .soft_reset(vio_soft_reset),
        .write_req(vio_write_req), .read_req(vio_read_req),
        .data_in(vio_data_in), .addr(vio_addr),
        .fault_enable(vio_fault_enable), .fault_double(vio_fault_double),
        .fault_pos_a(vio_pos_a), .fault_pos_b(vio_pos_b),
        .in_reset(in_reset), .busy(busy), .done(done),
        .read_valid_q(read_valid_q), .data_out_q(data_out_q),
        .syndrome_q(syndrome_q), .err_none_q(err_none_q),
        .err_single_q(err_single_q), .err_parity_q(err_parity_q),
        .err_double_q(err_double_q), .err_uncorr_q(err_uncorr_q),
        .data_valid_q(data_valid_q), .fault_applied_q(fault_applied_q),
        .fault_cfg_err_q(fault_cfg_err_q), .cw_written_q(cw_written_q),
        .cw_stored_q(cw_stored_q), .cw_faulty_q(cw_faulty_q)
    );

    vio_ecc u_vio (
        .clk(sysclk),
        .probe_in0(data_out_q),   .probe_in1(syndrome_q),
        .probe_in2(cw_written_q), .probe_in3(cw_stored_q),  .probe_in4(cw_faulty_q),
        .probe_in5(err_none_q),   .probe_in6(err_single_q), .probe_in7(err_parity_q),
        .probe_in8(err_double_q), .probe_in9(err_uncorr_q), .probe_in10(data_valid_q),
        .probe_in11(fault_applied_q), .probe_in12(fault_cfg_err_q),
        .probe_in13(busy),        .probe_in14(read_valid_q), .probe_in15(in_reset),
        .probe_out0(vio_data_in), .probe_out1(vio_addr),
        .probe_out2(vio_pos_a),   .probe_out3(vio_pos_b),
        .probe_out4(vio_fault_enable), .probe_out5(vio_fault_double),
        .probe_out6(vio_write_req),    .probe_out7(vio_read_req),
        .probe_out8(vio_soft_reset)
    );

    // Heartbeat: LD3 blinks about once a second while the design is running
    reg [26:0] hb = 27'd0;
    always @(posedge sysclk) hb <= hb + 1'b1;

    assign led[0] = read_valid_q & data_valid_q;      // LD0: trusted read result
    assign led[1] = err_single_q | err_parity_q;      // LD1: error found and corrected
    assign led[2] = err_double_q | err_uncorr_q;      // LD2: uncorrectable error, data untrusted
    assign led[3] = hb[26];                           // LD3: heartbeat
endmodule
