macro big() -> {
    u8 a = 200
    u8 b = a + 100
    return quote {
        $b
    }
}

fn main() {
    println(@big())
}
