extension Sparse {
    public struct Ordering: Hashable, Sendable {
        public let permutation: [Int]
        public let position: [Int]
    }
}

extension Sparse.Ordering {
    public init(permutation: [Int]) throws(Sparse.Error) {
        var position = [Int](repeating: -1, count: permutation.count)
        for (index, original) in permutation.enumerated() {
            guard original >= 0, original < position.count, position[original] < 0 else { throw .permutation }
            position[original] = index
        }
        self.init(permutation: permutation, position: position)
    }

    public static func natural(order: Cardinal) throws(Sparse.Error) -> Self {
        guard let order = Int(exactly: order) else { throw .order }
        let permutation = Array(0..<order)
        return Self(permutation: permutation, position: permutation)
    }

    public static func dissection(of pattern: Sparse.Pattern, leaf: Cardinal = 48) -> Self {
        var dissection = Dissection(pattern: pattern, leaf: leaf)
        return dissection.ordering()
    }
}
