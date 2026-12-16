fn call(int x):int {
    return x + 1
}

fn hit(int id, bool visible):bool {
    return visible && id >= 0
}

fn shade(int seed, int id, bool visible):int {
    int a0 = call(seed + 0)
    int a1 = call(seed + 1)
    int a2 = call(seed + 2)
    int a3 = call(seed + 3)
    // The original predicate is still live when its negation is computed.
    bool shadowed = visible && hit(id, visible)
    int level = call(a0)
    if visible && !shadowed {
        level += call(a1)
    }
    return 2 * (level + a0 + a1 + a2 + a3) + (shadowed ? 1 : 0)
}

fn main() {
    println(shade(7, -1, true), shade(7, 1, true), shade(7, -1, false))
}
