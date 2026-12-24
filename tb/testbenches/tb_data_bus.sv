`timescale 1ns/1ps
module tb_data_bus;
    reg clk = 0, rst = 1, en = 0, we = 0, frame_tick = 0;
    always #5 clk = ~clk;
    reg [31:0] addr = 0, wdata = 0;
    reg [4:0] buttons = 0;
    reg [7:0] switches = 0;
    reg [31:0] cycles = 0, instret = 0, stalls = 0, forwards = 0, flushes = 0;
    wire [31:0] rdata, frames, fps;
    wire [7:0] leds;
    reg [31:0] expected_read, expected_frames, expected_fps;
    reg [7:0] expected_leds;
    reg [344:0] vectors [0:255];
    integer i;

    data_bus #(.CLOCK_HZ(8)) dut (.clk(clk), .rst(rst), .tile_pixel_clk(clk), .tile_video_en(1'b0),
        .tile_video_addr(8'b0), .tile_video_data(), .en(en), .we(we),
        .addr(addr), .wdata(wdata), .rdata(rdata), .buttons(buttons), .switches(switches),
        .leds(leds), .cycles(cycles), .instret(instret), .stalls(stalls),
        .forwards(forwards), .flushes(flushes), .frame_tick(frame_tick),
        .frames(frames), .fps(fps));

    initial begin
        $readmemh("mmio_vectors.mem", vectors);
        for (i = 0; i < 256; i = i + 1) begin
            @(negedge clk);
            {rst, en, we, addr, wdata, buttons, switches, frame_tick, cycles, instret,
             stalls, forwards, flushes, expected_read, expected_leds, expected_frames,
             expected_fps} = vectors[i];
            @(posedge clk);
            #1;
            if ((^vectors[i] === 1'bx) ||
                {rdata, leds, frames, fps} !== {expected_read, expected_leds, expected_frames, expected_fps})
                $fatal(1, "FAIL MMIO vector %0d addr=%h read=%h expected=%h leds=%h frames=%d fps=%d",
                       i, addr, rdata, expected_read, leds, frames, fps);
        end
        $display("PASS: 256 data-bus/MMIO vectors");
        $finish;
    end
endmodule

