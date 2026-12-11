extension Sparse {
    public struct Ordering: Hashable, Sendable {
        public let permutation: [Int]
        public let position: [Int]

        @usableFromInline
        internal init(permutation: [Int]) {
            var position = [Int](repeating: 0, count: permutation.count)
            for (index, original) in permutation.enumerated() { position[original] = index }
            self.permutation = permutation
            self.position = position
        }
    }
}

extension Sparse.Ordering {
    @inlinable
    public static func natural(order: Cardinal) -> Self {
        Self(permutation: Array(0..<Int(bitPattern: order)))
    }

    public static func dissection(of pattern: Sparse.Pattern, leaf: Cardinal = 48) -> Self {
        var dissection = Dissection(pattern: pattern, leaf: Swift.max(Int(bitPattern: leaf), 1))
        return dissection.ordering()
    }
}
