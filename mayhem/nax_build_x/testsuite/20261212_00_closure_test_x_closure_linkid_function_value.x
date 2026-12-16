#linkid abs
fn c_abs(i32 value):i32

fn main() {
    var callback = c_abs
    println(callback(-3))
    callback.deinit()
}
