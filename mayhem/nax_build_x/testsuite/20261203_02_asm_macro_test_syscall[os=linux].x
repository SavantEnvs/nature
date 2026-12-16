import arch.amd64
import arch.arm64
import arch.riscv64

#target linux_amd64
inst SYSCALL3(
    amd64.RAX num, amd64.RDI a0, amd64.RSI a1, amd64.RDX a2
):(amd64.RAX ret, amd64.RCX _, amd64.R11 _) -> {
    // syscall
    return [0x0f, 0x05]
}

#target linux_arm64
inst SYSCALL3(arm64.X8 num, arm64.X0 a0, arm64.X1 a1, arm64.X2 a2):(arm64.X0 ret) -> {
    // svc #0
    return 0xd4000001 as u32
}

#target linux_riscv64
inst SYSCALL3(riscv64.A7 num, riscv64.A0 a0, riscv64.A1 a1, riscv64.A2 a2):(riscv64.A0 ret) -> {
    // ecall
    return 0x00000073 as u32
}

#target linux_amd64
const SYS_WRITE = 1

#target linux_arm64, linux_riscv64
const SYS_WRITE = 64

// R4 and R5 go to a0 and a1 crosswise: on amd64 they are rsi and rdi, on riscv64 R5 is a0
asm write(anyptr buf, u64 len): i64 {
    R4 = 1
    R5 = buf
    i64 n = SYSCALL3 SYS_WRITE, R4, R5, len
    RET n
}

fn main() {
    var msg = 'hello from syscall\n'
    var n = write(msg.ref(), msg.len() as u64)
    println(n)
}
