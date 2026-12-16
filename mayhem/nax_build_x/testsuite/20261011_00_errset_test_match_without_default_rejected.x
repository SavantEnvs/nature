errdef TIMEOUT
errdef CLOSED

fn fail():int! {
    throw TIMEOUT
}

fn main() {
    var r = fail() catch e {
        match e {
            TIMEOUT -> -1
            CLOSED -> -2
        }
    }
}
