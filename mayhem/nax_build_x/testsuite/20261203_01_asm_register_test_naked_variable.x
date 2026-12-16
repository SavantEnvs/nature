// a variable of #naked asm lives in a register its caller does not keep, nothing is saved
#naked
asm weigh(i64 a, i64 b, i64 c): i64 {
    i64 t = ADD a, b
    i64 u = MUL t, c
    i64 v = SUB u, a
    RET v
}

fn main() {
    println(weigh(2, 3, 4))
}
