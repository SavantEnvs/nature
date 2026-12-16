errdef TIMEOUT 'read timed out'
errdef CLOSED
errdef LATE

fn read(int mode):int! {
    if mode == 1 {
        throw TIMEOUT
    }
    if mode == 2 {
        throw CLOSED
    }
    return 42
}

fn relay(int mode):int! {
    return read(mode)
}

fn rethrow(int mode):int! {
    var v = read(mode) catch e {
        throw e
    }
    return v
}

fn add(int a, int b):int! {
    return a + b
}

fn sum(int mode):int! {
    var total = add(read(mode), 1) catch e {
        -100
    }
    return total
}

fn is_timeout(errset_t e):bool {
    return e == TIMEOUT
}

fn nothing(bool fail)! {
    if fail {
        throw CLOSED
    }
}

fn pass<T>(T value, bool fail):T! {
    if fail {
        throw TIMEOUT
    }
    return value
}

type reader_t = interface{
    fn get(int mode):int!
}

type source_t:reader_t = int

fn source_t.get(self, int mode):int! {
    return read(mode)
}

fn fail_late()! {
    throw LATE
}

fn cleanup(bool failure):int! {
    defer {
        fail_late()
    }
    if failure {
        throw TIMEOUT
    }
    return 1
}

type shape = union{
    int circle
    (int, int) rectangle
}

fn make(bool fail):shape! {
    if fail {
        throw CLOSED
    }
    return shape.rectangle(1, 2)
}

fn main() {
    var a = read(0) catch e {
        -1
    }
    println(a)

    var b = read(1) catch e {
        println(e == TIMEOUT, e != CLOSED, is_timeout(e))
        -2
    }
    println(b)

    var saved = CLOSED
    var c = relay(1) catch e {
        saved = e
        -3
    }
    println(c, saved == TIMEOUT)

    var d = rethrow(2) catch e {
        println('rethrow', e == CLOSED)
        -4
    }
    println(d)

    var f = sum(2) catch e {
        println('argument', e == CLOSED)
        -5
    }
    println(f)

    var g = read(1) catch first {
        var inner = read(2) catch second {
            println('nested', first == TIMEOUT, second == CLOSED)
            -6
        }
        inner
    }
    println(g)

    var h = read(2) catch e {
        match e {
            TIMEOUT -> -7
            CLOSED -> -8
            _ -> -9
        }
    }
    println(h)

    nothing(true) catch e {
        println('void!', e == CLOSED)
    }

    var i = pass<int>(9, false) catch e {
        -1
    }
    var j = pass<string>('s', true) catch e {
        'generic'
    }
    println(i, j)

    source_t source = 0
    reader_t reader = &source
    var k = reader.get(1) catch e {
        println('interface', e == TIMEOUT)
        -10
    }
    println(k)

    var l = cleanup(true) catch e {
        println('defer', e == TIMEOUT, e == LATE)
        -11
    }
    println(l)

    var m = cleanup(false) catch e {
        println('defer only', e == LATE)
        -12
    }
    println(m)

    var n = make(true) catch e {
        shape.circle(-1)
    }
    if n is shape.circle v {
        println('circle', v)
    }

    println(TIMEOUT.msg(), CLOSED.msg())
}
