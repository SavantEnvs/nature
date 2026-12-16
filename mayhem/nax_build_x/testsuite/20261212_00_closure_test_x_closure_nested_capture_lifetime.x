fn make_nested(int start):fn():fn():int {
    return fn():fn():int {
        return fn():int {
            start += 1
            return start
        }
    }
}

fn main() {
    var nested = make_nested(200)
    var next = nested()
    println(next(), next())
    next.deinit()
    nested.deinit()
}
