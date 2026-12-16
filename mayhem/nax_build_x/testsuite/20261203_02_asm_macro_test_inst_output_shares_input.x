import arch.riscv64

#target arm64
inst ROTL32(reg32 src, imm n):(reg32 dst) -> {
    u32 sh = n.val as u32
    u32 lsl = 0x53000000 | (((32 - sh) % 32) << 16) | ((31 - sh) << 10) | (src.id << 5) | dst.id
    u32 orr = 0x2a400000 | (src.id << 16) | ((32 - sh) << 10) | (dst.id << 5) | dst.id
    return [lsl, orr]
}

#target amd64
inst ROTL32(reg32 src, imm n):(reg32 dst) -> {
    u8 r1 = (0x40 | ((src.id >> 3) << 2) | (dst.id >> 3)) as u8
    u8 m1 = (0xc0 | ((src.id & 7) << 3) | (dst.id & 7)) as u8
    u8 r2 = (0x40 | (dst.id >> 3)) as u8
    u8 m2 = (0xc0 | (dst.id & 7)) as u8
    return [r1, 0x89, m1, r2, 0xc1, m2, n.val as u8]
}

#target riscv64
inst ROTL32(reg src, imm n):(reg dst, riscv64.T6 _) -> {
    u32 sh = n.val as u32
    u32 sll = (sh << 20) | (src.id << 15) | (1 << 12) | (dst.id << 7) | 0x1b
    u32 srl = ((32 - sh) << 20) | (src.id << 15) | (5 << 12) | (31 << 7) | 0x1b
    u32 orr = (31 << 20) | (dst.id << 15) | (6 << 12) | (dst.id << 7) | 0x33
    return [sll, srl, orr]
}

// R1 is on both sides of the inst, but an output never shares an input register
asm f(u32 v): u32 {
    u32 R1 = MOV v
    R1 = ROTL32 R1, 8
    RET R1
}

fn main() {
    println(f(1))
}
