"""Reference BFS for a 16 x 12 wall map, using up/right/down/left tie order."""
from collections import deque
from pathlib import Path
import random

OUT = Path(__file__).resolve().parents[2] / "sim" / "vectors" / "bfs_vectors.mem"
W, H = 16, 12
N = W * H


def search(walls, start, goal):
    if not (0 <= start < N and 0 <= goal < N) or walls[start] or walls[goal]:
        return 0, 0, 0
    if start == goal:
        return 1, 0, 0
    queue = deque([(start, 0)])
    seen = {start}
    for_pop = ((0, -1), (1, 0), (0, 1), (-1, 0))
    while queue:
        tile, first = queue.popleft()
        if tile == goal:
            return 1, 1, first
        x, y = tile % W, tile // W
        for direction, (dx, dy) in enumerate(for_pop):
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H:
                nxt = ny * W + nx
                if not walls[nxt] and nxt not in seen:
                    seen.add(nxt)
                    queue.append((nxt, direction if tile == start else first))
    return 0, 0, 0


def main():
    rng = random.Random(44)
    open_map = [0] * N
    barrier = [int(i % W == 8) for i in range(N)]
    detour = [0] * N
    detour[18] = 1
    cases = [(open_map, 0, 191), (open_map, 17, 17), (barrier, 0, 15),
             (detour, 17, 19), ([1] * N, 0, 0), (open_map, 200, 0),
             (open_map, 0, 255), (open_map, 191, 0)]
    for _ in range(24):
        walls = [int(rng.random() < rng.choice((0.15, 0.3, 0.45))) for _ in range(N)]
        start, goal = rng.randrange(N), rng.randrange(N)
        walls[start] = walls[goal] = 0
        cases.append((walls, start, goal))
    lines = []
    for walls, start, goal in cases:
        found, has_step, direction = search(walls, start, goal)
        bits = sum(wall << i for i, wall in enumerate(walls))
        packed = (bits << 20) | (start << 12) | (goal << 4) | (found << 3) | (has_step << 2) | direction
        lines.append(f"{packed:053x}")
    OUT.write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"Generated {len(lines)} BFS vectors")


if __name__ == "__main__":
    main()
