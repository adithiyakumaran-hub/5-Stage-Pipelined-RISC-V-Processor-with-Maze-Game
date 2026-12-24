"""Build deterministic Doom Maze levels and assemble the RV32I game program."""
from collections import deque
from pathlib import Path
import random
from generate_decoder_vectors import encode

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "sim" / "vectors"
W, H = 16, 12

def make_maze(seed, loops):
    rng = random.Random(seed)
    grid = [[1] * W for _ in range(H)]
    grid[1][1] = 0
    stack = [(1, 1)]
    while stack:
        x, y = stack[-1]
        choices = [(x+dx, y+dy, dx, dy) for dx, dy in ((0,-2),(2,0),(0,2),(-2,0))
                   if 1 <= x+dx <= 13 and 1 <= y+dy <= 9 and grid[y+dy][x+dx]]
        if not choices:
            stack.pop()
            continue
        nx, ny, dx, dy = rng.choice(choices)
        grid[y+dy//2][x+dx//2] = grid[ny][nx] = 0
        stack.append((nx, ny))
    openings = [(x,y) for y in range(1,10) for x in range(1,14)
                if grid[y][x] and ((x%2 == 0 and y%2 == 1 and not grid[y][x-1] and not grid[y][x+1])
                or (x%2 == 1 and y%2 == 0 and not grid[y-1][x] and not grid[y+1][x]))]
    rng.shuffle(openings)
    for x,y in openings[:loops]:
        grid[y][x] = 0
    distance = {(1,1): 0}
    queue = deque([(1,1)])
    while queue:
        x,y = queue.popleft()
        for nx,ny in ((x,y-1),(x+1,y),(x,y+1),(x-1,y)):
            if 0 <= nx < W and 0 <= ny < H and not grid[ny][nx] and (nx,ny) not in distance:
                distance[nx,ny] = distance[x,y]+1
                queue.append((nx,ny))
    goal = max(distance, key=distance.get)
    return grid, goal[1]*W+goal[0], distance[goal]

class Assembler:
    def __init__(self):
        self.ops, self.labels = [], {}
    def emit(self, op, rd=0, a=0, b=0, imm=0):
        self.ops.append((op,rd,a,b,imm))
    def label(self, name):
        assert name not in self.labels
        self.labels[name] = len(self.ops)*4
    def branch(self, op, a, b, target):
        self.emit(op, 0, a, b, target)
    def jump(self, target):
        self.emit("jal", 0, 0, 0, target)
    def li(self, rd, value):
        lo = ((value+2048) & 4095)-2048
        hi = (value-lo) & 0xffffffff
        if hi:
            self.emit("lui", rd, 0, 0, hi)
            if lo: self.emit("addi", rd, rd, 0, lo)
        else:
            self.emit("addi", rd, 0, 0, lo)
    def finish(self):
        words = []
        for i,(op,rd,a,b,imm) in enumerate(self.ops):
            if isinstance(imm,str):
                imm = self.labels[imm] - i*4
                assert -4096 <= imm <= 4094 if op in ("beq","bne") else -1048576 <= imm <= 1048574
            words.append(encode(op,rd,a,b,imm)[0])
        assert len(words) <= 256, len(words)
        return words

def build(levels):
    p = Assembler()
    e, br, j, label, li = p.emit, p.branch, p.jump, p.label, p.li
    # x1 IO, x2 tile display, x3 BFS wall map, x4 data RAM
    li(1,0x40000000); li(2,0x40001000); e("addi",3,1,0,256); li(4,0x10000)
    label("restart")
    li(6,2); e("sw",0,1,6,0x20)  # Cancel any in-flight search before map writes.
    e("lw",5,1,0,4); e("andi",28,5,0,6)
    br("beq",28,0,"easy")
    li(6,2); br("beq",28,6,"medium")
    j("hard")
    for number,(name,(grid,goal,_)) in enumerate(zip(("easy","medium","hard"),levels),1):
        label(name)
        li(20,number); li(26,goal)
        for row in range(1,10):
            mask = sum(grid[row][col]<<col for col in range(W))
            li(9,mask); e("sw",0,4,9,row*4)
        j("initialize")
    label("initialize")
    li(9,-1)
    for row in (0,10,11): e("sw",0,4,9,row*4)
    e("sw",0,1,20,0x40); e("sw",0,1,20,8)
    e("addi",5,4,0,0)
    e("addi",23,4,0,64); e("addi",14,2,0,0); e("addi",15,3,0,0)
    li(8,H)
    label("row")
    e("lw",9,5,0,0); li(10,1); li(11,W)
    label("cell")
    e("and",13,9,10); br("beq",13,0,"floor")
    li(12,1); li(21,1); j("store")
    label("floor"); li(12,0); li(21,0)
    label("store")
    e("sw",0,23,12,0); e("sw",0,14,21,0); e("sw",0,15,12,0)
    for r in (23,14,15): e("addi",r,r,0,4)
    e("add",10,10,10); e("addi",11,11,0,-1); br("bne",11,0,"cell")
    e("addi",5,5,0,4); e("addi",8,8,0,-1); br("bne",8,0,"row")
    # Position is kept both as a byte offset and as a BFS tile index.
    li(24,17); li(16,68)
    e("add",17,26,26); e("add",17,17,17)
    e("add",21,2,17); li(6,3); e("sw",0,21,6,0)
    e("add",21,2,16); li(6,2); e("sw",0,21,6,0)
    e("sw",0,1,24,0x30); e("sw",0,1,26,0x38)
    e("lw",19,1,0,0); li(29,0); li(30,0)
    # Reuse the row-mask storage as a direction-to-byte-offset table.
    for offset,delta in enumerate((-64,4,64,-4)):
        li(13,delta); e("sw",0,4,13,offset*4)
    label("poll")
    e("lw",5,1,0,4); e("andi",6,5,0,6); br("bne",6,28,"restart")
    br("bne",29,0,"buttons")
    e("andi",6,5,0,1); br("beq",6,0,"hint_off")
    e("lw",6,1,0,0x24); e("andi",13,6,0,1); br("bne",13,0,"buttons")
    e("andi",13,6,0,2); br("bne",13,0,"hint_ready")
    li(13,1); e("sw",0,1,13,0x20); j("buttons")
    label("hint_ready")
    e("lw",6,1,0,0x2c); e("andi",13,6,0,256); br("beq",13,0,"hint_off")
    e("andi",6,6,0,3); e("add",6,6,6); e("add",6,6,6)
    e("add",6,4,6); e("lw",13,6,0,0); e("add",22,16,13)
    br("beq",22,17,"hint_off"); br("beq",22,30,"buttons")
    br("beq",30,0,"hint_draw")
    e("add",21,2,30); e("sw",0,21,0,0)
    label("hint_draw")
    e("add",21,2,22); li(13,4); e("sw",0,21,13,0)
    e("addi",30,22,0,0); j("buttons")
    label("hint_off")
    br("beq",30,0,"buttons")
    e("add",21,2,30); e("sw",0,21,0,0); li(30,0)
    label("buttons")
    e("lw",5,1,0,0)
    br("beq",5,19,"poll")
    e("addi",19,5,0,0)
    e("andi",6,5,0,16); br("bne",6,0,"restart")
    br("bne",29,0,"poll")
    for bit,name in ((1,"up"),(2,"right"),(4,"down"),(8,"left")):
        e("andi",6,5,0,bit); br("bne",6,0,name)
    j("poll")
    for name,byte_delta,index_delta in (("up",-64,-16),("right",4,1),("down",64,16),("left",-4,-1)):
        label(name); e("addi",22,16,0,byte_delta); e("addi",25,24,0,index_delta); j("move")
    label("move")
    e("add",23,4,22); e("lw",13,23,0,64); br("bne",13,0,"poll")
    li(6,2); e("sw",0,1,6,0x20)  # Cancel before updating the player endpoint.
    br("beq",30,0,"move_clear")
    e("add",21,2,30); e("sw",0,21,0,0); li(30,0)
    label("move_clear")
    e("add",21,2,16); e("sw",0,21,0,0)
    e("add",21,2,22); li(6,2); e("sw",0,21,6,0)
    e("addi",16,22,0,0); e("addi",24,25,0,0); e("sw",0,1,24,0x30)
    br("bne",16,17,"poll")
    li(29,1); e("addi",6,20,0,128); e("sw",0,1,6,8); j("poll")
    return p.finish()

def main():
    levels = [make_maze(11,10), make_maze(27,4), make_maze(43,0)]
    words = build(levels)
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT/"doom_game.mem").write_text("".join(f"{w:08x}\n" for w in words+[0]*(256-len(words))), encoding="ascii")
    for name,(_,goal,distance) in zip(("Easy","Medium","Hard"),levels):
        print(f"{name}: goal tile {goal}, shortest path {distance} moves")
    print(f"Generated {len(words)} instructions of 256")
if __name__ == "__main__":
    main()
