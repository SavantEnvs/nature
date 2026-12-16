fn churn(i64 n): i64 {
    i64 total = 0
    for int i = 0; i < 10; i += 1 {
        total += n * i
    }
    return total
}

// generic registers, the same source runs on every target
asm dot_f32(ptr<[f32;4]> a, ptr<[f32;4]> b, u64 n): f32 {
    f32 F0 = 0.0
    R0 = 0

loop:
    BUGE R0, n, done
    f32 F1 = LD [a + R0 * 4]
    f32 F2 = LD [b + R0 * 4]
    F3 = FMUL F1, F2
    F0 = FADD F0, F3
    R0 = ADD R0, 1
    JMP loop

done:
    RET F0
}

// S registers keep their values across a call
asm keep(i64 x): i64 {
    i64 S0 = ADD x, 100
    i64 S1 = ADD x, 200
    i64 t = churn(x)
    r = ADD S0, S1
    r = ADD r, t
    RET r
}

// a multiply that reads a register is not fused with the add after it
asm mul_add(i64 a, i64 b, i64 c): i64 {
    R0 = MOV a
    t = MUL R0, b
    r = ADD t, c
    RET r
}

fn main() {
    [f32;4] a = [1.0, 2.0, 3.0, 4.0]
    [f32;4] b = [0.5, 0.5, 2.0, 1.0]
    println(dot_f32(&a, &b, 4), keep(2), mul_add(6, 7, 8))
}
