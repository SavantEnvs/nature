#target arm64
inst HINT(imm n) -> {
    if n.val == 0 {
        return 0xd503201f as u32
    }
}

asm f() {
    HINT 1
    RET
}

fn main() {
    f()
}
