asm f(ptr<[f32;4]> p) {
    f32x4 x = VLD [p]
    [p] = VST x
    RET
}

fn main() {
    [f32;4] a = [1.0, 2.0, 3.0, 4.0]
    f(&a)
}
