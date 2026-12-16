import arch.arm64

asm calc(i64 a, i64 b): i64 {
    i64 c = arm64.ADDX a, b
    i64 d = arm64.ADDX c, 100
    i64 e = arm64.ANDI d, 0xf0
    RET e
}

asm fused(f64 x, f64 y, f64 z): f64 {
    f64 r = arm64.FMADD x, y, z
    RET r
}

asm rotate(ptr<[u32;4]> v) {
    u32x4 x = VLD [v]
    u32x4 r = arm64.VROTL32 x, 8
    [v] = VST r
    RET
}

fn main() {
    [u32;4] v = [1, 0x80000000, 0x12345678, 0xffffffff]
    rotate(&v)
    println(calc(20, 22), fused(1.5, 2.0, 0.25), v[0], v[1], v[2], v[3])
}
