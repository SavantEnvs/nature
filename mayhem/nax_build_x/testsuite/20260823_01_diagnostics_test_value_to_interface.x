type shape = interface{
    fn area():int
}

type square:shape = struct{
    int side
}

fn square.area(*self):int {
    return self.side * self.side
}

// the interface would keep the address of sq, which is gone once make returns
fn make(int side):shape {
    square sq = square{side: side}
    return sq
}

fn main() {
    var s = make(3)
    println(s.area())
}

