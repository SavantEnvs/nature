asm add(i64 a, i64 b): i64 {
    c = ADDD a, b
    RET c
}

fn main() {
    println(add(1, 2))
}
