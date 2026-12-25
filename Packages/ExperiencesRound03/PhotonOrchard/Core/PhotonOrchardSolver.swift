// PhotonOrchardSolver — feature R03-G17-02 T-R03G1702-004 (agent A) (FR-R03G1702-001 … 008, 011; clarifications of
// both 2026-12-25 sessions; research S1, S2, S4, S6; contract
// specs/r03-g17-02-deterministic-solver-proof-and-repl/contracts/photon-orchard-solver.md). The exact, budgeted solver
// of a Photon Orchard level: the setting of fewest prism turns from a start, the turns that reach it, the count of
// solving settings, a refutation certificate over the shared `ProductSearch` and one contrasting puzzle move with the
// judgement it earns. Modelled on Color Vaults' solver (R03-G16-02, rings of 12 with a prefix-sound judgement) and
// Interference Orchard's (R03-G15-02), over the shared, game-free `CheapestDialSearch.run` (research S1) unchanged:
// every turnable prism's direction wraps on the 6-step ring (+x, +y, +z, −x, −y, −z, −z ↔ +x).
//
// Validation order (research S6): budget (1 … 100,000,000), then start (default the level's `startSetting`), which must
// be a board of the level (`PhotonOrchardPuzzle.isBoard`, "board"); the first refusal throws `PhotonSolverError`
// (reason code "r3-g17.solver") before any work.
//
// Entries (research S2): one per turnable prism of `PhotonOrchardField.variables(level)` (ascending prism index, 1 … 4
// prisms), domain 6 (`PhotonOrchardField.domainSize`; the domain index is the direction itself), `wraps` true. The
// setting space (at most 6⁴ = 1,296) does not depend on the start; only the cost does. Constraints (R03-G17-01): 0 a
// lost beam, 1 a beam reaching a fruit with the wrong hue, 2 a dark fruit once every beam is decided. Dead ends: at
// every prefix, the root included, `PhotonOrchardField.firstViolation(level, prefix:)` of the prefix unchanged, sound
// on prefixes (only beams whose walk meets known prisms only are judged) and exact on full settings, so a solution is
// a setting the field solves physically (the `certifiedImpossible` flag plays no part). A beam over pinned prisms only
// is decided at the root, so a level can be refuted in one node.
//
// Work: one visited node of `ProductSearch` (the root and every single assignment), at most 1 + 6 + 36 + 216 + 1,296 =
// 1,555 for four turnable prisms; when the search would visit node budget + 1 the result is `undecided(work:)` with the
// counted nodes, never a verdict. Choice: the shared keeper over `RingTurns.costRows(from:sizes:wraps:)` from the start
// directions (`wraps` all true), so Σ costs is the ring distance sum (0 … 3 per prism); solutions arrive in odometer
// order, so the keeper's strict improvements of (cost, changed) keep the first direction vector in odometer order among
// ties. Steps: `RingTurns.steps(from:to:sizes:wraps:)` prism by prism in `variables` order (each prism by its ring
// plan, all +1 or all −1, +1 on a tie at 3), each (index, delta) mapped to `DialTurn(control: prisms[index], direction:
// delta)`. Every turn of a turnable prism is legal (a direction wraps) and turns of different prisms commute, so the
// puzzle accepts each one and the turn count equals the cost. A best setting at cost 0 (the start solves) gives
// `trivial` with no moves; the whole search still runs, so the count, work and certificate are those of the whole
// space. The certificate is the search's refutation when it holds at most 2,048 entries, else nil (every legal level
// lists at most 1,296). The target is judged again with `firstViolation` of the full vector, built with
// `PhotonOrchardField.setting(_:values:)` and judged with `physicalJudge`; should any step fail, the solver answers
// `undecided(work:)` rather than a witness it cannot back (this cannot happen while `firstViolation` is exact on full
// settings). Contrast (research S4): the shared `PuzzleContrast.first` over `PhotonOrchardPuzzle.moves(in: target)`
// with `physicalJudge`'s failing judgement; nil (no contrast) when every turn still solves. The contrast judgements are
// not counted as work. `contradictsFlag` is the level's `certifiedImpossible` on a solved or trivial result. A nil from
// the shared step (cost rows undefined, impossible for a board) and a refusal of the shared search other than its
// budget refusal give `undecided(work: 0)` (research S6). Never traps; integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum PhotonSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``PhotonOrchardSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level (``PhotonOrchardPuzzle/isBoard(_:)``:
    /// not one direction per prism, a direction outside 0 … 5, or a pinned prism away from its level direction).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g17.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g17.solver" }
}

/// A single puzzle move from a witness target after which the level no longer solves, and the judgement it earns.
public struct PhotonContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``PhotonOrchardPuzzle/moves(in:)``, accepted by
    /// ``PhotonOrchardPuzzle/apply(_:to:)``): one turnable prism turned +1 or −1.
    public let move: DialTurn
    /// ``PhotonOrchardField/physicalJudge(_:_:)`` of the moved setting: always `unripe(dark:bruised:lost:)` (the dark
    /// fruits, the bruised fruits and the lost beams); never `solved` or `impossible`.
    public let reason: PhotonJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: DialTurn, reason: PhotonJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level solves from a start: the setting of fewest prism turns, the turns that reach it, what the
/// search counted, a contrasting wrong turn and the certificate of the whole space.
public struct PhotonWitness: Sendable, Equatable {
    /// The solving setting of fewest turns from the start (fewest changed prisms, then the first direction vector in
    /// odometer order on a tie); a board of the level.
    public let target: PhotonSetting
    /// The turns from the start to the target: prism by prism in prism order (``PhotonOrchardField/variables(_:)``),
    /// `RingTurns.steps(from:to:sizes:wraps:)` on directions (each prism all +1 or all −1 by its ring plan, +1 on a tie
    /// at 3). Every turn is accepted by ``PhotonOrchardPuzzle/apply(_:to:)``. Empty exactly for a trivial result.
    public let moves: [DialTurn]
    /// The number of turnable prisms whose target direction differs from the start, 0 … the turnable prisms (at most
    /// 4).
    public let changedEntries: Int
    /// The number of solving settings of the turnable prisms in the whole space, 1 … 1,296.
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget (at most 1,555).
    public let work: Int
    /// The first puzzle move from the target (``PhotonOrchardPuzzle/moves(in:)`` order: each turnable prism in prism
    /// order, +1 then −1) whose setting does not solve, with ``PhotonOrchardField/physicalJudge(_:_:)``'s judgement;
    /// nil when every turn from the target still solves (no contrast).
    public let contrast: PhotonContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order, domain sizes 6 once
    /// per turnable prism); nil when it would hold more than ``PhotonOrchardSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (R03-G17-03 refuses such a
    /// level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``PhotonOrchardSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: PhotonSetting, moves: [DialTurn], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: PhotonContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedEntries = changedEntries
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of turns: the ring distance sum from the start to the target, 0 … 3 per turnable prism (at most
    /// 12). Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum PhotonSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest turns.
    case solved(PhotonWitness)
    /// The start already solves (being a board other than the level's start, which never solves); the witness targets
    /// the start with no moves and 0 changed entries.
    case trivial(PhotonWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``PhotonOrchardSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget or its dials were malformed (`work` 0), or, never
    /// expected, the full judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Photon Orchard levels (see the file header for the rules).
public enum PhotonOrchardSolver {
    /// The default work budget: 4,000,000 visited search nodes (every legal level, at most 1,296 settings, needs at
    /// most 1 + 6 + 36 + 216 + 1,296 = 1,555 nodes without pruning).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 2,048 (2¹¹ ≥ 1,296, the most entries any legal
    /// level can list).
    public static let certificateLimit: Int = 2_048

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``PhotonOrchardPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer field, fixed search order). Cost: at most `budget` nodes
    /// (every legal level at most 1,555 without pruning), each one ``PhotonOrchardField/firstViolation(_:prefix:)``
    /// judgement (at most 4 beams of at most 2,885 cells each), plus one full judgement of the target and at most 8
    /// judgements for the contrast; the certificate holds at most 2,048 entries.
    /// - Throws: ``PhotonSolverError/budget(_:)`` for a budget out of range, then ``PhotonSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: PhotonOrchardLevel, start: PhotonSetting? = nil,
                             budget: Int = defaultBudget) throws(PhotonSolverError) -> PhotonSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: PhotonSetting = start ?? level.startSetting
        guard PhotonOrchardPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let prisms: [Int] = PhotonOrchardField.variables(level)
        let prismCount: Int = prisms.count
        let sizes: [Int] = Array(repeating: PhotonOrchardField.domainSize, count: prismCount)
        let wraps: [Bool] = Array(repeating: true, count: prismCount)
        var startValues: [Int] = []
        startValues.reserveCapacity(prismCount)
        for prism in prisms {
            // Every variable is a prism 0 … n − 1 of a checked level and a board holds one direction per prism, so
            // the lookup succeeds; a miss (never expected) gives no verdict rather than a trap.
            guard prism >= 0, prism < origin.directions.count else { return .undecided(work: 0) }
            startValues.append(origin.directions[prism])
        }

        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: startValues, wraps: wraps, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    PhotonOrchardField.firstViolation(level, prefix: prefix)
                })
        } catch {
            // Domains hold 6 directions, at most 4 entries, and budget and keep limit are in range, so only a budget
            // the shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        // Lengths agree, sizes are 6 and every start direction of a board lies in 0 … 5, so the cost rows exist; a nil
        // (never expected) gives no verdict.
        guard let outcome = found else { return .undecided(work: 0) }
        if !outcome.search.finished { return .undecided(work: outcome.search.work) }
        guard let best = outcome.best else {
            return .unsolvable(work: outcome.search.work, certificate: outcome.search.refutation)
        }
        guard best.count == prismCount,
              PhotonOrchardField.firstViolation(level, prefix: best) == nil,
              let target = PhotonOrchardField.setting(level, values: best),
              PhotonOrchardField.physicalJudge(level, target) == .solved,
              let steps = outcome.steps else {
            return .undecided(work: outcome.search.work)
        }
        var moves: [DialTurn] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            // Steps carry deltas of +1 or −1 at indices inside the prisms; anything else (never expected) gives no
            // verdict rather than a witness it cannot back.
            guard step.index >= 0, step.index < prismCount,
                  let move = DialTurn(control: prisms[step.index], direction: step.delta) else {
                return .undecided(work: outcome.search.work)
            }
            moves.append(move)
        }
        let witness: PhotonWitness = PhotonWitness(
            target: target, moves: moves, changedEntries: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: outcome.search.work,
            contrast: contrast(level, target: target), certificate: outcome.search.refutation,
            contradictsFlag: level.certifiedImpossible)
        return outcome.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Witness parts

    /// The first move of ``PhotonOrchardPuzzle/moves(in:)`` that ``PhotonOrchardPuzzle/apply(_:to:)`` accepts from
    /// `target` and whose setting does not solve, with ``PhotonOrchardField/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`, research S4); nil when every turn still solves. Every turn of a turnable prism is
    /// accepted (a direction wraps).
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 8 judgements; not counted as work.
    static func contrast(_ level: PhotonOrchardLevel, target: PhotonSetting) -> PhotonContrast? {
        let found: (move: DialTurn, reason: PhotonJudgement)? = PuzzleContrast.first(
            PhotonOrchardPuzzle(level: level), from: target,
            reason: { (setting: PhotonSetting) -> PhotonJudgement? in
                let judgement: PhotonJudgement = PhotonOrchardField.physicalJudge(level, setting)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return PhotonContrast(move: found.move, reason: found.reason)
    }
}
