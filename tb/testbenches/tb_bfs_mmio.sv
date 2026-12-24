`timescale 1ns/1ps
module tb_bfs_mmio;
    reg clk=0, rst=1, en=0, we=0;
    always #5 clk=~clk;
    reg [31:0] addr=0, wdata=0;
    reg [7:0] switches=1;
    wire [31:0] rdata, frames, fps;
    wire [7:0] leds;
    reg [31:0] value;
    integer i, polls;
    data_bus dut (.clk(clk), .rst(rst), .tile_pixel_clk(clk), .tile_video_en(1'b0),
        .tile_video_addr(8'b0), .tile_video_data(), .en(en), .we(we), .addr(addr),
        .wdata(wdata), .rdata(rdata), .buttons(5'b0), .switches(switches),
        .leds(leds), .cycles(32'b0), .instret(32'b0), .stalls(32'b0),
        .forwards(32'b0), .flushes(32'b0), .frame_tick(1'b0), .frames(frames), .fps(fps));

    task write_word(input [31:0] a, input [31:0] d);
        begin @(negedge clk); en=1; we=1; addr=a; wdata=d;
              @(posedge clk); #1; end
    endtask
    task read_word(input [31:0] a, output [31:0] d);
        begin @(negedge clk); en=1; we=0; addr=a;
              @(posedge clk); #1; d=rdata; end
    endtask
    task wait_done;
        begin
            value=0; polls=0;
            while (!value[1] && polls<20000) begin
                read_word(32'h40000024, value); polls=polls+1;
            end
            if (!value[1] || !value[2]) $fatal(1, "BFS MMIO did not find path status=%h", value);
        end
    endtask
    initial begin
        repeat (2) @(negedge clk);
        rst=0;
        for (i=0; i<192; i=i+1)
            write_word(32'h40000100 + 4*i, (i==18 || i==1) ? 1 : 0);
        write_word(32'h40000030,17);
        write_word(32'h40000038,19);
        write_word(32'h40000020,1);
        wait_done;
        read_word(32'h4000002c,value);
        if (value !== 32'h102) $fatal(1, "FAIL detour hint %h",value);
        write_word(32'h40000100 + 4*18,0);
        read_word(32'h40000024,value);
        if (value !== 0) $fatal(1, "FAIL stale status after map update");
        write_word(32'h40000020,1);
        wait_done;
        read_word(32'h4000002c,value);
        if (value !== 32'h101) $fatal(1, "FAIL direct hint %h",value);
        @(negedge clk); switches=0; en=0;
        @(posedge clk); #1;
        read_word(32'h4000002c,value);
        if (value !== 0) $fatal(1, "FAIL disabled hint");
        $display("PASS: BFS MMIO detour, map update, direct hint and switch disable");
        $finish;
    end
endmodule


