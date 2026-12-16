import arch.ra

// the sum stays in R0 and the counter goes in R1, a call overwrites R1 so it is kept on the stack
#naked
asm triangle_rec() {
    BLE R1, 0, done
    ra.PUSH_RA
    SP = SUB SP, 16
    [SP] = ST R1
    R1 = SUB R1, 1
    CALL triangle_rec
    R1 = LD [SP]
    SP = ADD SP, 16
    ra.POP_RA
    R0 = ADD R0, R1
done:
    RET
}

asm triangle(i64 n): i64 {
    i64 R1 = n
    i64 R0 = 0
    CALL triangle_rec
    RET R0
}

fn main() {
    println(triangle(0), triangle(10), triangle(1000))
}
