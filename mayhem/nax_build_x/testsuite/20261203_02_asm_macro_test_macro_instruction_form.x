macro ADD_TO(reg x, imm n) -> quote {
    $x = ADD $x, $n
}

macro ADD_IMM(imm n, reg x) -> quote {
    $x = ADD $x, $n
}

// a template calls a macro like an instruction too
macro ADD_TWICE(reg x, imm n) -> quote {
    ADD_TO $x, $n
    ADD_TO $x, $n
}

macro BUMP() -> quote {
    S1 = ADD S1, 1
}

asm twice(i64 v): i64 {
    i64 r = ADD v, v
    RET r
}

// a macro called as an instruction is the call @NAME(...), among declarations, copies, calls and labels
asm run(i64 a): i64 {
    i64 S1 = 0
    i64 t = a
    ADD_TO t, 5
    @ADD_TO(t, 1)
    ADD_TWICE t, 2
    ADD_IMM -3, t
    BUMP
    @BUMP()
    i64 u = twice(t)
    BLE u, 100, small
    ADD_TO u, -100
small:
    r = ADD u, S1
    RET r
}

fn main() {
    println(run(3), run(60))
}
