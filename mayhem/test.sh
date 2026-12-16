#!/usr/bin/env bash
#
# mayhem/test.sh — RUN this repo's OWN functional test suite (already built by mayhem/build.sh).
# exit 0 = pass. EDIT per repo. PATCH-grade oracle: after an agent patches the source, the grader
# rebuilds (build.sh) then runs this. DELETE this file if the repo has no meaningful tests.
#
# IMPORTANT:
#  * Must assert BEHAVIOR/OUTPUT, not just exit status. The oracle has to check asserted values /
#    golden-output diffs / known-answer results — so a PATCH that "fixes" a bug by making the program
#    exit(0) (or any no-op) FAILS here. Running inputs and checking only "exit 0 / didn't crash" is
#    NOT a functional test (it's trivially reward-hackable) — use the project's real assertion suite.
#  * Do NOT build here — mayhem/build.sh already compiled the test suite (with the project's normal
#    flags). This script only RUNS the pre-built tests and reports counts. If the test runner is
#    missing, that's a build.sh bug — fail loudly rather than silently rebuilding.
#  * REQUIRED OUTPUT — a CTRF (https://ctrf.io) summary so Mayhem/the PATCH grader reads the counts:
#      - writes a CTRF JSON report to ${CTRF_REPORT:-$SRC/ctrf-report.json}, and
#      - prints a one-line `CTRF {...}` marker to stdout (same JSON, compact).
#    Only `results.summary` (with tests/passed/failed/pending/skipped/other) is required.
#    Use the emit_ctrf helper below; it computes tests = passed+failed+skipped and sets the exit
#    code (0 iff failed==0). Map your framework's output to passed/failed/skipped.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${MAYHEM_JOBS:=$(nproc)}"   # build parallelism; env-overridable, falls back to nproc (use -j"$MAYHEM_JOBS")
cd "$SRC"

# emit_ctrf <tool> <passed> <failed> [skipped] [pending] [other]
# Writes a CTRF report (file + stdout `CTRF {...}` marker) and returns non-zero iff failed>0.
emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

BT="$SRC/build-tests"
NAX="$BT/nax"
[ -x "$NAX" ] || { echo "missing $NAX — mayhem/build.sh must build the oracle" >&2; emit_ctrf nax-oracle 0 1; exit 1; }
passed=0; failed=0
ok()   { echo "PASS: $1"; passed=$((passed + 1)); }
bad()  { echo "FAIL: $1"; failed=$((failed + 1)); }

# 1) Upstream's C unit tests (encoders, linker, object writers, archive writer, ...), via ctest.
#    Count from ctest's own per-test "Passed" lines, not its exit code.
regex="^($(paste -sd'|' "$SRC/mayhem/unit-tests.txt"))\$"
want=$(grep -c . "$SRC/mayhem/unit-tests.txt")
log=$(cd "$BT" && ctest -R "$regex" --timeout 120 2>&1); echo "$log" | tail -n 5
while read -r t; do
  if echo "$log" | grep -Eq "Test +#[0-9]+: $t \.+ +Passed"; then ok "ctest $t"; else bad "ctest $t"; fi
done < "$SRC/mayhem/unit-tests.txt"

# 2) Known-answer compiles: the compiler must emit the expected symbols for a fixed program, per
#    backend, and the expected diagnostic for a fixed type error.
work=$(mktemp -d "${TMPDIR:-/tmp}/nax-kat.XXXXXX")
trap 'rm -rf "$work"' EXIT
export NAX_ROOT="$SRC"
# obj_has <dir> <symbol-regex>: the archive the compiler wrote holds the module's object
# (main.n.o, or main.n.o.obj for COFF) and that object names the symbol.
obj_has() {
  local a m
  a=$(ls "$1"/lib*.a 2>/dev/null | head -n 1); [ -n "$a" ] || return 1
  m=$(ar t "$a" | grep -E '^main\.n\.o(\.obj)?$' | head -n 1); [ -n "$m" ] || return 1
  ar p "$a" "$m" | grep -aEq "$2"
}
cat > "$work/kat.n" <<'NAX'
fn add_three(int a, int b, int c):int {
    return a + b + c
}
fn main() {
    println(add_three(1, 2, 3))
}
NAX
for tgt in linux_amd64 linux_arm64 linux_riscv64 windows_amd64 darwin_arm64; do
  d="$work/$tgt"; mkdir -p "$d"; cp "$work/kat.n" "$d/"
  if (cd "$d" && "$NAX" build --archive --target "$tgt" kat.n >out.txt 2>&1) \
     && obj_has "$d" 'main\.add_three'; then
    ok "kat compile $tgt"
  else
    bad "kat compile $tgt"; cat "$d/out.txt" 2>/dev/null | tail -n 3
  fi
done
mkdir -p "$work/x"
cat > "$work/x/main.x" <<'NAX'
fn sq(i64 v):i64 {
    return v * v
}
fn main() {
    println(sq(7))
}
NAX
if (cd "$work/x" && "$NAX" build --archive main.x >out.txt 2>&1) \
   && obj_has "$work/x" 'main\.sq'; then
  ok "kat compile x-mode"
else
  bad "kat compile x-mode"; tail -n 3 "$work/x/out.txt" 2>/dev/null
fi
mkdir -p "$work/err"
printf 'fn main() {\n    int a = "str"\n}\n' > "$work/err/err.n"
(cd "$work/err" && "$NAX" build --archive err.n >out.txt 2>&1); rc=$?
if [ "$rc" -eq 1 ] && grep -q 'err.n:2:' "$work/err/out.txt"; then
  ok "kat type-error diagnostic"
else
  bad "kat type-error diagnostic (rc=$rc)"; cat "$work/err/out.txt"
fi

[ "$passed" -ge "$want" ] || failed=$((failed + 1))
emit_ctrf nax-oracle "$passed" "$failed" 0
