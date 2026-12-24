"""Render an illustrative maze using the same 12-bit palette as the FPGA."""
from collections import deque
from pathlib import Path
import random
from PIL import Image
from doom_art import ROOT, screen_color

W, H = 16, 12


def make_maze():
    rng = random.Random(17)
    tiles = [1] * (W * H)
    start, goal = (1, 1), (13, 9)
    stack = [start]
    tiles[W + 1] = 0
    while stack:
        x, y = stack[-1]
        choices = [(x+dx, y+dy, dx, dy) for dx, dy in ((0,-2),(2,0),(0,2),(-2,0))
                   if 1 <= x+dx <= 13 and 1 <= y+dy <= 9 and tiles[(y+dy)*W+x+dx] == 1]
        if not choices:
            stack.pop()
            continue
        nx, ny, dx, dy = rng.choice(choices)
        tiles[(y+dy//2)*W+x+dx//2] = 0
        tiles[ny*W+nx] = 0
        stack.append((nx, ny))
    q = deque([start])
    parent = {start: None}
    while q:
        x, y = q.popleft()
        if (x, y) == goal:
            break
        for nx, ny in ((x,y-1),(x+1,y),(x,y+1),(x-1,y)):
            if 0 <= nx < W and 0 <= ny < H and tiles[ny*W+nx] == 0 and (nx,ny) not in parent:
                parent[(nx,ny)] = (x,y)
                q.append((nx,ny))
    path, p = [], goal
    while p != start:
        path.append(p)
        p = parent[p]
    for x, y in path[-3:-1]:
        tiles[y*W+x] = 4
    tiles[start[1]*W+start[0]] = 2
    tiles[goal[1]*W+goal[0]] = 3
    return tiles


def main():
    tiles = make_maze()
    image = Image.new("RGB", (640, 480))
    pixels = image.load()
    for y in range(480):
        for x in range(640):
            c = screen_color(x, y, tiles)
            pixels[x,y] = (((c >> 8) & 15)*17, ((c >> 4) & 15)*17, (c & 15)*17)
    path = ROOT / "docs" / "doom_maze_preview.png"
    image.save(path)
    print(f"Saved {path}")


if __name__ == "__main__":
    main()
