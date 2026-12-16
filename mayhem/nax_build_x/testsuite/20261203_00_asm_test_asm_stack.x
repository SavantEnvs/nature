type pair_t = struct{
    i64 a
    i32 b
    i32 c
}

asm stack_ops(i64 x): i64 {
    stack [u8;32] buf
    anyptr p = LEA buf
    [p] = ST x
    [p + 8] = ST 5 as i64
    i64 y = LD [p]
    i64 z = LD [p + 8]
    s = ADD y, z
    s = ADD s, @sizeof(pair_t)
    s = ADD s, @offsetof(pair_t, c)
    RET s
}

fn main() {
    println(stack_ops(100))
}
