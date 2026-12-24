"""Generate expected synchronous BRAM output for a fixed sequence of accesses."""
from pathlib import Path
import random

OUT = Path(__file__).resolve().parents[2] / "sim" / "vectors" / "bram_vectors.mem"


def main():
    rng = random.Random(42)
    accesses = [(1, 0, 0, 0), (1, 1, 3, 0x12345678), (1, 0, 3, 0),
                (0, 1, 3, 0xffffffff), (1, 0, 3, 0), (1, 0, 0, 0)]
    while len(accesses) < 128:
        accesses.append((rng.randrange(2), rng.randrange(2), rng.randrange(256),
                         rng.getrandbits(32)))
    memory = [0] * 256
    output = 0
    lines = []
    for en, we, addr, data in accesses:
        if en:
            if we:
                memory[addr] = data
            else:
                output = memory[addr]
        packed = (((((en << 1) | we) << 8 | addr) << 32 | data) << 32) | output
        lines.append(f"{packed:019x}")
    OUT.write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"Generated {len(lines)} BRAM vectors")


if __name__ == "__main__":
    main()
