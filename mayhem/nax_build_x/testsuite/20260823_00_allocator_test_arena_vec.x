import allocator.arena

fn main() {
    var ar = arena.init(4096)
    defer ar.deinit()

    var list = vec<int>.alloc(ar, 0, 3)
    // the allocator box (16) and the elements (24) both come from the arena
    println(ar.current.used)
    for int i = 0; i < 3; i += 1 {
        list[i] = i * 10
    }
    list.push(99)
    println(list.len(), list[0], list[2], list[3])
}

