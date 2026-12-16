asm f(ptr<[i64;2]> p): i64 {
    i64 v = LD [p + SP * 8]
    RET v
}

fn main() {
    [i64;2] list = [1, 2]
    println(f(&list))
}
