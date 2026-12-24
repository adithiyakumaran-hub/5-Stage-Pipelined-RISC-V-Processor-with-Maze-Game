from pathlib import Path
import random

OUTPUT = Path(__file__).resolve().parents[2] / "sim" / "vectors" / "register_file_vectors.mem"
COUNT = 256


def main():
    rng = random.Random(19)
    # Each stimulus is reset, write enable, destination, data, read 1, read 2.
    stimuli = [
        (1, 0, 0, 0, 0, 0),
        (0, 1, 1, 5, 1, 0),
        (0, 1, 2, 7, 1, 2),
        (0, 0, 0, 0, 1, 2),
        (0, 1, 0, 99, 0, 1),
        (0, 1, 31, 0xFFFFFFFF, 31, 31),
        (1, 1, 1, 123, 1, 2),
        (0, 0, 0, 0, 1, 31),
    ]
    while len(stimuli) < COUNT:
        rd = rng.randrange(32)
        rs1 = rd if rng.randrange(2) else rng.randrange(32)
        rs2 = rd if rng.randrange(2) else rng.randrange(32)
        stimuli.append((int(rng.randrange(40) == 0), rng.randrange(2),
                        rd, rng.getrandbits(32), rs1, rs2))
    regs = [0] * 32
    lines = []
    for rst, we, rd, wd, rs1, rs2 in stimuli:
        def read(rs):
            if rs == 0:
                return 0
            if not rst and we and rd == rs:
                return wd
            return regs[rs]

        before = (read(rs1), read(rs2))
        if rst:
            regs = [0] * 32
        elif we and rd:
            regs[rd] = wd
        after = (read(rs1), read(rs2))
        fields = (rst, we, rd, wd, rs1, rs2, *before, *after)
        widths = (1, 1, 5, 32, 5, 5, 32, 32, 32, 32)
        packed = 0
        for value, width in zip(fields, widths):
            packed = (packed << width) | value
        lines.append(f"{packed:045x}")
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"Generated {len(lines)} register-file vectors in {OUTPUT}")


if __name__ == "__main__":
    main()

