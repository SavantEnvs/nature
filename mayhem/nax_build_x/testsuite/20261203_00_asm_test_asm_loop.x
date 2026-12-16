asm dot_f32(ptr<[f32;4]> a, ptr<[f32;4]> b, u64 n): f32 {
    f32 acc = 0.0
    u64 i = 0

loop:
    BUGE i, n, done
    f32 va = LD [a + i * 4]
    f32 vb = LD [b + i * 4]
    prod = FMUL va, vb
    acc = FADD acc, prod
    i = ADD i, 1
    JMP loop

done:
    RET acc
}

asm store_pair(ptr<[u64;2]> p, u64 v1, u64 v2) {
    [p + 0] = ST v1
    [p + 8] = ST v2
    RET
}

// labels are private to a function, count uses the same names as dot_f32
asm count(u64 n): u64 {
    u64 total = 0

loop:
    BEQ n, 0, done
    total = ADD total, n
    n = SUB n, 1
    JMP loop

done:
    RET total
}

// a guard in front of a loop that tests at the bottom, the loop is entered from the guard and from itself
asm count_down(u64 n): u64 {
    u64 total = 0
    BEQ n, 0, done

loop:
    total = ADD total, n
    n = SUB n, 1
    BNE n, 0, loop

done:
    RET total
}

fn main() {
    [f32;4] a = [1.0, 2.0, 3.0, 4.0]
    [f32;4] b = [0.5, 0.5, 2.0, 1.0]
    println(dot_f32(&a, &b, 4))

    [u64;2] pair = [0, 0]
    store_pair(&pair, 7, 9)
    println(pair[0], pair[1], count(10), count_down(0), count_down(10))
}
