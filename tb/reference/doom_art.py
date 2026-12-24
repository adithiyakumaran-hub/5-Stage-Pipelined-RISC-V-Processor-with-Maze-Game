"""Original pixel art and palette for the Doom-inspired industrial maze."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SPRITE = (ROOT / "assets" / "marine_sprite.txt").read_text(encoding="ascii").splitlines()
PALETTE = {".": 0, "K": 0x111, "D": 0x242, "G": 0x342, "A": 0x684,
           "L": 0x9a5, "H": 0xbc7, "V": 0xf60, "Y": 0xfc3, "B": 0x543}
GLYPHS = {
    "D": ("11110","10001","10001","10001","10001","10001","11110"),
    "O": ("01110","10001","10001","10001","10001","10001","01110"),
    "M": ("10001","11011","10101","10101","10001","10001","10001"),
    "A": ("01110","10001","10001","11111","10001","10001","10001"),
    "Z": ("11111","00001","00010","00100","01000","10000","11111"),
    "E": ("11111","10000","10000","11110","10000","10000","11111"),
    " ": ("00000",) * 7,
}
TITLE = "DOOM MAZE"


def background(x, y):
    if y < 4 or y >= 476:
        return 0xe50 if ((x >> 3) ^ (y >> 1)) & 1 else 0x631
    if 176 <= x < 464 and 8 <= y < 40:
        char, col, row = (x - 176) >> 5, ((x - 176) >> 2) & 7, (y - 8) >> 2
        if 1 <= col <= 5 and row < 7 and GLYPHS[TITLE[char]][row][col - 1] == "1":
            return 0xfd6 if row < 2 else 0xf62 if row < 4 else 0xb21
    if 60 <= x < 580 and 44 <= y < 436:
        return 0xe50 if ((x >> 2) ^ (y >> 2)) & 1 else 0x631
    if x < 12 or x >= 628:
        return 0xe40 if (x & 15) == ((y >> 2) & 15) else 0x310
    if (x >> 4 ^ y >> 4) & 3 == 0 and (x & 7) == (y & 7):
        return 0x521
    return 0x110


def floor_color(px, py, variant):
    if px == 0 or px == 31 or py == 0 or py == 31:
        return 0x110
    if variant == 2 and 3 <= py < 29 and px == ((py >> 2) << 2 | 1):
        return 0xf40
    if variant == 2 and 12 <= py < 23 and px == (((~(py >> 2)) & 7) << 2 | 2):
        return 0xa20
    if px in (1, 30) or py in (1, 30):
        return 0x433
    if 6 <= px < 26 and 8 <= py < 24 and (py & 7) in (3, 4):
        return 0x111
    if (px & 7) == 4 and (py & 7) == 4:
        return 0x444
    return 0x222


def tile_color(tile, px, py, variant):
    floor = floor_color(px, py, variant)
    if tile == 0:
        return floor
    if tile == 1:
        if py >= 28:
            return 0xc72 if ((px >> 2) ^ (py >> 2)) & 1 else 0x322
        if (py & 15) == 0 or (px & 15) == (8 if py & 16 else 0):
            return 0x210
        if variant == 1 and 4 <= py < 28 and px == ((py >> 2) << 2 | 1):
            return 0xf60
        if (py & 15) == 1:
            return 0xb42
        if (px & 7) == 4 and (py & 7) == 4:
            return 0xc75
        return 0x832 if (px >> 3 ^ py >> 3) & 1 else 0x732
    if tile == 2:
        symbol = SPRITE[py >> 1][px >> 1]
        return PALETTE[symbol] if symbol != "." else floor
    if tile == 3:
        if 4 <= px <= 27 and 3 <= py <= 28:
            if px < 7 or px > 24 or py < 6 or py > 25:
                return 0xaf5
            if px in (15, 16) or py in (15, 16):
                return 0xaf5
            return 0x2b5 if ((px >> 2) ^ (py >> 2)) & 1 else 0x164
        return floor
    if tile == 4:
        if (14 <= px <= 17 and 5 <= py <= 26) or (14 <= py <= 17 and 5 <= px <= 26):
            return 0x0df
        if 5 <= px <= 26 and 5 <= py <= 26 and (px == py or px == 31 - py):
            return 0x078
        return floor
    return 0xf0f


def screen_color(x, y, tiles):
    if x >= 640 or y >= 480:
        return 0
    if not (64 <= x < 576 and 48 <= y < 432):
        return background(x, y)
    gx, gy = x - 64, y - 48
    col, row = gx >> 5, gy >> 5
    return tile_color(tiles[row * 16 + col], gx & 31, gy & 31, (col ^ row) & 3)
