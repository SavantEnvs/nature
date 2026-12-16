fn churn(f64 x): f64 {
    f64 total = 0.0
    for int i = 0; i < 10; i += 1 {
        total += x * (i as f64)
    }
    return total
}

// a vector wider than a hardware register is one instruction per register wide part
asm vec_f64(ptr<[f64;16]> a, ptr<[f64;16]> out) {
    f64x8 x = VLD [a]
    f64x8 y = VLD [a + 64]
    f64x8 s = VADD x, y
    s = VMUL s, y
    s = VDIV s, x
    [out] = VST s
    f64x8 z = 0.0
    z = VSUB z, y
    [out + 64] = VST z
    RET
}

asm vec_int(ptr<[i32;16]> a, ptr<[i32;16]> out) {
    i32x8 x = VLD [a]
    i32x8 y = VLD [a + 32]
    i32x8 s = VMUL x, y
    s = VADD s, x
    [out] = VST s
    v256 b = VLD [a]
    v256 c = VLD [a + 32]
    b = VXOR b, c
    [out + 32] = VST b
    RET
}

// 128 bit lines next to 256 bit ones, the u8 lanes wrap around
asm vec_mixed(ptr<[u8;64]> a, ptr<[u8;64]> out) {
    u8x16 x = VLD [a]
    u8x16 y = VLD [a + 16]
    x = VADD x, y
    [out] = VST x
    u8x32 w = VLD [a + 32]
    u8x32 v = VLD [a]
    w = VSUB w, v
    [out + 16] = VST w
    i16x16 h = VLD [a]
    h = VMUL h, h
    [out + 48] = VST h
    RET
}

// V0 holds an f32x16 where a hardware register is that wide, elsewhere it becomes a variable. R1 and R2 are the base
// and the index
asm vec_registers(ptr<[f64;40]> a, ptr<[f64;24]> out) {
    f32x16 V0 = VLD [a]
    V0 = VADD V0, V0
    anyptr R1 = LEA [a]
    i64 R2 = 2
    f64x8 V10 = VLD [R1]
    f64x8 V11 = VLD [R1 + R2 * 8 + 48]
    f64x8 V8 = VADD V10, V11
    V8 = VMUL V8, V10
    [out] = VST V8
    f64x2 V5 = VLD [R1 + R2 * 8 + 128]
    f64x2 V3 = VLD [R1 + 144]
    V5 = VSUB V5, V3
    [out + 64] = VST V5
    f64x4 V9 = VLD [R1 + R2 * 8 + 112]
    V9 = VADD V9, V9
    [out + 80] = VST V9
    [out + 112] = VST V0
    f64x2 V7 = VLD [R1 + 160]
    V7 = VADD V7, V7
    [out + 176] = VST V7
    RET
}

// twelve vectors stay live across a call, each part goes to a spill slot
asm vec_spill(ptr<[f64;96]> data, ptr<[f64;8]> out): f64 {
    f64x8 v0 = VLD [data]
    f64x8 v1 = VLD [data + 64]
    f64x8 v2 = VLD [data + 128]
    f64x8 v3 = VLD [data + 192]
    f64x8 v4 = VLD [data + 256]
    f64x8 v5 = VLD [data + 320]
    f64x8 v6 = VLD [data + 384]
    f64x8 v7 = VLD [data + 448]
    f64x8 v8 = VLD [data + 512]
    f64x8 v9 = VLD [data + 576]
    f64x8 v10 = VLD [data + 640]
    f64x8 v11 = VLD [data + 704]
    f64 t = churn(2.0)
    f64x8 s = VADD v0, v1
    s = VADD s, v2
    s = VADD s, v3
    s = VADD s, v4
    s = VADD s, v5
    s = VADD s, v6
    s = VADD s, v7
    s = VADD s, v8
    s = VADD s, v9
    s = VADD s, v10
    s = VADD s, v11
    [out] = VST s
    RET t
}

// four f32x16 coefficients stay live around the loop next to the four loaded ones, 32 parts of 128 bits. amd64 has
// 15 registers for them, so the loop spills some coefficients and loads them again at the back edge
asm vec_loop(anyptr dst, anyptr src, i64 chunks, anyptr k) {
    BEQ chunks, 0, done
    f32x16 k0 = VLD [k]
    f32x16 k1 = VLD [k + 64]
    f32x16 k2 = VLD [k + 128]
    f32x16 k3 = VLD [k + 192]
loop:
    f32x16 x0 = VLD [src]
    f32x16 x1 = VLD [src + 4]
    f32x16 x2 = VLD [src + 8]
    f32x16 x3 = VLD [src + 12]
    x0 = VMUL x0, k0
    x1 = VMUL x1, k1
    x2 = VMUL x2, k2
    x3 = VMUL x3, k3
    x0 = VADD x0, x1
    x0 = VADD x0, x2
    x0 = VADD x0, x3
    [dst] = VST x0
    src = ADD src, 64
    dst = ADD dst, 64
    chunks = SUB chunks, 1
    BNE chunks, 0, loop
done:
    RET
}

fn main() {
    [f64;16] a = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 2.0, 2.0, 2.0, 2.0, 4.0, 4.0, 4.0, 4.0]
    [f64;16] out = [0.0; 16]
    vec_f64(&a, &out)
    println(out[0], out[3], out[4], out[7], out[8], out[15])

    [i32;16] b = [1, 2, 3, 4, 5, 6, 7, 8, 10, 10, 10, 10, -1, -1, -1, 3]
    [i32;16] r = [0; 16]
    vec_int(&b, &r)
    println(r[0], r[3], r[4], r[7], r[8], r[15])

    [u8;64] bytes = [0; 64]
    for int i = 0; i < 64; i += 1 {
        bytes[i] = (i * 7) as u8
    }
    [u8;64] c = [0; 64]
    vec_mixed(&bytes, &c)
    println(c[0], c[15], c[16], c[47], c[48], c[49], c[63])

    [f64;40] d = [0.0; 40]
    for int i = 0; i < 40; i += 1 {
        d[i] = (i + 1) as f64
    }
    [f64;24] o = [0.0; 24]
    vec_registers(&d, &o)
    println(o[0], o[1], o[7], o[8], o[9], o[10], o[13], o[22], o[23])

    [f64;96] data = [0.0; 96]
    for int i = 0; i < 96; i += 1 {
        data[i] = i as f64
    }
    [f64;8] sum = [0.0; 8]
    var t = vec_spill(&data, &sum)
    println(sum[0], sum[1], sum[7], t)

    [f32;64] k = [0.0; 64]
    for int i = 0; i < 64; i += 1 {
        k[i] = (i / 16 + 1) as f32
    }
    [f32;40] src = [0.0; 40]
    for int i = 0; i < 40; i += 1 {
        src[i] = i as f32
    }
    [f32;32] dst = [0.0; 32]
    vec_loop(&dst as anyptr, &src as anyptr, 2, &k as anyptr)
    println(dst[0], dst[1], dst[15], dst[16], dst[31])
}
