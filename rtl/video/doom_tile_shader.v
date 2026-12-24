`timescale 1ns/1ps
// Original scorched-metal tile art. All colors are 4:4:4 RGB.
module doom_tile_shader (
    input wire [2:0] tile,
    input wire [4:0] px, py,
    input wire [1:0] variant,
    output reg [11:0] color
);
    wire sprite_visible;
    wire [11:0] sprite_color;
    marine_sprite marine (.px(px), .py(py), .visible(sprite_visible), .color(sprite_color));

    function [11:0] floor_color;
        input [4:0] x, y;
        input [1:0] v;
        begin
            if (x == 0 || x == 31 || y == 0 || y == 31) floor_color = 12'h110;
            else if (v == 2 && y >= 3 && y < 29 && x == {y[4:2],2'b01}) floor_color = 12'hf40;
            else if (v == 2 && y >= 12 && y < 23 && x == {~y[4:2],2'b10}) floor_color = 12'ha20;
            else if (x == 1 || x == 30 || y == 1 || y == 30) floor_color = 12'h433;
            else if (x >= 6 && x < 26 && y >= 8 && y < 24 && (y[2:0] == 3 || y[2:0] == 4)) floor_color = 12'h111;
            else if (x[2:0] == 4 && y[2:0] == 4) floor_color = 12'h444;
            else floor_color = 12'h222;
        end
    endfunction

    always @* begin
        color = floor_color(px, py, variant);
        case (tile)
            0: begin end
            1: begin
                if (py >= 28) color = (px[2] ^ py[2]) ? 12'hc72 : 12'h322;
                else if (py[3:0] == 0 || px[3:0] == (py[4] ? 4'd8 : 4'd0)) color = 12'h210;
                else if (variant == 1 && py >= 4 && py < 28 && px == {py[4:2],2'b01}) color = 12'hf60;
                else if (py[3:0] == 1) color = 12'hb42;
                else if (px[2:0] == 4 && py[2:0] == 4) color = 12'hc75;
                else color = (px[3] ^ py[3]) ? 12'h832 : 12'h732;
            end
            2: if (sprite_visible) color = sprite_color;
            3: if (px >= 4 && px <= 27 && py >= 3 && py <= 28) begin
                if (px < 7 || px > 24 || py < 6 || py > 25 ||
                    px == 15 || px == 16 || py == 15 || py == 16) color = 12'haf5;
                else color = (px[2] ^ py[2]) ? 12'h2b5 : 12'h164;
            end
            4: begin
                if ((px >= 14 && px <= 17 && py >= 5 && py <= 26) ||
                    (py >= 14 && py <= 17 && px >= 5 && px <= 26)) color = 12'h0df;
                else if (px >= 5 && px <= 26 && py >= 5 && py <= 26 &&
                         (px == py || px == 5'd31 - py)) color = 12'h078;
            end
            default: color = 12'hf0f;
        endcase
    end
endmodule
