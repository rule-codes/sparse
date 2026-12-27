public enum Sparse {}

extension Sparse {
    @inlinable
    internal static func ranges(of counts: some Swift.Sequence<Int>) -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        ranges.reserveCapacity(counts.underestimatedCount)
        var lower = 0
        for count in counts {
            let upper = lower + count
            ranges.append(lower..<upper)
            lower = upper
        }
        return ranges
    }

    @inlinable
    internal static func grouped<Item>(
        _ items: [Item],
        count: Int,
        by key: (Item) -> Int
    ) -> (items: [Item], ranges: [Range<Int>]) {
        var next = [Int](repeating: 0, count: count)
        for item in items { _ = Self.take(&next, key(item)) }
        let ranges = Self.ranges(of: next)
        for (index, range) in ranges.enumerated() { next[index] = range.lowerBound }
        var grouped = items
        for item in items { grouped[Self.take(&next, key(item))] = item }
        return (grouped, ranges)
    }

    @inlinable
    internal static func take(_ next: inout [Int], _ key: Int) -> Int {
        let slot = next[key]
        next[key] = slot + 1
        return slot
    }
}
