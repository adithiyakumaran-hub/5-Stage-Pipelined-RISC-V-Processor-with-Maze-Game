`timescale 1ns/1ps
// Supported RV32I subset. Illegal instructions have no side effects.
module instruction_decoder (
    input  wire [31:0] instr,
    output wire [4:0] rs1, rs2, rd,
    output reg [31:0] imm,
    output reg valid, uses_rs1, uses_rs2, reg_write, mem_read, mem_write,
    output reg alu_src_imm, alu_src_zero,
    output reg [1:0] alu_op, branch, jump
);
    assign rs1 = instr[19:15];
    assign rs2 = instr[24:20];
    assign rd  = instr[11:7];

    always @* begin
        imm = 0;
        valid = 0;
        uses_rs1 = 0;
        uses_rs2 = 0;
        reg_write = 0;
        mem_read = 0;
        mem_write = 0;
        alu_src_imm = 0;
        alu_src_zero = 0;
        alu_op = 2'b00;
        branch = 2'b00;
        jump = 2'b00;
        case (instr[6:0])
            7'b0110011: begin // R: ADD, SUB, AND, OR
                case ({instr[31:25], instr[14:12]})
                    10'b0000000_000: begin valid = 1; alu_op = 0; end
                    10'b0100000_000: begin valid = 1; alu_op = 1; end
                    10'b0000000_111: begin valid = 1; alu_op = 2; end
                    10'b0000000_110: begin valid = 1; alu_op = 3; end
                    default: begin end
                endcase
                uses_rs1 = valid;
                uses_rs2 = valid;
                reg_write = valid;
            end
            7'b0010011: begin // I: ADDI, ANDI, ORI
                case (instr[14:12])
                    3'b000: begin valid = 1; alu_op = 0; end
                    3'b111: begin valid = 1; alu_op = 2; end
                    3'b110: begin valid = 1; alu_op = 3; end
                    default: begin end
                endcase
                uses_rs1 = valid;
                reg_write = valid;
                alu_src_imm = valid;
                if (valid) imm = {{20{instr[31]}}, instr[31:20]};
            end
            7'b0000011: if (instr[14:12] == 3'b010) begin // LW
                valid = 1; uses_rs1 = 1; reg_write = 1; mem_read = 1;
                alu_src_imm = 1;
                imm = {{20{instr[31]}}, instr[31:20]};
            end
            7'b0100011: if (instr[14:12] == 3'b010) begin // SW
                valid = 1; uses_rs1 = 1; uses_rs2 = 1; mem_write = 1;
                alu_src_imm = 1;
                imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            end
            7'b1100011: begin // B: BEQ, BNE
                case (instr[14:12])
                    3'b000: begin valid = 1; branch = 1; end
                    3'b001: begin valid = 1; branch = 2; end
                    default: begin end
                endcase
                if (valid) begin
                    uses_rs1 = 1; uses_rs2 = 1; alu_op = 1;
                    imm = {{19{instr[31]}}, instr[31], instr[7],
                           instr[30:25], instr[11:8], 1'b0};
                end
            end
            7'b1101111: begin // JAL
                valid = 1; reg_write = 1; jump = 1;
                imm = {{11{instr[31]}}, instr[31], instr[19:12],
                       instr[20], instr[30:21], 1'b0};
            end
            7'b1100111: if (instr[14:12] == 3'b000) begin // JALR
                valid = 1; uses_rs1 = 1; reg_write = 1; jump = 2;
                alu_src_imm = 1;
                imm = {{20{instr[31]}}, instr[31:20]};
            end
            7'b0110111: begin // LUI
                valid = 1; reg_write = 1; alu_src_imm = 1; alu_src_zero = 1;
                imm = {instr[31:12], 12'b0};
            end
            default: begin end
        endcase
    end
endmodule
