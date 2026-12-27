extension Sparse.Symmetric {
    public struct Entry {
        public var row: Ordinal
        public var column: Ordinal
        public var value: Scalar

        @inlinable
        public init(_ row: Ordinal, _ column: Ordinal, _ value: Scalar) {
            self.row = row
            self.column = column
            self.value = value
        }
    }
}

extension Sparse.Symmetric.Entry {
    @inlinable
    internal var low: Int { Int(bitPattern: Swift.min(row, column)) }

    @inlinable
    internal var high: Int { Int(bitPattern: Swift.max(row, column)) }
}

extension Sparse.Symmetric.Entry: Equatable {}
extension Sparse.Symmetric.Entry: Hashable where Scalar: Hashable {}
extension Sparse.Symmetric.Entry: Sendable where Scalar: Sendable {}
