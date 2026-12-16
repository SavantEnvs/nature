import allocator as ac

// &ac.heap becomes an allocatable inside the helpers. the vec and the string keep it, so push and
// deinit call through its vtable after the helpers return
fn make_list():vec<int> {
    return vec<int>.alloc(&ac.heap, 0, 2)
}

fn make_name():string {
    return string.alloc(&ac.heap, 'nax'.ref(), 3)
}

fn main() {
    var list = make_list()
    defer list.deinit()
    list.push(7)

    var name = make_name()
    defer name.deinit()

    println(list.len(), list[2], name, name.len())
}

