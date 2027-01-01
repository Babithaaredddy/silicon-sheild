`timescale 1ns / 1ps
// Extended Hamming (13,8), even parity.
// Positions 1,2,4,8 are Hamming parity. Position 13 is overall parity.
// Position n appears at codeword[n-1]. Continuous assignments ensure that
// the combinational outputs settle at startup even for a constant zero input.
module ecc_encoder (
    input  wire [7:0]  data_in,
    output wire [12:0] codeword
);
    // Place the eight data bits in non-power-of-two positions.
    assign codeword[2]  = data_in[0]; // position 3
    assign codeword[4]  = data_in[1]; // position 5
    assign codeword[5]  = data_in[2]; // position 6
    assign codeword[6]  = data_in[3]; // position 7
    assign codeword[8]  = data_in[4]; // position 9
    assign codeword[9]  = data_in[5]; // position 10
    assign codeword[10] = data_in[6]; // position 11
    assign codeword[11] = data_in[7]; // position 12

    // Parity covers positions whose index contains its binary bit.
    assign codeword[0] = data_in[0] ^ data_in[1] ^ data_in[3] ^
                         data_in[4] ^ data_in[6];
    assign codeword[1] = data_in[0] ^ data_in[2] ^ data_in[3] ^
                         data_in[5] ^ data_in[6];
    assign codeword[3] = data_in[1] ^ data_in[2] ^ data_in[3] ^ data_in[7];
    assign codeword[7] = data_in[4] ^ data_in[5] ^ data_in[6] ^ data_in[7];

    // XOR of all 12 Hamming bits makes the complete word even parity.
    assign codeword[12] = ^codeword[11:0];
endmodule
