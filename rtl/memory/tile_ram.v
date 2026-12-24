`timescale 1ns/1ps
// 16 x 12 tile grid, CPU read/write port and independent video read port.
module tile_ram (
    input wire cpu_clk, cpu_en, cpu_we,
    input wire [7:0] cpu_addr,
    input wire [2:0] cpu_wdata,
    output reg [2:0] cpu_rdata,
    input wire video_clk, video_en,
    input wire [7:0] video_addr,
    output reg [2:0] video_data
);
    (* ram_style = "block" *) reg [2:0] tiles [0:191];
    integer i;
    initial for (i=0; i<192; i=i+1) tiles[i] = 3'd1;
    always @(posedge cpu_clk) begin
        if (cpu_en) begin
            if (cpu_addr >= 192) cpu_rdata <= 0;
            else if (cpu_we) tiles[cpu_addr] <= cpu_wdata;
            else cpu_rdata <= tiles[cpu_addr];
        end
    end
    always @(posedge video_clk) begin
        if (video_en) begin
            if (video_addr < 192) video_data <= tiles[video_addr];
            else video_data <= 0;
        end
    end
endmodule
