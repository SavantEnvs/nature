fn double(int value):int {
    return value * 2
}

fn main() {
    var callback = double
    println(callback(4))
    callback.deinit()
}
