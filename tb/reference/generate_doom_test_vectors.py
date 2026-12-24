from pathlib import Path
from collections import deque
from generate_doom_game import make_maze, ROOT, W, H

def path_to_goal(grid, goal):
    q=deque([17]); paths={17:[]}
    while q:
        i=q.popleft()
        if i==goal: return paths[i]
        x,y=i%W,i//W
        for d,(dx,dy) in enumerate(((0,-1),(1,0),(0,1),(-1,0))):
            nx,ny=x+dx,y+dy
            if 0<=nx<W and 0<=ny<H and not grid[ny][nx]:
                n=ny*W+nx
                if n not in paths:
                    paths[n]=paths[i]+[d]; q.append(n)
    raise ValueError("unreachable")

def main():
    maps=[]; paths=[]; goals=[]
    for seed,loops in ((11,10),(27,4),(43,0)):
        grid,goal,_=make_maze(seed,loops)
        maps.extend(v for row in grid for v in row)
        p=path_to_goal(grid,goal)
        paths.extend(p+[0xffffffff]*(192-len(p)))
        goals.append(goal)
    out=ROOT/"tb/vectors"
    (out/"doom_levels.mem").write_text("".join(f"{v:x}\n" for v in maps),encoding="ascii")
    (out/"doom_paths.mem").write_text("".join(f"{v:08x}\n" for v in paths),encoding="ascii")
    (out/"doom_goals.mem").write_text("".join(f"{v:02x}\n" for v in goals),encoding="ascii")
if __name__=="__main__": main()

