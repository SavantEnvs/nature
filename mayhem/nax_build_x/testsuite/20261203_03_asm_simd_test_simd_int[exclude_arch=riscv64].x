asm vec_i32(ptr<[i32;4]> a, ptr<[i32;4]> b, ptr<[i32;12]> out) {
    i32x4 x = VLD [a]
    i32x4 y = VLD [b]
    i32x4 s = VADD x, y
    [out] = VST s
    s = VSUB x, y
    [out + 16] = VST s
    s = VMUL x, y
    [out + 32] = VST s
    RET
}

// the u8 lanes wrap around
asm vec_u8(ptr<[u8;16]> a, ptr<[u8;16]> b) {
    u8x16 x = VLD [a]
    u8x16 y = VLD [b]
    x = VADD x, y
    [a] = VST x
    RET
}

asm vec_bits(ptr<[u64;2]> a, ptr<[u64;2]> b, ptr<[u64;6]> out) {
    v128 x = VLD [a]
    v128 y = VLD [b]
    v128 r = VAND x, y
    [out] = VST r
    r = VOR x, y
    [out + 16] = VST r
    r = VXOR x, y
    [out + 32] = VST r
    RET
}

fn main() {
    [i32;4] a = [1, -2, 3, 100000]
    [i32;4] b = [10, 20, -30, 3]
    [i32;12] out = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    vec_i32(&a, &b, &out)
    println(out[0], out[1], out[2], out[3])
    println(out[4], out[5], out[6], out[7])
    println(out[8], out[9], out[10], out[11])

    [u8;16] bytes = [255, 254, 253, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
    [u8;16] twos = [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2]
    vec_u8(&bytes, &twos)
    println(bytes[0], bytes[1], bytes[2], bytes[3], bytes[15])

    [u64;2] m = [0xff00, 12]
    [u64;2] n = [0x0ff0, 10]
    [u64;6] bits = [0, 0, 0, 0, 0, 0]
    vec_bits(&m, &n, &bits)
    println(bits[0], bits[1], bits[2], bits[3], bits[4], bits[5])
}
