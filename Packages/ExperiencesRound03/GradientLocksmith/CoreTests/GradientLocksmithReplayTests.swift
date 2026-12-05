// GradientLocksmithReplayTests — feature R03-G06-02 T-R03G0602-008 and T-R03G0602-010 (agent C) (FR-R03G0602-004,
// 008 … 010, 012; SC-R03G0602-004 … 007; second-pass clarifications 1, 4 and 5; research D6, D7, D9, D10; analysis
// amendments A1 and A3; contracts/gradient-locksmith-solver.md). The public checks of Gradient Locksmith's solver
// output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the proof levels (and of gl-10-twelve and r03-g06-cx-handedness, unsolvable)
//   is accepted by `verifyCertificate`, which returns the count of an independent brute force over every free-wheel
//   value vector (settings through `prefixOffsets`, judged only by `GradientLocksmithPuzzle.isSolved`); the fixtures
//   are unique (1), gl-r-pair (2), gl-r-three (3) and gl-r-quiet (4) multi-solution. Three hand-written certificates
//   (fx-small, cx-exclusion with a seam-place dead end, gl-r-quiet) are accepted and equal the solver's. The replay's
//   own decision depths equal hand-worked values on 4 levels and the solver's on every proof level. Refused: domain
//   sizes of another level (size), a dead end whose constraint holds (a held pin, a seam place without a conflict, a
//   pinned seam place, a number outside the list), a dead end before its depth (a pin on seam 1 at a prefix of one
//   wheel, a seam place and a pin at the root, each failing in the judgement), a dead end hiding an opening setting
//   under every constraint number (notViolated), a removed entry (gap), a repeated entry (overlap) and a listed
//   solution that does not open (notSolved).
// - Contrast: every reported contrast is the first `GradientLocksmithPuzzle.moves(in:)` move from the target that the
//   puzzle accepts and that does not open, and its reason equals the judgement's reason for its setting; where the
//   witness turns + 1 < budget and the level is not `certifiedImpossible`, the witness actions, the contrast as one
//   action and a commit give exactly `blocked(reason)`. gl-r-quiet solved from an opening start whose two neighbours
//   also open reports `noContrast` (any witness with at least one turn has a contrast: undoing its last turn gives a
//   setting with fewer turns, which cannot open).
// - Witness checks: `verify` is true for every witness the play can follow within the budget; false for a dropped
//   turn, a target off by one sector, a witness needing more turns than the budget (fx-small with budget 2) and a
//   witness on a level marked `certifiedImpossible`; and false for three turns where one suffices, though the play
//   would solve. `actions(for:)` gives the stated list.
// - Replay digest: a fixed 20-action list on gl-04-gear-against (turns, 7 refusals, undo, redo, restart, commits) has
//   a pinned digest; it equals `FingerprintChain.digest` of the fingerprints collected here and the SHA-256 of their
//   LF-joined text; one changed action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness turns, budget maxLength = turn count,
//   maxBranching = 2 · free wheels and nodeBudget 1,000,000 (amendment A3), gives `valid` with shortest equal to the
//   turn count on at least 5 small levels; `pipelineParts` gives (turns, turn count, work).
//
// Pinning rule (tasks.md, Fixtures): a pinned value nil prints the computed digest and records an issue; the lead pins
// the value after two host runs agree.
//
// Proof levels (each at most 4,096 settings, each solvable): gl-01 … gl-09 of the level tests, cx-exclusion and
// cx-gear of the counterexample tests and the three levels defined here. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithReplayTests {
    typealias Action = GradientLocksmithAction
    typealias Play = GradientLocksmithPlay
    typealias Level = GradientLocksmithLevel
    typealias Puzzle = GradientLocksmithPuzzle
    typealias Lock = GradientLocksmithLock
    typealias Replay = GradientLocksmithReplay
    typealias Solver = GradientLocksmithSolver
    typealias LT = GradientLocksmithLevelTests
    typealias CX = CounterexampleFixture
    typealias PF = LocksmithPlayFixture

    /// The pinned digest of ``script()`` on gl-04-gear-against: the value two agreeing host runs printed on
    /// 2026-12-05 (T-R03G0602-010); the simulators must reproduce it.
    static let pinnedDigest: String? = "2d9ce46f203166ee7ad74b594d17493162ea9a53e42294f11d00c60d6df1bb5a"

    /// The largest setting space the brute force walks: 4,096.
    static let bruteForceLimit: Int = 4_096

    // MARK: - Levels

    /// gl-r-pair: S 4, wheel 1 free (start 1) painted 5, 1, 5, 2 over the core 0, 3, 6, 9; pin (0, 0, δ 5) needs hue 5
    /// at spoke 0, shown at offsets 0 and 2 (sector 0 or 2), and neither conflicts. Opening settings [0] and [2], both
    /// 1 turn away; the tie goes to [0] (one turn −1). Its contrast is wheel 1 +1 (offset 1, pin unmet).
    static func pair() throws -> Level {
        try Level(id: "gl-r-pair", sectors: 4, wheels: [LT.fixed([0, 3, 6, 9]), LT.free([5, 1, 5, 2], start: 1)],
                  pins: [LT.pin(0, 0, 5)], budget: 4)
    }

    /// gl-r-three: S 3, wheel 1 free (start 1) painted 1, 5, 9 and wheel 2 free painted 2, 6, 10 over the core 0, 4, 8;
    /// pin (0, 0, δ 1) needs wheel 1 at 0; the three palettes are disjoint, so no seam place ever conflicts and wheel
    /// 2 is unconstrained. Opening settings [0, 0], [0, 1], [0, 2]; the witness is wheel 1 −1.
    static func three() throws -> Level {
        try Level(id: "gl-r-three", sectors: 3,
                  wheels: [LT.fixed([0, 4, 8]), LT.free([1, 5, 9], start: 1), LT.free([2, 6, 10])],
                  pins: [LT.pin(0, 0, 1)], budget: 3)
    }

    /// gl-r-quiet: S 5, fixed wheels 0 (0 … 4) and 1 (6 … 10) with the met pin (0, 0, δ 6), free wheel 2 (start 4)
    /// painted 10, 11, 0, 1, 2. Seam 1 shares only hue 10 (wheel 1 spoke 4, wheel 2 sector 0), so the one closed
    /// offset is 4 (conflict (1, 4)); offsets 0 … 3 open. The witness is wheel 2 +1 (to 0; the tie with 3 goes to the
    /// smaller value) and its contrast wheel 2 −1 (back to 4). Depths: pin 0 and seam 0 are 0, seam 1 is 1.
    static func quiet() throws -> Level {
        try Level(id: "gl-r-quiet", sectors: 5,
                  wheels: [LT.fixed([0, 1, 2, 3, 4]), LT.fixed([6, 7, 8, 9, 10]), LT.free([10, 11, 0, 1, 2], start: 4)],
                  pins: [LT.pin(0, 0, 6)], budget: 4)
    }

    /// The proof levels: every one has at most 4,096 settings and an opening setting.
    static func proofLevels() throws -> [Level] {
        var result: [Level] = []
        result.append(try LT.wrap())
        result.append(try LT.fxSmall())
        result.append(try LT.gearWith())
        result.append(try LT.gearAgainst())
        result.append(try LT.chain())
        result.append(try LT.fixedMiddle())
        result.append(try LT.fixedPair())
        result.append(try LT.longChain())
        result.append(try LT.eleven())
        result.append(try CX.first())
        result.append(try CX.third())
        result.append(try pair())
        result.append(try three())
        result.append(try quiet())
        return result
    }

    /// The unsolvable levels: gl-10-twelve and r03-g06-cx-handedness, both marked `certifiedImpossible`.
    static func unsolvableLevels() throws -> [Level] {
        var result: [Level] = []
        result.append(try LT.twelve())
        result.append(try CX.second())
        return result
    }

    // MARK: - Helpers

    /// The brute force of a level: the opening settings and the fewest turns to one of them (nil when none opens).
    struct Brute {
        let count: Int
        let fewestTurns: Int?
    }

    /// The number of settings of `level` (S to the power of the free wheel count), or nil above ``bruteForceLimit``.
    static func settingCount(_ level: Level) -> Int? {
        var total: Int = 1
        for _ in level.freeWheels {
            total *= level.sectors
            if total > bruteForceLimit { return nil }
        }
        return total
    }

    /// The independent brute force: every free-wheel value vector in odometer order, its setting from
    /// `prefixOffsets`, judged only by `GradientLocksmithPuzzle.isSolved`; the turns of an opening setting are Σ
    /// `RingTurns.distance` from `start` (the level's start by default). Nil above 4,096 settings.
    static func bruteForce(_ level: Level, from start: LockOffsets? = nil) -> Brute? {
        guard let total = settingCount(level) else { return nil }
        let free: [Int] = level.freeWheels
        let origin: LockOffsets = start ?? level.startOffsets
        let puzzle: Puzzle = Puzzle(level: level)
        var values: [Int] = Array(repeating: 0, count: free.count)
        var count: Int = 0
        var fewest: Int? = nil
        for _ in 0..<total {
            let offsets: LockOffsets = Lock.prefixOffsets(level, free: values).offsets
            if puzzle.isSolved(offsets) {
                count += 1
                var turns: Int = 0
                for index in 0..<free.count {
                    turns += RingTurns.distance(from: origin.wheels[free[index]], to: values[index],
                                                count: level.sectors)
                }
                if let best = fewest, best <= turns {} else { fewest = turns }
            }
            var position: Int = free.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < level.sectors { break }
                values[position] = 0
                position -= 1
            }
        }
        return Brute(count: count, fewestTurns: fewest)
    }

    /// The solver's witness and certificate of `level` from `start`: the witness of a solved or trivial result (nil
    /// otherwise) and the certificate of the witness or of an unsolvable result (nil when undecided or not kept).
    static func outcome(_ level: Level,
                        start: LockOffsets? = nil) throws -> (witness: LockWitness?, certificate: ProductRefutation?) {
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
    static func witness(_ level: Level) throws -> LockWitness? {
        try outcome(level).witness
    }

    /// The certificate the solver gives for `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and turns replaced, every other field kept.
    static func rebuilt(_ witness: LockWitness, target: LockOffsets, turns: [LockMove]) -> LockWitness {
        LockWitness(target: target, turns: turns, changedWheels: witness.changedWheels,
                    openingSettings: witness.openingSettings, work: witness.work, contrast: witness.contrast,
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

    /// The play action of a puzzle move at `tick`, with its canonical control.
    static func action(_ move: LockMove, tick: Int) -> Action {
        .turn(wheel: move.wheel, direction: move.direction, control: Action.controlID(wheel: move.wheel), tick: tick)
    }

    /// `count` copies of `value`.
    static func repeated(_ value: Int, _ count: Int) -> [Int] {
        Array(repeating: value, count: count)
    }

    /// The hand-worked certificate of r03-g06-cx-exclusion (S 6, one free wheel; pin 0 needs hue 6 at spoke 0, shown
    /// at offsets 3 and 5): offsets 0, 1, 2 and 4 fail pin 0, offset 3 opens, offset 5 lights the pin but conflicts at
    /// seam place (0, 1), constraint 1 + 0 · 6 + 1 = 2 (and at (0, 4), constraint 5).
    static func exclusionCertificate() -> ProductRefutation {
        let entries: [RefutationEntry] = [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1], constraint: 0),
            .deadEnd(prefix: [2], constraint: 0), .solution([3]), .deadEnd(prefix: [4], constraint: 0),
            .deadEnd(prefix: [5], constraint: 2),
        ]
        return ProductRefutation(domainSizes: [6], entries: entries)
    }

    /// The hand-worked certificate of r03-g06-fx-small (S 4, free wheels 1 and 2): pin 0 (depth 1) holds only at
    /// wheel 1 = 1, and then pin 1 (depth 2) only at wheel 2 = 2; no seam place conflicts on the way.
    static func smallCertificate() -> ProductRefutation {
        let entries: [RefutationEntry] = [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1, 0], constraint: 1),
            .deadEnd(prefix: [1, 1], constraint: 1), .solution([1, 2]), .deadEnd(prefix: [1, 3], constraint: 1),
            .deadEnd(prefix: [2], constraint: 0), .deadEnd(prefix: [3], constraint: 0),
        ]
        return ProductRefutation(domainSizes: [4, 4], entries: entries)
    }

    /// The hand-worked certificate of gl-r-quiet: offsets 0 … 3 open; offset 4 conflicts at seam place (1, 4),
    /// constraint 1 + 1 · 5 + 4 = 10.
    static func quietCertificate() -> ProductRefutation {
        let entries: [RefutationEntry] = [
            .solution([0]), .solution([1]), .solution([2]), .solution([3]), .deadEnd(prefix: [4], constraint: 10),
        ]
        return ProductRefutation(domainSizes: [5], entries: entries)
    }

    // MARK: - Certificates (T-R03G0602-008)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        for level in try Self.proofLevels() {
            guard let expected = Self.bruteForce(level) else {
                Issue.record("\(level.id): more than 4,096 settings")
                continue
            }
            let found: (witness: LockWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == expected.count, "\(level.id): proven count")
            #expect(certificate.solutions.count == expected.count, "\(level.id): listed solutions")
            if let witness = found.witness {
                #expect(witness.openingSettings == expected.count, "\(level.id): opening settings")
                #expect(witness.isUnique == (expected.count == 1), "\(level.id): uniqueness flag")
                #expect(witness.turnCount == expected.fewestTurns, "\(level.id): fewest turns")
            } else {
                Issue.record("\(level.id): every proof level is solvable")
            }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        #expect(checked >= 14)
        #expect(unique >= 1)
        #expect(multiple >= 3)
    }

    @Test func impossibleLevelsAreProvenUnsolvable() throws {
        let sizes: [[Int]] = [[12, 12], [4, 4]]
        let levels: [Level] = try Self.unsolvableLevels()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Self.bruteForce(level)?.count == 0, "\(level.id): no opening setting")
            switch try Solver.solve(level) {
            case .unsolvable(_, let kept):
                guard let certificate = kept else {
                    Issue.record("\(level.id): no certificate kept")
                    continue
                }
                let proven: Int = try Replay.verifyCertificate(level, certificate)
                #expect(proven == 0, "\(level.id)")
                #expect(certificate.solutions.isEmpty, "\(level.id)")
                #expect(certificate.domainSizes == sizes[index], "\(level.id): two free wheels")
            default:
                Issue.record("\(level.id) must be unsolvable")
            }
        }
    }

    @Test func uniqueAndMultiSolutionLevelsAreProven() throws {
        let cases: [(Level, [[Int]])] = [
            (try LT.fxSmall(), [[1, 2]]), (try Self.pair(), [[0], [2]]), (try Self.three(), [[0, 0], [0, 1], [0, 2]]),
            (try Self.quiet(), [[0], [1], [2], [3]]),
        ]
        for (level, settings) in cases {
            #expect(Self.bruteForce(level)?.count == settings.count, "\(level.id): brute force")
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == settings.count, "\(level.id)")
            #expect(certificate.solutions == settings, "\(level.id): listed solutions")
        }
    }

    @Test func handWrittenCertificatesAreAcceptedAndEqualTheSolvers() throws {
        let cases: [(Level, ProductRefutation, Int)] = [
            (try CX.first(), Self.exclusionCertificate(), 1), (try LT.fxSmall(), Self.smallCertificate(), 1),
            (try Self.quiet(), Self.quietCertificate(), 4),
        ]
        for (level, certificate, count) in cases {
            #expect(Self.refusal(level, certificate) == nil, "\(level.id): accepted")
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id): proven count")
            #expect(try Self.certificate(level) == certificate, "\(level.id): the solver's certificate")
        }
        // cx-exclusion's offset 5 also conflicts at seam place (0, 4), constraint 5.
        var entries: [RefutationEntry] = Self.exclusionCertificate().entries
        entries[5] = .deadEnd(prefix: [5], constraint: 5)
        let other: ProductRefutation = ProductRefutation(domainSizes: [6], entries: entries)
        #expect(Self.refusal(try CX.first(), other) == nil)
    }

    @Test func decisionDepthsAreComputedFromTheLevel() throws {
        // fx-small: free wheels 1, 2; pin 0 on seam 0 (1), pin 1 on seam 1 (2); seam 0 places 1, seam 1 places 2.
        var small: [Int] = [1, 2]
        small += Self.repeated(1, 4)
        small += Self.repeated(2, 4)
        #expect(Replay.decisionDepths(try LT.fxSmall()) == small)
        // gl-r-quiet: free wheel 2 only; pin 0 and seam 0 (two fixed wheels) 0, seam 1 1.
        var quiet: [Int] = [0]
        quiet += Self.repeated(0, 5)
        quiet += Self.repeated(1, 5)
        #expect(Replay.decisionDepths(try Self.quiet()) == quiet)
        // gl-06-fixed-middle: free wheels 1, 3; seams 0, 1 → 1, seams 2, 3 → 2; pins on seams 0, 1, 1, 2, 2, 3.
        var middle: [Int] = [1, 1, 1, 2, 2, 2]
        middle += Self.repeated(1, 16)
        middle += Self.repeated(2, 16)
        #expect(Replay.decisionDepths(try LT.fixedMiddle()) == middle)
        // gl-07-fixed-pair: free wheels 2, 4; seam 0 → 0, seams 1, 2 → 1, seam 3 → 2; pins on seams 0, 0, 1, 2, 2,
        // 3, 3.
        var fixedPair: [Int] = [0, 0, 1, 1, 1, 2, 2]
        fixedPair += Self.repeated(0, 9)
        fixedPair += Self.repeated(1, 18)
        fixedPair += Self.repeated(2, 9)
        #expect(Replay.decisionDepths(try LT.fixedPair()) == fixedPair)
        var levels: [Level] = try Self.proofLevels()
        levels.append(contentsOf: try Self.unsolvableLevels())
        for level in levels {
            let depths: [Int] = Replay.decisionDepths(level)
            #expect(depths == Solver.decisionDepths(level), "\(level.id): solver depths")
            #expect(depths.count == Replay.constraintCount(level), "\(level.id): constraint count")
            #expect(depths.count == Solver.constraintCount(level), "\(level.id): solver count")
            #expect(Replay.freeWheels(level) == level.freeWheels, "\(level.id): free wheels")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let error: RefutationError? = Self.refusal(try LT.fxSmall(), Self.exclusionCertificate())
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
        let short: ProductRefutation = ProductRefutation(domainSizes: [4], entries: Self.exclusionCertificate().entries)
        if case .size = Self.refusal(try CX.first(), short) {} else { Issue.record("expected a size refusal") }
    }

    @Test func deadEndWhoseConstraintHoldsIsRefused() throws {
        // fx-small: wheel 1 = 1 lights pin 0, so the second dead end on pin 0 is not violated.
        var held: [RefutationEntry] = []
        for value in 0..<4 { held.append(.deadEnd(prefix: [value], constraint: 0)) }
        let small: Level = try LT.fxSmall()
        let error: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: [4, 4], entries: held))
        #expect(error == RefutationError.notViolated(entry: 1))
        #expect(error?.reasonCode == "vc.refutation.notViolated")
        // cx-exclusion at offset 5: seam place (0, 2) (constraint 3) shows two hues, (0, 0) (constraint 1) is pinned,
        // and pin 0 (constraint 0) holds.
        let exclusion: Level = try CX.first()
        for constraint in [3, 1, 0] {
            var entries: [RefutationEntry] = Self.exclusionCertificate().entries
            entries[5] = .deadEnd(prefix: [5], constraint: constraint)
            let tampered: ProductRefutation = ProductRefutation(domainSizes: [6], entries: entries)
            #expect(Self.refusal(exclusion, tampered) == RefutationError.notViolated(entry: 5),
                    "constraint \(constraint)")
        }
        // A constraint number outside the list is never violated.
        for constraint in [-1, Replay.constraintCount(exclusion)] {
            let outside: ProductRefutation = ProductRefutation(
                domainSizes: [6], entries: [.deadEnd(prefix: [], constraint: constraint)])
            #expect(Self.refusal(exclusion, outside) == RefutationError.notViolated(entry: 0),
                    "constraint \(constraint)")
        }
    }

    @Test func deadEndBeforeItsDepthIsRefused() throws {
        // fx-small: at prefix [1] wheel 2 still sits at its start, where pin 1 fails, but pin 1 (seam 1) has depth 2.
        let small: Level = try LT.fxSmall()
        let early: LockOffsets = Lock.prefixOffsets(small, free: [1]).offsets
        #expect(!Lock.judge(small, offsets: early).pins[1].holds)
        let pinEntries: [RefutationEntry] = [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1], constraint: 1),
            .deadEnd(prefix: [2], constraint: 0), .deadEnd(prefix: [3], constraint: 0),
        ]
        let pinCertificate: ProductRefutation = ProductRefutation(domainSizes: [4, 4], entries: pinEntries)
        let pinError: RefutationError? = Self.refusal(small, pinCertificate)
        #expect(pinError == RefutationError.notViolated(entry: 1))
        // gl-r-quiet: the start conflicts at seam place (1, 4) (constraint 10), but seam 1 has depth 1, not 0.
        let quiet: Level = try Self.quiet()
        #expect(Lock.judge(quiet, offsets: quiet.startOffsets).conflicts.contains(.conflict(seam: 1, spoke: 4)))
        let root: ProductRefutation = ProductRefutation(domainSizes: [5],
                                                        entries: [.deadEnd(prefix: [], constraint: 10)])
        #expect(Self.refusal(quiet, root) == RefutationError.notViolated(entry: 0))
        // cx-exclusion: the start fails pin 0, but pin 0 (seam 0) has depth 1.
        let exclusion: Level = try CX.first()
        #expect(!Lock.judge(exclusion, offsets: exclusion.startOffsets).pins[0].holds)
        let pinRoot: ProductRefutation = ProductRefutation(domainSizes: [6],
                                                           entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(Self.refusal(exclusion, pinRoot) == RefutationError.notViolated(entry: 0))
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        for level in [try LT.fxSmall(), try Self.pair()] {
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
        var entries: [RefutationEntry] = Self.exclusionCertificate().entries
        entries.remove(at: 1)
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [6], entries: entries)
        let error: RefutationError? = Self.refusal(try CX.first(), tampered)
        #expect(error == RefutationError.gap(entry: 1))
        #expect(error?.reasonCode == "vc.refutation.gap")
        let gear: Level = try LT.gearAgainst()
        guard let certificate = try Self.certificate(gear) else {
            Issue.record("no gl-04-gear-against certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        if certificate.entries.count < 3 { return }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.remove(at: 1)
        let solverError: RefutationError? = Self.refusal(
            gear, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.gap(entry: 1))
    }

    @Test func overlapIsRefused() throws {
        var entries: [RefutationEntry] = Self.exclusionCertificate().entries
        entries.insert(entries[1], at: 2)
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [6], entries: entries)
        let error: RefutationError? = Self.refusal(try CX.first(), tampered)
        #expect(error == RefutationError.overlap(entry: 2))
        #expect(error?.reasonCode == "vc.refutation.overlap")
        let gear: Level = try LT.gearAgainst()
        guard let certificate = try Self.certificate(gear) else {
            Issue.record("no gl-04-gear-against certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        if certificate.entries.count < 3 { return }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.insert(solverEntries[1], at: 2)
        let solverError: RefutationError? = Self.refusal(
            gear, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.overlap(entry: 2))
    }

    @Test func unopenedListedSolutionIsRefused() throws {
        // cx-exclusion: offset 0 listed as a solution (pin 0 unmet there).
        var entries: [RefutationEntry] = Self.exclusionCertificate().entries
        entries[0] = .solution([0])
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [6], entries: entries)
        let error: RefutationError? = Self.refusal(try CX.first(), tampered)
        #expect(error == RefutationError.notSolved(entry: 0))
        #expect(error?.reasonCode == "vc.refutation.notSolved")
        // gl-04-gear-against: the solver's first dead end expanded into listed settings, none of which opens.
        let gear: Level = try LT.gearAgainst()
        guard let certificate = try Self.certificate(gear) else {
            Issue.record("no gl-04-gear-against certificate")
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
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.remove(at: index)
        var insert: Int = index
        for setting in Self.expanded(prefix, sizes: certificate.domainSizes) {
            solverEntries.insert(.solution(setting), at: insert)
            insert += 1
        }
        let solverError: RefutationError? = Self.refusal(
            gear, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.notSolved(entry: index))
    }

    // MARK: - Contrast (T-R03G0602-008)

    @Test func contrastIsTheFirstFailingTurnWithTheJudgesReason() throws {
        var contrasts: Int = 0
        var blocked: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id): solvable")
                continue
            }
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): a witness with turns always has a contrast")
                continue
            }
            let puzzle: Puzzle = Puzzle(level: level)
            let listed: [LockMove] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed move")
            var firstFailing: LockMove? = nil
            for move in listed {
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
            #expect(!puzzle.isSolved(moved), "\(level.id): the contrast does not open")
            let judged: LockReason? = Lock.judge(level, offsets: moved).reason
            #expect(judged == contrast.reason, "\(level.id): reason of the judgement")
            contrasts += 1

            var actions: [Action] = Replay.actions(for: found)
            actions.removeLast()
            let n: Int = actions.count
            actions.append(Self.action(contrast.move, tick: n + 1))
            actions.append(.commit(control: "commit", tick: n + 2))
            var play: Play = Play(level: level)
            var refused: Int = 0
            for action in actions {
                if case .failure = play.apply(action) { refused += 1 }
            }
            if found.turnCount + 1 < level.budget && !level.certifiedImpossible {
                #expect(refused == 0, "\(level.id): every action accepted")
                #expect(play.state.status == .blocked(contrast.reason), "\(level.id): blocked by the contrast")
                blocked += 1
            } else {
                #expect(play.state.status != .solved, "\(level.id): the contrast never opens")
            }
        }
        #expect(contrasts >= 12)
        #expect(blocked >= 8)
    }

    @Test func smallLevelWitnessesAndContrastsAreAsWorked() throws {
        let pinUnmet: LockReason = .pinUnmet(seam: 0, spoke: 0)
        let cases: [(Level, [Int], [LockMove], LockContrast)] = [
            (try Self.pair(), [0, 0], [LockMove(wheel: 1, direction: -1)],
             LockContrast(move: LockMove(wheel: 1, direction: 1), reason: pinUnmet)),
            (try Self.three(), [0, 0, 0], [LockMove(wheel: 1, direction: -1)],
             LockContrast(move: LockMove(wheel: 1, direction: 1), reason: pinUnmet)),
            (try Self.quiet(), [0, 0, 0], [LockMove(wheel: 2, direction: 1)],
             LockContrast(move: LockMove(wheel: 2, direction: -1), reason: .conflict(seam: 1, spoke: 4))),
        ]
        for (level, target, turns, contrast) in cases {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id) is solvable")
                continue
            }
            #expect(found.target == LockOffsets(wheels: target), "\(level.id): target")
            #expect(found.turns == turns, "\(level.id): turns")
            #expect(found.turnCount == 1, "\(level.id): turn count")
            #expect(found.contrast == contrast, "\(level.id): contrast")
        }
        // fx-small: wheel 1 +1 once, then wheel 2 two turns (a tie of half the ring turns +1).
        guard let small = try Self.witness(try LT.fxSmall()) else {
            Issue.record("fx-small is solvable")
            return
        }
        let smallTurns: [LockMove] = [LockMove(wheel: 1, direction: 1), LockMove(wheel: 2, direction: 1),
                                      LockMove(wheel: 2, direction: 1)]
        #expect(small.turns == smallTurns)
        #expect(small.target == LockOffsets(wheels: [0, 1, 2]))
    }

    @Test func openingStartWithOpenNeighboursHasNoContrast() throws {
        let level: Level = try Self.quiet()
        let start: LockOffsets = LockOffsets(wheels: [0, 0, 1])
        let result: LockSolverResult = try Solver.solve(level, start: start)
        guard case .trivial(let found) = result else {
            Issue.record("an opening start gives a trivial witness, got \(result)")
            return
        }
        #expect(found.turnCount == 0)
        #expect(found.turns.isEmpty)
        #expect(found.target == start)
        #expect(found.contrast == nil, "noContrast")
        // Both turns of wheel 2 (to offsets 2 and 0) still open; only offset 4 is closed.
        let puzzle: Puzzle = Puzzle(level: level)
        var accepted: Int = 0
        for move in puzzle.moves(in: start) {
            guard let next = puzzle.apply(move, to: start) else { continue }
            #expect(puzzle.isSolved(next), "move \(move) still opens")
            accepted += 1
        }
        #expect(accepted == 2)
        if let certificate = found.certificate {
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == 4)
        } else {
            Issue.record("gl-r-quiet: certificate kept")
        }
    }

    // MARK: - Witness checks (T-R03G0602-008)

    @Test func everyWitnessVerifies() throws {
        var verified: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id): solvable")
                continue
            }
            let expected: Bool = found.turnCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            #expect(found.turnCount == found.turns.count, "\(level.id): turn count")
            let reached: LockOffsets? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.turns,
                                                              from: level.startOffsets)
            #expect(reached == found.target, "\(level.id): the turns reach the target")
        }
        #expect(verified >= 12)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level), !found.turns.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [LockMove] = found.turns
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, turns: dropped)),
                    "\(level.id): one turn dropped")
            let first: Int = level.freeWheels[0]
            var target: LockOffsets = found.target
            target.wheels[first] = (target.wheels[first] + 1) % level.sectors
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, turns: found.turns)),
                    "\(level.id): target off by one sector")
            tampered += 1
        }
        #expect(tampered >= 12)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // fx-small needs 3 turns; with a budget of 2 the play refuses the third.
        let tight: Level = try PF.small(id: "gl-r-tight", budget: 2)
        guard let found = try Self.witness(tight) else {
            Issue.record("gl-r-tight is solvable")
            return
        }
        #expect(found.turnCount == 3)
        #expect(found.turnCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        let reached: LockOffsets? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.turns,
                                                          from: tight.startOffsets)
        #expect(reached == found.target, "the puzzle contract has no budget")
        var play: Play = Play(level: tight)
        var reasons: [LockRejectReason] = []
        for action in Replay.actions(for: found) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [LockRejectReason] = [.budgetExhausted]
        #expect(reasons == expectedReasons)
        #expect(play.state.status != .solved)
        let roomy: Level = try PF.small(id: "gl-r-tight", budget: 3)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let small: Level = try LT.fxSmall()
        guard let found = try Self.witness(small) else {
            Issue.record("fx-small is solvable")
            return
        }
        #expect(Replay.verify(small, witness: found))
        let marked: Level = try PF.small(id: "gl-r-marked", impossible: true)
        #expect(!Replay.verify(marked, witness: found))
        var play: Play = Play(level: marked)
        for action in Replay.actions(for: found) { _ = play.apply(action) }
        #expect(play.state.status == .failed(.impossible))
    }

    @Test func actionListIsAsStated() throws {
        let level: Level = try Self.pair()
        let target: LockOffsets = LockOffsets(wheels: [0, 0])
        let forward: LockMove = LockMove(wheel: 1, direction: 1)
        let long: LockWitness = LockWitness(target: target, turns: [forward, forward, forward], changedWheels: 1,
                                            openingSettings: 2, work: 1, contrast: nil, certificate: nil)
        let expected: [Action] = [
            .turn(wheel: 1, direction: 1, control: "wheel.1", tick: 1),
            .turn(wheel: 1, direction: 1, control: "wheel.1", tick: 2),
            .turn(wheel: 1, direction: 1, control: "wheel.1", tick: 3), .commit(control: "commit", tick: 4),
        ]
        #expect(Replay.actions(for: long) == expected)
        // Three turns for a distance of 1: refused by the count check, though the play solves (1 + 3 = 0 mod 4).
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long) { _ = play.apply(action) }
        #expect(play.state.status == .solved)
        // The one-turn witness verifies.
        let short: LockWitness = LockWitness(target: target, turns: [LockMove(wheel: 1, direction: -1)],
                                             changedWheels: 1, openingSettings: 2, work: 1, contrast: nil,
                                             certificate: nil)
        #expect(Replay.verify(level, witness: short))
        let none: LockWitness = LockWitness(target: level.startOffsets, turns: [], changedWheels: 0,
                                            openingSettings: 2, work: 1, contrast: nil, certificate: nil)
        let commitOnly: [Action] = [.commit(control: "commit", tick: 1)]
        #expect(Replay.actions(for: none) == commitOnly)
        // The start does not open, so committing it does not solve.
        #expect(!Replay.verify(level, witness: none))
    }

    // MARK: - Replay digest (T-R03G0602-010)

    /// The fixed 20 actions on gl-04-gear-against (S 6; wheel 0 fixed, wheels 1 and 2 free, wheel 3 geared on wheel 1
    /// with sign −1; all starts 0; only (0, 3, 0, 3) opens; budget 9). Comments give the offsets and the moves spent;
    /// 7 are refused.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.turn(wheel: 1, direction: 1, control: "wheel.1", tick: 1))    // (0, 1, 0, 5), 1 move
        s.append(.turn(wheel: 1, direction: 1, control: "wheel.1", tick: 2))    // (0, 2, 0, 4), 2 moves
        s.append(.turn(wheel: 0, direction: 1, control: "wheel.0", tick: 3))    // refused: fixed wheel
        s.append(.turn(wheel: 3, direction: 1, control: "wheel.3", tick: 3))    // refused: geared wheel
        s.append(.turn(wheel: 2, direction: -1, control: "wheel.2", tick: 3))   // (0, 2, 5, 4), 3 moves
        s.append(.commit(control: "commit", tick: 4))                           // blocked
        s.append(.turn(wheel: 2, direction: 2, control: "wheel.2", tick: 5))    // refused: bad direction
        s.append(.turn(wheel: 2, direction: 1, control: "wheel.2", tick: 3))    // refused: stale tick
        s.append(.undo(control: "undo", tick: 5))                               // (0, 2, 5, 4), playing
        s.append(.redo(control: "redo", tick: 6))                               // blocked again
        s.append(.turn(wheel: 2, direction: 1, control: "wheel.2", tick: 7))    // (0, 2, 0, 4), 4 moves
        s.append(.turn(wheel: 1, direction: 1, control: "wheel.9", tick: 8))    // refused: unknown control
        s.append(.turn(wheel: 1, direction: 1, control: "wheel.1", tick: 8))    // (0, 3, 0, 3), 5 moves, open
        s.append(.restart(control: "restart", tick: 9))                         // the start, 0 moves
        s.append(.undo(control: "undo", tick: 10))                              // (0, 3, 0, 3), 5 moves
        s.append(.commit(control: "commit", tick: 11))                          // solved
        s.append(.turn(wheel: 2, direction: 1, control: "wheel.2", tick: 12))   // refused: level ended
        s.append(.undo(control: "undo", tick: 12))                              // (0, 3, 0, 3), playing
        s.append(.redo(control: "redo", tick: 13))                              // solved again
        s.append(.commit(control: "commit", tick: 14))                          // refused: level ended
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

    @Test func scriptMixesTurnsRefusalsUndoRedoRestartAndCommits() throws {
        let level: Level = try LT.gearAgainst()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: [Int] = []
        var reasons: [LockRejectReason] = []
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                refused.append(index)
                reasons.append(rejection.reason)
            }
            if index == 5 {
                if case .blocked = play.state.status {} else { Issue.record("the first commit blocks") }
                #expect(play.state.offsets == LockOffsets(wheels: [0, 2, 5, 4]))
            }
            if index == 12 {
                #expect(play.state.offsets == LockOffsets(wheels: [0, 3, 0, 3]))
                #expect(play.state.status == .playing, "a turn that opens the lock keeps playing")
            }
            if index == 13 {
                #expect(play.state.offsets == level.startOffsets, "restart returns to the start")
                #expect(play.state.movesSpent == 0)
            }
            if index == 15 {
                #expect(play.state.status == .solved, "the second commit opens the lock")
            }
        }
        let expectedRefused: [Int] = [2, 3, 6, 7, 11, 16, 19]
        #expect(refused == expectedRefused)
        let expectedReasons: [LockRejectReason] = [.fixedWheel, .gearedWheel, .badDirection, .staleTick,
                                                   .unknownControl, .levelEnded, .levelEnded]
        #expect(reasons == expectedReasons)
        #expect(play.state.offsets == LockOffsets(wheels: [0, 3, 0, 3]))
        #expect(play.state.movesSpent == 5)
        #expect(play.state.status == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try LT.gearAgainst()
        let hash: String = Replay.digest(level, actions: Self.script())
        if let pinned = Self.pinnedDigest {
            #expect(hash == pinned, "pinned replay digest")
        } else {
            print("GradientLocksmithReplayTests pin digest: \(hash)")
            Issue.record("replay digest not pinned yet: \(hash)")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try LT.gearAgainst()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        let lines: [String] = Self.fingerprints(level, actions: actions)
        #expect(lines.count == 21)
        #expect(value == FingerprintChain.digest(lines))
        var chain: FingerprintChain = FingerprintChain()
        var text: String = ""
        for line in lines {
            #expect(line.count == 64)
            chain.append(line)
            text += line + "\n"
        }
        #expect(value == chain.digest)
        #expect(value == StableHash.sha256Hex(Array(text.utf8)))
        #expect(value.count == 64)
        // A refused action repeats the line before it (the fingerprint excludes the last tick).
        #expect(lines[3] == lines[2], "refused fixed-wheel turn")
        #expect(lines[8] == lines[7], "refused stale turn")
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).state.fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try LT.gearAgainst()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        #expect(Replay.digest(level, actions: actions) == first)
        var changed: [Action] = actions
        changed[0] = .turn(wheel: 1, direction: -1, control: "wheel.1", tick: 1)
        #expect(Replay.digest(level, actions: changed) != first)
        var lateChanged: [Action] = actions
        lateChanged[12] = .turn(wheel: 1, direction: -1, control: "wheel.1", tick: 8)
        #expect(Replay.digest(level, actions: lateChanged) != first)
    }

    // MARK: - Shared pipeline (T-R03G0602-010)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level), found.turnCount >= 1 else { continue }
            let rules: Puzzle = Puzzle(level: level)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.turnCount,
                                                            maxBranching: 2 * level.freeWheels.count,
                                                            nodeBudget: 1_000_000)
            let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startOffsets, solution: found.turns, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.turnCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.turnCount { certified += 1 }
        }
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryTurnsCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [LockMove], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.turns, "\(level.id): solution")
            #expect(parts.shortest == found.turnCount, "\(level.id): shortest")
            #expect(parts.shortest == found.turns.count, "\(level.id): shortest is the turn count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked >= 12)
    }
}
