macro clamp_zero(reg x) -> quote {
    BGE $x, 0, ok
    $x = 0
ok:
}

macro triple(reg x) -> quote {
    t = ADD $x, $x
    $x = ADD t, $x
}

macro push2(reg a, reg b) -> quote {
    SP = SUB SP, 16
    [SP] = ST $a
    [SP + 8] = ST $b
}

macro pop2(reg a, reg b) -> quote {
    $a = LD [SP]
    $b = LD [SP + 8]
    SP = ADD SP, 16
}

macro zero_n(reg base, imm n) -> {
    @assert(n.val > 0 && n.val <= 8, 'n must be 1..8')
    [syntax_t] lines = []
    for int i = 0; i < n.val; i += 1 {
        lines.push(quote {
            [$base + $(i * 8)] = ST 0 as i64
        })
    }
    return lines
}

macro rotl32(reg x, imm n) -> quote {
    hi = SHL $x, $n
    lo = SHR $x, $(32 - n.val)
    $x = OR hi, lo
}

// the chacha20 quarter round, every rotl32 inside it is a nested expansion
macro quarter_round(reg a, reg b, reg c, reg d) -> quote {
    $a = ADD $a, $b
    $d = XOR $d, $a
    @rotl32($d, 16)
    $c = ADD $c, $d
    $b = XOR $b, $c
    @rotl32($b, 12)
    $a = ADD $a, $b
    $d = XOR $d, $a
    @rotl32($d, 8)
    $c = ADD $c, $d
    $b = XOR $b, $c
    @rotl32($b, 7)
}

// a chacha20 double round: four column rounds and four diagonal rounds, 32 nested rotl32 expansions
macro double_round(reg x0, reg x1, reg x2, reg x3, reg x4, reg x5, reg x6, reg x7, reg x8, reg x9, reg x10, reg x11, reg x12, reg x13, reg x14, reg x15) -> quote {
    @quarter_round($x0, $x4, $x8, $x12)
    @quarter_round($x1, $x5, $x9, $x13)
    @quarter_round($x2, $x6, $x10, $x14)
    @quarter_round($x3, $x7, $x11, $x15)
    @quarter_round($x0, $x5, $x10, $x15)
    @quarter_round($x1, $x6, $x11, $x12)
    @quarter_round($x2, $x7, $x8, $x13)
    @quarter_round($x3, $x4, $x9, $x14)
}

// the h.264 4x4 inverse transform butterfly, used once for the rows and once for the columns
macro butterfly(reg a, reg b, reg c, reg d) -> quote {
    e = ADD $a, $c
    f = SUB $a, $c
    hb = SAR $b, 1
    g = SUB hb, $d
    hd = SAR $d, 1
    h = ADD $b, hd
    $a = ADD e, h
    $b = ADD f, g
    $c = SUB f, g
    $d = SUB e, h
}

// one line per step, n lines in a row redefine x
macro inc_n(reg x, imm n) -> {
    [syntax_t] lines = []
    for int i = 0; i < n.val; i += 1 {
        lines.push(quote {
            $x = ADD $x, 1
        })
    }
    return lines
}

// every expansion has its own label ok and its own t, the t of clamp_sum is another variable
asm clamp_sum(i64 a, i64 b): i64 {
    @clamp_zero(a)
    @clamp_zero(b)
    t = ADD a, b
    @triple(t)
    RET t
}

asm swap_by_stack(i64 a, i64 b): i64 {
    @push2(a, b)
    @pop2(b, a)
    r = SUB a, b
    RET r
}

asm zero4(ptr<[i64;6]> p) {
    @zero_n(p, 4)
    RET
}

asm chacha_qr(ptr<[u32;4]> s) {
    u32 a = LD [s]
    u32 b = LD [s + 4]
    u32 c = LD [s + 8]
    u32 d = LD [s + 12]
    @quarter_round(a, b, c, d)
    [s] = ST a
    [s + 4] = ST b
    [s + 8] = ST c
    [s + 12] = ST d
    RET
}

// the chacha20 block function, rfc 7539 section 2.3.2
asm chacha_block(ptr<[u32;16]> s) {
    u32 x0 = LD [s + 0]
    u32 x1 = LD [s + 4]
    u32 x2 = LD [s + 8]
    u32 x3 = LD [s + 12]
    u32 x4 = LD [s + 16]
    u32 x5 = LD [s + 20]
    u32 x6 = LD [s + 24]
    u32 x7 = LD [s + 28]
    u32 x8 = LD [s + 32]
    u32 x9 = LD [s + 36]
    u32 x10 = LD [s + 40]
    u32 x11 = LD [s + 44]
    u32 x12 = LD [s + 48]
    u32 x13 = LD [s + 52]
    u32 x14 = LD [s + 56]
    u32 x15 = LD [s + 60]
    u32 k0 = MOV x0
    u32 k1 = MOV x1
    u32 k2 = MOV x2
    u32 k3 = MOV x3
    u32 k4 = MOV x4
    u32 k5 = MOV x5
    u32 k6 = MOV x6
    u32 k7 = MOV x7
    u32 k8 = MOV x8
    u32 k9 = MOV x9
    u32 k10 = MOV x10
    u32 k11 = MOV x11
    u32 k12 = MOV x12
    u32 k13 = MOV x13
    u32 k14 = MOV x14
    u32 k15 = MOV x15
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    @double_round(x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15)
    x0 = ADD x0, k0
    [s + 0] = ST x0
    x1 = ADD x1, k1
    [s + 4] = ST x1
    x2 = ADD x2, k2
    [s + 8] = ST x2
    x3 = ADD x3, k3
    [s + 12] = ST x3
    x4 = ADD x4, k4
    [s + 16] = ST x4
    x5 = ADD x5, k5
    [s + 20] = ST x5
    x6 = ADD x6, k6
    [s + 24] = ST x6
    x7 = ADD x7, k7
    [s + 28] = ST x7
    x8 = ADD x8, k8
    [s + 32] = ST x8
    x9 = ADD x9, k9
    [s + 36] = ST x9
    x10 = ADD x10, k10
    [s + 40] = ST x10
    x11 = ADD x11, k11
    [s + 44] = ST x11
    x12 = ADD x12, k12
    [s + 48] = ST x12
    x13 = ADD x13, k13
    [s + 52] = ST x13
    x14 = ADD x14, k14
    [s + 56] = ST x14
    x15 = ADD x15, k15
    [s + 60] = ST x15
    RET
}

asm idct4(ptr<[i32;16]> p) {
    i32 x0 = LD [p + 0]
    i32 x1 = LD [p + 4]
    i32 x2 = LD [p + 8]
    i32 x3 = LD [p + 12]
    i32 x4 = LD [p + 16]
    i32 x5 = LD [p + 20]
    i32 x6 = LD [p + 24]
    i32 x7 = LD [p + 28]
    i32 x8 = LD [p + 32]
    i32 x9 = LD [p + 36]
    i32 x10 = LD [p + 40]
    i32 x11 = LD [p + 44]
    i32 x12 = LD [p + 48]
    i32 x13 = LD [p + 52]
    i32 x14 = LD [p + 56]
    i32 x15 = LD [p + 60]
    @butterfly(x0, x1, x2, x3)
    @butterfly(x4, x5, x6, x7)
    @butterfly(x8, x9, x10, x11)
    @butterfly(x12, x13, x14, x15)
    @butterfly(x0, x4, x8, x12)
    @butterfly(x1, x5, x9, x13)
    @butterfly(x2, x6, x10, x14)
    @butterfly(x3, x7, x11, x15)
    [p + 0] = ST x0
    [p + 4] = ST x1
    [p + 8] = ST x2
    [p + 12] = ST x3
    [p + 16] = ST x4
    [p + 20] = ST x5
    [p + 24] = ST x6
    [p + 28] = ST x7
    [p + 32] = ST x8
    [p + 36] = ST x9
    [p + 40] = ST x10
    [p + 44] = ST x11
    [p + 48] = ST x12
    [p + 52] = ST x13
    [p + 56] = ST x14
    [p + 60] = ST x15
    RET
}

asm count300(i64 a): i64 {
    @inc_n(a, 300)
    RET a
}

fn main() {
    println(clamp_sum(-5, 7), clamp_sum(4, -1))
    println(swap_by_stack(10, 3))

    [i64;6] list = [1, 2, 3, 4, 5, 6]
    zero4(&list)
    println(list[0], list[3], list[4], list[5])

    // the test vector of rfc 7539 section 2.1.1
    [u32;4] state = [0x11111111, 0x01020304, 0x9b8d6f43, 0x01234567]
    chacha_qr(&state)
    println(state[0], state[1], state[2], state[3])

    [u32;16] block = [0x61707865, 0x3320646e, 0x79622d32, 0x6b206574, 0x03020100, 0x07060504, 0x0b0a0908, 0x0f0e0d0c, 0x13121110, 0x17161514, 0x1b1a1918, 0x1f1e1d1c, 0x00000001, 0x09000000, 0x4a000000, 0x00000000]
    chacha_block(&block)
    println(block[0], block[1], block[2], block[3], block[15])

    [i32;16] coeff = [1, 2, 3, 4, -5, 6, -7, 8, 9, -10, 11, -12, 13, 14, -15, 16]
    idct4(&coeff)
    println(coeff[0], coeff[5], coeff[10], coeff[15], coeff[3], coeff[12], count300(5))
}
