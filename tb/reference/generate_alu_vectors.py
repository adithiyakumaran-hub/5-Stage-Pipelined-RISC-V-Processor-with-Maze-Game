"""Generate deterministic ALU test vectors using 32-bit Python results."""

from pathlib import Path
import random

MASK = (1 << 32) - 1
OUTPUT = Path(__file__).resolve().parents[2] / "sim" / "vectors" / "alu_vectors.mem"


def expected_result(a: int, b: int, op: int) -> int:
    if op == 0:
        return (a + b) & MASK
    if op == 1:
        return (a - b) & MASK
    if op == 2:
        return a & b
    if op == 3:
        return a | b
    raise ValueError("Unknown ALU operation")


def main() -> None:
    rng = random.Random(5)
    pairs = [
        (0, 0), (5, 7), (7, 5), (MASK, 1),
        (0, 1), (MASK, MASK), (0xAAAAAAAA, 0x55555555),
        (0x80000000, 0x80000000),
    ]
    pairs.extend((rng.getrandbits(32), rng.getrandbits(32)) for _ in range(64))
    lines = []
    for a, b in pairs:
        for op in range(4):
            result = expected_result(a, b, op)
            # Layout from most to least significant: a, b, op, result.
            packed = (a << 66) | (b << 34) | (op << 32) | result
            lines.append(f"{packed:025x}")
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"Generated {len(lines)} vectors in {OUTPUT}")


if __name__ == "__main__":
    main()
