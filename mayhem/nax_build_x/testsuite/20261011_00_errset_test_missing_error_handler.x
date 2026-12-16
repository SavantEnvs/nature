errdef TIMEOUT

fn fail():int! {
    throw TIMEOUT
}

fn main() {
    var value = fail()
}
