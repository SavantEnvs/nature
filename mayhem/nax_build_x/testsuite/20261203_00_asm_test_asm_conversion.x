asm int_conv(ptr<[i64;4]> out, i32 small) {
    i64 a = SEXT small
    [out] = ST a
    u64 b = UEXT small
    [out + 8] = ST b
    u8 c = TRUNC small
    i64 x = UEXT c
    [out + 16] = ST x
    u16 d = TRUNC small
    x = UEXT d
    [out + 24] = ST x
    RET
}

asm float_conv(ptr<[f64;5]> fout, ptr<[i64;4]> iout, f64 x, f32 y, i64 n, u64 un) {
    f64 a = FEXT y
    [fout] = ST a
    f32 b = FTRUNC x
    a = FEXT b
    [fout + 8] = ST a
    a = SITOF n
    [fout + 16] = ST a
    a = UITOF un
    [fout + 24] = ST a
    i64 c = FTOSI x
    [iout] = ST c
    u64 d = FTOUI y
    [iout + 8] = ST d
    u32 bits = BITCAST y
    i64 e = UEXT bits
    [iout + 16] = ST e
    f32 back = BITCAST bits
    a = FEXT back
    [fout + 32] = ST a
    u64 xbits = BITCAST x
    f64 xback = BITCAST xbits
    i64 f = FTOSI xback
    [iout + 24] = ST f
    RET
}

// a narrow value that overflowed in its register is extended from its own width
asm narrow_wrap(i8 a, i8 b, u8 c, u8 d): i64 {
    i8 s = ADD a, b
    i64 x = SEXT s
    u8 t = ADD c, d
    u64 y = UEXT t
    r = ADD x, y
    RET r
}

fn main() {
    [i64;4] ints = [0, 0, 0, 0]
    int_conv(&ints, -5)
    println(ints[0], ints[1], ints[2], ints[3], narrow_wrap(100, 100, 200, 100))

    [f64;5] fout = [0.0, 0.0, 0.0, 0.0, 0.0]
    [i64;4] iout = [0, 0, 0, 0]
    i64 minus_one = -1
    float_conv(&fout, &iout, -2.75, 1.5, -3, minus_one as u64)
    println(fout[0], fout[1], fout[2], fout[3], fout[4])
    println(iout[0], iout[1], iout[2], iout[3])
}
