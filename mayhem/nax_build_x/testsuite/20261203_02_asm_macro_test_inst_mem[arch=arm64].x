// ldr rd, [base, #disp] or ldr rd, [base, index, lsl #3]
#target arm64
inst LDX(mem m):(reg64 rd) -> {
    if m.has_index {
        @assert(m.scale == 8, 'scale must be 8')
        return 0xf8607800 | (m.index.id << 16) | (m.base.id << 5) | rd.id
    }
    @assert(m.disp >= 0 && (m.disp & 7) == 0, 'disp must be a multiple of 8')
    return 0xf9400000 | (((m.disp / 8) as u32) << 10) | (m.base.id << 5) | rd.id
}

asm load(ptr<[u64;4]> a, u64 i): u64 {
    u64 x = LDX [a + 16]
    u64 y = LDX [a + i * 8]
    r = ADD x, y
    RET r
}

fn main() {
    [u64;4] a = [10, 20, 30, 40]
    println(load(&a, 1), load(&a, 3))
}
