`timescale 1ns/1ps
// Transfer a frame toggle into the CPU clock domain as a one-cycle pulse.
module frame_cdc (
    input wire clk, rst, frame_toggle,
    output wire frame_tick
);
    (* ASYNC_REG = "TRUE" *) reg sync1, sync2;
    reg previous;
    always @(posedge clk) begin
        if (rst) begin sync1 <= 0; sync2 <= 0; previous <= 0; end
        else begin sync1 <= frame_toggle; sync2 <= sync1; previous <= sync2; end
    end
    assign frame_tick = sync2 ^ previous;
endmodule
