fn churn(f64 x): f64 {
    f64 total = 0.0
    for int i = 0; i < 10; i += 1 {
        total += x * (i as f64)
    }
    return total
}

// 32 vectors stay live across a call that uses the float registers, they all go to 16 byte spill slots.
// arm64 keeps only the low 64 bits of v8..v15 across a call, a whole vector cannot rely on them
asm spill(ptr<[f32;36]> data, ptr<[f32;4]> out): f64 {
    f32x4 v0 = VLD [data]
    f32x4 v1 = VLD [data + 4]
    f32x4 v2 = VLD [data + 8]
    f32x4 v3 = VLD [data + 12]
    f32x4 v4 = VLD [data + 16]
    f32x4 v5 = VLD [data + 20]
    f32x4 v6 = VLD [data + 24]
    f32x4 v7 = VLD [data + 28]
    f32x4 v8 = VLD [data + 32]
    f32x4 v9 = VLD [data + 36]
    f32x4 v10 = VLD [data + 40]
    f32x4 v11 = VLD [data + 44]
    f32x4 v12 = VLD [data + 48]
    f32x4 v13 = VLD [data + 52]
    f32x4 v14 = VLD [data + 56]
    f32x4 v15 = VLD [data + 60]
    f32x4 v16 = VLD [data + 64]
    f32x4 v17 = VLD [data + 68]
    f32x4 v18 = VLD [data + 72]
    f32x4 v19 = VLD [data + 76]
    f32x4 v20 = VLD [data + 80]
    f32x4 v21 = VLD [data + 84]
    f32x4 v22 = VLD [data + 88]
    f32x4 v23 = VLD [data + 92]
    f32x4 v24 = VLD [data + 96]
    f32x4 v25 = VLD [data + 100]
    f32x4 v26 = VLD [data + 104]
    f32x4 v27 = VLD [data + 108]
    f32x4 v28 = VLD [data + 112]
    f32x4 v29 = VLD [data + 116]
    f32x4 v30 = VLD [data + 120]
    f32x4 v31 = VLD [data + 124]
    f64 t = churn(2.0)
    f32x4 s = VADD v0, v1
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
    s = VADD s, v12
    s = VADD s, v13
    s = VADD s, v14
    s = VADD s, v15
    s = VADD s, v16
    s = VADD s, v17
    s = VADD s, v18
    s = VADD s, v19
    s = VADD s, v20
    s = VADD s, v21
    s = VADD s, v22
    s = VADD s, v23
    s = VADD s, v24
    s = VADD s, v25
    s = VADD s, v26
    s = VADD s, v27
    s = VADD s, v28
    s = VADD s, v29
    s = VADD s, v30
    s = VADD s, v31
    [out] = VST s
    RET t
}

fn main() {
    [f32;36] data = [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0, 21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0, 31.0, 32.0, 33.0, 34.0, 35.0]
    [f32;4] out = [0.0, 0.0, 0.0, 0.0]
    var t = spill(&data, &out)
    println(out[0], out[1], out[2], out[3], t)
}
