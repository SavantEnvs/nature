asm add(i64 a, i64 b): i64 {
    c = FADD a, b
    RET c
}

fn main() {
    println(add(1, 2))
}
