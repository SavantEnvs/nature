asm compare(ptr<[bool;16]> out, i64 a, i64 b, u64 ua, u64 ub, f64 x, f64 y) {
    bool r = SEQ a, b
    [out] = ST r
    r = SNE a, b
    [out + 1] = ST r
    r = SLT a, b
    [out + 2] = ST r
    r = SLE a, b
    [out + 3] = ST r
    r = SGT a, b
    [out + 4] = ST r
    r = SGE a, b
    [out + 5] = ST r
    r = ULT ua, ub
    [out + 6] = ST r
    r = ULE ua, ub
    [out + 7] = ST r
    r = UGT ua, ub
    [out + 8] = ST r
    r = UGE ua, ub
    [out + 9] = ST r
    r = FSEQ x, y
    [out + 10] = ST r
    r = FSNE x, y
    [out + 11] = ST r
    r = FSLT x, y
    [out + 12] = ST r
    r = FSLE x, y
    [out + 13] = ST r
    r = FSGT x, y
    [out + 14] = ST r
    r = FSGE x, y
    [out + 15] = ST r
    RET
}

// a taken branch skips its bit, so the mask holds the branches that fell through
asm branch_mask(i64 a, i64 b, u64 ua, u64 ub, f64 x, f64 y): i64 {
    i64 m = 0
    BEQ a, b, l1
    m = OR m, 0x1
l1:
    BNE a, b, l2
    m = OR m, 0x2
l2:
    BLT a, b, l3
    m = OR m, 0x4
l3:
    BLE a, b, l4
    m = OR m, 0x8
l4:
    BGT a, b, l5
    m = OR m, 0x10
l5:
    BGE a, b, l6
    m = OR m, 0x20
l6:
    BULT ua, ub, l7
    m = OR m, 0x40
l7:
    BULE ua, ub, l8
    m = OR m, 0x80
l8:
    BUGT ua, ub, l9
    m = OR m, 0x100
l9:
    BUGE ua, ub, l10
    m = OR m, 0x200
l10:
    FBEQ x, y, l11
    m = OR m, 0x400
l11:
    FBNE x, y, l12
    m = OR m, 0x800
l12:
    FBLT x, y, l13
    m = OR m, 0x1000
l13:
    FBLE x, y, l14
    m = OR m, 0x2000
l14:
    FBGT x, y, l15
    m = OR m, 0x4000
l15:
    FBGE x, y, l16
    m = OR m, 0x8000
l16:
    JMP skip
    m = OR m, 0x10000
skip:
    NOP
    RET m
}

fn main() {
    [bool;16] out = [false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false]
    i64 minus_one = -1
    u64 umax = minus_one as u64
    compare(&out, -1, 1, umax, 1, 1.5, 2.5)
    println(out[0], out[1], out[2], out[3], out[4], out[5])
    println(out[6], out[7], out[8], out[9])
    println(out[10], out[11], out[12], out[13], out[14], out[15])
    println(branch_mask(-1, 1, umax, 1, 1.5, 2.5))
}
