extension Sparse {
    public struct Inertia: Hashable, Sendable {
        public let negative: Int
        public let positive: Int

        @usableFromInline
        internal init(negative: Int, positive: Int) {
            self.negative = negative
            self.positive = positive
        }
    }
}
