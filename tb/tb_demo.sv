`timescale 1ns / 1ps
// Short, human-readable waveform demonstration. Use exhaustive TB for verification.
module tb_demo;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 1, write_en = 0, read_en = 0, inject_en = 0;
    reg [3:0] addr = 4'd3;
    reg [7:0] write_data = 8'hA5;
    reg [12:0] fault_mask = 0;
    wire [7:0] read_data;
    wire read_valid, single_error, double_error;
    wire [3:0] syndrome;
    siliconshield_lite dut (
        .clk(clk), .rst(rst), .write_en(write_en), .read_en(read_en), .addr(addr),
        .write_data(write_data), .inject_en(inject_en), .fault_mask(fault_mask),
        .read_data(read_data), .read_valid(read_valid), .single_error(single_error),
        .double_error(double_error), .syndrome(syndrome)
    );
    task automatic step(input bit wr, rd, inj, input [12:0] mask);
        @(negedge clk);
        write_en = wr; read_en = rd; inject_en = inj; fault_mask = mask;
        @(posedge clk); #1;
        if (read_valid) $display("t=%0t data=%h corrected=%b uncorrectable=%b syndrome=%d",
                                  $time, read_data, single_error, double_error, syndrome);
    endtask
    initial begin
`ifdef IVERILOG_TRACE
        $dumpfile("results/demo.vcd");
        $dumpvars(1, tb_demo);
`endif
        repeat(2) @(posedge clk);
        @(negedge clk); rst = 0;
        step(1,0,0,0);            // Store A5 at address 3.
        step(0,1,0,0);            // Clean read: A5; flags 0,0.
        step(0,0,1,13'h004);      // Flip data bit in Hamming position 3.
        step(0,1,0,0);            // Corrected read: A5; flags 1,0; syndrome 3.
        step(0,1,0,0);            // Scrubbed read: A5; flags 0,0.
        step(0,0,1,13'h014);      // Flip Hamming positions 3 and 5.
        step(0,1,0,0);            // Uncorrectable: 00; flags 0,1; syndrome 6.
        step(1,0,0,0);            // Rewrite to recover.
        step(0,1,0,0);            // Clean read: A5 again.
        step(0,0,0,0);
        $finish;
    end
endmodule
