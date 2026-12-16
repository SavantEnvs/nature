asm f(i64 a): i64 {
    BEQ a, 0, done
    RET a
}

fn main() {
    println(f(1))
}
