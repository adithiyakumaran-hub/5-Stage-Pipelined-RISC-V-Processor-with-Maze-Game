`timescale 1ns/1ps
module tb_cpu_video;
    reg clk=0, pixel_clk=0, rst=1, pixel_rst=1;
    always #5 clk=~clk;
    always #20 pixel_clk=~pixel_clk;
    wire [3:0] red, green, blue;
    wire hs, vs, commit_valid, commit_we;
    wire [31:0] pc, instr, data;
    wire [4:0] rd;
    wire [7:0] leds;
    wire [31:0] cycles, instret, stalls, forwards, flushes, frames, fps;
    integer timeout_count=0;
    maze_video_system #(.PROGRAM_FILE("tile_program.mem")) dut (.clk(clk), .rst(rst),
        .pixel_clk(pixel_clk), .pixel_rst(pixel_rst), .buttons(5'b0), .switches(8'b0),
        .leds(leds), .vga_r(red), .vga_g(green), .vga_b(blue), .vga_hsync(hs),
        .vga_vsync(vs), .cycles(cycles), .instret(instret), .stalls(stalls),
        .forwards(forwards), .flushes(flushes), .frames(frames), .fps(fps),
        .commit_valid(commit_valid), .commit_we(commit_we), .commit_pc(pc),
        .commit_instr(instr), .commit_data(data), .commit_rd(rd));

    initial begin
        repeat (3) @(negedge clk);
        rst=0;
        while (!(commit_valid && pc == 12)) begin
            @(negedge clk); timeout_count=timeout_count+1;
            if (timeout_count>100) $fatal(1, "FAIL CPU tile load timeout");
        end
        if (!commit_we || rd != 3 || data != 2) $fatal(1, "FAIL CPU tile readback");
        @(negedge pixel_clk); pixel_rst=0;
        while (!(dut.renderer.x == 76 && dut.renderer.y == 56)) @(negedge pixel_clk);
        @(posedge pixel_clk); #1;
        if ({red,green,blue} !== 12'hfc3) $fatal(1, "FAIL CPU tile RGB");
        $display("PASS: CPU tile MMIO write/read and VGA player pixel");
        $finish;
    end
endmodule

