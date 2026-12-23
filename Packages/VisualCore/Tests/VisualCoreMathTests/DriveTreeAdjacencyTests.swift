// DriveTreeAdjacencyTests — feature R03-G16-01 T-R03G1601-004 (contract
// specs/r03-g16-01-domain-rules-normalized-action-cont/contracts/color-vaults-core.md, section "VisualCoreMath";
// research S2). The shared adjacency pairs against a plain enumeration written here (every parent–child pair and every
// pair with the same non-nil parent, lower first, sorted): the certified fixture's tree, a single node, a chain of 4,
// a 12-node tree with children 3, 3, 3 and 2 (21 pairs), a forest of two roots, and 100 random forests of 1 … 20
// nodes from a fixed linear congruential sequence (seed 1); flipping the link signs does not change the pairs. The
// tuples are mapped to [[lower, higher]] before comparing. Explicit types and plain loops (CI type-check rule).
import Testing
import VisualCoreMath

@Suite struct DriveTreeAdjacencyTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Reference pairs: every i < j with parents[j] == i, or parents[i] == parents[j] and both non-nil.
    private static func reference(_ parents: [Int?]) -> [[Int]] {
        var result: [[Int]] = []
        for lower in 0..<parents.count {
            for higher in parents.indices where higher > lower {
                var touching: Bool = parents[higher] == lower
                if let shared: Int = parents[lower], parents[higher] == shared { touching = true }
                if touching { result.append([lower, higher]) }
            }
        }
        return result
    }

    /// The pairs of `tree` as [[lower, higher]].
    private static func listed(_ tree: DriveTree) -> [[Int]] {
        var result: [[Int]] = []
        for pair in tree.adjacentPairs() {
            result.append([pair.lower, pair.higher])
        }
        return result
    }

    /// A tree with every root at sign +1 and every other node at `linkSign`.
    private static func tree(_ parents: [Int?], linkSign: Int = 1) throws -> DriveTree {
        var signs: [Int] = []
        for parent in parents {
            signs.append(parent == nil ? 1 : linkSign)
        }
        return try #require(DriveTree(parents: parents, signs: signs))
    }

    @Test func certifiedFixtureTreeGivesTheTenWalls() throws {
        let parents: [Int?] = [nil, 0, 0, 1, 3, 3, 3]
        let expected: [[Int]] = [[0, 1], [0, 2], [1, 2], [1, 3], [3, 4], [3, 5], [3, 6], [4, 5], [4, 6], [5, 6]]
        let tree: DriveTree = try Self.tree(parents)
        #expect(Self.listed(tree) == expected)
        #expect(Self.reference(parents) == expected)
    }

    @Test func smallShapes() throws {
        let empty: DriveTree = try Self.tree([])
        #expect(Self.listed(empty).isEmpty)
        let single: DriveTree = try Self.tree([nil])
        #expect(Self.listed(single).isEmpty)
        let chain: DriveTree = try Self.tree([nil, 0, 1, 2])
        #expect(Self.listed(chain) == [[0, 1], [1, 2], [2, 3]])
        let chainFlipped: DriveTree = try Self.tree([nil, 0, 1, 2], linkSign: -1)
        #expect(Self.listed(chainFlipped) == [[0, 1], [1, 2], [2, 3]])
        let forest: DriveTree = try Self.tree([nil, 0, nil, 2])
        #expect(Self.listed(forest) == [[0, 1], [2, 3]])
        let roots: DriveTree = try Self.tree([nil, nil, nil])
        #expect(Self.listed(roots).isEmpty)
    }

    @Test func twelveNodeTreeHasTwentyOnePairs() throws {
        let parents: [Int?] = [nil, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3]
        let tree: DriveTree = try Self.tree(parents)
        let pairs: [[Int]] = Self.listed(tree)
        #expect(pairs.count == 21)
        #expect(pairs == Self.reference(parents))
    }

    @Test func randomForestsMatchTheReferenceWhateverTheSigns() throws {
        var state: UInt64 = 1
        var totalPairs: Int = 0
        var totalRoots: Int = 0
        for round in 0..<100 {
            let count: Int = 1 + Self.draw(&state, below: 20)
            var parents: [Int?] = []
            var signs: [Int] = []
            for node in 0..<count {
                let value: Int = Self.draw(&state, below: node + 1)
                if value == node {
                    parents.append(nil)
                    signs.append(1)
                    totalRoots += 1
                } else {
                    parents.append(value)
                    signs.append(Self.draw(&state, below: 2) == 0 ? 1 : -1)
                }
            }
            let tree: DriveTree = try #require(DriveTree(parents: parents, signs: signs))
            let expected: [[Int]] = Self.reference(parents)
            #expect(Self.listed(tree) == expected, "round \(round)")
            var flipped: [Int] = []
            for node in 0..<count {
                flipped.append(parents[node] == nil ? 1 : -signs[node])
            }
            let other: DriveTree = try #require(DriveTree(parents: parents, signs: flipped))
            #expect(Self.listed(other) == expected, "round \(round) flipped")
            totalPairs += expected.count
        }
        #expect(totalPairs == 1_187)
        #expect(totalRoots == 271)
    }
}
