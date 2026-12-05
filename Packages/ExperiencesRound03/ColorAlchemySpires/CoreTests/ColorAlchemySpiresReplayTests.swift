// ColorAlchemySpiresReplayTests — feature R03-G05-02 T-R03G0502-009 and T-R03G0502-011 (agent C) (FR-R03G0502-008
// … 010, 012; SC-R03G0502-004 … 006; clarifications 3 and 6 and the second pass; research D7, D8, D10; analysis
// amendment A2; contracts/color-alchemy-spires-solver.md). The public checks of Color Alchemy Spires' solver output,
// the replay digest and the shared pipeline:
// - Certificates: every certificate of the proof levels is accepted by `verifyCertificate`, which returns the count of
//   an independent brute force over every stacking (each plinth every `BoundedStacks` rank) judged only by
//   `ColorAlchemySpiresPuzzle.isSolved`; cas-r-unique is proven unique (1), cas-01-pair multi-solution (4) and
//   cas-10-impossible unsolvable (0). The replay's own decision depths equal hand-worked values on 3 levels and the
//   solver's on every proof level. Refused: domain sizes of another level (size), a dead end whose constraint holds,
//   a dead end on a beam whose prefix is shorter than the beam's depth, a dead end hiding a solving stacking under
//   every constraint number (notViolated), a removed entry (gap), a repeated entry (overlap) and a dead end expanded
//   into listed stackings that do not solve (notSolved).
// - Contrast: every reported contrast is the first `ColorAlchemySpiresField.moves` move from the target that the
//   puzzle accepts and that does not solve, and its reason equals the judge's reason for its board; where the witness
//   moves + 1 < budget and the level is not `certifiedImpossible`, the witness actions, the contrast and a commit give
//   exactly `blocked(reason)`. cas-r-quiet solved from a full start reports `noContrast` (any witness with at least
//   one move has a contrast: undoing its last move gives a nearer board, which cannot solve).
// - Witness checks: `verify` is true for every witness the play can follow within the budget; false for a dropped
//   move, a target off by one disc, a witness needing more moves than the budget (cas-r-two-tight) and a witness on a
//   level marked `certifiedImpossible` (cas-r-unique-marked). `actions(for:)` gives the stated list.
// - Replay digest: a fixed 20-action list on cas-08-mixed (places, lifts, 6 refusals, undo, redo, restart, commits)
//   has a pinned digest; it equals `FingerprintChain.digest` of the fingerprints collected here and the SHA-256 of
//   their LF-joined text; one changed action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness moves, budget maxLength = move count,
//   maxBranching = plinths · (kinds + 1) and nodeBudget 1,000,000 (amendment A2), gives `valid` with shortest equal to
//   the move count on at least 5 small levels; `pipelineParts` gives (moves, move count, work).
//
// Pinning rule (tasks.md T-R03G0502-011): a pinned value "RECORD" prints the computed digest and records an issue; the
// lead pins the value after two host runs agree.
//
// Proof levels (each at most 4,096 stackings): cas-01-pair, cas-mix and cas-diagonal of the level tests, the small
// level of the puzzle tests and the six levels defined here. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresReplayTests {
    typealias Action = ColorAlchemySpiresAction
    typealias Play = ColorAlchemySpiresPlay
    typealias Level = ColorAlchemySpiresLevel
    typealias Puzzle = ColorAlchemySpiresPuzzle
    typealias Replay = ColorAlchemySpiresReplay
    typealias Solver = ColorAlchemySpiresSolver
    typealias LT = ColorAlchemySpiresLevelTests

    /// The pinned digest of ``script()`` on cas-08-mixed, recorded 2026-12-04 after two agreeing host runs
    /// (T-R03G0502-011).
    static let pinnedDigest: String = "c428d11d9e25b4c9424c05925fc894e8d20586c13298a09e87dcb660f5a261c6"

    /// The largest stacking space the brute force walks: 4,096.
    static let bruteForceLimit: Int = 4_096

    // MARK: - Levels

    /// cas-r-unique: 2 × 2, 1 height, one kind δ 3 × 1; beam 0 along row 0 (0 → 3) needs the disc on c0 or c1, beam 1
    /// down column 0 (0 → 0) forbids it on c0 or c2. Only [[], [0], [], []] solves (16 stackings). Decision depths:
    /// tray 1; row 0 (c0, c1) 2; column 0 (c0, c2) 3; pairs (0,1) 2, (0,2) 3, (1,3) 4, (2,3) 4.
    static func unique(id: String = "cas-r-unique", certifiedImpossible: Bool = false) throws -> Level {
        try Level(id: id, rows: 2, columns: 2, heights: 1, cells: LT.board(4), tray: [LT.kind(3, 1)],
                  beams: [LT.row(0, height: 0, 0, 3), LT.column(0, height: 0, 0, 0)], budget: 4,
                  certifiedImpossible: certifiedImpossible)
    }

    /// cas-r-two: 2 × 2, 1 height, one kind δ 3 × 2; rows 0 and 1 each need exactly one disc (0 → 3), and a column
    /// may not hold two (same kind, same height). Solutions: discs on c0 and c3, or on c1 and c2; both need 2 places.
    static func two(id: String = "cas-r-two", budget: Int = 4) throws -> Level {
        try Level(id: id, rows: 2, columns: 2, heights: 1, cells: LT.board(4), tray: [LT.kind(3, 2)],
                  beams: [LT.row(0, height: 0, 0, 3), LT.row(1, height: 0, 0, 3)], budget: budget)
    }

    /// cas-r-rock: 2 × 3, 1 height, a rock on c4, kinds δ 2 × 2 and δ 5 × 1, a starting δ 2 disc on c0; row 0
    /// (0 → 7) needs one δ 2 and one δ 5 among c0 … c2, column 2 (1 → 3) one δ 2 on c2 or c5 (243 stackings).
    /// Plinths c0, c1, c2, c3, c5 are variables 0 … 4.
    static func rockLevel() throws -> Level {
        try Level(id: "cas-r-rock", rows: 2, columns: 3, heights: 1,
                  cells: LT.board(6, [(0, LT.plinth([0])), (4, LT.rock())]), tray: [LT.kind(2, 2), LT.kind(5, 1)],
                  beams: [LT.row(0, height: 0, 0, 7), LT.column(2, height: 0, 1, 3)], budget: 6)
    }

    /// cas-r-fixed: 2 × 3, 1 height, a fixed spire [1] (δ 6) on c0, kinds δ 1 × 2 and δ 6 × 1; row 0 (0 → 7) needs
    /// one δ 1 on c1, column 2 (0 → 0) leaves c2 and c5 empty; c3 may hold δ 1 and c4 δ 6 (4 solutions, 243
    /// stackings).
    static func fixedLevel() throws -> Level {
        try Level(id: "cas-r-fixed", rows: 2, columns: 3, heights: 1, cells: LT.board(6, [(0, LT.fixed([1]))]),
                  tray: [LT.kind(1, 2), LT.kind(6, 1)],
                  beams: [LT.row(0, height: 0, 0, 7), LT.column(2, height: 0, 0, 0)], budget: 6)
    }

    /// cas-r-tall: 2 × 2, 2 heights, one kind δ 4 × 3; row 0 at height 1 (0 → 4) needs a two-disc stack on exactly
    /// one of c0 and c1 (81 stackings).
    static func tall() throws -> Level {
        try Level(id: "cas-r-tall", rows: 2, columns: 2, heights: 2, cells: LT.board(4), tray: [LT.kind(4, 3)],
                  beams: [LT.row(0, height: 1, 0, 4)], budget: 6)
    }

    /// cas-r-quiet: 2 × 2, 2 heights, one plinth c0 between rocks, kinds δ 3 × 1 and δ 5 × 1; row 0 at height 0
    /// (0 → 3) needs kind 0 at the bottom of c0. Solutions [0] and [0, 1] (7 stackings, two of them overdrawn).
    static func quiet() throws -> Level {
        try Level(id: "cas-r-quiet", rows: 2, columns: 2, heights: 2,
                  cells: [LT.plinth(), LT.rock(), LT.rock(), LT.rock()], tray: [LT.kind(3, 1), LT.kind(5, 1)],
                  beams: [LT.row(0, height: 0, 0, 3)], budget: 4)
    }

    /// The proof levels: every one has at most 4,096 stackings and a solving stacking.
    static func proofLevels() throws -> [Level] {
        var result: [Level] = []
        result.append(try LT.pair())
        result.append(try LT.mixLevel())
        result.append(try LT.diagonalLevel())
        result.append(try SpirePuzzleFixture.small(id: "cas-r-small"))
        result.append(try unique())
        result.append(try two())
        result.append(try rockLevel())
        result.append(try fixedLevel())
        result.append(try tall())
        result.append(try quiet())
        return result
    }

    // MARK: - Helpers

    /// The number of stackings of `level` (domain size to the power of the plinth count), or nil above
    /// ``bruteForceLimit``.
    static func stackingCount(_ level: Level) -> Int? {
        guard let size = BoundedStacks.count(alphabet: level.tray.count, maxHeight: level.heights) else { return nil }
        var total: Int = 1
        for cell in 0..<level.cells.count where level.isBuildable(cell) {
            total *= size
            if total > bruteForceLimit { return nil }
        }
        return total
    }

    /// The independent brute force: the number of stackings (every plinth every `BoundedStacks` rank, overdrawn ones
    /// included; rocks empty, fixed spires as stored) that `ColorAlchemySpiresPuzzle.isSolved` accepts; nil above
    /// 4,096 stackings.
    static func bruteForceCount(_ level: Level) -> Int? {
        guard let total = stackingCount(level),
              let size = BoundedStacks.count(alphabet: level.tray.count, maxHeight: level.heights) else { return nil }
        var plinths: [Int] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) { plinths.append(cell) }
        let puzzle: Puzzle = Puzzle(level: level)
        var ranks: [Int] = Array(repeating: 0, count: plinths.count)
        var solved: Int = 0
        for _ in 0..<total {
            var cells: [[Int]] = []
            for cell in level.cells { cells.append(cell.kind == .fixed ? cell.stack : []) }
            for (position, cell) in plinths.enumerated() {
                cells[cell] = BoundedStacks.stack(at: ranks[position], alphabet: level.tray.count,
                                                  maxHeight: level.heights) ?? []
            }
            if puzzle.isSolved(SpireStacks(cells: cells)) { solved += 1 }
            var position: Int = plinths.count - 1
            while position >= 0 {
                ranks[position] += 1
                if ranks[position] < size { break }
                ranks[position] = 0
                position -= 1
            }
        }
        return solved
    }

    /// The solver's witness and certificate of `level` from `start`: the witness of a solved or trivial result (nil
    /// otherwise) and the certificate of the witness or of an unsolvable result (nil when undecided or not kept).
    static func outcome(_ level: Level,
                        start: SpireStacks? = nil) throws -> (witness: SpireWitness?, certificate: ProductRefutation?) {
        switch try Solver.solve(level, start: start) {
        case .solved(let found), .trivial(let found):
            return (witness: found, certificate: found.certificate)
        case .unsolvable(_, let certificate):
            return (witness: nil, certificate: certificate)
        case .undecided:
            return (witness: nil, certificate: nil)
        }
    }

    /// The solver's witness of `level` (solved or trivial), or nil.
    static func witness(_ level: Level) throws -> SpireWitness? {
        try outcome(level).witness
    }

    /// The certificate the solver gives for `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: SpireWitness, target: SpireStacks, moves: [SpireMove]) -> SpireWitness {
        SpireWitness(target: target, moves: moves, changedPlinths: witness.changedPlinths,
                     solvingStackings: witness.solvingStackings, work: witness.work, contrast: witness.contrast,
                     certificate: witness.certificate)
    }

    /// The refusal of `certificate` for `level`, or nil when it is accepted.
    static func refusal(_ level: Level, _ certificate: ProductRefutation) -> RefutationError? {
        do {
            _ = try Replay.verifyCertificate(level, certificate)
            return nil
        } catch {
            return error
        }
    }

    /// Every full setting that starts with `prefix`, in odometer order over the remaining domains.
    static func expanded(_ prefix: [Int], sizes: [Int]) -> [[Int]] {
        var tail: [Int] = Array(repeating: 0, count: sizes.count - prefix.count)
        var result: [[Int]] = []
        while true {
            result.append(prefix + tail)
            var position: Int = tail.count - 1
            while position >= 0 {
                tail[position] += 1
                if tail[position] < sizes[prefix.count + position] { break }
                tail[position] = 0
                position -= 1
            }
            if position < 0 { return result }
        }
    }

    /// The play action of a puzzle move at `tick`.
    static func action(_ move: SpireMove, tick: Int) -> Action {
        switch move {
        case .place(let cell, let kind): .place(cell: cell, kind: kind, tick: tick)
        case .lift(let cell): .lift(cell: cell, tick: tick)
        }
    }

    // MARK: - Certificates (T-R03G0502-009)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        for level in try Self.proofLevels() {
            guard let expected = Self.bruteForceCount(level) else {
                Issue.record("\(level.id): more than 4,096 stackings")
                continue
            }
            let found: (witness: SpireWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == expected, "\(level.id): proven count")
            #expect(certificate.solutions.count == expected, "\(level.id): listed solutions")
            if let witness = found.witness {
                #expect(witness.solvingStackings == expected, "\(level.id): solving stackings")
                #expect(witness.isUnique == (expected == 1), "\(level.id): uniqueness flag")
            } else {
                Issue.record("\(level.id): every proof level is solvable")
            }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        #expect(checked >= 10)
        #expect(unique >= 1)
        #expect(multiple >= 1)
    }

    @Test func impossibleLevelIsProvenUnsolvable() throws {
        let level: Level = try LT.impossible()
        switch try Solver.solve(level) {
        case .unsolvable(_, let kept):
            guard let certificate = kept else {
                Issue.record("cas-10-impossible: no certificate kept")
                return
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == 0)
            #expect(certificate.solutions.isEmpty)
            let sizes: [Int] = Array(repeating: 2, count: 23)
            #expect(certificate.domainSizes == sizes, "23 plinths, stacks [] and [0]")
        default:
            Issue.record("cas-10-impossible must be unsolvable")
        }
    }

    @Test func uniqueAndMultiSolutionLevelsAreProven() throws {
        let unique: Level = try Self.unique()
        let pair: Level = try LT.pair()
        let fixed: Level = try Self.fixedLevel()
        let cases: [(Level, Int)] = [(unique, 1), (pair, 4), (fixed, 4)]
        for (level, count) in cases {
            #expect(Self.bruteForceCount(level) == count, "\(level.id): brute force")
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
            #expect(certificate.solutions.count == count, "\(level.id): listed solutions")
        }
        // The only solution of cas-r-unique: c1 holds [0] (rank 1), the others are empty (rank 0).
        let solutions: [[Int]] = try Self.certificate(unique)?.solutions ?? []
        let expected: [[Int]] = [[0, 1, 0, 0]]
        #expect(solutions == expected)
        guard let found = try Self.witness(unique) else {
            Issue.record("cas-r-unique is solvable")
            return
        }
        #expect(found.isUnique)
        #expect(found.target == LT.stacks(4, [(1, [0])]))
        let moves: [SpireMove] = [.place(cell: 1, kind: 0)]
        #expect(found.moves == moves)
    }

    @Test func decisionDepthsAreComputedFromTheBoard() throws {
        // cas-r-unique: tray 1; row 0 (c0, c1) 2; column 0 (c0, c2) 3; pairs (0,1) 2, (0,2) 3, (1,3) 4, (2,3) 4.
        let uniqueExpected: [Int] = [1, 2, 3, 2, 3, 4, 4]
        #expect(Replay.decisionDepths(try Self.unique()) == uniqueExpected)
        // cas-mix: two tray kinds, then the same beams and pairs as cas-r-unique.
        let mixExpected: [Int] = [1, 1, 2, 3, 2, 3, 4, 4]
        #expect(Replay.decisionDepths(try LT.mixLevel()) == mixExpected)
        // cas-r-rock: variables c0 0, c1 1, c2 2, c3 3, c5 4 (c4 is a rock). Row 0 (c0 … c2) 3, column 2 (c2, c5) 5;
        // pairs (0,1) 2, (0,3) 4, (1,2) 3, (1,4) 2, (2,5) 5, (3,4) 4, (4,5) 5.
        let rock: Level = try Self.rockLevel()
        let rockDependencies: [[Int]] = [
            [0, 1, 2, 3, 4], [0, 1, 2, 3, 4], [0, 1, 2], [2, 4], [0, 1], [0, 3], [1, 2], [1], [2, 4], [3], [4],
        ]
        #expect(Replay.dependencies(rock) == rockDependencies)
        let rockExpected: [Int] = [1, 1, 3, 5, 2, 4, 3, 2, 5, 4, 5]
        #expect(Replay.decisionDepths(rock) == rockExpected)
        var levels: [Level] = try Self.proofLevels()
        levels.append(try LT.impossible())
        for level in levels {
            let depths: [Int] = Replay.decisionDepths(level)
            #expect(depths == Solver.decisionDepths(level), "\(level.id): solver depths")
            #expect(depths.count == Replay.constraintCount(level), "\(level.id): constraint count")
            #expect(depths.count == Solver.constraintCount(level), "\(level.id): solver count")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        guard let certificate = try Self.certificate(try Self.unique()) else {
            Issue.record("no cas-r-unique certificate")
            return
        }
        let error: RefutationError? = Self.refusal(try Self.rockLevel(), certificate)
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
    }

    @Test func deadEndWhoseConstraintHoldsIsRefused() throws {
        let level: Level = try Self.unique()
        let sizes: [Int] = [2, 2, 2, 2]
        // Constraint 1 is the row beam (depth 2). [0, 0] leaves row 0 empty (hue 0, violated); [0, 1] puts the disc
        // on c1 (hue 3), so the beam holds there.
        var entries: [RefutationEntry] = []
        for first in 0..<2 {
            for second in 0..<2 { entries.append(.deadEnd(prefix: [first, second], constraint: 1)) }
        }
        let tampered: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: entries)
        #expect(Self.refusal(level, tampered) == RefutationError.notViolated(entry: 1))
        // A constraint number outside the list is never violated.
        for constraint in [-1, Replay.constraintCount(level)] {
            let outside: ProductRefutation = ProductRefutation(
                domainSizes: sizes, entries: [.deadEnd(prefix: [], constraint: constraint)])
            #expect(Self.refusal(level, outside) == RefutationError.notViolated(entry: 0), "constraint \(constraint)")
        }
    }

    @Test func beamDeadEndBeforeItsDepthIsRefused() throws {
        let level: Level = try Self.unique()
        let sizes: [Int] = [2, 2, 2, 2]
        // The empty board fails the row beam, but the beam (depth 2) is not decided by a prefix of 0 or 1 plinths.
        #expect(!ColorAlchemySpiresField.beamHolds(level, beam: 0, stacks: LT.stacks(4)))
        let root: ProductRefutation = ProductRefutation(domainSizes: sizes,
                                                        entries: [.deadEnd(prefix: [], constraint: 1)])
        #expect(Self.refusal(level, root) == RefutationError.notViolated(entry: 0))
        let short: ProductRefutation = ProductRefutation(
            domainSizes: sizes, entries: [.deadEnd(prefix: [0], constraint: 1), .deadEnd(prefix: [1], constraint: 1)])
        let error: RefutationError? = Self.refusal(level, short)
        #expect(error == RefutationError.notViolated(entry: 0))
        #expect(error?.reasonCode == "vc.refutation.notViolated")
        // The tray (depth 1) is not decided at the root either, even on an overdrawn completion.
        let tray: ProductRefutation = ProductRefutation(domainSizes: sizes,
                                                        entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(Self.refusal(level, tray) == RefutationError.notViolated(entry: 0))
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        for level in [try Self.unique(), try LT.pair()] {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            var index: Int = -1
            var setting: [Int] = []
            for (position, entry) in certificate.entries.enumerated() {
                if case .solution(let found) = entry {
                    index = position
                    setting = found
                    break
                }
            }
            #expect(index >= 0, "\(level.id): a listed solution")
            if index < 0 { continue }
            for constraint in 0...Replay.constraintCount(level) {
                var entries: [RefutationEntry] = certificate.entries
                entries[index] = .deadEnd(prefix: setting, constraint: constraint)
                let tampered: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                    entries: entries)
                #expect(Self.refusal(level, tampered) == RefutationError.notViolated(entry: index),
                        "\(level.id): constraint \(constraint)")
            }
        }
    }

    @Test func gapIsRefused() throws {
        let pair: Level = try LT.pair()
        guard let certificate = try Self.certificate(pair) else {
            Issue.record("no cas-01-pair certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        if certificate.entries.count < 3 { return }
        var entries: [RefutationEntry] = certificate.entries
        entries.remove(at: 1)
        let error: RefutationError? = Self.refusal(pair, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                           entries: entries))
        #expect(error == RefutationError.gap(entry: 1))
        #expect(error?.reasonCode == "vc.refutation.gap")
    }

    @Test func overlapIsRefused() throws {
        let pair: Level = try LT.pair()
        guard let certificate = try Self.certificate(pair) else {
            Issue.record("no cas-01-pair certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        if certificate.entries.count < 3 { return }
        var entries: [RefutationEntry] = certificate.entries
        entries.insert(entries[1], at: 2)
        let error: RefutationError? = Self.refusal(pair, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                           entries: entries))
        #expect(error == RefutationError.overlap(entry: 2))
        #expect(error?.reasonCode == "vc.refutation.overlap")
    }

    @Test func unsolvedListedSolutionIsRefused() throws {
        let pair: Level = try LT.pair()
        guard let certificate = try Self.certificate(pair) else {
            Issue.record("no cas-01-pair certificate")
            return
        }
        var index: Int = -1
        var prefix: [Int] = []
        for (position, entry) in certificate.entries.enumerated() {
            if case .deadEnd(let found, _) = entry {
                index = position
                prefix = found
                break
            }
        }
        #expect(index >= 0)
        if index < 0 { return }
        var entries: [RefutationEntry] = certificate.entries
        entries.remove(at: index)
        var insert: Int = index
        for setting in Self.expanded(prefix, sizes: certificate.domainSizes) {
            entries.insert(.solution(setting), at: insert)
            insert += 1
        }
        let error: RefutationError? = Self.refusal(pair, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                           entries: entries))
        #expect(error == RefutationError.notSolved(entry: index))
        #expect(error?.reasonCode == "vc.refutation.notSolved")
        // Every stacking listed as a solution: the empty board (first) does not solve.
        var all: [RefutationEntry] = []
        for setting in Self.expanded([], sizes: certificate.domainSizes) { all.append(.solution(setting)) }
        let listed: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes, entries: all)
        #expect(Self.refusal(pair, listed) == RefutationError.notSolved(entry: 0))
    }

    // MARK: - Contrast (T-R03G0502-009)

    @Test func contrastIsTheFirstFailingMoveWithTheJudgesReason() throws {
        var contrasts: Int = 0
        var blocked: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id): solvable")
                continue
            }
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): a witness with moves always has a contrast")
                continue
            }
            let puzzle: Puzzle = Puzzle(level: level)
            var firstFailing: SpireMove? = nil
            for move in ColorAlchemySpiresField.moves(level) {
                guard let next = puzzle.apply(move, to: found.target) else { continue }
                if !puzzle.isSolved(next) {
                    firstFailing = move
                    break
                }
            }
            #expect(firstFailing == contrast.move, "\(level.id): first failing move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            #expect(!puzzle.isSolved(moved), "\(level.id): the contrast does not solve")
            let judged: SpireBlock? = ColorAlchemySpiresField.judge(level, stacks: moved).reason
            #expect(judged == contrast.reason, "\(level.id): reason of the judgement")
            contrasts += 1

            var actions: [Action] = Replay.actions(for: found)
            actions.removeLast()
            let n: Int = actions.count
            actions.append(Self.action(contrast.move, tick: n + 1))
            actions.append(.commit(tick: n + 2))
            var play: Play = Play(level: level)
            var refused: Int = 0
            for action in actions {
                if case .failure = play.apply(action) { refused += 1 }
            }
            if found.moveCount + 1 < level.budget && !level.certifiedImpossible {
                #expect(refused == 0, "\(level.id): every action accepted")
                #expect(play.state.status == .blocked(contrast.reason), "\(level.id): blocked by the contrast")
                blocked += 1
            } else {
                #expect(play.state.status != .solved, "\(level.id): the contrast never solves")
            }
        }
        #expect(contrasts >= 8)
        #expect(blocked >= 5)
    }

    @Test func quietLevelContrastIsTheLift() throws {
        let level: Level = try Self.quiet()
        guard let found = try Self.witness(level) else {
            Issue.record("cas-r-quiet is solvable")
            return
        }
        // From the empty start: place kind 0 on c0. From [0]: place 0 has no disc left, place 1 still solves, and
        // the lift empties the beam's cell.
        #expect(found.target == SpireStacks(cells: [[0], [], [], []]))
        #expect(found.moveCount == 1)
        #expect(found.contrast == SpireContrast(move: .lift(cell: 0), reason: .wrongHue(beam: 0)))
    }

    @Test func fullQuietStartHasNoContrast() throws {
        let level: Level = try Self.quiet()
        let start: SpireStacks = SpireStacks(cells: [[0, 1], [], [], []])
        let result: SpireSolverResult = try Solver.solve(level, start: start)
        guard case .trivial(let found) = result else {
            Issue.record("a solving start gives a trivial witness, got \(result)")
            return
        }
        #expect(found.moveCount == 0)
        #expect(found.target == start)
        #expect(found.contrast == nil, "noContrast")
        // c0 is full, so both places are refused; the lift leaves [0], which still solves.
        let puzzle: Puzzle = Puzzle(level: level)
        var accepted: Int = 0
        for move in ColorAlchemySpiresField.moves(level) {
            guard let next = puzzle.apply(move, to: start) else { continue }
            #expect(puzzle.isSolved(next), "move \(move) still solves")
            accepted += 1
        }
        #expect(accepted == 1)
        if let certificate = found.certificate {
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == 2)
        } else {
            Issue.record("cas-r-quiet: certificate kept")
        }
    }

    // MARK: - Witness checks (T-R03G0502-009)

    @Test func everyWitnessVerifies() throws {
        var verified: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level) else { continue }
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let parts: (solution: [SpireMove], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.shortest == found.moves.count, "\(level.id): move count")
        }
        #expect(verified >= 8)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [SpireMove] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one move dropped")
            var first: Int = -1
            for cell in 0..<level.cells.count where level.isBuildable(cell) {
                first = cell
                break
            }
            var target: SpireStacks = found.target
            if target.cells[first].isEmpty {
                target.cells[first].append(0)
            } else {
                target.cells[first].removeLast()
            }
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one disc")
            tampered += 1
        }
        #expect(tampered >= 8)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // Both solutions of cas-r-two place two discs; with a budget of 1 the play refuses the second place.
        let tight: Level = try Self.two(id: "cas-r-two-tight", budget: 1)
        guard let found = try Self.witness(tight) else {
            Issue.record("cas-r-two-tight is solvable")
            return
        }
        #expect(found.moveCount == 2)
        #expect(found.moveCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        var play: Play = Play(level: tight)
        var reasons: [SpireRejectReason] = []
        for action in Replay.actions(for: found) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [SpireRejectReason] = [.budgetExhausted]
        #expect(reasons == expectedReasons)
        #expect(play.state.status != .solved)
        let roomy: Level = try Self.two(id: "cas-r-two-tight", budget: 2)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let unique: Level = try Self.unique()
        guard let found = try Self.witness(unique) else {
            Issue.record("cas-r-unique is solvable")
            return
        }
        #expect(Replay.verify(unique, witness: found))
        let marked: Level = try Self.unique(id: "cas-r-unique-marked", certifiedImpossible: true)
        #expect(!Replay.verify(marked, witness: found))
        var play: Play = Play(level: marked)
        for action in Replay.actions(for: found) { _ = play.apply(action) }
        #expect(play.state.status == .failed(.impossible))
    }

    @Test func actionListIsAsStated() throws {
        let target: SpireStacks = LT.stacks(4, [(1, [0])])
        let moves: [SpireMove] = [.place(cell: 0, kind: 0), .lift(cell: 0), .place(cell: 1, kind: 0)]
        let witness: SpireWitness = SpireWitness(target: target, moves: moves, changedPlinths: 1, solvingStackings: 1,
                                                 work: 1, contrast: nil, certificate: nil)
        let expected: [Action] = [
            .place(cell: 0, kind: 0, tick: 1), .lift(cell: 0, tick: 2), .place(cell: 1, kind: 0, tick: 3),
            .commit(tick: 4),
        ]
        #expect(Replay.actions(for: witness) == expected)
        // Three moves for a distance of 1: refused by the count check, though the play would solve.
        #expect(!Replay.verify(try Self.unique(), witness: witness))
        let none: SpireWitness = SpireWitness(target: target, moves: [], changedPlinths: 0, solvingStackings: 1,
                                              work: 1, contrast: nil, certificate: nil)
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none) == commitOnly)
    }

    // MARK: - Replay digest (T-R03G0502-011)

    /// The fixed 20 actions on cas-08-mixed (4 × 4, 2 heights; fixed c0 [2] and c15 [1, 3], rocks c5 and c10, a
    /// starting [0] on c3; kinds δ 1, 3, 6, 10; budget 20). Comments give the board change and the moves spent;
    /// 6 are refused.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.place(cell: 1, kind: 0, tick: 1))     // c1 [0], 1 move
        s.append(.place(cell: 1, kind: 1, tick: 2))     // c1 [0, 1], 2 moves
        s.append(.place(cell: 1, kind: 2, tick: 3))     // refused: stack full
        s.append(.lift(cell: 3, tick: 3))               // c3 [], 3 moves
        s.append(.place(cell: 5, kind: 0, tick: 4))     // refused: rock
        s.append(.undo(tick: 4))                        // c3 [0], 2 moves
        s.append(.redo(tick: 5))                        // c3 [], 3 moves
        s.append(.place(cell: 6, kind: 3, tick: 6))     // c6 [3], 4 moves
        s.append(.commit(tick: 7))                      // blocked: column 3 arrives with hue 11, not 1
        s.append(.place(cell: 2, kind: 0, tick: 6))     // refused: stale tick
        s.append(.restart(tick: 8))                     // the start, 0 moves
        s.append(.place(cell: 99, kind: 0, tick: 9))    // refused: unknown control
        s.append(.undo(tick: 9))                        // back to the blocked board, 4 moves
        s.append(.lift(cell: 1, tick: 10))              // c1 [0], 5 moves
        s.append(.place(cell: 0, kind: 1, tick: 10))    // refused: fixed spire
        s.append(.place(cell: 4, kind: 4, tick: 11))    // refused: unknown kind
        s.append(.place(cell: 4, kind: 2, tick: 11))    // c4 [2], 6 moves
        s.append(.undo(tick: 12))                       // c4 [], 5 moves
        s.append(.redo(tick: 12))                       // c4 [2], 6 moves
        s.append(.commit(tick: 13))                     // blocked again by beam 1
        return s
    }

    /// The fingerprints of a fresh play of `level`, then after each action, collected here.
    static func fingerprints(_ level: Level, actions: [Action]) -> [String] {
        var play: Play = Play(level: level)
        var lines: [String] = [play.state.fingerprint]
        for action in actions {
            _ = play.apply(action)
            lines.append(play.state.fingerprint)
        }
        return lines
    }

    @Test func scriptMixesPlacesLiftsRefusalsUndoRedoRestartAndCommits() throws {
        let level: Level = try LT.mixed()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: [Int] = []
        var reasons: [SpireRejectReason] = []
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                refused.append(index)
                reasons.append(rejection.reason)
            }
            if index == 8 {
                #expect(play.state.status == .blocked(.wrongHue(beam: 1)), "the first commit blocks")
            }
            if index == 10 {
                #expect(play.state.stacks == level.startStacks, "restart returns to the start")
                #expect(play.state.movesSpent == 0)
            }
        }
        let expectedRefused: [Int] = [2, 4, 9, 11, 14, 15]
        #expect(refused == expectedRefused)
        let expectedReasons: [SpireRejectReason] = [.stackFull, .rock, .staleTick, .unknownControl, .fixedSpire,
                                                    .unknownKind]
        #expect(reasons == expectedReasons)
        var expectedStacks: SpireStacks = level.startStacks
        expectedStacks.cells[1] = [0]
        expectedStacks.cells[3] = []
        expectedStacks.cells[4] = [2]
        expectedStacks.cells[6] = [3]
        #expect(play.state.stacks == expectedStacks)
        #expect(play.state.movesSpent == 6)
        #expect(play.state.status == .blocked(.wrongHue(beam: 1)))
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try LT.mixed()
        let hash: String = Replay.digest(level, actions: Self.script())
        if Self.pinnedDigest == "RECORD" {
            print("ColorAlchemySpiresReplayTests pin digest: \(hash)")
            Issue.record("replay digest not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try LT.mixed()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        let lines: [String] = Self.fingerprints(level, actions: actions)
        #expect(lines.count == 21)
        #expect(value == FingerprintChain.digest(lines))
        var text: String = ""
        for line in lines {
            #expect(line.count == 64)
            text += line + "\n"
        }
        #expect(value == StableHash.sha256Hex(Array(text.utf8)))
        #expect(value.count == 64)
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).state.fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try LT.mixed()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        #expect(Replay.digest(level, actions: actions) == first)
        var changed: [Action] = actions
        changed[0] = .place(cell: 1, kind: 1, tick: 1)
        #expect(Replay.digest(level, actions: changed) != first)
        var lateChanged: [Action] = actions
        lateChanged[16] = .place(cell: 4, kind: 1, tick: 11)
        #expect(Replay.digest(level, actions: lateChanged) != first)
    }

    // MARK: - Shared pipeline (T-R03G0502-011)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level), found.moveCount >= 1 else { continue }
            let rules: Puzzle = Puzzle(level: level)
            let plinths: Int = Replay.plinths(level).count
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.moveCount,
                                                            maxBranching: plinths * (level.tray.count + 1),
                                                            nodeBudget: 1_000_000)
            let puzzle: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startStacks, solution: found.moves, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzle, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryMovesCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [SpireMove], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.moves.count, "\(level.id): shortest is the move count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked >= 8)
    }
}
