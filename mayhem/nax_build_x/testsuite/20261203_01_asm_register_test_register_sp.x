fn churn(i64 n): i64 {
    i64 total = 0
    for int i = 0; i < 10; i += 1 {
        total += n * i
    }
    return total
}

// SP moves inside the function while v1..v12 sit in spill slots, which are addressed through FP
asm sp_ops(i64 a, i64 b): i64 {
    i64 v1 = ADD a, 1
    i64 v2 = ADD a, 2
    i64 v3 = ADD a, 3
    i64 v4 = ADD a, 4
    i64 v5 = ADD a, 5
    i64 v6 = ADD a, 6
    i64 v7 = ADD a, 7
    i64 v8 = ADD a, 8
    i64 v9 = ADD a, 9
    i64 v10 = ADD a, 10
    i64 v11 = ADD a, 11
    i64 v12 = ADD a, 12
    SP = SUB SP, 16
    [SP] = ST a
    [SP + 8] = ST b
    i64 t = churn(a)
    i64 low = AND SP, 15
    stack [u64;1] slot
    anyptr p = LEA slot
    [p] = ST SP
    u64 saved = LD [p]
    bool same = SEQ saved, SP
    i64 x = LD [SP]
    i64 y = LD [SP + 8]
    SP = ADD SP, 16
    r = SUB x, y
    r = ADD r, t
    r = ADD r, low
    i64 one = UEXT same
    r = ADD r, one
    r = ADD r, v1
    r = ADD r, v2
    r = ADD r, v3
    r = ADD r, v4
    r = ADD r, v5
    r = ADD r, v6
    r = ADD r, v7
    r = ADD r, v8
    r = ADD r, v9
    r = ADD r, v10
    r = ADD r, v11
    r = ADD r, v12
    RET r
}

fn main() {
    println(sp_ops(50, 8))
}
