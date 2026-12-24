`timescale 1ns/1ps
// MMIO adapter. Grid writes use offsets 0x100..0x3fc, one wall bit per word.
module bfs_mmio (
    input wire clk, rst, en, we, enable_hint,
    input wire [9:0] offset,
    input wire [31:0] wdata,
    output reg [31:0] rdata
);
    reg [7:0] player, goal;
    wire busy, done, found, has_step;
    wire [1:0] direction;
    wire cancel = en && we && offset == 10'h020 && wdata[1];
    wire start = en && we && offset == 10'h020 && wdata[0] && !wdata[1];
    wire tile_we = en && we && offset >= 10'h100;
    wire invalidate = en && we && (offset >= 10'h100 || offset == 10'h030 || offset == 10'h038);
    wire [9:0] tile_delta = offset - 10'h100;
    bfs_engine engine (.clk(clk), .rst(rst), .enable(enable_hint), .start(start), .cancel(cancel), .invalidate(invalidate),
        .start_tile(player), .goal_tile(goal), .tile_we(tile_we),
        .tile_addr(tile_delta[9:2]), .tile_wall(wdata[0]), .busy(busy),
        .done(done), .found(found), .has_step(has_step), .direction(direction));
    always @(posedge clk) begin
        if (rst) begin player <= 0; goal <= 0; rdata <= 0; end
        else if (en) begin
            if (we) begin
                if (!busy && offset == 10'h030) player <= wdata[7:0];
                if (!busy && offset == 10'h038) goal <= wdata[7:0];
            end else begin
                case (offset)
                    10'h024: rdata <= enable_hint ? {28'b0, has_step, found, done, busy} : 0;
                    10'h02c: rdata <= (enable_hint && done && has_step) ? {23'b0, 1'b1, 6'b0, direction} : 0;
                    10'h030: rdata <= {24'b0, player};
                    10'h038: rdata <= {24'b0, goal};
                    default: rdata <= 0;
                endcase
            end
        end
    end
endmodule

