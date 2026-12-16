asm pick(i64 a): i64 {
    BEQ a, 0, skip
    i64 b = ADD a, 1
skip:
    RET b
}

fn main() {
    println(pick(1))
}
