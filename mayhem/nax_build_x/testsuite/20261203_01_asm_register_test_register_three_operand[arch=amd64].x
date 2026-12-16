import arch.amd64

// a three operand line whose output is a register it names, which in the second line is also the second operand,
// and a compare of a named register
#target amd64
asm mix(i64 a, i64 b): i64 {
    amd64.R8 = a
    amd64.R9 = b
    amd64.R10 = SUB amd64.R8, amd64.R9
    amd64.R9 = SUB amd64.R10, amd64.R9
    amd64.R8 = ADD amd64.R9, 100
    BLE amd64.R8, 150, small
    amd64.R8 = SUB amd64.R8, 50
small:
    RET amd64.R8
}

fn main() {
    println(mix(60, 10), mix(100, 10))
}
