// HarmonicArchipelagoReplayTests — feature R03-G04-02 T-R03G0402-010 and T-R03G0402-012 (agent D) (FR-R03G0402-004,
// 008 … 010; SC-R03G0402-004 … 007; specify clarifications 4 and 5 and the second pass; research D5, D6, D8;
// contracts/harmonic-archipelago-solver.md). The public checks of Harmonic Archipelago's solver output, the replay
// digest and the shared pipeline:
// - Certificates: every certificate of the proof levels is accepted by `verifyCertificate`, which returns the count of
//   an independent brute force over every setting judged by `HarmonicArchipelagoField.judge`; ha-01-span is proven
//   unique (1), the controls level multi-solution (192) and ha-05-cross multi-solution (its brute force, ≥ 2). The
//   replay's own decision depths equal hand-worked values on 3 levels and the solver's on every proof level. Refused:
//   domain sizes of another level (size), a dead end naming a constraint that holds, is not yet decided or does not
//   exist (notViolated), a dead end hiding a solving setting under every constraint number (notViolated), a removed
//   entry (gap), a repeated entry (overlap) and a dead end expanded into listed settings that do not solve
//   (notSolved).
// - Contrast: every reported contrast is the first non-solving puzzle move from the target and its reason equals the
//   judge's reason for the contrast setting; where the sets, the contrast tune and a commit fit inside the budget
//   with a move left (so a commit blocks rather than fails) and the level is not marked impossible, they give exactly
//   `blocked(reason)`. The controls level (no stone, volume or clearance) reports `noContrast`, and every single move
//   from its target solves.
// - Witness checks: `verify` is true for every witness the play can set within the budget, and for hand witnesses;
//   false for a wrong tune count, a target off by one, a target needing more sets than the budget and a level marked
//   impossible. `tuneActions` and `setActions` give the stated lists.
// - Replay digest: a fixed 20-action list on ArchipelagoFixtures' ha-08-wide (tunes, sets, 5 refusals, undo, redo,
//   restart, commits) has a pinned digest; it equals `FingerprintChain.digest` of the fingerprints collected here and
//   the SHA-256 of their LF-joined text; one changed action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness tunes gives `valid` with shortest equal
//   to the tune count on at least 5 small levels; `pipelineParts` gives (tunes, tune count, work).
//
// Pinning rule (tasks.md T-R03G0402-012): a pinned value "RECORD" prints the computed digest and records an issue; the
// lead pins the value after two host runs agree.
//
// Proof levels (each at most 4,096 settings): the R03-G04-01 fixtures with a judgement digest (all but ha-08-wide and
// ha-09-maximal), the controls level of the puzzle tests and the solver tests' small levels
// (`ArchipelagoSolverFixtures.smallLevels()`). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoReplayTests {
    typealias Action = HarmonicArchipelagoAction
    typealias Play = HarmonicArchipelagoPlay
    typealias Level = HarmonicArchipelagoLevel
    typealias Move = HarmonicArchipelagoPuzzle.Move
    typealias Replay = HarmonicArchipelagoReplay
    typealias Fixtures = ArchipelagoFixtures

    /// The pinned digest of ``script()`` on ``scriptLevel()``. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs (T-R03G0402-012).
    static let pinnedDigest: String = "d657eef4926bd6485b8dd630d5bc4004199082b3f1568881da1412c3335baa7a"

    // MARK: - Levels

    /// The controls level of the puzzle tests: no stone, volume or clearance, so every one of its 192 settings
    /// (mode 2 · phase 4 · mode 3 · phase 8) solves.
    static func controlsLevel() throws -> Level {
        try ArchipelagoPuzzleFixture.controls(id: "replay-controls")
    }

    /// The proof levels: the R03-G04-01 fixtures with at most 4,096 settings, the controls level and the solver
    /// tests' small levels.
    static func proofLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try Fixtures.fixtures() where HarmonicArchipelagoField.settingsCount(level) != nil {
            result.append(level)
        }
        result.append(try controlsLevel())
        for level in try ArchipelagoSolverFixtures.smallLevels() { result.append(level) }
        return result
    }

    // MARK: - Helpers

    /// The independent brute force: the number of settings (islands in level order, per island its mode index then
    /// its phase step, odometer order) the public judge solves; nil above 4,096 settings.
    static func bruteForceCount(_ level: Level) -> Int? {
        guard let total = HarmonicArchipelagoField.settingsCount(level) else { return nil }
        let count: Int = level.islands.count
        var modes: [Int] = Array(repeating: 0, count: count)
        var steps: [Int] = Array(repeating: 0, count: count)
        var solved: Int = 0
        for _ in 0..<total {
            let settings: ArchipelagoSettings = ArchipelagoSettings(modes: modes, steps: steps)
            if HarmonicArchipelagoField.judge(level, settings: settings).isSolved { solved += 1 }
            var island: Int = count - 1
            while island >= 0 {
                steps[island] += 1
                if steps[island] < level.islands[island].steps { break }
                steps[island] = 0
                modes[island] += 1
                if modes[island] < level.islands[island].modes.count { break }
                modes[island] = 0
                island -= 1
            }
        }
        return solved
    }

    /// The solver's witness and certificate of `level`: the witness of a solved or trivial result (nil otherwise)
    /// and the certificate of the witness or of an unsolvable result (nil when undecided or not kept).
    static func outcome(_ level: Level) throws -> (witness: ArchipelagoWitness?, certificate: ProductRefutation?) {
        switch try HarmonicArchipelagoSolver.solve(level) {
        case .solved(let found), .trivial(let found):
            return (witness: found, certificate: found.certificate)
        case .unsolvable(_, let certificate):
            return (witness: nil, certificate: certificate)
        case .undecided:
            return (witness: nil, certificate: nil)
        }
    }

    /// The solver's witness of `level` (solved or trivial), or nil.
    static func witness(_ level: Level) throws -> ArchipelagoWitness? {
        try outcome(level).witness
    }

    /// The certificate the solver gives for `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// A witness of `target` and `tunes` with placeholder counts, no contrast and no certificate.
    static func handWitness(target: ArchipelagoSettings, tunes: [Move]) -> ArchipelagoWitness {
        ArchipelagoWitness(target: target, tunes: tunes, fewestMoves: 0, solvingSettings: 1, work: 1, contrast: nil,
                           certificate: nil)
    }

    /// `witness` with its target and tunes replaced, every other field kept.
    static func rebuilt(_ witness: ArchipelagoWitness, target: ArchipelagoSettings,
                        tunes: [Move]) -> ArchipelagoWitness {
        ArchipelagoWitness(target: target, tunes: tunes, fewestMoves: witness.fewestMoves,
                           solvingSettings: witness.solvingSettings, work: witness.work, contrast: witness.contrast,
                           certificate: witness.certificate)
    }

    /// The number of controls (mode controls of islands with more than one mode, phase controls of islands with more
    /// than one step) whose target value differs from the level's start: the sets the play needs.
    static func changedControls(_ level: Level, target: ArchipelagoSettings) -> Int {
        let start: ArchipelagoSettings = Play.start(of: level)
        var changed: Int = 0
        for index in 0..<level.islands.count {
            if level.islands[index].modes.count > 1 && target.modes[index] != start.modes[index] { changed += 1 }
            if level.islands[index].steps > 1 && target.steps[index] != start.steps[index] { changed += 1 }
        }
        return changed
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

    /// The values of an entry: a dead end's prefix or a solution's setting.
    static func values(_ entry: RefutationEntry) -> [Int] {
        switch entry {
        case .deadEnd(let prefix, _): prefix
        case .solution(let setting): setting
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

    /// The number of constraints of `level`: the bridges, then the pairs i < j when the clearance is above 0.
    static func constraintCount(_ level: Level) -> Int {
        let bridges: Int = level.bridges.count
        return level.clearance > 0 ? bridges + bridges * (bridges - 1) / 2 : bridges
    }

    // MARK: - Certificates (T-R03G0402-010)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        for level in try Self.proofLevels() {
            guard let expected = Self.bruteForceCount(level) else {
                Issue.record("\(level.id): more than 4,096 settings")
                continue
            }
            let found: (witness: ArchipelagoWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == expected, "\(level.id): proven count")
            #expect(certificate.solutions.count == expected, "\(level.id): listed solutions")
            if let witness = found.witness {
                #expect(witness.solvingSettings == expected, "\(level.id): solving settings")
                #expect(witness.isUnique == (expected == 1), "\(level.id): uniqueness flag")
            } else {
                #expect(expected == 0, "\(level.id): no witness only when nothing solves")
            }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        #expect(checked >= 28)
        #expect(unique >= 1)
        #expect(multiple >= 1)
    }

    @Test func uniqueAndMultiSolutionLevelsAreProven() throws {
        let span: Level = try Fixtures.span()
        let controls: Level = try Self.controlsLevel()
        let cross: Level = try Fixtures.cross()
        let crossCount: Int = Self.bruteForceCount(cross) ?? -1
        #expect(crossCount >= 2, "ha-05-cross has more than one solving setting")
        let cases: [(Level, Int)] = [(span, 1), (controls, 192), (cross, crossCount)]
        for (level, count) in cases {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
            #expect(certificate.solutions.count == count, "\(level.id): listed solutions")
        }
        let spanSolutions: [[Int]] = try Self.certificate(span)?.solutions ?? []
        let spanExpected: [[Int]] = [[0, 0]]
        #expect(spanSolutions == spanExpected)
    }

    @Test func decisionDepthsAreComputedFromTheIslands() throws {
        // span: island 0 has controls 0 (mode) and 1 (phase); the one bridge reads both.
        let spanExpected: [Int] = [2]
        #expect(Replay.decisionDepths(try Fixtures.span()) == spanExpected)
        // cross: island 0's phase is control 0; bridge 1 joins two fixed islands (depth 0); the pair reads island 0.
        let cross: Level = try Fixtures.cross()
        let crossDependencies: [[Int]] = [[0], [], [0]]
        #expect(Replay.dependencies(cross) == crossDependencies)
        let crossExpected: [Int] = [1, 0, 1]
        #expect(Replay.decisionDepths(cross) == crossExpected)
        // wide: controls 0, 1 (island 0), 2, 3 (island 1), 4, 5 (island 3); islands 2 and 4 are fixed. Bridges
        // 0 → 1, 2 → 3, 1 → 3, 4 → 0, then the pairs (0,1), (0,2), (0,3), (1,2), (1,3), (2,3).
        let wideExpected: [Int] = [4, 6, 6, 2, 6, 6, 4, 6, 6, 6]
        let wide: Level = try Fixtures.wide()
        #expect(Replay.decisionDepths(wide) == wideExpected)
        #expect(Replay.decisionDepths(wide) == HarmonicArchipelagoSolver.decisionDepths(wide))
        for level in try Self.proofLevels() {
            let depths: [Int] = Replay.decisionDepths(level)
            #expect(depths == HarmonicArchipelagoSolver.decisionDepths(level), "\(level.id): solver depths")
            #expect(depths.count == Self.constraintCount(level), "\(level.id): constraint count")
            #expect(depths.count == HarmonicArchipelagoSolver.constraintCount(level), "\(level.id): solver count")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        guard let certificate = try Self.certificate(try Fixtures.span()) else {
            Issue.record("no span certificate")
            return
        }
        let error: RefutationError? = Self.refusal(try Fixtures.cross(), certificate)
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
    }

    @Test func deadEndWhoseConstraintHoldsIsRefused() throws {
        let cross: Level = try Fixtures.cross()
        let sizes: [Int] = [4]
        // Constraint 0 (bridge 0) and 2 (the pair) need control 0, which the empty prefix leaves unassigned;
        // constraint 1 (bridge 1, fixed islands, no stone or volume) is decided at the root and holds; 3 and −1 do
        // not exist.
        for constraint in [0, 1, 2, 3, -1] {
            let tampered: ProductRefutation = ProductRefutation(
                domainSizes: sizes, entries: [.deadEnd(prefix: [], constraint: constraint)])
            #expect(Self.refusal(cross, tampered) == RefutationError.notViolated(entry: 0), "constraint \(constraint)")
        }
        // A dead end whose prefix decides the pair but keeps the clearance (step 0 keeps the bridges 1,000 apart).
        var entries: [RefutationEntry] = [.deadEnd(prefix: [0], constraint: 2)]
        for step in 1..<4 { entries.append(.deadEnd(prefix: [step], constraint: 2)) }
        let held: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: entries)
        #expect(Self.refusal(cross, held) == RefutationError.notViolated(entry: 0))
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        for level in [try Fixtures.span(), try Fixtures.cross()] {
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
            for constraint in 0...Self.constraintCount(level) {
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
        let span: Level = try Fixtures.span()
        guard let certificate = try Self.certificate(span) else {
            Issue.record("no span certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        var entries: [RefutationEntry] = certificate.entries
        entries.remove(at: 1)
        let error: RefutationError? = Self.refusal(span, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                           entries: entries))
        if case .gap = error {} else { Issue.record("expected a gap, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.gap")
    }

    @Test func overlapIsRefused() throws {
        let span: Level = try Fixtures.span()
        guard let certificate = try Self.certificate(span) else {
            Issue.record("no span certificate")
            return
        }
        var entries: [RefutationEntry] = certificate.entries
        entries.insert(entries[1], at: 2)
        let error: RefutationError? = Self.refusal(span, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                           entries: entries))
        if case .overlap = error {} else { Issue.record("expected an overlap, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.overlap")
    }

    @Test func unsolvedListedSolutionIsRefused() throws {
        let span: Level = try Fixtures.span()
        guard let certificate = try Self.certificate(span) else {
            Issue.record("no span certificate")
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
        let error: RefutationError? = Self.refusal(span, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                           entries: entries))
        #expect(error == RefutationError.notSolved(entry: index))
        #expect(error?.reasonCode == "vc.refutation.notSolved")
    }

    // MARK: - Contrast (T-R03G0402-010)

    @Test func contrastIsTheFirstFailingMoveWithTheJudgesReason() throws {
        var contrasts: Int = 0
        var blocked: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level), let contrast = found.contrast else { continue }
            let puzzle: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: level)
            var firstFailing: Move? = nil
            for move in puzzle.moves(in: found.target) {
                guard let next = puzzle.apply(move, to: found.target) else { continue }
                if !puzzle.isSolved(next) {
                    firstFailing = move
                    break
                }
            }
            #expect(firstFailing == contrast.move, "\(level.id): first failing move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is a legal move")
                continue
            }
            let judged: ArchipelagoReason? = HarmonicArchipelagoField.judge(level, settings: moved).reason
            #expect(judged == contrast.reason, "\(level.id): reason of the judgement")
            contrasts += 1

            var actions: [Action] = Replay.setActions(level, witness: found)
            actions.removeLast()
            let n: Int = actions.count
            if contrast.move.phase {
                actions.append(.tunePhase(island: contrast.move.island, by: contrast.move.by, tick: n + 1))
            } else {
                actions.append(.tuneMode(island: contrast.move.island, by: contrast.move.by, tick: n + 1))
            }
            actions.append(.commit(tick: n + 2))
            var play: Play = Play(level: level)
            var refused: Int = 0
            for action in actions {
                if case .failure = play.apply(action) { refused += 1 }
            }
            // n ≥ fewest moves; the commit blocks (rather than fails) only while a move remains after the tune.
            if found.fewestMoves + 1 <= level.budget && !level.certifiedImpossible && n + 1 < level.budget {
                #expect(refused == 0, "\(level.id): every action accepted")
                #expect(play.state.status == .blocked(contrast.reason), "\(level.id): blocked by the contrast")
                blocked += 1
            } else {
                #expect(play.state.status != .solved, "\(level.id): the contrast never solves")
            }
        }
        #expect(contrasts >= 5)
        #expect(blocked >= 5)
    }

    @Test func controlsLevelHasNoContrast() throws {
        let level: Level = try Self.controlsLevel()
        guard let found = try Self.witness(level) else {
            Issue.record("the controls level is solvable")
            return
        }
        #expect(found.contrast == nil)
        let puzzle: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: level)
        var moves: Int = 0
        for move in puzzle.moves(in: found.target) {
            guard let next = puzzle.apply(move, to: found.target) else {
                Issue.record("move \(move) is legal")
                continue
            }
            #expect(puzzle.isSolved(next), "move \(move) still solves")
            moves += 1
        }
        #expect(moves == 8)
    }

    // MARK: - Witness checks (T-R03G0402-010)

    @Test func everyWitnessVerifies() throws {
        var verified: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level) else { continue }
            let changed: Int = Self.changedControls(level, target: found.target)
            #expect(changed >= found.fewestMoves, "\(level.id): fewest moves is a minimum")
            let expected: Bool = changed <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            if found.tuneCount <= level.budget && !level.certifiedImpossible {
                var play: Play = Play(level: level)
                var refused: Int = 0
                for action in Replay.tuneActions(for: found) {
                    if case .failure = play.apply(action) { refused += 1 }
                }
                #expect(refused == 0, "\(level.id): tunes accepted")
                #expect(play.state.status == .solved, "\(level.id): tunes solve")
            }
        }
        #expect(verified >= 15)
    }

    @Test func handWitnessesVerifyAndTamperedOnesDoNot() throws {
        let span: Level = try Fixtures.span()
        let modeUp: Move = Move(island: 0, phase: false, by: 1)
        let phaseUp: Move = Move(island: 0, phase: true, by: 1)
        let phaseDown: Move = Move(island: 0, phase: true, by: -1)
        let target: ArchipelagoSettings = Fixtures.settings([0, 0], [0, 0])
        // From (mode 1, step 2): one mode tune and two phase tunes either way round the 4-step ring.
        #expect(Replay.verify(span, witness: Self.handWitness(target: target, tunes: [modeUp, phaseUp, phaseUp])))
        #expect(Replay.verify(span, witness: Self.handWitness(target: target, tunes: [phaseDown, modeUp, phaseDown])))
        let short: ArchipelagoWitness = Self.handWitness(target: target, tunes: [modeUp, phaseUp])
        #expect(!Replay.verify(span, witness: short), "a tune missing")
        let extra: ArchipelagoWitness = Self.handWitness(target: target,
                                                         tunes: [modeUp, phaseUp, phaseUp, phaseUp, phaseDown])
        #expect(!Replay.verify(span, witness: extra), "a wrong tune count")
        let double: ArchipelagoWitness = Self.handWitness(target: target,
                                                          tunes: [modeUp, Move(island: 0, phase: true, by: 2),
                                                                  phaseUp])
        #expect(!Replay.verify(span, witness: double), "a tune by 2")
        let fixed: ArchipelagoWitness = Self.handWitness(target: target,
                                                         tunes: [modeUp, phaseUp, Move(island: 1, phase: true, by: 1)])
        #expect(!Replay.verify(span, witness: fixed), "a tune of a fixed island")
        let offByOne: ArchipelagoWitness = Self.handWitness(target: Fixtures.settings([0, 0], [1, 0]),
                                                            tunes: [modeUp, phaseUp, phaseUp])
        #expect(!Replay.verify(span, witness: offByOne), "a target off by one")
        let unsolved: ArchipelagoWitness = Self.handWitness(target: Fixtures.settings([0, 0], [3, 0]),
                                                            tunes: [modeUp, phaseUp])
        #expect(!Replay.verify(span, witness: unsolved), "a target that does not solve")
        let wrongSize: ArchipelagoWitness = Self.handWitness(target: Fixtures.settings([0], [0]),
                                                             tunes: [modeUp, phaseUp, phaseUp])
        #expect(!Replay.verify(span, witness: wrongSize), "a target of the wrong size")
    }

    @Test func tamperedSolverWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level), let first = found.tunes.first,
                  Replay.verify(level, witness: found) else { continue }
            var tunes: [Move] = found.tunes
            tunes.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, tunes: tunes)),
                    "\(level.id): one tune removed")
            let back: Move = Move(island: first.island, phase: first.phase, by: -first.by)
            let longer: [Move] = found.tunes + [first, back]
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, tunes: longer)),
                    "\(level.id): a wrong tune count")
            var target: ArchipelagoSettings = found.target
            if first.phase {
                target.steps[first.island] = (target.steps[first.island] + 1) % level.islands[first.island].steps
            } else {
                let count: Int = level.islands[first.island].modes.count
                target.modes[first.island] = (target.modes[first.island] + 1) % count
            }
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, tunes: found.tunes)),
                    "\(level.id): target off by one")
            tampered += 1
        }
        #expect(tampered >= 5)
    }

    @Test func targetBeyondTheBudgetDoesNotVerify() throws {
        // The span's only solving setting changes both controls of island 0 from the start: 2 sets.
        let tight: Level = try Fixtures.base(id: "replay-tight", budget: 1)
        guard let found = try Self.witness(tight) else {
            Issue.record("the span is solvable")
            return
        }
        #expect(found.fewestMoves == 2)
        #expect(found.fewestMoves > tight.budget)
        #expect(found.tuneCount == 3)
        #expect(!Replay.verify(tight, witness: found))
        let roomy: Level = try Fixtures.base(id: "replay-tight", budget: 2)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let tunes: [Move] = [
            Move(island: 0, phase: false, by: 1), Move(island: 0, phase: true, by: 1),
            Move(island: 0, phase: true, by: 1),
        ]
        let witness: ArchipelagoWitness = Self.handWitness(target: Fixtures.settings([0, 0], [0, 0]), tunes: tunes)
        #expect(!Replay.verify(try Fixtures.impossible(), witness: witness))
        #expect(Replay.verify(try Fixtures.span(), witness: witness))
    }

    @Test func actionListsAreAsStated() throws {
        let span: Level = try Fixtures.span()
        let tunes: [Move] = [
            Move(island: 0, phase: false, by: 1), Move(island: 0, phase: true, by: 1),
            Move(island: 0, phase: true, by: 1),
        ]
        let witness: ArchipelagoWitness = Self.handWitness(target: Fixtures.settings([0, 0], [0, 0]), tunes: tunes)
        let tuneExpected: [Action] = [
            .tuneMode(island: 0, by: 1, tick: 1), .tunePhase(island: 0, by: 1, tick: 2),
            .tunePhase(island: 0, by: 1, tick: 3), .commit(tick: 4),
        ]
        #expect(Replay.tuneActions(for: witness) == tuneExpected)
        let setExpected: [Action] = [
            .setMode(island: 0, index: 0, tick: 1), .setPhase(island: 0, step: 0, tick: 2), .commit(tick: 3),
        ]
        #expect(Replay.setActions(span, witness: witness) == setExpected)
        // Only the phase differs: one set.
        let phaseOnly: ArchipelagoWitness = Self.handWitness(target: Fixtures.settings([1, 0], [0, 0]),
                                                             tunes: [])
        let phaseExpected: [Action] = [.setPhase(island: 0, step: 0, tick: 1), .commit(tick: 2)]
        #expect(Replay.setActions(span, witness: phaseOnly) == phaseExpected)
        let none: ArchipelagoWitness = Self.handWitness(target: span.startSettings, tunes: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.tuneActions(for: none) == commitOnly)
        #expect(Replay.setActions(span, witness: none) == commitOnly)
    }

    // MARK: - Replay digest (T-R03G0402-012)

    /// The level of the digest script: ArchipelagoFixtures' ha-08-wide (start modes [2, 0, 0, 7, 0], steps
    /// [3, 5, 0, 0, 0], budget 30).
    static func scriptLevel() throws -> Level {
        try Fixtures.wide()
    }

    /// The fixed 20 actions (comments give the expected modes, steps and moves; 5 are refused).
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.tuneMode(island: 0, by: 1, tick: 1))       // modes [0, 0, 0, 7, 0], 1 move (wraps 2 → 0)
        s.append(.tunePhase(island: 1, by: -1, tick: 2))     // steps [3, 4, 0, 0, 0], 2 moves
        s.append(.setMode(island: 3, index: 2, tick: 3))     // modes [0, 0, 0, 2, 0], 3 moves
        s.append(.tuneMode(island: 2, by: 1, tick: 4))       // refused: fixed island
        s.append(.setPhase(island: 0, step: 7, tick: 4))     // steps [7, 4, 0, 0, 0], 4 moves
        s.append(.undo(tick: 5))                             // steps [3, 4, 0, 0, 0], 3 moves
        s.append(.redo(tick: 5))                             // steps [7, 4, 0, 0, 0], 4 moves
        s.append(.tunePhase(island: 3, by: 1, tick: 6))      // steps [7, 4, 0, 1, 0], 5 moves
        s.append(.commit(tick: 7))                           // judged (solved or blocked)
        s.append(.undo(tick: 8))                             // back to playing, 5 moves
        s.append(.tuneMode(island: 1, by: -1, tick: 9))      // modes [0, 1, 0, 2, 0], 6 moves (wraps 0 → 1)
        s.append(.setPhase(island: 1, step: 16, tick: 10))   // refused: step out of range
        s.append(.tunePhase(island: 0, by: 2, tick: 10))     // refused: amount
        s.append(.tunePhase(island: 4, by: 1, tick: 3))      // refused: stale tick
        s.append(.setMode(island: 0, index: 1, tick: 11))    // modes [1, 1, 0, 2, 0], 7 moves
        s.append(.restart(tick: 12))                         // the start, 0 moves
        s.append(.undo(tick: 13))                            // modes [1, 1, 0, 2, 0], steps [7, 4, 0, 1, 0], 7
        s.append(.tuneMode(island: 3, by: -1, tick: 14))     // modes [1, 1, 0, 1, 0], 8 moves
        s.append(.redo(tick: 14))                            // refused: nothing to redo
        s.append(.commit(tick: 15))                          // judged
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

    @Test func scriptMixesTunesSetsRefusalsUndoRedoAndCommits() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: [Int] = []
        var reasons: [ArchipelagoRejection] = []
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                refused.append(index)
                reasons.append(rejection.reason)
            }
            if index == 15 {
                #expect(play.state.settings == Play.start(of: level), "restart returns to the start")
                #expect(play.state.movesSpent == 0)
            }
        }
        let expectedRefused: [Int] = [3, 11, 12, 13, 18]
        #expect(refused == expectedRefused)
        let expectedReasons: [ArchipelagoRejection] = [.fixedIsland, .stepOutOfRange, .amount, .staleTick,
                                                       .nothingToRedo]
        #expect(reasons == expectedReasons)
        #expect(play.state.settings == Fixtures.settings([1, 1, 0, 1, 0], [7, 4, 0, 1, 0]))
        #expect(play.state.movesSpent == 8)
        #expect(play.state.status != .playing)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try Self.scriptLevel()
        let hash: String = Replay.digest(level, actions: Self.script())
        if Self.pinnedDigest == "RECORD" {
            print("HarmonicArchipelagoReplayTests pin digest: \(hash)")
            Issue.record("replay digest not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try Self.scriptLevel()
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
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        #expect(Replay.digest(level, actions: actions) == first)
        var changed: [Action] = actions
        changed[0] = .tuneMode(island: 0, by: -1, tick: 1)
        #expect(Replay.digest(level, actions: changed) != first)
        var lastChanged: [Action] = actions
        lastChanged[17] = .tuneMode(island: 3, by: 1, tick: 14)
        #expect(Replay.digest(level, actions: lastChanged) != first)
    }

    // MARK: - Shared pipeline (T-R03G0402-012)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        for level in try ArchipelagoSolverFixtures.smallLevels() {
            guard let found = try Self.witness(level), found.tuneCount >= 1 else { continue }
            let rules: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: level)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.tuneCount)
            let puzzle: PuzzleLevel<HarmonicArchipelagoPuzzle> = try PuzzleLevel<HarmonicArchipelagoPuzzle>(
                rulesID: rules.rulesID, start: level.startSettings, solution: found.tunes, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzle, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.tuneCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.tuneCount { certified += 1 }
        }
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryTunesCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.proofLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [Move], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.tunes, "\(level.id): solution")
            #expect(parts.shortest == found.tuneCount, "\(level.id): shortest")
            #expect(parts.shortest == found.tunes.count, "\(level.id): shortest is the tune count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked >= 15)
    }
}
