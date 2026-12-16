asm f(i64 a): i64 {
    i64 loop = 0
loop:
    loop = ADD loop, 1
    BNE loop, a, loop
    RET loop
}

fn main() {
    println(f(3))
}
