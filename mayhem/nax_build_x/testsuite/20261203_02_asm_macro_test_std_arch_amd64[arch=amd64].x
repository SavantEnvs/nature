import arch.amd64

asm mul(i64 a, i64 b): i64 {
    c = amd64.IMUL64 a, b
    RET c
}

// lo and hi get the types of eax and edx
asm ticks(): u64 {
    lo, hi = amd64.RDTSC
    u64 h = UEXT hi
    u64 l = UEXT lo
    h = SHL h, 32
    t = OR h, l
    RET t
}

fn main() {
    var t1 = ticks()
    var t2 = ticks()
    println(mul(6, 7), t2 >= t1)
}
