asm inc(i64 i): i64 {
    i = i + 1
    RET i
}

fn main() {
    println(inc(1))
}
