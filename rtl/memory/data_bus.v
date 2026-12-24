`timescale 1ns/1ps
// Fixed one-cycle read bus. DATA_BASE must be aligned to 1024 bytes.
module data_bus #(
    parameter [31:0] DATA_BASE = 32'h00010000,
    parameter CLOCK_HZ = 100000000
) (
    input wire clk, rst, en, we,
    input wire [31:0] addr, wdata,
    output wire [31:0] rdata,
    input wire [4:0] buttons,
    input wire [7:0] switches,
    output wire [7:0] leds,
    input wire [31:0] cycles, instret, stalls, forwards, flushes,
    input wire frame_tick,
    output wire [31:0] frames, fps,
    output reg [1:0] level_code,
    input wire tile_pixel_clk, tile_video_en,
    input wire [7:0] tile_video_addr,
    output wire [2:0] tile_video_data
);
    wire aligned = addr[1:0] == 0;
    wire ram_sel = aligned && addr[31:10] == DATA_BASE[31:10];
    wire io_sel = aligned && addr[31:8] == 24'h400000;
    wire bfs_sel = aligned && addr[31:10] == 22'h100000 &&
        (addr[9:8] != 0 || addr[7:0] == 8'h20 || addr[7:0] == 8'h24 ||
         addr[7:0] == 8'h2c || addr[7:0] == 8'h30 || addr[7:0] == 8'h38);
    wire tile_sel = aligned && addr[31:10] == 22'h100004 && addr[9:8] != 2'b11;
    wire [2:0] tile_rdata;
    wire [31:0] ram_rdata, io_rdata, bfs_rdata;
    tile_ram tiles (.cpu_clk(clk), .cpu_en(en && !rst && tile_sel), .cpu_we(we),
        .cpu_addr(addr[9:2]), .cpu_wdata(wdata[2:0]), .cpu_rdata(tile_rdata),
        .video_clk(tile_pixel_clk), .video_en(tile_video_en), .video_addr(tile_video_addr),
        .video_data(tile_video_data));
    bfs_mmio bfs (.clk(clk), .rst(rst), .en(en && !rst && bfs_sel), .we(we),
        .enable_hint(switches[0]), .offset(addr[9:0]), .wdata(wdata), .rdata(bfs_rdata));
    always @(posedge clk) begin
        if (rst) level_code <= 0;
        else if (en && we && io_sel && addr[7:0] == 8'h40)
            level_code <= wdata[1:0];
    end
    reg [2:0] read_sel;
    sync_bram #(.ADDR_WIDTH(8)) ram (.clk(clk), .en(en && !rst && ram_sel),
        .we(we), .addr(addr[9:2]), .wdata(wdata), .rdata(ram_rdata));
    mmio_regs #(.CLOCK_HZ(CLOCK_HZ)) io (.clk(clk), .rst(rst),
        .en(en && !rst && io_sel && !bfs_sel), .we(we), .offset(addr[7:0]), .wdata(wdata),
        .rdata(io_rdata), .buttons(buttons), .switches(switches), .leds(leds),
        .cycles(cycles), .instret(instret), .stalls(stalls), .forwards(forwards),
        .flushes(flushes), .frame_tick(frame_tick), .frames(frames), .fps(fps));
    always @(posedge clk) begin
        if (rst) read_sel <= 0;
        else if (en && !we) begin
            if (io_sel && addr[7:0] == 8'h40) read_sel <= 5;
            else if (tile_sel) read_sel <= 4;
            else if (ram_sel) read_sel <= 1;
            else if (bfs_sel) read_sel <= 3;
            else if (io_sel) read_sel <= 2;
            else read_sel <= 0;
        end
    end
    assign rdata = read_sel == 5 ? {30'b0, level_code} : read_sel == 1 ? ram_rdata : read_sel == 2 ? io_rdata : read_sel == 3 ? bfs_rdata : read_sel == 4 ? {29'b0, tile_rdata} : 0;
endmodule


