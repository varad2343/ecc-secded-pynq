// Extended Hamming (13,8) SEC-DED encoder, even parity.
// codeword[N-1] holds Hamming position N:
//   idx0=P1 idx1=P2 idx2=D0 idx3=P4 idx4=D1 idx5=D2 idx6=D3
//   idx7=P8 idx8=D4 idx9=D5 idx10=D6 idx11=D7 idx12=P0 (overall parity)
module ecc_encoder (
    input  wire [7:0]  data_in,
    output wire [12:0] codeword
);
    wire p1 = data_in[0] ^ data_in[1] ^ data_in[3] ^ data_in[4] ^ data_in[6];
    wire p2 = data_in[0] ^ data_in[2] ^ data_in[3] ^ data_in[5] ^ data_in[6];
    wire p4 = data_in[1] ^ data_in[2] ^ data_in[3] ^ data_in[7];
    wire p8 = data_in[4] ^ data_in[5] ^ data_in[6] ^ data_in[7];

    wire [11:0] cw12 = { data_in[7], data_in[6], data_in[5], data_in[4], p8,
                         data_in[3], data_in[2], data_in[1], p4,
                         data_in[0], p2, p1 };

    wire p0 = ^cw12;                    // makes the whole 13-bit word even parity
    assign codeword = { p0, cw12 };
endmodule
