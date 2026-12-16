import arch.arm64

#target arm64
asm f(ptr<[f64;4]> p) {
    f64x4 arm64.V0 = VLD [p]
    [p] = VST arm64.V0
    RET
}

fn main() {
    [f64;4] a = [1.0, 2.0, 3.0, 4.0]
    f(&a)
}
