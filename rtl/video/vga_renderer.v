`timescale 1ns/1ps
// 640x480 active, 800x525 total. Supply a 25.2 MHz pixel clock for 60 Hz.
module vga_renderer (
    input wire pixel_clk, pixel_rst,
    output wire video_en,
    output wire [7:0] video_addr,
    input wire [2:0] video_data,
    input wire [1:0] level_code,
    output wire [11:0] rgb,
    output reg hsync, vsync,
    output reg frame_toggle
);
    reg [9:0] x, y;
    wire active = x < 640 && y < 480;
    wire grid = x >= 64 && x < 576 && y >= 48 && y < 432;
    wire [9:0] grid_x = x - 10'd64;
    wire [9:0] grid_y = y - 10'd48;
    assign video_en = !pixel_rst && grid;
    assign video_addr = {grid_y[8:5], grid_x[8:5]};

    reg active_d, grid_d;
    reg [4:0] local_x, local_y;
    reg [1:0] variant_d;
    reg [11:0] background_d;
    wire title_hit, level_hit;
    wire [11:0] level_color;
    level_label hud (.x(x), .y(y), .level_code(level_code), .hit(level_hit), .color(level_color));
    wire [11:0] title_color, tile_rgb;
    doom_title title (.x(x), .y(y), .hit(title_hit), .color(title_color));
    doom_tile_shader shader (.tile(video_data), .px(local_x), .py(local_y),
        .variant(variant_d), .color(tile_rgb));
    always @(posedge pixel_clk) begin
        if (pixel_rst) begin
            x <= 0; y <= 0; active_d <= 0; grid_d <= 0;
            local_x <= 0; local_y <= 0; variant_d <= 0; background_d <= 0;
            hsync <= 1; vsync <= 1; frame_toggle <= 0;
        end else begin
            active_d <= active; grid_d <= grid;
            local_x <= grid_x[4:0]; local_y <= grid_y[4:0];
            variant_d <= grid_x[6:5] ^ grid_y[6:5];
            background_d <= title_hit ? title_color : level_hit ? level_color : background_color(x, y);
            hsync <= !(x >= 656 && x < 752);
            vsync <= !(y >= 490 && y < 492);
            if (x == 799) begin
                x <= 0;
                if (y == 524) begin y <= 0; frame_toggle <= ~frame_toggle; end
                else y <= y + 1;
            end else x <= x + 1;
        end
    end

    function [11:0] background_color;
        input [9:0] sx, sy;
        begin
            if (sy < 4 || sy >= 476)
                background_color = (sx[3] ^ sy[1]) ? 12'he50 : 12'h631;
            else if (sx >= 60 && sx < 580 && sy >= 44 && sy < 436)
                background_color = (sx[2] ^ sy[2]) ? 12'he50 : 12'h631;
            else if (sx < 12 || sx >= 628)
                background_color = (sx[3:0] == sy[5:2]) ? 12'he40 : 12'h310;
            else if ((sx[5:4] ^ sy[5:4]) == 0 && sx[2:0] == sy[2:0])
                background_color = 12'h521;
            else background_color = 12'h110;
        end
    endfunction
    assign rgb = !active_d ? 12'h000 : !grid_d ? background_d : tile_rgb;
endmodule
