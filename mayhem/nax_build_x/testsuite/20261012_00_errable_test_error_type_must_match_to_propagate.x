fn parse(int at):errable<int,string> {
    if at < 0 {
        throw 'negative position'
    }
    return at
}

fn load(int at):int! {
    return parse(at)
}

fn main() {}
