`timescale 1ns/1ps
// Combinational 32-bit arithmetic logic unit.
// Operation encoding: 00 ADD, 01 SUB, 10 AND, 11 OR.
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [1:0]  op,
    output reg  [31:0] result,
    output wire        zero
);
    always @* begin
        case (op)
            2'b00: result = a + b;
            2'b01: result = a - b;
            2'b10: result = a & b;
            2'b11: result = a | b;
            default: result = 32'b0;
        endcase
    end

    assign zero = (result == 32'b0);
endmodule
