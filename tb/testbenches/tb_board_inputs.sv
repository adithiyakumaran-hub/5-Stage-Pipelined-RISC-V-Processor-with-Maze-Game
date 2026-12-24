`timescale 1ns/1ps
module tb_board_inputs;
    reg clk=0, rst=1;
    reg done=0;
    initial begin : clock_driver
        forever begin
            #5;
            if (done) disable clock_driver;
            clk=~clk;
        end
    end
    reg [4:0] raw_buttons=0;
    reg [7:0] raw_switches=0;
    wire [4:0] buttons;
    wire [7:0] switches;
    reg lock_n=0;
    wire domain_rst;
    reset_release reset_test (.clk(clk), .reset_n(lock_n), .rst(domain_rst));
    board_inputs #(.DEBOUNCE_CYCLES(4)) dut (.clk(clk), .rst(rst),
        .raw_buttons(raw_buttons), .raw_switches(raw_switches),
        .buttons(buttons), .switches(switches));
    initial begin
        repeat (3) @(negedge clk);
        if (domain_rst !== 1'b1) $fatal(1,"FAIL initial reset");
        lock_n=1;
        repeat (5) @(negedge clk);
        if (domain_rst !== 1'b0) $fatal(1,"FAIL reset release");
        lock_n=0;
        repeat (2) @(negedge clk);
        if (domain_rst !== 1'b1) $fatal(1,"FAIL lock loss reset");
        rst=0;
        raw_buttons=1; @(negedge clk); raw_buttons=0;
        repeat (8) @(negedge clk);
        if (buttons !== 0) $fatal(1,"FAIL glitch rejected");
        raw_buttons=5'b10101; raw_switches=8'ha5;
        repeat (10) @(negedge clk);
        if (buttons !== 5'b10101 || switches !== 8'ha5) $fatal(1,"FAIL stable controls");
        raw_buttons=0;
        repeat (10) @(negedge clk);
        if (buttons !== 0) $fatal(1,"FAIL release");
        $display("PASS: ZedBoard input synchronization and debounce");
        done=1;
        $finish;
    end
endmodule


