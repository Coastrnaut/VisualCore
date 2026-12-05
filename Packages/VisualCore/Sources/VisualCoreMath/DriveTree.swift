// DriveTree — feature R03-G06-01 T-R03G0601-004 (FR-R03G0601-012; contract
// specs/r03-g06-01-domain-rules-normalized-action-cont/contracts/gradient-locksmith-core.md). The chain walk that
// Moonlit Mechanism wrote for its gear train, shared and game-free (owner reuse ruling 2026-12-03): a forest of at
// most 64 nodes in which every node is a root or follows one parent with a smaller index through a link sign ±1
// (roots +1). It gives each node's root, depth and sign relative to its root (the product of the link signs), the
// followers of a node (ascending) and the offsets after a node turns, each reduced modulo its own ring size. Exact
// integer arithmetic only; standard library only (no Foundation). Pure, deterministic, value semantics.

/// A forest of nodes 0 ..< ``count``: node i is a root (`parents[i] == nil`) or follows the parent `parents[i]` in
/// 0 ..< i through the link sign `signs[i]` (+1 turns with the parent, −1 against it); every root has sign +1.
///
/// Range: 0 … ``maxNodes`` nodes (checked by the failable initializer). Because every parent has a smaller index, the
/// links never form a cycle and every chain ends at a root within ``count`` − 1 links. Node arguments outside
/// 0 ..< ``count`` are a precondition failure for ``root(of:)``, ``depth(of:)`` and ``sign(of:)``, give an empty
/// result from ``followers(of:)`` and leave the offsets unchanged in ``turned(_:node:by:moduli:)``. Every query is
/// exact integer arithmetic and deterministic.
public struct DriveTree: Sendable, Hashable {
    /// The largest number of nodes a tree may hold: 64.
    public static let maxNodes: Int = 64

    /// The parent of each node: `parents[i]` in 0 ..< i, or nil for a root. Length ``count``.
    public let parents: [Int?]
    /// The link sign of each node, +1 or −1; +1 for every root. Length ``count``.
    public let signs: [Int]

    /// A tree with the given parents and link signs, or nil when the counts differ, there are more than ``maxNodes``
    /// nodes, a parent lies outside 0 ..< its own index (negative, equal or larger), a sign is not ±1, or a root has a
    /// sign other than +1.
    ///
    /// Zero nodes are accepted (an empty forest). Any `Int` values are accepted without trapping. Deterministic;
    /// cost O(count).
    public init?(parents: [Int?], signs: [Int]) {
        guard parents.count == signs.count, parents.count <= Self.maxNodes else { return nil }
        for index in 0 ..< parents.count {
            let sign: Int = signs[index]
            guard sign == 1 || sign == -1 else { return nil }
            if let parent: Int = parents[index] {
                guard parent >= 0, parent < index else { return nil }
            } else {
                guard sign == 1 else { return nil }
            }
        }
        self.parents = parents
        self.signs = signs
    }

    /// The number of nodes, 0 … ``maxNodes``. Cost: O(1).
    public var count: Int { parents.count }

    /// The root at the end of `node`'s chain: `node` itself for a root, otherwise the root reached by following the
    /// parents. The result lies in 0 ... node.
    ///
    /// Precondition: 0 ≤ node < ``count``. Deterministic; cost O(depth).
    public func root(of node: Int) -> Int {
        precondition(node >= 0 && node < count, "node \(node) outside a tree of \(count) nodes")
        var current: Int = node
        while let parent: Int = parents[current] { current = parent }
        return current
    }

    /// The number of links from `node` to its root, 0 … ``count`` − 1; 0 for a root.
    ///
    /// Precondition: 0 ≤ node < ``count``. Deterministic; cost O(depth).
    public func depth(of node: Int) -> Int {
        precondition(node >= 0 && node < count, "node \(node) outside a tree of \(count) nodes")
        var steps: Int = 0
        var current: Int = node
        while let parent: Int = parents[current] {
            steps += 1
            current = parent
        }
        return steps
    }

    /// The sign of `node` relative to its root: the product of the link signs along the chain from `node` up to (and
    /// excluding) the root, +1 or −1; +1 for a root.
    ///
    /// With every link sign −1 this is +1 at an even depth and −1 at an odd one. Precondition: 0 ≤ node < ``count``.
    /// Deterministic; cost O(depth).
    public func sign(of node: Int) -> Int {
        precondition(node >= 0 && node < count, "node \(node) outside a tree of \(count) nodes")
        var product: Int = 1
        var current: Int = node
        while let parent: Int = parents[current] {
            product *= signs[current]
            current = parent
        }
        return product
    }

    /// Every node whose chain to its root passes through `node`, `node` itself excluded, in ascending order; empty
    /// for a node without followers and for any `node` outside 0 ..< ``count``.
    ///
    /// Every follower has an index larger than `node`. Any `Int` is accepted. Deterministic; cost O(count), one
    /// scratch array (within the contract's O(count · depth)).
    public func followers(of node: Int) -> [Int] {
        guard node >= 0, node < count else { return [] }
        var inside: [Bool] = Array(repeating: false, count: count)
        inside[node] = true
        var result: [Int] = []
        for index in (node + 1) ..< count {
            if let parent: Int = parents[index], inside[parent] {
                inside[index] = true
                result.append(index)
            }
        }
        return result
    }

    /// The offsets after `node` turns by `turns` steps: `node` moves by `turns`, each follower f by
    /// sign(f) · sign(node) · turns (its sign relative to `node`), each moved entry reduced into 0 ..< moduli[i];
    /// every other entry is returned unchanged (not reduced). A `node` outside 0 ..< ``count`` returns `offsets`
    /// unchanged.
    ///
    /// Preconditions: `offsets.count` == `moduli.count` == ``count`` and every modulus ≥ 1. Any `Int` offsets and
    /// turns are accepted without overflow (each is reduced modulo the ring size before it is added, so the contract's
    /// bound |turns| < Int.max / 2 is met with room to spare). Deterministic; cost O(count · depth).
    public func turned(_ offsets: [Int], node: Int, by turns: Int, moduli: [Int]) -> [Int] {
        precondition(offsets.count == count && moduli.count == count, "offsets and moduli need one entry per node")
        for modulus in moduli { precondition(modulus >= 1, "every modulus is at least 1") }
        guard node >= 0, node < count else { return offsets }
        let base: Int = sign(of: node)
        var result: [Int] = offsets
        result[node] = Self.shifted(offsets[node], by: turns, negated: false, modulus: moduli[node])
        for follower in followers(of: node) {
            let negated: Bool = sign(of: follower) * base < 0
            result[follower] = Self.shifted(offsets[follower], by: turns, negated: negated, modulus: moduli[follower])
        }
        return result
    }

    /// `value` modulo `modulus` with a non-negative remainder, 0 ..< modulus; `modulus` ≥ 1. Cost: O(1).
    private static func residue(_ value: Int, _ modulus: Int) -> Int {
        let remainder: Int = value % modulus
        return remainder < 0 ? remainder + modulus : remainder
    }

    /// (value ± turns) mod modulus in 0 ..< modulus, computed on residues so no intermediate value overflows for any
    /// `Int` inputs; `modulus` ≥ 1. Cost: O(1).
    private static func shifted(_ value: Int, by turns: Int, negated: Bool, modulus: Int) -> Int {
        let start: Int = residue(value, modulus)
        var step: Int = residue(turns, modulus)
        if negated, step != 0 { step = modulus - step }
        let room: Int = modulus - step
        return start >= room ? start - room : start + step
    }
}
