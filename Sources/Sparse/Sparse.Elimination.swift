extension Sparse {
    public struct Elimination: Hashable, Sendable {
        public let pattern: Pattern
        public let ordering: Ordering
        @usableFromInline
        internal let parent: [Int]
        @usableFromInline
        internal let columnStarts: [Int]
        @usableFromInline
        internal let rowStarts: [Int]
        @usableFromInline
        internal let rowColumns: [Int]
        @usableFromInline
        internal let sources: [Int]
    }
}

extension Sparse.Elimination {
    public init(_ pattern: Sparse.Pattern) {
        self.init(pattern, ordering: .dissection(of: pattern))
    }

    public init(_ pattern: Sparse.Pattern, ordering: Sparse.Ordering) {
        let order = pattern.order
        precondition(ordering.permutation.count == order, "an ordering of the pattern's order")
        let position = ordering.position
        var rowStarts = [Int](repeating: 0, count: order + 1)
        var row = 0
        while row < order {
            var stored = pattern.starts[row]
            let storedEnd = pattern.starts[row + 1]
            while stored < storedEnd {
                let column = pattern.columns[stored]
                rowStarts[Swift.max(position[row], position[column]) + 1] += 1
                stored += 1
            }
            row += 1
        }
        var index = 0
        while index < order {
            rowStarts[index + 1] += rowStarts[index]
            index += 1
        }
        var next = Array(rowStarts[0..<order])
        var rowColumns = [Int](repeating: 0, count: pattern.count)
        var sources = [Int](repeating: 0, count: pattern.count)
        row = 0
        while row < order {
            var stored = pattern.starts[row]
            let storedEnd = pattern.starts[row + 1]
            while stored < storedEnd {
                let column = pattern.columns[stored]
                let a = position[row]
                let b = position[column]
                let high = Swift.max(a, b)
                rowColumns[next[high]] = Swift.min(a, b)
                sources[next[high]] = stored
                next[high] += 1
                stored += 1
            }
            row += 1
        }
        var parent = [Int](repeating: -1, count: order)
        var flag = [Int](repeating: -1, count: order)
        var counts = [Int](repeating: 0, count: order)
        var k = 0
        while k < order {
            flag[k] = k
            var stored = rowStarts[k]
            let storedEnd = rowStarts[k + 1]
            while stored < storedEnd {
                var i = rowColumns[stored]
                while i < k && flag[i] != k {
                    if parent[i] == -1 { parent[i] = k }
                    counts[i] += 1
                    flag[i] = k
                    i = parent[i]
                }
                stored += 1
            }
            k += 1
        }
        var columnStarts = [Int](repeating: 0, count: order + 1)
        k = 0
        while k < order {
            columnStarts[k + 1] = columnStarts[k] + counts[k]
            k += 1
        }
        self.pattern = pattern
        self.ordering = ordering
        self.parent = parent
        self.columnStarts = columnStarts
        self.rowStarts = rowStarts
        self.rowColumns = rowColumns
        self.sources = sources
    }

    @inlinable
    public var count: Int { columnStarts[pattern.order] }
}
