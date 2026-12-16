asm add(i64 a, i64 b): i64 {
    c = ADD a, b
    RET c
}

fn main() {
    println(add(40, 2))
}
