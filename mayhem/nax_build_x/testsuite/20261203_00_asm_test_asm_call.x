fn twice(i64 v): i64 {
    return v * 2
}

asm add3(i64 a, i64 b, i64 c): i64 {
    s = ADD a, b
    s = ADD s, c
    RET s
}

// ten arguments, the last ones are passed on the stack on every target
asm sum10(i64 a0, i64 a1, i64 a2, i64 a3, i64 a4, i64 a5, i64 a6, i64 a7, i64 a8, i64 a9): i64 {
    s = ADD a0, a1
    s = ADD s, a2
    s = ADD s, a3
    s = ADD s, a4
    s = ADD s, a5
    s = ADD s, a6
    s = ADD s, a7
    s = ADD s, a8
    s = ADD s, a9
    RET s
}

asm bump(anyptr p) {
    i64 v = LD [p]
    v = ADD v, 1
    [p] = ST v
    RET
}

asm calls(i64 x): i64 {
    i64 t = twice(x)
    i64 u = add3(t, x, 1)
    i64 w = sum10(1, 2, 3, 4, 5, 6, 7, 8, 9, u)
    stack [i64;1] cell
    anyptr p = LEA cell
    [p] = ST w
    bump(p)
    i64 r = LD [p]
    RET r
}

asm fib(i64 n): i64 {
    BLT n, 2, small
    i64 n1 = SUB n, 1
    i64 f1 = fib(n1)
    i64 n2 = SUB n, 2
    i64 f2 = fib(n2)
    r = ADD f1, f2
    RET r

small:
    RET n
}

fn main() {
    println(calls(5), fib(15))
}
