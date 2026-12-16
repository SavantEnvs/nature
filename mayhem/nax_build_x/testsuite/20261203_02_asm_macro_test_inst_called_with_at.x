#target arm64
inst NOTHING() -> {
    return []
}

#target amd64
inst NOTHING() -> {
    return []
}

#target riscv64
inst NOTHING() -> {
    return []
}

// an inst is called as an instruction
asm f(): i64 {
    @NOTHING()
    i64 r = 1
    RET r
}

fn main() {
    println(f())
}
