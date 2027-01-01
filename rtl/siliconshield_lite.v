`timescale 1ns / 1ps
// Educational, small register-array memory protected by extended Hamming ECC.
// All commands are sampled at the positive clock edge.
// Priority is reset > inject > write > read; issue one command per cycle.
// A read produces registered outputs. Correctable reads also scrub storage.
module siliconshield_lite (
    input  wire        clk,
    input  wire        rst,
    input  wire        write_en,
    input  wire        read_en,
    input  wire [3:0]  addr,
    input  wire [7:0]  write_data,
    input  wire        inject_en,
    input  wire [12:0] fault_mask,
    output reg  [7:0]  read_data,
    output reg         read_valid,
    output reg         single_error,
    output reg         double_error,
    output reg  [3:0]  syndrome
);
    reg [12:0] mem [0:15];
    wire [12:0] encoded;
    wire [12:0] corrected;
    wire [7:0] decoded;
    wire sbe, dbe;
    wire [3:0] syn;
    integer i;

    ecc_encoder encoder (.data_in(write_data), .codeword(encoded));
    ecc_decoder decoder (
        .codeword(mem[addr]), .data_out(decoded),
        .corrected_codeword(corrected), .single_error(sbe),
        .double_error(dbe), .syndrome(syn)
    );

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 16; i = i + 1)
                mem[i] <= 13'b0; // Valid codeword for zero.
            read_data <= 8'b0;
            read_valid <= 1'b0;
            single_error <= 1'b0;
            double_error <= 1'b0;
            syndrome <= 4'b0;
        end else begin
            // Status is meaningful only for the current read response.
            read_valid <= 1'b0;
            single_error <= 1'b0;
            double_error <= 1'b0;
            syndrome <= 4'b0;
            if (inject_en) begin
                // Test-only fault injection into stored bits.
                mem[addr] <= mem[addr] ^ fault_mask;
            end else if (write_en) begin
                mem[addr] <= encoded;
            end else if (read_en) begin
                read_data <= decoded;
                read_valid <= 1'b1;
                single_error <= sbe;
                double_error <= dbe;
                syndrome <= syn;
                // Scrub only a correctable word; do not alter a bad word.
                if (sbe && !dbe)
                    mem[addr] <= corrected;
            end
        end
    end
endmodule
