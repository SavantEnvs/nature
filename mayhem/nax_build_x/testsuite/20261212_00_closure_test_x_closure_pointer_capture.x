fn make_reader(ptr<int> target):fn():int {
    return fn():int {
        return *target
    }
}

fn main() {
    var value = 42
    var target = &value
    var reader = make_reader(target)
    *target = 43
    println(reader())
    reader.deinit()
}
