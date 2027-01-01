extension Sparse {
    public enum Error: Swift.Error, Hashable {
        case order
        case index(row: Ordinal, column: Ordinal)
        case pattern
        case permutation
        case singular(Int)
    }
}
