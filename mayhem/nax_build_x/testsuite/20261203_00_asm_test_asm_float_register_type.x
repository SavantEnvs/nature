asm f(f64 x): f64 {
    F1 = F2
    RET x
}

fn main() {
    println(f(1.0))
}
