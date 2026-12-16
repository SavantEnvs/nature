// Input-delivery shim for the AFL `nax build` targets.
//
// nax only compiles an entry file whose name ends in ".n" or ".x" (it dispatches the language mode on
// the suffix), but afl-fuzz hands the target a suffix-less file (.cur_input). When NAX_FUZZ_EXT is set
// (Mayhemfile env: n or x) and the last argument lacks that suffix, its bytes are copied to
// ./fuzz_input.<ext> in the (writable) working directory, overwritten on every run, and that path is
// passed on instead. Everything else is upstream's main() (main.c), renamed to nax_original_main at
// link time by mayhem/build.sh (objcopy --redefine-sym), unchanged.
//
// NAX_FUZZ_EXT=toml (the package.toml target): the input becomes ./package.toml, which `nax build`
// reads from its working directory (src/build/build.c: path_join(WORKDIR, PACKAGE_TOML)), and the
// entry argument is replaced by a fixed ./fuzz_main.n, so each run builds one fixed program under
// the fuzzed package manifest.
//
// Mayhem runs the target with the image's WORKDIR (/mayhem) as cwd and the image mounted READ-ONLY,
// so nothing can be staged there (and nax writes its output, `-o out`, to the cwd too). When
// NAX_FUZZ_EXT is set the shim therefore first resolves the input path, then moves into a writable
// scratch directory $TMPDIR (default /tmp)/nax-fuzz-<uid>-<ppid> (one per fuzzer instance: under the
// AFL forkserver the parent pid is the forkserver's), reused across runs.
//
// Per-input state: every `nax build` makes a fresh $TMPDIR/nax-build.XXXXXX (src/build/config.h
// temp_dir()) that upstream removes only when the build succeeds. The shim points TMPDIR at the
// scratch dir and deletes any nax-build.* left there by an earlier (rejected/crashed) input before
// each run, so nothing one input leaves behind is seen by the next. The staged input files are
// rewritten every run, and an unreadable input aborts instead of reusing the previous one.
#define _XOPEN_SOURCE 700
#include <dirent.h>
#include <errno.h>
#include <ftw.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

int nax_original_main(int argc, char *argv[]);

static void copy_file(const char *from, const char *to) {
    FILE *in = fopen(from, "rb");
    if (in == NULL) abort();
    FILE *out = fopen(to, "wb");
    if (out == NULL) abort();
    char buf[65536];
    size_t n;
    while ((n = fread(buf, 1, sizeof(buf), in)) > 0) {
        if (fwrite(buf, 1, n, out) != n) abort();
    }
    fclose(in);
    if (fclose(out) != 0) abort();
}

static int has_suffix(const char *s, const char *ext) {
    size_t l = strlen(s), e = strlen(ext);
    return l > e + 1 && s[l - e - 1] == '.' && strcmp(s + l - e, ext) == 0;
}

static int remove_entry(const char *path, const struct stat *sb, int flag, struct FTW *ftw) {
    (void) sb;
    (void) flag;
    (void) ftw;
    return remove(path);
}

// Delete every nax-build.* directory an earlier run left in the (current) scratch directory.
static void remove_stale_build_dirs(void) {
    DIR *d = opendir(".");
    if (d == NULL) abort();
    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        if (strncmp(e->d_name, "nax-build.", 10) != 0) continue;
        if (nftw(e->d_name, remove_entry, 16, FTW_DEPTH | FTW_PHYS) != 0) abort();
    }
    closedir(d);
}

static void enter_scratch_dir(int argc, char *argv[]) {
    static char input[PATH_MAX];
    static char dir[PATH_MAX];
    if (argc > 1 && realpath(argv[argc - 1], input) != NULL) argv[argc - 1] = input;
    const char *tmp = getenv("TMPDIR");
    if (tmp == NULL || tmp[0] == '\0') tmp = "/tmp";
    snprintf(dir, sizeof(dir), "%s/nax-fuzz-%u-%d", tmp, (unsigned) getuid(), (int) getppid());
    if (mkdir(dir, 0700) != 0 && errno != EEXIST) abort();
    if (chdir(dir) != 0) abort();
    if (setenv("TMPDIR", dir, 1) != 0) abort();
    remove_stale_build_dirs();
}

int main(int argc, char *argv[]) {
    const char *ext = getenv("NAX_FUZZ_EXT");
    static char staged[64];
    if (ext != NULL) enter_scratch_dir(argc, argv);
    if (ext != NULL && strcmp(ext, "toml") == 0 && argc > 1) {
        copy_file(argv[argc - 1], "package.toml");
        FILE *m = fopen("fuzz_main.n", "wb");
        if (m == NULL) abort();
        fputs("fn main() {\n    println('hello', 1)\n}\n", m);
        if (fclose(m) != 0) abort();
        argv[argc - 1] = "fuzz_main.n";
    } else if (ext != NULL && (strcmp(ext, "n") == 0 || strcmp(ext, "x") == 0) && argc > 1 &&
               !has_suffix(argv[argc - 1], ext)) {
        snprintf(staged, sizeof(staged), "fuzz_input.%s", ext);
        copy_file(argv[argc - 1], staged);
        argv[argc - 1] = staged;
    }
    return nax_original_main(argc, argv);
}
