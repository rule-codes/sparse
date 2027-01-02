extension Sparse {
    public struct Elimination: Hashable, Sendable {
        public let pattern: Pattern
        public let ordering: Ordering
        @usableFromInline
        internal let parent: [Int]
        @usableFromInline
        internal let columns: [Range<Int>]
        @usableFromInline
        internal let rows: [Range<Int>]
        @usableFromInline
        internal let entries: [Entry]
    }
}

extension Sparse.Elimination {
    public init(_ pattern: Sparse.Pattern) {
        self.init(pattern, placed: .dissection(of: pattern))
    }

    public init(_ pattern: Sparse.Pattern, ordering: Sparse.Ordering) throws(Sparse.Error) {
        guard ordering.permutation.count == pattern.order else { throw .order }
        self.init(pattern, placed: ordering)
    }

    private init(_ pattern: Sparse.Pattern, placed ordering: Sparse.Ordering) {
        var placed: [Entry] = []
        placed.reserveCapacity(pattern.count)
        for (range, a) in zip(pattern.rows, ordering.position) {
            for source in range {
                let b = ordering.position[pattern.columns[source]]
                placed.append(Entry(row: Swift.max(a, b), column: Swift.min(a, b), source: source))
            }
        }
        let (entries, rows) = Sparse.grouped(placed, count: pattern.order) { $0.row }
        var nodes = [(parent: Int, mark: Int, count: Int)](repeating: (-1, -1, 0), count: pattern.order)
        for (k, range) in rows.enumerated() {
            for entry in entries[range] {
                var i = entry.column
                while i < k {
                    var node = nodes[i]
                    if node.mark == k { break }
                    if node.parent < 0 { node.parent = k }
                    node.mark = k
                    node.count += 1
                    nodes[i] = node
                    i = node.parent
                }
            }
        }
        self.pattern = pattern
        self.ordering = ordering
        self.parent = nodes.map({ $0.parent })
        self.columns = Sparse.ranges(of: nodes.lazy.map({ $0.count }))
        self.rows = rows
        self.entries = entries
    }

    @inlinable
    public var count: Int { columns.last?.upperBound ?? 0 }
}
