`timescale 1ns/1ps
module tb_doom_hints;
    reg clk=0, rst=1;
    always #5 clk=~clk;
    reg [4:0] buttons=0;
    reg [7:0] switches=0;
    wire [1:0] level_code;
    cpu_memory_system #(.PROGRAM_FILE("doom_game.mem")) dut (
        .clk(clk), .rst(rst), .buttons(buttons), .switches(switches),
        .frame_tick(1'b0), .tile_pixel_clk(clk), .tile_video_en(1'b0),
        .tile_video_addr(8'b0), .level_code(level_code)
    );
    reg walls [0:575];
    reg [31:0] paths [0:575];
    integer level, pos, target, dir, i, n;
    function integer advance;
        input integer p, d;
        begin
            case (d)
                0: advance=p-16;
                1: advance=p+1;
                2: advance=p+16;
                3: advance=p-1;
                default: advance=-1;
            endcase
        end
    endfunction
    task wait_init;
        begin
            n=0;
            while (!(dut.dmem_en && dut.dmem_we && dut.dmem_addr == 32'h40000038)) begin
                @(negedge clk); n=n+1;
                if (n>50000) $fatal(1,"FAIL init level %0d",level);
            end
            @(posedge clk); repeat (40) @(negedge clk);
        end
    endtask
    task wait_hint;
        input integer tile;
        begin
            n=0;
            while (dut.data.tiles.tiles[tile] !== 3'd4) begin
                @(negedge clk); n=n+1;
                if (n>30000) $fatal(1,"FAIL hint level %0d tile %0d",level,tile);
            end
        end
    endtask
    initial begin
        $readmemh("doom_levels.mem",walls);
        $readmemh("doom_paths.mem",paths);
        repeat (4) @(negedge clk); rst=0;
        for (level=0;level<3;level=level+1) begin
            switches=level*2+1;
            wait_init;
            if (level_code !== level+1) $fatal(1,"FAIL level code");
            pos=17; dir=paths[level*192]; target=advance(pos,dir);
            wait_hint(target);
            switches=level*2;
            repeat (200) @(negedge clk);
            for (i=0;i<192;i=i+1)
                if (dut.data.tiles.tiles[i] === 3'd4) $fatal(1,"FAIL stale hint");
            switches=level*2+1;
            wait_hint(target);
            buttons=5'b1 << dir;
            n=0;
            while (dut.data.bfs.player !== target[7:0]) begin
                @(negedge clk); n=n+1;
                if (n>1000) $fatal(1,"FAIL hinted move");
            end
            buttons=0;
            if (dut.data.tiles.tiles[target] !== 3'd2 || dut.data.tiles.tiles[pos] !== 3'd0)
                $fatal(1,"FAIL hint replacement");
            n=0;
            while (dut.data.bfs.engine.busy !== 1'b1) begin
                @(negedge clk); n=n+1;
                if (n>1000) $fatal(1,"FAIL search restart");
            end
            // Change level while the search is active to exercise cancellation.
            if (level==2) begin
                buttons=5'b10000;
                wait_init;
                buttons=0;
                if (dut.data.bfs.player !== 8'd17) $fatal(1,"FAIL restart during search");
            end
            $display("PASS hint level %0d: direction, toggle, move and active-search cancellation",level+1);
        end
        $display("PASS: Doom BFS gameplay hints");
        $finish;
    end
endmodule
