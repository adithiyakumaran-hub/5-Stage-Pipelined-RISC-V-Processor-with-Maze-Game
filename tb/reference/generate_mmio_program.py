"""Generate a CPU program and reference trace for buttons, switches and LEDs."""
from pathlib import Path
from generate_decoder_vectors import encode

OUT = Path(__file__).resolve().parents[2] / "sim" / "vectors"
MASK = 0xffffffff
IO = 0x40000000
BASE = 0x10000


def signed(n, bits):
    return n - (1 << bits) if n & (1 << (bits - 1)) else n


def main():
    ops = [
        ("lui", 1, 0, 0, IO), ("lui", 2, 0, 0, BASE),
        ("lw", 3, 1, 0, 0), ("lw", 4, 1, 0, 4),
        ("add", 5, 3, 4, 0), ("sw", 0, 1, 5, 8),
        ("lw", 6, 1, 0, 8), ("sw", 0, 2, 6, 0),
        ("lw", 7, 2, 0, 0), ("beq", 0, 7, 5, 8),
        ("addi", 8, 0, 0, -1), ("lw", 9, 1, 0, 8),
        ("andi", 10, 9, 0, 15), ("sw", 0, 1, 10, 8),
        ("jal", 0, 0, 0, 0),
    ]
    words = [encode(*op)[0] for op in ops]
    regs, ram, leds = [0] * 32, [0] * 256, 0
    pc, trace, end = 0, [], (len(words) - 1) * 4
    for _ in range(100):
        ins = words[pc // 4]
        opcode, rd, f3 = ins & 127, (ins >> 7) & 31, (ins >> 12) & 7
        rs1, rs2 = (ins >> 15) & 31, (ins >> 20) & 31
        a, b = regs[rs1], regs[rs2]
        imm = signed(ins >> 20, 12)
        next_pc, result = pc + 4, None
        if opcode == 0x37:
            result = ins & 0xfffff000
        elif opcode == 0x13:
            result = a + imm if f3 == 0 else a & imm
        elif opcode == 0x33:
            result = a + b
        elif opcode == 0x03:
            addr = (a + imm) & MASK
            if addr == IO:
                result = 5
            elif addr == IO + 4:
                result = 0xa3
            elif addr == IO + 8:
                result = leds
            else:
                result = ram[(addr - BASE) // 4]
        elif opcode == 0x23:
            offset = signed(((ins >> 25) << 5) | ((ins >> 7) & 31), 12)
            addr = (a + offset) & MASK
            if addr == IO + 8:
                leds = b & 255
            else:
                ram[(addr - BASE) // 4] = b
        elif opcode == 0x63:
            offset = (((ins >> 31) & 1) << 12) | (((ins >> 7) & 1) << 11)
            offset |= (((ins >> 25) & 63) << 5) | (((ins >> 8) & 15) << 1)
            if a == b:
                next_pc = pc + signed(offset, 13)
        elif opcode == 0x6f:
            result = pc + 4
            next_pc = pc  # This program ends with JAL x0, 0.
        else:
            raise ValueError(hex(ins))
        write = result is not None and rd != 0
        data = result & MASK if write else 0
        dest = rd if write else 0
        last = pc == end
        trace.append((int(last) << 102) | (pc << 70) | (ins << 38) |
                     (int(write) << 37) | (dest << 32) | data)
        if write:
            regs[rd] = data
        if last:
            break
        pc = next_pc
    else:
        raise RuntimeError("Program did not finish")
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "mmio_program.mem").write_text("".join(f"{x:08x}\n" for x in words + [0] * (256 - len(words))), encoding="ascii")
    (OUT / "mmio_trace.mem").write_text("".join(f"{x:026x}\n" for x in trace + [0] * (256 - len(trace))), encoding="ascii")
    (OUT / "mmio_final.mem").write_text(f"{leds:08x}\n{ram[0]:08x}\n", encoding="ascii")
    print(f"Generated MMIO program: {len(trace)} retirements, LEDs={leds:02x}")


if __name__ == "__main__":
    main()
