// DriveTreeTests — feature R03-G06-01 T-R03G0601-003 (FR-R03G0601-012; SC-R03G0601-008).
// On every forest of 1 … 6 nodes (every parent among the smaller indices or none) and every link-sign pattern (roots
// +1), root(of:), depth(of:), sign(of:) and followers(of:) equal a brute-force chain walk, and
// turned(_:node:by:moduli:) equals moving the node by t and each follower f by sign(f) · sign(node) · t modulo its own
// ring size (others unchanged) for t in −13 … 13 with moduli 1 … 12 chosen deterministically. The initializer refuses
// unequal counts, more than 64 nodes, bad parents, bad signs and negative roots; out-of-range nodes give an empty or
// unchanged result; huge turns do not overflow; and Moonlit Mechanism's direction rule, copied here as a literal
// reference, equals sign(of:) of a tree whose every link sign is −1. Explicit types, plain loops, fixed values, one
// tally per test.
import Testing
@testable import VisualCoreMath

@Suite struct DriveTreeTests {
    /// Counts mismatches and keeps the first description, so a loop of millions of checks records one expectation.
    private struct Tally {
        var failures: Int = 0
        var first: String = ""

        mutating func check(_ condition: Bool, _ description: @autoclosure () -> String) {
            guard !condition else { return }
            if failures == 0 { first = description() }
            failures += 1
        }
    }

    /// A brute-force chain walk: the nodes from `node` up to its root, `node` first and the root last.
    private static func chain(_ parents: [Int?], _ node: Int) -> [Int] {
        var result: [Int] = [node]
        var current: Int = node
        while let parent: Int = parents[current] {
            result.append(parent)
            current = parent
        }
        return result
    }

    /// The product of the link signs of every chain node except the root.
    private static func chainSign(_ parents: [Int?], _ signs: [Int], _ node: Int) -> Int {
        let walk: [Int] = chain(parents, node)
        var product: Int = 1
        for step in 0 ..< walk.count - 1 { product *= signs[walk[step]] }
        return product
    }

    /// `value` mod `modulus` in 0 ..< modulus for small values.
    private static func mod(_ value: Int, _ modulus: Int) -> Int {
        ((value % modulus) + modulus) % modulus
    }

    /// `MoonlitMechanismTrain.distance(_:_:)` as committed (R02-G14), with the gears' parents as the argument.
    private static func moonlitDistance(_ parents: [Int?], _ index: Int) -> Int {
        var steps: Int = 0
        var current: Int = index
        while let parent = parents[current] {
            steps += 1
            current = parent
        }
        return steps
    }

    /// `MoonlitMechanismTrain.direction(_:_:)` as committed (R02-G14): +1 at an even distance, −1 at an odd one.
    private static func moonlitDirection(_ parents: [Int?], _ index: Int) -> Int {
        moonlitDistance(parents, index) % 2 == 0 ? 1 : -1
    }

    /// Every parent array of `count` nodes: node i takes nil or one of 0 ..< i (count! arrays, mixed radix order).
    private static func forests(_ count: Int) -> [[Int?]] {
        var result: [[Int?]] = []
        var digits: [Int] = Array(repeating: 0, count: count)   // digit i in 0 … i: 0 = root, k = parent k − 1
        while true {
            var parents: [Int?] = []
            for index in 0 ..< count { parents.append(digits[index] == 0 ? nil : digits[index] - 1) }
            result.append(parents)
            var position: Int = count - 1
            while position >= 0 {
                if digits[position] < position {
                    digits[position] += 1
                    break
                }
                digits[position] = 0
                position -= 1
            }
            if position < 0 { return result }
        }
    }

    /// Every sign pattern of `parents` with every root +1 (one bit per node; masks touching a root are skipped).
    private static func signPatterns(_ parents: [Int?]) -> [[Int]] {
        var result: [[Int]] = []
        for mask in 0 ..< (1 << parents.count) {
            var signs: [Int] = []
            var valid: Bool = true
            for index in 0 ..< parents.count {
                let negative: Bool = mask & (1 << index) != 0
                if negative && parents[index] == nil { valid = false }
                signs.append(negative ? -1 : 1)
            }
            if valid { result.append(signs) }
        }
        return result
    }

    @Test func forestEnumerationIsComplete() {
        let expected: [Int] = [1, 2, 6, 24, 120, 720]
        for count in 1...6 {
            let all: [[Int?]] = Self.forests(count)
            #expect(all.count == expected[count - 1], "\(count) nodes")
            var distinct: Set<[Int]> = []
            for parents in all {
                var encoded: [Int] = []
                for parent in parents { encoded.append(parent ?? -1) }
                distinct.insert(encoded)
            }
            #expect(distinct.count == all.count, "\(count) nodes distinct")
        }
    }

    @Test func queriesMatchChainWalk() {
        var tally: Tally = Tally()
        var trees: Int = 0
        for count in 1...6 {
            for parents in Self.forests(count) {
                for signs in Self.signPatterns(parents) {
                    guard let tree: DriveTree = DriveTree(parents: parents, signs: signs) else {
                        tally.check(false, "refused \(parents) \(signs)")
                        continue
                    }
                    trees += 1
                    tally.check(tree.count == count && tree.parents == parents && tree.signs == signs, "fields")
                    for node in 0 ..< count {
                        let walk: [Int] = Self.chain(parents, node)
                        let label: String = "\(parents) \(signs) node \(node)"
                        tally.check(tree.root(of: node) == walk[walk.count - 1], "root \(label)")
                        tally.check(tree.depth(of: node) == walk.count - 1, "depth \(label)")
                        tally.check(tree.sign(of: node) == Self.chainSign(parents, signs, node), "sign \(label)")
                        var expected: [Int] = []
                        for other in 0 ..< count where other != node && Self.chain(parents, other).contains(node) {
                            expected.append(other)
                        }
                        tally.check(tree.followers(of: node) == expected, "followers \(label)")
                    }
                }
            }
        }
        // Σ over forests of 2^(non-root nodes): 3, 15, 105, 945, 10,395 trees for 2 … 6 nodes, 1 for one node.
        #expect(trees == 1 + 3 + 15 + 105 + 945 + 10_395)
        #expect(tally.failures == 0, "\(tally.failures) mismatches, first: \(tally.first)")
    }

    @Test func turnedMatchesReference() {
        var tally: Tally = Tally()
        var serial: Int = 0
        for count in 1...6 {
            for parents in Self.forests(count) {
                for signs in Self.signPatterns(parents) {
                    guard let tree: DriveTree = DriveTree(parents: parents, signs: signs) else { continue }
                    serial += 1
                    var moduli: [Int] = []
                    var offsets: [Int] = []
                    for index in 0 ..< count {
                        let modulus: Int = (serial + 5 * index) % 12 + 1
                        moduli.append(modulus)
                        offsets.append((serial * 3 + 7 * index) % modulus)
                    }
                    var relative: [[Int]] = []   // relative[node][i]: 0 when i does not move, else its ± factor
                    for node in 0 ..< count {
                        var row: [Int] = []
                        let nodeSign: Int = Self.chainSign(parents, signs, node)
                        for other in 0 ..< count {
                            if other == node {
                                row.append(1)
                            } else if Self.chain(parents, other).contains(node) {
                                row.append(Self.chainSign(parents, signs, other) * nodeSign)
                            } else {
                                row.append(0)
                            }
                        }
                        relative.append(row)
                    }
                    for node in 0 ..< count {
                        for turns in -13...13 {
                            var expected: [Int] = offsets
                            for index in 0 ..< count where relative[node][index] != 0 {
                                expected[index] = Self.mod(offsets[index] + relative[node][index] * turns,
                                                           moduli[index])
                            }
                            let actual: [Int] = tree.turned(offsets, node: node, by: turns, moduli: moduli)
                            tally.check(actual == expected, "\(parents) \(signs) node \(node) t \(turns) \(moduli)")
                        }
                    }
                }
            }
        }
        #expect(tally.failures == 0, "\(tally.failures) mismatches, first: \(tally.first)")
    }

    @Test func turnedLeavesUnmovedOffsetsUnreducedAndReducesMovedOnes() throws {
        // 0 ← 1 (−1) ← 2 (+1); 3 a root; 4 follows 3 with −1.
        let tree: DriveTree = try #require(DriveTree(parents: [nil, 0, 1, nil, 3], signs: [1, -1, 1, 1, -1]))
        let moduli: [Int] = [5, 7, 3, 4, 6]
        let offsets: [Int] = [-12, 40, -1, 99, -7]
        #expect(tree.turned(offsets, node: 1, by: 2, moduli: moduli) == [-12, 0, 1, 99, -7])
        #expect(tree.turned(offsets, node: 0, by: 1, moduli: moduli) == [4, 4, 1, 99, -7])
        #expect(tree.turned(offsets, node: 3, by: -1, moduli: moduli) == [-12, 40, -1, 2, 0])
        #expect(tree.turned(offsets, node: 4, by: 0, moduli: moduli) == [-12, 40, -1, 99, 5])
    }

    @Test func hugeTurnsAndOffsetsDoNotOverflow() throws {
        let tree: DriveTree = try #require(DriveTree(parents: [nil, 0, 1, 1], signs: [1, -1, -1, 1]))
        let moduli: [Int] = [12, 7, 1, 11]
        let offsets: [Int] = [Int.max, Int.min, 5, -3]
        let half: Int = Int.max / 2 - 1
        let turnsList: [Int] = [half, -half, Int.max, Int.min, Int.min + 1, Int.max - 1]
        for turns in turnsList {
            for node in 0 ..< tree.count {
                var expected: [Int] = offsets
                for index in 0 ..< tree.count where index == node || tree.followers(of: node).contains(index) {
                    let factor: Int = tree.sign(of: index) * tree.sign(of: node)
                    let modulus: Int = moduli[index]
                    // Both terms are reduced first, so the sum stays small.
                    expected[index] = Self.mod(offsets[index] % modulus + factor * (turns % modulus), modulus)
                }
                #expect(tree.turned(offsets, node: node, by: turns, moduli: moduli) == expected, "t \(turns) \(node)")
            }
        }
        let wide: DriveTree = try #require(DriveTree(parents: [nil, 0], signs: [1, -1]))
        let big: Int = Int.max
        let turned: [Int] = wide.turned([big - 1, 0], node: 0, by: big - 2, moduli: [big, big])
        // (Int.max − 1) + (Int.max − 2) ≡ Int.max − 3; the follower turns back: −(Int.max − 2) ≡ 2.
        #expect(turned == [big - 3, 2])
    }

    @Test func refusals() {
        #expect(DriveTree(parents: [nil, 0], signs: [1]) == nil)
        #expect(DriveTree(parents: [nil], signs: [1, 1]) == nil)
        #expect(DriveTree(parents: [nil, 0], signs: [1, 1]) != nil)
        // A parent equal to or above its index, negative or extreme.
        #expect(DriveTree(parents: [0], signs: [1]) == nil)
        #expect(DriveTree(parents: [nil, 1], signs: [1, 1]) == nil)
        #expect(DriveTree(parents: [nil, 2, nil], signs: [1, 1, 1]) == nil)
        #expect(DriveTree(parents: [nil, -1], signs: [1, 1]) == nil)
        #expect(DriveTree(parents: [nil, Int.min], signs: [1, 1]) == nil)
        #expect(DriveTree(parents: [nil, Int.max], signs: [1, 1]) == nil)
        // A sign other than ±1, on a root or a follower.
        let badSigns: [Int] = [0, 2, -2, Int.max, Int.min]
        for bad in badSigns {
            #expect(DriveTree(parents: [nil, 0], signs: [1, bad]) == nil, "follower sign \(bad)")
            #expect(DriveTree(parents: [nil, 0], signs: [bad, 1]) == nil, "root sign \(bad)")
        }
        // A root with sign −1, first or later.
        #expect(DriveTree(parents: [nil], signs: [-1]) == nil)
        #expect(DriveTree(parents: [nil, 0, nil], signs: [1, -1, -1]) == nil)
        // At most 64 nodes.
        #expect(DriveTree.maxNodes == 64)
        let roots: [Int?] = Array(repeating: nil, count: 65)
        let plus: [Int] = Array(repeating: 1, count: 65)
        #expect(DriveTree(parents: Array(roots.prefix(64)), signs: Array(plus.prefix(64))) != nil)
        #expect(DriveTree(parents: roots, signs: plus) == nil)
    }

    @Test func longestChain() throws {
        var parents: [Int?] = [nil]
        var signs: [Int] = [1]
        for index in 1 ..< DriveTree.maxNodes {
            parents.append(index - 1)
            signs.append(-1)
        }
        let tree: DriveTree = try #require(DriveTree(parents: parents, signs: signs))
        #expect(tree.count == 64)
        #expect(tree.root(of: 63) == 0 && tree.depth(of: 63) == 63 && tree.sign(of: 63) == -1)
        #expect(tree.depth(of: 62) == 62 && tree.sign(of: 62) == 1)
        #expect(tree.followers(of: 0) == Array(1 ..< 64))
        #expect(tree.followers(of: 63).isEmpty)
    }

    @Test func outOfRangeNodes() throws {
        let tree: DriveTree = try #require(DriveTree(parents: [nil, 0, 0], signs: [1, -1, 1]))
        let offsets: [Int] = [3, -4, 17]
        let moduli: [Int] = [5, 5, 5]
        let outside: [Int] = [-1, 3, 4, Int.max, Int.min]
        for node in outside {
            #expect(tree.followers(of: node).isEmpty, "\(node)")
            #expect(tree.turned(offsets, node: node, by: 2, moduli: moduli) == offsets, "\(node)")
        }
        let empty: DriveTree = try #require(DriveTree(parents: [], signs: []))
        #expect(empty.count == 0)
        #expect(empty.followers(of: 0).isEmpty)
        #expect(empty.turned([], node: 0, by: 1, moduli: []) == [])
    }

    @Test func moonlitDirectionRuleIsAllNegativeSign() {
        var tally: Tally = Tally()
        for count in 1...6 {
            for parents in Self.forests(count) {
                var signs: [Int] = []
                for parent in parents { signs.append(parent == nil ? 1 : -1) }
                guard let tree: DriveTree = DriveTree(parents: parents, signs: signs) else {
                    tally.check(false, "refused \(parents)")
                    continue
                }
                for node in 0 ..< count {
                    tally.check(tree.sign(of: node) == Self.moonlitDirection(parents, node), "sign \(parents) \(node)")
                    tally.check(tree.depth(of: node) == Self.moonlitDistance(parents, node), "depth \(parents) \(node)")
                }
            }
        }
        #expect(tally.failures == 0, "\(tally.failures) mismatches, first: \(tally.first)")
    }

    @Test func valueSemantics() throws {
        let first: DriveTree = try #require(DriveTree(parents: [nil, 0], signs: [1, -1]))
        let same: DriveTree = try #require(DriveTree(parents: [nil, 0], signs: [1, -1]))
        let other: DriveTree = try #require(DriveTree(parents: [nil, 0], signs: [1, 1]))
        #expect(first == same && first.hashValue == same.hashValue)
        #expect(first != other)
        #expect(Set([first, same, other]).count == 2)
    }
}
