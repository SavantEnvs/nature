import arch.amd64
import arch.riscv64

// the N, immr and imms fields of an arm64 logical immediate
const fn encode_arm64_bitmask(u64 val, u8 bits): (bool, u32, u32, u32) {
    u64 width = bits as u64
    u64 full = ~(0 as u64)
    if width < 64 {
        full = ((1 as u64) << width) - 1
    }

    u64 v = val & full
    if v == 0 || v == full {
        return (false, 0 as u32, 0 as u32, 0 as u32)
    }

    // the smallest element whose copies make up the value
    u64 size = width
    for size > 2 {
        u64 half = size / 2
        u64 mask = ((1 as u64) << half) - 1
        if (v & mask) != ((v >> half) & mask) {
            break
        }
        size = half
    }

    u64 emask = full
    if size < 64 {
        emask = ((1 as u64) << size) - 1
    }
    u64 elem = v & emask
    u64 ones = @popcnt(elem) as u64
    u64 run = ((1 as u64) << ones) - 1

    // immr rotates the run of ones right until it covers the element
    for u64 immr = 0; immr < size; immr += 1 {
        if @rotr(run, immr, size) == elem {
            u64 n = size == 64 ? 1 : 0
            u64 imms = (~(size * 2 - 1) & 0x3f) | (ones - 1)
            return (true, n as u32, immr as u32, imms as u32)
        }
    }
    return (false, 0 as u32, 0 as u32, 0 as u32)
}

// compile time values printed through code macros, they are the same on every target
macro bitmask(imm v) -> {
    var (ok, n, immr, imms) = encode_arm64_bitmask(v.val as u64, 64)
    return quote {
        println($ok, $n, $immr, $imms)
    }
}

macro bit_info(imm v) -> {
    u64 x = v.val as u64
    return quote {
        println($(@popcnt(x)), $(@clz(x)), $(@ctz(x)), $(@bits(x, 7, 4)), $(@rotr(x, 2, 8)), $(@fits_signed(v.val, 8)), $(@fits_unsigned(v.val, 8)))
    }
}

macro widths() -> {
    u8 a = 200
    u8 b = (a as u32 + 100) as u8
    u8 c = a << 1
    u32 d = ~(0 as u32)
    i64 e = -8
    u32 f = e as u32
    return quote {
        println($b, $c, $d, $f)
    }
}

#target arm64
inst FMADD(freg rn, freg rm, freg ra):(freg rd) -> {
    // fmadd rd, rn, rm, ra
    u32 sz = (rd.size == 8) ? 1 : 0
    return 0x1f000000 | (sz << 22) | (rm.id << 16) | (ra.id << 10) | (rn.id << 5) | rd.id
}

#target amd64
inst FMADD(freg rn, freg rm, freg ra):(freg rd) -> {
    u8 r1 = (0x40 | ((rd.id >> 3) << 2) | (rn.id >> 3)) as u8
    u8 m1 = (0xc0 | ((rd.id & 7) << 3) | (rn.id & 7)) as u8
    u8 r2 = (0x40 | ((rd.id >> 3) << 2) | (rm.id >> 3)) as u8
    u8 m2 = (0xc0 | ((rd.id & 7) << 3) | (rm.id & 7)) as u8
    u8 r3 = (0x40 | ((rd.id >> 3) << 2) | (ra.id >> 3)) as u8
    u8 m3 = (0xc0 | ((rd.id & 7) << 3) | (ra.id & 7)) as u8
    if rd.size == 8 {
        // movapd rd, rn; mulsd rd, rm; addsd rd, ra
        return [0x66, r1, 0x0f, 0x28, m1, 0xf2, r2, 0x0f, 0x59, m2, 0xf2, r3, 0x0f, 0x58, m3]
    }
    // movaps rd, rn; mulss rd, rm; addss rd, ra
    return [r1, 0x0f, 0x28, m1, 0xf3, r2, 0x0f, 0x59, m2, 0xf3, r3, 0x0f, 0x58, m3]
}

#target riscv64
inst FMADD(freg rn, freg rm, freg ra):(freg rd) -> {
    // fmadd.s or fmadd.d rd, rn, rm, ra with the dynamic rounding mode
    u32 fmt = (rd.size == 8) ? 1 : 0
    return (ra.id << 27) | (fmt << 25) | (rm.id << 20) | (rn.id << 15) | (7 << 12) | (rd.id << 7) | 0x43
}

#target arm64
inst ADDX {
    (reg rn, reg rm):(reg rd) -> {
        // add rd, rn, rm
        u32 sf = (rd.size == 8) ? 1 : 0
        return (sf << 31) | 0x0b000000 | (rm.id << 16) | (rn.id << 5) | rd.id
    }

    (reg rn, imm n):(reg rd) -> {
        // add rd, rn, #imm
        @assert(n.val >= 0 && n.val < 4096, 'imm12 out of range')
        u32 sf = (rd.size == 8) ? 1 : 0
        return (sf << 31) | 0x11000000 | ((n.val as u32) << 10) | (rn.id << 5) | rd.id
    }
}

#target amd64
inst ADDX {
    (reg64 rn, reg64 rm):(reg64 rd) -> {
        // lea rd, [rn + rm + 0]
        u8 rex = (0x48 | ((rd.id >> 3) << 2) | ((rm.id >> 3) << 1) | (rn.id >> 3)) as u8
        u8 modrm = (0x44 | ((rd.id & 7) << 3)) as u8
        u8 sib = (((rm.id & 7) << 3) | (rn.id & 7)) as u8
        return [rex, 0x8d, modrm, sib, 0x00]
    }

    (reg64 rn, imm n):(reg64 rd) -> {
        // lea rd, [rn + imm32]
        @assert(n.val >= 0 && n.val < 4096, 'imm12 out of range')
        u8 rex = (0x48 | ((rd.id >> 3) << 2) | (rn.id >> 3)) as u8
        u8 modrm = (0x84 | ((rd.id & 7) << 3)) as u8
        u8 sib = (0x20 | (rn.id & 7)) as u8
        u32 v = n.val as u32
        return [rex, 0x8d, modrm, sib, @bits(v, 7, 0) as u8, @bits(v, 15, 8) as u8, @bits(v, 23, 16) as u8, @bits(v, 31, 24) as u8]
    }
}

#target riscv64
inst ADDX {
    (reg rn, reg rm):(reg rd) -> {
        // add rd, rn, rm
        return (rm.id << 20) | (rn.id << 15) | (rd.id << 7) | 0x33
    }

    (reg rn, imm n):(reg rd) -> {
        // addi rd, rn, imm
        @assert(n.val >= 0 && n.val < 2048, 'imm12 out of range')
        return ((n.val as u32) << 20) | (rn.id << 15) | (rd.id << 7) | 0x13
    }
}

#target arm64
inst ANDI(reg rn, imm mask):(reg rd) -> {
    // and rd, rn, #imm
    var (ok, n, immr, imms) = encode_arm64_bitmask(mask.uval, (rd.size * 8) as u8)
    @assert(ok, 'immediate cannot encode as arm64 bitmask')
    u32 sf = (rd.size == 8) ? 1 : 0
    return (sf << 31) | 0x12000000 | (n << 22) | (immr << 16) | (imms << 10) | (rn.id << 5) | rd.id
}

#target amd64
inst ANDI(reg64 rn, imm mask):(reg64 rd) -> {
    // mov rd, rn; and rd, imm32
    @assert(@fits_signed(mask.val, 32), 'immediate does not fit in 32 bits')
    u8 r1 = (0x48 | ((rn.id >> 3) << 2) | (rd.id >> 3)) as u8
    u8 m1 = (0xc0 | ((rn.id & 7) << 3) | (rd.id & 7)) as u8
    u8 r2 = (0x48 | (rd.id >> 3)) as u8
    u8 m2 = (0xe0 | (rd.id & 7)) as u8
    u32 v = mask.val as u32
    return [r1, 0x89, m1, r2, 0x81, m2, @bits(v, 7, 0) as u8, @bits(v, 15, 8) as u8, @bits(v, 23, 16) as u8, @bits(v, 31, 24) as u8]
}

#target riscv64
inst ANDI(reg rn, imm mask):(reg rd) -> {
    // andi rd, rn, imm
    @assert(@fits_signed(mask.val, 12), 'immediate does not fit in 12 bits')
    return (@bits(mask.val as u32, 11, 0) << 20) | (rn.id << 15) | (7 << 12) | (rd.id << 7) | 0x13
}

#target arm64
inst MULIN(reg rn, reg rm):(reg rd) -> {
    // mul rd, rn, rm
    return 0x9b007c00 | (rm.id << 16) | (rn.id << 5) | rd.id
}

#target amd64
inst MULIN(reg64 rn, reg64 rm):(reg64 rd) -> {
    // mov rd, rn; imul rd, rm
    u8 rex1 = (0x48 | ((rn.id >> 3) << 2) | (rd.id >> 3)) as u8
    u8 modrm1 = (0xc0 | ((rn.id & 7) << 3) | (rd.id & 7)) as u8
    u8 rex2 = (0x48 | ((rd.id >> 3) << 2) | (rm.id >> 3)) as u8
    u8 modrm2 = (0xc0 | ((rd.id & 7) << 3) | (rm.id & 7)) as u8
    return [rex1, 0x89, modrm1, rex2, 0x0f, 0xaf, modrm2]
}

#target riscv64
inst MULIN(reg rn, reg rm):(reg rd) -> {
    // mul rd, rn, rm
    return (1 << 25) | (rm.id << 20) | (rn.id << 15) | (rd.id << 7) | 0x33
}

#target arm64
inst UMUL(reg a, reg b):(reg lo, reg hi) -> {
    // mul lo, a, b; umulh hi, a, b
    u32 mul = 0x9b007c00 | (b.id << 16) | (a.id << 5) | lo.id
    u32 umulh = 0x9bc07c00 | (b.id << 16) | (a.id << 5) | hi.id
    return [mul, umulh]
}

#target amd64
inst UMUL(amd64.RAX a, reg64 b):(amd64.RAX lo, amd64.RDX hi) -> {
    // mul b, rdx:rax = rax * b
    u8 rex = (0x48 | (b.id >> 3)) as u8
    u8 modrm = (0xe0 | (b.id & 7)) as u8
    return [rex, 0xf7, modrm]
}

#target riscv64
inst UMUL(reg a, reg b):(reg lo, reg hi) -> {
    // mul lo, a, b; mulhu hi, a, b
    u32 mul = (1 << 25) | (b.id << 20) | (a.id << 15) | (lo.id << 7) | 0x33
    u32 mulhu = (1 << 25) | (b.id << 20) | (a.id << 15) | (3 << 12) | (hi.id << 7) | 0x33
    return [mul, mulhu]
}

#target arm64
inst MULLO(reg a, reg b):(reg lo) -> {
    // mul lo, a, b
    return 0x9b007c00 | (b.id << 16) | (a.id << 5) | lo.id
}

#target amd64
inst MULLO(amd64.RAX a, reg64 b):(amd64.RAX lo, amd64.RDX _) -> {
    // mul b, the high half in rdx is thrown away
    u8 rex = (0x48 | (b.id >> 3)) as u8
    u8 modrm = (0xe0 | (b.id & 7)) as u8
    return [rex, 0xf7, modrm]
}

#target riscv64
inst MULLO(reg a, reg b):(reg lo) -> {
    // mul lo, a, b
    return (1 << 25) | (b.id << 20) | (a.id << 15) | (lo.id << 7) | 0x33
}

#target arm64
inst ROTL32(reg32 src, imm n):(reg32 dst) -> {
    // lsl dst, src, #n; orr dst, dst, src, lsr #(32 - n)
    @assert(n.val > 0 && n.val < 32, 'n must be 1..31')
    u32 sh = n.val as u32
    u32 lsl = 0x53000000 | (((32 - sh) % 32) << 16) | ((31 - sh) << 10) | (src.id << 5) | dst.id
    u32 orr = 0x2a400000 | (src.id << 16) | ((32 - sh) << 10) | (dst.id << 5) | dst.id
    return [lsl, orr]
}

#target amd64
inst ROTL32(reg32 src, imm n):(reg32 dst) -> {
    // mov dst, src; rol dst, n
    @assert(n.val > 0 && n.val < 32, 'n must be 1..31')
    u8 r1 = (0x40 | ((src.id >> 3) << 2) | (dst.id >> 3)) as u8
    u8 m1 = (0xc0 | ((src.id & 7) << 3) | (dst.id & 7)) as u8
    u8 r2 = (0x40 | (dst.id >> 3)) as u8
    u8 m2 = (0xc0 | (dst.id & 7)) as u8
    return [r1, 0x89, m1, r2, 0xc1, m2, n.val as u8]
}

#target riscv64
inst ROTL32(reg src, imm n):(reg dst, riscv64.T6 _) -> {
    // slliw dst, src, n; srliw t6, src, 32 - n; or dst, dst, t6
    @assert(n.val > 0 && n.val < 32, 'n must be 1..31')
    u32 sh = n.val as u32
    u32 sll = (sh << 20) | (src.id << 15) | (1 << 12) | (dst.id << 7) | 0x1b
    u32 srl = ((32 - sh) << 20) | (src.id << 15) | (5 << 12) | (31 << 7) | 0x1b
    u32 orr = (31 << 20) | (dst.id << 15) | (6 << 12) | (dst.id << 7) | 0x33
    return [sll, srl, orr]
}

#target arm64
inst BNZ(reg r, label target) -> {
    // cbnz r, target
    i64 off = target.offset
    @assert((off & 3) == 0 && @fits_signed(off, 21), 'branch target out of range')
    u32 imm19 = @bits(off as u32, 20, 2)
    return 0xb5000000 | (imm19 << 5) | r.id
}

#target amd64
inst BNZ(reg64 r, label target) -> {
    // test r, r; jnz rel32, which counts from the end of these 9 bytes
    u8 rex = (0x48 | ((r.id >> 3) << 2) | (r.id >> 3)) as u8
    u8 modrm = (0xc0 | ((r.id & 7) << 3) | (r.id & 7)) as u8
    u32 rel = (target.offset - 9) as u32
    return [rex, 0x85, modrm, 0x0f, 0x85, @bits(rel, 7, 0) as u8, @bits(rel, 15, 8) as u8, @bits(rel, 23, 16) as u8, @bits(rel, 31, 24) as u8]
}

#target riscv64
inst BNZ(reg r, label target) -> {
    // bne r, zero, target
    i64 off = target.offset
    @assert((off & 1) == 0 && @fits_signed(off, 13), 'branch target out of range')
    u32 u = off as u32
    return (@bits(u, 12, 12) << 31) | (@bits(u, 10, 5) << 25) | (r.id << 15) | (1 << 12) | (@bits(u, 4, 1) << 8) | (@bits(u, 11, 11) << 7) | 0x63
}

asm fused(f64 x, f64 y, f64 z): f64 {
    f64 r = FMADD x, y, z
    RET r
}

asm fused32(f32 x, f32 y, f32 z): f32 {
    f32 r = FMADD x, y, z
    RET r
}

// one macro, the register branch and the immediate branch
asm addx(i64 a, i64 b): i64 {
    i64 c = ADDX a, b
    i64 d = ADDX c, 100
    RET d
}

asm masks(u64 v): u64 {
    u64 a = ANDI v, 0xff
    u64 b = ANDI v, 0xf0
    c = XOR a, b
    RET c
}

asm mulin(i64 a, i64 b): i64 {
    a = MULIN a, b
    RET a
}

asm umul(ptr<[u64;2]> out, u64 a, u64 b) {
    lo, hi = UMUL a, b
    [out] = ST lo
    [out + 8] = ST hi
    RET
}

// keep is live across the macro, it must stay out of the clobbered register
asm mullo_keep(u64 a, u64 b): u64 {
    u64 keep = ADD a, 1000
    u64 lo = MULLO a, b
    r = ADD lo, keep
    RET r
}

asm rotl(u32 x): u32 {
    u32 a = ROTL32 x, 8
    u32 b = ROTL32 a, 4
    RET b
}

asm count_down(i64 n): i64 {
    i64 sum = 0

loop:
    sum = ADD sum, n
    n = SUB n, 1
    BNZ n, loop
    RET sum
}

asm skip_if(i64 flag): i64 {
    i64 r = 1
    BNZ flag, set
    r = 2
    JMP done

set:
    r = 3

done:
    RET r
}

fn main() {
    @bitmask(0xff)
    @bitmask(0xf0)
    @bitmask(0x5555555555555555)
    @bitmask(0x00ff000000ff0000)
    @bitmask(0)
    @bitmask(0x1234)
    @bit_info(0xf0)
    @widths()

    println(fused(1.5, 2.0, 0.25), fused32(0.5, 4.0, 1.0))
    println(addx(20, 22), masks(0x1234), mulin(6, 7))

    [u64;2] wide = [0, 0]
    i64 minus_one = -1
    umul(&wide, minus_one as u64, 3)
    println(wide[0], wide[1], mullo_keep(6, 7), rotl(0x01234567))
    println(count_down(5), skip_if(0), skip_if(7))
}
