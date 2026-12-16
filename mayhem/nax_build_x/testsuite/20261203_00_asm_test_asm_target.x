import arch.amd64
import arch.arm64
import arch.riscv64

// every group keeps exactly one declaration on any target, a miss or a double does not compile
#target arm64
asm word_size(): i64 {
    arm64.X9 = 8
    i64 r = arm64.X9
    RET r
}

#target amd64
asm word_size(): i64 {
    amd64.R10 = 8
    i64 r = amd64.R10
    RET r
}

#target riscv64
asm word_size(): i64 {
    riscv64.T0 = 8
    i64 r = riscv64.T0
    RET r
}

#target linux
fn os_part(): i64 {
    return 1
}

#target darwin
fn os_part(): i64 {
    return 1
}

#target windows
fn os_part(): i64 {
    return 1
}

#target linux_amd64, darwin_amd64, windows_amd64
const PLATFORM_PART = 1

#target linux_arm64, darwin_arm64
const PLATFORM_PART = 1

#target linux_riscv64
const PLATFORM_PART = 1

#target !windows
type part_t = i64

#target windows
type part_t = i64

#target linux
#target amd64
macro part() -> quote {
    1
}

#target linux
#target !amd64
macro part() -> quote {
    1
}

#target !linux
macro part() -> quote {
    1
}

fn main() {
    part_t one = 1
    println(word_size(), os_part() + PLATFORM_PART + @part(), one)
}
