// an inst may return no code, the jump skips exactly the one instruction behind the empty inst
#target amd64
inst SKIP() -> {
    // jmp +1
    return [0xeb, 0x01]
}

#target amd64
inst TRAP() -> {
    // int3
    return [0xcc]
}

#target amd64
inst NOTHING() -> {
    return []
}

#target arm64
inst SKIP() -> {
    // b +8
    return 0x14000002 as u32
}

#target arm64
inst TRAP() -> {
    // brk #0
    return 0xd4200000 as u32
}

#target arm64
inst NOTHING() -> {
    return []
}

#naked
asm f(i64 a): i64 {
    a = ADD a, 1
    SKIP
    NOTHING
    TRAP
    a = ADD a, 1
    RET a
}

fn main() {
    println(f(40))
}
