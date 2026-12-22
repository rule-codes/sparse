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
        let order = matrix.order
        var rows = [Int](repeating: 0, count: elimination.count)
        var values = [Scalar](repeating: 0, count: elimination.count)
        var pivots = [Scalar](repeating: 0, count: order)
        let failed = Self.factor(
            matrix.values,
            elimination: elimination,
            rows: &rows,
            values: &values,
            pivots: &pivots
        )
        if failed >= 0 { throw .singular(elimination.ordering.permutation[failed]) }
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
    ) -> Int {
        let order = pivots.count
        let width = Swift.max(order, 1)
        let filled = UnsafeMutablePointer<Int>.allocate(capacity: 3 * width)
        let flag = unsafe filled + width
        let path = unsafe flag + width
        let y = UnsafeMutablePointer<Scalar>.allocate(capacity: width)
        defer {
            unsafe filled.deallocate()
            unsafe y.deallocate()
        }
        unsafe filled.initialize(repeating: 0, count: order)
        unsafe flag.initialize(repeating: -1, count: order)
        unsafe y.initialize(repeating: 0, count: order)
        return input.withUnsafeBufferPointer { input in
            elimination.parent.withUnsafeBufferPointer { parent in
                elimination.columnStarts.withUnsafeBufferPointer { columnStarts in
                    elimination.rowStarts.withUnsafeBufferPointer { rowStarts in
                        elimination.rowColumns.withUnsafeBufferPointer { rowColumns in
                            elimination.sources.withUnsafeBufferPointer { sources in
                                rows.withUnsafeMutableBufferPointer { rows in
                                    values.withUnsafeMutableBufferPointer { values in
                                        pivots.withUnsafeMutableBufferPointer { pivots in
                                            var k = 0
                                            while k < order {
                                                var top = order
                                                unsafe flag[k] = k
                                                var stored = unsafe rowStarts[k]
                                                let storedEnd = unsafe rowStarts[k + 1]
                                                while stored < storedEnd {
                                                    var i = unsafe rowColumns[stored]
                                                    unsafe y[i] += input[sources[stored]]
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
                                                    stored += 1
                                                }
                                                var pivot = unsafe y[k]
                                                unsafe y[k] = 0
                                                while top < order {
                                                    let i = unsafe path[top]
                                                    top += 1
                                                    let yi = unsafe y[i]
                                                    unsafe y[i] = 0
                                                    let start = unsafe columnStarts[i]
                                                    let end = unsafe start + filled[i]
                                                    var p = start
                                                    while p < end {
                                                        unsafe y[rows[p]] -= values[p] * yi
                                                        p += 1
                                                    }
                                                    let l = unsafe yi / pivots[i]
                                                    pivot -= l * yi
                                                    unsafe rows[end] = k
                                                    unsafe values[end] = l
                                                    unsafe filled[i] += 1
                                                }
                                                guard pivot != 0, pivot.isFinite else { return k }
                                                unsafe pivots[k] = pivot
                                                k += 1
                                            }
                                            return -1
                                        }
                                    }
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
    public func solved(_ b: [Scalar]) -> [Scalar] {
        var x = [Scalar](repeating: 0, count: order)
        solve(b, into: &x)
        return x
    }

    @inlinable
    public func solve(_ b: [Scalar], into x: inout [Scalar]) {
        precondition(b.count == order && x.count == order, "a vector of the matrix's order")
        let order = self.order
        let z = UnsafeMutablePointer<Scalar>.allocate(capacity: Swift.max(order, 1))
        defer { unsafe z.deallocate() }
        elimination.ordering.permutation.withUnsafeBufferPointer { permutation in
            elimination.columnStarts.withUnsafeBufferPointer { starts in
                rows.withUnsafeBufferPointer { rows in
                    values.withUnsafeBufferPointer { values in
                        pivots.withUnsafeBufferPointer { pivots in
                            b.withUnsafeBufferPointer { b in
                                var k = 0
                                while k < order {
                                    unsafe (z + k).initialize(to: b[permutation[k]])
                                    k += 1
                                }
                                var column = 0
                                while column < order {
                                    let zc = unsafe z[column]
                                    if zc != 0 {
                                        var p = unsafe starts[column]
                                        let end = unsafe starts[column + 1]
                                        while p < end {
                                            unsafe z[rows[p]] -= values[p] * zc
                                            p += 1
                                        }
                                    }
                                    column += 1
                                }
                                k = 0
                                while k < order {
                                    unsafe z[k] /= pivots[k]
                                    k += 1
                                }
                                column = order - 1
                                while column >= 0 {
                                    var sum = unsafe z[column]
                                    var p = unsafe starts[column]
                                    let end = unsafe starts[column + 1]
                                    while p < end {
                                        unsafe sum -= values[p] * z[rows[p]]
                                        p += 1
                                    }
                                    unsafe z[column] = sum
                                    column -= 1
                                }
                            }
                        }
                    }
                }
            }
        }
        elimination.ordering.permutation.withUnsafeBufferPointer { permutation in
            var k = 0
            while k < order {
                unsafe x[permutation[k]] = z[k]
                k += 1
            }
        }
    }
}

extension Sparse.Symmetric.Factorization: Swift.Equatable where Scalar: Swift.Equatable {}
extension Sparse.Symmetric.Factorization: Swift.Hashable where Scalar: Swift.Hashable {}
