`timescale 1ns/1ps
module tb_register_file;
    localparam integer COUNT = 256;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 1, we = 0;
    reg [4:0] rd = 0, rs1 = 0, rs2 = 0;
    reg [31:0] wd = 0;
    wire [31:0] rdata1, rdata2;
    reg [31:0] pre1, pre2, post1, post2;
    reg [176:0] vectors [0:COUNT-1];
    integer i;

    register_file dut (.clk(clk), .rst(rst), .we(we), .rd(rd), .wd(wd),
                       .rs1(rs1), .rs2(rs2), .rdata1(rdata1), .rdata2(rdata2));

    initial begin
        $readmemh("register_file_vectors.mem", vectors);
        repeat (2) @(posedge clk);
        for (i = 0; i < COUNT; i = i + 1) begin
            @(negedge clk);
            {rst, we, rd, wd, rs1, rs2, pre1, pre2, post1, post2} = vectors[i];
            #1;
            if ((^vectors[i] === 1'bx) || rdata1 !== pre1 || rdata2 !== pre2)
                $fatal(1, "FAIL before edge vector %0d: expected %h %h got %h %h",
                       i, pre1, pre2, rdata1, rdata2);
            @(posedge clk);
            #1;
            if (rdata1 !== post1 || rdata2 !== post2)
                $fatal(1, "FAIL after edge vector %0d: expected %h %h got %h %h",
                       i, post1, post2, rdata1, rdata2);
        end
        $display("PASS: %0d register-file vectors", COUNT);
        $finish;
    end
endmodule
