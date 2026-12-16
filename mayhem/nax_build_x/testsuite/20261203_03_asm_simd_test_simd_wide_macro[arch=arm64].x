// fneg dst.2d, src.2d
#target arm64
inst VNEG(vreg src):(vreg dst) -> {
    return 0x6ee0f800 | (src.id << 5) | dst.id
}

asm f(ptr<[f64;4]> p) {
    f64x4 x = VLD [p]
    f64x4 y = VNEG x
    [p] = VST y
    RET
}

fn main() {
    [f64;4] a = [1.0, 2.0, 3.0, 4.0]
    f(&a)
}
