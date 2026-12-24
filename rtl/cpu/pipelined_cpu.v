`timescale 1ns/1ps
// Fixed-latency synchronous instruction and data memory interfaces.
module pipelined_cpu (
    input wire clk, rst,
    output wire imem_en,
    output wire [31:0] imem_addr,
    input wire [31:0] imem_rdata,
    output wire dmem_en, dmem_we,
    output wire [31:0] dmem_addr, dmem_wdata,
    input wire [31:0] dmem_rdata,
    output wire commit_valid, commit_we,
    output wire [31:0] commit_pc, commit_instr, commit_data,
    output wire [4:0] commit_rd,
    output reg [31:0] cycle_count, instret_count, stall_count, forward_count, flush_count
);
    reg [31:0] fetch_pc, if_pc;
    reg if_valid;
    wire [4:0] rs1, rs2, rd;
    wire [31:0] imm, rdata1, rdata2;
    wire dec_valid, uses1, uses2, reg_write, mem_read, mem_write;
    wire src_imm, src_zero;
    wire [1:0] alu_op, branch, jump;

    instruction_decoder decoder (.instr(imem_rdata), .rs1(rs1), .rs2(rs2), .rd(rd),
        .imm(imm), .valid(dec_valid), .uses_rs1(uses1), .uses_rs2(uses2),
        .reg_write(reg_write), .mem_read(mem_read), .mem_write(mem_write),
        .alu_src_imm(src_imm), .alu_src_zero(src_zero), .alu_op(alu_op),
        .branch(branch), .jump(jump));

    wire [31:0] wb_data;
    reg wb_valid, wb_reg_write, wb_mem_read;
    reg [4:0] wb_rd;
    reg [31:0] wb_pc, wb_instr, wb_result;
    wire wb_we = wb_valid && wb_reg_write && wb_rd != 0 && !rst;
    assign wb_data = wb_mem_read ? dmem_rdata : wb_result;
    register_file rf (.clk(clk), .rst(rst), .we(wb_we), .rd(wb_rd), .wd(wb_data),
        .rs1(rs1), .rs2(rs2), .rdata1(rdata1), .rdata2(rdata2));

    reg ex_valid, ex_uses1, ex_uses2, ex_reg_write, ex_mem_read, ex_mem_write;
    reg ex_src_imm, ex_src_zero;
    reg [1:0] ex_alu_op, ex_branch, ex_jump;
    reg [4:0] ex_rs1, ex_rs2, ex_rd;
    reg [31:0] ex_pc, ex_instr, ex_a, ex_b, ex_imm;

    reg mem_valid, mem_reg_write, mem_read_q, mem_write_q, mem_jump;
    reg [4:0] mem_rd;
    reg [31:0] mem_pc, mem_instr, mem_alu, mem_store, mem_link;
    wire [31:0] mem_result = mem_jump ? mem_link : mem_alu;
    wire [1:0] forward_a, forward_b;
    wire stall, redirect;
    hazard_unit hazards (.ex_valid(ex_valid), .ex_uses_rs1(ex_uses1), .ex_uses_rs2(ex_uses2),
        .ex_rs1(ex_rs1), .ex_rs2(ex_rs2), .mem_valid(mem_valid),
        .mem_reg_write(mem_reg_write), .mem_is_load(mem_read_q), .mem_rd(mem_rd),
        .wb_valid(wb_valid), .wb_reg_write(wb_reg_write), .wb_rd(wb_rd),
        .id_valid(if_valid && dec_valid), .id_uses_rs1(uses1), .id_uses_rs2(uses2),
        .id_rs1(rs1), .id_rs2(rs2), .idex_valid(ex_valid), .idex_mem_read(ex_mem_read),
        .idex_rd(ex_rd), .forward_a(forward_a), .forward_b(forward_b), .load_stall(stall));

    wire [31:0] a_fwd = forward_a == 2 ? mem_result : forward_a == 1 ? wb_data : ex_a;
    wire [31:0] b_fwd = forward_b == 2 ? mem_result : forward_b == 1 ? wb_data : ex_b;
    wire [31:0] alu_a = ex_src_zero ? 0 : a_fwd;
    wire [31:0] alu_b = ex_src_imm ? ex_imm : b_fwd;
    wire [31:0] alu_result;
    wire alu_zero;
    alu execute_alu (.a(alu_a), .b(alu_b), .op(ex_alu_op),
                     .result(alu_result), .zero(alu_zero));
    wire branch_taken = (ex_branch == 1 && a_fwd == b_fwd) ||
                        (ex_branch == 2 && a_fwd != b_fwd);
    assign redirect = ex_valid && (branch_taken || ex_jump != 0);
    wire [31:0] target = ex_jump == 2 ? (alu_result & 32'hfffffffe) : ex_pc + ex_imm;

    // The memory output register and if_pc form the IF/ID boundary.
    assign imem_en = !rst && !stall && !redirect;
    assign imem_addr = fetch_pc;
    assign dmem_en = !rst && mem_valid && (mem_read_q || mem_write_q);
    assign dmem_we = dmem_en && mem_write_q;
    assign dmem_addr = mem_alu;
    assign dmem_wdata = mem_store;

    assign commit_valid = wb_valid && !rst;
    assign commit_we = wb_we;
    assign commit_pc = wb_pc;
    assign commit_instr = wb_instr;
    assign commit_rd = wb_we ? wb_rd : 0;
    assign commit_data = wb_we ? wb_data : 0;

    always @(posedge clk) begin
        if (rst) begin
            fetch_pc <= 0; if_pc <= 0; if_valid <= 0;
            ex_valid <= 0; ex_uses1 <= 0; ex_uses2 <= 0;
            ex_reg_write <= 0; ex_mem_read <= 0; ex_mem_write <= 0;
            ex_src_imm <= 0; ex_src_zero <= 0; ex_alu_op <= 0;
            ex_branch <= 0; ex_jump <= 0; ex_rs1 <= 0; ex_rs2 <= 0; ex_rd <= 0;
            ex_pc <= 0; ex_instr <= 0; ex_a <= 0; ex_b <= 0; ex_imm <= 0;
            mem_valid <= 0; mem_reg_write <= 0; mem_read_q <= 0; mem_write_q <= 0;
            mem_jump <= 0; mem_rd <= 0; mem_pc <= 0; mem_instr <= 0;
            mem_alu <= 0; mem_store <= 0; mem_link <= 0;
            wb_valid <= 0; wb_reg_write <= 0; wb_mem_read <= 0;
            wb_rd <= 0; wb_pc <= 0; wb_instr <= 0; wb_result <= 0;
            cycle_count <= 0; instret_count <= 0; stall_count <= 0;
            forward_count <= 0; flush_count <= 0;
        end else begin
            cycle_count <= cycle_count + 1;
            if (wb_valid) instret_count <= instret_count + 1;
            if (stall && !redirect) stall_count <= stall_count + 1;
            if (redirect) flush_count <= flush_count + 1;
            forward_count <= forward_count + {31'b0, (forward_a != 0)} + {31'b0, (forward_b != 0)};

            if (redirect) begin
                fetch_pc <= target;
                if_valid <= 0;
            end else if (!stall) begin
                if_pc <= fetch_pc;
                if_valid <= 1;
                fetch_pc <= fetch_pc + 4;
            end

            ex_valid <= if_valid && dec_valid && !stall && !redirect;
            ex_uses1 <= uses1; ex_uses2 <= uses2;
            ex_reg_write <= reg_write; ex_mem_read <= mem_read; ex_mem_write <= mem_write;
            ex_src_imm <= src_imm; ex_src_zero <= src_zero; ex_alu_op <= alu_op;
            ex_branch <= branch; ex_jump <= jump;
            ex_rs1 <= rs1; ex_rs2 <= rs2; ex_rd <= rd;
            ex_pc <= if_pc; ex_instr <= imem_rdata;
            ex_a <= rdata1; ex_b <= rdata2; ex_imm <= imm;

            mem_valid <= ex_valid; mem_reg_write <= ex_reg_write;
            mem_read_q <= ex_mem_read; mem_write_q <= ex_mem_write;
            mem_jump <= ex_jump != 0; mem_rd <= ex_rd;
            mem_pc <= ex_pc; mem_instr <= ex_instr;
            mem_alu <= alu_result; mem_store <= b_fwd; mem_link <= ex_pc + 4;

            wb_valid <= mem_valid; wb_reg_write <= mem_reg_write;
            wb_mem_read <= mem_read_q; wb_rd <= mem_rd;
            wb_pc <= mem_pc; wb_instr <= mem_instr; wb_result <= mem_result;
        end
    end
endmodule
