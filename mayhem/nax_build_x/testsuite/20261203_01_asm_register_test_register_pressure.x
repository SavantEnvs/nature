fn churn(i64 n): i64 {
    i64 total = 0
    for int i = 0; i < 10; i += 1 {
        total += n * i
    }
    return total
}

// S11 is outside the register table of every target, it becomes a virtual register.
// twenty values stay live across the call, more than any target has callee-saved registers
asm pressure(i64 seed): i64 {
    i64 x = ADD seed, 21
    i64 S11 = ADD seed, 22
    f64 f = SITOF seed
    i64 v1 = ADD seed, 1
    i64 v2 = ADD seed, 2
    i64 v3 = ADD seed, 3
    i64 v4 = ADD seed, 4
    i64 v5 = ADD seed, 5
    i64 v6 = ADD seed, 6
    i64 v7 = ADD seed, 7
    i64 v8 = ADD seed, 8
    i64 v9 = ADD seed, 9
    i64 v10 = ADD seed, 10
    i64 v11 = ADD seed, 11
    i64 v12 = ADD seed, 12
    i64 v13 = ADD seed, 13
    i64 v14 = ADD seed, 14
    i64 v15 = ADD seed, 15
    i64 v16 = ADD seed, 16
    i64 v17 = ADD seed, 17
    i64 v18 = ADD seed, 18
    i64 v19 = ADD seed, 19
    i64 v20 = ADD seed, 20
    i64 t = churn(seed)
    i64 r = ADD v1, v2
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
    r = ADD r, v13
    r = ADD r, v14
    r = ADD r, v15
    r = ADD r, v16
    r = ADD r, v17
    r = ADD r, v18
    r = ADD r, v19
    r = ADD r, v20
    r = ADD r, x
    r = ADD r, S11
    r = ADD r, t
    i64 g = FTOSI f
    r = ADD r, g
    RET r
}

fn main() {
    println(pressure(1))
}
