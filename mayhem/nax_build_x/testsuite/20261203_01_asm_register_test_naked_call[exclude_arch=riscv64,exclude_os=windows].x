import arch.amd64
import arch.arm64

// stp a, b, [sp, #-16]! and ldp a, b, [sp], #16
#target arm64
inst PUSH2(reg64 a, reg64 b) -> {
    return 0xa9bf03e0 | (b.id << 10) | a.id
}

#target arm64
inst POP2(reg64 a, reg64 b) -> {
    return 0xa8c103e0 | (b.id << 10) | a.id
}

// a recursive #naked fn passes arch registers to a call, nothing it adds may live in a frame it does not have
#target arm64
#naked
asm fib(i64 n): i64 {
    BLE arm64.X0, 1, leaf
    PUSH2 arm64.LR, arm64.X19
    arm64.X19 = SUB arm64.X0, 2
    arm64.X0 = SUB arm64.X0, 1
    arm64.X0 = fib(arm64.X0)
    arm64.X1 = arm64.X19
    arm64.X19 = arm64.X0
    arm64.X0 = fib(arm64.X1)
    arm64.X0 = ADD arm64.X0, arm64.X19
    POP2 arm64.LR, arm64.X19
leaf:
    RET
}

// push r and pop r
#target linux_amd64, darwin_amd64
inst PUSH(reg64 r) -> {
    @assert(r.id < 8, 'only rax..rdi')
    return (0x50 + r.id) as u8
}

#target linux_amd64, darwin_amd64
inst POP(reg64 r) -> {
    @assert(r.id < 8, 'only rax..rdi')
    return (0x58 + r.id) as u8
}

#target linux_amd64, darwin_amd64
#naked
asm fib(i64 n): i64 {
    BLE amd64.RDI, 1, leaf
    PUSH amd64.RBX
    amd64.RBX = SUB amd64.RDI, 2
    amd64.RDI = SUB amd64.RDI, 1
    amd64.RAX = fib(amd64.RDI)
    amd64.RDI = amd64.RBX
    amd64.RBX = amd64.RAX
    amd64.RAX = fib(amd64.RDI)
    amd64.RAX = ADD amd64.RAX, amd64.RBX
    POP amd64.RBX
    RET
leaf:
    amd64.RAX = amd64.RDI
    RET
}

fn double(i64 v): i64 {
    return v * 2
}

// a parameter goes to a call and takes its result
#target arm64
#naked
asm double_next(i64 n): i64 {
    PUSH2 arm64.LR, arm64.XZR
    n = ADD n, 1
    n = double(n)
    POP2 arm64.LR, arm64.XZR
    RET n
}

// rsp is 8 off a 16 byte boundary on entry
#target linux_amd64, darwin_amd64
#naked
asm double_next(i64 n): i64 {
    SP = SUB SP, 8
    n = ADD n, 1
    n = double(n)
    SP = ADD SP, 8
    RET n
}

// the values this frame keeps across the call must come back as they were
asm around(i64 n): i64 {
    i64 a = ADD n, 100
    i64 b = ADD n, 1000
    i64 f = fib(n)
    r = ADD a, b
    r = ADD r, f
    RET r
}

fn main() {
    println(fib(20), around(20), double_next(20))
}
