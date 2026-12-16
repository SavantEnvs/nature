asm f(i64 a): i64 {
    S0 = ADD a, 1
    i64 S0 = ADD a, 2
    RET S0
}

fn main() {
    println(f(1))
}
