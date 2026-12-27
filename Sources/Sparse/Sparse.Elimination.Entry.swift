extension Sparse.Elimination {
    @usableFromInline
    internal struct Entry: Hashable, Sendable {
        @usableFromInline
        internal let row: Int
        @usableFromInline
        internal let column: Int
        @usableFromInline
        internal let source: Int
    }
}
