import allocator as ac

type foo_t = struct{
    string a
    float c
}

fn main() {
    ptr<foo_t> f = ac.new(foo_t{a: 'hello', c: 1.1})
    println(f.a, f.c)

    ptr<bool> b = ac.new(true)
    println(*b)
    ac.free(b)
}

