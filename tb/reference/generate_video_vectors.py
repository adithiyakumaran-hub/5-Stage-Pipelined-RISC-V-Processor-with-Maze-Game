"""Reference VGA timing, tile colors and a small CPU tile-write program."""
from pathlib import Path
import random
from generate_decoder_vectors import encode
from doom_art import screen_color, TITLE, GLYPHS

OUT = Path(__file__).resolve().parents[2] / "sim" / "vectors"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    tiles = [((i % 16) + 2 * (i // 16)) % 5 for i in range(192)]
    (OUT / "tile_pattern.mem").write_text("".join(f"{v:x}\n" for v in tiles), encoding="ascii")
    points = {0, 419999, 656, 751, 752, 490 * 800, 492 * 800}
    offsets = ((0, 0), (1, 1), (31, 31), (0, 16), (16, 0), (31, 16),
               (16, 31), (7, 16), (8, 8), (16, 16), (23, 23), (24, 16))
    for tile in range(192):
        for dx, dy in offsets:
            x = 64 + (tile % 16) * 32 + dx
            y = 48 + (tile // 16) * 32 + dy
            points.add(y * 800 + x)
    # Cover every sprite pixel and each title glyph cell.
    player = tiles.index(2)
    for sy in range(16):
        for sx in range(16):
            x = 64 + (player % 16) * 32 + sx * 2
            y = 48 + (player // 16) * 32 + sy * 2
            points.add(y * 800 + x)
    for ch in range(len(TITLE)):
        for row in range(7):
            for col in range(1, 6):
                points.add((8 + row * 4) * 800 + 176 + ch * 32 + col * 4)
    rng = random.Random(52)
    while len(points) < 4096:
        points.add(rng.randrange(800 * 525))
    lines = []
    for index in sorted(points):
        x, y = index % 800, index // 800
        hs, vs = int(not 656 <= x < 752), int(not 490 <= y < 492)
        packed = (index << 14) | (screen_color(x, y, tiles) << 2) | (hs << 1) | vs
        lines.append(f"{packed:09x}")
    (OUT / "vga_samples.mem").write_text("\n".join(lines) + "\n", encoding="ascii")
    ops = [("lui", 1, 0, 0, 0x40001000), ("addi", 2, 0, 0, 2),
           ("sw", 0, 1, 2, 0), ("lw", 3, 1, 0, 0), ("jal", 0, 0, 0, 0)]
    words = [encode(*op)[0] for op in ops]
    (OUT / "tile_program.mem").write_text("".join(f"{v:08x}\n" for v in words + [0] * (256-len(words))), encoding="ascii")
    print(f"Generated {len(points)} VGA samples, tile pattern and CPU program")


if __name__ == "__main__":
    main()

