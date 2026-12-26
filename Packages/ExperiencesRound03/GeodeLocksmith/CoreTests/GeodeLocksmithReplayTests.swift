// GeodeLocksmithReplayTests — feature R03-G25-02 T-R03G2502-005, 007, 012, 015 and 016 (agent D) (User Stories 1,
// 3, 4 and 5; FR-R03G2502-004, 008, 009, 010, 012; SC-R03G2502-004 … 008; spec §Model predictions, §Replay, invalid
// actions, UI and limits and §Counterexamples; plan §Reasons that cannot fire rows 7 and 9; contracts/solver.md
// §Tests, replay tests 1 … 16). The public checks of Geode Locksmith's solver output, the replay digest and the shared
// pipeline:
// - Certificates: every certificate of the 26 model levels is accepted by `verifyCertificate`, which returns the
//   model row's solution count and the plain count; 8 prove 0, sd-05 proves 12 with 150 entries, cx-cleave 0 with 80.
//   Eight tampered fx-small certificates are refused (entry 0 the dead end `0,0` of constraint 0, entry 5 the dead end
//   `0,4,1`, entry 8 the full-vector dead end `0,4,4,0` of constraint 0, entry 50 the solution `2,3,4,3`): entry 5
//   removed → gap(entry: 5); solution 50 as a dead end of constraint 0 → notViolated(entry: 50); entry 0 as a
//   solution → size("setting"); entry 0 as constraint 1 → notViolated(entry: 0); the last entry dropped →
//   incomplete; no entry → incomplete; entry 8 as a solution → notSolved(entry: 8); domain sizes [6, 5, 6] → `.size`
//   before any entry.
// - Contrast commit (cannot-fire row 7): every one of the 18 contrast reasons is `physicalJudge` of the contrast
//   state, never `solved` or `impossible`; on the 11 eligible levels (witness edits + 1 ≤ budget, not flagged) the
//   witness actions without the commit, the contrast as one edit and a commit give exactly `failedCommit:` + the
//   reason.
// - Witness checks (cannot-fire row 9): `actions(for:in:)` gives edit i at tick i + 1 with ids `g<k>`, then the
//   commit; 18 witnesses, 16 verify (all but cx-short and cx-flag). `verify` is false, each at its named step, for a
//   dropped edit (the count step), a target one edit off (the physical judgement), a first edit swapped (the replay
//   comparison), a trivial witness (the count step), cx-short (the play refuses the fourth edit `budgetExhausted`)
//   and cx-flag (the commit ends `impossible`, though `PuzzleReplay.replayed` reaches its target).
// - Replay digest: the spec's 27-action list on r03-g25-locked (`GeodeLocksmithReplayScript`; all nine refusal
//   reasons, each once) equals the spec table action by action; the digest goes through the non-failing pin helper
//   `replayDigestIsPinned` and equals `FingerprintChain.digest` of the 28 fingerprints collected here; action 15
//   turned g1 −1 changes it (plain `!=`, printed, never pinned); the empty list hashes the start fingerprint alone.
// - Shared pipeline (FR-R03G2502-012, SC-R03G2502-007): `PuzzleValidator.certify` (uniqueness `.goal`, maxLength the
//   level budget) gives `valid`, shortest equal to the edit count, one solved state and the stated explored counts on
//   fx-small, solo, locked, plain, deep, wide, sd-01, sd-03 and sd-12; `pipelineParts` gives (edits, move count,
//   work).
//
// Pinning (the placeholder pin rule of plan.md and tasks.md): the replay digest is read through the non-failing helper
// `replayDigestIsPinned`, which prints its two labelled lines on every run, before and after the pin, asserts 64
// lowercase hex characters and compares with the pin whenever the pin holds a digest; `checkPin` (which records an
// issue on a placeholder) is never used for it, and no line printed here starts with `PROBE ` (the probe suite owns
// those).
//
// No level and no plain enumeration is defined here but fx-small with budget 4 (analyze A4): the R03-G25-01 levels
// are `GeodeLocksmithFixtures`', the data-only levels, the seeded levels, the model table and the plain count are the
// solver suite's (`GeodeLocksmithSolverFixtures`). Every level loader is called inside a do-catch that records an
// issue (`ReplayLevels`). Expected values are the g2502 model's (spec §Model predictions). Explicit types, plain
// loops, no nested closure or nested array literals, no random source, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

/// The 27-action replay list of spec §Model predictions on r03-g25-locked (g2 locked; budget 5; start `00/2/0`),
/// shared by the replay digest tests and the probe suite (`GeodeLocksmithSolverProbeTests`). Deterministic literal
/// data; cost O(27) to build.
enum GeodeLocksmithReplayScript {
    /// The rows of the list, one ";"-separated line each (9 fields): kind (turnRing, turnCut, shiftCut, undo, redo,
    /// restart, commit), ring id ("" unless a turnRing), step ("" for undo, redo, restart and commit), tick, the
    /// expected result ("ok" or the `ActionRejected.Reason` raw value), the cue's raw value ("" for an accepted
    /// action), and after the action the state line, the edits spent and the outcome's canonical text.
    static let table: [String] = [
        "undo;;;0;nothingToUndo;none;00/2/0;0;open",
        "redo;;;0;nothingToRedo;none;00/2/0;0;open",
        "turnRing;g3;1;1;unknownRing;shakeRing;00/2/0;0;open",
        "turnRing;g1;2;1;stepOutOfRange;shakeRing;00/2/0;0;open",
        "turnRing;g2;1;1;lockedRing;lockRing;00/2/0;0;open",
        "shiftCut;;1;1;ok;;00/2/1;1;open",
        "shiftCut;;1;2;ok;;00/2/2;2;open",
        "shiftCut;;1;3;cutOutOfRange;bumpCut;00/2/2;2;open",
        "commit;;;2;staleTick;none;00/2/2;2;open",
        "commit;;;4;ok;;00/2/2;2;failedCommit:missing:1.-1",
        "undo;;;5;ok;;00/2/1;1;open",
        "undo;;;6;ok;;00/2/0;0;open",
        "turnCut;;1;7;ok;;00/3/0;1;open",
        "turnCut;;1;8;ok;;00/4/0;2;open",
        "turnRing;g1;1;9;ok;;10/4/0;3;open",
        "turnRing;g1;1;10;ok;;20/4/0;4;open",
        "commit;;;11;ok;;20/4/0;4;failedCommit:excess:1.0",
        "turnCut;;-1;12;ok;;20/3/0;5;open",
        "shiftCut;;-1;13;budgetExhausted;flashBudget;20/3/0;5;open",
        "undo;;;14;ok;;20/4/0;4;open",
        "undo;;;15;ok;;10/4/0;3;open",
        "redo;;;16;ok;;20/4/0;4;open",
        "restart;;;17;ok;;00/2/0;0;open",
        "undo;;;18;ok;;20/4/0;4;open",
        "undo;;;19;ok;;10/4/0;3;open",
        "commit;;;20;ok;;10/4/0;3;solved",
        "turnRing;g1;-1;21;levelEnded;none;10/4/0;3;solved",
    ]

    /// The 27 actions of ``table``, built once in a loop, in list order (= ``build()``).
    static let actions: [GeodeLocksmithAction] = build()

    /// The fields of row `row` of ``table`` (9 fields; empty fields kept). Deterministic; cost O(row length).
    static func fields(_ row: String) -> [String] {
        var result: [String] = []
        for part in row.split(separator: ";", omittingEmptySubsequences: false) { result.append(String(part)) }
        return result
    }

    /// The actions of ``table``, one per row of 9 fields (a row of another length is skipped, so the count test
    /// fails). A step or tick that does not parse becomes −1 (refused `stepOutOfRange` or `staleTick`), so a typo
    /// shows up in the table test. Deterministic; cost O(27).
    static func build() -> [GeodeLocksmithAction] {
        var result: [GeodeLocksmithAction] = []
        for row in table {
            let parts: [String] = fields(row)
            guard parts.count == 9 else { continue }
            let step: Int = Int(parts[2]) ?? -1
            let tick: Int = Int(parts[3]) ?? -1
            switch parts[0] {
            case "turnRing": result.append(.turnRing(ring: parts[1], step: step, tick: tick))
            case "turnCut": result.append(.turnCut(step: step, tick: tick))
            case "shiftCut": result.append(.shiftCut(step: step, tick: tick))
            case "undo": result.append(.undo(tick: tick))
            case "redo": result.append(.redo(tick: tick))
            case "restart": result.append(.restart(tick: tick))
            default: result.append(.commit(tick: tick))
            }
        }
        return result
    }

    /// ``actions`` with row 15's step +1 replaced by −1 (`.turnRing(ring: "g1", step: -1, tick: 9)`). Deterministic;
    /// cost O(27).
    static func actionFifteenV2() -> [GeodeLocksmithAction] {
        var changed: [GeodeLocksmithAction] = actions
        if changed.count > 14, case .turnRing(let ring, _, let tick) = changed[14] {
            changed[14] = .turnRing(ring: ring, step: -1, tick: tick)
        }
        return changed
    }
}

/// The levels used here, each loader called inside `do { … } catch { Issue.record(…) }`; the only place in this file
/// that names `GeodeLocksmithSolverFixtures` and `GeodeLocksmithFixtures` levels. Deterministic; cost one level
/// initializer per level (the 26 model levels: 26).
private enum ReplayLevels {
    typealias Level = GeodeLocksmithLevel

    /// r03-g25-fx-small (R03-G25-01's certified fixture), or nil after recording an issue.
    static func fxSmall() -> Level? {
        do {
            return try GeodeLocksmithFixtures.fxSmall()
        } catch {
            Issue.record("fx-small: the level does not build: \(error)")
            return nil
        }
    }

    /// r03-g25-locked (g2 locked), or nil after recording an issue.
    static func locked() -> Level? {
        do {
            return try GeodeLocksmithFixtures.locked()
        } catch {
            Issue.record("locked: the level does not build: \(error)")
            return nil
        }
    }

    /// r03-g25-cx-short (fx-small's data with budget 3), or nil after recording an issue.
    static func cxShort() -> Level? {
        do {
            return try GeodeLocksmithSolverFixtures.cxShort()
        } catch {
            Issue.record("cx-short: the level does not build: \(error)")
            return nil
        }
    }

    /// r03-g25-cx-flag (locked's data, flagged), or nil after recording an issue.
    static func cxFlag() -> Level? {
        do {
            return try GeodeLocksmithSolverFixtures.cxFlag()
        } catch {
            Issue.record("cx-flag: the level does not build: \(error)")
            return nil
        }
    }

    /// The seeded level `n` (1 … 12), or nil after recording an issue.
    static func sd(_ n: Int) -> Level? {
        do {
            return try GeodeLocksmithSolverFixtures.sd(n)
        } catch {
            Issue.record("sd-\(n): the level does not build: \(error)")
            return nil
        }
    }

    /// The 26 levels of the model table, in its order (empty after an issue).
    static func modelLevels() -> [Level] {
        do {
            return try GeodeLocksmithSolverFixtures.modelLevels()
        } catch {
            Issue.record("modelLevels: \(error)")
            return []
        }
    }

    /// The model level with id `id`, or nil after recording an issue.
    static func model(_ id: String) -> Level? {
        for level in modelLevels() where level.id == id { return level }
        Issue.record("\(id): not among the model levels")
        return nil
    }

    /// fx-small's literals with budget 4 and id `r03-g25-fx-small-b4`, through `GeodeLocksmithFixtures.level`
    /// (contracts/solver.md §Tests; analyze A4): the level that holds fx-small's witness within its budget. Nil after
    /// recording an issue.
    static func fxSmallBudgetFour() -> Level? {
        do {
            return try GeodeLocksmithFixtures.level("fx-small-b4", rings: 2, crystals: "2.-2 0.-1 1.-1 2.0 -2.1",
                                                    start: "51/1/1", target: "2.-1 -2.0 -1.0 -1.1", budget: 4)
        } catch {
            Issue.record("fx-small-b4: the level does not build: \(error)")
            return nil
        }
    }
}

@Suite struct GeodeLocksmithReplayTests {
    typealias Level = GeodeLocksmithLevel
    typealias Geode = GeodeLocksmithGeode
    typealias Puzzle = GeodeLocksmithPuzzle
    typealias Play = GeodeLocksmithPlay
    typealias Action = GeodeLocksmithAction
    typealias Edit = GeodeLocksmithEdit
    typealias State = GeodeLocksmithState
    typealias Witness = GeodeLocksmithWitness
    typealias Reason = ActionRejected.Reason
    typealias Replay = GeodeLocksmithReplay
    typealias Solver = GeodeLocksmithSolver
    typealias Fixtures = GeodeLocksmithSolverFixtures

    /// The pinned digest of ``GeodeLocksmithReplayScript/actions`` on r03-g25-locked (the placeholder pin rule):
    /// the placeholder word until two agreeing exit-0 host runs print the same digest, which the lead then writes
    /// here; ``replayDigestIsPinned()`` compares it on every run once it holds a digest.
    static let pinnedReplayDigest: String = "ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e"

    /// The digest of the model (spec §Model predictions), printed beside the computed one, never asserted.
    static let modelReplayDigest: String = "ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e"

    /// The model's digest of locked's own 4 witness actions (spec §Model predictions), printed, never asserted.
    static let modelWitnessDigest: String = "26fc2c3c405945d0eda1b164bb696e20d531e3de4d23c8a93303995cbd3c5043"

    /// The model's digest of the list with action 15 turned g1 −1 (spec §Model predictions), printed, never asserted.
    static let modelActionFifteenDigest: String = "39a9eed1f3617b564aeb5298003aa537352fc694346340aeb2a894cea9d5415f"

    /// The model's digest of the empty list (spec §Model predictions), printed, never asserted.
    static let modelEmptyDigest: String = "157f6a5d79d137604ee8d4d7fddae40c6c00733a4dada663550c6489ca2909d6"

    /// The 1-based rows of the replay list that are refused (spec §Model predictions): nine, one per reason.
    static let refusedActions: Set<Int> = [1, 2, 3, 4, 5, 8, 9, 19, 27]

    // MARK: - Helpers

    /// The solver's result at the default budget from `start` (default the level's start), its witness (solved or
    /// trivial, else nil) and its certificate (of the witness or of an unsolvable result); all nil after an issue.
    static func outcome(_ level: Level, start: State? = nil) -> (result: GeodeLocksmithSolverResult?,
                                                                 witness: Witness?, certificate: ProductRefutation?) {
        let result: GeodeLocksmithSolverResult
        do {
            result = try Solver.solve(level, start: start)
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
    static func witness(_ level: Level) -> Witness? {
        outcome(level).witness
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

    /// `witness` with its target and edits replaced, every other field kept (memberwise init).
    static func rebuilt(_ witness: Witness, target: State, moves: [Edit]) -> Witness {
        Witness(target: target, moves: moves, changedEntries: witness.changedEntries,
                solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// The state of the model line `line` (`GeodeLocksmithFixtures.state`).
    static func state(_ line: String) -> State {
        GeodeLocksmithFixtures.state(line)
    }

    /// The model's texts of `moves` ("cut+", "shift-", "g<k>+" …), in order.
    static func texts(_ moves: [Edit]) -> [String] {
        var result: [String] = []
        for move in moves { result.append(Fixtures.editText(move)) }
        return result
    }

    /// The number of dead ends of `certificate` under constraints 0 and 1 (others not counted).
    static func deadEndSplit(_ certificate: ProductRefutation) -> [Int] {
        var result: [Int] = [0, 0]
        for entry in certificate.entries {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 2 { result[constraint] += 1 }
        }
        return result
    }

    /// The indices at which `left` and `right` differ (a shorter list's missing tail counts once per index).
    static func differingEntries(_ left: [RefutationEntry], _ right: [RefutationEntry]) -> [Int] {
        var result: [Int] = []
        for index in 0..<max(left.count, right.count) {
            if index >= left.count || index >= right.count || left[index] != right[index] { result.append(index) }
        }
        return result
    }

    /// Whether `text` is a digest: exactly 64 characters, each a lowercase hexadecimal digit.
    static func holdsDigest(_ text: String) -> Bool {
        guard text.count == 64 else { return false }
        for scalar in text.unicodeScalars where !"0123456789abcdef".unicodeScalars.contains(scalar) { return false }
        return true
    }

    /// Whether `text` is a placeholder word: not empty, capital letters A … Z only (never a partial digest).
    static func isPlaceholderWord(_ text: String) -> Bool {
        guard !text.isEmpty else { return false }
        for scalar in text.unicodeScalars where !"ABCDEFGHIJKLMNOPQRSTUVWXYZ".unicodeScalars.contains(scalar) {
            return false
        }
        return true
    }

    /// The kind of one `apply` result: the refusal reason's raw value, else `ok`.
    static func kind(_ result: Result<Play.Outcome, ActionRejected>) -> String {
        switch result {
        case .success: "ok"
        case .failure(let rejection): rejection.reason.rawValue
        }
    }

    /// `actions` played on a fresh play of `level`: the play and the kind of every result, in order.
    static func played(_ level: Level, _ actions: [Action]) -> (play: Play, kinds: [String]) {
        var play: Play = Play(level: level)
        var kinds: [String] = []
        for action in actions { kinds.append(kind(play.apply(action))) }
        return (play: play, kinds: kinds)
    }

    /// The witness actions without their commit, then `extra` as one edit on tick n + 1 and a commit on n + 2,
    /// played on a fresh play of `level`; returns the play, the kinds in order and whether `extra` had an id.
    static func playWithContrast(_ level: Level, _ found: Witness,
                                 _ extra: Edit) -> (play: Play, kinds: [String], named: Bool) {
        var actions: [Action] = Replay.actions(for: found, in: level)
        if !actions.isEmpty { actions.removeLast() }
        let n: Int = found.moves.count
        var named: Bool = false
        if let contrast = Replay.action(extra, in: level, tick: n + 1) {
            actions.append(contrast)
            named = true
        }
        actions.append(.commit(tick: n + 2))
        let run: (play: Play, kinds: [String]) = played(level, actions)
        return (play: run.play, kinds: run.kinds, named: named)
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

    /// The model rows by level id.
    static func rows() -> [String: GeodeLocksmithModelRow] {
        var result: [String: GeodeLocksmithModelRow] = [:]
        for row in Fixtures.rows() { result[row.id] = row }
        return result
    }

    // MARK: - Certificates (replay tests 1 and 2)

    /// Every certificate of the 26 model levels is accepted and proves the model's and the plain count (SC-004;
    /// User Story 3 scenario 1).
    @Test func certificatesProveTheModelAndPlainCounts() {
        let rows: [String: GeodeLocksmithModelRow] = Self.rows()
        let levels: [Level] = ReplayLevels.modelLevels()
        #expect(levels.count == 26)
        var checked: Int = 0
        var provingZero: Int = 0
        for level in levels {
            guard let row = rows[level.id] else {
                Issue.record("\(level.id): no model row")
                continue
            }
            guard let certificate = Self.outcome(level).certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            #expect(certificate.domainSizes == Geode.domainSizes(level), "\(level.id): domain sizes")
            #expect(certificate.entries.count == row.entries, "\(level.id): entries")
            #expect(Self.deadEndSplit(certificate) == row.deadEnds, "\(level.id): dead ends per constraint")
            guard let count = Self.proven(level, certificate) else { continue }
            #expect(count == row.solutions, "\(level.id): the model's count")
            #expect(count == Fixtures.plainCount(level), "\(level.id): the plain count")
            #expect(count == certificate.solutions.count, "\(level.id): the solution entries")
            if count == 0 { provingZero += 1 }
            if level.id == "r03-g25-sd-05" {
                #expect(count == 12, "sd-05 proves 12")
                #expect(certificate.entries.count == 150, "sd-05: 150 entries")
            }
            if level.id == "r03-g25-cx-cleave" {
                #expect(count == 0, "cx-cleave proves 0")
                #expect(certificate.entries.count == 80, "cx-cleave: 80 entries")
            }
            checked += 1
        }
        #expect(checked == 26)
        #expect(provingZero == 8)
    }

    /// Eight tampered copies of fx-small's certificate, each refused with its named error (User Story 3 scenario 3).
    @Test func tamperedFxSmallCertificatesAreRefused() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let certificate = Self.outcome(small).certificate else {
            Issue.record("fx-small: no certificate")
            return
        }
        let sizes: [Int] = [6, 5, 6, 6]
        #expect(certificate.domainSizes == sizes)
        #expect(certificate.entries.count == 120)
        let split: [Int] = [111, 8]
        #expect(Self.deadEndSplit(certificate) == split, "fx-small: dead ends by constraint")
        #expect(Self.proven(small, certificate) == 1)
        guard certificate.entries.count == 120 else { return }
        let original: [RefutationEntry] = certificate.entries
        // Entry 0: the dead end `0,0` of constraint 0; entry 5: the dead end `0,4,1`.
        let zero: [Int] = [0, 0]
        #expect(original[0] == RefutationEntry.deadEnd(prefix: zero, constraint: 0), "entry 0")
        let five: [Int] = [0, 4, 1]
        if case .deadEnd(let prefix, _) = original[5] {
            #expect(prefix == five, "entry 5's prefix")
        } else {
            Issue.record("entry 5 is not a dead end: \(original[5])")
        }
        // Entry 8: the full-vector dead end `0,4,4,0` of constraint 0; entry 50: the solution `2,3,4,3` (`43/2/1`).
        let full8: [Int] = [0, 4, 4, 0]
        let solution50: [Int] = [2, 3, 4, 3]
        #expect(original[8] == RefutationEntry.deadEnd(prefix: full8, constraint: 0), "entry 8")
        #expect(original[50] == RefutationEntry.solution(solution50), "entry 50")
        #expect(Geode.state(small, values: solution50)?.line == "43/2/1", "the one solution")
        // Entry 5 removed.
        var dropped: [RefutationEntry] = original
        dropped.remove(at: 5)
        #expect(dropped.count == original.count - 1)
        let gap: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: dropped))
        #expect(gap == RefutationError.gap(entry: 5), "entry 5 removed")
        #expect(gap?.reasonCode == "vc.refutation.gap")
        // Solution 50 relabelled a dead end of constraint 0 (no target cell is missing there).
        var asDeadEnd: [RefutationEntry] = original
        asDeadEnd[50] = .deadEnd(prefix: solution50, constraint: 0)
        #expect(Self.differingEntries(original, asDeadEnd) == [50])
        let notViolated50: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                    entries: asDeadEnd))
        #expect(notViolated50 == RefutationError.notViolated(entry: 50), "solution 50 as a dead end")
        // Entry 0 relabelled a solution: a two-value setting has the wrong size.
        var zeroAsSolution: [RefutationEntry] = original
        zeroAsSolution[0] = .solution(zero)
        #expect(Self.differingEntries(original, zeroAsSolution) == [0])
        let setting: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                              entries: zeroAsSolution))
        #expect(setting == RefutationError.size("setting"), "entry 0 as a solution")
        // Entry 0 relabelled constraint 1 (no excess is sure at that prefix).
        var zeroAsOne: [RefutationEntry] = original
        zeroAsOne[0] = .deadEnd(prefix: zero, constraint: 1)
        #expect(Self.differingEntries(original, zeroAsOne) == [0])
        let notViolated0: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                   entries: zeroAsOne))
        #expect(notViolated0 == RefutationError.notViolated(entry: 0), "entry 0 as constraint 1")
        // The last entry dropped.
        var shortened: [RefutationEntry] = original
        shortened.removeLast()
        #expect(Self.differingEntries(original, shortened) == [119])
        let incomplete: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                 entries: shortened))
        #expect(incomplete == RefutationError.incomplete, "the last entry dropped")
        // No entry.
        let none: [RefutationEntry] = []
        let empty: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: none))
        #expect(empty == RefutationError.incomplete, "no entry")
        // Entry 8 (the full-vector dead end `0,4,4,0`) relabelled a solution: its key is not the target.
        var eightAsSolution: [RefutationEntry] = original
        eightAsSolution[8] = .solution(full8)
        #expect(Self.differingEntries(original, eightAsSolution) == [8])
        let notSolved: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                entries: eightAsSolution))
        #expect(notSolved == RefutationError.notSolved(entry: 8), "entry 8 as a solution")
        #expect(notSolved?.reasonCode == "vc.refutation.notSolved")
        // Domain sizes of three variables: refused before any entry is read, the message naming both lists.
        let three: [Int] = [6, 5, 6]
        let wrongSizes: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: three,
                                                                                 entries: original))
        guard case .size(let detail)? = wrongSizes else {
            Issue.record("three domain sizes: \(String(describing: wrongSizes))")
            return
        }
        #expect(detail.contains("[6, 5, 6]"), "names the certificate's sizes")
        #expect(detail.contains("[6, 5, 6, 6]"), "names the level's sizes")
        #expect(wrongSizes?.reasonCode == "vc.refutation.size")
    }

    // MARK: - Contrast commit (replay tests 3 and 4)

    /// Every contrast reason is the physical judgement of the contrast state; on the 11 eligible levels the commit
    /// after the witness and the contrast reports it (cannot-fire row 7; SC-005; User Story 4 scenario 1).
    @Test func contrastCommitGivesTheContrastReason() {
        let expectedEligible: [String] = [
            "r03-g25-fx-small", "r03-g25-solo", "r03-g25-locked", "r03-g25-plain", "r03-g25-deep", "r03-g25-wide",
            "r03-g25-sd-04", "r03-g25-sd-05", "r03-g25-sd-06", "r03-g25-sd-07", "r03-g25-sd-12",
        ]
        let rows: [String: GeodeLocksmithModelRow] = Self.rows()
        var contrasts: Int = 0
        var eligible: [String] = []
        for level in ReplayLevels.modelLevels() {
            guard let found = Self.witness(level) else { continue }
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): no contrast")
                continue
            }
            contrasts += 1
            guard let edited = Geode.applied(level, found.target, contrast.move) else {
                Issue.record("\(level.id): the contrast edit is not a move at the target")
                continue
            }
            #expect(contrast.reason == Geode.physicalJudge(level, edited), "\(level.id): physical judgement")
            #expect(contrast.reason != .solved, "\(level.id): never solved")
            #expect(contrast.reason != .impossible, "\(level.id): never impossible")
            let text: String = Fixtures.editText(contrast.move) + " " + contrast.reason.canonicalText
            #expect(text == rows[level.id]?.contrast, "\(level.id): the row's contrast")
            guard found.moves.count + 1 <= level.budget, !level.certifiedImpossible else { continue }
            eligible.append(level.id)
            let run: (play: Play, kinds: [String], named: Bool) = Self.playWithContrast(level, found, contrast.move)
            #expect(run.named, "\(level.id): the contrast has an id")
            var accepted: Int = 0
            for kind in run.kinds where kind == "ok" { accepted += 1 }
            #expect(accepted == run.kinds.count, "\(level.id): every action accepted")
            #expect(run.play.state == edited, "\(level.id): the contrast state")
            #expect(run.play.outcome == .failedCommit(contrast.reason), "\(level.id): the contrast's reason")
            #expect(run.play.outcome.canonicalText == "failedCommit:" + contrast.reason.canonicalText,
                    "\(level.id): the commit text")
        }
        #expect(contrasts == 18)
        #expect(eligible == expectedEligible)
        #expect(eligible.count == 11)
    }

    /// locked: witness cut+ cut+ g1+, contrast g1+, commit `failedCommit:excess:1.0` (User Story 4 scenario 2).
    @Test func lockedContrastCommit() {
        guard let locked = ReplayLevels.locked() else { return }
        guard let found = Self.witness(locked), let contrast = found.contrast else {
            Issue.record("locked: no witness or contrast")
            return
        }
        #expect(Self.texts(found.moves) == ["cut+", "cut+", "g1+"])
        #expect(Fixtures.editText(contrast.move) == "g1+")
        #expect(contrast.reason.canonicalText == "excess:1.0")
        let run: (play: Play, kinds: [String], named: Bool) = Self.playWithContrast(locked, found, contrast.move)
        #expect(run.named)
        #expect(run.kinds == ["ok", "ok", "ok", "ok", "ok"])
        #expect(run.play.state.line == "20/4/0", "the contrast state")
        #expect(run.play.edits == 4)
        #expect(run.play.outcome.canonicalText == "failedCommit:excess:1.0")
        #expect(!run.play.outcome.hasEnded, "play stays open")
    }

    // MARK: - Witness actions and verify (replay tests 5 … 10)

    /// locked's witness: four actions, all accepted, solved; its digest is the chain of 5 collected fingerprints.
    /// fx-small's witness gives its 5 actions as contracts/solver.md §Behaviour.
    @Test func witnessActionsAreEditsThenCommit() {
        guard let locked = ReplayLevels.locked() else { return }
        guard let found = Self.witness(locked) else {
            Issue.record("locked: no witness")
            return
        }
        let actions: [Action] = Replay.actions(for: found, in: locked)
        var expected: [Action] = [.turnCut(step: 1, tick: 1), .turnCut(step: 1, tick: 2)]
        expected.append(.turnRing(ring: "g1", step: 1, tick: 3))
        expected.append(.commit(tick: 4))
        #expect(actions == expected)
        let run: (play: Play, kinds: [String]) = Self.played(locked, actions)
        #expect(run.kinds == ["ok", "ok", "ok", "ok"])
        #expect(run.play.outcome == .solved)
        #expect(run.play.state == found.target)
        #expect(run.play.state.line == "10/4/0")
        let lines: [String] = Self.fingerprints(locked, actions: actions)
        #expect(lines.count == 5)
        let digest: String = Replay.digest(locked, actions: actions)
        #expect(digest == FingerprintChain.digest(lines), "the chain of the 5 collected fingerprints")
        print("replay witness-digest \(digest) model \(Self.modelWitnessDigest)")
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let smallWitness = Self.witness(small) else {
            Issue.record("fx-small: no witness")
            return
        }
        var smallExpected: [Action] = [.turnCut(step: 1, tick: 1), .turnRing(ring: "g1", step: -1, tick: 2)]
        smallExpected.append(.turnRing(ring: "g2", step: 1, tick: 3))
        smallExpected.append(.turnRing(ring: "g2", step: 1, tick: 4))
        smallExpected.append(.commit(tick: 5))
        let smallActions: [Action] = Replay.actions(for: smallWitness, in: small)
        #expect(smallActions == smallExpected)
        let smallRun: (play: Play, kinds: [String]) = Self.played(small, smallActions)
        #expect(smallRun.kinds == ["ok", "ok", "ok", "ok", "ok"])
        #expect(smallRun.play.outcome == .solved)
        #expect(smallRun.play.state.line == "43/2/1")
    }

    /// Every witness lists n + 1 actions (edit i at tick i + 1, ring ids from `ringID`, then the commit) and
    /// verifies as its row says; 18 witnesses, 16 verify (cannot-fire row 9).
    @Test func everyWitnessListsItsActionsAndVerifies() {
        let rows: [String: GeodeLocksmithModelRow] = Self.rows()
        var witnesses: Int = 0
        var verified: Int = 0
        var refused: [String] = []
        for level in ReplayLevels.modelLevels() {
            guard let found = Self.witness(level) else { continue }
            witnesses += 1
            let actions: [Action] = Replay.actions(for: found, in: level)
            let n: Int = found.moves.count
            #expect(actions.count == n + 1, "\(level.id): n + 1 actions")
            guard actions.count == n + 1 else { continue }
            for index in 0..<n {
                let expected: Action
                switch found.moves[index] {
                case .turnCut(let step):
                    expected = .turnCut(step: step, tick: index + 1)
                case .shiftCut(let step):
                    expected = .shiftCut(step: step, tick: index + 1)
                case .turnRing(let ring, let step):
                    guard let id = Geode.ringID(ring, rings: level.rings) else {
                        Issue.record("\(level.id): edit \(index) names no ring")
                        continue
                    }
                    expected = .turnRing(ring: id, step: step, tick: index + 1)
                }
                #expect(actions[index] == expected, "\(level.id): action \(index + 1)")
                #expect(Replay.action(found.moves[index], in: level, tick: index + 1) == actions[index],
                        "\(level.id): action(_:in:tick:)")
            }
            #expect(actions[n] == Action.commit(tick: n + 1), "\(level.id): the commit")
            let verifies: Bool = Replay.verify(level, witness: found)
            #expect(verifies == rows[level.id]?.verifies, "\(level.id): the row's verifies")
            if verifies {
                verified += 1
            } else {
                refused.append(level.id)
            }
        }
        #expect(witnesses == 18)
        #expect(verified == 16)
        #expect(refused == ["r03-g25-cx-short", "r03-g25-cx-flag"])
    }

    /// Three copies of fx-small's witness, each with one field changed, are false at their named steps; each
    /// precondition is asserted so the case fails where intended.
    @Test func tamperedWitnessesDoNotVerify() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let found = Self.witness(small) else {
            Issue.record("fx-small: no witness")
            return
        }
        let puzzle: Puzzle = Puzzle(level: small)
        #expect(Self.texts(found.moves) == ["cut+", "g1-", "g2+", "g2+"])
        #expect(found.target.line == "43/2/1")
        #expect(Replay.verify(small, witness: found), "the untampered witness verifies")
        // The last edit (g2+) dropped: false at the count step (3 edits against distance 4).
        let dropped: Witness = Self.rebuilt(found, target: found.target, moves: Array(found.moves.dropLast()))
        #expect(puzzle.isBoard(dropped.target))
        #expect(Geode.physicalJudge(small, dropped.target) == .solved)
        #expect(dropped.moveCount == 3)
        #expect(Solver.editDistance(small, from: small.startState, to: dropped.target) == 4, "distance 4")
        let reached: State? = PuzzleReplay.replayed(puzzle, moves: dropped.moves, from: small.startState)
        #expect(reached?.line == "42/2/1", "the replay stops one edit short")
        #expect(!Replay.verify(small, witness: dropped), "a dropped edit")
        // The target one edit off (`53/2/1`, the contrast state): false at the physical judgement.
        let offTarget: Witness = Self.rebuilt(found, target: Self.state("53/2/1"), moves: found.moves)
        #expect(puzzle.isBoard(offTarget.target))
        #expect(Geode.physicalJudge(small, offTarget.target).canonicalText == "missing:-1.1")
        #expect(!Replay.verify(small, witness: offTarget), "a target one edit off")
        // The first edit swapped to cut−: 4 edits, distance 4 kept; false at the replay comparison.
        var swappedMoves: [Edit] = found.moves
        swappedMoves[0] = .turnCut(step: -1)
        let swapped: Witness = Self.rebuilt(found, target: found.target, moves: swappedMoves)
        #expect(puzzle.isBoard(swapped.target))
        #expect(Geode.physicalJudge(small, swapped.target) == .solved)
        #expect(swapped.moveCount == 4)
        #expect(Solver.editDistance(small, from: small.startState, to: swapped.target) == 4, "distance 4 kept")
        let swappedReach: State? = PuzzleReplay.replayed(puzzle, moves: swapped.moves, from: small.startState)
        #expect(swappedReach?.line == "43/0/1", "the replay ends elsewhere")
        #expect(!Replay.verify(small, witness: swapped), "a swapped first edit")
    }

    /// cx-short (fx-small with budget 3) plays ok, ok, ok, budgetExhausted, ok and ends `failedCommit:missing:2.-1`
    /// at `42/2/1`; `verify` false. fx-small's data with budget 4 verifies (counterexample 2; analyze A4).
    @Test func witnessBeyondTheBudgetDoesNotVerify() {
        guard let short = ReplayLevels.cxShort() else { return }
        guard let found = Self.witness(short) else {
            Issue.record("cx-short: no witness")
            return
        }
        #expect(Self.texts(found.moves) == ["cut+", "g1-", "g2+", "g2+"])
        #expect(found.work == 145)
        #expect(PuzzleReplay.replayed(Puzzle(level: short), moves: found.moves, from: short.startState)
                == found.target, "the replay reaches the target")
        let actions: [Action] = Replay.actions(for: found, in: short)
        let run: (play: Play, kinds: [String]) = Self.played(short, actions)
        #expect(run.kinds == ["ok", "ok", "ok", "budgetExhausted", "ok"])
        #expect(run.play.edits == 3)
        #expect(run.play.state.line == "42/2/1")
        #expect(run.play.outcome.canonicalText == "failedCommit:missing:2.-1")
        #expect(!Replay.verify(short, witness: found), "past the level budget")
        guard let four = ReplayLevels.fxSmallBudgetFour() else { return }
        #expect(four.id == "r03-g25-fx-small-b4")
        #expect(four.budget == 4)
        guard let fourWitness = Self.witness(four) else {
            Issue.record("fx-small-b4: no witness")
            return
        }
        #expect(fourWitness.moves == found.moves, "the same 4 edits")
        let fourRun: (play: Play, kinds: [String]) = Self.played(four, Replay.actions(for: fourWitness, in: four))
        #expect(fourRun.kinds == ["ok", "ok", "ok", "ok", "ok"])
        #expect(fourRun.play.outcome == .solved)
        #expect(Replay.verify(four, witness: fourWitness), "budget 4 verifies")
    }

    /// cx-flag (locked flagged): the play ends `impossible` while the replay reaches the solving target; `verify`
    /// false (User Story 3 scenario 2).
    @Test func flaggedLevelDoesNotVerify() {
        guard let flag = ReplayLevels.cxFlag() else { return }
        guard let found = Self.witness(flag) else {
            Issue.record("cx-flag: no witness")
            return
        }
        #expect(found.contradictsFlag)
        #expect(Self.texts(found.moves) == ["cut+", "cut+", "g1+"])
        let reached: State? = PuzzleReplay.replayed(Puzzle(level: flag), moves: found.moves, from: flag.startState)
        #expect(reached == found.target, "the replay reaches the target")
        #expect(Geode.physicalJudge(flag, found.target) == .solved)
        let run: (play: Play, kinds: [String]) = Self.played(flag, Replay.actions(for: found, in: flag))
        #expect(run.kinds == ["ok", "ok", "ok", "ok"])
        #expect(run.play.outcome == .impossible)
        #expect(!Replay.verify(flag, witness: found), "a flagged level")
    }

    /// locked's trivial witness from `10/4/0` (0 edits) is false at the edit-count step: the level's start `00/2/0`
    /// lies at distance 3.
    @Test func trivialWitnessDoesNotVerify() {
        guard let locked = ReplayLevels.locked() else { return }
        guard let result = Self.outcome(locked, start: Self.state("10/4/0")).result else { return }
        guard case .trivial(let found) = result else {
            Issue.record("locked from 10/4/0: \(result)")
            return
        }
        #expect(found.moves.isEmpty)
        #expect(found.changedEntries == 0)
        #expect(found.target.line == "10/4/0")
        #expect(Puzzle(level: locked).isBoard(found.target))
        #expect(Geode.physicalJudge(locked, found.target) == .solved)
        #expect(locked.startState.line == "00/2/0")
        #expect(Solver.editDistance(locked, from: locked.startState, to: found.target) == 3, "distance 3")
        #expect(Replay.actions(for: found, in: locked) == [Action.commit(tick: 1)])
        #expect(!Replay.verify(locked, witness: found), "a trivial witness")
    }

    // MARK: - Replay digest (replay tests 11 … 14)

    /// The 27 rows on r03-g25-locked, action by action; all 9 refusal reasons once each, with their cues.
    @Test func actionListIsAsStated() {
        guard let locked = ReplayLevels.locked() else { return }
        let actions: [Action] = GeodeLocksmithReplayScript.actions
        let table: [String] = GeodeLocksmithReplayScript.table
        #expect(actions.count == 27)
        #expect(table.count == 27)
        guard actions.count == 27, table.count == 27 else { return }
        #expect(locked.startState.line == "00/2/0")
        #expect(Geode.physicalJudge(locked, locked.startState).canonicalText == "missing:1.-1")
        #expect(locked.locked == [1])
        #expect(locked.budget == 5)
        var play: Play = Play(level: locked)
        var kinds: [String] = []
        var cues: [ActionRejected.Cue] = []
        for index in 0..<27 {
            let parts: [String] = GeodeLocksmithReplayScript.fields(table[index])
            #expect(parts.count == 9, "row \(index + 1): 9 fields")
            guard parts.count == 9 else { continue }
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            let found: String = Self.kind(result)
            kinds.append(found)
            #expect(found == parts[4], "row \(index + 1): result")
            if case .failure(let rejection) = result {
                cues.append(rejection.cue)
                #expect(rejection.cue.rawValue == parts[5], "row \(index + 1): cue")
                #expect(Self.refusedActions.contains(index + 1), "row \(index + 1) refused")
            } else {
                #expect(parts[5].isEmpty, "row \(index + 1): no cue when accepted")
                #expect(!Self.refusedActions.contains(index + 1), "row \(index + 1) accepted")
            }
            #expect(play.state.line == parts[6], "row \(index + 1): state")
            #expect(String(play.edits) == parts[7], "row \(index + 1): edits")
            #expect(play.outcome.canonicalText == parts[8], "row \(index + 1): outcome")
            if index == 5 {
                #expect(Geode.physicalJudge(locked, play.state).canonicalText == "missing:1.-1", "row 6 judged")
            }
            if index == 14 {
                #expect(Geode.physicalJudge(locked, play.state) == .solved, "row 15: the witness target")
            }
            if index == 15 {
                #expect(Geode.physicalJudge(locked, play.state).canonicalText == "excess:1.0", "row 16: the contrast")
            }
            if index == 17 {
                #expect(Geode.physicalJudge(locked, play.state).canonicalText == "missing:-2.2", "row 18 judged")
            }
        }
        var expectedCues: [ActionRejected.Cue] = [.none, .none, .shakeRing, .shakeRing, .lockRing]
        expectedCues.append(.bumpCut)
        expectedCues.append(.none)
        expectedCues.append(.flashBudget)
        expectedCues.append(.none)
        #expect(cues == expectedCues)
        var seenReasons: Int = 0
        for reason in Reason.allCases {
            var seen: Int = 0
            for found in kinds where found == reason.rawValue { seen += 1 }
            #expect(seen == 1, "\(reason) once")
            if seen == 1 { seenReasons += 1 }
        }
        #expect(seenReasons == 9)
        #expect(Reason.allCases.count == 9)
        #expect(actions[4] == Action.turnRing(ring: "g2", step: 1, tick: 1), "lockedRing names g2")
        #expect(play.outcome == .solved)
        #expect(play.state.line == "10/4/0")
    }

    /// The replay digest through the non-failing pin helper (the placeholder pin rule; contract replay test 12):
    /// prints the labelled lines `replay-digest <hex>` and `replay-digest-model <hex>` on every run, before and after
    /// the pin, asserts 64 lowercase hex characters, and compares with ``pinnedReplayDigest`` whenever it holds a
    /// digest; a pin that holds no digest must be the placeholder word (capital letters only), so a partial digest
    /// fails. Never `checkPin`, never a line starting `PROBE `.
    @Test func replayDigestIsPinned() {
        guard let locked = ReplayLevels.locked() else { return }
        let digest: String = Replay.digest(locked, actions: GeodeLocksmithReplayScript.actions)
        print("RECORD replay-digest \(digest)")
        print("RECORD replay-digest-model \(Self.modelReplayDigest)")
        #expect(digest.count == 64)
        #expect(Self.holdsDigest(digest), "64 lowercase hex characters")
        #expect(digest == Replay.digest(locked, actions: GeodeLocksmithReplayScript.actions),
                "the same list, same digest")
        let pinned: String = Self.pinnedReplayDigest
        if Self.holdsDigest(pinned) {
            #expect(digest == pinned, "pinned replay digest")
        } else {
            #expect(Self.isPlaceholderWord(pinned), "the pin is a digest or the placeholder word")
        }
    }

    /// The digest is the chain of the 28 fingerprints collected by hand; refusals repeat the previous one; the empty
    /// list hashes the start fingerprint alone (User Story 5 scenarios 1 and 3).
    @Test func digestEqualsTheChainOfCollectedFingerprints() {
        guard let locked = ReplayLevels.locked() else { return }
        let actions: [Action] = GeodeLocksmithReplayScript.actions
        let value: String = Replay.digest(locked, actions: actions)
        let lines: [String] = Self.fingerprints(locked, actions: actions)
        #expect(lines.count == 28)
        guard lines.count == 28 else { return }
        #expect(value == FingerprintChain.digest(lines))
        var chain: FingerprintChain = FingerprintChain()
        for line in lines {
            #expect(line.count == 64)
            chain.append(line)
        }
        #expect(chain.count == 28)
        #expect(value == chain.digest)
        // lines[k] follows action k (1-based). A refused action repeats the line before it (the fingerprint excludes
        // the last tick); every accepted action here changes the state, the edits or the outcome.
        for k in 1...27 {
            if Self.refusedActions.contains(k) {
                #expect(lines[k] == lines[k - 1], "action \(k) refused")
            } else {
                #expect(lines[k] != lines[k - 1], "action \(k) accepted")
            }
        }
        #expect(lines[11] == lines[6], "undo after the failed commit restores the snapshot after action 6")
        #expect(lines[12] == lines[0], "the second undo returns to the start fingerprint")
        #expect(lines[20] == lines[16], "undo past the budget refusal restores the contrast state")
        #expect(lines[21] == lines[15], "undo back to the target")
        #expect(lines[22] == lines[16], "redo restores the contrast state")
        #expect(lines[23] == lines[0], "restart returns to the start fingerprint")
        #expect(lines[24] == lines[16], "undo of the restart")
        #expect(lines[25] == lines[15], "undo back to the target")
        #expect(Replay.digest(locked, actions: actions) == value, "two fresh digests agree")
        // The empty list hashes the start fingerprint alone (model printed, not asserted).
        let empty: String = Replay.digest(locked, actions: [])
        var start: FingerprintChain = FingerprintChain()
        start.append(Play(level: locked).fingerprint)
        #expect(empty == start.digest, "the empty list")
        print("replay empty-digest \(empty) model \(Self.modelEmptyDigest)")
    }

    /// Action 15 turned g1 −1 changes the digest; its play ends at `40/4/0`, open (User Story 5 scenario 2; printed,
    /// never pinned).
    @Test func digestChangesWithActionFifteen() {
        guard let locked = ReplayLevels.locked() else { return }
        let actions: [Action] = GeodeLocksmithReplayScript.actions
        let changedActions: [Action] = GeodeLocksmithReplayScript.actionFifteenV2()
        #expect(changedActions.count == actions.count)
        guard changedActions.count == 27, actions.count == 27 else { return }
        #expect(changedActions[14] == Action.turnRing(ring: "g1", step: -1, tick: 9))
        var differing: [Int] = []
        for index in 0..<27 where changedActions[index] != actions[index] { differing.append(index) }
        #expect(differing == [14], "only action 15 differs")
        let digest: String = Replay.digest(locked, actions: actions)
        let changed: String = Replay.digest(locked, actions: changedActions)
        #expect(changed != digest)
        let run: (play: Play, kinds: [String]) = Self.played(locked, changedActions)
        #expect(run.play.state.line == "40/4/0", "the changed play's end state")
        #expect(run.play.outcome == .open, "the changed play stays open")
        print("replay action15-v2-digest \(changed) model \(Self.modelActionFifteenDigest)")
    }

    // MARK: - Shared pipeline (replay tests 15 and 16)

    /// `PuzzleValidator.certify` agrees with the witnesses on nine unique levels (SC-007, FR-012; amendment A2).
    @Test func certifyAgreesWithWitnesses() {
        let fixed: [String] = ["r03-g25-fx-small", "r03-g25-solo", "r03-g25-locked", "r03-g25-plain", "r03-g25-deep",
                               "r03-g25-wide"]
        let seeded: [Int] = [1, 3, 12]
        var levels: [Level?] = []
        for id in fixed { levels.append(ReplayLevels.model(id)) }
        for number in seeded { levels.append(ReplayLevels.sd(number)) }
        let ids: [String] = fixed + ["r03-g25-sd-01", "r03-g25-sd-03", "r03-g25-sd-12"]
        let shortest: [Int] = [4, 3, 3, 5, 5, 6, 4, 10, 9]
        let explored: [Int] = [671, 133, 143, 980, 5_785, 8_094, 201, 8_161, 7_315]
        #expect(levels.count == 9)
        var certified: Int = 0
        for index in 0..<min(levels.count, ids.count) {
            guard let level = levels[index] else { continue }
            #expect(level.id == ids[index], "level \(index + 1): id")
            guard let found = Self.witness(level) else {
                Issue.record("\(level.id) is solvable")
                continue
            }
            #expect(found.isUnique, "\(level.id): unique")
            #expect(found.moveCount == shortest[index], "\(level.id): edit count")
            let rules: Puzzle = Puzzle(level: level)
            let certificate: PuzzleCertificate
            do {
                let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: level.budget)
                let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                    rulesID: rules.rulesID, start: level.startState, solution: found.moves, uniqueness: .goal,
                    budget: budget)
                certificate = PuzzleValidator.certify(stored, rules: rules)
            } catch {
                Issue.record("\(level.id): the stored level does not build: \(error)")
                continue
            }
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == shortest[index], "\(level.id): shortest")
            #expect(certificate.solvedStates == 1, "\(level.id): one solved state")
            #expect(certificate.shortestPaths == 2, "\(level.id): two (saturated) shortest paths")
            #expect(certificate.explored == explored[index], "\(level.id): explored")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        #expect(certified == 9)
    }

    /// Every witness gives (moves, move count, work); fx-small (its 4 edits, 4, 145) (FR-012).
    @Test func pipelinePartsCarryMovesCountAndWork() {
        let rows: [String: GeodeLocksmithModelRow] = Self.rows()
        var checked: Int = 0
        for level in ReplayLevels.modelLevels() {
            guard let found = Self.witness(level) else { continue }
            let parts: (solution: [Edit], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.explored == found.work, "\(level.id): explored is the work")
            #expect(parts.explored == rows[level.id]?.work, "\(level.id): the row's work")
            #expect(Self.texts(parts.solution) == rows[level.id]?.edits, "\(level.id): the row's edits")
            if level.id == "r03-g25-fx-small" {
                #expect(Self.texts(parts.solution) == ["cut+", "g1-", "g2+", "g2+"])
                #expect(parts.shortest == 4)
                #expect(parts.explored == 145)
            }
            checked += 1
        }
        #expect(checked == 18)
    }
}
