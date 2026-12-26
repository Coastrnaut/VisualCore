// BlockJudgementMemo — feature R03-G20-02 T-R03G2002-004 (agent A) (FR-R03G2002-002, FR-R03G2002-013; research S1;
// contract specs/r03-g20-02-deterministic-solver-proof-and-repl/contracts/solver.md §VisualCoreSimulation,
// §Behaviour). The whole-block judgement memo lifted from Pendulum Timeglass's `TimeglassJudgementMemo` (R03-G19-02)
// so every game whose dead-end judge decides a prefix by its whole blocks only shares one rule.
//
// A prefix of length m over blocks of `blockSize` entries has depth c = m / blockSize. When the judge reads only the
// first c · blockSize entries (the whole blocks), the judgement of a prefix equals that of its key
// `prefix[0 ..< c · blockSize]`, so the memo keeps one (key, judgement) pair per depth c = 0 … blocks − 1 (at most
// ``ProductSearch/maxVariables`` depths) and calls the judge only when a prefix's key differs from the kept one; the
// whole prefix is then judged and replaces that depth. A full vector (c ≥ blocks) is judged on every call and never
// kept. Out-of-range sizes degrade to "judge every call" (`blockSize` < 1 keeps nothing, `blocks` < 0 counts as 0,
// depths from 64 on are not kept); the memo never traps.
//
// The judge is passed per call and never stored, so the memo is a plain `Sendable`, `Equatable` value of integers.
// Precondition (documented, not checked): one memo is always given the same deterministic judge. Integers only; no
// clock, no random source.

/// One kept judgement per whole-block depth for a judge that decides a prefix by its whole blocks only.
///
/// Deterministic: the same calls with the same judge give the same results, `runs` and kept state. Memory: at most
/// min(`blocks`, 64) keys of at most 63 · `blockSize` entries and as many judgements.
public struct BlockJudgementMemo: Sendable, Equatable {
    /// The entries per block, as given; a value below 1 means nothing is kept and every call is judged.
    public let blockSize: Int
    /// The number of blocks of a full vector, max(0, given): depths 0 … `blocks` − 1 may keep a judgement.
    public let blocks: Int
    /// The judge calls so far: one per miss and one per call that is not kept (a full vector, a depth from 64 on or
    /// `blockSize` < 1). 0 … the number of ``judge(_:using:)`` calls.
    public private(set) var runs: Int
    /// The kept key of every keepable depth (nil before the first judgement at that depth); min(`blocks`, 64) slots,
    /// none when `blockSize` < 1.
    private var keys: [[Int]?]
    /// The kept judgement of every keepable depth, valid where ``keys`` holds a key.
    private var judgements: [Int?]

    /// A memo for blocks of `blockSize` entries and full vectors of `blocks` blocks, with nothing kept and `runs` 0.
    ///
    /// Range: any integers; `blockSize` < 1 keeps nothing, `blocks` < 0 counts as 0, depths from
    /// ``ProductSearch/maxVariables`` (64) on are not kept. Cost O(min(blocks, 64)). Deterministic.
    public init(blockSize: Int, blocks: Int) {
        self.blockSize = blockSize
        self.blocks = max(0, blocks)
        let slots: Int = blockSize >= 1 ? min(max(0, blocks), ProductSearch.maxVariables) : 0
        self.keys = Array(repeating: nil, count: slots)
        self.judgements = Array(repeating: nil, count: slots)
        self.runs = 0
    }

    /// The number of kept judgements, 0 … min(`blocks`, 64), at most one per depth. Cost O(min(blocks, 64)).
    /// Deterministic.
    public var keptCount: Int {
        var kept: Int = 0
        for key in keys where key != nil { kept += 1 }
        return kept
    }

    /// The judgement of `prefix`: the kept judgement of its whole-block depth when the kept key equals
    /// `prefix[0 ..< c · blockSize]` (c = `prefix.count / blockSize`), else `judge(prefix)` of the whole prefix, kept
    /// at depth c when c < min(`blocks`, 64) and `blockSize` ≥ 1.
    ///
    /// Equal to `judge(prefix)` on every prefix whenever the judge reads only the prefix's whole blocks. Precondition
    /// (documented, not checked): the same deterministic judge on every call of one memo; the judge is not stored.
    /// Range: any prefix (values unchecked). Cost: O(prefix) for the key, plus one judge call on a miss, a full
    /// vector, a depth from 64 on or `blockSize` < 1. Deterministic; never traps.
    /// - Parameters:
    ///   - prefix: the assigned entries so far, the root's empty prefix included.
    ///   - judge: the dead-end judge: nil when the prefix violates nothing, else the violated constraint.
    /// - Returns: the judge's value for `prefix` (kept or computed).
    public mutating func judge(_ prefix: [Int], using judge: (_ prefix: [Int]) -> Int?) -> Int? {
        guard blockSize >= 1 else {
            runs += 1
            return judge(prefix)
        }
        let depth: Int = prefix.count / blockSize
        guard depth < keys.count else {
            runs += 1
            return judge(prefix)
        }
        let key: [Int] = Array(prefix.prefix(depth * blockSize))
        if let kept = keys[depth], kept == key { return judgements[depth] }
        runs += 1
        let judgement: Int? = judge(prefix)
        keys[depth] = key
        judgements[depth] = judgement
        return judgement
    }
}
