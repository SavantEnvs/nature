// the parameters of #naked asm are the registers they arrive in and RET x puts x in the return register,
// so these compile on every target as they are
#naked
asm add2(i64 a, i64 b): i64 {
    a = ADD a, b
    RET a
}

#naked
asm madd(f64 x, f64 y, f64 z): f64 {
    x = FMUL x, y
    x = FADD x, z
    RET x
}

// windows counts the two kinds together, b is the third parameter there
#naked
asm pick(i64 a, f64 x, i64 b): i64 {
    a = SUB a, b
    RET a
}

#naked
asm pickf(i64 a, f64 x, f64 y): f64 {
    x = FSUB x, y
    RET x
}

#naked
asm second(i64 a, i64 b): i64 {
    RET b
}

#naked
asm narrow(u8 a, i32 b): i32 {
    RET b
}

fn main() {
    println(add2(40, 2), madd(2.0, 3.0, 0.5), pick(10, 1.5, 3), pickf(7, 2.5, 0.5), second(1, 2), narrow(1, -5))
}
