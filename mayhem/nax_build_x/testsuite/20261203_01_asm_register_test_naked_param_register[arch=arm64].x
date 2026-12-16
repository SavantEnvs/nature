// R1 is x1, the register of b on arm64
#naked
asm f(i64 a, i64 b): i64 {
    R1 = ADD a, 1
    RET R1
}

fn main() {
    println(f(1, 2))
}
