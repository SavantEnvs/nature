fn tick(i64 x): i64 {
    return x * 2
}

// no register survives the call and #naked asm has no frame to spill to
#naked
asm f(i64 a): i64 {
    i64 keep = ADD a, 100
    i64 t = tick(a)
    i64 u = ADD t, keep
    RET u
}

fn main() {
    println(f(5))
}
