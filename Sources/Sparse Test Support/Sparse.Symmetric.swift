public import Sparse

extension Sparse.Symmetric {
    public static func tridiagonal(
        order: Cardinal,
        diagonal: Scalar,
        subdiagonal: Scalar
    ) throws(Sparse.Error) -> Self {
        guard let count = Int(exactly: order) else { throw .order }
        var entries: [Entry] = []
        for index in 0..<count {
            entries.append(Self.entry(index, index, diagonal))
            if index > 0 { entries.append(Self.entry(index - 1, index, subdiagonal)) }
        }
        return try Self(order: order, entries: entries)
    }

    public static func laplacian(rows: Cardinal, columns: Cardinal) throws(Sparse.Error) -> Self {
        guard let rows = Int(exactly: rows), let columns = Int(exactly: columns) else { throw .order }
        let (order, overflow) = rows.multipliedReportingOverflow(by: columns)
        guard !overflow else { throw .order }
        var entries: [Entry] = []
        var index = 0
        for row in 0..<rows {
            for column in 0..<columns {
                entries.append(Self.entry(index, index, 4))
                if column > 0 { entries.append(Self.entry(index - 1, index, -1)) }
                if row > 0 { entries.append(Self.entry(index - columns, index, -1)) }
                index += 1
            }
        }
        return try Self(order: Cardinal(UInt(bitPattern: order)), entries: entries)
    }

    public static func biharmonic(rows: Cardinal, columns: Cardinal) throws(Sparse.Error) -> Self {
        let laplacian = try Self.laplacian(rows: rows, columns: columns)
        var neighbours = [[(column: Int, value: Scalar)]](repeating: [], count: laplacian.diagonal.count)
        for entry in laplacian.entries {
            let row = Int(bitPattern: entry.row)
            let column = Int(bitPattern: entry.column)
            neighbours[row].append((column, entry.value))
            if row != column { neighbours[column].append((row, entry.value)) }
        }
        var entries: [Entry] = []
        for (i, row) in neighbours.enumerated() {
            for (j, a) in row {
                for (l, b) in neighbours[j] where l >= i { entries.append(Self.entry(i, l, a * b)) }
            }
        }
        return try Self(order: Cardinal(UInt(bitPattern: laplacian.order)), entries: entries)
    }

    public static func scattered(order: Cardinal, perRow: Cardinal, seed: UInt64 = 1) throws(Sparse.Error) -> Self {
        guard let count = Int(exactly: order), let perRow = Int(exactly: perRow) else { throw .order }
        var state = seed &* 0x9E37_79B9_7F4A_7C15 | 1
        func next() -> UInt64 {
            state ^= state << 13
            state ^= state >> 7
            state ^= state << 17
            return state
        }
        var entries: [Entry] = []
        var sums = [Scalar](repeating: 0, count: count)
        for row in sums.indices {
            for _ in 0..<perRow {
                let column = Int(truncatingIfNeeded: next() % UInt64(sums.count))
                let value = Scalar(Double(next() >> 11) * 0x1p-53 * 2 - 1)
                guard column != row else { continue }
                entries.append(Self.entry(row, column, value))
                sums[row] += value.magnitude
                sums[column] += value.magnitude
            }
        }
        for (row, sum) in sums.enumerated() {
            entries.append(Self.entry(row, row, sum))
            entries.append(Self.entry(row, row, 1))
        }
        return try Self(order: order, entries: entries)
    }

    public var dense: [[Scalar]] {
        let numbers = (0..<UInt(bitPattern: order)).map { Ordinal($0) }
        return numbers.map { row in numbers.compactMap { column in self[row, column] } }
    }

    static func entry(_ row: Int, _ column: Int, _ value: Scalar) -> Entry {
        Entry(Ordinal(UInt(bitPattern: row)), Ordinal(UInt(bitPattern: column)), value)
    }
}
