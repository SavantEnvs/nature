const STRIDE = 3

asm int_ops(ptr<[i64;16]> out, i64 a, i64 b, u64 ua, u64 ub) {
    i64 v = ADD a, b
    [out] = ST v
    v = SUB a, b
    [out + 8] = ST v
    v = MUL a, b
    [out + 16] = ST v
    v = SDIV a, b
    [out + 24] = ST v
    v = SREM a, b
    [out + 32] = ST v
    v = NEG a
    [out + 40] = ST v
    v = AND a, 0xff
    [out + 48] = ST v
    v = OR a, 0b1010
    [out + 56] = ST v
    v = XOR a, b
    [out + 64] = ST v
    v = NOT a
    [out + 72] = ST v
    v = SHL a, 2
    [out + 80] = ST v
    v = SAR a, 1
    [out + 88] = ST v
    v = ADD a, STRIDE * 4
    [out + 96] = ST v
    u64 u = UDIV ua, ub
    [out + 104] = ST u
    u = UREM ua, ub
    [out + 112] = ST u
    u = SHR ua, 60
    [out + 120] = ST u
    RET
}

// the remainder of an 8 bit division is read from ah, into a register that needs a rex prefix on amd64 and after the
// next division
asm narrow_rem(ptr<[u8;2]> bytes, ptr<[i16;2]> wide, ptr<[i64;3]> out) {
    u8 R1 = LD [bytes]
    i16 S0 = LD [wide]
    R1 = UREM R1, 16
    S0 = SDIV S0, 3
    u8 d = ADD R1, 255
    i64 x = UEXT R1
    [out] = ST x
    x = SEXT S0
    [out + 8] = ST x
    x = UEXT d
    [out + 16] = ST x
    RET
}

fn main() {
    [i64;16] out = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    i64 minus_one = -1
    int_ops(&out, -7, 3, minus_one as u64, 7)
    println(out[0], out[1], out[2], out[3], out[4], out[5])
    println(out[6], out[7], out[8], out[9], out[10], out[11], out[12])
    println(out[13], out[14], out[15])

    [u8;2] bytes = [200, 0]
    [i16;2] wide = [-1000, 0]
    [i64;3] rem = [0, 0, 0]
    narrow_rem(&bytes, &wide, &rem)
    println(rem[0], rem[1], rem[2])
}
