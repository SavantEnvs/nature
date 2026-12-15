#include "tests/test.h"

// struct copies around each limit of the copy lowering (word moves up to 64 bytes, then MEMCPY: unrolled up to 256 on
// arm64, a loop above, with or without a tail); through return values, by-value args, assignment, arrays, heap
// objects with guards around the target, and structs holding heap pointers across a gc
int main(void) {
    feature_testar_test(NULL);
}
