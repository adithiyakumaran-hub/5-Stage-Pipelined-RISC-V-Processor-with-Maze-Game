`timescale 1ns/1ps
module tb_sync_bram;
    reg clk = 0, en = 0, we = 0;
    reg [7:0] addr = 0;
    reg [31:0] wdata = 0, expected;
    wire [31:0] rdata;
    reg [73:0] vectors [0:127];
    integer i;
    always #5 clk = ~clk;
    sync_bram #(.ADDR_WIDTH(8)) dut (.clk(clk), .en(en), .we(we),
        .addr(addr), .wdata(wdata), .rdata(rdata));

    initial begin
        $readmemh("bram_vectors.mem", vectors);
        for (i = 0; i < 128; i = i + 1) begin
            @(negedge clk);
            {en, we, addr, wdata, expected} = vectors[i];
            @(posedge clk);
            #1;
            if ((^vectors[i] === 1'bx) || rdata !== expected)
                $fatal(1, "FAIL BRAM vector %0d got=%h expected=%h", i, rdata, expected);
        end
        $display("PASS: 128 BRAM vectors");
        $finish;
    end
endmodule
