asm vec_f32(ptr<[f32;8]> a, ptr<[f32;8]> b, ptr<[f32;16]> out) {
    f32x4 x = VLD [a]
    f32x4 y = VLD [b]
    f32x4 s = VADD x, y
    [out] = VST s
    s = VSUB x, y
    [out + 16] = VST s
    f32x4 p = VMUL x, y
    s = VDIV p, y
    [out + 32] = VST s

    // an unaligned load, one float in
    f32x4 u = VLD [a + 4]
    f32x4 z = 0.0
    z = VADD z, u
    [out + 48] = VST z
    RET
}

asm vec_f64(ptr<[f64;4]> a, ptr<[f64;2]> out) {
    f64x2 x = VLD [a]
    f64x2 y = VLD [a + 16]
    f64x2 q = VDIV x, y
    [out] = VST q
    RET
}

// the two halves are in V0 and V1, the horizontal sum goes through a stack slot
asm hsum(ptr<[f32;8]> a): f32 {
    f32x4 V0 = VLD [a]
    f32x4 V1 = VLD [a + 16]
    f32x4 s = VADD V0, V1
    stack [f32;4] tmp
    anyptr t = LEA tmp
    [t] = VST s
    f32 e0 = LD [t]
    f32 e1 = LD [t + 4]
    f32 e2 = LD [t + 8]
    f32 e3 = LD [t + 12]
    r = FADD e0, e1
    r = FADD r, e2
    r = FADD r, e3
    RET r
}

fn main() {
    [f32;8] a = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0]
    [f32;8] b = [0.5, 0.5, 2.0, 4.0, 1.0, 1.0, 1.0, 1.0]
    [f32;16] out = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
    vec_f32(&a, &b, &out)
    println(out[0], out[1], out[2], out[3])
    println(out[4], out[5], out[6], out[7])
    println(out[8], out[9], out[10], out[11])
    println(out[12], out[13], out[14], out[15])

    [f64;4] c = [9.0, 1.0, 3.0, 4.0]
    [f64;2] q = [0.0, 0.0]
    vec_f64(&c, &q)
    println(q[0], q[1], hsum(&a))
}
