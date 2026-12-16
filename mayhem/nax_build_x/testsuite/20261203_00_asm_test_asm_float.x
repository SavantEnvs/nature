asm float_ops(ptr<[f64;5]> out, f64 a, f64 b) {
    f64 v = FADD a, b
    [out] = ST v
    v = FSUB a, b
    [out + 8] = ST v
    v = FMUL a, b
    [out + 16] = ST v
    v = FDIV a, b
    [out + 24] = ST v
    v = FNEG a
    [out + 32] = ST v
    RET
}

asm half(f32 x): f32 {
    y = FMUL x, 0.5
    RET y
}

// a float mul and add stay two instructions, 0.1 * 10.0 rounds to 1.0 and the sum is exactly 0, a fused one keeps the
// error of the product
asm mul_add(f64 a, f64 b, f64 c): f64 {
    p = FMUL a, b
    s = FADD p, c
    RET s
}

fn main() {
    [f64;5] out = [0.0, 0.0, 0.0, 0.0, 0.0]
    float_ops(&out, 7.5, 2.5)
    println(out[0], out[1], out[2], out[3], out[4])
    println(half(3.0))
    println(mul_add(0.1, 10.0, -1.0) == 0.0)
}
