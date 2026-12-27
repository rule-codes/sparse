import Foundation
import Sparse
import Sparse_Test_Support
import Testing

enum `Sparse Tests` {}

extension `Sparse Tests` {
    static func dense(_ matrix: [[Double]], times vector: [Double]) -> [Double] {
        matrix.map { row in zip(row, vector).reduce(0) { $0 + $1.0 * $1.1 } }
    }

    static func distance(_ a: [Double], _ b: [Double]) -> Double {
        a.count != b.count ? .infinity : zip(a, b).reduce(0) { Swift.max($0, Swift.abs($1.0 - $1.1)) }
    }

    static func vector(_ order: Int) -> [Double] {
        (0..<order).map { Double(($0 * 7919) % 101) / 50 - 1 }
    }
}

extension `Sparse Tests` {
    @Suite
    struct Assembly {
        @Test
        func `Entries at the same place add up, from either triangle`() throws {
            let matrix = try Sparse.Symmetric<Double>(
                order: 3,
                entries: [.init(0, 1, 2), .init(1, 0, 3), .init(2, 2, 1), .init(2, 2, 4)]
            )
            #expect(matrix[0, 1] == 5)
            #expect(matrix[1, 0] == 5)
            #expect(matrix[2, 2] == 5)
            #expect(matrix[0, 2] == 0)
            #expect(matrix.diagonal == [0, 0, 5])
            #expect(matrix.pattern.count == 4)
        }

        @Test
        func `A place whose entries cancel stays stored`() throws {
            let matrix = try Sparse.Symmetric<Double>(order: 2, entries: [.init(0, 1, 1), .init(1, 0, -1)])
            #expect(matrix.pattern.columns(in: 0) == [0, 1])
            #expect(matrix[0, 1] == 0)
        }

        @Test
        func `A matrix of order zero has norm zero`() throws {
            let matrix = try Sparse.Symmetric<Double>(order: 0, entries: [])
            #expect(matrix.norm == 0)
        }

        @Test
        func `Scaling multiplies every stored value and keeps the pattern`() throws {
            let matrix = try Sparse.Symmetric<Double>(order: 2, entries: [.init(0, 0, 1), .init(0, 1, -2)])
            let scaled = matrix.scaled(by: 3)
            #expect(scaled.pattern == matrix.pattern)
            #expect(scaled[0, 0] == 3)
            #expect(scaled[1, 0] == -6)
        }

        @Test
        func `An entry outside the matrix is refused`() throws {
            #expect(throws: Sparse.Error.index(row: 0, column: 3)) {
                try Sparse.Symmetric<Double>(order: 3, entries: [.init(0, 3, 1)])
            }
        }

        @Test(arguments: [(0, 3), (3, 0), (UInt.max, 0), (0, UInt.max)] as [(UInt, UInt)])
        func `A row or column at or past the order is refused with its place`(row: UInt, column: UInt) throws {
            #expect(throws: Sparse.Error.index(row: Ordinal(row), column: Ordinal(column))) {
                try Sparse.Symmetric<Double>(order: 3, entries: [.init(Ordinal(row), Ordinal(column), 1)])
            }
        }

        @Test
        func `An order that no array can have is refused`() {
            #expect(throws: Sparse.Error.order) { try Sparse.Symmetric<Double>(order: .max, entries: []) }
            #expect(throws: Sparse.Error.order) { try Sparse.Ordering.natural(order: .max) }
        }

        @Test
        func `A model matrix of an order that no array can have is refused`() {
            let half = Cardinal(UInt(1) << 32)
            #expect(throws: Sparse.Error.order) {
                try Sparse.Symmetric<Double>.tridiagonal(order: .max, diagonal: 2, subdiagonal: -1)
            }
            #expect(throws: Sparse.Error.order) { try Sparse.Symmetric<Double>.laplacian(rows: .max, columns: 1) }
            #expect(throws: Sparse.Error.order) { try Sparse.Symmetric<Double>.laplacian(rows: half, columns: half) }
            #expect(throws: Sparse.Error.order) { try Sparse.Symmetric<Double>.scattered(order: .max, perRow: 1) }
        }

        @Test(arguments: [3, UInt.max])
        func `A place outside the matrix has no value and no columns`(outside: UInt) throws {
            let matrix = try Sparse.Symmetric<Double>(order: 3, entries: [.init(2, 2, 1)])
            #expect(matrix[Ordinal(outside), 0] == nil)
            #expect(matrix[0, Ordinal(outside)] == nil)
            #expect(matrix.pattern.columns(in: Ordinal(outside)) == nil)
            #expect(matrix[2, 2] == 1)
            #expect(matrix.pattern.columns(in: 2) == [2])
        }

        @Test
        func `Each row holds its columns from the diagonal up in increasing order`() throws {
            let matrix = try Sparse.Symmetric<Double>.scattered(order: 50, perRow: 4, seed: 7)
            for row in 0..<50 {
                let columns = Array(try #require(matrix.pattern.columns(in: Ordinal(UInt(row)))))
                #expect(columns.first == row)
                #expect(zip(columns, columns.dropFirst()).allSatisfy { $0 < $1 })
            }
        }

        @Test
        func `Two matrices are equal when their patterns and stored values are equal`() throws {
            let matrix = try Sparse.Symmetric<Double>(order: 3, entries: [.init(0, 1, 2), .init(2, 2, 1)])
            #expect(try Sparse.Symmetric(order: 3, entries: [.init(1, 0, 2), .init(2, 2, 1)]) == matrix)
            #expect(try Sparse.Symmetric(order: 3, entries: [.init(0, 1, 3), .init(2, 2, 1)]) != matrix)
            #expect(try Sparse.Symmetric(order: 3, entries: [.init(0, 1, 2), .init(2, 2, 1), .init(0, 2, 0)]) != matrix)
        }

        @Test
        func `The stored entries rebuild the same matrix`() throws {
            let matrix = try Sparse.Symmetric<Double>.scattered(order: 50, perRow: 4)
            #expect(try Sparse.Symmetric(order: 50, entries: matrix.entries) == matrix)
        }
    }

    @Suite
    struct Arithmetic {
        @Test
        func `The product matches the dense product`() throws {
            let matrix = try Sparse.Symmetric<Double>.scattered(order: 60, perRow: 5, seed: 3)
            let x = `Sparse Tests`.vector(60)
            let expected = `Sparse Tests`.dense(matrix.dense, times: x)
            #expect(`Sparse Tests`.distance(try matrix.applied(to: x), expected) < 1e-12)
        }

        @Test
        func `A sum lives on the union of the patterns and adds entry by entry`() throws {
            let a = try Sparse.Symmetric<Double>.scattered(order: 40, perRow: 3, seed: 5)
            let b = try Sparse.Symmetric<Double>.laplacian(rows: 5, columns: 8)
            let sum = try a.adding(b, scaledBy: -2.5)
            let places = (0..<40).flatMap { row in (0..<40).map { (Ordinal(UInt(row)), Ordinal(UInt($0))) } }
            for (row, column) in places {
                #expect(try sum[row, column] == #require(a[row, column]) - 2.5 * #require(b[row, column]))
            }
            #expect(try a.adding(b, scaledBy: 0).pattern == sum.pattern)
            #expect(throws: Sparse.Error.order) { try a.adding(try .laplacian(rows: 2, columns: 2)) }
        }

        @Test
        func `A sum on one pattern keeps it and adds entry by entry`() throws {
            let a = try Sparse.Symmetric<Double>(order: 3, entries: [.init(0, 0, 1), .init(0, 2, -2), .init(1, 1, 4)])
            let sum = try a.adding(a.scaled(by: 10), scaledBy: 0.5)
            #expect(sum.pattern == a.pattern)
            #expect(sum.entries.map(\.value) == [6, -12, 24, 0])
        }

        @Test
        func `A product replaces what the result held`() throws {
            let matrix = try Sparse.Symmetric<Double>(order: 2, entries: [.init(0, 0, 2), .init(0, 1, 1), .init(1, 1, 3)])
            var result: [Double] = [50, 70]
            try matrix.apply(to: [1, 10], into: &result)
            #expect(result == [12, 31])
        }

        @Test(arguments: [(2, 3), (4, 3), (3, 2), (3, 4)])
        func `A vector of another length than the order is refused and leaves the result as it was`(input: Int, output: Int) throws {
            let matrix = try Sparse.Symmetric<Double>.tridiagonal(order: 3, diagonal: 2, subdiagonal: -1)
            let factorization = try matrix.factorization()
            let vector = [Double](repeating: 1, count: input)
            var result = [Double](repeating: 9, count: output)
            #expect(throws: Sparse.Error.order) { try matrix.apply(to: vector, into: &result) }
            #expect(throws: Sparse.Error.order) { try factorization.solve(vector, into: &result) }
            #expect(result == [Double](repeating: 9, count: output))
        }

        @Test
        func `Every K − σM of one pencil shares one elimination`() throws {
            let stiffness = try Sparse.Symmetric<Double>.laplacian(rows: 6, columns: 5)
            let mass = try Sparse.Symmetric<Double>.scattered(order: 30, perRow: 2, seed: 9)
            let elimination = Sparse.Elimination(try stiffness.adding(mass, scaledBy: -0.01).pattern)
            let x = `Sparse Tests`.vector(30)
            for shift in [0.0, 0.01, 0.05, 0.1] {
                let matrix = try stiffness.adding(mass, scaledBy: -shift)
                let factorization = try Sparse.Symmetric.Factorization(matrix, elimination: elimination)
                #expect(`Sparse Tests`.distance(try factorization.solved(try matrix.applied(to: x)), x) < 1e-10)
            }
        }

        @Test
        func `The norm is the largest absolute row sum`() throws {
            #expect(try Sparse.Symmetric<Double>.laplacian(rows: 4, columns: 4).norm == 8)
            #expect(try Sparse.Symmetric<Double>.tridiagonal(order: 5, diagonal: 2, subdiagonal: -1).norm == 4)
        }
    }

    @Suite
    struct Ordering {
        @Test
        func `A dissection is a permutation, also of a graph in several pieces`() throws {
            var entries = try Sparse.Symmetric<Double>.laplacian(rows: 30, columns: 30).entries
            entries += try Sparse.Symmetric<Double>.laplacian(rows: 7, columns: 3).entries.map {
                .init(Ordinal(UInt(Int(bitPattern: $0.row) + 900)), Ordinal(UInt(Int(bitPattern: $0.column) + 900)), $0.value)
            }
            let matrix = try Sparse.Symmetric<Double>(order: 925, entries: entries)
            let ordering = Sparse.Ordering.dissection(of: matrix.pattern, leaf: 8)
            #expect(ordering.permutation.sorted() == Array(0..<925))
            for (position, original) in ordering.permutation.enumerated() {
                #expect(ordering.position[original] == position)
            }
        }

        @Test
        func `An ordering holds each index below its count once`() throws {
            let ordering = try Sparse.Ordering(permutation: [2, 0, 1])
            #expect(ordering.position == [1, 2, 0])
            #expect(try Sparse.Ordering(permutation: [0, 1, 2]) == .natural(order: 3))
        }

        @Test(arguments: [[0, 0], [0, 2], [-1, 0], [1, 1]])
        func `A list that is no permutation is refused`(permutation: [Int]) {
            #expect(throws: Sparse.Error.permutation) { try Sparse.Ordering(permutation: permutation) }
        }

        @Test
        func `An elimination refuses an ordering of another order`() throws {
            let pattern = try Sparse.Symmetric<Double>.laplacian(rows: 2, columns: 2).pattern
            #expect(throws: Sparse.Error.order) { try Sparse.Elimination(pattern, ordering: .natural(order: 3)) }
            #expect(throws: Sparse.Error.order) { try Sparse.Elimination(pattern, ordering: .natural(order: 5)) }
        }

        @Test
        func `A piece no larger than the leaf is numbered from the last vertex reached to the first`() throws {
            let pattern = try Sparse.Symmetric<Double>.tridiagonal(order: 5, diagonal: 2, subdiagonal: -1).pattern
            #expect(Sparse.Ordering.dissection(of: pattern, leaf: 5).permutation == [4, 3, 2, 1, 0])
            #expect(Sparse.Ordering.dissection(of: pattern, leaf: .max).permutation == [4, 3, 2, 1, 0])
        }

        @Test(arguments: [[1, 0, 2], [5, 2, 4, 0, 1, 6, 3], [0, 1, 2, 3, 4, 5, 6]])
        func `A path is cut at its middle vertex, wherever its numbering starts`(path: [Int]) throws {
            let entries = zip(path, path.dropFirst()).map { a, b in
                Sparse.Symmetric<Double>.Entry(Ordinal(UInt(a)), Ordinal(UInt(b)), -1)
            }
            let pattern = try Sparse.Symmetric<Double>(order: Cardinal(UInt(path.count)), entries: entries).pattern
            let permutation = Sparse.Ordering.dissection(of: pattern, leaf: 1).permutation
            let half = path.count / 2
            #expect(permutation.last == path[half])
            #expect(Set(permutation.prefix(half)) == Set(path.prefix(half)) || Set(permutation.prefix(half)) == Set(path.suffix(half)))
        }

        @Test
        func `Where no level leaves three tenths on each side, the level that holds the middle is the cut`() throws {
            var places = [(0, 1), (1, 2), (2, 3)]
            for wide in 4..<14 { places += [(3, wide), (wide, 14)] }
            let entries = places.map { Sparse.Symmetric<Double>.Entry(Ordinal(UInt($0.0)), Ordinal(UInt($0.1)), -1) }
            let pattern = try Sparse.Symmetric<Double>(order: 15, entries: entries).pattern
            let permutation = Sparse.Ordering.dissection(of: pattern, leaf: 4).permutation
            #expect(Set(permutation.suffix(10)) == Set(4..<14))
        }

        @Test
        func `On a grid a dissection fills in far less than the natural order`() throws {
            let pattern = try Sparse.Symmetric<Double>.laplacian(rows: 100, columns: 100).pattern
            let natural = try Sparse.Elimination(pattern, ordering: .natural(order: Cardinal(UInt(pattern.order)))).count
            let dissected = Sparse.Elimination(pattern).count
            #expect(natural > 900_000)
            #expect(dissected * 3 < natural)
        }
    }

    @Suite
    struct Factorization {
        @Test(arguments: [1, 2, 7, 48, 1000])
        func `A solve inverts the product`(leaf: Int) throws {
            let matrix = try Sparse.Symmetric<Double>.scattered(order: 300, perRow: 4, seed: 11)
            let elimination = try Sparse.Elimination(matrix.pattern, ordering: .dissection(of: matrix.pattern, leaf: Cardinal(UInt(leaf))))
            let factorization = try Sparse.Symmetric.Factorization(matrix, elimination: elimination)
            let x = `Sparse Tests`.vector(300)
            #expect(`Sparse Tests`.distance(try factorization.solved(try matrix.applied(to: x)), x) < 1e-12)
        }

        @Test
        func `An indefinite matrix factors and solves without pivoting where its pivots are not zero`() throws {
            let matrix = try Sparse.Symmetric<Double>.laplacian(rows: 20, columns: 15)
                .adding(try .tridiagonal(order: 300, diagonal: 1, subdiagonal: 0), scaledBy: -3.3)
            let factorization = try matrix.factorization()
            let x = `Sparse Tests`.vector(300)
            #expect(`Sparse Tests`.distance(try factorization.solved(try matrix.applied(to: x)), x) < 1e-9)
        }

        @Test(arguments: [0.5, 1.7, 3.3, 4.0001, 7.9])
        func `The inertia of A − μI counts the eigenvalues below μ`(shift: Double) throws {
            let rows = 13
            let columns = 9
            func mu(_ p: Int, _ n: Int) -> Double {
                let s = sin(Double(p) * Double.pi / Double(2 * (n + 1)))
                return 4 * s * s
            }
            var below = 0
            var p = 1
            while p <= rows {
                below += (1...columns).filter { mu(p, rows) + mu($0, columns) < shift }.count
                p += 1
            }
            let matrix = try Sparse.Symmetric<Double>.laplacian(rows: Cardinal(UInt(rows)), columns: Cardinal(UInt(columns)))
                .adding(try .tridiagonal(order: Cardinal(UInt(rows * columns)), diagonal: 1, subdiagonal: 0), scaledBy: -shift)
            let inertia = try matrix.factorization().inertia
            #expect(inertia.negative == below)
            #expect(inertia.positive == rows * columns - below)
        }

        @Test
        func `A matrix of order zero factors and solves the empty system`() throws {
            let factorization = try Sparse.Symmetric<Double>(order: 0, entries: []).factorization()
            #expect(factorization.elimination.count == 0)
            #expect(try factorization.solved([]) == [])
        }

        @Test
        func `A zero pivot is refused and named in the matrix's own numbering`() throws {
            let matrix = try Sparse.Symmetric<Double>(order: 3, entries: [.init(0, 0, 1), .init(2, 2, 1)])
            #expect(throws: Sparse.Error.singular(1)) { try matrix.factorization() }
        }

        @Test(arguments: [Double.infinity, -Double.infinity, Double.nan])
        func `A pivot that is not finite is refused`(value: Double) throws {
            let matrix = try Sparse.Symmetric<Double>(order: 2, entries: [.init(0, 0, 1), .init(1, 1, value)])
            #expect(throws: Sparse.Error.singular(1)) { try matrix.factorization() }
        }

        @Test
        func `Every pivot of a positive definite matrix is positive`() throws {
            let matrix = try Sparse.Symmetric<Double>.laplacian(rows: 12, columns: 11)
            let inertia = try matrix.factorization().inertia
            #expect(inertia.positive == 132)
            #expect(inertia.negative == 0)
        }

        @Test
        func `A matrix on another pattern is refused`() throws {
            let elimination = Sparse.Elimination(try Sparse.Symmetric<Double>.laplacian(rows: 3, columns: 3).pattern)
            #expect(throws: Sparse.Error.pattern) {
                try Sparse.Symmetric.Factorization(
                    try Sparse.Symmetric<Double>.tridiagonal(order: 9, diagonal: 2, subdiagonal: -1),
                    elimination: elimination
                )
            }
        }
    }
}
