`timescale 1ns/1ps
module tb_cpu_bram;
    reg clk = 0, rst = 1;
    always #5 clk = ~clk;
    wire imem_en, dmem_en, dmem_we;
    wire [31:0] imem_addr, dmem_addr, dmem_wdata, imem_rdata, dmem_rdata;
    wire commit_valid, commit_we;
    wire [31:0] commit_pc, commit_instr, commit_data;
    wire [4:0] commit_rd;
    wire [31:0] cycles, retired, stalls, forwards, flushes;
    reg [31:0] expected_data [0:255];
    reg [102:0] trace [0:255], expected;
    integer i, n = 0, elapsed = 0;

    pipelined_cpu dut (.clk(clk), .rst(rst), .imem_en(imem_en), .imem_addr(imem_addr),
        .imem_rdata(imem_rdata), .dmem_en(dmem_en), .dmem_we(dmem_we),
        .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_rdata(dmem_rdata),
        .commit_valid(commit_valid), .commit_we(commit_we), .commit_pc(commit_pc),
        .commit_instr(commit_instr), .commit_data(commit_data), .commit_rd(commit_rd),
        .cycle_count(cycles), .instret_count(retired), .stall_count(stalls),
        .forward_count(forwards), .flush_count(flushes));

    sync_bram #(.ADDR_WIDTH(8), .INIT_FILE("cpu_program.mem")) instruction_ram (
        .clk(clk), .en(imem_en), .we(1'b0), .addr(imem_addr[9:2]),
        .wdata(32'b0), .rdata(imem_rdata));
    sync_bram #(.ADDR_WIDTH(8)) data_ram (
        .clk(clk), .en(dmem_en), .we(dmem_we), .addr(dmem_addr[9:2]),
        .wdata(dmem_wdata), .rdata(dmem_rdata));

    always @(posedge clk) begin
        if (imem_en && (imem_addr[1:0] != 0 || imem_addr > 1020))
            $fatal(1, "Instruction address out of range: %h", imem_addr);
        if (dmem_en && (dmem_addr[1:0] != 0 || dmem_addr > 1020))
            $fatal(1, "Data address out of range: %h", dmem_addr);
    end
    initial begin
        $readmemh("cpu_expected_trace.mem", trace);
        $readmemh("cpu_expected_data.mem", expected_data);
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;
    end
    reg done = 0;
    always @(negedge clk) begin
        if (done) $finish;
        else if (!rst) begin
            elapsed = elapsed + 1;
            if (elapsed > 1000) $fatal(1, "CPU test timed out");
            if (commit_valid) begin
                expected = trace[n];
                if ((^expected === 1'bx) ||
                    {commit_pc, commit_instr, commit_we, commit_rd, commit_data} !== expected[101:0])
                    $fatal(1, "FAIL commit %0d pc=%h instr=%h", n, commit_pc, commit_instr);
                n = n + 1;
                if (expected[102]) begin
                    for (i = 0; i < 256; i = i + 1)
                        if (data_ram.storage[i] !== expected_data[i])
                            $fatal(1, "FAIL memory word %0d", i);
                    if (stalls == 0 || forwards == 0 || flushes == 0)
                        $fatal(1, "FAIL hazard coverage");
                    $display("PASS: CPU with BRAM, %0d commits; stalls=%0d forwards=%0d flushes=%0d",
                             n, stalls, forwards, flushes);
                    done = 1;
                    $finish;
                end
            end
        end
    end
endmodule

