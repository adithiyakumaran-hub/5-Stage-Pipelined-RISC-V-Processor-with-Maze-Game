`timescale 1ns/1ps
// Breadth-first search on a 16 by 12 grid. Directions: up, right, down, left.
module bfs_engine (
    input wire clk, rst, enable, start, cancel, invalidate,
    input wire [7:0] start_tile, goal_tile,
    input wire tile_we,
    input wire [7:0] tile_addr,
    input wire tile_wall,
    output reg busy, done, found, has_step,
    output reg [1:0] direction
);
    localparam IDLE=0, START_REQ=1, START_EVAL=2, POP_CHECK=3,
               POP_REQ=4, POP_USE=5, NEIGH=6, WALL_REQ=7,
               WALL_EVAL=8, ADVANCE=9;
    reg [3:0] state;
    reg [7:0] source, goal, current, probe;
    reg [1:0] first_dir, neighbor, probe_dir;
    reg [8:0] head, tail;
    reg [191:0] visited;
    reg [7:0] candidate;
    reg candidate_ok;

    // Map writes are accepted while idle. Reads take one clock.
    (* ram_style = "block" *) reg walls [0:191];
    reg wall_q;
    (* ram_style = "block" *) reg [9:0] queue [0:191]; // {first direction, tile index}
    reg [9:0] queue_q;
    wire [7:0] wall_read_addr = state == START_REQ ? source : probe;
    wire queue_first = state == START_EVAL && !wall_q && source != goal;
    wire queue_next = state == WALL_EVAL && !wall_q && !visited[probe];
    wire queue_we = !rst && enable && (queue_first || queue_next);
    wire [7:0] queue_waddr = queue_first ? 0 : tail[7:0];
    wire [9:0] queue_wdata = queue_first ? {2'b0, source} : {probe_dir, probe};
    integer i;
    initial for (i=0; i<192; i=i+1) walls[i] = 1'b1;

    always @(posedge clk) begin
        if (!rst && tile_we && !busy && tile_addr < 192)
            walls[tile_addr] <= tile_wall;
        if (state == START_REQ || state == WALL_REQ) wall_q <= walls[wall_read_addr];
        if (state == POP_REQ) queue_q <= queue[head[7:0]];
        if (queue_we) queue[queue_waddr] <= queue_wdata;
    end

    always @* begin
        candidate = current;
        candidate_ok = 0;
        case (neighbor)
            0: if (current >= 16) begin candidate = current - 16; candidate_ok = 1; end
            1: if (current[3:0] != 15) begin candidate = current + 1; candidate_ok = 1; end
            2: if (current < 176) begin candidate = current + 16; candidate_ok = 1; end
            3: if (current[3:0] != 0) begin candidate = current - 1; candidate_ok = 1; end
        endcase
    end

    always @(posedge clk) begin
        if (rst || !enable || cancel) begin
            state <= IDLE; busy <= 0; done <= 0; found <= 0; has_step <= 0;
            direction <= 0; source <= 0; goal <= 0; current <= 0; probe <= 0;
            first_dir <= 0; neighbor <= 0; probe_dir <= 0;
            head <= 0; tail <= 0; visited <= 0;
        end else if (invalidate && !busy) begin
            done <= 0; found <= 0; has_step <= 0; direction <= 0;
        end else if (start && !busy) begin
            source <= start_tile; goal <= goal_tile;
            visited <= 0; head <= 0; tail <= 0;
            done <= 0; found <= 0; has_step <= 0; direction <= 0;
            if (start_tile >= 192 || goal_tile >= 192) begin
                busy <= 0; done <= 1; state <= IDLE;
            end else begin
                busy <= 1; state <= START_REQ;
            end
        end else begin
            case (state)
                IDLE: begin end
                START_REQ: state <= START_EVAL;
                START_EVAL: begin
                    if (wall_q) begin busy <= 0; done <= 1; state <= IDLE; end
                    else if (source == goal) begin
                        busy <= 0; done <= 1; found <= 1; state <= IDLE;
                    end else begin
                        visited[source] <= 1;
                        head <= 0; tail <= 1; state <= POP_CHECK;
                    end
                end
                POP_CHECK: begin
                    if (head == tail) begin busy <= 0; done <= 1; state <= IDLE; end
                    else state <= POP_REQ;
                end
                POP_REQ: state <= POP_USE;
                POP_USE: begin
                    current <= queue_q[7:0]; first_dir <= queue_q[9:8];
                    head <= head + 1;
                    if (queue_q[7:0] == goal) begin
                        busy <= 0; done <= 1; found <= 1; has_step <= 1;
                        direction <= queue_q[9:8]; state <= IDLE;
                    end else begin neighbor <= 0; state <= NEIGH; end
                end
                NEIGH: begin
                    if (candidate_ok && !visited[candidate]) begin
                        probe <= candidate;
                        probe_dir <= current == source ? neighbor : first_dir;
                        state <= WALL_REQ;
                    end else state <= ADVANCE;
                end
                WALL_REQ: state <= WALL_EVAL;
                WALL_EVAL: begin
                    if (!wall_q && !visited[probe]) begin
                        visited[probe] <= 1; tail <= tail + 1;
                    end
                    state <= ADVANCE;
                end
                ADVANCE: begin
                    if (neighbor == 3) state <= POP_CHECK;
                    else begin neighbor <= neighbor + 1; state <= NEIGH; end
                end
                default: begin state <= IDLE; busy <= 0; done <= 0; end
            endcase
        end
    end
endmodule


