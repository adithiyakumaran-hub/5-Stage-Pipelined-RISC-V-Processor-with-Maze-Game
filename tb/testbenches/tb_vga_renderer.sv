`timescale 1ns/1ps
module tb_vga_renderer;
    reg cpu_clk=0, pixel_clk=0, rst=1;
    always #5 cpu_clk=~cpu_clk;
    always #20 pixel_clk=~pixel_clk;
    reg cpu_en=0, cpu_we=0;
    reg [7:0] cpu_addr=0;
    reg [2:0] cpu_wdata=0;
    wire [2:0] cpu_rdata, video_data;
    wire video_en, hs, vs, toggle, tick;
    wire [7:0] video_addr;
    wire [11:0] rgb;
    reg [2:0] pattern [0:191];
    reg [32:0] samples [0:4095];
    integer i, p, ptr=0, ticks=0;
    reg expected_hs, expected_vs;

    tile_ram tiles (.cpu_clk(cpu_clk), .cpu_en(cpu_en), .cpu_we(cpu_we),
        .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata), .cpu_rdata(cpu_rdata),
        .video_clk(pixel_clk), .video_en(video_en), .video_addr(video_addr), .video_data(video_data));
    vga_renderer renderer (.pixel_clk(pixel_clk), .pixel_rst(rst), .video_en(video_en),
        .video_addr(video_addr), .video_data(video_data), .level_code(2'b0), .rgb(rgb), .hsync(hs),
        .vsync(vs), .frame_toggle(toggle));
    frame_cdc cdc (.clk(cpu_clk), .rst(rst), .frame_toggle(toggle), .frame_tick(tick));
    always @(posedge cpu_clk) if (!rst && tick) ticks=ticks+1;

    initial begin
        $readmemh("tile_pattern.mem", pattern);
        $readmemh("vga_samples.mem", samples);
        for (i=0; i<192; i=i+1) begin
            @(negedge cpu_clk); cpu_en=1; cpu_we=1; cpu_addr=i; cpu_wdata=pattern[i];
        end
        for (i=0; i<192; i=i+1) begin
            @(negedge cpu_clk); cpu_en=1; cpu_we=0; cpu_addr=i;
            @(posedge cpu_clk); #1;
            if (cpu_rdata !== pattern[i]) $fatal(1, "FAIL tile read %0d", i);
        end
        @(negedge cpu_clk); cpu_en=0;
        @(negedge pixel_clk); rst=0;
        for (p=0; p<420000; p=p+1) begin
            @(posedge pixel_clk); #1;
            expected_hs = !((p%800)>=656 && (p%800)<752);
            expected_vs = !((p/800)>=490 && (p/800)<492);
            if ({hs,vs} !== {expected_hs,expected_vs})
                $fatal(1, "FAIL VGA sync pixel %0d", p);
            if (ptr<4096 && samples[ptr][32:14] == p) begin
                if ((^samples[ptr] === 1'bx) || {rgb,hs,vs} !== samples[ptr][13:0])
                    $fatal(1, "FAIL VGA pixel %0d rgb=%h expected=%h", p, rgb, samples[ptr][13:0]);
                ptr=ptr+1;
            end
        end
        if (ptr != 4096) $fatal(1, "FAIL sample coverage %0d",ptr);
        repeat (6) @(posedge cpu_clk);
        #1;
        if (ticks != 1) $fatal(1, "FAIL frame CDC count %0d", ticks);
        @(negedge cpu_clk); cpu_en=1; cpu_we=1; cpu_addr=0; cpu_wdata=2;
        @(negedge cpu_clk); cpu_en=0; cpu_we=0;
        while (!(renderer.x == 76 && renderer.y == 56)) @(negedge pixel_clk);
        @(posedge pixel_clk); #1;
        if (rgb !== 12'hfc3) $fatal(1, "FAIL live tile update rgb=%h", rgb);
        $display("PASS: VGA frame timing, 4096 color samples, tile RAM and frame CDC");
        $finish;
    end
endmodule


