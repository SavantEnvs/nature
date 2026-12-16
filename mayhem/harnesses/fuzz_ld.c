// libFuzzer harness for nax's in-tree linker library (src/ld/ld.h), the public API the compiler
// driver (src/build/build.c: ld_elf_exe / ld_windows_exe / ld_mach_exe) uses to link object files,
// archives, import libraries, .tbd stubs and linker scripts.
//
// The fuzz input is written to a scratch file (ld_add_input takes a path and sniffs the format by
// magic: ELF / COFF / Mach-O / fat / !<arch> / .tbd text / GNU linker script), then linked.
// Build with -DLD_FUZZ_OS=LD_OS_LINUX | LD_OS_WINDOWS | LD_OS_DARWIN.
//
// LD_OS_LINUX: the first input byte selects the target architecture (amd64/arm64/riscv64, the
// three ELF backends src/ld supports); the remaining bytes are the file.
// No state survives an input: options are init'ed and deinit'ed per call, scratch files unlinked.
#include "src/ld/ld.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#ifndef LD_FUZZ_OS
#define LD_FUZZ_OS LD_OS_LINUX
#endif

static void quiet_diag(void *context, ld_diag_level_t level, const char *message) {
    (void) context;
    (void) level;
    (void) message;
}

static int make_tmp(char *buf, size_t n, const char *tag) {
    const char *dir = getenv("TMPDIR");
    if (dir == NULL || dir[0] == '\0') dir = "/tmp";
    snprintf(buf, n, "%s/fuzz_ld_%s_XXXXXX", dir, tag);
    return mkstemp(buf);
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    ld_options_t options;
    ld_options_init(&options);
    options.os = LD_FUZZ_OS;
    options.diagnostic = quiet_diag;

#if LD_FUZZ_OS == LD_OS_LINUX
    if (size < 1) {
        ld_options_deinit(&options);
        return -1;
    }
    static const ld_arch_t arches[] = {LD_ARCH_AMD64, LD_ARCH_ARM64, LD_ARCH_RISCV64};
    options.arch = arches[data[0] % 3];
    data++;
    size--;
    options.entry_symbol = "_start";
    options.pie = false;
#elif LD_FUZZ_OS == LD_OS_WINDOWS
    options.arch = LD_ARCH_AMD64;
    options.entry_symbol = "mainCRTStartup";
    options.pie = true;
#else
    options.arch = LD_ARCH_ARM64;
    options.entry_symbol = "runtime_main";
    options.min_os_version = ld_macos_version(11, 0, 0);
    options.sdk_version = ld_macos_version(11, 0, 0);
#endif

    char in_path[4096], out_path[4096];
    int in_fd = make_tmp(in_path, sizeof(in_path), "in");
    if (in_fd < 0) abort();
    int out_fd = make_tmp(out_path, sizeof(out_path), "out");
    if (out_fd < 0) abort();
    close(out_fd);

    size_t off = 0;
    while (off < size) {
        ssize_t w = write(in_fd, data + off, size - off);
        if (w <= 0) abort();
        off += (size_t) w;
    }
    close(in_fd);

    options.output_path = out_path;
    int rc = ld_add_input(&options, in_path);
    if (rc == LD_OK) {
        rc = ld_link(&options);
    }
    ld_options_deinit(&options);
    unlink(in_path);
    unlink(out_path);
    return 0;
}
