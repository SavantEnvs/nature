// the 32 bit lane rotation of chacha20, 16 is one rev32, the other counts a shl and a usra
#target arm64
inst VROTL32(vreg src, imm n):(vreg dst) -> {
    if n.val == 16 {
        // rev32 dst.8h, src.8h
        return 0x6e600800 | (src.id << 5) | dst.id
    }
    // shl dst.4s, src.4s, #n; usra dst.4s, src.4s, #(32 - n)
    u32 shl = 0x4f005400 | (((32 + n.val) as u32) << 16) | (src.id << 5) | dst.id
    u32 usra = 0x6f001400 | (((32 + n.val) as u32) << 16) | (src.id << 5) | dst.id
    return [shl, usra]
}

// 16 + 12 + 8 + 7 = 43, every lane ends up rotated left by 11
asm rotate(ptr<[u32;4]> v) {
    u32x4 x = VLD [v]
    u32x4 a = VROTL32 x, 16
    u32x4 b = VROTL32 a, 12
    u32x4 c = VROTL32 b, 8
    u32x4 d = VROTL32 c, 7
    [v] = VST d
    RET
}

fn main() {
    [u32;4] v = [1, 0x80000000, 0x12345678, 0xffffffff]
    rotate(&v)
    println(v[0], v[1], v[2], v[3])
}
