import allocator.arena

type foo_t = struct{
    string a // 48
    float c // 8
}

fn main() {
    var ar = arena.init(4096)
    println(ar.current.used)

    ptr<foo_t> f = ar.new(foo_t{a: 'hello', c: 1.1})
    println(f.a, f.c)

    ptr<bool> b = ar.new(true)
    println(*b)

    println(ar.current.used)
    ar.deinit()
}

