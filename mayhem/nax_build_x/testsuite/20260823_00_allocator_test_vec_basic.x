import allocator as ac

fn main() {
    var list = vec<u8>.alloc(&ac.heap, 200 as u8, 10)
    defer list.deinit()

    println(list[0], list[9])
    list[0] = 12
    list[9] = 15
    println(list[0], list[9])
    list.push(100)
    println(list[10])
}

