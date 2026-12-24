`timescale 1ns/1ps
// Synchronous word registers. Inputs are already synchronized/debounced.
module mmio_regs #(
    parameter CLOCK_HZ = 100000000
) (
    input wire clk, rst, en, we,
    input wire [7:0] offset,
    input wire [31:0] wdata,
    output reg [31:0] rdata,
    input wire [4:0] buttons,
    input wire [7:0] switches,
    output reg [7:0] leds,
    input wire [31:0] cycles, instret, stalls, forwards, flushes,
    input wire frame_tick,
    output reg [31:0] frames, fps
);
    reg [31:0] second_cycles, frames_this_second;
    always @(posedge clk) begin
        if (rst) begin
            rdata <= 0; leds <= 0; frames <= 0; fps <= 0;
            second_cycles <= 0; frames_this_second <= 0;
        end else begin
            if (frame_tick) frames <= frames + 1;
            if (second_cycles == CLOCK_HZ - 1) begin
                fps <= frames_this_second + {31'b0, frame_tick};
                second_cycles <= 0;
                frames_this_second <= 0;
            end else begin
                second_cycles <= second_cycles + 1;
                if (frame_tick) frames_this_second <= frames_this_second + 1;
            end
            if (en) begin
                if (we) begin
                    if (offset == 8'h08) leds <= wdata[7:0];
                end else begin
                    case (offset)
                        8'h00: rdata <= {27'b0, buttons};
                        8'h04: rdata <= {24'b0, switches};
                        8'h08: rdata <= {24'b0, leds};
                        8'h0c: rdata <= cycles;
                        8'h10: rdata <= stalls;
                        8'h14: rdata <= forwards;
                        8'h18: rdata <= frames;
                        8'h1c: rdata <= instret;
                        8'h28: rdata <= flushes;
                        8'h34: rdata <= fps;
                        default: rdata <= 0;
                    endcase
                end
            end
        end
    end
endmodule
