extension Sparse {
    public enum Error: Swift.Error, Hashable, Sendable {
        case order
        case index(row: Ordinal, column: Ordinal)
        case pattern
        case permutation
        case singular(Int)
    }
}
