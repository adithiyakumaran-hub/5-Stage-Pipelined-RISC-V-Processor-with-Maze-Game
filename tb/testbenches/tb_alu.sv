`timescale 1ns/1ps
module tb_alu;
    localparam integer VECTOR_COUNT = 288;
    reg [31:0] a, b;
    reg [1:0] op;
    wire [31:0] result;
    wire zero;
    reg [97:0] vectors [0:VECTOR_COUNT-1];
    reg [31:0] expected;
    integer i;

    alu dut (.a(a), .b(b), .op(op), .result(result), .zero(zero));

    initial begin
        $readmemh("alu_vectors.mem", vectors);
        for (i = 0; i < VECTOR_COUNT; i = i + 1) begin
            {a, b, op, expected} = vectors[i];
            #1;
            if ((^vectors[i] === 1'bx) ||
                (result !== expected) || (zero !== (expected == 0))) begin
                $fatal(1, "FAIL vector %0d a=%h b=%h op=%b expected=%h got=%h zero=%b",
                       i, a, b, op, expected, result, zero);
            end
        end
        $display("PASS: %0d ALU vectors", VECTOR_COUNT);
        $finish;
    end
endmodule
