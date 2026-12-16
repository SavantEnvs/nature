type shape = interface{
    fn area():int
}

type square:shape = struct{
    int side
}

fn square.area(*self):int {
    return self.side * self.side
}

// an as without a catch checks for a panic right after it, which x mode keeps without a coroutine
fn main() {
    square sq = square{side: 3}
    shape s = &sq
    var back = s as ptr<square>
    println(back.side)

    any a = 42
    var i = a as int
    println(i)

    var f = a as f64
    println(f)
}

