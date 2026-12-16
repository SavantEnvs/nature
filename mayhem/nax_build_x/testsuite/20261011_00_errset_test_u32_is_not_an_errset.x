errdef TIMEOUT

fn fail():int! {
    throw TIMEOUT
}

fn main() {
    u32 a = 12
    var b = fail() catch e {
        println(a == e)
        0
    }
}
