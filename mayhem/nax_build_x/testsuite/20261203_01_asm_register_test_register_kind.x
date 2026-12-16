asm f(i64 a): i64 {
    i64 F0 = MOV a
    RET F0
}

fn main() {
    println(f(1))
}
