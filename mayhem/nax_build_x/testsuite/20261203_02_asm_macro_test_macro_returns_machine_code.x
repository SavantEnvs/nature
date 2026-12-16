// machine code comes from an inst, a macro returns code
macro NOP1() -> {
    return 0x90 as u8
}

asm f(): i64 {
    NOP1
    i64 r = 1
    RET r
}

fn main() {
    println(f())
}
