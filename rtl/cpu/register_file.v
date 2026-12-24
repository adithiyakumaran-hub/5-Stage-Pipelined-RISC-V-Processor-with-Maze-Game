`timescale 1ns/1ps
// Two combinational read ports and one synchronous write port.
module register_file (
    input  wire        clk,
    input  wire        rst,
    input  wire        we,
    input  wire [4:0]  rd,
    input  wire [31:0] wd,
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    output wire [31:0] rdata1,
    output wire [31:0] rdata2
);
    reg [31:0] regs [1:31];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 1; i < 32; i = i + 1)
                regs[i] <= 32'b0;
        end else if (we && rd != 5'd0) begin
            regs[rd] <= wd;
        end
    end

    // Bypass the write port for a same-cycle read of the destination.
    assign rdata1 = (rs1 == 5'd0) ? 32'b0 :
                    (!rst && we && rd == rs1) ? wd : regs[rs1];
    assign rdata2 = (rs2 == 5'd0) ? 32'b0 :
                    (!rst && we && rd == rs2) ? wd : regs[rs2];
endmodule
