`timescale 1ns/1ps
// Synchronize lock loss and reset release in each clock domain.
module reset_release(input wire clk, input wire reset_n, output reg rst = 1'b1);
    (* ASYNC_REG = "TRUE" *) reg [2:0] pipe = 0;
    always @(posedge clk or negedge reset_n)
        if (!reset_n) pipe <= 0;
        else pipe <= {pipe[1:0], 1'b1};
    // RAM enables use this synchronous reset output.
    always @(posedge clk) rst <= !pipe[2];
endmodule

// Synchronize switches and debounce each button in the CPU clock domain.
module board_inputs #(parameter DEBOUNCE_CYCLES = 2000000) (
    input wire clk, rst,
    input wire [4:0] raw_buttons,
    input wire [7:0] raw_switches,
    output reg [4:0] buttons,
    output wire [7:0] switches
);
    localparam CW = DEBOUNCE_CYCLES <= 1 ? 1 : $clog2(DEBOUNCE_CYCLES);
    (* ASYNC_REG = "TRUE" *) reg [4:0] btn_meta, btn_sync;
    (* ASYNC_REG = "TRUE" *) reg [7:0] sw_meta, sw_sync;
    reg [CW-1:0] count [0:4];
    integer i;
    always @(posedge clk) begin
        if (rst) begin
            btn_meta <= 0; btn_sync <= 0; sw_meta <= 0; sw_sync <= 0;
            buttons <= 0;
            for (i=0; i<5; i=i+1) count[i] <= 0;
        end else begin
            btn_meta <= raw_buttons; btn_sync <= btn_meta;
            sw_meta <= raw_switches; sw_sync <= sw_meta;
            for (i=0; i<5; i=i+1) begin
                if (btn_sync[i] == buttons[i]) count[i] <= 0;
                else if (count[i] == DEBOUNCE_CYCLES-1) begin
                    buttons[i] <= btn_sync[i]; count[i] <= 0;
                end else count[i] <= count[i]+1'b1;
            end
        end
    end
    assign switches = sw_sync;
endmodule
