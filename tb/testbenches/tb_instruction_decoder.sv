`timescale 1ns/1ps
module tb_instruction_decoder;
    localparam integer COUNT = 344;
    reg [31:0] instr, expected_imm;
    reg [13:0] expected_control;
    reg [77:0] vectors [0:COUNT-1];
    wire [4:0] rs1, rs2, rd;
    wire [31:0] imm;
    wire valid, uses_rs1, uses_rs2, reg_write, mem_read, mem_write;
    wire alu_src_imm, alu_src_zero;
    wire [1:0] alu_op, branch, jump;
    wire [13:0] control = {valid, uses_rs1, uses_rs2, reg_write, mem_read,
                           mem_write, alu_src_imm, alu_src_zero, alu_op, branch, jump};
    integer i;
    instruction_decoder dut (.instr(instr), .rs1(rs1), .rs2(rs2), .rd(rd),
        .imm(imm), .valid(valid), .uses_rs1(uses_rs1), .uses_rs2(uses_rs2),
        .reg_write(reg_write), .mem_read(mem_read), .mem_write(mem_write),
        .alu_src_imm(alu_src_imm), .alu_src_zero(alu_src_zero),
        .alu_op(alu_op), .branch(branch), .jump(jump));

    initial begin
        $readmemh("decoder_vectors.mem", vectors);
        for (i = 0; i < COUNT; i = i + 1) begin
            {instr, expected_imm, expected_control} = vectors[i];
            #1;
            if ((^vectors[i] === 1'bx) || imm !== expected_imm ||
                control !== expected_control || rs1 !== instr[19:15] ||
                rs2 !== instr[24:20] || rd !== instr[11:7])
                $fatal(1, "FAIL vector %0d instr=%h imm=%h expected=%h control=%h expected=%h",
                       i, instr, imm, expected_imm, control, expected_control);
        end
        $display("PASS: %0d decoder vectors", COUNT);
        $finish;
    end
endmodule
