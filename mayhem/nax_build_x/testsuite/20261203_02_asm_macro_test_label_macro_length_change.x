// the length of the instruction depends on the label offset, the second pass finds another length
#target arm64
inst JUMPY(label target) -> {
    if target.offset == 0 {
        return 0xd503201f as u32
    }
    return [0xd503201f as u32, 0xd503201f as u32]
}

#target amd64
inst JUMPY(label target) -> {
    if target.offset == 0 {
        return [0x90]
    }
    return [0x90, 0x90]
}

#target riscv64
inst JUMPY(label target) -> {
    if target.offset == 0 {
        return 0x00000013 as u32
    }
    return [0x00000013 as u32, 0x00000013 as u32]
}

asm f(): i64 {
    JUMPY done
    NOP

done:
    i64 r = 1
    RET r
}

fn main() {
    println(f())
}
