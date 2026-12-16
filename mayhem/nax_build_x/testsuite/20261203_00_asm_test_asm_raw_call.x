// CALL is the call instruction alone: step takes its argument and leaves its result in R1, nothing moves
// them and nothing is saved around the call
#naked
asm step() {
    R1 = ADD R1, R1
    R1 = ADD R1, 1
    RET
}

asm run(i64 n): i64 {
    i64 keep = ADD n, 1000
    i64 i = 0
    i64 R1 = n
again:
    CALL step
    i = ADD i, 1
    BLT i, 3, again
    i64 out = ADD R1, keep
    RET out
}

fn main() {
    println(run(1))
}
