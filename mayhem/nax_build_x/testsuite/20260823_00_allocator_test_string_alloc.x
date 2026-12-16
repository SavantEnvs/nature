import allocator as ac
import allocator.arena
import libc

fn main() {
    string lit = 'hello'
    var s = string.alloc(&ac.heap, lit.ref(), lit.len())
    defer s.deinit()
    println(s, s.len(), s.char(), s == lit)

    // a literal owns no memory, deinit leaves it alone
    lit.deinit()
    println(lit)

    var ar = arena.init(4096)
    defer ar.deinit()

    // leave 'x' bytes in the arena: the vec data is the last alloc, so deinit hands it back
    var junk = vec<u8>.alloc(ar, 120 as u8, 64)
    junk.deinit()

    // the string lands on those bytes, strlen stops at the NUL string.alloc writes
    var w = string.alloc(ar, 'world'.ref(), 5)
    println(w, libc.strlen(w.to_cstr()))
}

