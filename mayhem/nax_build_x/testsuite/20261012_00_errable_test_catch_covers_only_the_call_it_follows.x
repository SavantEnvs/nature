errdef BAD

fn parse(int at):errable<int,string> {
    throw 'negative position'
}

fn check(int v):int! {
    throw BAD
}

fn main() {
    var a = check(parse(1)) catch e {
        0
    }
}
