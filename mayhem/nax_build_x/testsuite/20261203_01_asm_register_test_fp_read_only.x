asm f(): u64 {
    FP = SP
    u64 r = 0
    RET r
}

fn main() {
    println(f())
}
