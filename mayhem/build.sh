#!/usr/bin/env bash
#
# mayhem/build.sh — build this repo's fuzz harness(es). EDIT per repo.
#
# Runs inside the commit image (mayhem/Dockerfile) as `mayhem` in /mayhem. The base image
# (ghcr.io/savantenvs/base) already exports the build contract — use these, don't redefine:
#   CC, CXX             stock clang / clang++
#   LIB_FUZZING_ENGINE  -fsanitize=fuzzer   (link into each harness that has a LLVMFuzzer entry)
#   SANITIZER_FLAGS     -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer
#                       (ASan + UBSan, both set to HALT — so Mayhem catches memory AND UB defects)
#   DEBUG_FLAGS         -g -gdwarf-3   (DWARF debug info — always on for fuzz/standalone builds,
#                       independent of the sanitizer off-switch; DWARF version must be < 4)
#   RUST_DEBUG_FLAGS    -C debuginfo=2 -C force-frame-pointers=yes -C llvm-args=-gdwarf-3
#                       (thread through RUSTFLAGS on every cargo-fuzz build)
#   GO_DEBUG_FLAGS      -gcflags=all=-N -l
#                       (thread through go build / go-fuzz-build so the linked ELF keeps symbols)
#   SRC                 /mayhem (the repo source)
#
# Contract: build EVERYTHING here — one runnable binary per fuzz harness, AND the project's test
# suite (so mayhem/test.sh only has to RUN it, never compile). Keep it ADDITIVE (build upstream as
# upstream documents; don't edit upstream files). IMPORTANT: build the PROJECT ITSELF with
# $SANITIZER_FLAGS and $DEBUG_FLAGS (not just the harness) so the fuzzed code is instrumented
# AND carries DWARF < 4 symbols — otherwise ASan/UBSan only see the harness, not the library
# you're trying to find bugs in, and backtraces won't resolve project source lines. Build the TEST
# suite with the project's NORMAL flags (a clean, independent build) so test.sh stays an honest
# functional oracle and won't false-fail on benign UB. Leave the test binary/runner where test.sh
# expects it.
set -euo pipefail

# clang rejects SOURCE_DATE_EPOCH='' (empty) — it must be unset or a valid integer.
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

# Build knobs come from the ENVIRONMENT (overridable), with sane defaults — no if-statements,
# just parameter-expansion fallbacks. Default sanitizers are the base's ASan+UBSan (halting); override
# per build via the Dockerfile's `--build-arg SANITIZER_FLAGS="..."`.
# NB: SANITIZER_FLAGS uses `=` (no colon) on purpose — `=` only fills when the var is UNSET, so an
# explicit EMPTY value (`--build-arg SANITIZER_FLAGS=`) is honored and builds with NO sanitizers
# (useful when you want the program's natural crash / full backtrace, not an ASan report). The other
# knobs use `:=` (default on empty too). MAYHEM_JOBS sets build parallelism (falls back to nproc).
: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
# DEBUG_FLAGS carries DWARF debug info INDEPENDENTLY of the sanitizer off-switch (so an empty
# SANITIZER_FLAGS still yields DWARF symbols). DWARF MUST be < 4 (Mayhem triage can't read >=4); clang-19's
# plain `-g` emits DWARF-5, so `-gdwarf-3` is explicit. Apply $DEBUG_FLAGS to the fuzz/harness/standalone
# builds (NOT the test/oracle build). Rust/Go carry the same intent via their language flags below.
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${RUST_DEBUG_FLAGS:=-C debuginfo=2 -C force-frame-pointers=yes -C llvm-args=-gdwarf-3}"
: "${GO_DEBUG_FLAGS:=-gcflags=all=-N -l}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
# COVERAGE_FLAGS: empty by default → no effect on the normal oracle build. Set it via the Dockerfile's
# `--build-arg COVERAGE_FLAGS="-fprofile-instr-generate -fcoverage-mapping"` to instrument the TEST
# build for source-coverage measurement (how much of the project the test suite actually exercises —
# a quality signal for the oracle; complements the anti-reward-hack sabotage check). APPEND it to the
# test build's compile+link flags in step 3 (NOT the fuzz build); after `test.sh` runs, merge with
# `llvm-profdata` and report with `llvm-cov`. Empty value is honored (`=`, not `:=`).
: "${COVERAGE_FLAGS=}"
export SANITIZER_FLAGS DEBUG_FLAGS RUST_DEBUG_FLAGS GO_DEBUG_FLAGS CC CXX LIB_FUZZING_ENGINE MAYHEM_JOBS COVERAGE_FLAGS

cd "$SRC"

COMMON_CMAKE=(-DNAX_BUILD_NPKG=OFF -DNAX_BUILD_NLS=OFF)
FUZZ_CFLAGS="$SANITIZER_FLAGS $DEBUG_FLAGS"

# lsan_off: link into every sanitized binary (SPEC §6.2 item 15).
mkdir -p build-mayhem
"$CC" $SANITIZER_FLAGS $DEBUG_FLAGS -c mayhem/lsan_off.c -o build-mayhem/lsan_off.o

# 1) The compiler itself (`nax`), AFL-instrumented + ASan/UBSan, for the file-input CLI targets
#    (`nax build --archive <file>.n|.x`): the compiler is all global state and exit()s on user errors,
#    so it is fuzzed as a whole process with AFL (Mayhemfile `afl: true`), not an in-process loop.
#    CMake takes the compiler from $CC at first configure (no -DCMAKE_C_COMPILER, docs/rules/c.md).
#    Three UBSan checks are relaxed for this binary only (ASan + the rest of UBSan stay halting): each
#    fires on EVERY valid program, so no input could get past it --
#      pointer-overflow, nonnull-attribute: src/binary/elf/linker.c elf_put_data_aligned does
#        `s->data + 0` / memmove(NULL, ..., 0) on an empty section;
#      shift-base: src/binary/encoding/riscv64/opcode.c shifts a signed int (127 << 25) on every
#        riscv64 encode.
#    AFL_LLVM_INSTRUMENT=CLASSIC: nax has ~106k basic-block edges, and AFL++'s default PCGUARD mode then
#    needs a coverage map larger than AFL's 64 KiB default, so the forkserver aborts (FS_ERROR_MAP_SIZE)
#    unless the fuzzer is told AFL_MAP_SIZE -- in Mayhem that showed as 0 edges on every nax target.
#    CLASSIC mode hashes edge IDs into the default 64 KiB map, which any afl-fuzz accepts.
export AFL_LLVM_INSTRUMENT=CLASSIC
NAX_CFLAGS="$FUZZ_CFLAGS"
[ -z "$SANITIZER_FLAGS" ] || NAX_CFLAGS="$NAX_CFLAGS -fno-sanitize=pointer-overflow,nonnull-attribute,shift-base"
CC=afl-clang-fast cmake -S . -B build-fuzz -G Ninja -DCMAKE_BUILD_TYPE=None -DBUILD_TESTING=OFF \
    "${COMMON_CMAKE[@]}" -DCMAKE_C_FLAGS="$NAX_CFLAGS" \
    -DCMAKE_EXE_LINKER_FLAGS="$SANITIZER_FLAGS $DEBUG_FLAGS $SRC/build-mayhem/lsan_off.o"
cmake --build build-fuzz -j"$MAYHEM_JOBS" --target nax
# Relink nax with the input-delivery shim (mayhem/harnesses/nax_fuzz_main.c) as its main(): reuse
# CMake's own link line, with upstream's main.c.o renamed main -> nax_original_main (objcopy) so the
# upstream source stays untouched.
afl-clang-fast $NAX_CFLAGS -c mayhem/harnesses/nax_fuzz_main.c -o build-mayhem/nax_fuzz_main.o
objcopy --redefine-sym main=nax_original_main build-fuzz/CMakeFiles/nax.dir/main.c.o build-mayhem/nax_main_renamed.o
link_cmd=$(ninja -C build-fuzz -t commands nax | tail -n 1)
case "$link_cmd" in *" -o nax "*) ;; *) echo "unexpected nax link line: $link_cmd" >&2; exit 1;; esac
link_cmd=${link_cmd//CMakeFiles\/nax.dir\/main.c.o/$SRC/build-mayhem/nax_main_renamed.o $SRC/build-mayhem/nax_fuzz_main.o}
link_cmd=${link_cmd/ -o nax / -o \/mayhem\/nax-afl }
(cd build-fuzz && eval "$link_cmd")
unset AFL_LLVM_INSTRUMENT

# 2) libFuzzer harnesses on the linker library (src/ld/ld.h), one per object-format family.
#    The library (src/ld + the utils it uses) is compiled with the sanitizers AND SanCov
#    (-fsanitize=fuzzer-no-link) so the fuzzed code is instrumented, not just the harness.
LD_OBJ=build-mayhem/ld
mkdir -p "$LD_OBJ"
LD_DEFS=(-D_GNU_SOURCE -D__LINUX=1 -D__AMD64=1 -I"$SRC/build-fuzz" -I"$SRC/include" -I"$SRC")
ld_srcs=(src/ld/*.c utils/*.c utils/yaml/*.c)
printf '%s\n' "${ld_srcs[@]}" | xargs -P"$MAYHEM_JOBS" -I{} sh -c \
    'o="$0/$(echo "$1" | tr / _).o"; exec '"$CC"' $2 -fsanitize=fuzzer-no-link -std=gnu11 -w '"${LD_DEFS[*]}"' -c "$1" -o "$o"' \
    "$LD_OBJ" {} "$FUZZ_CFLAGS"
rm -f build-mayhem/libnaxld.a
ar rcs build-mayhem/libnaxld.a "$LD_OBJ"/*.o
"$CC" $SANITIZER_FLAGS $DEBUG_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o build-mayhem/standalone_main.o
for os in linux windows darwin; do
    OSDEF="LD_OS_$(echo "$os" | tr a-z A-Z)"
    "$CC" $FUZZ_CFLAGS -DLD_FUZZ_OS="$OSDEF" -I"$SRC" -c mayhem/harnesses/fuzz_ld.c -o "build-mayhem/fuzz_ld_$os.o"
    "$CC" $FUZZ_CFLAGS $LIB_FUZZING_ENGINE "build-mayhem/fuzz_ld_$os.o" build-mayhem/libnaxld.a \
        build-mayhem/lsan_off.o -lm -o "/mayhem/fuzz_ld_$os"
    "$CC" $FUZZ_CFLAGS build-mayhem/standalone_main.o "build-mayhem/fuzz_ld_$os.o" build-mayhem/libnaxld.a \
        build-mayhem/lsan_off.o -lm -o "/mayhem/fuzz_ld_$os-standalone"
done

# 3) Oracle build with the project's NORMAL flags: the plain compiler plus upstream's C unit tests
#    (encoders, linker, COFF/ELF/Mach-O writers, archive writer, module index, scanner). Tests that
#    need libruntime.a (not in the repo; built separately from runtime/ with libuv/mbedtls) and the
#    .n feature cases (full link) are not built.
env -u CFLAGS -u LDFLAGS cmake -S . -B build-tests -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON \
    "${COMMON_CMAKE[@]}" -DCMAKE_C_FLAGS="$COVERAGE_FLAGS" -DCMAKE_EXE_LINKER_FLAGS="$COVERAGE_FLAGS"
cmake --build build-tests -j"$MAYHEM_JOBS" --target nax $(cat mayhem/unit-tests.txt)
