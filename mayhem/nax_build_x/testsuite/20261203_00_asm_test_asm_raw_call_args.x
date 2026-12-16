fn twice(i64 v): i64 {
    return v * 2
}

asm calc(i64 a): i64 {
    CALL twice(a)
    RET a
}

fn main() {
    println(calc(21))
}
