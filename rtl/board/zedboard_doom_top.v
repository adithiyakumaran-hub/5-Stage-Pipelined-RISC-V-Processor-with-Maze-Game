`timescale 1ns/1ps
// ZedBoard PL top. The center button restarts the game.
module zedboard_doom_top #(parameter PROGRAM_FILE = "doom_game.mem") (
    input wire clk_100,
    input wire [4:0] btn,
    input wire [7:0] sw,
    output wire [7:0] led,
    output wire [3:0] vga_r, vga_g, vga_b,
    output wire vga_hsync, vga_vsync
);
    wire feedback_raw, feedback, pixel_raw, pixel_clk, locked;
    wire clock_in, cpu_clk;
    IBUF input_buffer (.I(clk_100), .O(clock_in));
    BUFG cpu_buffer (.I(clock_in), .O(cpu_clk));
    // 100 MHz * 7.875 / 31.25 = 25.2 MHz.
    MMCME2_BASE #(
        .CLKIN1_PERIOD(10.0), .CLKFBOUT_MULT_F(7.875),
        .DIVCLK_DIVIDE(1), .CLKOUT0_DIVIDE_F(31.250),
        .CLKOUT0_DUTY_CYCLE(0.5), .STARTUP_WAIT("FALSE")
    ) mmcm (
        .CLKIN1(clock_in), .CLKFBIN(feedback), .CLKFBOUT(feedback_raw),
        .CLKOUT0(pixel_raw), .LOCKED(locked), .RST(1'b0), .PWRDWN(1'b0)
    );
    BUFG feedback_buffer (.I(feedback_raw), .O(feedback));
    BUFG pixel_buffer (.I(pixel_raw), .O(pixel_clk));
    wire cpu_rst, pixel_rst;
    reset_release cpu_reset (.clk(cpu_clk), .reset_n(locked), .rst(cpu_rst));
    reset_release pixel_reset (.clk(pixel_clk), .reset_n(locked), .rst(pixel_rst));
    wire [4:0] buttons;
    wire [7:0] switches;
    board_inputs controls (.clk(cpu_clk), .rst(cpu_rst), .raw_buttons(btn),
        .raw_switches(sw), .buttons(buttons), .switches(switches));
    maze_video_system #(.PROGRAM_FILE(PROGRAM_FILE), .CLOCK_HZ(100000000)) game (
        .clk(cpu_clk), .rst(cpu_rst), .pixel_clk(pixel_clk), .pixel_rst(pixel_rst),
        .buttons(buttons), .switches(switches), .leds(led),
        .vga_r(vga_r), .vga_g(vga_g), .vga_b(vga_b),
        .vga_hsync(vga_hsync), .vga_vsync(vga_vsync)
    );
endmodule

