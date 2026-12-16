type point_t = struct{
    int x
    int y
}

fn make_sum(point_t point):fn():int {
    var sum = fn():int {
        return point.x + point.y
    }
    point.x = 100
    return sum
}

fn main() {
    var sum = make_sum(point_t{x: 3, y: 4})
    println(sum())
    sum.deinit()
}
