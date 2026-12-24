`timescale 1ns/1ps
module tb_doom_game;
    reg clk=0, rst=1;
    always #5 clk=~clk;
    reg [4:0] buttons=0;
    reg [7:0] switches=0;
    wire [7:0] leds;
    wire [1:0] level_code;
    cpu_memory_system #(.PROGRAM_FILE("doom_game.mem")) dut (
        .clk(clk), .rst(rst), .buttons(buttons), .switches(switches),
        .frame_tick(1'b0), .tile_pixel_clk(clk), .tile_video_en(1'b0),
        .tile_video_addr(8'b0), .leds(leds), .level_code(level_code)
    );
    reg walls [0:575];
    reg [31:0] paths [0:575];
    reg [7:0] goals [0:2];
    integer level, i, pos, oldpos, d, count, timeout;
    integer goal_writes=0;
    always @(posedge clk)
        if (!rst && dut.dmem_en && dut.dmem_we && dut.dmem_addr == 32'h40000038)
            goal_writes=goal_writes+1;
    task wait_goal_write;
        begin
            timeout=0;
            while (!(dut.dmem_en && dut.dmem_we && dut.dmem_addr == 32'h40000038)) begin
                @(negedge clk); timeout=timeout+1;
                if (timeout>50000) $fatal(1,"FAIL initialization timeout level %0d",level);
            end
            @(posedge clk);
            repeat (30) @(negedge clk);
        end
    endtask
    task pulse;
        input integer dir;
        begin
            buttons=5'b00001 << dir;
            repeat (80) @(negedge clk);
            buttons=0;
            repeat (80) @(negedge clk);
        end
    endtask
    initial begin
        $readmemh("doom_levels.mem",walls);
        $readmemh("doom_paths.mem",paths);
        $readmemh("doom_goals.mem",goals);
        repeat (4) @(negedge clk);
        rst=0;
        for (level=0; level<3; level=level+1) begin
            switches=level*2;
            wait_goal_write;
            if (level_code !== level+1) $fatal(1,"FAIL level code %0d",level_code);
            for (i=0;i<192;i=i+1) begin
                if (dut.data.bfs.engine.walls[i] !== walls[level*192+i])
                    $fatal(1,"FAIL BFS wall level %0d tile %0d",level,i);
                if (dut.data.ram.storage[16+i] !== {31'b0,walls[level*192+i]})
                    $fatal(1,"FAIL collision map level %0d tile %0d",level,i);
                if (dut.data.tiles.tiles[i] !== (i==17 ? 3'd2 : i==goals[level] ? 3'd3 :
                       walls[level*192+i] ? 3'd1 : 3'd0))
                    $fatal(1,"FAIL display map level %0d tile %0d",level,i);
            end
            pulse(0);
            if (dut.data.tiles.tiles[17] !== 3'd2) $fatal(1,"FAIL wall collision");
            pos=17; count=0;
            while (paths[level*192+count] != 32'hffffffff) begin
                d=paths[level*192+count]; oldpos=pos;
                case (d)
                    0: pos=pos-16;
                    1: pos=pos+1;
                    2: pos=pos+16;
                    3: pos=pos-1;
                    default: $fatal(1,"FAIL bad path");
                endcase
                pulse(d);
                if (dut.data.tiles.tiles[pos] !== 3'd2 || dut.data.tiles.tiles[oldpos] !== 3'd0)
                    $fatal(1,"FAIL move level %0d step %0d pos %0d",level,count,pos);
                count=count+1;
            end
            if (pos != goals[level] || !leds[7]) $fatal(1,"FAIL win level %0d",level);
            $display("PASS level %0d: map, collision, %0d moves and win",level+1,count);
        end
        buttons=5'b10000;
        wait_goal_write;
        repeat (10000) @(negedge clk);
        if (goal_writes != 4 || leds[7] || dut.data.tiles.tiles[17] !== 3'd2)
            $fatal(1,"FAIL held restart");
        buttons=0;
        $display("PASS: Doom Easy/Medium/Hard game");
        $finish;
    end
endmodule
