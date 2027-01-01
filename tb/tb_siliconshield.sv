`timescale 1ns / 1ps
module tb_siliconshield;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 1;
    reg write_en = 0, read_en = 0, inject_en = 0;
    reg [3:0] addr = 0;
    reg [7:0] write_data = 0;
    reg [12:0] fault_mask = 0;
    wire [7:0] read_data;
    wire read_valid, single_error, double_error;
    wire [3:0] syndrome;

    siliconshield_lite dut (
        .clk(clk), .rst(rst), .write_en(write_en), .read_en(read_en),
        .addr(addr), .write_data(write_data), .inject_en(inject_en),
        .fault_mask(fault_mask), .read_data(read_data), .read_valid(read_valid),
        .single_error(single_error), .double_error(double_error), .syndrome(syndrome)
    );

    // Standalone encoder/decoder verification with all 256 possible bytes.
    reg [7:0] core_data = 0;
    reg [12:0] received = 0;
    wire [12:0] codeword, corrected;
    wire [7:0] recovered;
    wire core_sbe, core_dbe;
    wire [3:0] core_syn;
    ecc_encoder enc_test (.data_in(core_data), .codeword(codeword));
    ecc_decoder dec_test (
        .codeword(received), .data_out(recovered), .corrected_codeword(corrected),
        .single_error(core_sbe), .double_error(core_dbe), .syndrome(core_syn)
    );

    integer clean_cases = 0, single_cases = 0, double_cases = 0;
    integer mem_reads = 0, mem_writes = 0, mem_injections = 0;
    integer d, a, b, i, j, k;
    reg [12:0] reference_word;
    reg [7:0] payload;
    reg [7:0] expected_memory [0:15];

    // Independent parity construction using one-based Hamming positions.
    function automatic [12:0] reference_encode(input [7:0] value);
        reg [12:0] word_value;
        integer pos, bit_idx, p;
        reg parity;
        begin
            word_value = 0;
            bit_idx = 0;
            for (pos = 1; pos <= 12; pos = pos+1) begin
                if (pos != 1 && pos != 2 && pos != 4 && pos != 8) begin
                    word_value[pos-1] = value[bit_idx];
                    bit_idx = bit_idx + 1;
                end
            end
            for (p = 1; p <= 8; p = p*2) begin
                parity = 0;
                for (pos = 1; pos <= 12; pos = pos+1)
                    if ((pos & p) != 0)
                        parity = parity ^ word_value[pos-1];
                word_value[p-1] = parity;
            end
            word_value[12] = ^word_value[11:0];
            reference_encode = word_value;
        end
    endfunction

    // Each helper drives inputs away from the active edge.
    task automatic command(
        input [3:0] location,
        input bit wr, rd, inj,
        input [7:0] data_value,
        input [12:0] mask
    );
        begin
            @(negedge clk);
            addr = location; write_en = wr; read_en = rd; inject_en = inj;
            write_data = data_value; fault_mask = mask;
            @(posedge clk); #1; // Sample after nonblocking assignments settle.
        end
    endtask

    task automatic check_idle_status;
        begin
            if ({read_valid, single_error, double_error, syndrome} !== 7'b0)
                $fatal(1, "Unexpected status without read");
        end
    endtask

    task automatic put(input [3:0] location, input [7:0] value);
        begin
            command(location, 1, 0, 0, value, 0);
            check_idle_status();
            mem_writes = mem_writes + 1;
        end
    endtask

    task automatic inject(input [3:0] location, input [12:0] mask);
        begin
            command(location, 0, 0, 1, 0, mask);
            check_idle_status();
            mem_injections = mem_injections + 1;
        end
    endtask

    task automatic get_and_check(
        input [3:0] location, input [7:0] value,
        input bit expected_sbe, expected_dbe,
        input [3:0] expected_syn
    );
        begin
            command(location, 0, 1, 0, 0, 0);
            if (read_valid !== 1'b1 || read_data !== value ||
                single_error !== expected_sbe || double_error !== expected_dbe ||
                syndrome !== expected_syn)
                $fatal(1, "Memory mismatch addr=%0d expected=%02h got=%02h flags=%b%b syndrome=%h",
                       location, value, read_data, single_error, double_error, syndrome);
            mem_reads = mem_reads + 1;
        end
    endtask

    function automatic [3:0] bit_syndrome(input integer bit_index);
        bit_syndrome = (bit_index == 12) ? 0 : bit_index + 1;
    endfunction

    initial begin
        // Reset the memory and hold commands inactive during core testing.
        repeat (2) @(posedge clk);
        @(negedge clk); rst = 0;
        for (d = 0; d < 256; d = d+1) begin
            core_data = d[7:0];
            #1;
            reference_word = reference_encode(core_data);
            if (codeword !== reference_word)
                $fatal(1, "Encode mismatch for %02h", core_data);

            received = reference_word;
            #1;
            if (recovered !== core_data || core_sbe !== 0 || core_dbe !== 0 ||
                core_syn !== 0 || corrected !== reference_word)
                $fatal(1, "Clean case failed for %02h", core_data);
            clean_cases = clean_cases + 1;

            for (a = 0; a < 13; a = a+1) begin
                received = reference_word ^ (13'b1 << a);
                #1;
                if (recovered !== core_data || core_sbe !== 1 || core_dbe !== 0 ||
                    core_syn !== bit_syndrome(a) || corrected !== reference_word)
                    $fatal(1, "Single-bit case failed data=%02h bit=%0d", core_data, a);
                single_cases = single_cases + 1;
                for (b = a+1; b < 13; b = b+1) begin
                    received = reference_word ^ (13'b1 << a) ^ (13'b1 << b);
                    #1;
                    if (recovered !== 0 || core_sbe !== 0 || core_dbe !== 1 ||
                        core_syn !== (bit_syndrome(a) ^ bit_syndrome(b)) ||
                        corrected !== received)
                        $fatal(1, "Double-bit case failed data=%02h bits=%0d,%0d", core_data,a,b);
                    double_cases = double_cases + 1;
                end
            end
        end
        $display("CORE: clean=%0d single corrected=%0d double detected=%0d",
                  clean_cases, single_cases, double_cases);

        // All locations reset to a valid zero codeword.
        for (i = 0; i < 16; i = i+1)
            get_and_check(i[3:0], 8'h00, 0, 0, 0);

        // Initialize different payloads at all 16 locations.
        for (i = 0; i < 16; i = i+1) begin
            expected_memory[i] = 8'hA5 ^ (i * 17);
            put(i[3:0], expected_memory[i]);
        end
        for (i = 0; i < 16; i = i+1)
            get_and_check(i[3:0], expected_memory[i], 0, 0, 0);

        // Every single fault and every two-bit combination at every address.
        // A second read verifies automatic scrub or persistent error.
        for (i = 0; i < 16; i = i+1) begin
            payload = expected_memory[i];
            for (j = 0; j < 13; j = j+1) begin
                put(i[3:0], payload);
                inject(i[3:0], 13'b1 << j);
                get_and_check(i[3:0], payload, 1, 0, bit_syndrome(j));
                get_and_check(i[3:0], payload, 0, 0, 0);
                for (k = j+1; k < 13; k = k+1) begin
                    put(i[3:0], payload);
                    inject(i[3:0], (13'b1 << j) | (13'b1 << k));
                    get_and_check(i[3:0], 0, 0, 1, bit_syndrome(j)^bit_syndrome(k));
                    get_and_check(i[3:0], 0, 0, 1, bit_syndrome(j)^bit_syndrome(k));
                end
            end
            put(i[3:0], payload); // Recover the last uncorrectable word by rewriting.
        end
        for (i = 0; i < 16; i = i+1)
            get_and_check(i[3:0], expected_memory[i], 0, 0, 0);

        // Priority: simultaneous write/read is write; simultaneous injection
        // and write/read performs injection only; no response on idle.
        command(4'd3, 1, 1, 0, 8'h5A, 0);
        check_idle_status();
        get_and_check(4'd3, 8'h5A, 0, 0, 0);
        command(4'd3, 1, 1, 1, 8'hFF, 13'b1);
        check_idle_status();
        get_and_check(4'd3, 8'h5A, 1, 0, 4'd1);
        get_and_check(4'd3, 8'h5A, 0, 0, 0);
        command(4'd3, 0, 0, 0, 0, 0);
        check_idle_status();

        // Reset clears stored payloads, even when another command is asserted.
        @(negedge clk); rst = 1; write_en = 1; inject_en = 1; read_en = 1;
        @(posedge clk); #1;
        check_idle_status();
        @(negedge clk); rst = 0; write_en = 0; inject_en = 0; read_en = 0;
        for (i = 0; i < 16; i = i+1)
            get_and_check(i[3:0], 0, 0, 0, 0);

        if (clean_cases != 256 || single_cases != 3328 || double_cases != 19968)
            $fatal(1, "Core test count mismatch");
        $display("MEMORY: helper reads=%0d writes=%0d injected faults=%0d",
                  mem_reads, mem_writes, mem_injections);
        $display("ALL TESTS PASSED");
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "Simulation timeout");
    end
endmodule
