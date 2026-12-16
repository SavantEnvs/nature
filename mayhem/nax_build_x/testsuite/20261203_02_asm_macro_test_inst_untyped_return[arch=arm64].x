#target arm64
inst HINT() -> {
    return 0xd503201f
}

asm f() {
    HINT
    RET
}

fn main() {
    f()
}
