fn make_adder(int base):fn(int):int {
    return fn(int value):int {
        return base + value
    }
}

fn apply(fn(int):int callback, int value):int {
    return callback(value)
}

fn main() {
    var add = make_adder(10)
    println(add(2), apply(add, 3))
    add.deinit()
}
