macro mix() -> {
    u32 a = 1
    u8 b = a
    return quote {
        $b
    }
}

fn main() {
    println(@mix())
}
