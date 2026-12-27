extension Sparse {
    public struct Pattern: Hashable, Sendable {
        @usableFromInline
        internal let rows: [Range<Int>]
        @usableFromInline
        internal let columns: [Int]

        @usableFromInline
        internal init(rows: [Range<Int>], columns: [Int]) {
            self.rows = rows
            self.columns = columns
        }
    }
}

extension Sparse.Pattern {
    @inlinable
    public var order: Int { rows.count }

    @inlinable
    public var count: Int { columns.count }

    @inlinable
    public func columns(in row: Ordinal) -> ArraySlice<Int>? {
        guard let row = Int(exactly: row), row < rows.count else { return nil }
        return columns[rows[row]]
    }

    @inlinable
    internal func position(of column: Int, in row: Range<Int>) -> Int? {
        var low = row.lowerBound
        var high = row.upperBound
        while low < high {
            let middle = low + (high - low) / 2
            let found = columns[middle]
            if found == column { return middle }
            if found < column { low = middle + 1 } else { high = middle }
        }
        return nil
    }

    internal func adjacency() -> (items: [(vertex: Int, neighbour: Int)], ranges: [Range<Int>]) {
        var pairs: [(vertex: Int, neighbour: Int)] = []
        pairs.reserveCapacity(2 * (columns.count - rows.count))
        for (row, range) in rows.enumerated() {
            for column in columns[range].dropFirst() {
                pairs.append((row, column))
                pairs.append((column, row))
            }
        }
        return Sparse.grouped(pairs, count: rows.count) { $0.vertex }
    }
}
