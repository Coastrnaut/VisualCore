// SnowflakeFoundryReplayTests — feature R03-G24-02 T-R03G2402-005, 007, 012, 015 and 016 (agent D) (User Stories 1,
// 3, 4 and 5; FR-R03G2402-004, 008, 009, 010, 012; SC-R03G2402-004 … 008; spec §Model predictions, §Replay, invalid
// actions, UI and limits and §Counterexamples; plan §Reasons that cannot fire rows 7 and 9; contracts/solver.md
// §Tests, replay tests 1 … 16). The public checks of Snowflake Foundry's solver output, the replay digest and the
// shared pipeline:
// - Certificates: every certificate of the 26 model levels is accepted by `verifyCertificate`, which returns the
//   model row's solution count and the plain count; 7 prove 0, worst proves 486 with 599 entries, cx-twins 0 with 17.
//   Eight tampered fx-small certificates are refused (entry 0 the dead end `0` of constraint 0, entry 8 the
//   full-vector dead end `112020` of constraint 0, entry 9 the solution `112021`): entry 5 removed → gap(entry: 5);
//   solution 9 as a dead end of constraint 0 → notViolated(entry: 9); entry 0 as a solution → size("setting");
//   entry 0 as constraint 1 → notViolated(entry: 0); the last entry dropped → incomplete; no entry → incomplete;
//   entry 8 as a solution → notSolved(entry: 8); domain sizes [3, 3, 3, 3, 3] → `.size` before any entry.
// - Contrast commit (cannot-fire row 7): every one of the 19 contrast reasons is `physicalJudge` of the contrast rule,
//   never `solved` or `impossible`; on the 12 eligible levels (witness edits + 1 ≤ budget, not flagged) the witness
//   actions without the commit, the contrast as one edit and a commit give exactly `failedCommit:` + the reason.
// - Witness checks (cannot-fire row 9): `actions(for:in:)` gives edit i at tick i + 1 with ids `k<n>`, then the
//   commit; 19 witnesses, 17 verify (all but cx-short and cx-flag). `verify` is false, each at its named step, for a
//   dropped edit (the replay comparison), a target one edit off (the physical judgement), a changed count (the count
//   step), a trivial witness (the replay comparison), cx-short (the play refuses the fourth edit `budgetExhausted`)
//   and cx-flag (the commit ends `impossible`, though `PuzzleReplay.replayed` reaches its target).
// - Replay digest: the spec's 22-action list on r03-g24-locked (`SnowflakeFoundryReplayScript`; all nine refusal
//   reasons, each once) equals the spec table action by action; the digest goes through the non-failing pin helper
//   `replayDigestIsPinned` and equals `FingerprintChain.digest` of the 23 fingerprints collected here; action 7 set to
//   k3→2 changes it (plain `!=`, printed, never pinned); the empty list hashes the start fingerprint alone.
// - Shared pipeline (FR-R03G2402-012, SC-R03G2402-007): `PuzzleValidator.certify` (uniqueness `.goal`, maxLength the
//   level budget) gives `valid`, shortest equal to the edit count and one solved state on fx-small, solo, locked,
//   thaw, wide, sf-10, sf-11 and sf-12; `pipelineParts` gives (edits, move count, work).
//
// Pinning (tasks.md §RECORD rule): the replay digest is read through the non-failing helper `replayDigestIsPinned`,
// which prints `RECORD replay-digest <hex>` and `RECORD replay-digest-model <hex>` on every run, asserts 64 lowercase
// hex characters and compares with the pin whenever the pin holds a digest; `checkPin` (which records an issue on a
// placeholder) is never used for it, and no line printed here starts with `PROBE ` (the probe suite owns those).
//
// No level and no plain enumeration is defined here but fx-small with budget 4 (analyze A5): the R03-G24-01 levels
// are `SnowflakeFoundryFixtures`', the data-only levels, the seeded levels, the model table and the plain count are
// the solver suite's (`SnowflakeFoundrySolverFixtures`). Every fixture call is wrapped in a do-catch that records an
// issue (`ReplayLevels`). Expected values are the g2402 model's (spec §Model predictions). Explicit types, plain
// loops, no nested closure or nested array literals, no random source, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

/// The 22-action replay list of spec §Model predictions on r03-g24-locked, shared by the replay digest tests and the
/// probe suite (`SnowflakeFoundrySolverProbeTests`). Deterministic literal data; cost O(22) to build.
enum SnowflakeFoundryReplayScript {
    /// The rows of the list, one ";"-separated line each (9 fields): kind (set, undo, redo, restart, commit), dial id
    /// ("" unless a set), value ("" unless a set), tick, the expected result ("ok" or the `ActionRejected.Reason` raw
    /// value), the cue's raw value ("" for an accepted action), and after the action the rule line, the edits spent
    /// and the outcome's canonical text.
    static let table: [String] = [
        "undo;;;0;nothingToUndo;none;101202;0;open",
        "redo;;;0;nothingToRedo;none;101202;0;open",
        "set;k7;0;1;unknownDial;shakeDial;101202;0;open",
        "set;k3;3;1;valueOutOfRange;shakeDial;101202;0;open",
        "set;k1;0;1;lockedDial;lockDial;101202;0;open",
        "set;k3;1;1;unchanged;none;101202;0;open",
        "set;k3;0;1;ok;;100202;1;open",
        "set;k4;1;1;staleTick;none;100202;1;open",
        "commit;;;2;ok;;100202;1;failedCommit:missing:2.-1",
        "set;k4;1;3;ok;;100102;2;open",
        "set;k3;1;4;ok;;101102;3;open",
        "commit;;;5;ok;;101102;3;failedCommit:excess:0.3",
        "set;k5;1;6;budgetExhausted;flashBudget;101102;3;failedCommit:excess:0.3",
        "undo;;;7;ok;;100102;2;open",
        "redo;;;8;ok;;101102;3;open",
        "restart;;;9;ok;;101202;0;open",
        "set;k6;0;10;ok;;101200;1;open",
        "undo;;;11;ok;;101202;0;open",
        "undo;;;12;ok;;101102;3;open",
        "undo;;;13;ok;;100102;2;open",
        "commit;;;14;ok;;100102;2;solved",
        "set;k3;1;15;levelEnded;none;100102;2;solved",
    ]

    /// The 22 actions of ``table``, built once in a loop, in list order (= ``build()``).
    static let actions: [SnowflakeFoundryAction] = build()

    /// The fields of row `row` of ``table`` (9 fields; empty fields kept). Deterministic; cost O(row length).
    static func fields(_ row: String) -> [String] {
        var result: [String] = []
        for part in row.split(separator: ";", omittingEmptySubsequences: false) { result.append(String(part)) }
        return result
    }

    /// The actions of ``table``, one per row of 9 fields (a row of another length is skipped, so the count test
    /// fails). A value or tick that does not parse becomes −1 (refused `valueOutOfRange` or `staleTick`), so a typo
    /// shows up in the table test. Deterministic; cost O(22).
    static func build() -> [SnowflakeFoundryAction] {
        var result: [SnowflakeFoundryAction] = []
        for row in table {
            let parts: [String] = fields(row)
            guard parts.count == 9 else { continue }
            let value: Int = Int(parts[2]) ?? -1
            let tick: Int = Int(parts[3]) ?? -1
            switch parts[0] {
            case "set": result.append(.set(dial: parts[1], value: value, tick: tick))
            case "undo": result.append(.undo(tick: tick))
            case "redo": result.append(.redo(tick: tick))
            case "restart": result.append(.restart(tick: tick))
            default: result.append(.commit(tick: tick))
            }
        }
        return result
    }

    /// ``actions`` with row 7's value 0 replaced by 2 (`set(dial: "k3", value: 2, tick: 1)`). Deterministic;
    /// cost O(22).
    static func actionSevenV2() -> [SnowflakeFoundryAction] {
        var changed: [SnowflakeFoundryAction] = actions
        if changed.count > 6, case .set(let dial, _, let tick) = changed[6] {
            changed[6] = .set(dial: dial, value: 2, tick: tick)
        }
        return changed
    }
}

/// The fixtures used here, each loaded inside `do { … } catch { Issue.record(…) }`; the only place in this file that
/// names `SnowflakeFoundrySolverFixtures` and `SnowflakeFoundryFixtures` levels. Deterministic; cost one level
/// initializer per level (the 26 model levels: 26).
private enum ReplayLevels {
    typealias Level = SnowflakeFoundryLevel

    /// The level `make` builds, or nil after recording an issue naming `label`.
    static func loaded(_ label: String, _ make: () throws -> Level) -> Level? {
        do {
            return try make()
        } catch {
            Issue.record("\(label): the level does not build: \(error)")
            return nil
        }
    }

    /// The 26 levels of the model table, in its order (empty after an issue).
    static func models() -> [Level] {
        do {
            return try SnowflakeFoundrySolverFixtures.modelLevels()
        } catch {
            Issue.record("modelLevels: \(error)")
            return []
        }
    }

    /// The model level with id `id`, or nil after recording an issue.
    static func model(_ id: String) -> Level? {
        for level in models() where level.id == id { return level }
        Issue.record("\(id): not among the model levels")
        return nil
    }

    static func fxSmall() -> Level? { loaded("fx-small") { try SnowflakeFoundryFixtures.fxSmall() } }
    static func locked() -> Level? { loaded("locked") { try SnowflakeFoundryFixtures.locked() } }
    static func cxShort() -> Level? { loaded("cx-short") { try SnowflakeFoundrySolverFixtures.cxShort() } }
    static func cxFlag() -> Level? { loaded("cx-flag") { try SnowflakeFoundrySolverFixtures.cxFlag() } }

    /// fx-small's fields with budget 4 and id `r03-g24-fx-small-b4`, through the level initializer (analyze A5):
    /// the level R03-G24-03 must ship instead of cx-short. Nil after recording an issue.
    static func fxSmallBudgetFour() -> Level? {
        guard let small = fxSmall() else { return nil }
        return loaded("fx-small-b4") {
            try Level(id: "r03-g24-fx-small-b4", mould: small.mould, seedQ: small.seedQ, seedR: small.seedR,
                      ticks: small.ticks, dials: small.dials, locked: small.locked, targetQ: small.targetQ,
                      targetR: small.targetR, budget: 4)
        }
    }
}

@Suite struct SnowflakeFoundryReplayTests {
    typealias Level = SnowflakeFoundryLevel
    typealias Mould = SnowflakeFoundryMould
    typealias Puzzle = SnowflakeFoundryPuzzle
    typealias Play = SnowflakeFoundryPlay
    typealias Action = SnowflakeFoundryAction
    typealias Edit = SnowflakeFoundryEdit
    typealias Rule = SnowflakeFoundryRule
    typealias Witness = SnowflakeFoundryWitness
    typealias Reason = ActionRejected.Reason
    typealias Replay = SnowflakeFoundryReplay
    typealias Solver = SnowflakeFoundrySolver
    typealias Fixtures = SnowflakeFoundrySolverFixtures

    /// The pinned digest of ``SnowflakeFoundryReplayScript/actions`` on r03-g24-locked (tasks.md §RECORD rule): the
    /// placeholder word until two agreeing exit-0 host runs print the same digest, which the lead then writes here;
    /// ``replayDigestIsPinned()`` compares it on every run once it holds a digest and only prints the computed value
    /// while it holds the placeholder word.
    static let pinnedReplayDigest: String = "b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106"

    /// The digest of the model (spec §Model predictions), printed beside the computed one, never asserted.
    static let modelReplayDigest: String = "b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106"

    /// The model's digest of locked's own 3 witness actions (spec §Model predictions), printed, never asserted.
    static let modelWitnessDigest: String = "425de14c24d861541505d4f0f1b7ebb4243f424dd53e6d92cd8177da76595807"

    /// The model's digest of the list with action 7 set to k3→2 (spec §Model predictions), printed, never asserted.
    static let modelActionSevenDigest: String = "00b2a043a038366c901896ef233e826253d1da989d4d222de112cee777ca130b"

    /// The model's digest of the empty list (spec §Model predictions), printed, never asserted.
    static let modelEmptyDigest: String = "3b2e75fd4bfa05cee21323ff0d9cba603c508606b83adfacee6f8fe3e436991c"

    /// The 1-based rows of the replay list that are refused (spec §Model predictions): nine, one per reason.
    static let refusedActions: Set<Int> = [1, 2, 3, 4, 5, 6, 8, 13, 22]

    // MARK: - Helpers

    /// The solver's result at the default budget from `start` (default the level's start), its witness (solved or
    /// trivial, else nil) and its certificate (of the witness or of an unsolvable result); all nil after an issue.
    static func outcome(_ level: Level, start: Rule? = nil) -> (result: SnowflakeFoundrySolverResult?,
                                                                witness: Witness?, certificate: ProductRefutation?) {
        let result: SnowflakeFoundrySolverResult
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

    /// `witness` with its target, edits and changed entries replaced, every other field kept (memberwise init).
    static func rebuilt(_ witness: Witness, target: Rule, moves: [Edit], changedEntries: Int) -> Witness {
        Witness(target: target, moves: moves, changedEntries: changedEntries, solutionCount: witness.solutionCount,
                work: witness.work, contrast: witness.contrast, certificate: witness.certificate,
                contradictsFlag: witness.contradictsFlag)
    }

    /// The rule of the six-digit line `line` (a non-digit reads −1).
    static func rule(_ line: String) -> Rule {
        var dials: [Int] = []
        for character in line { dials.append(Int(String(character)) ?? -1) }
        return Rule(dials: dials)
    }

    /// The model's texts of `moves` ("k<n>-><v>"), in order.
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
        if let contrast = Replay.action(extra, tick: n + 1) {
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
    static func rows() -> [String: SnowflakeFoundryModelRow] {
        var result: [String: SnowflakeFoundryModelRow] = [:]
        for row in Fixtures.rows() { result[row.id] = row }
        return result
    }

    // MARK: - Certificates (replay tests 1 and 2)

    /// Every certificate of the 26 model levels is accepted and proves the model's and the plain count (SC-004).
    @Test func certificatesProveTheModelAndPlainCounts() {
        let rows: [String: SnowflakeFoundryModelRow] = Self.rows()
        let levels: [Level] = ReplayLevels.models()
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
            #expect(certificate.domainSizes == Mould.domainSizes(level), "\(level.id): domain sizes")
            #expect(certificate.entries.count == row.entries, "\(level.id): entries")
            #expect(Self.deadEndSplit(certificate) == row.deadEnds, "\(level.id): dead ends per constraint")
            guard let count = Self.proven(level, certificate) else { continue }
            #expect(count == row.solutions, "\(level.id): the model's count")
            #expect(count == Fixtures.plainCount(level), "\(level.id): the plain count")
            #expect(count == certificate.solutions.count, "\(level.id): the solution entries")
            if count == 0 { provingZero += 1 }
            if level.id == "r03-g24-worst" {
                #expect(count == 486, "worst proves 486")
                #expect(certificate.entries.count == 599, "worst: 599 entries")
            }
            if level.id == "r03-g24-cx-twins" {
                #expect(count == 0, "cx-twins proves 0")
                #expect(certificate.entries.count == 17, "cx-twins: 17 entries")
            }
            checked += 1
        }
        #expect(checked == 26)
        #expect(provingZero == 7)
    }

    /// Eight tampered copies of fx-small's certificate, each refused with its named error (User Story 3 scenario 3).
    @Test func tamperedFxSmallCertificatesAreRefused() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let certificate = Self.outcome(small).certificate else {
            Issue.record("fx-small: no certificate")
            return
        }
        let sizes: [Int] = [3, 3, 3, 3, 3, 3]
        #expect(certificate.domainSizes == sizes)
        #expect(certificate.entries.count == 17)
        let split: [Int] = [10, 6]
        #expect(Self.deadEndSplit(certificate) == split, "fx-small: dead ends by constraint")
        #expect(Self.proven(small, certificate) == 1)
        guard certificate.entries.count == 17 else { return }
        let original: [RefutationEntry] = certificate.entries
        // Entry 0: the dead end `0` (k1 inert) of constraint 0.
        let zero: [Int] = [0]
        #expect(original[0] == RefutationEntry.deadEnd(prefix: zero, constraint: 0), "entry 0")
        // Entry 8: the full-vector dead end 112020 of constraint 0; entry 9: the solution 112021.
        let full8: [Int] = [1, 1, 2, 0, 2, 0]
        let solution9: [Int] = [1, 1, 2, 0, 2, 1]
        #expect(original[8] == RefutationEntry.deadEnd(prefix: full8, constraint: 0), "entry 8")
        #expect(original[9] == RefutationEntry.solution(solution9), "entry 9")
        #expect(Mould.rule(small, values: solution9)?.line == "112021", "the one solution")
        #expect(Mould.physicalJudge(small, Self.rule("112020")).canonicalText == "missing:0.2")
        // Entry 5 removed.
        var dropped: [RefutationEntry] = original
        dropped.remove(at: 5)
        #expect(dropped.count == original.count - 1)
        let gap: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: dropped))
        #expect(gap == RefutationError.gap(entry: 5), "entry 5 removed")
        #expect(gap?.reasonCode == "vc.refutation.gap")
        // Solution 9 relabelled a dead end of constraint 0 (no target cell is missing there).
        var asDeadEnd: [RefutationEntry] = original
        asDeadEnd[9] = .deadEnd(prefix: solution9, constraint: 0)
        #expect(Self.differingEntries(original, asDeadEnd) == [9])
        let notViolated9: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                   entries: asDeadEnd))
        #expect(notViolated9 == RefutationError.notViolated(entry: 9), "solution 9 as a dead end")
        // Entry 0 relabelled a solution: a one-value setting has the wrong size.
        var zeroAsSolution: [RefutationEntry] = original
        zeroAsSolution[0] = .solution(zero)
        #expect(Self.differingEntries(original, zeroAsSolution) == [0])
        let setting: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                              entries: zeroAsSolution))
        #expect(setting == RefutationError.size("setting"), "entry 0 as a solution")
        // Entry 0 relabelled constraint 1 (k1 inert leaves no excess ice sure).
        var zeroAsOne: [RefutationEntry] = original
        zeroAsOne[0] = .deadEnd(prefix: zero, constraint: 1)
        #expect(Self.differingEntries(original, zeroAsOne) == [0])
        let notViolated0: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                   entries: zeroAsOne))
        #expect(notViolated0 == RefutationError.notViolated(entry: 0), "entry 0 as constraint 1")
        // The last entry dropped.
        var shortened: [RefutationEntry] = original
        shortened.removeLast()
        #expect(Self.differingEntries(original, shortened) == [16])
        let incomplete: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                 entries: shortened))
        #expect(incomplete == RefutationError.incomplete, "the last entry dropped")
        // No entry.
        let none: [RefutationEntry] = []
        let empty: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: none))
        #expect(empty == RefutationError.incomplete, "no entry")
        // Entry 8 (the full-vector dead end 112020) relabelled a solution: it does not grow the target.
        var eightAsSolution: [RefutationEntry] = original
        eightAsSolution[8] = .solution(full8)
        #expect(Self.differingEntries(original, eightAsSolution) == [8])
        let notSolved: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                entries: eightAsSolution))
        #expect(notSolved == RefutationError.notSolved(entry: 8), "entry 8 as a solution")
        #expect(notSolved?.reasonCode == "vc.refutation.notSolved")
        // Domain sizes of five variables: refused before any entry is read, the message naming both lists.
        let five: [Int] = [3, 3, 3, 3, 3]
        let wrongSizes: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: five,
                                                                                 entries: original))
        guard case .size(let detail)? = wrongSizes else {
            Issue.record("five domain sizes: \(String(describing: wrongSizes))")
            return
        }
        #expect(detail.contains("[3, 3, 3, 3, 3]"), "names the certificate's sizes")
        #expect(detail.contains("[3, 3, 3, 3, 3, 3]"), "names the level's sizes")
        #expect(wrongSizes?.reasonCode == "vc.refutation.size")
    }

    // MARK: - Contrast commit (replay tests 3 and 4)

    /// Every contrast reason is the physical judgement of the contrast rule; on the 12 eligible levels the commit
    /// after the witness and the contrast reports it (cannot-fire row 7; SC-005).
    @Test func contrastCommitGivesTheContrastReason() {
        let expectedEligible: [String] = [
            "r03-g24-fx-small", "r03-g24-solo", "r03-g24-locked", "r03-g24-plain", "r03-g24-thaw", "r03-g24-wide",
            "r03-g24-worst", "r03-g24-sf-05", "r03-g24-sf-06", "r03-g24-sf-08", "r03-g24-sf-10", "r03-g24-sf-12",
        ]
        let rows: [String: SnowflakeFoundryModelRow] = Self.rows()
        var contrasts: Int = 0
        var eligible: [String] = []
        for level in ReplayLevels.models() {
            guard let found = Self.witness(level) else { continue }
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): no contrast")
                continue
            }
            contrasts += 1
            guard let edited = Mould.applied(level, found.target, contrast.move) else {
                Issue.record("\(level.id): the contrast edit is not a move at the target")
                continue
            }
            #expect(contrast.reason == Mould.physicalJudge(level, edited), "\(level.id): physical judgement")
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
            #expect(run.play.rule == edited, "\(level.id): the contrast rule")
            #expect(run.play.outcome == .failedCommit(contrast.reason), "\(level.id): the contrast's reason")
            #expect(run.play.outcome.canonicalText == "failedCommit:" + contrast.reason.canonicalText,
                    "\(level.id): the commit text")
        }
        #expect(contrasts == 19)
        #expect(eligible == expectedEligible)
        #expect(eligible.count == 12)
    }

    /// locked: witness k3→0 k4→1, contrast k3→1, commit `failedCommit:excess:0.3` (User Story 4 scenario 2).
    @Test func lockedContrastCommit() {
        guard let locked = ReplayLevels.locked() else { return }
        guard let found = Self.witness(locked), let contrast = found.contrast else {
            Issue.record("locked: no witness or contrast")
            return
        }
        #expect(Self.texts(found.moves) == ["k3->0", "k4->1"])
        #expect(Fixtures.editText(contrast.move) == "k3->1")
        #expect(contrast.reason.canonicalText == "excess:0.3")
        let run: (play: Play, kinds: [String], named: Bool) = Self.playWithContrast(locked, found, contrast.move)
        #expect(run.named)
        #expect(run.kinds == ["ok", "ok", "ok", "ok"])
        #expect(run.play.rule.line == "101102", "the contrast rule")
        #expect(run.play.edits == 3)
        #expect(run.play.outcome.canonicalText == "failedCommit:excess:0.3")
        #expect(!run.play.outcome.hasEnded, "play stays open")
    }

    // MARK: - Witness actions and verify (replay tests 5 … 10)

    /// locked's witness: three actions, all accepted, solved; its digest is the chain of 4 collected fingerprints.
    @Test func witnessActionsAreEditsThenCommit() {
        guard let locked = ReplayLevels.locked() else { return }
        guard let found = Self.witness(locked) else {
            Issue.record("locked: no witness")
            return
        }
        let actions: [Action] = Replay.actions(for: found, in: locked)
        let expected: [Action] = [.set(dial: "k3", value: 0, tick: 1), .set(dial: "k4", value: 1, tick: 2),
                                  .commit(tick: 3)]
        #expect(actions == expected)
        let run: (play: Play, kinds: [String]) = Self.played(locked, actions)
        #expect(run.kinds == ["ok", "ok", "ok"])
        #expect(run.play.outcome == .solved)
        #expect(run.play.rule == found.target)
        #expect(run.play.rule.line == "100102")
        let lines: [String] = Self.fingerprints(locked, actions: actions)
        #expect(lines.count == 4)
        let digest: String = Replay.digest(locked, actions: actions)
        #expect(digest == FingerprintChain.digest(lines), "the chain of the 4 collected fingerprints")
        print("replay witness-digest \(digest) model \(Self.modelWitnessDigest)")
    }

    /// Every witness lists n + 1 actions (edit i at tick i + 1, then the commit) and verifies as its row says;
    /// 19 witnesses, 17 verify (cannot-fire row 9).
    @Test func everyWitnessListsItsActionsAndVerifies() {
        let rows: [String: SnowflakeFoundryModelRow] = Self.rows()
        var witnesses: Int = 0
        var verified: Int = 0
        var refused: [String] = []
        for level in ReplayLevels.models() {
            guard let found = Self.witness(level) else { continue }
            witnesses += 1
            let actions: [Action] = Replay.actions(for: found, in: level)
            let n: Int = found.moves.count
            #expect(actions.count == n + 1, "\(level.id): n + 1 actions")
            guard actions.count == n + 1 else { continue }
            for index in 0..<n {
                let move: Edit = found.moves[index]
                guard let id = Mould.dialID(move.dial) else {
                    Issue.record("\(level.id): edit \(index) names no dial")
                    continue
                }
                #expect(actions[index] == Action.set(dial: id, value: move.value, tick: index + 1),
                        "\(level.id): action \(index + 1)")
                #expect(Replay.action(move, tick: index + 1) == actions[index], "\(level.id): action(_:tick:)")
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
        #expect(witnesses == 19)
        #expect(verified == 17)
        #expect(refused == ["r03-g24-cx-short", "r03-g24-cx-flag"])
    }

    /// Three copies of fx-small's witness, each with one field changed, are false at their named steps.
    @Test func tamperedWitnessesDoNotVerify() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let found = Self.witness(small) else {
            Issue.record("fx-small: no witness")
            return
        }
        let puzzle: Puzzle = Puzzle(level: small)
        #expect(Self.texts(found.moves) == ["k2->1", "k3->2", "k4->0", "k6->1"])
        #expect(found.target.line == "112021")
        #expect(Replay.verify(small, witness: found), "the untampered witness verifies")
        // The last edit (k6→1) dropped, changed entries 3: false at the replay comparison.
        let dropped: Witness = Self.rebuilt(found, target: found.target, moves: Array(found.moves.dropLast()),
                                            changedEntries: 3)
        #expect(puzzle.isBoard(dropped.target))
        #expect(Mould.physicalJudge(small, dropped.target) == .solved)
        #expect(dropped.moveCount == dropped.changedEntries)
        let reached: Rule? = PuzzleReplay.replayed(puzzle, moves: dropped.moves, from: small.startRule)
        #expect(reached?.line == "112020", "the replay stops one edit short")
        #expect(!Replay.verify(small, witness: dropped), "a dropped edit")
        // The target one edit off (012021, the contrast rule): false at the physical judgement.
        let offTarget: Witness = Self.rebuilt(found, target: Self.rule("012021"), moves: found.moves,
                                              changedEntries: 4)
        #expect(puzzle.isBoard(offTarget.target))
        #expect(Mould.physicalJudge(small, offTarget.target).canonicalText == "missing:1.-3")
        #expect(!Replay.verify(small, witness: offTarget), "a target one edit off")
        // Changed entries 5 with the 4 edits: false at the count step (the replay would still reach the target).
        let miscounted: Witness = Self.rebuilt(found, target: found.target, moves: found.moves, changedEntries: 5)
        #expect(puzzle.isBoard(miscounted.target))
        #expect(Mould.physicalJudge(small, miscounted.target) == .solved)
        #expect(miscounted.moveCount != miscounted.changedEntries)
        #expect(PuzzleReplay.replayed(puzzle, moves: miscounted.moves, from: small.startRule) == found.target)
        #expect(!Replay.verify(small, witness: miscounted), "a changed count")
    }

    /// cx-short (fx-small with budget 3) plays ok, ok, ok, budgetExhausted, ok and ends `failedCommit:missing:0.2`;
    /// `verify` false. fx-small with budget 4 verifies (counterexample 2; analyze A5).
    @Test func witnessBeyondTheBudgetDoesNotVerify() {
        guard let short = ReplayLevels.cxShort() else { return }
        guard let found = Self.witness(short) else {
            Issue.record("cx-short: no witness")
            return
        }
        #expect(Self.texts(found.moves) == ["k2->1", "k3->2", "k4->0", "k6->1"])
        #expect(found.work == 25)
        #expect(PuzzleReplay.replayed(Puzzle(level: short), moves: found.moves, from: short.startRule)
                == found.target, "the replay reaches the target")
        let actions: [Action] = Replay.actions(for: found, in: short)
        let run: (play: Play, kinds: [String]) = Self.played(short, actions)
        #expect(run.kinds == ["ok", "ok", "ok", "budgetExhausted", "ok"])
        #expect(run.play.edits == 3)
        #expect(run.play.outcome.canonicalText == "failedCommit:missing:0.2")
        #expect(!Replay.verify(short, witness: found), "past the level budget")
        guard let four = ReplayLevels.fxSmallBudgetFour() else { return }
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
        #expect(Self.texts(found.moves) == ["k3->0", "k4->1"])
        let reached: Rule? = PuzzleReplay.replayed(Puzzle(level: flag), moves: found.moves, from: flag.startRule)
        #expect(reached == found.target, "the replay reaches the target")
        #expect(Mould.physicalJudge(flag, found.target) == .solved)
        let run: (play: Play, kinds: [String]) = Self.played(flag, Replay.actions(for: found, in: flag))
        #expect(run.kinds == ["ok", "ok", "ok"])
        #expect(run.play.outcome == .impossible)
        #expect(!Replay.verify(flag, witness: found), "a flagged level")
    }

    /// locked's trivial witness from `100102` (0 edits) is false at the replay comparison: the empty list stays at the
    /// level's start `101202`.
    @Test func trivialWitnessDoesNotVerify() {
        guard let locked = ReplayLevels.locked() else { return }
        guard let result = Self.outcome(locked, start: Self.rule("100102")).result else { return }
        guard case .trivial(let found) = result else {
            Issue.record("locked from 100102: \(result)")
            return
        }
        #expect(found.moves.isEmpty)
        #expect(found.changedEntries == 0)
        #expect(found.target.line == "100102")
        #expect(Puzzle(level: locked).isBoard(found.target))
        #expect(Mould.physicalJudge(locked, found.target) == .solved)
        let reached: Rule? = PuzzleReplay.replayed(Puzzle(level: locked), moves: found.moves, from: locked.startRule)
        #expect(reached?.line == "101202", "the empty replay stays at the start")
        #expect(Replay.actions(for: found, in: locked) == [Action.commit(tick: 1)])
        #expect(!Replay.verify(locked, witness: found), "a trivial witness")
    }

    // MARK: - Replay digest (replay tests 11 … 14)

    /// The 22 rows on r03-g24-locked, action by action; all 9 refusal reasons once each, with their cues.
    @Test func actionListIsAsStated() {
        guard let locked = ReplayLevels.locked() else { return }
        let actions: [Action] = SnowflakeFoundryReplayScript.actions
        let table: [String] = SnowflakeFoundryReplayScript.table
        #expect(actions.count == 22)
        #expect(table.count == 22)
        guard actions.count == 22, table.count == 22 else { return }
        #expect(locked.startRule.line == "101202")
        #expect(Mould.physicalJudge(locked, locked.startRule).canonicalText == "missing:0.1")
        #expect(locked.locked == [0, 1])
        #expect(locked.budget == 3)
        var play: Play = Play(level: locked)
        var kinds: [String] = []
        var cues: [ActionRejected.Cue] = []
        for index in 0..<22 {
            let parts: [String] = SnowflakeFoundryReplayScript.fields(table[index])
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
            #expect(play.rule.line == parts[6], "row \(index + 1): rule")
            #expect(String(play.edits) == parts[7], "row \(index + 1): edits")
            #expect(play.outcome.canonicalText == parts[8], "row \(index + 1): outcome")
            if index == 6 {
                #expect(Mould.physicalJudge(locked, play.rule).canonicalText == "missing:2.-1", "row 7 judged")
            }
            if index == 9 {
                #expect(Mould.physicalJudge(locked, play.rule) == .solved, "row 10: the witness target")
            }
            if index == 10 {
                #expect(Mould.physicalJudge(locked, play.rule).canonicalText == "excess:0.3", "row 11: the contrast")
            }
            if index == 16 {
                #expect(Mould.physicalJudge(locked, play.rule).canonicalText == "missing:0.1", "row 17 judged")
            }
        }
        let expectedCues: [ActionRejected.Cue] = [.none, .none, .shakeDial, .shakeDial, .lockDial, .none, .none,
                                                  .flashBudget, .none]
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
        #expect(actions[4] == Action.set(dial: "k1", value: 0, tick: 1), "lockedDial names k1")
        #expect(play.outcome == .solved)
        #expect(play.rule.line == "100102")
    }

    /// The replay digest through the non-failing pin helper (tasks.md §RECORD rule; contract replay test 12): prints
    /// `RECORD replay-digest <hex>` and `RECORD replay-digest-model <hex>` on every run, asserts 64 lowercase hex
    /// characters, and compares with ``pinnedReplayDigest`` whenever it holds a digest; a pin that holds no digest
    /// must be the placeholder word (capital letters only), so a partial digest fails. Never `checkPin`, never a
    /// line starting `PROBE `.
    @Test func replayDigestIsPinned() {
        guard let locked = ReplayLevels.locked() else { return }
        let digest: String = Replay.digest(locked, actions: SnowflakeFoundryReplayScript.actions)
        print("RECORD replay-digest \(digest)")
        print("RECORD replay-digest-model \(Self.modelReplayDigest)")
        #expect(digest.count == 64)
        #expect(Self.holdsDigest(digest), "64 lowercase hex characters")
        #expect(digest == Replay.digest(locked, actions: SnowflakeFoundryReplayScript.actions),
                "the same list, same digest")
        let pinned: String = Self.pinnedReplayDigest
        if Self.holdsDigest(pinned) {
            #expect(digest == pinned, "pinned replay digest")
        } else {
            #expect(Self.isPlaceholderWord(pinned), "the pin is a digest or the placeholder word")
        }
    }

    /// The digest is the chain of the 23 fingerprints collected by hand; refusals repeat the previous one; the empty
    /// list hashes the start fingerprint alone (User Story 5 scenarios 1 and 3).
    @Test func digestEqualsTheChainOfCollectedFingerprints() {
        guard let locked = ReplayLevels.locked() else { return }
        let actions: [Action] = SnowflakeFoundryReplayScript.actions
        let value: String = Replay.digest(locked, actions: actions)
        let lines: [String] = Self.fingerprints(locked, actions: actions)
        #expect(lines.count == 23)
        guard lines.count == 23 else { return }
        #expect(value == FingerprintChain.digest(lines))
        var chain: FingerprintChain = FingerprintChain()
        for line in lines {
            #expect(line.count == 64)
            chain.append(line)
        }
        #expect(chain.count == 23)
        #expect(value == chain.digest)
        // lines[k] follows action k (1-based). A refused action repeats the line before it (the fingerprint excludes
        // the last tick); every accepted action here changes the rule, the edits or the outcome.
        for k in 1...22 {
            if Self.refusedActions.contains(k) {
                #expect(lines[k] == lines[k - 1], "action \(k) refused")
            } else {
                #expect(lines[k] != lines[k - 1], "action \(k) accepted")
            }
        }
        #expect(lines[14] == lines[10], "undo after the failed commit restores the snapshot after action 10")
        #expect(lines[15] == lines[11], "redo restores the snapshot after action 11")
        #expect(lines[16] == lines[0], "restart returns to the start fingerprint")
        #expect(lines[18] == lines[16], "undo of the k6 edit")
        #expect(lines[19] == lines[15], "undo of the restart")
        #expect(lines[20] == lines[14], "undo back to the target")
        #expect(Replay.digest(locked, actions: actions) == value, "two fresh digests agree")
        // The empty list hashes the start fingerprint alone (model printed, not asserted).
        let empty: String = Replay.digest(locked, actions: [])
        var start: FingerprintChain = FingerprintChain()
        start.append(Play(level: locked).fingerprint)
        #expect(empty == start.digest, "the empty list")
        print("replay empty-digest \(empty) model \(Self.modelEmptyDigest)")
    }

    /// Action 7 set to k3→2 changes the digest (User Story 5 scenario 2; printed, never pinned).
    @Test func digestChangesWithActionSeven() {
        guard let locked = ReplayLevels.locked() else { return }
        let actions: [Action] = SnowflakeFoundryReplayScript.actions
        let changedActions: [Action] = SnowflakeFoundryReplayScript.actionSevenV2()
        #expect(changedActions.count == actions.count)
        guard changedActions.count == 22, actions.count == 22 else { return }
        #expect(changedActions[6] == Action.set(dial: "k3", value: 2, tick: 1))
        var differing: [Int] = []
        for index in 0..<22 where changedActions[index] != actions[index] { differing.append(index) }
        #expect(differing == [6], "only action 7 differs")
        let digest: String = Replay.digest(locked, actions: actions)
        let changed: String = Replay.digest(locked, actions: changedActions)
        #expect(changed != digest)
        print("replay action7-v2-digest \(changed) model \(Self.modelActionSevenDigest)")
    }

    // MARK: - Shared pipeline (replay tests 15 and 16)

    /// `PuzzleValidator.certify` agrees with the witnesses on eight unique levels (SC-007, FR-012).
    @Test func certifyAgreesWithWitnesses() {
        let ids: [String] = ["r03-g24-fx-small", "r03-g24-solo", "r03-g24-locked", "r03-g24-thaw", "r03-g24-wide",
                             "r03-g24-sf-10", "r03-g24-sf-11", "r03-g24-sf-12"]
        let shortest: [Int] = [4, 3, 2, 3, 5, 2, 2, 2]
        let explored: [Int] = [729, 665, 65, 665, 729, 233, 33, 9]
        var certified: Int = 0
        for index in 0..<ids.count {
            guard let level = ReplayLevels.model(ids[index]) else { continue }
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
                    rulesID: rules.rulesID, start: level.startRule, solution: found.moves, uniqueness: .goal,
                    budget: budget)
                certificate = PuzzleValidator.certify(stored, rules: rules)
            } catch {
                Issue.record("\(level.id): the stored level does not build: \(error)")
                continue
            }
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == shortest[index], "\(level.id): shortest")
            #expect(certificate.solvedStates == 1, "\(level.id): one solved state")
            #expect(certificate.explored == explored[index], "\(level.id): explored")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        #expect(certified == 8)
    }

    /// Every witness gives (moves, move count, work); fx-small (its 4 edits, 4, 25) (FR-012).
    @Test func pipelinePartsCarryMovesCountAndWork() {
        let rows: [String: SnowflakeFoundryModelRow] = Self.rows()
        var checked: Int = 0
        for level in ReplayLevels.models() {
            guard let found = Self.witness(level) else { continue }
            let parts: (solution: [Edit], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.changedEntries, "\(level.id): shortest is the changed entries")
            #expect(parts.explored == found.work, "\(level.id): explored is the work")
            #expect(parts.explored == rows[level.id]?.work, "\(level.id): the row's work")
            #expect(Self.texts(parts.solution) == rows[level.id]?.edits, "\(level.id): the row's edits")
            if level.id == "r03-g24-fx-small" {
                #expect(Self.texts(parts.solution) == ["k2->1", "k3->2", "k4->0", "k6->1"])
                #expect(parts.shortest == 4)
                #expect(parts.explored == 25)
            }
            checked += 1
        }
        #expect(checked == 19)
    }
}
