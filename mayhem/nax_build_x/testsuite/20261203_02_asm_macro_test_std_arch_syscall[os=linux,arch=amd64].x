import arch.amd64

asm write(anyptr buf, u64 len): i64 {
    i64 n = amd64.SYSCALL 1, 1, buf, len
    RET n
}

fn main() {
    var msg = 'hello from std syscall\n'
    println(write(msg.ref(), msg.len() as u64))
}
