"""Reference model for the data bus and MMIO registers."""
from pathlib import Path
import random

OUT = Path(__file__).resolve().parents[2] / "sim" / "vectors" / "mmio_vectors.mem"
BASE, IO, MASK = 0x10000, 0x40000000, 0xffffffff
WIDTHS = (1, 1, 1, 32, 32, 5, 8, 1, 32, 32, 32, 32, 32, 32, 8, 32, 32)


def pack(fields):
    value = 0
    for field, width in zip(fields, WIDTHS):
        value = (value << width) | field
    return value


def main():
    rng = random.Random(91)
    ram = [0] * 256
    leds = frames = fps = second = window_frames = response = 0
    accesses = [
        (1, 0, 0, 0), (0, 1, 1, BASE + 12), (0, 1, 0, BASE + 12),
        (0, 1, 1, IO + 8), (0, 1, 0, IO), (0, 1, 0, IO + 4),
    ]
    for off in (8, 12, 16, 20, 24, 28, 40, 52, 32, 1):
        accesses.append((0, 1, 0, IO + off))
    while len(accesses) < 256:
        addr = rng.choice([BASE + 4 * rng.randrange(256), IO + rng.choice([0, 4, 8, 12, 16, 20, 24, 28, 40, 52]),
                           IO + rng.choice([40, 52, 8]), 0xdead0000, BASE + 1, IO + 1])
        accesses.append((int(rng.randrange(50) == 0), rng.randrange(2), rng.randrange(2), addr))
    lines = []
    for rst, en, we, addr in accesses:
        wd = rng.getrandbits(32)
        buttons, switches = rng.randrange(32), rng.randrange(256)
        tick = rng.randrange(2)
        counters = [rng.getrandbits(32) for _ in range(5)]
        if rst:
            leds = frames = fps = second = window_frames = response = 0
        else:
            if en and not we:
                if BASE <= addr < BASE + 1024 and addr % 4 == 0:
                    response = ram[(addr - BASE) // 4]
                elif IO <= addr < IO + 256 and addr % 4 == 0:
                    table = {0: buttons, 4: switches, 8: leds, 12: counters[0],
                             16: counters[2], 20: counters[3], 24: frames,
                             28: counters[1], 40: counters[4], 52: fps}
                    response = table.get(addr - IO, 0)
                else:
                    response = 0
            if en and we:
                if BASE <= addr < BASE + 1024 and addr % 4 == 0:
                    ram[(addr - BASE) // 4] = wd
                elif addr == IO + 8:
                    leds = wd & 255
            frames = (frames + tick) & MASK
            if second == 7:
                fps = (window_frames + tick) & MASK
                second = window_frames = 0
            else:
                second += 1
                window_frames += tick
        lines.append(f"{pack((rst, en, we, addr, wd, buttons, switches, tick, *counters, response, leds, frames, fps)):087x}")
    OUT.write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"Generated {len(lines)} MMIO vectors")


if __name__ == "__main__":
    main()

