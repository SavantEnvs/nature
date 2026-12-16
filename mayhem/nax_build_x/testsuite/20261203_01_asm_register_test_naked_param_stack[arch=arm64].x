#naked
asm f(i64 a0, i64 a1, i64 a2, i64 a3, i64 a4, i64 a5, i64 a6, i64 a7, i64 a8): i64 {
    a0 = ADD a0, a8
    RET a0
}

fn main() {
    println(f(1, 2, 3, 4, 5, 6, 7, 8, 9))
}
