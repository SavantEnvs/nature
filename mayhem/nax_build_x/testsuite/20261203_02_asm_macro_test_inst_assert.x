#target arm64
inst ADDI(reg rn, imm imm):(reg rd) -> {
    @assert(imm.val >= 0 && imm.val < 2048, 'imm12 out of range')
    return 0x91000000 | ((imm.val as u32) << 10) | (rn.id << 5) | rd.id
}

#target amd64
inst ADDI(reg64 rn, imm imm):(reg64 rd) -> {
    @assert(imm.val >= 0 && imm.val < 2048, 'imm12 out of range')
    u8 rex = (0x48 | ((rd.id >> 3) << 2) | (rn.id >> 3)) as u8
    u8 modrm = (0x84 | ((rd.id & 7) << 3)) as u8
    u8 sib = (0x20 | (rn.id & 7)) as u8
    u32 v = imm.val as u32
    return [rex, 0x8d, modrm, sib, @bits(v, 7, 0) as u8, @bits(v, 15, 8) as u8, @bits(v, 23, 16) as u8, @bits(v, 31, 24) as u8]
}

#target riscv64
inst ADDI(reg rn, imm imm):(reg rd) -> {
    @assert(imm.val >= 0 && imm.val < 2048, 'imm12 out of range')
    return ((imm.val as u32) << 20) | (rn.id << 15) | (rd.id << 7) | 0x13
}

asm f(i64 a): i64 {
    i64 b = ADDI a, 5000
    RET b
}

fn main() {
    println(f(1))
}
