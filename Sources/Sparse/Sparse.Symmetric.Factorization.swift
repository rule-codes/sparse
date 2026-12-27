extension Sparse.Symmetric {
    public struct Factorization {
        public let elimination: Sparse.Elimination
        @usableFromInline
        internal let rows: [Int]
        @usableFromInline
        internal let values: [Scalar]
        @usableFromInline
        internal let pivots: [Scalar]
    }
}

extension Sparse.Symmetric.Factorization: Sendable where Scalar: Sendable {}

extension Sparse.Symmetric {
    @inlinable
    public func factorization() throws(Sparse.Error) -> Factorization {
        try Factorization(self, elimination: Sparse.Elimination(pattern))
    }
}

extension Sparse.Symmetric.Factorization {
    @inlinable
    public init(_ matrix: Sparse.Symmetric<Scalar>, elimination: Sparse.Elimination) throws(Sparse.Error) {
        guard matrix.pattern == elimination.pattern else { throw .pattern }
        var rows = [Int](repeating: 0, count: elimination.count)
        var values = [Scalar](repeating: 0, count: elimination.count)
        var pivots = [Scalar](repeating: 0, count: elimination.rows.count)
        let failed = Self.factor(
            matrix.values,
            elimination: elimination,
            rows: &rows,
            values: &values,
            pivots: &pivots
        )
        if let failed { throw .singular(elimination.ordering.permutation[failed]) }
        self.elimination = elimination
        self.rows = rows
        self.values = values
        self.pivots = pivots
    }

    @inlinable
    static func factor(
        _ input: [Scalar],
        elimination: Sparse.Elimination,
        rows: inout [Int],
        values: inout [Scalar],
        pivots: inout [Scalar]
    ) -> Int? {
        let order = pivots.count
        let filled = UnsafeMutablePointer<Int>.allocate(capacity: 3 * order)
        let flag = unsafe filled + order
        let path = unsafe flag + order
        let y = UnsafeMutablePointer<Scalar>.allocate(capacity: order)
        defer {
            unsafe filled.deallocate()
            unsafe y.deallocate()
        }
        for (column, range) in elimination.columns.enumerated() { unsafe (filled + column).initialize(to: range.lowerBound) }
        unsafe flag.initialize(repeating: -1, count: order)
        unsafe y.initialize(repeating: 0, count: order)
        return input.withUnsafeBufferPointer { input in
            elimination.parent.withUnsafeBufferPointer { parent in
                elimination.columns.withUnsafeBufferPointer { columns in
                    elimination.entries.withUnsafeBufferPointer { entries in
                        rows.withUnsafeMutableBufferPointer { rows in
                            values.withUnsafeMutableBufferPointer { values in
                                pivots.withUnsafeMutableBufferPointer { pivots in
                                    for (k, range) in elimination.rows.enumerated() {
                                        var top = order
                                        for stored in range {
                                            let entry = unsafe entries[stored]
                                            var i = entry.column
                                            unsafe y[i] += input[entry.source]
                                            var length = 0
                                            while unsafe i < k && flag[i] != k {
                                                unsafe path[length] = i
                                                length += 1
                                                unsafe flag[i] = k
                                                i = unsafe parent[i]
                                            }
                                            while length > 0 {
                                                length -= 1
                                                top -= 1
                                                unsafe path[top] = path[length]
                                            }
                                        }
                                        var pivot = unsafe y[k]
                                        unsafe y[k] = 0
                                        while top < order {
                                            let i = unsafe path[top]
                                            top += 1
                                            let yi = unsafe y[i]
                                            unsafe y[i] = 0
                                            let end = unsafe filled[i]
                                            var p = unsafe columns[i].lowerBound
                                            while p < end {
                                                unsafe y[rows[p]] -= values[p] * yi
                                                p += 1
                                            }
                                            let l = unsafe yi / pivots[i]
                                            pivot -= l * yi
                                            unsafe rows[end] = k
                                            unsafe values[end] = l
                                            unsafe filled[i] = end + 1
                                        }
                                        guard pivot != 0, pivot.isFinite else { return k }
                                        unsafe pivots[k] = pivot
                                    }
                                    return nil
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    @inlinable
    public var order: Int { pivots.count }

    @inlinable
    public var inertia: Sparse.Inertia {
        var negative = 0
        for pivot in pivots where pivot < 0 { negative += 1 }
        return Sparse.Inertia(negative: negative, positive: pivots.count - negative)
    }

    @inlinable
    public func solved(_ b: [Scalar]) throws(Sparse.Error) -> [Scalar] {
        var x = [Scalar](repeating: 0, count: pivots.count)
        try solve(b, into: &x)
        return x
    }

    @inlinable
    public func solve(_ b: [Scalar], into x: inout [Scalar]) throws(Sparse.Error) {
        guard b.count == order, x.count == order else { throw .order }
        let z = UnsafeMutablePointer<Scalar>.allocate(capacity: pivots.count)
        defer { unsafe z.deallocate() }
        for (k, original) in elimination.ordering.permutation.enumerated() { unsafe (z + k).initialize(to: b[original]) }
        rows.withUnsafeBufferPointer { rows in
            values.withUnsafeBufferPointer { values in
                for (column, range) in elimination.columns.enumerated() {
                    let zc = unsafe z[column]
                    if zc != 0 {
                        for p in range { unsafe z[rows[p]] -= values[p] * zc }
                    }
                }
                for (k, pivot) in pivots.enumerated() { unsafe z[k] /= pivot }
                var column = order
                for range in elimination.columns.reversed() {
                    column -= 1
                    var sum = unsafe z[column]
                    for p in range { unsafe sum -= values[p] * z[rows[p]] }
                    unsafe z[column] = sum
                }
            }
        }
        for (k, original) in elimination.ordering.permutation.enumerated() { x[original] = unsafe z[k] }
    }
}

extension Sparse.Symmetric.Factorization: Swift.Equatable where Scalar: Swift.Equatable {}
extension Sparse.Symmetric.Factorization: Swift.Hashable where Scalar: Swift.Hashable {}
