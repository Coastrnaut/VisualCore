// MoireObservatorySolver — feature R03-G22-02 T-R03G2202-006 (agent B) (FR-R03G2202-001 … 008, 011;
// SC-R03G2202-001 … 003, 005, 008; research S2 … S6, S9; contract
// specs/r03-g22-02-deterministic-solver-proof-and-repl/contracts/solver.md).
// The exact, budgeted solver of a Moire Observatory level: the setting of fewest dial edits from a start that reveals
// the constellation, the edits that reach it, the count of revealing settings, a refutation certificate over the
// shared `ProductSearch` and one contrasting edit with the judgement it earns. It writes no search of its own: the
// committed, game-free unit-cost `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` carries it, with
// `MoireObservatorySky.firstViolation` passed straight through as the game's constraints. No VisualCore change.
//
// Validation order (research S3, S5): budget (1 … 100,000,000), then start (default the level's `startSetting`), which
// must be a board of the level (`MoireObservatoryPuzzle.isBoard`, "board"); the first refusal throws
// `MoireSolverError` (reason code "r3-g22.solver") before any node.
//
// Search shape (research S2): two variables per free layer (`MoireObservatorySky.domainSizes`), free layers ascending:
// variable 2q is free layer q's rotation (8 values), 2q + 1 its offset (p values). Locked layers are not variables and
// `MoireObservatorySky.setting(_:values:)` keeps their stored dials. The start vector is the origin setting read at the
// free layers in that order. Constraints (R03-G22-01): 0 a target is not a star, 1 a forbidden point is a star, 2 more
// strays than the allowance; sound on prefixes and exact on full vectors, so a solution is a setting whose physical
// sky is solved (`certifiedImpossible` plays no part). No memo, no visited set and no lit-point cache: every visited
// node costs one sky judgement, so the judgements equal the work. Bound: for one target and one rotation exactly one
// offset of 0 … p − 1 lights it, so at most 8^k prefixes survive k decided free layers and work ≤ 1 + Σ 8^k · 8 ·
// (1 + p_(k+1)), k = 0 … F − 1 ≤ 1 + 8 · 7 · (1 + 8 + 64 + 512) = 32,761 nodes (4 free layers of period 6,
// `MoireObservatoryLevel.maxLayers` and `maxPeriod`), against a whole tree of 6,324,921 nodes.
//
// Work and choice (research S4, S5): one visited node of `ProductSearch` (the root and every single assignment); when
// the search would visit node budget + 1 the result is `undecided(work:)` with the counted nodes. The unit-cost keeper
// prices each variable 0 at its start value and 1 otherwise, so the cost is the edit count; solutions arrive in
// odometer order, so ties keep the first vector. Each step (i, d) becomes `MoireDialEdit(layer: freeLayers[i / 2],
// dial: i even ? .rotation : .offset, value: start[i] + d)`, variable order; edits on different dials commute and a
// rotation edit keeps the offset, so the puzzle accepts each in turn and the edit count equals the cost. A best vector
// at cost 0 gives `trivial`; the whole search still runs, so the count, the work and the certificate are those of the
// whole space. The certificate is the search's refutation when it holds at most 65,536 entries, else nil. The target
// is judged again: its setting must exist and `physicalJudge` be `solved`, else `undecided(work:)` rather than a
// witness the solver cannot back. Contrast (research S6): the shared `PuzzleContrast.first` over
// `MoireObservatoryPuzzle.moves(in: target)` with the physical judgement when it is not `solved`; an edit that still
// solves is skipped, so the contrast is not always the first listed edit, and nil when every edit still solves; not
// counted as work. `contradictsFlag` is the level's `certifiedImpossible` on a solved or trivial result. A nil from
// the shared step (never for a board) and a refusal of the shared search other than its budget refusal give
// `undecided(work: 0)`. Never traps; integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
///
/// Cost: O(1). Deterministic.
public enum MoireSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``MoireObservatorySolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level
    /// (``MoireObservatoryPuzzle/isBoard(_:)``: not `layerCount` rotations and offsets, a rotation outside 0 … 7, an
    /// offset outside 0 … p − 1 of its layer, or a locked layer's stored dials changed).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g22.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g22.solver" }
}

/// A single dial edit from a witness target after which the constellation is no longer revealed, and the judgement it
/// earns.
///
/// Cost: O(1) per stored member. Deterministic.
public struct MoireContrast: Sendable, Equatable {
    /// The edit from the target (one of ``MoireObservatoryPuzzle/moves(in:)``, accepted by
    /// ``MoireObservatoryPuzzle/apply(_:to:)``): one dial of a free layer set to another value.
    public let move: MoireDialEdit
    /// ``MoireObservatorySky/physicalJudge(_:_:)`` of the edited setting: `missing(_:)`, `forbidden(_:)` or
    /// `strays(count:)`; never `solved(strays:)` or `impossible`.
    public let reason: MoireJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: MoireDialEdit, reason: MoireJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that the constellation is revealed from a start: the setting of fewest dial edits, the edits that reach
/// it, what the search counted, a contrasting wrong edit and the certificate of the whole space.
///
/// Cost: O(1) per stored member. Deterministic.
public struct MoireWitness: Sendable, Equatable {
    /// The revealing setting of fewest edits from the start (the first value vector in odometer order on a tie); a
    /// board of the level whose ``MoireObservatorySky/physicalJudge(_:_:)`` is `solved(strays:)`.
    public let target: MoireSetting
    /// The edits from the start to the target in variable order (free layer ascending, its rotation before its
    /// offset), each setting one dial of a free layer to its target value. Every edit is accepted by
    /// ``MoireObservatoryPuzzle/apply(_:to:)`` in turn. Empty exactly for a trivial result.
    public let moves: [MoireDialEdit]
    /// The number of dials (two per free layer) in which the target differs from the start, 0 … 8; equals
    /// ``moveCount``.
    public let changedEntries: Int
    /// The number of revealing settings of the free layers in the whole space, 1 … 8⁴ · 6⁴ = 5,308,416.
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget (at most 32,761 for a valid
    /// level); each costs one sky judgement.
    public let work: Int
    /// The first edit from the target (``MoireObservatoryPuzzle/moves(in:)`` order) whose setting does not reveal the
    /// constellation, with ``MoireObservatorySky/physicalJudge(_:_:)``'s judgement; nil when every edit from the
    /// target still solves (no contrast).
    public let contrast: MoireContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order, domain sizes
    /// ``MoireObservatorySky/domainSizes(_:)``); nil when it would hold more than
    /// ``MoireObservatorySolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness reveals the constellation (a commit
    /// of the play still reports `impossible`; R03-G22-03 refuses such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``MoireObservatorySolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: MoireSetting, moves: [MoireDialEdit], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: MoireContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedEntries = changedEntries
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of edits: the fewest from the start to any revealing setting, 0 … 8. Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting of the free layers reveals the constellation (`solutionCount` == 1).
    /// Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
///
/// Cost: O(1) per stored member.
public enum MoireSolverResult: Sendable, Equatable {
    /// The start does not reveal the constellation; the witness reaches the revealing setting of fewest edits.
    case solved(MoireWitness)
    /// The start already reveals the constellation; the witness targets the start with no edits and 0 changed
    /// entries.
    case trivial(MoireWitness)
    /// The whole search found no revealing setting; `work` is the visited node count and `certificate` the
    /// refutation (nil past ``MoireObservatorySolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget or its variables were malformed (`work` 0), or, never
    /// expected, the physical judgement did not pass the target the search chose or a step named no variable (`work`
    /// is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Moire Observatory levels (see the file header for the rules).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum MoireObservatorySolver {
    /// The default work budget: 40,000 visited search nodes, the smallest round figure at or above the node bound of
    /// the level limits, 1 + Σ 8^k · 8 · (1 + p_(k+1)) for k = 0 … 3 with p = 6 = 32,761 nodes (4 free layers of
    /// period 6, ``MoireObservatoryLevel/maxLayers`` and ``MoireObservatoryLevel/maxPeriod``), so no valid level is
    /// `undecided` at it.
    public static let defaultBudget: Int = 40_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``MoireObservatoryPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer sky, fixed search order). Cost: at most `budget` nodes
    /// (at most 32,761 for a valid level), each one sky judgement (at most 144 points of 4 layers), plus one physical
    /// judgement of the target and at most 48 judgements for the contrast; the certificate holds at most 65,536
    /// entries; memory one prefix of at most 8 values.
    /// - Throws: ``MoireSolverError/budget(_:)`` for a budget out of range, then ``MoireSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: MoireObservatoryLevel, start: MoireSetting? = nil,
                             budget: Int = defaultBudget) throws(MoireSolverError) -> MoireSolverResult {
        try searched(level, start: start, budget: budget).result
    }
}

// MARK: - The search (research S9: the sizes and the raw outcome are observed by the tests through `@testable import`)

extension MoireObservatorySolver {
    /// ``solve(_:start:budget:)`` together with the search's domain sizes (``MoireObservatorySky/domainSizes(_:)``,
    /// two per free layer) and the shared step's raw outcome (nil when the shared step answered nil or refused).
    ///
    /// Range, refusals and cost as ``solve(_:start:budget:)``. Deterministic.
    static func searched(_ level: MoireObservatoryLevel, start: MoireSetting?, budget: Int)
        throws(MoireSolverError) -> (result: MoireSolverResult, sizes: [Int], outcome: CheapestDialOutcome?) {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: MoireSetting = start ?? level.startSetting
        guard MoireObservatoryPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let sizes: [Int] = MoireObservatorySky.domainSizes(level)
        let starts: [Int] = startValues(level, origin)
        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: starts, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in MoireObservatorySky.firstViolation(level, prefix: prefix) })
        } catch {
            // Sizes are 8 or 2 … 6, at most 8 variables, and budget and keep limit are in range, so only a budget the
            // shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return (.undecided(work: 0), sizes, nil)
            }
        }
        // Lengths agree and every start value is inside its domain on a board, so the shared step answers; a nil
        // (never expected) gives no verdict.
        guard let outcome = found else { return (.undecided(work: 0), sizes, nil) }
        let work: Int = outcome.search.work
        if !outcome.search.finished { return (.undecided(work: work), sizes, outcome) }
        guard let best = outcome.best else {
            return (.unsolvable(work: work, certificate: outcome.search.refutation), sizes, outcome)
        }
        guard let target = MoireObservatorySky.setting(level, values: best),
              case .solved = MoireObservatorySky.physicalJudge(level, target),
              let steps = outcome.steps else {
            return (.undecided(work: work), sizes, outcome)
        }
        var moves: [MoireDialEdit] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            // Steps name variables, two per free layer; anything else (never expected) gives no verdict rather than a
            // witness the solver cannot back.
            guard step.index >= 0, step.index < starts.count,
                  let edit = move(level, index: step.index, value: starts[step.index] + step.delta) else {
                return (.undecided(work: work), sizes, outcome)
            }
            moves.append(edit)
        }
        let witness: MoireWitness = MoireWitness(
            target: target, moves: moves, changedEntries: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: work, contrast: contrast(level, target: target),
            certificate: outcome.search.refutation, contradictsFlag: level.certifiedImpossible)
        return (outcome.bestCost == 0 ? .trivial(witness) : .solved(witness), sizes, outcome)
    }

    // MARK: - Witness parts

    /// The start value of each search variable: for free layer q ascending, `origin.rotations[freeLayers[q]]` then
    /// `origin.offsets[freeLayers[q]]`.
    ///
    /// Range: `origin` a board of the level (an index outside the setting, never on a board, reads 0 rather than
    /// trapping). Deterministic. Cost: O(layers · locked) for the free layers, then O(F).
    static func startValues(_ level: MoireObservatoryLevel, _ origin: MoireSetting) -> [Int] {
        let free: [Int] = level.freeLayers
        var result: [Int] = []
        result.reserveCapacity(2 * free.count)
        for layer in free {
            result.append(layer >= 0 && layer < origin.rotations.count ? origin.rotations[layer] : 0)
            result.append(layer >= 0 && layer < origin.offsets.count ? origin.offsets[layer] : 0)
        }
        return result
    }

    /// The edit that sets search variable `index` to `value`: layer `freeLayers[index / 2]`, dial `.rotation` for an
    /// even index and `.offset` for an odd one; nil for an index outside 0 ..< 2F (F free layers). The value is not
    /// checked here; ``MoireObservatoryPuzzle/apply(_:to:)`` checks it.
    ///
    /// Deterministic. Cost: O(layers · locked).
    static func move(_ level: MoireObservatoryLevel, index: Int, value: Int) -> MoireDialEdit? {
        let free: [Int] = level.freeLayers
        guard index >= 0, index < 2 * free.count else { return nil }
        return MoireDialEdit(layer: free[index / 2], dial: index % 2 == 0 ? .rotation : .offset, value: value)
    }

    /// The first edit of ``MoireObservatoryPuzzle/moves(in:)`` that ``MoireObservatoryPuzzle/apply(_:to:)`` accepts
    /// from `target` and whose setting does not reveal the constellation, with
    /// ``MoireObservatorySky/physicalJudge(_:_:)``'s judgement (`PuzzleContrast.first`, research S6); nil when every
    /// edit still solves. An edit that still solves is skipped, so this is not always the first listed edit.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 48 judgements; not counted as work.
    static func contrast(_ level: MoireObservatoryLevel, target: MoireSetting) -> MoireContrast? {
        let found: (move: MoireDialEdit, reason: MoireJudgement)? = PuzzleContrast.first(
            MoireObservatoryPuzzle(level: level), from: target,
            reason: { (setting: MoireSetting) -> MoireJudgement? in
                let judgement: MoireJudgement = MoireObservatorySky.physicalJudge(level, setting)
                if case .solved = judgement { return nil }
                return judgement
            })
        guard let found else { return nil }
        return MoireContrast(move: found.move, reason: found.reason)
    }
}

// R03-G22-02 T-R03G2202-006 (FR-R03G2202-007; research S3): the board rule the solver checks before any search.
extension MoireObservatoryPuzzle {
    /// Whether `state` is a setting of this level's board: exactly `layerCount` rotations and offsets, every rotation
    /// 0 ..< ``MoireObservatoryLevel/rotationCount``, every offset 0 ..< `periods[layer]` of its layer, and every
    /// locked layer at its stored rotation and offset. The start and every setting reached by ``apply(_:to:)`` from it
    /// are boards; free layers may hold any rotation and offset of their dials. Exact; deterministic; never traps;
    /// cost O(layers + locked).
    public func isBoard(_ state: MoireSetting) -> Bool {
        let count: Int = level.layerCount
        guard state.rotations.count == count, state.offsets.count == count else { return false }
        for layer in 0..<count {
            let rotation: Int = state.rotations[layer]
            let offset: Int = state.offsets[layer]
            guard rotation >= 0, rotation < MoireObservatoryLevel.rotationCount,
                  offset >= 0, offset < level.periods[layer] else { return false }
        }
        for layer in level.locked {
            guard layer >= 0, layer < count, layer < level.rotations.count, layer < level.offsets.count,
                  state.rotations[layer] == level.rotations[layer],
                  state.offsets[layer] == level.offsets[layer] else { return false }
        }
        return true
    }
}
