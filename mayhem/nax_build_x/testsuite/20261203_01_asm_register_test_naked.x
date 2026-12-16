import arch.amd64
import arch.arm64
import arch.riscv64

// no prologue and no epilogue, the arguments are still in the abi registers and FP can be written
#target arm64
#naked
asm add2(i64 a, i64 b): i64 {
    arm64.X9 = FP
    FP = arm64.X9
    arm64.X0 = ADD arm64.X0, arm64.X1
    RET
}

#target linux_amd64, darwin_amd64
#naked
asm add2(i64 a, i64 b): i64 {
    amd64.R11 = FP
    FP = amd64.R11
    amd64.RAX = ADD amd64.RDI, amd64.RSI
    RET
}

#target windows_amd64
#naked
asm add2(i64 a, i64 b): i64 {
    amd64.R11 = FP
    FP = amd64.R11
    amd64.RAX = ADD amd64.RCX, amd64.RDX
    RET
}

#target riscv64
#naked
asm add2(i64 a, i64 b): i64 {
    riscv64.T0 = FP
    FP = riscv64.T0
    riscv64.A0 = ADD riscv64.A0, riscv64.A1
    RET
}

fn main() {
    println(add2(40, 2))
}
