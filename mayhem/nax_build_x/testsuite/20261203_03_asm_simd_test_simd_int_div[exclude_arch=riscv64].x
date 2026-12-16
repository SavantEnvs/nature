asm f(ptr<[i32;4]> a) {
    i32x4 x = VLD [a]
    i32x4 q = VDIV x, x
    [a] = VST q
    RET
}

fn main() {
    [i32;4] a = [1, 2, 3, 4]
    f(&a)
}
