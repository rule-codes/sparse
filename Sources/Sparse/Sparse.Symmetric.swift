extension Sparse {
    public struct Symmetric<Scalar: BinaryFloatingPoint> {
        public let pattern: Pattern
        @usableFromInline
        internal let values: [Scalar]

        @usableFromInline
        internal init(pattern: Pattern, values: [Scalar]) {
            self.pattern = pattern
            self.values = values
        }
    }
}

extension Sparse.Symmetric: Equatable {}
extension Sparse.Symmetric: Hashable where Scalar: Hashable {}
extension Sparse.Symmetric: Sendable where Scalar: Sendable {}

extension Sparse.Symmetric {
    @inlinable
    public init(order: Cardinal, entries: some Swift.Sequence<Entry>) throws(Sparse.Error) {
        guard let count = Int(exactly: order) else { throw .order }
        let entries = Array(entries)
        for entry in entries {
            guard entry.row < order, entry.column < order else { throw .index(row: entry.row, column: entry.column) }
        }
        self = Self.compressed(entries, order: count)
    }

    @inlinable
    internal static func compressed(_ entries: [Entry], order: Int) -> Self {
        let columned = Sparse.grouped(entries, count: order, by: { $0.high }).items
        let (sorted, ranges) = Sparse.grouped(columned, count: order, by: { $0.low })
        var columns: [Int] = []
        var values: [Scalar] = []
        let capacity = entries.count + order
        columns.reserveCapacity(capacity)
        values.reserveCapacity(capacity)
        let rows = ranges.enumerated().map { row, range in
            let start = columns.count
            var column = row
            var sum: Scalar = 0
            for entry in sorted[range] {
                if entry.high == column {
                    sum += entry.value
                } else {
                    columns.append(column)
                    values.append(sum)
                    column = entry.high
                    sum = entry.value
                }
            }
            columns.append(column)
            values.append(sum)
            return start..<columns.count
        }
        return Self(pattern: Sparse.Pattern(rows: rows, columns: columns), values: values)
    }
}

extension Sparse.Symmetric {
    @inlinable
    public var order: Int { pattern.order }

    @inlinable
    public subscript(row: Ordinal, column: Ordinal) -> Scalar? {
        guard let low = Int(exactly: Swift.min(row, column)), let high = Int(exactly: Swift.max(row, column)), high < order
        else { return nil }
        guard let position = pattern.position(of: high, in: pattern.rows[low]) else { return 0 }
        return values[position]
    }

    @inlinable
    public var entries: [Entry] {
        var result: [Entry] = []
        result.reserveCapacity(values.count)
        for (row, range) in pattern.rows.enumerated() {
            for position in range {
                let column = pattern.columns[position]
                result.append(Entry(Ordinal(UInt(bitPattern: row)), Ordinal(UInt(bitPattern: column)), values[position]))
            }
        }
        return result
    }

    @inlinable
    public var diagonal: [Scalar] {
        pattern.rows.map { values[$0.lowerBound] }
    }

    @inlinable
    public var norm: Scalar {
        var sums = [Scalar](repeating: 0, count: pattern.rows.count)
        for (row, range) in pattern.rows.enumerated() {
            for position in range {
                let column = pattern.columns[position]
                let size = values[position].magnitude
                sums[row] += size
                if column != row { sums[column] += size }
            }
        }
        return sums.max() ?? 0
    }
}

extension Sparse.Symmetric {
    @inlinable
    public func applied(to vector: [Scalar]) throws(Sparse.Error) -> [Scalar] {
        var result = [Scalar](repeating: 0, count: pattern.rows.count)
        try apply(to: vector, into: &result)
        return result
    }

    @inlinable
    public func apply(to vector: [Scalar], into result: inout [Scalar]) throws(Sparse.Error) {
        guard vector.count == order, result.count == order else { throw .order }
        for row in result.indices { result[row] = 0 }
        for (row, range) in pattern.rows.enumerated() {
            let x = vector[row]
            var sum = values[range.lowerBound] * x
            for position in range.dropFirst() {
                let column = pattern.columns[position]
                let value = values[position]
                sum += value * vector[column]
                result[column] += value * x
            }
            result[row] += sum
        }
    }

    @inlinable
    public func scaled(by factor: Scalar) -> Self {
        Self(pattern: pattern, values: values.map { $0 * factor })
    }

    @inlinable
    public func adding(_ other: Self, scaledBy factor: Scalar = 1) throws(Sparse.Error) -> Self {
        guard other.order == order else { throw .order }
        if other.pattern == pattern {
            var sums = values
            for position in sums.indices { sums[position] += factor * other.values[position] }
            return Self(pattern: pattern, values: sums)
        }
        var columns: [Int] = []
        var sums: [Scalar] = []
        columns.reserveCapacity(values.count)
        sums.reserveCapacity(values.count)
        var rows: [Range<Int>] = []
        rows.reserveCapacity(order)
        for (row, added) in zip(pattern.rows, other.pattern.rows) {
            let start = columns.count
            var p = row.lowerBound
            var q = added.lowerBound
            while p < row.upperBound || q < added.upperBound {
                let left = p < row.upperBound ? pattern.columns[p] : Int.max
                let right = q < added.upperBound ? other.pattern.columns[q] : Int.max
                var sum: Scalar = 0
                if left <= right {
                    sum = values[p]
                    p += 1
                }
                if right <= left {
                    sum += factor * other.values[q]
                    q += 1
                }
                columns.append(Swift.min(left, right))
                sums.append(sum)
            }
            rows.append(start..<columns.count)
        }
        return Self(pattern: Sparse.Pattern(rows: rows, columns: columns), values: sums)
    }
}
