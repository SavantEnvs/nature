fn make_counter(int start):fn():int {
    var value = start
    return fn():int {
        value += 1
        return value
    }
}

fn main() {
    var counter = make_counter(100)
    defer counter.deinit()
    println(counter(), counter())
}
