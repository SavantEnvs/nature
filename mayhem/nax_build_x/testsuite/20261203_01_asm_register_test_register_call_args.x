fn pair(u64 x, u64 y): u64 {
    return x * 10 + y
}

type triple_t = struct {
    i64 a
    i64 b
    i64 c
}

var seen = 0

fn record(i64 v): triple_t {
    seen = v
    return triple_t{a: v, b: v, c: v}
}

// a struct result goes through a hidden pointer, in rdi on amd64 and in a0 on riscv64, and R5 is that register
// there: the argument is still read before the pointer is written
asm call_record() {
    R5 = 41
    record(R5)
    RET
}

// arguments in pinned registers are all read before any argument register is written:
// R0 and R1 are x0 and x1 on arm64, R4 and R5 are rsi and rdi on amd64, R5 is a0 on riscv64
asm args_order(): u64 {
    R0 = 1
    R1 = 2
    u64 p = pair(R1, R0)
    u64 a = 3
    R0 = 4
    u64 q = pair(a, R0)
    R4 = 5
    R5 = 6
    u64 r = pair(R4, R5)
    s = MUL p, 10000
    t = MUL q, 100
    s = ADD s, t
    s = ADD s, r
    RET s
}

fn main() {
    call_record()
    println(args_order(), seen)
}
