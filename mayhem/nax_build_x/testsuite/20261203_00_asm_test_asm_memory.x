// every load uses another addressing form, the elements are powers of two so the sum names the loads
asm load_forms(ptr<[i64;8]> nums, i64 idx): i64 {
    i64 a = LD [nums]
    i64 b = LD [nums + 16]
    i64 off = 24
    i64 c = LD [nums + off]
    i64 d = LD [nums + idx * 8]
    i64 e = LD [nums + idx * 8 + 8]
    anyptr p = LEA [nums + idx * 8 + 24]
    i64 f = LD [p - 8]
    i64 g = LD [p]
    i64 h = MOV g
    i64 k = h
    sum = ADD a, b
    sum = ADD sum, c
    sum = ADD sum, d
    sum = ADD sum, e
    sum = ADD sum, f
    sum = ADD sum, k
    RET sum
}

// an index with a displacement far from the base, r13 (S1 on amd64) as the base of an indexed address, a negative
// immediate that an add cannot hold
asm far_forms(ptr<[i64;1024]> nums, i64 idx): i64 {
    anyptr S1 = ADD nums, 8000
    i64 a = LD [S1 + idx * 8 - 4800]
    i64 b = LD [S1 + idx * 8 + 16]
    i64 c = LD [S1 - 5000]
    i64 d = LD [nums + idx * 8 + 5000]
    sum = ADD a, b
    sum = ADD sum, c
    sum = ADD sum, d
    sum = ADD sum, -5000
    sum = SUB sum, -75776
    RET sum
}

// a load takes its width from the left side, a store from the right side
asm widths(ptr<[u8;8]> bytes, ptr<[i64;4]> out) {
    u8 b = LD [bytes]
    i8 sb = LD [bytes]
    u16 h = LD [bytes + 2]
    i32 w = LD [bytes + 4]
    [bytes + 1] = ST 7 as u8
    [bytes + 6] = ST h
    i64 x = UEXT b
    [out] = ST x
    x = SEXT sb
    [out + 8] = ST x
    x = UEXT h
    [out + 16] = ST x
    x = SEXT w
    [out + 24] = ST x
    RET
}

fn main() {
    [i64;8] nums = [1, 2, 4, 8, 16, 32, 64, 128]
    println(load_forms(&nums, 4))

    [i64;1024] far = [0; 1024]
    for int i = 0; i < 1024; i += 1 {
        far[i] = i as i64
    }
    println(far_forms(&far, 3))

    [u8;8] bytes = [0xff, 0, 0x34, 0x12, 0xfe, 0xff, 0xff, 0xff]
    [i64;4] out = [0, 0, 0, 0]
    widths(&bytes, &out)
    println(out[0], out[1], out[2], out[3])
    println(bytes[1], bytes[6], bytes[7])
}
