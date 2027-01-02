extension Sparse.Ordering {
    internal struct Dissection {
        let neighbours: [(vertex: Int, neighbour: Int)]
        let ranges: [Range<Int>]
        let leaf: Cardinal
        var piece: [Int]
        var level: [Int]
        var descending: [Int] = []
        var queue: [(vertex: Int, level: Int)] = []
        var work: [[Int]]
        var stamp = 0

        init(pattern: Sparse.Pattern, leaf: Cardinal) {
            (neighbours, ranges) = pattern.adjacency()
            self.leaf = leaf
            piece = [Int](repeating: 0, count: pattern.order)
            level = piece
            work = [Array(piece.indices)]
            descending.reserveCapacity(pattern.order)
            queue.reserveCapacity(pattern.order)
        }
    }
}

extension Sparse.Ordering.Dissection {
    mutating func ordering() -> Sparse.Ordering {
        while let vertices = work.popLast() {
            guard let root = vertices.first else { continue }
            let label = mark(vertices)
            let depth = search(from: root, label: label)
            if queue.count < vertices.count {
                split(vertices, label: label)
            } else if Cardinal(counting: queue) <= leaf {
                descending.append(contentsOf: queue.lazy.map({ $0.vertex }))
            } else {
                separate(from: root, depth: depth, label: label)
            }
        }
        descending.reverse()
        for (index, original) in descending.enumerated() { level[original] = index }
        return Sparse.Ordering(permutation: descending, position: level)
    }

    mutating func mark(_ vertices: [Int]) -> Int {
        stamp += 1
        for vertex in vertices { piece[vertex] = stamp }
        return stamp
    }

    mutating func split(_ vertices: [Int], label: Int) {
        for vertex in vertices where piece[vertex] == label {
            _ = search(from: vertex, label: label)
            var component: [Int] = []
            component.reserveCapacity(queue.count)
            component.append(contentsOf: queue.lazy.map({ $0.vertex }))
            _ = mark(component)
            work.append(component)
        }
    }

    mutating func search(from root: Int, label: Int) -> Int {
        stamp += 1
        queue.removeAll(keepingCapacity: true)
        visit(root, at: 0)
        var depth = 0
        var head = 0
        while head < queue.count {
            let vertex: Int
            (vertex, depth) = queue[head]
            head += 1
            for (_, neighbour) in adjacent(to: vertex) where piece[neighbour] == label {
                visit(neighbour, at: depth + 1)
            }
        }
        for (vertex, _) in queue { piece[vertex] = label }
        return depth
    }

    mutating func visit(_ vertex: Int, at depth: Int) {
        piece[vertex] = stamp
        level[vertex] = depth
        queue.append((vertex, depth))
    }

    func adjacent(to vertex: Int) -> ArraySlice<(vertex: Int, neighbour: Int)> {
        neighbours[ranges[vertex]]
    }

    mutating func separate(from start: Int, depth initial: Int, label: Int) {
        var root = start
        var depth = initial
        var round = 0
        while round < 8 {
            var candidate = root
            var least = Int.max
            for (vertex, level) in queue.reversed() {
                guard level == depth else { break }
                let degree = adjacent(to: vertex).count
                if degree < least {
                    least = degree
                    candidate = vertex
                }
            }
            let reach = search(from: candidate, label: label)
            if reach <= depth {
                depth = search(from: root, label: label)
                break
            }
            root = candidate
            depth = reach
            round += 1
        }
        guard depth >= 2 else {
            descending.append(contentsOf: queue.lazy.map({ $0.vertex }))
            return
        }
        cut(at: middle(depth: depth), label: label)
    }

    func middle(depth: Int) -> Int {
        let count = queue.count
        let margin = 3 * (count / 10) + (3 * (count % 10) + 9) / 10
        var sizes = [Int](repeating: 0, count: depth + 1)
        for (_, level) in queue { _ = Sparse.take(&sizes, level) }
        var chosen: Int?
        var middle: Int?
        var least = Int.max
        var after = 0
        for (candidate, size) in sizes.enumerated() {
            let before = after
            after += size
            let rest = count - after
            guard candidate > 0, candidate < depth else { continue }
            if middle == nil && after >= rest { middle = candidate }
            if before >= margin && rest >= margin && size < least {
                least = size
                chosen = candidate
            }
        }
        return chosen ?? middle ?? depth / 2
    }

    mutating func cut(at middle: Int, label: Int) {
        var near: [Int] = []
        var far: [Int] = []
        var cut: [Int] = []
        for (vertex, depth) in queue {
            if depth > middle {
                far.append(vertex)
            } else if depth == middle
                && adjacent(to: vertex).contains(where: { piece[$0.neighbour] == label && level[$0.neighbour] > middle })
            {
                cut.append(vertex)
            } else {
                near.append(vertex)
            }
        }
        descending.append(contentsOf: cut.reversed())
        work.append(near)
        work.append(far)
    }
}
