// SEC-DED decoder: computes syndrome, classifies the error, corrects 1 bit.
module ecc_decoder (
    input  wire [12:0] codeword,
    output wire [7:0]  data_out,          // corrected data (raw data if uncorrectable)
    output wire [3:0]  syndrome,
    output wire        err_none,
    output wire        err_parity,        // only P0 flipped, data fine
    output wire        err_single,        // single-bit error, corrected
    output wire        err_double,        // two-bit error, detected only
    output wire        err_invalid,       // impossible syndrome 13..15
    output wire        err_uncorrectable, // err_double | err_invalid
    output wire        data_valid         // ~err_uncorrectable
);
    // Syndrome: each bit checks one group of codeword indices
    wire s0 = codeword[0] ^ codeword[2] ^ codeword[4] ^ codeword[6]  ^ codeword[8]  ^ codeword[10];
    wire s1 = codeword[1] ^ codeword[2] ^ codeword[5] ^ codeword[6]  ^ codeword[9]  ^ codeword[10];
    wire s2 = codeword[3] ^ codeword[4] ^ codeword[5] ^ codeword[6]  ^ codeword[11];
    wire s3 = codeword[7] ^ codeword[8] ^ codeword[9] ^ codeword[10] ^ codeword[11];
    assign syndrome = {s3, s2, s1, s0};

    wire overall_odd = ^codeword;         // parity of all 13 bits
    wire syn_zero    = (syndrome == 4'd0);

    assign err_none    =  syn_zero & ~overall_odd;
    assign err_parity  =  syn_zero &  overall_odd;
    assign err_single  = ~syn_zero &  overall_odd & (syndrome <= 4'd12);
    assign err_double  = ~syn_zero & ~overall_odd;
    assign err_invalid = ~syn_zero &  overall_odd & (syndrome >= 4'd13);
    assign err_uncorrectable = err_double | err_invalid;
    assign data_valid  = ~err_uncorrectable;

    // Correction: one-hot mask at index (syndrome-1), only for a single error
    wire [12:0] flip      = err_single ? (13'd1 << (syndrome - 4'd1)) : 13'd0;
    wire [12:0] corrected = codeword ^ flip;

    // Extract D0..D7 from indices 2,4,5,6,8,9,10,11
    assign data_out = { corrected[11], corrected[10], corrected[9], corrected[8],
                        corrected[6],  corrected[5],  corrected[4], corrected[2] };
endmodule
