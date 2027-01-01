`timescale 1ns / 1ps
module ecc_decoder (
    input  wire [12:0] codeword,
    output wire [7:0]  data_out,
    output reg  [12:0] corrected_codeword,
    output reg         single_error,
    output reg         double_error,
    output wire [3:0]  syndrome
);
    wire overall_odd = ^codeword;
    // Recheck each parity group, including its parity bit.
    assign syndrome[0] = codeword[0] ^ codeword[2] ^ codeword[4] ^
                         codeword[6] ^ codeword[8] ^ codeword[10];
    assign syndrome[1] = codeword[1] ^ codeword[2] ^ codeword[5] ^
                         codeword[6] ^ codeword[9] ^ codeword[10];
    assign syndrome[2] = codeword[3] ^ codeword[4] ^ codeword[5] ^
                         codeword[6] ^ codeword[11];
    assign syndrome[3] = codeword[7] ^ codeword[8] ^ codeword[9] ^
                         codeword[10] ^ codeword[11];

    always @* begin
        corrected_codeword = codeword;
        single_error = 1'b0;
        double_error = 1'b0;
        if (overall_odd) begin
            if (syndrome == 4'd0) begin
                // Only the overall parity bit is wrong.
                corrected_codeword[12] = ~codeword[12];
                single_error = 1'b1;
            end else if (syndrome <= 4'd12) begin
                // Syndrome is a one-based position, not a vector index.
                corrected_codeword = codeword ^ (13'b1 << (syndrome - 1'b1));
                single_error = 1'b1;
            end else begin
                // Impossible for a single-bit error in this shortened code.
                // Conservatively reject this uncorrectable pattern.
                double_error = 1'b1;
            end
        end else if (syndrome != 4'd0) begin
            // A nonzero syndrome with even overall parity is uncorrectable.
            double_error = 1'b1;
        end
    end

    // Never present uncorrectable data as valid payload.
    assign data_out = double_error ? 8'b0 :
        {corrected_codeword[11:8], corrected_codeword[6:4], corrected_codeword[2]};
endmodule
