`timescale 1ns/1ps
// System-level video integration. Board clock generation and pin constraints are external.
module maze_video_system #(
    parameter PROGRAM_FILE = "",
    parameter CLOCK_HZ = 100000000
) (
    input wire clk, rst, pixel_clk, pixel_rst,
    input wire [4:0] buttons,
    input wire [7:0] switches,
    output wire [7:0] leds,
    output wire [3:0] vga_r, vga_g, vga_b,
    output wire vga_hsync, vga_vsync,
    output wire [31:0] cycles, instret, stalls, forwards, flushes, frames, fps,
    output wire commit_valid, commit_we,
    output wire [31:0] commit_pc, commit_instr, commit_data,
    output wire [4:0] commit_rd
);
    wire video_en, frame_toggle, frame_tick;
    wire [1:0] cpu_level;
    (* ASYNC_REG = "TRUE" *) reg [1:0] level_meta, level_pixel;
    always @(posedge pixel_clk) begin
        if (pixel_rst) begin level_meta <= 0; level_pixel <= 0; end
        else begin level_meta <= cpu_level; level_pixel <= level_meta; end
    end
    wire [7:0] video_addr;
    wire [2:0] video_data;
    wire [11:0] rgb;
    cpu_memory_system #(.PROGRAM_FILE(PROGRAM_FILE), .CLOCK_HZ(CLOCK_HZ)) system_cpu (
        .clk(clk), .rst(rst), .buttons(buttons), .switches(switches), .frame_tick(frame_tick),
        .leds(leds), .frames(frames), .fps(fps), .cycles(cycles), .instret(instret),
        .stalls(stalls), .forwards(forwards), .flushes(flushes), .commit_valid(commit_valid),
        .commit_we(commit_we), .commit_pc(commit_pc), .commit_instr(commit_instr),
        .commit_data(commit_data), .commit_rd(commit_rd), .tile_pixel_clk(pixel_clk),
        .tile_video_en(video_en), .tile_video_addr(video_addr), .tile_video_data(video_data), .level_code(cpu_level));
    vga_renderer renderer (.pixel_clk(pixel_clk), .pixel_rst(pixel_rst), .video_en(video_en),
        .video_addr(video_addr), .video_data(video_data), .level_code(level_pixel), .rgb(rgb),
        .hsync(vga_hsync), .vsync(vga_vsync), .frame_toggle(frame_toggle));
    frame_cdc frames_to_cpu (.clk(clk), .rst(rst), .frame_toggle(frame_toggle), .frame_tick(frame_tick));
    assign {vga_r, vga_g, vga_b} = rgb;
endmodule
