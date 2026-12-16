import arch.amd64

asm f(): i64 {
    amd64.RAX = 1
    i64 r = amd64.RAX
    RET r
}

fn main() {
    println(f())
}
