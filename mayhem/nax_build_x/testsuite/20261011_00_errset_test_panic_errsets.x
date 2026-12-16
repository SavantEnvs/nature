type reader_t = interface{
    fn read():int
}

type file_t:reader_t = struct{
    int fd
}

fn file_t.read(self):int {
    return self.fd
}

type sock_t:reader_t = struct{
    int port
}

fn sock_t.read(self):int {
    return self.port
}

fn main() {
    [int;3] list = [1, 2, 3]
    int i = 5
    var a = list[i] catch e {
        println('index', e == INDEX_OUT_OF_RANGE)
        -1
    }
    println(a)

    file_t f = file_t{fd: 3}
    reader_t r = &f
    var s = r as sock_t catch e {
        println('as', e == TYPE_ASSERT_FAILED)
        sock_t{port: 0}
    }
    println(s.port)

    var b = list[list[i]] catch e {
        0
    }
    println(b)
}
