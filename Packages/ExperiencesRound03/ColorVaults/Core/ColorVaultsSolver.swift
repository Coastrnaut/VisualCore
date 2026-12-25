// ColorVaultsSolver — feature R03-G16-02 T-R03G1602-004 (agent A) (FR-R03G1602-001 … 008, 011; clarifications of
// both 2026-12-25 sessions; research S1, S2, S4, S6; contract
// specs/r03-g16-02-deterministic-solver-proof-and-repl/contracts/color-vaults-solver.md). The exact, budgeted solver of
// a Color Vaults level: the setting of fewest gate turns from a start, the turns that reach it, the count of solving
// settings, a refutation certificate over the shared `ProductSearch` and one contrasting puzzle move with the judgement
// it earns. Modelled on Spectrum Garden's solver (R03-G13-02, rings of 12 with a prefix-sound judgement) and
// Interference Orchard's (R03-G15-02, the newest layout), over the shared, game-free `CheapestDialSearch.run`
// (research S1) unchanged: every turnable gate's shift wraps on the 12-step ring.
//
// Validation order (research S6): budget (1 … 100,000,000), then start (default the level's `startSetting`), which must
// be a board of the level (`ColorVaultsPuzzle.isBoard`, "board"); the first refusal throws `VaultSolverError` (reason
// code "r3-g16.solver") before any work.
//
// Entries (research S2): one per turnable gate of `ColorVaultsField.variables(level)` (ascending chamber index, 1 … 4
// gates), domain 12 (`ColorVaultsField.domainSize`; the domain index is the shift itself), `wraps` true. The setting
// space (at most 12⁴ = 20,736) does not depend on the start; only the cost does. Constraints (R03-G16-01): 0 an astray
// hue target, 1 a leaking dark target, 2 a clash. Dead ends: at every prefix, the root included,
// `ColorVaultsField.firstViolation(level, prefix:)` of the prefix unchanged, sound on prefixes (only chambers whose
// every turnable gate on the path to chamber 0 is fixed are judged) and exact on full settings, so a solution is a
// setting the field solves physically (the `certifiedImpossible` flag plays no part). A chamber behind pinned gates
// only is decided at the root, so a level can be refuted in one node.
//
// Work: one visited node of `ProductSearch` (the root and every single assignment), at most 1 + 12 + 144 + 1,728 +
// 20,736 = 22,621 for four turnable gates; when the search would visit node budget + 1 the result is `undecided(work:)`
// with the counted nodes, never a verdict. Choice: the shared keeper over `RingTurns.costRows(from:sizes:wraps:)` from
// the start shifts (`wraps` all true), so Σ costs is the ring distance sum (0 … 6 per gate); solutions arrive in
// odometer order, so the keeper's strict improvements of (cost, changed) keep the first shift vector in odometer order
// among ties. Steps: `RingTurns.steps(from:to:sizes:wraps:)` gate by gate in `variables` order (each gate by its ring
// plan, all +1 or all −1, +1 on a tie at 6), each (index, delta) mapped to `DialTurn(control: gates[index], direction:
// delta)`. Every turn of a turnable gate is legal (a shift wraps) and turns of different gates commute, so the puzzle
// accepts each one and the turn count equals the cost. A best setting at cost 0 (the start solves) gives `trivial` with
// no moves; the whole search still runs, so the count, work and certificate are those of the whole space. The
// certificate is the search's refutation when it holds at most 32,768 entries, else nil (every legal level lists at
// most 20,736). The target is judged again with `firstViolation` of the full vector, built with
// `ColorVaultsField.setting(_:values:)` and judged with `physicalJudge`; should any step fail, the solver answers
// `undecided(work:)` rather than a witness it cannot back (this cannot happen while `firstViolation` is exact on full
// settings). Contrast (research S4): the shared `PuzzleContrast.first` over `ColorVaultsPuzzle.moves(in: target)` with
// `physicalJudge`'s failing judgement; nil (no contrast) when every turn still solves. The contrast judgements are not
// counted as work. `contradictsFlag` is the level's `certifiedImpossible` on a solved or trivial result. A nil from the
// shared step (cost rows undefined, impossible for a board) and a refusal of the shared search other than its budget
// refusal give `undecided(work: 0)` (research S6). Never traps; integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum VaultSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``ColorVaultsSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level (``ColorVaultsPuzzle/isBoard(_:)``:
    /// not one shift per chamber, a shift outside 0 … 11, a nonzero outer-vault shift, or a pinned gate away from its
    /// level shift).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g16.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g16.solver" }
}

/// A single puzzle move from a witness target after which the level no longer solves, and the judgement it earns.
public struct VaultContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``ColorVaultsPuzzle/moves(in:)``, accepted by
    /// ``ColorVaultsPuzzle/apply(_:to:)``): one turnable gate turned +1 or −1.
    public let move: DialTurn
    /// ``ColorVaultsField/physicalJudge(_:_:)`` of the moved setting: always `unmatched(astray:leaks:clashes:)` (the
    /// astray hue targets, the leaking dark targets and the clashing walls); never `solved` or `impossible`.
    public let reason: VaultJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: DialTurn, reason: VaultJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level solves from a start: the setting of fewest gate turns, the turns that reach it, what the
/// search counted, a contrasting wrong turn and the certificate of the whole space.
public struct VaultWitness: Sendable, Equatable {
    /// The solving setting of fewest turns from the start (fewest changed gates, then the first shift vector in
    /// odometer order on a tie); a board of the level.
    public let target: VaultSetting
    /// The turns from the start to the target: gate by gate in chamber order (``ColorVaultsField/variables(_:)``),
    /// `RingTurns.steps(from:to:sizes:wraps:)` on shifts (each gate all +1 or all −1 by its ring plan, +1 on a tie at
    /// 6). Every turn is accepted by ``ColorVaultsPuzzle/apply(_:to:)``. Empty exactly for a trivial result.
    public let moves: [DialTurn]
    /// The number of turnable gates whose target shift differs from the start, 0 … the turnable gates (at most 4).
    public let changedEntries: Int
    /// The number of solving settings of the turnable gates in the whole space, 1 … 20,736.
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget (at most 22,621).
    public let work: Int
    /// The first puzzle move from the target (``ColorVaultsPuzzle/moves(in:)`` order: each turnable gate in chamber
    /// order, +1 then −1) whose setting does not solve, with ``ColorVaultsField/physicalJudge(_:_:)``'s judgement; nil
    /// when every turn from the target still solves (no contrast).
    public let contrast: VaultContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order, domain sizes 12 once
    /// per turnable gate); nil when it would hold more than ``ColorVaultsSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (R03-G16-03 refuses such a
    /// level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``ColorVaultsSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: VaultSetting, moves: [DialTurn], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: VaultContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedEntries = changedEntries
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of turns: the ring distance sum from the start to the target, 0 … 6 per turnable gate (at most 24).
    /// Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum VaultSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest turns.
    case solved(VaultWitness)
    /// The start already solves (being a board other than the level's start, which never solves); the witness targets
    /// the start with no moves and 0 changed entries.
    case trivial(VaultWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``ColorVaultsSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget or its dials were malformed (`work` 0), or, never
    /// expected, the full judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Color Vaults levels (see the file header for the rules).
public enum ColorVaultsSolver {
    /// The default work budget: 4,000,000 visited search nodes (every legal level, at most 20,736 settings, needs at
    /// most 1 + 12 + 144 + 1,728 + 20,736 = 22,621 nodes without pruning).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 32,768 (2¹⁵ ≥ 20,736, the most entries any legal
    /// level can list).
    public static let certificateLimit: Int = 32_768

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``ColorVaultsPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer field, fixed search order). Cost: at most `budget` nodes
    /// (every legal level at most 22,621 without pruning), each one ``ColorVaultsField/firstViolation(_:prefix:)``
    /// judgement (O(chambers²)), plus one full judgement of the target and at most 8 judgements for the contrast; the
    /// certificate holds at most 32,768 entries.
    /// - Throws: ``VaultSolverError/budget(_:)`` for a budget out of range, then ``VaultSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: ColorVaultsLevel, start: VaultSetting? = nil,
                             budget: Int = defaultBudget) throws(VaultSolverError) -> VaultSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: VaultSetting = start ?? level.startSetting
        guard ColorVaultsPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let gates: [Int] = ColorVaultsField.variables(level)
        let gateCount: Int = gates.count
        let sizes: [Int] = Array(repeating: ColorVaultsField.domainSize, count: gateCount)
        let wraps: [Bool] = Array(repeating: true, count: gateCount)
        var startValues: [Int] = []
        startValues.reserveCapacity(gateCount)
        for gate in gates {
            // Every variable is a chamber 1 … n − 1 of a checked level and a board holds one shift per chamber, so
            // the lookup succeeds; a miss (never expected) gives no verdict rather than a trap.
            guard gate >= 0, gate < origin.shifts.count else { return .undecided(work: 0) }
            startValues.append(origin.shifts[gate])
        }

        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: startValues, wraps: wraps, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    ColorVaultsField.firstViolation(level, prefix: prefix)
                })
        } catch {
            // Domains hold 12 shifts, at most 4 entries, and budget and keep limit are in range, so only a budget the
            // shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        // Lengths agree, sizes are 12 and every start shift of a board lies in 0 … 11, so the cost rows exist; a nil
        // (never expected) gives no verdict.
        guard let outcome = found else { return .undecided(work: 0) }
        if !outcome.search.finished { return .undecided(work: outcome.search.work) }
        guard let best = outcome.best else {
            return .unsolvable(work: outcome.search.work, certificate: outcome.search.refutation)
        }
        guard best.count == gateCount,
              ColorVaultsField.firstViolation(level, prefix: best) == nil,
              let target = ColorVaultsField.setting(level, values: best),
              ColorVaultsField.physicalJudge(level, target) == .solved,
              let steps = outcome.steps else {
            return .undecided(work: outcome.search.work)
        }
        var moves: [DialTurn] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            // Steps carry deltas of +1 or −1 at indices inside the gates; anything else (never expected) gives no
            // verdict rather than a witness it cannot back.
            guard step.index >= 0, step.index < gateCount,
                  let move = DialTurn(control: gates[step.index], direction: step.delta) else {
                return .undecided(work: outcome.search.work)
            }
            moves.append(move)
        }
        let witness: VaultWitness = VaultWitness(
            target: target, moves: moves, changedEntries: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: outcome.search.work,
            contrast: contrast(level, target: target), certificate: outcome.search.refutation,
            contradictsFlag: level.certifiedImpossible)
        return outcome.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Witness parts

    /// The first move of ``ColorVaultsPuzzle/moves(in:)`` that ``ColorVaultsPuzzle/apply(_:to:)`` accepts from
    /// `target` and whose setting does not solve, with ``ColorVaultsField/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`, research S4); nil when every turn still solves. Every turn of a turnable gate is
    /// accepted (a shift wraps).
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 8 judgements; not counted as work.
    static func contrast(_ level: ColorVaultsLevel, target: VaultSetting) -> VaultContrast? {
        let found: (move: DialTurn, reason: VaultJudgement)? = PuzzleContrast.first(
            ColorVaultsPuzzle(level: level), from: target,
            reason: { (setting: VaultSetting) -> VaultJudgement? in
                let judgement: VaultJudgement = ColorVaultsField.physicalJudge(level, setting)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return VaultContrast(move: found.move, reason: found.reason)
    }
}
