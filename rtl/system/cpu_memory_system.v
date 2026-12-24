`timescale 1ns/1ps
// CPU, instruction BRAM, data BRAM and MMIO integration.
module cpu_memory_system #(
    parameter PROGRAM_FILE = "",
    parameter CLOCK_HZ = 100000000
) (
    input wire clk, rst,
    input wire [4:0] buttons,
    input wire [7:0] switches,
    input wire frame_tick,
    input wire tile_pixel_clk, tile_video_en,
    input wire [7:0] tile_video_addr,
    output wire [2:0] tile_video_data,
    output wire [7:0] leds,
    output wire [31:0] frames, fps,
    output wire [1:0] level_code,
    output wire [31:0] cycles, instret, stalls, forwards, flushes,
    output wire commit_valid, commit_we,
    output wire [31:0] commit_pc, commit_instr, commit_data,
    output wire [4:0] commit_rd
);
    wire imem_en, dmem_en, dmem_we;
    wire [31:0] imem_addr, imem_rdata, dmem_addr, dmem_wdata, dmem_rdata;
    pipelined_cpu cpu (.clk(clk), .rst(rst), .imem_en(imem_en), .imem_addr(imem_addr),
        .imem_rdata(imem_rdata), .dmem_en(dmem_en), .dmem_we(dmem_we),
        .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_rdata(dmem_rdata),
        .commit_valid(commit_valid), .commit_we(commit_we), .commit_pc(commit_pc),
        .commit_instr(commit_instr), .commit_data(commit_data), .commit_rd(commit_rd),
        .cycle_count(cycles), .instret_count(instret), .stall_count(stalls),
        .forward_count(forwards), .flush_count(flushes));
    sync_bram #(.ADDR_WIDTH(8), .INIT_FILE(PROGRAM_FILE)) instruction_ram (
        .clk(clk), .en(imem_en), .we(1'b0), .addr(imem_addr[9:2]),
        .wdata(32'b0), .rdata(imem_rdata));
    data_bus data (.clk(clk), .rst(rst), .en(dmem_en), .we(dmem_we),
        .addr(dmem_addr), .wdata(dmem_wdata), .rdata(dmem_rdata),
        .buttons(buttons), .switches(switches), .leds(leds), .cycles(cycles),
        .instret(instret), .stalls(stalls), .forwards(forwards), .flushes(flushes),
        .frame_tick(frame_tick), .frames(frames), .fps(fps),
        .tile_pixel_clk(tile_pixel_clk), .tile_video_en(tile_video_en),
        .tile_video_addr(tile_video_addr), .tile_video_data(tile_video_data), .level_code(level_code));
endmodule

