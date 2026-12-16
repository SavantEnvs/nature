fn main() {
    [(int, int);1] pairs = [(1, 2)]
    var t = pairs[0][1] catch e {
        0
    }
    println(t)

    int i = 5
    var u = pairs[i][0] catch e {
        0
    }
    println(u)
}
