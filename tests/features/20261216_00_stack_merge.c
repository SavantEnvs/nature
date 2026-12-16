#include "tests/test.h"

static char workdir[4096];

// feature_testar_test moves to a temp dir, the testar file is found from the work dir
static void run(char *name) {
    assert_true(chdir(workdir) == 0);
    feature_testar_test(name);
}

// every case is built and run with the aggregates that share a slot poisoned when they come to life, with the slots
// shared, and with every aggregate in a slot of its own. The output does not change. test_stack_merge_frame checks
// that the slots were shared, so it does not run in the last way.
int main(void) {
    assert_true(getcwd(workdir, sizeof(workdir)) != NULL);

    setenv("NAX_STACK_MERGE_POISON", "1", 1);
    run(NULL);

    unsetenv("NAX_STACK_MERGE_POISON");
    run(NULL);

    setenv("NAX_STACK_MERGE", "0", 1);
    run("test_stack_merge_values");
    run("test_stack_merge_address");
    run("test_stack_merge_calls_runtime");
    run("test_stack_merge_x");
}
