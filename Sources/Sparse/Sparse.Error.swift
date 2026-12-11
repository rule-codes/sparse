extension Sparse {
    public enum Error: Swift.Error, Hashable, Sendable {
        case order
        case index(row: Int, column: Int)
        case pattern
        case singular(Int)
    }
}
