"""Generate encoded RV32I subset instructions and expected decoder outputs."""
from pathlib import Path
import random

OUTPUT = Path(__file__).resolve().parents[2] / "sim" / "vectors" / "decoder_vectors.mem"
MASK = 0xFFFFFFFF
# valid, rs1 used, rs2 used, write rd, read mem, write mem, immediate,
# zero operand A, ALU operation, branch kind, jump kind
CONTROL = {
    "add":  (1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0),
    "sub":  (1, 1, 1, 1, 0, 0, 0, 0, 1, 0, 0),
    "and":  (1, 1, 1, 1, 0, 0, 0, 0, 2, 0, 0),
    "or":   (1, 1, 1, 1, 0, 0, 0, 0, 3, 0, 0),
    "addi": (1, 1, 0, 1, 0, 0, 1, 0, 0, 0, 0),
    "andi": (1, 1, 0, 1, 0, 0, 1, 0, 2, 0, 0),
    "ori":  (1, 1, 0, 1, 0, 0, 1, 0, 3, 0, 0),
    "lw":   (1, 1, 0, 1, 1, 0, 1, 0, 0, 0, 0),
    "sw":   (1, 1, 1, 0, 0, 1, 1, 0, 0, 0, 0),
    "beq":  (1, 1, 1, 0, 0, 0, 0, 0, 1, 1, 0),
    "bne":  (1, 1, 1, 0, 0, 0, 0, 0, 1, 2, 0),
    "jal":  (1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1),
    "jalr": (1, 1, 0, 1, 0, 0, 1, 0, 0, 0, 2),
    "lui":  (1, 0, 0, 1, 0, 0, 1, 1, 0, 0, 0),
    "bad":  (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
}


def control_bits(name):
    value = 0
    for field, width in zip(CONTROL[name], (1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2)):
        value = (value << width) | field
    return value


def encode(name, rd, rs1, rs2, imm):
    n = imm & MASK
    if name in ("add", "sub", "and", "or"):
        f3 = {"add": 0, "sub": 0, "and": 7, "or": 6}[name]
        f7 = 0x20 if name == "sub" else 0
        return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | 0x33, 0
    if name in ("addi", "andi", "ori", "lw", "jalr"):
        f3 = {"addi": 0, "andi": 7, "ori": 6, "lw": 2, "jalr": 0}[name]
        opcode = {"lw": 0x03, "jalr": 0x67}.get(name, 0x13)
        return ((n & 0xfff) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | opcode, n
    if name == "sw":
        return (((n >> 5) & 127) << 25) | (rs2 << 20) | (rs1 << 15) | (2 << 12) | ((n & 31) << 7) | 0x23, n
    if name in ("beq", "bne"):
        word = (((n >> 12) & 1) << 31) | (((n >> 5) & 63) << 25)
        word |= (rs2 << 20) | (rs1 << 15) | ((name == "bne") << 12)
        word |= (((n >> 1) & 15) << 8) | (((n >> 11) & 1) << 7) | 0x63
        return word, n
    if name == "jal":
        word = (((n >> 20) & 1) << 31) | (((n >> 1) & 1023) << 21)
        word |= (((n >> 11) & 1) << 20) | (((n >> 12) & 255) << 12) | (rd << 7) | 0x6f
        return word, n
    if name == "lui":
        return (n & 0xfffff000) | (rd << 7) | 0x37, n & 0xfffff000
    raise ValueError(name)


def main():
    rng = random.Random(32)
    lines = []
    for name in CONTROL:
        if name == "bad":
            continue
        for i in range(24):
            rd, rs1, rs2 = (rng.randrange(32) for _ in range(3))
            if name == "jal":
                imm = rng.randrange(-(1 << 19), 1 << 19) * 2
                if i < 4:
                    imm = (0, -2, -(1 << 20), (1 << 20) - 2)[i]
            elif name in ("beq", "bne"):
                imm = rng.randrange(-2048, 2048) * 2
                if i < 4:
                    imm = (0, -2, -4096, 4094)[i]
            elif name == "lui":
                imm = rng.getrandbits(20) << 12
            else:
                imm = rng.randrange(-2048, 2048)
                if i < 4:
                    imm = (0, -1, -2048, 2047)[i]
            word, expected_imm = encode(name, rd, rs1, rs2, imm)
            packed = (word << 46) | (expected_imm << 14) | control_bits(name)
            lines.append(f"{packed:020x}")
    for word in (0, 0xffffffff, 0x02000033, 0x00001003, 0x00000073, 0x00001067, 0x00004063, 0x00001013):
        lines.append(f"{(word << 46):020x}")
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"Generated {len(lines)} decoder vectors")


if __name__ == "__main__":
    main()
