"""Build a hazard-heavy program and interpret it as an architectural reference."""
from pathlib import Path
from generate_decoder_vectors import encode

OUT = Path(__file__).resolve().parents[2] / "sim" / "vectors"
MASK = 0xffffffff


def signed(n, bits):
    return n - (1 << bits) if n & (1 << (bits - 1)) else n


def build_program():
    # Instructions are tuples of mnemonic, rd, rs1, rs2, immediate or label.
    program = []
    labels = {}

    def emit(name, rd=0, rs1=0, rs2=0, imm=0):
        program.append((name, rd, rs1, rs2, imm))

    def label(name):
        labels[name] = len(program) * 4

    emit("addi", 1, 0, imm=5)
    emit("addi", 2, 0, imm=7)
    emit("add", 3, 1, 2)
    emit("sub", 4, 3, 1)
    emit("addi", 3, 0, imm=11)
    emit("addi", 3, 3, imm=1)
    emit("add", 6, 3, 3)
    emit("sw", rs2=6, imm=0)
    emit("lw", 7, imm=0)
    emit("add", 8, 7, 1)
    emit("sw", rs2=8, imm=4)
    emit("lw", 9, imm=4)
    emit("beq", rs1=9, rs2=8, imm="taken")
    emit("addi", 10, imm=99)
    emit("sw", rs2=10, imm=8)
    label("taken")
    emit("addi", 10, imm=3)
    emit("bne", rs1=10, rs2=1, imm="jump")
    emit("addi", 10, imm=99)
    label("jump")
    emit("jal", 11, imm="upper")
    emit("sw", rs2=10, imm=8)
    label("upper")
    emit("lui", 12, imm=0x12345000)
    emit("andi", 15, 12, imm=0x7ff)
    emit("ori", 16, 15, imm=0x55)
    emit("and", 17, 16, 12)
    emit("or", 18, 16, 12)
    emit("addi", 13, imm="@return_target")
    emit("jalr", 14, 13)
    emit("sw", rs2=10, imm=8)
    label("return_target")
    emit("addi", 0, 0, imm=123)
    emit("add", 19, 0, 8)
    emit("sw", rs2=19, imm=12)
    label("done")
    emit("jal", imm="done")
    words = []
    for index, (name, rd, rs1, rs2, imm) in enumerate(program):
        if isinstance(imm, str):
            imm = labels[imm[1:]] if imm.startswith("@") else labels[imm] - index * 4
        word, _ = encode(name, rd, rs1, rs2, imm)
        words.append(word)
    return words, labels["done"]


def run_reference(words, done):
    regs = [0] * 32
    data = [0] * 256
    pc = 0
    trace = []
    for _ in range(500):
        ins = words[pc // 4]
        op = ins & 127
        rd, f3 = (ins >> 7) & 31, (ins >> 12) & 7
        rs1, rs2 = (ins >> 15) & 31, (ins >> 20) & 31
        a, b = regs[rs1], regs[rs2]
        imm_i = signed(ins >> 20, 12)
        next_pc, value = pc + 4, None
        if op == 0x33:
            if f3 == 0:
                value = a - b if (ins >> 25) == 0x20 else a + b
            elif f3 == 7:
                value = a & b
            elif f3 == 6:
                value = a | b
            else:
                raise ValueError(hex(ins))
        elif op == 0x13:
            value = {0: lambda: a + imm_i, 7: lambda: a & imm_i,
                     6: lambda: a | imm_i}[f3]()
        elif op == 0x03:
            value = data[((a + imm_i) & MASK) // 4]
        elif op == 0x23:
            imm = signed(((ins >> 25) << 5) | ((ins >> 7) & 31), 12)
            data[((a + imm) & MASK) // 4] = b
        elif op == 0x63:
            imm = (((ins >> 31) & 1) << 12) | (((ins >> 7) & 1) << 11)
            imm |= (((ins >> 25) & 63) << 5) | (((ins >> 8) & 15) << 1)
            if (f3 == 0 and a == b) or (f3 == 1 and a != b):
                next_pc = pc + signed(imm, 13)
        elif op == 0x6f:
            imm = (((ins >> 31) & 1) << 20) | (((ins >> 12) & 255) << 12)
            imm |= (((ins >> 20) & 1) << 11) | (((ins >> 21) & 1023) << 1)
            value, next_pc = pc + 4, pc + signed(imm, 21)
        elif op == 0x67:
            value, next_pc = pc + 4, (a + imm_i) & ~1
        elif op == 0x37:
            value = ins & 0xfffff000
        else:
            raise ValueError(hex(ins))
        write = value is not None and rd != 0
        result = (value & MASK) if write else 0
        dest = rd if write else 0
        last = pc == done
        packed = (int(last) << 102) | (pc << 70) | (ins << 38)
        packed |= (int(write) << 37) | (dest << 32) | result
        trace.append(packed)
        if write:
            regs[rd] = result
        if last:
            return trace, data
        pc = next_pc & MASK
    raise RuntimeError("Reference did not reach the end")


def main():
    words, done = build_program()
    trace, data = run_reference(words, done)
    if len(words) > 256 or len(trace) > 256:
        raise ValueError("Test memory too small")
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "cpu_program.mem").write_text("".join(f"{x:08x}\n" for x in words + [0] * (256 - len(words))), encoding="ascii")
    (OUT / "cpu_expected_trace.mem").write_text("".join(f"{x:026x}\n" for x in trace + [0] * (256 - len(trace))), encoding="ascii")
    (OUT / "cpu_expected_data.mem").write_text("".join(f"{x:08x}\n" for x in data), encoding="ascii")
    print(f"Generated {len(words)} instructions, {len(trace)} expected retirements")


if __name__ == "__main__":
    main()
