// PendulumTimeglassReplayTests — feature R03-G19-02 T-R03G1902-005 and T-R03G1902-007 (agent B) (User Stories 3, 4
// and 5; FR-R03G1902-008, 009, 010, 012; SC-R03G1902-004, 005, 006, 007; spec §Model predictions and
// §Counterexamples; contracts/solver.md). The public checks of Pendulum Timeglass's solver output, the replay digest
// and the shared pipeline:
// - Certificates: every certificate of the 31 levels (`TimeglassSolverFixtures.smallLevels()`: the nine fixed levels
//   but wide, cx-flag, cx-still, sf-01 … 20) is accepted by `verifyCertificate`, which returns the model's count
//   (`TimeglassSolverFixtures.rows()`) and the plain count (`TimeglassSolverFixtures.plainCount`); the entry counts
//   equal the model's (6 unique, 19 with several schedules, 6 unsolvable). cx-swap and cx-repeat prove 0 (10 and 4
//   entries), quad proves 1,237 from 7,351 entries. Tampered fx-small certificates (676 entries) are refused: entry 5
//   removed → gap(entry: 5); entry 1 (a full-vector dead end) relabelled a solution → notSolved(entry: 1); solution
//   entry 4 relabelled a dead end of constraint 1 → notViolated(entry: 4); domain sizes one short → `.size`.
// - Contrast commit: every one of the 25 witnesses carries a contrast whose reason is `physicalJudge` of the toggled
//   target; on the 19 fixtures with witness toggles + 1 ≤ budget that are not flagged, the witness actions without
//   their commit, the contrast as one toggle and a commit give exactly `failedCommit(reason)` (fx-small
//   `failedCommit:contact:8:0,1`); on the other 6 (tight, cx-flag, sf-02, sf-12, sf-16, sf-20) the play refuses a
//   toggle (`budgetExhausted`) or commits `impossible`.
// - Witness checks: `verify` is true for the 23 witnesses within budget on unflagged levels; false for a dropped
//   toggle, a target one toggle off, a target that is not a board, tight (toggle 2 refused `budgetExhausted`) and
//   cx-flag (the commit ends `impossible`, though `PuzzleReplay.replayed` reaches its target). `actions(for:in:)`
//   gives toggle i at tick i + 1 with id `p<k>`, then the commit; a toggle of no pendulum gives `[]`.
// - Replay digest: the spec's 21-action list on r03-g19-fx-small (7 of the 8 refusal reasons, each once); each
//   action's refusal or acceptance, schedule line, edits and outcome equal the spec table; the digest equals
//   `FingerprintChain.digest` of the 22 fingerprints collected here; action 5 with slot 2 changes it (plain `!=`, the
//   model's value `30b24eed…` printed, never pinned); `lockedPendulum` on r03-g19-locked leaves the fingerprint as it
//   was.
// - Shared pipeline: `PuzzleValidator.certify` (uniqueness `.goal`, maxLength the level budget) gives `valid`, shortest
//   equal to the toggle count and one solved state on fx-small, cx-after, sf-01 and sf-07; `pipelineParts` gives
//   (moves, move count, work), fx-small (3 toggles, 3, 1,351).
//
// Pinning (lead's brief): while `pinnedDigest` is "RECORD" the digest test prints `PROBE replay-digest <value>` and
// records no issue (``PendulumTimeglassReplayTests/checkReplayPin(_:_:)``); once the lead writes the value of two
// agreeing host runs in, the value must equal it (the model's digest is `325b0a4e…`, spec §Model predictions).
//
// No level and no plain enumeration is defined here: the R03-G19-01 levels are `TimeglassFixtures`', the
// counterexamples, the seeded levels, the model table and the plain count are the solver suite's
// (`TimeglassSolverFixtures`, written in parallel by agent A per the Fixture API of tasks.md). Every fixture call is
// wrapped in `do { … } catch { Issue.record(…) }` (``ReplayLevels``). Explicit types, plain loops, no nested closure
// literals, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

/// The fixtures used here, each loaded inside `do { … } catch { Issue.record(…) }`; the only place that names
/// `TimeglassSolverFixtures` and `TimeglassFixtures` levels.
private enum ReplayLevels {
    typealias Level = PendulumTimeglassLevel

    /// The level `make` builds, or nil after recording an issue naming `label`.
    static func loaded(_ label: String, _ make: () throws -> Level) -> Level? {
        do {
            return try make()
        } catch {
            Issue.record("\(label): the level does not build: \(error)")
            return nil
        }
    }

    /// The 31 levels of the model table, in its order (empty after an issue).
    static func small() -> [Level] {
        do {
            return try TimeglassSolverFixtures.smallLevels()
        } catch {
            Issue.record("smallLevels: \(error)")
            return []
        }
    }

    /// The model rows of ``small()``, by level id.
    static func rows() -> [String: TimeglassModelRow] {
        var result: [String: TimeglassModelRow] = [:]
        for row in TimeglassSolverFixtures.rows() { result[row.id] = row }
        return result
    }

    static func fxSmall() -> Level? { loaded("fx-small") { try TimeglassFixtures.fxSmall() } }
    static func cxSwap() -> Level? { loaded("cx-swap") { try TimeglassFixtures.cxSwap() } }
    static func cxRepeat() -> Level? { loaded("cx-repeat") { try TimeglassFixtures.cxRepeat() } }
    static func cxAfter() -> Level? { loaded("cx-after") { try TimeglassFixtures.cxAfter() } }
    static func locked() -> Level? { loaded("locked") { try TimeglassFixtures.locked() } }
    static func quad() -> Level? { loaded("quad") { try TimeglassFixtures.quad() } }
    static func tight() -> Level? { loaded("tight") { try TimeglassFixtures.tight() } }
    static func cxFlag() -> Level? { loaded("cx-flag") { try TimeglassSolverFixtures.cxFlag() } }
    static func sf(_ n: Int) -> Level? { loaded("sf-\(n)") { try TimeglassSolverFixtures.sf(n) } }
}

@Suite struct PendulumTimeglassReplayTests {
    typealias Level = PendulumTimeglassLevel
    typealias Run = PendulumTimeglassRun
    typealias Puzzle = PendulumTimeglassPuzzle
    typealias Play = PendulumTimeglassPlay
    typealias Action = PendulumTimeglassAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = PendulumTimeglassReplay
    typealias Solver = PendulumTimeglassSolver
    typealias F = TimeglassFixtures

    /// The pinned digest of ``script()`` on r03-g19-fx-small; "RECORD" until the lead pins the value of two agreeing
    /// host runs (T-R03G1902-008). The model's value is
    /// 325b0a4eaa27f334105ddf5c79f319c5863fc86955eb0f51849468dcae2c86c3 (spec §Model predictions).
    static let pinnedDigest: String = "325b0a4eaa27f334105ddf5c79f319c5863fc86955eb0f51849468dcae2c86c3"

    // MARK: - Helpers

    /// Compares the replay digest with `pinned`; a pin still reading "RECORD" prints `PROBE replay-digest <value>` and
    /// records no issue (the lead's RECORD path for this pin); any other pin must equal the value.
    static func checkReplayPin(_ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("PROBE replay-digest \(actual)")
        } else {
            #expect(actual == pinned, "pinned replay digest")
        }
    }

    /// The solver's result at the default budget from the level's start, its witness (solved or trivial, else nil)
    /// and its certificate (of the witness or of an unsolvable result); all nil after an issue.
    static func outcome(_ level: Level) -> (result: TimeglassSolverResult?, witness: TimeglassWitness?,
                                            certificate: ProductRefutation?) {
        let result: TimeglassSolverResult
        do {
            result = try Solver.solve(level)
        } catch {
            Issue.record("\(level.id): the solver refused: \(error)")
            return (result: nil, witness: nil, certificate: nil)
        }
        switch result {
        case .solved(let found), .trivial(let found):
            return (result: result, witness: found, certificate: found.certificate)
        case .unsolvable(_, let certificate):
            return (result: result, witness: nil, certificate: certificate)
        case .undecided:
            return (result: result, witness: nil, certificate: nil)
        }
    }

    /// The solver's witness of `level`, or nil.
    static func witness(_ level: Level) -> TimeglassWitness? {
        outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) -> ProductRefutation? {
        outcome(level).certificate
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

    /// The count `verifyCertificate` proves, or nil after recording its refusal.
    static func proven(_ level: Level, _ certificate: ProductRefutation) -> Int? {
        do {
            return try Replay.verifyCertificate(level, certificate)
        } catch {
            Issue.record("\(level.id): certificate refused: \(error)")
            return nil
        }
    }

    /// `witness` with its target and toggles replaced, every other field kept.
    static func rebuilt(_ witness: TimeglassWitness, target: TimeglassSchedule,
                        moves: [TimeglassToggle]) -> TimeglassWitness {
        TimeglassWitness(target: target, moves: moves, changedEntries: moves.count,
                         solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                         certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: TimeglassSchedule, moves: [TimeglassToggle]) -> TimeglassWitness {
        TimeglassWitness(target: target, moves: moves, changedEntries: moves.count, solutionCount: 1, work: 1,
                         contrast: nil, certificate: nil, contradictsFlag: false)
    }

    /// The toggle of pendulum `pendulum` in slot `slot`.
    static func toggle(_ pendulum: Int, _ slot: Int) -> TimeglassToggle {
        TimeglassToggle(pendulum: pendulum, slot: slot)
    }

    /// The number of dead ends of `certificate` under constraint 0 and 1 (others not counted).
    static func deadEndSplit(_ certificate: ProductRefutation) -> [Int] {
        var result: [Int] = [0, 0]
        for entry in certificate.entries {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 2 { result[constraint] += 1 }
        }
        return result
    }

    /// The witness actions without their commit, then `extra` as one toggle on tick n + 1 and a commit on n + 2,
    /// played on a fresh play of `level`; returns the play, the refusal reasons in order and whether `extra` had an id.
    static func playWithContrast(_ level: Level, _ found: TimeglassWitness,
                                 _ extra: TimeglassToggle) -> (play: Play, refused: [Reason], named: Bool) {
        var actions: [Action] = Replay.actions(for: found, in: level)
        if !actions.isEmpty { actions.removeLast() }
        let n: Int = found.moves.count
        var named: Bool = false
        if let contrast = Replay.action(extra, in: level, tick: n + 1) {
            actions.append(contrast)
            named = true
        }
        actions.append(.commit(tick: n + 2))
        var play: Play = Play(level: level)
        var refused: [Reason] = []
        for action in actions {
            if case .failure(let rejection) = play.apply(action) { refused.append(rejection.reason) }
        }
        return (play: play, refused: refused, named: named)
    }

    /// The fewest toggles from the start to a synchronizing schedule by the fixtures' plain breadth-first walk, or nil.
    static func plainShortest(_ level: Level) -> Int? {
        var best: Int?
        for (schedule, depth) in F.plainDepths(level) where F.plainJudge(level, schedule).hasPrefix("synced:") {
            if let known = best, known <= depth { continue }
            best = depth
        }
        return best
    }

    // MARK: - Certificates (T-R03G1902-005, SC-R03G1902-004)

    @Test func certificatesProveTheModelAndPlainCounts() {
        let rows: [String: TimeglassModelRow] = ReplayLevels.rows()
        var checked: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var none: Int = 0
        for level in ReplayLevels.small() {
            let found: (result: TimeglassSolverResult?, witness: TimeglassWitness?, certificate: ProductRefutation?) =
                Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate, got \(String(describing: found.result))")
                continue
            }
            guard let proven = Self.proven(level, certificate) else { continue }
            #expect(certificate.domainSizes == Run.domainSizes(level), "\(level.id): domain sizes")
            #expect(certificate.solutions.count == proven, "\(level.id): listed solutions")
            #expect(proven == TimeglassSolverFixtures.plainCount(level), "\(level.id): the plain count")
            if let row = rows[level.id] {
                #expect(proven == row.solutions, "\(level.id): the model's count")
                #expect(certificate.entries.count == row.entries, "\(level.id): the model's entries")
            } else {
                Issue.record("\(level.id): no model row")
            }
            if let witness = found.witness {
                #expect(witness.solutionCount == proven, "\(level.id): solution count")
                #expect(witness.isUnique == (proven == 1), "\(level.id): uniqueness")
            }
            if proven == 0 { none += 1 }
            if proven == 1 { unique += 1 }
            if proven >= 2 { several += 1 }
            checked += 1
        }
        // Unique: fx-small, cx-after, tight, cx-flag, sf-01, sf-07; unsolvable: cx-swap, cx-repeat, sf-04, 10, 11, 18.
        #expect(checked == 31)
        #expect(unique == 6)
        #expect(several == 19)
        #expect(none == 6)
    }

    @Test func namedCertificates() {
        // cx-swap and cx-repeat (both certifiedImpossible): unsolvable, proven 0 from 10 and 4 entries.
        var honest: Int = 0
        let flagged: [Level?] = [ReplayLevels.cxSwap(), ReplayLevels.cxRepeat()]
        let entries: [Int] = [10, 4]
        let works: [Int] = [19, 7]
        for index in 0..<flagged.count {
            guard let level = flagged[index] else { continue }
            let found: (result: TimeglassSolverResult?, witness: TimeglassWitness?, certificate: ProductRefutation?) =
                Self.outcome(level)
            guard case .unsolvable(let work, let certificate?)? = found.result else {
                Issue.record("\(level.id) must be unsolvable with a certificate: \(String(describing: found.result))")
                continue
            }
            #expect(level.certifiedImpossible)
            #expect(work == works[index], "\(level.id): work")
            #expect(certificate.entries.count == entries[index], "\(level.id): entries")
            #expect(certificate.solutions.isEmpty, "\(level.id): no listed solution")
            if Self.proven(level, certificate) == 0 { honest += 1 }
        }
        #expect(honest == 2, "both flags are honest")
        // quad: 1,237 synchronizing schedules from 7,351 entries.
        if let quad = ReplayLevels.quad() {
            if let certificate = Self.certificate(quad) {
                #expect(certificate.entries.count == 7_351)
                #expect(Self.proven(quad, certificate) == 1_237, "quad proves 1,237")
                let split: [Int] = [1_293, 4_821]
                #expect(Self.deadEndSplit(certificate) == split, "quad: dead ends by constraint")
            } else {
                Issue.record("quad: no certificate")
            }
        }
    }

    @Test func tamperedFxSmallCertificatesAreRefused() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let certificate = Self.certificate(small) else {
            Issue.record("fx-small: no certificate")
            return
        }
        let sizes: [Int] = Array(repeating: 2, count: 12)
        #expect(certificate.domainSizes == sizes)
        #expect(certificate.entries.count == 676)
        let split: [Int] = [87, 588]
        #expect(Self.deadEndSplit(certificate) == split, "fx-small: dead ends by constraint")
        #expect(Self.proven(small, certificate) == 1)
        guard certificate.entries.count > 5 else { return }
        // Entry 0: dead end p0 0000, p1 0000 by constraint 1; entry 1: the full vector p0 0000, p1 0001, p2 0000 by
        // constraint 1; entry 4: the solution (fxSolution).
        let first: RefutationEntry = .deadEnd(prefix: Array(repeating: 0, count: 8), constraint: 1)
        #expect(certificate.entries[0] == first, "entry 0")
        let full: [Int] = [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0]
        #expect(certificate.entries[1] == RefutationEntry.deadEnd(prefix: full, constraint: 1), "entry 1")
        let solution: [Int] = [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 1, 1]
        #expect(certificate.entries[4] == RefutationEntry.solution(solution), "entry 4")
        #expect(Run.schedule(small, values: solution) == F.fxSolution, "entry 4 is fxSolution")
        // Entry 5 removed.
        var dropped: [RefutationEntry] = certificate.entries
        dropped.remove(at: 5)
        let gap: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: dropped))
        #expect(gap == RefutationError.gap(entry: 5), "entry 5 removed")
        #expect(gap?.reasonCode == "vc.refutation.gap")
        // Entry 1 (a full-vector dead end) relabelled a solution: it does not synchronize.
        var relabelled: [RefutationEntry] = certificate.entries
        relabelled[1] = .solution(full)
        let notSolved: RefutationError? = Self.refusal(small,
                                                       ProductRefutation(domainSizes: sizes, entries: relabelled))
        #expect(notSolved == RefutationError.notSolved(entry: 1), "dead end 1 as a solution")
        #expect(notSolved?.reasonCode == "vc.refutation.notSolved")
        // Solution entry 4 relabelled a dead end of constraint 1 (and of every other number −1 … 2).
        for constraint in -1...2 {
            var dead: [RefutationEntry] = certificate.entries
            dead[4] = .deadEnd(prefix: solution, constraint: constraint)
            let notViolated: RefutationError? = Self.refusal(small,
                                                             ProductRefutation(domainSizes: sizes, entries: dead))
            #expect(notViolated == RefutationError.notViolated(entry: 4), "solution 4 as dead end \(constraint)")
            #expect(notViolated?.reasonCode == "vc.refutation.notViolated")
        }
        // Domain sizes one entry short, one too many, and another level's certificate: `.size` before any entry.
        let wrong: [[Int]] = [Array(repeating: 2, count: 11), Array(repeating: 2, count: 13)]
        for changedSizes in wrong {
            let changed: ProductRefutation = ProductRefutation(domainSizes: changedSizes,
                                                               entries: certificate.entries)
            let error: RefutationError? = Self.refusal(small, changed)
            if case .size(let detail)? = error {
                #expect(detail.contains("differ"), "\(changedSizes.count) sizes: the size check of the level")
                #expect(detail.contains("\(changedSizes)") && detail.contains("\(sizes)"), "both size lists named")
            } else {
                Issue.record("\(changedSizes.count) sizes: expected a size refusal, got \(String(describing: error))")
            }
            #expect(error?.reasonCode == "vc.refutation.size")
        }
        if let after = ReplayLevels.cxAfter(), let other = Self.certificate(after) {
            if case .size? = Self.refusal(small, other) {} else { Issue.record("expected a size refusal (cx-after)") }
        }
    }

    // MARK: - Contrast commit (T-R03G1902-005, SC-R03G1902-005)

    @Test func contrastCommitGivesTheContrastReason() {
        var contrasts: Int = 0
        var failed: Int = 0
        var others: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): every model witness from the start carries a contrast")
                continue
            }
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(Run.moves(level, found.target).contains(contrast.move), "\(level.id): a listed toggle")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: TimeglassJudgement = Run.physicalJudge(level, moved)
            #expect(judged == contrast.reason, "\(level.id): the reason is the physical judgement")
            if case .synced = judged { Issue.record("\(level.id): the contrast still synchronizes") }
            contrasts += 1
            let played: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(level, found,
                                                                                            contrast.move)
            #expect(played.named, "\(level.id): the contrast has a pendulum id")
            if found.moveCount + 1 <= level.budget && !level.certifiedImpossible {
                #expect(played.refused.isEmpty, "\(level.id): every action accepted")
                #expect(played.play.outcome == .failedCommit(contrast.reason), "\(level.id): failed commit")
                failed += 1
            } else {
                others += 1
                if level.certifiedImpossible {
                    #expect(played.play.outcome == .impossible, "\(level.id): a flagged level commits impossible")
                } else {
                    #expect(played.refused.contains(.budgetExhausted), "\(level.id): the toggle past the budget")
                }
            }
        }
        // 25 witnesses; tight, cx-flag, sf-02, sf-12, sf-16 and sf-20 have no room for the contrast or are flagged.
        #expect(contrasts == 25)
        #expect(failed == 19)
        #expect(others == 6)
    }

    @Test func fxSmallContrastCommit() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let found = Self.witness(small), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(contrast.move == Self.toggle(0, 0), "fx-small p0 s0")
        let reason: TimeglassJudgement = .contact(tick: 8, first: 0, second: 1)
        #expect(contrast.reason == reason)
        let played: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(small, found, contrast.move)
        #expect(played.refused.isEmpty)
        #expect(played.play.outcome == .failedCommit(reason))
        #expect(played.play.outcome.canonicalText == "failedCommit:contact:8:0,1")
        #expect(played.play.edits == 4)
        #expect(played.play.schedule == F.schedule([[0], [], [2], [1, 2]]))
    }

    // MARK: - Witness checks (T-R03G1902-005, FR-R03G1902-009)

    @Test func actionListIsAsStated() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let moves: [TimeglassToggle] = [Self.toggle(1, 3), Self.toggle(2, 2), Self.toggle(2, 3)]
        let expected: [Action] = [
            .toggle(pendulum: "p1", slot: 3, tick: 1), .toggle(pendulum: "p2", slot: 2, tick: 2),
            .toggle(pendulum: "p2", slot: 3, tick: 3), .commit(tick: 4),
        ]
        let hand: TimeglassWitness = Self.handWitness(target: F.fxSolution, moves: moves)
        #expect(Replay.actions(for: hand, in: small) == expected)
        #expect(Replay.verify(small, witness: hand))
        if let found = Self.witness(small) {
            #expect(found.moves == moves, "the solver's witness (acceptance scenario 1)")
            #expect(found.target == F.fxSolution)
            #expect(Replay.actions(for: found, in: small) == expected)
            #expect(Replay.verify(small, witness: found))
        } else {
            Issue.record("fx-small is solvable")
        }
        // No toggles: only a commit, of a start that does not synchronize.
        let empty: TimeglassWitness = Self.handWitness(target: small.startSchedule, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: empty, in: small) == commitOnly)
        #expect(!Replay.verify(small, witness: empty))
        // A toggle of no pendulum (3, or −1), alone or after valid ones: no id, so no list and no verify.
        let strays: [TimeglassToggle] = [Self.toggle(3, 0), Self.toggle(-1, 0)]
        for stray in strays {
            #expect(Replay.action(stray, in: small, tick: 1) == nil, "pendulum \(stray.pendulum) has no id")
            let alone: TimeglassWitness = Self.handWitness(target: small.startSchedule, moves: [stray])
            #expect(Replay.actions(for: alone, in: small).isEmpty)
            #expect(!Replay.verify(small, witness: alone))
            var tail: [TimeglassToggle] = moves
            tail.append(stray)
            #expect(Replay.actions(for: Self.handWitness(target: F.fxSolution, moves: tail), in: small).isEmpty)
        }
    }

    @Test func everyWitnessWithinBudgetVerifies() {
        var witnesses: Int = 0
        var verified: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            witnesses += 1
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let puzzle: Puzzle = Puzzle(level: level)
            let reached: TimeglassSchedule? = PuzzleReplay.replayed(puzzle, moves: found.moves,
                                                                    from: level.startSchedule)
            #expect(reached == found.target, "\(level.id): the toggles reach the target")
            #expect(puzzle.isBoard(found.target), "\(level.id): the target is a board")
            #expect(puzzle.isSolved(found.target), "\(level.id): the target synchronizes")
            #expect(found.contradictsFlag == level.certifiedImpossible, "\(level.id): the flag contradiction")
            #expect(found.moveCount == found.moves.count, "\(level.id): move count")
            #expect(Replay.actions(for: found, in: level).count == found.moves.count + 1, "\(level.id): actions")
        }
        // 25 witnesses: all but tight (2 > 1) and cx-flag (flagged) verify.
        #expect(witnesses == 25)
        #expect(verified == 23)
    }

    @Test func tamperedWitnessesDoNotVerify() {
        var tampered: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [TimeglassToggle] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one toggle dropped")
            guard let step = Run.moves(level, found.target).first,
                  let off = Run.applied(level, found.target, step) else {
                Issue.record("\(level.id): a toggle at the target")
                continue
            }
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: off, moves: found.moves)),
                    "\(level.id): target one toggle off")
            tampered += 1
        }
        #expect(tampered == 23)
        // Targets that are not boards (fx-small): 3 slots, slot 3 [2, 1], slot 3 [1, 1], slot 0 [4].
        guard let small = ReplayLevels.fxSmall() else { return }
        let moves: [TimeglassToggle] = [Self.toggle(1, 3), Self.toggle(2, 2), Self.toggle(2, 3)]
        let notBoards: [[[Int]]] = [[[], [], [2]], [[], [], [2], [2, 1]], [[], [], [2], [1, 1]], [[4], [], [2], [1, 2]]]
        for holds in notBoards {
            let target: TimeglassSchedule = F.schedule(holds)
            #expect(!Replay.verify(small, witness: Self.handWitness(target: target, moves: moves)),
                    "\(target.line) is not a board")
        }
    }

    @Test func tightWitnessBeyondTheBudgetDoesNotVerify() {
        guard let tight = ReplayLevels.tight() else { return }
        guard let found = Self.witness(tight) else {
            Issue.record("tight is solvable")
            return
        }
        #expect(tight.budget == 1)
        let expected: [TimeglassToggle] = [Self.toggle(0, 0), Self.toggle(1, 0)]
        #expect(found.moves == expected, "p0 s0, p1 s0")
        #expect(found.target == F.schedule([[0, 1], []]))
        #expect(!found.contradictsFlag)
        #expect(!Replay.verify(tight, witness: found), "over budget")
        let reached: TimeglassSchedule? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.moves,
                                                                from: tight.startSchedule)
        #expect(reached == found.target, "the puzzle check alone would accept it")
        var play: Play = Play(level: tight)
        var reasons: [Reason] = []
        var refusedAt: [Int] = []
        let actions: [Action] = Replay.actions(for: found, in: tight)
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                reasons.append(rejection.reason)
                refusedAt.append(index)
            }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons, "refusals")
        #expect(refusedAt == [1], "toggle 2 is refused")
        #expect(play.edits == 1)
        #expect(play.outcome != .solved, "not solved")
    }

    @Test func flaggedLevelDoesNotVerify() {
        // cx-after verifies; cx-flag (counterexample 2, cx-after's data flagged) does not, though it synchronizes.
        guard let after = ReplayLevels.cxAfter(), let flagged = ReplayLevels.cxFlag() else { return }
        let moves: [TimeglassToggle] = [Self.toggle(0, 1), Self.toggle(1, 0)]
        let target: TimeglassSchedule = F.schedule([[1], [0]])
        if let plain = Self.witness(after) {
            #expect(plain.moves == moves)
            #expect(plain.target == target)
            #expect(Replay.verify(after, witness: plain))
            #expect(!plain.contradictsFlag)
        } else {
            Issue.record("cx-after is solvable")
        }
        guard let found = Self.witness(flagged) else {
            Issue.record("cx-flag is physically solvable")
            return
        }
        #expect(flagged.certifiedImpossible)
        #expect(found.contradictsFlag)
        #expect(found.moves == moves, "p0 s1, p1 s0")
        #expect(found.target == target)
        #expect(found.moveCount <= flagged.budget)
        #expect(!Replay.verify(flagged, witness: found))
        let reached: TimeglassSchedule? = PuzzleReplay.replayed(Puzzle(level: flagged), moves: found.moves,
                                                                from: flagged.startSchedule)
        #expect(reached == found.target, "PuzzleReplay.replayed still reaches the target")
        var play: Play = Play(level: flagged)
        var refused: Int = 0
        for action in Replay.actions(for: found, in: flagged) {
            if case .failure = play.apply(action) { refused += 1 }
        }
        #expect(refused == 0)
        #expect(play.outcome == .impossible)
        #expect(play.schedule == found.target)
    }

    // MARK: - Replay digest (T-R03G1902-007, FR-R03G1902-010, SC-R03G1902-006)

    /// The spec's 21 actions on r03-g19-fx-small as (kind, pendulum id, slot, tick); id and slot unused but for
    /// toggles.
    static let scriptTable: [(kind: String, id: String, slot: Int, tick: Int)] = [
        ("undo", "", 0, 0), ("redo", "", 0, 0), ("toggle", "p3", 0, 1), ("toggle", "p0", 4, 1),
        ("toggle", "p1", 3, 1), ("toggle", "p2", 2, 1), ("commit", "", 0, 2), ("toggle", "p2", 2, 3),
        ("toggle", "p2", 3, 4), ("toggle", "p0", 0, 5), ("toggle", "p0", 0, 6), ("toggle", "p0", 0, 7),
        ("toggle", "p0", 0, 8), ("undo", "", 0, 9), ("redo", "", 0, 10), ("commit", "", 0, 11), ("undo", "", 0, 12),
        ("restart", "", 0, 13), ("undo", "", 0, 14), ("commit", "", 0, 15), ("toggle", "p0", 0, 16),
    ]

    /// The actions of ``scriptTable``, built in a loop.
    static func script() -> [Action] {
        var result: [Action] = []
        for row in scriptTable {
            switch row.kind {
            case "toggle": result.append(.toggle(pendulum: row.id, slot: row.slot, tick: row.tick))
            case "undo": result.append(.undo(tick: row.tick))
            case "redo": result.append(.redo(tick: row.tick))
            case "restart": result.append(.restart(tick: row.tick))
            default: result.append(.commit(tick: row.tick))
            }
        }
        return result
    }

    /// After each action: the refusal reason's raw value, or `accepted`.
    static let expectedKinds: [String] = [
        "nothingToUndo", "nothingToRedo", "unknownPendulum", "badSlot", "accepted", "staleTick", "accepted",
        "accepted", "accepted", "accepted", "accepted", "accepted", "budgetExhausted", "accepted", "accepted",
        "accepted", "accepted", "accepted", "accepted", "accepted", "levelEnded",
    ]
    /// After each action: the schedule line.
    static let expectedLines: [String] = [
        "-|-|-|-", "-|-|-|-", "-|-|-|-", "-|-|-|-", "-|-|-|1", "-|-|-|1", "-|-|-|1", "-|-|2|1", "-|-|2|1,2",
        "0|-|2|1,2", "-|-|2|1,2", "0|-|2|1,2", "0|-|2|1,2", "-|-|2|1,2", "0|-|2|1,2", "0|-|2|1,2", "-|-|2|1,2",
        "-|-|-|-", "-|-|2|1,2", "-|-|2|1,2", "-|-|2|1,2",
    ]
    /// After each action: the edits spent.
    static let expectedEdits: [Int] = [0, 0, 0, 0, 1, 1, 1, 2, 3, 4, 5, 6, 6, 5, 6, 6, 5, 0, 5, 5, 5]
    /// After each action: the outcome's canonical text.
    static let expectedOutcomes: [String] = [
        "open", "open", "open", "open", "open", "open", "failedCommit:contact:14:0,1", "open", "open", "open", "open",
        "open", "open", "open", "open", "failedCommit:contact:8:0,1", "open", "open", "open", "solved", "solved",
    ]
    /// The actions of ``script()`` (1-based) that are refused, so their fingerprint repeats the one before.
    static let refusedActions: Set<Int> = [1, 2, 3, 4, 6, 13, 21]

    /// The kind of one `apply` result: the refusal reason's raw value, else `accepted`.
    static func kind(_ result: Result<Play.Outcome, ActionRejected>) -> String {
        switch result {
        case .failure(let rejection): return rejection.reason.rawValue
        case .success: return "accepted"
        }
    }

    /// The fingerprints of a fresh play of `level`, then after each action, collected here.
    static func fingerprints(_ level: Level, actions: [Action]) -> [String] {
        var play: Play = Play(level: level)
        var lines: [String] = [play.fingerprint]
        for action in actions {
            _ = play.apply(action)
            lines.append(play.fingerprint)
        }
        return lines
    }

    @Test func scriptEqualsTheSpecTable() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = Self.script()
        #expect(actions.count == 21)
        #expect(Self.expectedKinds.count == 21)
        #expect(Self.expectedLines.count == 21)
        #expect(Self.expectedEdits.count == 21)
        #expect(Self.expectedOutcomes.count == 21)
        guard actions.count == 21, Self.expectedKinds.count == 21, Self.expectedLines.count == 21,
              Self.expectedEdits.count == 21, Self.expectedOutcomes.count == 21 else { return }
        #expect(small.budget == 6)
        #expect(small.startSchedule.line == "-|-|-|-")
        var play: Play = Play(level: small)
        var kinds: [String] = []
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            kinds.append(Self.kind(result))
            #expect(Self.kind(result) == Self.expectedKinds[index], "kind of action \(index + 1)")
            #expect(play.schedule.line == Self.expectedLines[index], "schedule after action \(index + 1)")
            #expect(play.edits == Self.expectedEdits[index], "edits after action \(index + 1)")
            #expect(play.outcome.canonicalText == Self.expectedOutcomes[index], "outcome after action \(index + 1)")
            if index == 8 {
                #expect(play.schedule == F.fxSolution, "the witness target after action 9, not committed")
                #expect(Run.physicalJudge(small, play.schedule) == TimeglassJudgement.synced(tick: 11))
            }
        }
        #expect(kinds == Self.expectedKinds)
        // Seven of the eight refusal reasons appear, each exactly once; lockedPendulum is shown on locked.
        var seenReasons: Int = 0
        for reason in Reason.allCases {
            var seen: Int = 0
            for found in kinds where found == reason.rawValue { seen += 1 }
            if reason == .lockedPendulum {
                #expect(seen == 0, "lockedPendulum is not in the list")
            } else {
                #expect(seen == 1, "\(reason) once")
                seenReasons += 1
            }
        }
        #expect(seenReasons == 7)
        #expect(Reason.allCases.count == 8)
        #expect(play.schedule == F.fxSolution)
        #expect(play.outcome == .solved)
    }

    @Test func lockedPendulumIsRefusedOnLocked() {
        guard let level = ReplayLevels.locked() else { return }
        #expect(level.locked == [1])
        var play: Play = Play(level: level)
        let before: String = play.fingerprint
        let refused: Action = .toggle(pendulum: "p1", slot: 0, tick: 0)
        let result: Result<Play.Outcome, ActionRejected> = play.apply(refused)
        if case .failure(let rejection) = result {
            #expect(rejection.reason == .lockedPendulum)
            #expect(rejection.cue == .lockPendulum)
        } else {
            Issue.record("toggle p1 slot 0 on locked must be refused, got \(result)")
        }
        #expect(play.fingerprint == before, "the fingerprint is unchanged")
        #expect(play.schedule == level.startSchedule)
        #expect(play.edits == 0)
        #expect(play.tick == nil, "a refusal takes no tick")
        #expect(Replay.digest(level, actions: [refused]) == FingerprintChain.digest([before, before]))
        // The refusal took no tick, so a toggle of the free p0 at tick 0 is accepted.
        let accepted: Result<Play.Outcome, ActionRejected> = play.apply(.toggle(pendulum: "p0", slot: 0, tick: 0))
        #expect(Self.kind(accepted) == "accepted")
        #expect(play.edits == 1)
    }

    @Test func digestMatchesPinnedValue() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let hash: String = Replay.digest(small, actions: Self.script())
        #expect(hash.count == 64)
        #expect(hash == Replay.digest(small, actions: Self.script()), "the same list gives the same digest")
        Self.checkReplayPin(hash, Self.pinnedDigest)
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(small, actions: actions)
        let lines: [String] = Self.fingerprints(small, actions: actions)
        #expect(lines.count == 22)
        guard lines.count == 22 else { return }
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
        // lines[k] follows action k (1-based). A refused action repeats the line before it (the fingerprint excludes
        // the last tick); every accepted action here changes the schedule, the edits or the outcome.
        for k in 1...21 {
            if Self.refusedActions.contains(k) {
                #expect(lines[k] == lines[k - 1], "action \(k) refused")
            } else {
                #expect(lines[k] != lines[k - 1], "action \(k) accepted")
            }
        }
        #expect(lines[14] == lines[11], "undo restores the snapshot after action 11")
        #expect(lines[15] == lines[12], "redo restores the snapshot after action 12")
        #expect(lines[17] == lines[14], "undo after the failed commit restores the target")
        #expect(lines[18] == lines[0], "restart returns to the start fingerprint")
        #expect(lines[19] == lines[17], "undo of the restart")
        #expect(lines[9] != lines[11], "same schedule, more edits spent")
        let empty: String = Replay.digest(small, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: small).fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithActionFive() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = Self.script()
        guard actions.count == 21 else {
            Issue.record("the script has 21 actions")
            return
        }
        let digest: String = Replay.digest(small, actions: actions)
        var changedActions: [Action] = actions
        changedActions[4] = .toggle(pendulum: "p1", slot: 2, tick: 1)
        let changed: String = Replay.digest(small, actions: changedActions)
        // Plain inequality, never a pin; the model gives
        // 30b24eed6403ce364f1d81c9cba021ed5066b578adeacc356133beebb0f2b3ad.
        print("PROBE replay-digest-action5-slot2 \(changed)")
        #expect(changed.count == 64)
        #expect(changed != digest)
        let original: [String] = Self.fingerprints(small, actions: actions)
        let lines: [String] = Self.fingerprints(small, actions: changedActions)
        #expect(lines[4] == original[4], "the lines before action 5 agree")
        #expect(lines[5] != original[5], "action 5 holds p1 in slot 2 instead of 3")
        var play: Play = Play(level: small)
        for index in 0..<5 { _ = play.apply(changedActions[index]) }
        #expect(play.schedule.line == "-|-|1|-")
        #expect(play.edits == 1)
    }

    // MARK: - Shared pipeline (T-R03G1902-007, FR-R03G1902-012, SC-R03G1902-007)

    @Test func certifyAgreesWithWitnesses() {
        let levels: [Level?] = [ReplayLevels.fxSmall(), ReplayLevels.cxAfter(), ReplayLevels.sf(1), ReplayLevels.sf(7)]
        let toggles: [Int] = [3, 2, 2, 3]
        var certified: Int = 0
        for index in 0..<levels.count {
            guard let level = levels[index] else { continue }
            guard let found = Self.witness(level) else {
                Issue.record("\(level.id) is solvable")
                continue
            }
            #expect(found.isUnique, "\(level.id): unique")
            #expect(found.moveCount == toggles[index], "\(level.id): toggle count")
            #expect(Self.plainShortest(level) == found.moveCount, "\(level.id): plain breadth-first depth")
            let rules: Puzzle = Puzzle(level: level)
            let certificate: PuzzleCertificate
            do {
                let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: level.budget)
                let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                    rulesID: rules.rulesID, start: level.startSchedule, solution: found.moves, uniqueness: .goal,
                    budget: budget)
                certificate = PuzzleValidator.certify(stored, rules: rules)
            } catch {
                Issue.record("\(level.id): the stored level does not build: \(error)")
                continue
            }
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            #expect(certificate.solvedStates == 1, "\(level.id): one solved state")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        #expect(certified == 4)
    }

    @Test func pipelinePartsCarryMovesCountAndWork() {
        var checked: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            let parts: (solution: [TimeglassToggle], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.changedEntries, "\(level.id): shortest is the changed entries")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked == 25)
        guard let small = ReplayLevels.fxSmall() else { return }
        if let found = Self.witness(small) {
            let parts: (solution: [TimeglassToggle], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            let expected: [TimeglassToggle] = [Self.toggle(1, 3), Self.toggle(2, 2), Self.toggle(2, 3)]
            #expect(parts.solution == expected)
            #expect(parts.shortest == 3)
            #expect(parts.explored == 1_351)
        } else {
            Issue.record("fx-small is solvable")
        }
    }
}
