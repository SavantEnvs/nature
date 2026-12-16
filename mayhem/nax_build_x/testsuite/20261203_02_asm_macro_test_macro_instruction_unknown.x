asm f(i64 a): i64 {
    FOO a, 1
    RET a
}

fn main() {
    println(f(1))
}
