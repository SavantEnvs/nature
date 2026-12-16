asm f(i64 a): i64 {
    i64 S0 = ADD a, 1
    u32 S0 = ADD a, 2
    RET S0
}

fn main() {
    println(f(1))
}
