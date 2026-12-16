asm add(f64 a, f64 b): f64 {
    c = ADD a, b
    RET c
}

fn main() {
    println(add(1.0, 2.0))
}
