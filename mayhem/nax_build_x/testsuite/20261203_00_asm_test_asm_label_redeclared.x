asm f(i64 a): i64 {
loop:
    a = SUB a, 1
loop:
    BNE a, 0, loop
    RET a
}

fn main() {
    println(f(3))
}
