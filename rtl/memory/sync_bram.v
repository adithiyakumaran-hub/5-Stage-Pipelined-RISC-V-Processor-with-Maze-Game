`timescale 1ns/1ps
// Single-port synchronous word memory. Output holds on writes and when disabled.
module sync_bram #(
    parameter ADDR_WIDTH = 8,
    parameter INIT_FILE = ""
) (
    input wire clk, en, we,
    input wire [ADDR_WIDTH-1:0] addr,
    input wire [31:0] wdata,
    output reg [31:0] rdata
);
    localparam DEPTH = 1 << ADDR_WIDTH;
    (* ram_style = "block" *) reg [31:0] storage [0:DEPTH-1];
    integer i;
    initial begin
        for (i = 0; i < DEPTH; i = i + 1) storage[i] = 0;
        if (INIT_FILE != "") $readmemh(INIT_FILE, storage);
    end
    always @(posedge clk) begin
        if (en) begin
            if (we) storage[addr] <= wdata;
            else rdata <= storage[addr];
        end
    end
endmodule
