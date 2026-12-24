`timescale 1ns/1ps
// Forward select: 00 = operand from ID, 01 = WB, 10 = MEM stage.
module hazard_unit (
    input wire ex_valid, ex_uses_rs1, ex_uses_rs2,
    input wire [4:0] ex_rs1, ex_rs2,
    input wire mem_valid, mem_reg_write, mem_is_load,
    input wire [4:0] mem_rd,
    input wire wb_valid, wb_reg_write,
    input wire [4:0] wb_rd,
    input wire id_valid, id_uses_rs1, id_uses_rs2,
    input wire [4:0] id_rs1, id_rs2,
    input wire idex_valid, idex_mem_read,
    input wire [4:0] idex_rd,
    output reg [1:0] forward_a, forward_b,
    output wire load_stall
);
    always @* begin
        forward_a = 0;
        forward_b = 0;
        if (ex_valid && ex_uses_rs1 && ex_rs1 != 0) begin
            if (mem_valid && mem_reg_write && mem_rd != 0 && mem_rd == ex_rs1) begin
                if (!mem_is_load) forward_a = 2;
            end else if (wb_valid && wb_reg_write && wb_rd != 0 && wb_rd == ex_rs1)
                forward_a = 1;
        end
        if (ex_valid && ex_uses_rs2 && ex_rs2 != 0) begin
            if (mem_valid && mem_reg_write && mem_rd != 0 && mem_rd == ex_rs2) begin
                if (!mem_is_load) forward_b = 2;
            end else if (wb_valid && wb_reg_write && wb_rd != 0 && wb_rd == ex_rs2)
                forward_b = 1;
        end
    end
    assign load_stall = id_valid && idex_valid && idex_mem_read && idex_rd != 0 &&
        ((id_uses_rs1 && id_rs1 == idex_rd) || (id_uses_rs2 && id_rs2 == idex_rd));
endmodule
