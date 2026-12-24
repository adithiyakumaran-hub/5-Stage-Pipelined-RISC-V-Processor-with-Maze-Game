`timescale 1ns/1ps
module tb_cpu_mmio;
    reg clk = 0, rst = 1;
    always #5 clk = ~clk;
    wire [7:0] leds;
    wire [31:0] frames, fps, cycles, instret, stalls, forwards, flushes;
    wire commit_valid, commit_we;
    wire [31:0] commit_pc, commit_instr, commit_data;
    wire [4:0] commit_rd;
    reg [102:0] trace [0:255], expected;
    reg [31:0] final_state [0:1];
    integer n = 0, elapsed = 0;
    reg done = 0;

    cpu_memory_system #(.PROGRAM_FILE("mmio_program.mem")) dut (
        .clk(clk), .rst(rst), .tile_pixel_clk(clk), .tile_video_en(1'b0),
        .tile_video_addr(8'b0), .tile_video_data(), .buttons(5'd5), .switches(8'ha3), .frame_tick(1'b0),
        .leds(leds), .frames(frames), .fps(fps), .cycles(cycles), .instret(instret),
        .stalls(stalls), .forwards(forwards), .flushes(flushes), .commit_valid(commit_valid),
        .commit_we(commit_we), .commit_pc(commit_pc), .commit_instr(commit_instr),
        .commit_data(commit_data), .commit_rd(commit_rd));

    initial begin
        $readmemh("mmio_trace.mem", trace);
        $readmemh("mmio_final.mem", final_state);
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;
    end
    always @(negedge clk) begin
        if (done) $finish;
        else if (!rst) begin
            elapsed = elapsed + 1;
            if (elapsed > 1000) $fatal(1, "CPU MMIO test timed out");
            if (commit_valid) begin
                expected = trace[n];
                if ((^expected === 1'bx) ||
                    {commit_pc, commit_instr, commit_we, commit_rd, commit_data} !== expected[101:0])
                    $fatal(1, "FAIL MMIO commit %0d pc=%h instr=%h", n, commit_pc, commit_instr);
                n = n + 1;
                if (expected[102]) begin
                    if ({24'b0, leds} !== final_state[0] ||
                        dut.data.ram.storage[0] !== final_state[1])
                        $fatal(1, "FAIL final LEDs or RAM");
                    $display("PASS: CPU MMIO, %0d commits; LEDs=%h RAM[0]=%h", n, leds, dut.data.ram.storage[0]);
                    done = 1;
                    $finish;
                end
            end
        end
    end
endmodule

