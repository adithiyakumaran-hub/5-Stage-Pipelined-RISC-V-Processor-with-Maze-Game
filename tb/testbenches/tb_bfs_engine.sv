`timescale 1ns/1ps
module tb_bfs_engine;
    reg clk=0, rst=1, enable=1, start=0, invalidate=0, tile_we=0, tile_wall=1;
    always #5 clk=~clk;
    reg [7:0] source=0, goal=0, tile_addr=0;
    wire busy, done, found, has_step;
    wire [1:0] direction;
    reg [211:0] vectors [0:31];
    reg [191:0] walls;
    reg exp_found, exp_step;
    reg [1:0] exp_dir;
    integer c, t, wait_cycles;
    bfs_engine dut (.clk(clk), .rst(rst), .enable(enable), .start(start), .cancel(1'b0),
        .invalidate(invalidate), .start_tile(source), .goal_tile(goal),
        .tile_we(tile_we), .tile_addr(tile_addr), .tile_wall(tile_wall),
        .busy(busy), .done(done), .found(found), .has_step(has_step), .direction(direction));

    initial begin
        $readmemh("bfs_vectors.mem", vectors);
        repeat (2) @(negedge clk);
        rst=0;
        for (c=0; c<32; c=c+1) begin
            {walls, source, goal, exp_found, exp_step, exp_dir} = vectors[c];
            for (t=0; t<192; t=t+1) begin
                @(negedge clk);
                tile_we=1; tile_addr=t; tile_wall=walls[t]; invalidate=1;
            end
            @(negedge clk);
            tile_we=0; invalidate=0; start=1;
            @(negedge clk);
            start=0; wait_cycles=0;
            while (!done) begin
                @(negedge clk);
                wait_cycles=wait_cycles+1;
                if (wait_cycles>20000) $fatal(1, "BFS timeout case %0d", c);
            end
            if ((^vectors[c] === 1'bx) || {found,has_step,direction} !== {exp_found,exp_step,exp_dir})
                $fatal(1, "FAIL BFS case %0d found=%b step=%b dir=%d expected=%b%b%d",
                    c, found, has_step, direction, exp_found, exp_step, exp_dir);
        end
        @(negedge clk); tile_we=1; tile_addr=0; tile_wall=0; invalidate=1;
        @(negedge clk); tile_we=0; invalidate=0; source=0; goal=191; start=1;
        @(negedge clk); start=0; enable=0;
        @(negedge clk);
        if (busy || done || found || has_step) $fatal(1, "FAIL BFS cancellation");
        $display("PASS: 32 BFS reference maps and cancellation");
        $finish;
    end
endmodule
