errdef BAD

type position_error_t = struct{
    int position
    string reason
}

fn parse(int at):errable<int,string> {
    if at < 0 {
        throw 'negative position'
    }
    return at * 2
}

fn relay(int at):errable<int,string> {
    return parse(at)
}

fn add(int a, int b):errable<int,string> {
    return a + b
}

fn sum(int at):errable<int,string> {
    var total = add(parse(at), 1) catch msg {
        -100
    }
    return total
}

fn locate(int at):errable<int,position_error_t> {
    if at > 9 {
        throw position_error_t{position: at, reason: 'too far'}
    }
    return at
}

fn convert(int at):int! {
    var v = relay(at) catch msg {
        throw BAD
    }
    return v
}

type reader_t = interface{
    fn read(int at):errable<int,string>
}

type source_t:reader_t = int

fn source_t.read(self, int at):errable<int,string> {
    return parse(at)
}

fn main() {
    var a = relay(2) catch msg {
        -1
    }
    println(a)

    var b = sum(-1) catch msg {
        println('string', msg)
        -2
    }
    println(b)

    var c = locate(12) catch e {
        println('struct', e.position, e.reason)
        -3
    }
    println(c)

    var d = convert(-1) catch e {
        println('converted', e == BAD)
        -4
    }
    println(d)

    source_t source = 0
    reader_t reader = &source
    var f = reader.read(-1) catch msg {
        println('interface', msg)
        -5
    }
    println(f)
}
