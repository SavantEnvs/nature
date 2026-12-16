import arch.amd64
import libc

// Keep every allocatable integer register live while an 8-bit multiply needs AL.
#target linux_amd64, darwin_amd64, windows_amd64
asm f(anyptr mem) {
    i64 amd64.RAX = LD [mem]
    i64 amd64.RCX = LD [mem + 8]
    i64 amd64.RDX = LD [mem + 16]
    i64 amd64.RSI = LD [mem + 24]
    i64 amd64.RDI = LD [mem + 32]
    i64 amd64.R8 = LD [mem + 40]
    i64 amd64.R9 = LD [mem + 48]
    i64 amd64.R10 = LD [mem + 56]
    i64 amd64.R11 = LD [mem + 64]
    i64 amd64.R12 = LD [mem + 72]
    i64 amd64.R13 = LD [mem + 80]
    i64 amd64.R15 = LD [mem + 88]
    i8 v = LD [mem + 96]
    v = MUL v, v
    RET
}

fn main() {
    anyptr p = libc.malloc(128)
    f(p)
}
