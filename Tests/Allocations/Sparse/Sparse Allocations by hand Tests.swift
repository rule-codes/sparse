#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Sparse
    import Testing

    extension Allocations {
        static func tridiagonal() -> Sparse.Symmetric<Double>? {
            let entries = (0..<4).flatMap { index in
                index < 3
                    ? [Self.entry(index, index, 2), Self.entry(index, index + 1, -1)]
                    : [Self.entry(index, index, 2)]
            }
            do throws(Sparse.Error) {
                return try Sparse.Symmetric(order: Cardinal(UInt(4)), entries: entries)
            } catch {
                return nil
            }
        }

        static func factorization() -> Sparse.Symmetric<Double>.Factorization? {
            guard let matrix = Self.tridiagonal() else { return nil }
            do throws(Sparse.Error) {
                return try matrix.factorization()
            } catch {
                return nil
            }
        }

        static func entry(_ row: Int, _ column: Int, _ value: Double) -> Sparse.Symmetric<Double>.Entry {
            .init(Ordinal(UInt(row)), Ordinal(UInt(column)), value)
        }

        @Test
        func `A symmetric matrix from its entries`() {
            let entries = [Self.entry(0, 0, 2), Self.entry(0, 1, -1), Self.entry(1, 1, 2)]
            // CEILING: two counting sorts of three arrays each, then the three arrays it keeps.
            Self.record("Sparse.Symmetric.init(order:entries:)", expected: 9) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try Sparse.Symmetric(order: Cardinal(UInt(2)), entries: entries))
                } catch {
                }
            }
        }

        @Test
        func `An entry of a symmetric matrix`() {
            Self.record("Sparse.Symmetric.Entry.init(_:_:_:)", expected: 0) {
                Benchmark.consume(Sparse.Symmetric<Double>.Entry(Ordinal(UInt(1)), Ordinal(UInt(2)), 3))
            }
        }

        @Test
        func `The value at a row and column`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Symmetric.subscript(_:_:)", expected: 0) {
                Benchmark.consume(matrix[Ordinal(UInt(2)), Ordinal(UInt(1))])
            }
        }

        @Test
        func `The order of a symmetric matrix`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Symmetric.order", expected: 0) { Benchmark.consume(matrix.order) }
        }

        @Test
        func `The entries of a symmetric matrix`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Symmetric.entries", expected: 1) { Benchmark.consume(matrix.entries) }
        }

        @Test
        func `The diagonal of a symmetric matrix`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Symmetric.diagonal", expected: 1) { Benchmark.consume(matrix.diagonal) }
        }

        @Test
        func `The norm of a symmetric matrix`() {
            guard let matrix = Self.tridiagonal() else { return }
            // CEILING: one sum for each row.
            Self.record("Sparse.Symmetric.norm", expected: 1) { Benchmark.consume(matrix.norm) }
        }

        @Test
        func `A symmetric matrix applied to a vector`() {
            guard let matrix = Self.tridiagonal() else { return }
            let vector: [Double] = [1, 2, 3, 4]
            Self.record("Sparse.Symmetric.applied(to:)", expected: 1) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try matrix.applied(to: vector))
                } catch {
                }
            }
        }

        @Test
        func `A symmetric matrix applied to a vector in place`() {
            guard let matrix = Self.tridiagonal() else { return }
            let vector: [Double] = [1, 2, 3, 4]
            var result = [Double](repeating: 0, count: 4)
            Self.record("Sparse.Symmetric.apply(to:into:)", expected: 0) {
                do throws(Sparse.Error) {
                    try matrix.apply(to: vector, into: &result)
                    Benchmark.consume(result[0])
                } catch {
                }
            }
        }

        @Test
        func `A symmetric matrix scaled`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Symmetric.scaled(by:)", expected: 1) { Benchmark.consume(matrix.scaled(by: 2)) }
        }

        @Test
        func `Two symmetric matrices of one pattern added`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Symmetric.adding(_:scaledBy:)", expected: 1) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try matrix.adding(matrix, scaledBy: 2))
                } catch {
                }
            }
        }

        @Test
        func `The factorization of a symmetric matrix`() {
            guard let matrix = Self.tridiagonal() else { return }
            // CEILING: the elimination of its pattern (17), then the factorization over it (5).
            Self.record("Sparse.Symmetric.factorization()", expected: 22) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try matrix.factorization())
                } catch {
                }
            }
        }

        @Test
        func `A factorization over an elimination`() {
            guard let matrix = Self.tridiagonal() else { return }
            let elimination = Sparse.Elimination(matrix.pattern)
            // CEILING: its rows, values and pivots, one work buffer of indices and one of values.
            Self.record("Sparse.Symmetric.Factorization.init(_:elimination:)", expected: 5) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try Sparse.Symmetric.Factorization(matrix, elimination: elimination))
                } catch {
                }
            }
        }

        @Test
        func `The inertia of a factorization`() {
            guard let factorization = Self.factorization() else { return }
            Self.record("Sparse.Symmetric.Factorization.inertia", expected: 0) { Benchmark.consume(factorization.inertia) }
        }

        @Test
        func `The order of a factorization`() {
            guard let factorization = Self.factorization() else { return }
            Self.record("Sparse.Symmetric.Factorization.order", expected: 0) { Benchmark.consume(factorization.order) }
        }

        @Test
        func `A factorization solves a system`() {
            guard let factorization = Self.factorization() else { return }
            let b: [Double] = [1, 0, 0, 1]
            // CEILING: the vector it returns and one work vector.
            Self.record("Sparse.Symmetric.Factorization.solved(_:)", expected: 2) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try factorization.solved(b))
                } catch {
                }
            }
        }

        @Test
        func `A factorization solves a system in place`() {
            guard let factorization = Self.factorization() else { return }
            let b: [Double] = [1, 0, 0, 1]
            var x = [Double](repeating: 0, count: 4)
            // CEILING: one work vector of the order.
            Self.record("Sparse.Symmetric.Factorization.solve(_:into:)", expected: 1) {
                do throws(Sparse.Error) {
                    try factorization.solve(b, into: &x)
                    Benchmark.consume(x[0])
                } catch {
                }
            }
        }

        @Test
        func `The natural ordering`() {
            // CEILING: the one array that is both the permutation and its position.
            Self.record("Sparse.Ordering.natural(order:)", expected: 1) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try Sparse.Ordering.natural(order: Cardinal(UInt(4))))
                } catch {
                }
            }
        }

        @Test
        func `An ordering from its permutation`() {
            let permutation = [2, 0, 1]
            // CEILING: the position of each index.
            Self.record("Sparse.Ordering.init(permutation:)", expected: 1) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try Sparse.Ordering(permutation: permutation))
                } catch {
                }
            }
        }

        @Test
        func `A nested dissection ordering`() {
            guard let matrix = Self.tridiagonal() else { return }
            // CEILING: the adjacency, the work arrays of each part, and the permutation with its position.
            Self.record("Sparse.Ordering.dissection(of:leaf:)", expected: 16) {
                Benchmark.consume(Sparse.Ordering.dissection(of: matrix.pattern, leaf: Cardinal(UInt(2))))
            }
        }

        @Test
        func `The stored count of a pattern`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Pattern.count", expected: 0) { Benchmark.consume(matrix.pattern.count) }
        }

        @Test
        func `The order of a pattern`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Pattern.order", expected: 0) { Benchmark.consume(matrix.pattern.order) }
        }

        @Test
        func `The columns of a row of a pattern`() {
            guard let matrix = Self.tridiagonal() else { return }
            Self.record("Sparse.Pattern.columns(in:)", expected: 0) {
                Benchmark.consume(matrix.pattern.columns(in: Ordinal(UInt(1))))
            }
        }

        @Test
        func `An elimination with its own ordering`() {
            guard let matrix = Self.tridiagonal() else { return }
            // CEILING: the dissection ordering (10 for a pattern below its leaf), then the seven arrays of the elimination.
            Self.record("Sparse.Elimination.init(_:)", expected: 17) { Benchmark.consume(Sparse.Elimination(matrix.pattern)) }
        }

        @Test
        func `An elimination with a given ordering`() throws {
            guard let matrix = Self.tridiagonal() else { return }
            let ordering = try Sparse.Ordering.natural(order: Cardinal(UInt(4)))
            // CEILING: four arrays it keeps and three of work: the placed entries, their counts and the nodes.
            Self.record("Sparse.Elimination.init(_:ordering:)", expected: 7) {
                do throws(Sparse.Error) {
                    Benchmark.consume(try Sparse.Elimination(matrix.pattern, ordering: ordering))
                } catch {
                }
            }
        }

        @Test
        func `The fill count of an elimination`() {
            guard let matrix = Self.tridiagonal() else { return }
            let elimination = Sparse.Elimination(matrix.pattern)
            Self.record("Sparse.Elimination.count", expected: 0) { Benchmark.consume(elimination.count) }
        }
    }
#endif
