// BinaryBlockSearch — feature R03-G20-02 T-R03G2002-006 (agent B) (FR-R03G2002-001, FR-R03G2002-013; research S2,
// S3; contracts/solver.md §VisualCoreSimulation). The cheapest solution of a board of on/off entries grouped into
// equal blocks (a block per freely scheduled part, a slot per step of its loop), lifted from the search glue of
// Pendulum Timeglass (R03-G19-02) so Time-Lock Labyrinth (R03-G20-02) and Pendulum Timeglass share one step.
//
// The board is `blocks` blocks of `blockSize` entries, each 0 or 1, read block by block (entry e is slot
// e % blockSize of block e / blockSize). The search is ``CheapestDialSearch`` over two-position lines (sizes 2, no
// wrap) with the caller's constraint closure, unchanged; this type only checks the shape, and turns each single move
// of the kept best into a ``BlockToggle``. It holds no rule of its own and no game word. Integers only; no clock, no
// random source.

/// One toggle of a block board: the entry at `slot` of block `block` goes from 0 to 1 (`opens`) or from 1 to 0.
///
/// Range: `block` 0 ..< blocks and `slot` 0 ..< blockSize when produced by ``BinaryBlockSearch``; any values when
/// built directly. Cost: O(1). Deterministic.
public struct BlockToggle: Sendable, Hashable {
    /// The block of the entry, entry / blockSize.
    public let block: Int
    /// The slot of the entry inside its block, entry % blockSize.
    public let slot: Int
    /// True for 0 → 1 (a step of delta +1), false for 1 → 0 (delta −1).
    public let opens: Bool

    /// Stores the parts as given; nothing is checked. O(1).
    public init(block: Int, slot: Int, opens: Bool) {
        self.block = block
        self.slot = slot
        self.opens = opens
    }
}

/// What a ``BinaryBlockSearch`` run found: the shared search's outcome unchanged and its moves as block toggles.
///
/// Not `Equatable`, as ``CheapestDialOutcome`` is not. Cost: O(1) to read. Deterministic for a deterministic
/// constraint closure.
public struct BinaryBlockOutcome: Sendable {
    /// The outcome of ``CheapestDialSearch/run(sizes:start:wraps:budget:keepLimit:violated:)`` over the entries,
    /// unchanged: the search (work, finished, solution count, certificate), the kept best, its cost, its changed
    /// count and its steps.
    public let dial: CheapestDialOutcome
    /// The steps of ``dial`` as toggles, in entry order, `dial.bestCost` of them; nil exactly when `dial.best` is
    /// nil, or when a step lies outside the entries or carries a delta other than ±1 (never expected).
    public let toggles: [BlockToggle]?

    /// Stores the parts as given (internal, as ``CheapestDialOutcome``'s initializer). O(1) plus the copies.
    init(dial: CheapestDialOutcome, toggles: [BlockToggle]?) {
        self.dial = dial
        self.toggles = toggles
    }
}

/// The cheapest solution of a board of `blocks` blocks of `blockSize` on/off entries under a caller's constraints,
/// with the toggles that reach it from the start.
public enum BinaryBlockSearch {
    /// Searches every board with ``CheapestDialSearch/run(sizes:start:wraps:budget:keepLimit:violated:)`` over
    /// `blocks × blockSize` two-position lines (sizes 2, wraps false) and maps each step (entry e, delta d) of the
    /// kept best to `BlockToggle(block: e / blockSize, slot: e % blockSize, opens: d == 1)`.
    ///
    /// Returns nil, before any work and without calling `violated`, when `blockSize` < 1, `blocks` < 0,
    /// `blocks × blockSize` overflows, `start.count` ≠ `blocks × blockSize`, or a start value is not 0 or 1 (and when
    /// the shared step returns nil, never expected after these checks). A step outside the entries or with a delta
    /// other than ±1 (never expected) gives nil ``BinaryBlockOutcome/toggles`` with the dial outcome intact.
    ///
    /// - Parameters:
    ///   - blockSize: the entries per block, ≥ 1.
    ///   - blocks: the block count, ≥ 0; the entry count `blocks × blockSize` is at most
    ///     ``ProductSearch/maxVariables`` or the shared search throws.
    ///   - start: the start board, `blocks × blockSize` values each 0 or 1, block by block.
    ///   - budget: the most search nodes to visit, ≥ 1.
    ///   - keepLimit: the most certificate entries to keep, ≥ 0.
    ///   - violated: the first violated constraint of a prefix of entries, or nil; called once per visited node,
    ///     never escaping.
    /// - Returns: the outcome, or nil for a malformed shape or start.
    /// - Throws: the shared search's ``ProductSearchError`` unchanged (more than ``ProductSearch/maxVariables``
    ///   entries, budget below 1, negative keep limit).
    /// - Complexity: the shared search's O(work × entries) plus the closure's cost, plus O(entries) for the shape
    ///   checks and the toggles. Deterministic for a deterministic `violated`.
    public static func run(blockSize: Int, blocks: Int, start: [Int], budget: Int, keepLimit: Int,
                           violated: (_ prefix: [Int]) -> Int?) throws(ProductSearchError) -> BinaryBlockOutcome? {
        guard blockSize >= 1, blocks >= 0 else { return nil }
        let (count, overflow): (Int, Bool) = blocks.multipliedReportingOverflow(by: blockSize)
        guard !overflow, start.count == count else { return nil }
        for value in start where value != 0 && value != 1 { return nil }

        let sizes: [Int] = Array(repeating: 2, count: count)
        let wraps: [Bool] = Array(repeating: false, count: count)
        guard let dial = try CheapestDialSearch.run(sizes: sizes, start: start, wraps: wraps, budget: budget,
                                                    keepLimit: keepLimit, violated: violated) else { return nil }
        guard let steps = dial.steps else { return BinaryBlockOutcome(dial: dial, toggles: nil) }
        var toggles: [BlockToggle] = []
        toggles.reserveCapacity(steps.count)
        for step in steps {
            guard step.index >= 0, step.index < count, step.delta == 1 || step.delta == -1 else {
                return BinaryBlockOutcome(dial: dial, toggles: nil)
            }
            toggles.append(BlockToggle(block: step.index / blockSize, slot: step.index % blockSize,
                                       opens: step.delta == 1))
        }
        return BinaryBlockOutcome(dial: dial, toggles: toggles)
    }
}
