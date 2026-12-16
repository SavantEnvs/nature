asm first(ptr<[f32;4]> p): f32 {
    f32 v = [p]
    RET v
}

fn main() {
    [f32;4] list = [1.0, 2.0, 3.0, 4.0]
    println(first(&list))
}
