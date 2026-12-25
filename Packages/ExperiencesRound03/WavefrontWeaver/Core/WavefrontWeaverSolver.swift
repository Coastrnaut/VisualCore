// WavefrontWeaverSolver — feature R03-G18-02 T-R03G1802-004 (agent A) (FR-R03G1802-001 … 008, 011; clarifications
// 1 … 6 and clarify Q1 … Q4 of 2026-12-25; research S1, S2, S4, S5, S6; contract
// specs/r03-g18-02-deterministic-solver-proof-and-repl/contracts/wavefront-weaver-solver.md). The exact, budgeted
// solver of a Wavefront Weaver level: the count of weaving placements with a refutation certificate over the shared
// `ProductSearch`, the shortest move list from a start to a woven state over the shared, game-free
// `PuzzleShortestPath.search`, and one contrasting move from the target with the judgement it earns through the shared
// `PuzzleContrast`. Modelled on Neon Mosaic Route's solver (R03-G12-02), whose swaps have the same property as the
// walks here: the fewest moves depend on the order of the moves, so the cost is a breadth-first move count.
//
// Validation order: budget (1 … 100,000,000), then start (default the level's `startState`), which must be a board
// of the level (`WavefrontWeaverPuzzle.isBoard`, "board"); the first refusal throws `WeaveSolverError` (reason code
// "r3-g18.solver") before any work.
//
// Enumeration (clarification 1, research S1): `ProductSearch.run` over `WavefrontWeaverField.domainSizes(level)` (per
// source in order: its cell index if movable, domain the cell count, x fastest; then its phase if tunable, domain
// 12) with `WavefrontWeaverField.firstViolation(level, prefix:)` at every prefix, the root included: constraint 0 a
// decided source on a rock or on another decided source's cell, 1 a target some decided source reaches out of phase,
// 2 a forbidden cell every source reaches in phase. It judges only the sources a prefix decides, so it is sound on
// prefixes and exact on full vectors: a solution is a legal placement the field weaves physically
// (`certifiedImpossible` plays no part), each counted once. It reads no start value. The certificate is the search's
// refutation when it holds at most 65,536 entries, else nil.
//
// Breadth-first step (clarification 1, clarify Q2, research S2, S4): `PuzzleShortestPath.search` over the internal
// `PackedWeavePuzzle`, whose state is one `UInt64` (per source in order 10 bits: the cell index of `level.cellIndex`
// in the low 6 bits, the phase in the next 4; at most 40 bits for 4 sources) and whose moves and `apply` decode,
// delegate to `WavefrontWeaverField.moves` and `applied` and encode, so its moves are the same `WeaveMove`s in the
// same order as `WavefrontWeaverPuzzle.moves(in:)`. The goal is `physicalJudge == woven` (not `isSolved` of the play,
// which a flagged level never meets). The start is tested first; the move list found is the lexicographically first
// shortest one. Memory: one packed state, one table slot and two parent records per discovered state.
//
// Work and budget (clarification 2, research S5): work is the `ProductSearch` nodes (the root and every single
// assignment) plus the states the breadth-first step discovered (the start included); one budget bounds the sum. The
// enumeration gets the whole budget; the breadth-first step gets the rest (`budget − searchWork`); a rest of 0 gives
// `undecided(work: searchWork)` without calling the step.
//
// Result order (clarification 3): an unfinished enumeration gives `undecided(work:)` with its nodes; no weaving
// placement gives `unsolvable(work:certificate:)`; then the breadth-first step: `found` with no moves → `trivial`
// (the start weaves, 1 state), `found` → `solved`, `exhausted` → `stranded` (weaving placements exist, none reachable;
// reachable = the discovered count), `unfinished` → `undecided(work: searchWork + explored)`. The target is judged
// again by `physicalJudge` (clarification 6); should it not weave, the solver answers `undecided` with the work spent
// rather than a witness it cannot back. Contrast (clarification 5, research S6):
// `PuzzleContrast.first(WavefrontWeaverPuzzle(level:), from: target)` with `physicalJudge`'s failing judgement; every
// move from a woven state un-weaves some target, so it is the first listed move, nil only when the target allows no
// move; its judgements are not counted as work. `contradictsFlag` is the level's `certifiedImpossible` on a solved or
// trivial result. A budget refusal of the enumeration throws `.budget(budget)`; any other refusal of it gives
// `undecided(work: 0)`; a refusal of the breadth-first step (only a budget below 1, which the rest check excludes) or
// a start that cannot be packed (never a board) gives `undecided(work: searchWork)`. Never traps; integers only; no
// clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum WeaveSolverError: ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``WavefrontWeaverSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start state is refused: "board" when it is not a board of the level (``WavefrontWeaverPuzzle/isBoard(_:)``:
    /// not one cell and one phase per source, a cell outside the lattice, on a rock or shared, a phase outside 0 … 11,
    /// an anchored source away from its start cell or a locked source away from its start phase).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g18.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g18.solver" }
}

/// A single move from a witness target after which the level no longer weaves, and the judgement it earns.
public struct WeaveContrast: Sendable, Equatable {
    /// The move from the target (one of ``WavefrontWeaverPuzzle/moves(in:)``, accepted by
    /// ``WavefrontWeaverPuzzle/apply(_:to:)``): a source stepped one cell or its phase dial turned.
    public let move: WeaveMove
    /// ``WavefrontWeaverField/physicalJudge(_:_:)`` of the moved state: always `unwoven(missing:burning:)`; never
    /// `woven` or `impossible`.
    public let reason: WeaveJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: WeaveMove, reason: WeaveJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level weaves from a start: the woven state nearest in moves, the moves that reach it, what both
/// searches counted, a contrasting wrong move and the certificate of the whole placement space.
public struct WeaveWitness: Sendable, Equatable {
    /// The first woven state the breadth-first step discovered (`physicalJudge` woven); a board of the level.
    public let target: WeaveState
    /// The moves from the start to the target: the lexicographically first shortest list (by index in each state's
    /// ``WavefrontWeaverPuzzle/moves(in:)`` list). Every move is accepted by ``WavefrontWeaverPuzzle/apply(_:to:)`` in
    /// turn. Empty exactly for a trivial result.
    public let moves: [WeaveMove]
    /// The number of weaving placements (cells of the movable and phases of the tunable sources) in the whole space,
    /// reachable or not, 1 … 768⁴ (the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited enumeration nodes (the root and every single assignment), 1 … the budget − 1.
    public let searchWork: Int
    /// The states the breadth-first step discovered, the start included, 1 … the budget − ``searchWork``.
    public let states: Int
    /// The first move from the target (``WavefrontWeaverPuzzle/moves(in:)`` order) whose state does not weave, with
    /// ``WavefrontWeaverField/physicalJudge(_:_:)``'s judgement; nil only when the target allows no move.
    public let contrast: WeaveContrast?
    /// The refutation certificate of the whole placement space (dead ends and solutions in odometer order, domain
    /// sizes ``WavefrontWeaverField/domainSizes(_:)``); nil when it would hold more than
    /// ``WavefrontWeaverSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness weaves it (R03-G18-03 refuses such a
    /// level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``WavefrontWeaverSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: WeaveState, moves: [WeaveMove], solutionCount: Int, searchWork: Int, states: Int,
                contrast: WeaveContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.solutionCount = solutionCount
        self.searchWork = searchWork
        self.states = states
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of moves and turns: the fewest from the start to any woven state, 0 … states − 1.
    /// Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one placement weaves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }

    /// The work of the solve: ``searchWork`` + ``states``, 2 … the budget. Cost: O(1). Deterministic.
    public var work: Int { searchWork + states }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum WeaveSolverResult: Sendable, Equatable {
    /// The start does not weave; the witness reaches a woven state in the fewest moves.
    case solved(WeaveWitness)
    /// The start already weaves (physically; a board other than the level's start, which never weaves); the witness
    /// targets the start with no moves and 1 state.
    case trivial(WeaveWitness)
    /// Weaving placements exist (`solutionCount` ≥ 1) but none is reachable from the start: the breadth-first step
    /// discovered all `reachable` states without a goal. `work` is the enumeration nodes plus `reachable`;
    /// `certificate` the refutation (nil past ``WavefrontWeaverSolver/certificateLimit`` entries).
    case stranded(solutionCount: Int, reachable: Int, work: Int, certificate: ProductRefutation?)
    /// The whole enumeration found no weaving placement; `work` is the visited node count and `certificate` the
    /// refutation (nil past ``WavefrontWeaverSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: a step would exceed the budget (`work` is the nodes plus states counted, at most the budget), the
    /// shared enumeration refused for a reason other than its budget (`work` 0), or, never expected, the start could
    /// not be packed or the target the step found does not weave on a second judgement (`work` the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Wavefront Weaver levels (see the file header for the rules).
public enum WavefrontWeaverSolver {
    /// The default work budget: 4,000,000 enumeration nodes plus discovered states (the largest fixed level of the
    /// model, r03-g18-duo, needs 1,405 + 3,512).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 enumeration nodes plus discovered states.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startState`) within `budget` units of work (enumeration
    /// nodes plus discovered states).
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``WavefrontWeaverPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer judgements, fixed search orders). Cost: at most `budget`
    /// units, each enumeration node one ``WavefrontWeaverField/firstViolation(_:prefix:)`` and each discovered state
    /// one decode, one move list, one transition per move and one ``WavefrontWeaverField/physicalJudge(_:_:)``, plus
    /// one judgement of the target and at most 32 judgements for the contrast; the certificate holds at most 65,536
    /// entries; memory one packed state and two parent records per discovered state.
    /// - Throws: ``WeaveSolverError/budget(_:)`` for a budget out of range, then ``WeaveSolverError/start(_:)``
    ///   ("board") for a start state that is not a board of the level.
    public static func solve(_ level: WavefrontWeaverLevel, start: WeaveState? = nil,
                             budget: Int = defaultBudget) throws(WeaveSolverError) -> WeaveSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: WeaveState = start ?? level.startState
        guard WavefrontWeaverPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let sizes: [Int] = WavefrontWeaverField.domainSizes(level)
        let search: ProductSearchOutcome
        do {
            search = try ProductSearch.run(
                domainSizes: sizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    WavefrontWeaverField.firstViolation(level, prefix: prefix)
                },
                onSolution: { (_: [Int]) -> Void in })
        } catch {
            // Domains hold 2 … 64 cells or 12 phases, at most 8 variables, and budget and keep limit are in range, so
            // only a budget the shared search refuses is expected here; any other refusal gives no verdict.
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        if !search.finished { return .undecided(work: search.work) }
        if search.solutionCount == 0 { return .unsolvable(work: search.work, certificate: search.refutation) }

        let searchWork: Int = search.work
        let remaining: Int = budget - searchWork
        guard remaining >= 1 else { return .undecided(work: searchWork) }
        let packed: PackedWeavePuzzle = PackedWeavePuzzle(level: level)
        // A board always packs (cells inside the lattice, phases 0 … 11, one of each per source); a miss (never
        // expected) gives no verdict rather than a trap.
        guard let startCode = packed.code(origin) else { return .undecided(work: searchWork) }
        let path: ShortestPathOutcome<PackedWeavePuzzle>
        do {
            path = try PuzzleShortestPath.search(
                packed, from: startCode, budget: remaining,
                isGoal: { (code: UInt64) -> Bool in packed.isSolved(code) })
        } catch {
            // Only a budget below 1 is refused, which the guard above excludes; no verdict, never a trap.
            return .undecided(work: searchWork)
        }

        switch path {
        case let .found(moves, code, explored):
            let total: Int = searchWork + explored
            let target: WeaveState = packed.state(code)
            guard WavefrontWeaverField.physicalJudge(level, target) == .woven else { return .undecided(work: total) }
            let witness: WeaveWitness = WeaveWitness(
                target: target, moves: moves, solutionCount: search.solutionCount, searchWork: searchWork,
                states: explored, contrast: contrast(level, target: target), certificate: search.refutation,
                contradictsFlag: level.certifiedImpossible)
            return moves.isEmpty ? .trivial(witness) : .solved(witness)
        case let .exhausted(explored):
            return .stranded(solutionCount: search.solutionCount, reachable: explored, work: searchWork + explored,
                             certificate: search.refutation)
        case let .unfinished(explored):
            return .undecided(work: searchWork + explored)
        }
    }

    // MARK: - Witness parts

    /// The first move of ``WavefrontWeaverPuzzle/moves(in:)`` from `target` that ``WavefrontWeaverPuzzle/apply(_:to:)``
    /// accepts and whose state does not weave, with ``WavefrontWeaverField/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`, clarification 5); nil when every allowed move still weaves or none is allowed.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 32 judgements (4 sources of 6 steps and 2
    /// turns each); not counted as work.
    static func contrast(_ level: WavefrontWeaverLevel, target: WeaveState) -> WeaveContrast? {
        let found: (move: WeaveMove, reason: WeaveJudgement)? = PuzzleContrast.first(
            WavefrontWeaverPuzzle(level: level), from: target,
            reason: { (state: WeaveState) -> WeaveJudgement? in
                let judgement: WeaveJudgement = WavefrontWeaverField.physicalJudge(level, state)
                return judgement == .woven ? nil : judgement
            })
        guard let found else { return nil }
        return WeaveContrast(move: found.move, reason: found.reason)
    }
}

// MARK: - Packed states (clarify Q2, research S4)

/// Wavefront Weaver over packed weave states, for the breadth-first step: the same moves in the same order and the
/// same `apply` as ``WavefrontWeaverPuzzle`` (delegated to ``WavefrontWeaverField/moves(_:_:)`` and
/// ``WavefrontWeaverField/applied(_:_:_:)`` on the decoded state), solved exactly when
/// ``WavefrontWeaverField/physicalJudge(_:_:)`` is `woven` (the solver's goal; `certifiedImpossible` ignored).
///
/// A state is one `UInt64`: per source k in order, bits 10k … 10k + 5 hold its cell index
/// (``WavefrontWeaverLevel/cellIndex(_:)``, x fastest, 0 … 63) and bits 10k + 6 … 10k + 9 its phase (0 … 11); at
/// most 40 bits for 4 sources, unused bits 0. Deterministic; cost O(sources² · (rocks + sources)) per call.
struct PackedWeavePuzzle: PuzzleRules {
    /// The packed code of a weave state.
    typealias State = UInt64
    /// Moves are the game's own moves, as in ``WavefrontWeaverPuzzle``.
    typealias Move = WeaveMove

    /// The bits per source: 10 (6 for the cell index, 4 for the phase).
    static let bitsPerSource: Int = 10
    /// The bits of a cell index: 6 (at most 64 cells).
    static let cellBits: Int = 6
    /// The mask of a cell index: 0x3F.
    static let cellMask: UInt64 = 0x3F
    /// The mask of a phase: 0xF.
    static let phaseMask: UInt64 = 0xF

    /// The adapter's id, distinct from ``WavefrontWeaverPuzzle/rulesID``.
    let rulesID: String = "r03-g18-wavefront-weaver-packed"
    /// The level whose lattice, sources, anchors, locks, rocks, targets and forbidden cells decide the results.
    let level: WavefrontWeaverLevel
    /// The lattice cells in ``WavefrontWeaverLevel/cells`` order (x fastest), computed once: the decode table.
    let cells: [GridPoint]
    /// The number of sources, 1 … 4.
    let sourceCount: Int

    /// The packed rules of `level`. Cost O(cells).
    init(level: WavefrontWeaverLevel) {
        self.level = level
        self.cells = level.cells
        self.sourceCount = level.sourceCells.count
    }

    /// The packed code of `state`, or nil when it does not hold one cell and one phase per source, a cell lies outside
    /// the lattice or a phase outside 0 … 11 (never for a board). Exact inverse of ``state(_:)`` on boards.
    /// Cost O(sources). Deterministic.
    func code(_ state: WeaveState) -> UInt64? {
        guard state.positions.count == sourceCount, state.phases.count == sourceCount else { return nil }
        var result: UInt64 = 0
        for source in 0..<sourceCount {
            guard let index = level.cellIndex(state.positions[source]) else { return nil }
            let phase: Int = state.phases[source]
            guard phase >= 0, phase < WavefrontWeaverLevel.steps else { return nil }
            let shift: UInt64 = UInt64(source * Self.bitsPerSource)
            let part: UInt64 = UInt64(index) | (UInt64(phase) << UInt64(Self.cellBits))
            result |= part << shift
        }
        return result
    }

    /// The weave state of `code`: per source its cell (``cells`` at the cell index; (−1, −1, −1), outside every
    /// lattice, for an index past the last cell, never for a code of a board) and its phase. Cost O(sources).
    /// Deterministic; never traps.
    func state(_ code: UInt64) -> WeaveState {
        var positions: [GridPoint] = []
        var phases: [Int] = []
        positions.reserveCapacity(sourceCount)
        phases.reserveCapacity(sourceCount)
        for source in 0..<sourceCount {
            let part: UInt64 = code >> UInt64(source * Self.bitsPerSource)
            let index: Int = Int(part & Self.cellMask)
            positions.append(index < cells.count ? cells[index] : GridPoint(x: -1, y: -1, z: -1))
            phases.append(Int((part >> UInt64(Self.cellBits)) & Self.phaseMask))
        }
        return WeaveState(positions: positions, phases: phases)
    }

    /// The allowed moves of the decoded state (``WavefrontWeaverField/moves(_:_:)``), in the same order as
    /// ``WavefrontWeaverPuzzle/moves(in:)``. Deterministic; cost as the field's move list.
    func moves(in state: UInt64) -> [WeaveMove] {
        WavefrontWeaverField.moves(level, self.state(state))
    }

    /// The code after `move` (``WavefrontWeaverField/applied(_:_:_:)`` on the decoded state, encoded again), or nil
    /// exactly where that move is not allowed. Deterministic; cost as the field's transition.
    func apply(_ move: WeaveMove, to state: UInt64) -> UInt64? {
        guard let moved = WavefrontWeaverField.applied(level, self.state(state), move) else { return nil }
        return code(moved)
    }

    /// Whether the decoded state weaves physically (``WavefrontWeaverField/physicalJudge(_:_:)`` is `woven`; the flag
    /// is ignored, so the search can find a witness that contradicts it). Deterministic; cost one judgement.
    func isSolved(_ state: UInt64) -> Bool {
        WavefrontWeaverField.physicalJudge(level, self.state(state)) == .woven
    }
}
