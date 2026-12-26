// AuroraGeodeReplayTests — feature R03-G23-02 T-R03G2302-011, T-R03G2302-014 and T-R03G2302-015 (agent D) (User
// Stories 1, 3, 4 and 5; FR-R03G2302-008, 009, 010, 012; SC-R03G2302-004, 005, 006, 008; spec §Model predictions,
// §Replay, invalid actions, UI and limits and §Counterexamples; contracts/solver.md §Tests, replay rows 1 … 12). The
// public checks of Aurora Geode's solver output, the replay digest and the shared pipeline parts:
// - Certificates: every certificate of the 24 small levels (`AuroraGeodeSolverFixtures.small()`) is accepted by
//   `verifyCertificate`, which returns the plain count (`AuroraGeodeSolverFixtures.plainCount`) and the model row's
//   count; fx-small proves 2 (712 entries), the flagged cx-opposite, cx-spill and cx-collide 0 (80, 80, 1,739); the
//   15 certificates whose model row lists dead ends match them per constraint 0, 1, 2 (T-R03G2302-038).
//   Seven tampered fx-small certificates are refused (entry 0 is the proper-prefix stray dead end `0 0`, entry 30 the
//   first full-vector dead end, a collision, entry 160 the first solution): entry 5 removed → gap(entry: 5); entry 30
//   relabelled a solution → notSolved(entry: 30); solution 160 relabelled a dead end of constraint 1 →
//   notViolated(entry: 160); entry 0 relabelled constraint 1 → notViolated(entry: 0); entry 0 relabelled a solution →
//   `.size`; domain sizes [8, 10, 8, 9] → `.size` before any entry; the empty certificate → incomplete.
// - Witness checks (contract rows 6, 7, 11): `actions(for:in:)` gives edit i on tick i + 1 with ids `s<k>`, then the
//   commit; `verify` is true on the 15 fitting unflagged solved levels and false on cx-detour (the play refuses the
//   fourth edit `budgetExhausted`) and cx-flag (the commit ends `impossible` though the replay reaches the target);
//   four tampered copies of fx-small's witness fail at their named step (`AuroraGeodeReplay.verify`; the fourth, a
//   target with both sources on 3.1, at the board check), and the untampered order with s1's step first verifies.
// - Contrast commit (contract row 10): every contrast reason of the 17 solved small levels and of fx-small's trivial
//   witness is `physicalJudge` of the contrast setting, never `solved` or `impossible`; on the 8 eligible levels
//   (witness edits + 1 ≤ budget, not flagged) the witness actions without the commit, the contrast as one edit and a
//   commit give exactly `failedCommit` of that reason (fx-small `failedCommit:dark:2.0`).
// - Replay (contract rows 1 … 5): the spec's 24-action list on r03-g23-locked (`AuroraGeodeReplayScript`, all 11
//   refusal reasons) equals the spec table action by action; the digest goes through the non-failing pin helper
//   `replayDigestIsPinned`, which prints `PROBE replay-digest <hex>` and `PROBE replay-digest-model <hex>`, asserts 64
//   lowercase hex characters and compares with the pin only once the pin holds a digest (`checkPin`, which records an
//   issue on the placeholder word, is never used for it); action 7 with aim 3 changes the digest; the empty list
//   hashes the start fingerprint alone; locked's witness hashes its 4 collected fingerprints. Model digests are
//   printed beside the computed ones, never asserted.
// - Pipeline (FR-R03G2302-012): `pipelineParts` of fx-small gives its 4 edits, 4 and 2,366.
//
// No level and no plain enumeration is defined here: the R03-G23-01 levels are `AuroraGeodeFixtures`', the data-only
// and seeded levels, the model rows and the plain count are the solver suite's (`AuroraGeodeSolverFixtures`). The 24
// small levels are solved once per process (`ReplayLevels.solvedSmall`). Expected values are the g2302 model's (spec
// §Model predictions). Explicit types, plain loops, no nested closure or nested array literals, no clock, no seed.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

/// The 24-action replay list of spec §Model predictions on r03-g23-locked, shared by the replay tests and the probe
/// suite (`AuroraGeodeSolverProbeTests`). Deterministic literal data; cost O(24) to build.
enum AuroraGeodeReplayScript {
    /// The actions, one ";"-separated row each (4 fields): kind (turn, step, undo, redo, restart, commit), source id
    /// ("" unless an edit), value (the aim of a turn or the direction of a step; "" unless an edit), tick.
    static let table: [String] = [
        "undo;;;0",
        "redo;;;0",
        "turn;s2;0;1",
        "turn;s1;8;1",
        "turn;s0;0;1",
        "turn;s1;5;1",
        "turn;s1;2;1",
        "step;s1;3;1",
        "commit;;;2",
        "step;s1;3;3",
        "step;s1;2;4",
        "turn;s1;0;4",
        "commit;;;5",
        "turn;s1;2;6",
        "undo;;;7",
        "redo;;;8",
        "restart;;;9",
        "step;s1;6;10",
        "step;s1;7;11",
        "undo;;;12",
        "undo;;;13",
        "undo;;;14",
        "commit;;;15",
        "turn;s1;0;16",
    ]

    /// The 24 actions of ``table``, built in a loop in list order. A row that does not have 4 fields is skipped (so
    /// the count test fails); a value or tick that does not parse becomes −1 (refused `valueOutOfRange` or
    /// `staleTick`), so a typo shows in the table test. Deterministic; cost O(24).
    static func actions() -> [AuroraGeodeAction] {
        var result: [AuroraGeodeAction] = []
        for row in table {
            let parts: [String] = fields(row)
            guard parts.count == 4 else { continue }
            let value: Int = Int(parts[2]) ?? -1
            let tick: Int = Int(parts[3]) ?? -1
            switch parts[0] {
            case "turn": result.append(.turn(source: parts[1], aim: value, tick: tick))
            case "step": result.append(.step(source: parts[1], direction: value, tick: tick))
            case "undo": result.append(.undo(tick: tick))
            case "redo": result.append(.redo(tick: tick))
            case "restart": result.append(.restart(tick: tick))
            default: result.append(.commit(tick: tick))
            }
        }
        return result
    }

    /// One text per action of ``table`` (model `replay.py`; 5 fields): "ok" or the `ActionRejected.Reason` raw value,
    /// the cue's raw value ("" for an accepted action), then after the action the setting line, the edits spent and
    /// the outcome's canonical text.
    static let expected: [String] = [
        "nothingToUndo;none;5.1/5,4.3/5;0;open",
        "nothingToRedo;none;5.1/5,4.3/5;0;open",
        "unknownSource;shakeSource;5.1/5,4.3/5;0;open",
        "valueOutOfRange;shakeSource;5.1/5,4.3/5;0;open",
        "lockedSource;lockSource;5.1/5,4.3/5;0;open",
        "unchanged;none;5.1/5,4.3/5;0;open",
        "ok;;5.1/5,4.3/2;1;open",
        "staleTick;none;5.1/5,4.3/2;1;open",
        "ok;;5.1/5,4.3/2;1;failedCommit:stray:0.0",
        "ok;;5.1/5,3.4/2;2;open",
        "outsideCrystal;bumpFacet;5.1/5,3.4/2;2;open",
        "ok;;5.1/5,3.4/0;3;open",
        "ok;;5.1/5,3.4/0;3;failedCommit:dark:2.0",
        "budgetExhausted;flashBudget;5.1/5,3.4/0;3;failedCommit:dark:2.0",
        "ok;;5.1/5,3.4/2;2;open",
        "ok;;5.1/5,3.4/0;3;open",
        "ok;;5.1/5,4.3/5;0;open",
        "ok;;5.1/5,4.2/5;1;open",
        "occupied;bumpFacet;5.1/5,4.2/5;1;open",
        "ok;;5.1/5,4.3/5;0;open",
        "ok;;5.1/5,3.4/0;3;open",
        "ok;;5.1/5,3.4/2;2;open",
        "ok;;5.1/5,3.4/2;2;solved",
        "levelEnded;none;5.1/5,3.4/2;2;solved",
    ]

    /// ``actions()`` with action 7's aim 2 replaced by 3 (`.turn(source: "s1", aim: 3, tick: 1)`, which reaches
    /// `5.1/5,4.3/3`). Deterministic; cost O(24).
    static func actionSevenAimThree() -> [AuroraGeodeAction] {
        var changed: [AuroraGeodeAction] = actions()
        if changed.count > 6 { changed[6] = .turn(source: "s1", aim: 3, tick: 1) }
        return changed
    }

    /// The fields of `row` split at ";" (empty fields kept). Deterministic; cost O(row length).
    static func fields(_ row: String) -> [String] {
        var result: [String] = []
        for part in row.split(separator: ";", omittingEmptySubsequences: false) { result.append(String(part)) }
        return result
    }
}

/// The fixtures used here, each loaded inside `do { … } catch { Issue.record(…) }`; the only place that names
/// `AuroraGeodeSolverFixtures` and `AuroraGeodeFixtures` levels.
private enum ReplayLevels {
    typealias Level = AuroraGeodeLevel

    /// One small level with its default-budget solver result, or the text of the refusal.
    struct Solved: Sendable {
        /// The level.
        let level: Level
        /// The solver's result at the default budget from the level's start; nil after a refusal.
        let result: AuroraGeodeSolverResult?
        /// The refusal's text; nil when the solver answered.
        let failure: String?
    }

    /// The 24 small levels in the model table's order, each solved once per process, or the text of a fixture
    /// refusal (then no level). Cost: the 24 default-budget searches (about 9,000 enumeration nodes and 5,300 walk
    /// states in all, model), once.
    static let solvedSmall: (levels: [Solved], failure: String?) = solveSmall()

    /// Builds ``solvedSmall``.
    static func solveSmall() -> (levels: [Solved], failure: String?) {
        let levels: [Level]
        do {
            levels = try AuroraGeodeSolverFixtures.small()
        } catch {
            return (levels: [], failure: "small: \(error)")
        }
        var result: [Solved] = []
        for level in levels {
            do {
                let answer: AuroraGeodeSolverResult = try AuroraGeodeSolver.solve(level)
                result.append(Solved(level: level, result: answer, failure: nil))
            } catch {
                result.append(Solved(level: level, result: nil, failure: "\(error)"))
            }
        }
        return (levels: result, failure: nil)
    }

    /// The 24 solved small levels; records an issue for a fixture or solver refusal.
    static func small() -> [Solved] {
        let table: (levels: [Solved], failure: String?) = solvedSmall
        if let failure = table.failure { Issue.record("AuroraGeodeSolverFixtures.\(failure)") }
        for entry in table.levels {
            if let failure = entry.failure { Issue.record("\(entry.level.id): the solver refused: \(failure)") }
        }
        return table.levels
    }

    /// The solved small level `id`, or nil after recording an issue.
    static func solved(_ id: String) -> Solved? {
        for entry in small() where entry.level.id == id { return entry }
        Issue.record("\(id) is not among the small levels")
        return nil
    }

    /// The model rows of the small levels, by level id.
    static func rows() -> [String: AuroraGeodeModelRow] {
        var result: [String: AuroraGeodeModelRow] = [:]
        for row in AuroraGeodeSolverFixtures.rows() { result[row.id] = row }
        return result
    }

    /// The level `make` builds, or nil after recording an issue naming `label`.
    static func loaded(_ label: String, _ make: () throws -> Level) -> Level? {
        do {
            return try make()
        } catch {
            Issue.record("\(label): the level does not build: \(error)")
            return nil
        }
    }

    static func fxSmall() -> Level? { loaded("fx-small") { try AuroraGeodeFixtures.fxSmall() } }
    static func locked() -> Level? { loaded("locked") { try AuroraGeodeFixtures.locked() } }
    static func detour() -> Level? { loaded("cx-detour") { try AuroraGeodeSolverFixtures.detour() } }
    static func flag() -> Level? { loaded("cx-flag") { try AuroraGeodeSolverFixtures.flag() } }
}

@Suite struct AuroraGeodeReplayTests {
    typealias Level = AuroraGeodeLevel
    typealias Crystal = AuroraGeodeCrystal
    typealias Puzzle = AuroraGeodePuzzle
    typealias Play = AuroraGeodePlay
    typealias Action = AuroraGeodeAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = AuroraGeodeReplay
    typealias Solver = AuroraGeodeSolver
    typealias Witness = AuroraGeodeWitness
    typealias Edit = AuroraGeodeEdit
    typealias Setting = AuroraGeodeSetting

    /// The pinned digest of ``AuroraGeodeReplayScript/actions()`` on r03-g23-locked (tasks.md, the pin rule of the
    /// replay digest): the value two agreeing exit-0 host runs printed (`host-core`, `host-core-r2`), written here
    /// by the lead and compared by ``replayDigestIsPinned()``; it equals the model's value.
    static let pinnedReplayDigest: String = "daf06bf548e0a05f75d1390edb2b4f2c828ec817bf1fbb5585e1747d4c77edaa"

    /// The model's digest of the list (spec §Model predictions), printed beside the computed one, never asserted.
    static let modelReplayDigest: String = "daf06bf548e0a05f75d1390edb2b4f2c828ec817bf1fbb5585e1747d4c77edaa"

    /// The 15 solved small levels whose witness fits the level's budget and that are not flagged (`verify` true).
    static let verifyingIDs: [String] = [
        "r03-g23-fx-small", "r03-g23-solo", "r03-g23-locked", "r03-g23-plain", "r03-g23-bevels", "r03-g23-tight",
        "r03-g23-sf-03", "r03-g23-sf-04", "r03-g23-sf-06", "r03-g23-sf-07", "r03-g23-sf-08", "r03-g23-sf-09",
        "r03-g23-sf-10", "r03-g23-sf-11", "r03-g23-sf-12",
    ]

    /// The 8 levels of the contrast commit (witness edits + 1 ≤ budget, not flagged), in table order.
    static let contrastCommitIDs: [String] = [
        "r03-g23-fx-small", "r03-g23-solo", "r03-g23-locked", "r03-g23-plain", "r03-g23-bevels", "r03-g23-sf-03",
        "r03-g23-sf-06", "r03-g23-sf-09",
    ]

    // MARK: - Helpers

    /// The witness of `result` (solved or trivial), else nil.
    static func witness(_ result: AuroraGeodeSolverResult?) -> Witness? {
        guard let result else { return nil }
        switch result {
        case .solved(let found), .trivial(let found): return found
        case .stranded, .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of `result`: the witness's, the stranded or the unsolvable payload; nil when undecided.
    static func certificate(_ result: AuroraGeodeSolverResult?) -> ProductRefutation? {
        guard let result else { return nil }
        switch result {
        case .solved(let found), .trivial(let found): return found.certificate
        case .stranded(_, _, _, let kept), .unsolvable(_, let kept): return kept
        case .undecided: return nil
        }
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

    /// Whether `error` is a `.size` refusal (any text).
    static func isSize(_ error: RefutationError?) -> Bool {
        if case .size = error { return true }
        return false
    }

    /// `witness` with its target and edits replaced, every other field kept (memberwise init).
    static func rebuilt(_ witness: Witness, target: Setting, moves: [Edit]) -> Witness {
        Witness(target: target, moves: moves, solutionCount: witness.solutionCount, searchWork: witness.searchWork,
                states: witness.states, contrast: witness.contrast, certificate: witness.certificate,
                contradictsFlag: witness.contradictsFlag)
    }

    /// The turn of source `source` to aim `aim`.
    static func turn(_ source: Int, _ aim: Int) -> Edit {
        Edit(source: source, kind: .turn, direction: aim)
    }

    /// The step of source `source` along compass `direction`.
    static func step(_ source: Int, _ direction: Int) -> Edit {
        Edit(source: source, kind: .step, direction: direction)
    }

    /// The model texts of `moves` (`AuroraGeodeSolverFixtures.editText`, "s<k> turn <aim>" or "s<k> step <dir>").
    static func texts(_ level: Level, _ moves: [Edit]) -> [String] {
        var result: [String] = []
        for move in moves { result.append(AuroraGeodeSolverFixtures.editText(level, move)) }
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

    /// `entries` with entry `index` replaced by `entry`.
    static func replacing(_ entries: [RefutationEntry], at index: Int,
                          with entry: RefutationEntry) -> [RefutationEntry] {
        var result: [RefutationEntry] = entries
        result[index] = entry
        return result
    }

    /// The values an entry assigns (a dead end's prefix or a solution's setting).
    static func values(_ entry: RefutationEntry) -> [Int] {
        switch entry {
        case .deadEnd(let prefix, _): return prefix
        case .solution(let setting): return setting
        }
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

    /// The text of one played action in the form of ``AuroraGeodeReplayScript/expected``.
    static func played(_ result: Result<Play.Outcome, ActionRejected>, _ play: Play) -> String {
        let head: String
        switch result {
        case .success: head = "ok;"
        case .failure(let rejection): head = rejection.reason.rawValue + ";" + rejection.cue.rawValue
        }
        return head + ";" + play.setting.line + ";" + String(play.edits) + ";" + play.outcome.canonicalText
    }

    /// The fingerprints of a fresh play of `level` before the first action and after each action of `actions`
    /// (refused ones included), collected by hand.
    static func fingerprints(_ level: Level, actions: [Action]) -> [String] {
        var play: Play = Play(level: level)
        var lines: [String] = [play.fingerprint]
        for action in actions {
            _ = play.apply(action)
            lines.append(play.fingerprint)
        }
        return lines
    }

    /// The witness actions of `found` without their commit, then `extra` as one edit on tick n + 1 and a commit on
    /// tick n + 2, played on a fresh play of `level`; returns the play, the refusal reasons in order and whether
    /// `extra` had an id.
    static func playWithContrast(_ level: Level, _ found: Witness,
                                 _ extra: Edit) -> (play: Play, refused: [Reason], named: Bool) {
        var play: Play = Play(level: level)
        var refused: [Reason] = []
        let listed: [Action] = Replay.actions(for: found, in: level)
        for action in listed.dropLast() {
            if case .failure(let rejection) = play.apply(action) { refused.append(rejection.reason) }
        }
        let tick: Int = found.moves.count + 1
        guard let named = Replay.action(extra, in: level, tick: tick) else {
            return (play: play, refused: refused, named: false)
        }
        if case .failure(let rejection) = play.apply(named) { refused.append(rejection.reason) }
        if case .failure(let rejection) = play.apply(.commit(tick: tick + 1)) { refused.append(rejection.reason) }
        return (play: play, refused: refused, named: true)
    }

    // MARK: - Replay list and digests (T-R03G2302-015)

    @Test func replayListGivesTheModelReasonsAndCues() throws {
        guard let level = ReplayLevels.locked() else { return }
        let actions: [Action] = AuroraGeodeReplayScript.actions()
        let expected: [String] = AuroraGeodeReplayScript.expected
        #expect(AuroraGeodeReplayScript.table.count == 24)
        #expect(actions.count == 24)
        #expect(expected.count == 24)
        guard actions.count == 24, expected.count == 24 else { return }
        #expect(level.startSetting.line == "5.1/5,4.3/5")
        var play: Play = Play(level: level)
        var reasons: [Reason] = []
        var cues: [ActionRejected.Cue] = []
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            if case .failure(let rejection) = result {
                reasons.append(rejection.reason)
                cues.append(rejection.cue)
            }
            #expect(Self.played(result, play) == expected[index], "action \(index + 1)")
        }
        // All 11 refusal reasons appear, each exactly once, in list order.
        let order: [Reason] = [.nothingToUndo, .nothingToRedo, .unknownSource, .valueOutOfRange, .lockedSource,
                               .unchanged, .staleTick, .outsideCrystal, .budgetExhausted, .occupied, .levelEnded]
        #expect(reasons == order)
        #expect(Set(reasons) == Set(Reason.allCases))
        #expect(Reason.allCases.count == 11)
        let cueOrder: [ActionRejected.Cue] = [.none, .none, .shakeSource, .shakeSource, .lockSource, .none, .none,
                                              .bumpFacet, .flashBudget, .bumpFacet, .none]
        #expect(cues == cueOrder)
        #expect(actions[4] == Action.turn(source: "s0", aim: 0, tick: 1), "lockedSource names the locked s0")
        #expect(play.outcome == .solved)
        #expect(play.setting.line == "5.1/5,3.4/2")
    }

    /// The digest pin through the non-failing pin helper (tasks.md, the pin rule of the replay digest; model
    /// `MoireObservatoryReplayTests.replayDigestIsPinned`): prints `PROBE replay-digest <hex>` and the model's line,
    /// asserts 64 lowercase hex characters, and compares with the pin whenever the pin holds a digest; a pin that
    /// holds no digest must be the placeholder word (capital letters only), so a partial digest fails.
    @Test func replayDigestIsPinned() throws {
        guard let level = ReplayLevels.locked() else { return }
        let digest: String = Replay.digest(level, actions: AuroraGeodeReplayScript.actions())
        print("PROBE replay-digest \(digest)")
        // MODEL: replay.py "replay-digest" (spec §Model predictions; printed, not asserted).
        print("PROBE replay-digest-model \(Self.modelReplayDigest)")
        #expect(digest.count == 64)
        #expect(Self.holdsDigest(digest), "64 lowercase hex characters")
        let pinned: String = Self.pinnedReplayDigest
        if Self.holdsDigest(pinned) {
            #expect(digest == pinned, "pinned replay digest")
        } else {
            #expect(Self.isPlaceholderWord(pinned), "the pin is a digest or the placeholder word")
        }
    }

    @Test func variantAndEmptyDigestsMatchTheModel() throws {
        guard let level = ReplayLevels.locked() else { return }
        let digest: String = Replay.digest(level, actions: AuroraGeodeReplayScript.actions())
        let variant: [Action] = AuroraGeodeReplayScript.actionSevenAimThree()
        #expect(variant.count == 24)
        guard variant.count == 24 else { return }
        #expect(variant[6] == Action.turn(source: "s1", aim: 3, tick: 1))
        var reach: Play = Play(level: level)
        for index in 0...6 { _ = reach.apply(variant[index]) }
        #expect(reach.setting.line == "5.1/5,4.3/3", "action 7 with aim 3 is accepted")
        let changed: String = Replay.digest(level, actions: variant)
        #expect(Self.holdsDigest(changed))
        #expect(changed != digest)
        // MODEL: replay.py "replay-digest-action7-a3" (printed, never pinned).
        let variantModel: String = "07363ab5ce972efeea3adacbd59eabe8ccb40d831dda02e5dc4f9798bc383d21"
        let variantAgrees: String = changed == variantModel ? "agrees" : "DIFFERS, trace it"
        print("AuroraGeodeReplayTests action7-a3 digest \(changed) (model 07363ab5…, \(variantAgrees))")
        // The empty list hashes the start fingerprint alone.
        let empty: String = Replay.digest(level, actions: [])
        #expect(empty == FingerprintChain.digest([Play(level: level).fingerprint]))
        #expect(empty != digest)
        // MODEL: replay.py "replay-digest-empty" (printed, never pinned).
        let emptyModel: String = "8eafab8eb3d41e729f503fe146d68796039341ed1a8aa4a28d0e1ebf28639e99"
        let emptyAgrees: String = empty == emptyModel ? "agrees" : "DIFFERS, trace it"
        print("AuroraGeodeReplayTests empty-list digest \(empty) (model 8eafab8e…, \(emptyAgrees))")
    }

    @Test func witnessDigestMatchesTheModel() throws {
        guard let level = ReplayLevels.locked() else { return }
        let result: AuroraGeodeSolverResult = try Solver.solve(level)
        guard let found = Self.witness(result) else {
            Issue.record("locked: no witness: \(result)")
            return
        }
        let actions: [Action] = Replay.actions(for: found, in: level)
        let listed: [Action] = [.turn(source: "s1", aim: 2, tick: 1), .step(source: "s1", direction: 3, tick: 2),
                                .commit(tick: 3)]
        #expect(actions == listed)
        var play: Play = Play(level: level)
        var lines: [String] = [play.fingerprint]
        var refused: Int = 0
        for action in actions {
            if case .failure = play.apply(action) { refused += 1 }
            lines.append(play.fingerprint)
        }
        #expect(refused == 0, "every witness action accepted")
        #expect(play.outcome == .solved)
        #expect(lines.count == 4)
        let digest: String = Replay.digest(level, actions: actions)
        #expect(digest == FingerprintChain.digest(lines))
        // MODEL: replay.py "replay-digest-witness" (US5 scenario 2; printed beside, never pinned).
        let model: String = "0dfb5c23b4f199b93f788f62fbf720e66ca583464dd20a9d24e76fcddfbbf839"
        let agrees: String = digest == model ? "agrees" : "DIFFERS, trace it"
        print("AuroraGeodeReplayTests witness digest \(digest) (model 0dfb5c23…, \(agrees))")
    }

    @Test func digestIsAPureFunctionOfLevelAndActions() throws {
        guard let level = ReplayLevels.locked() else { return }
        let actions: [Action] = AuroraGeodeReplayScript.actions()
        let first: String = Replay.digest(level, actions: actions)
        let second: String = Replay.digest(level, actions: actions)
        #expect(first == second)
        let lines: [String] = Self.fingerprints(level, actions: actions)
        #expect(lines.count == 25)
        #expect(first == FingerprintChain.digest(lines))
        var chain: FingerprintChain = FingerprintChain()
        for line in lines {
            #expect(Self.holdsDigest(line))
            chain.append(line)
        }
        #expect(chain.count == 25)
        #expect(first == chain.digest)
        // A refused action chains the fingerprint before it again (the fingerprint excludes the tick).
        let expected: [String] = AuroraGeodeReplayScript.expected
        guard lines.count == 25, expected.count == 24 else { return }
        for index in 0..<24 where !expected[index].hasPrefix("ok;") {
            #expect(lines[index + 1] == lines[index], "action \(index + 1) refused")
        }
        #expect(lines[17] == lines[0], "restart returns to the start fingerprint")
        #expect(lines[15] == lines[10], "undo after the failed commit restores the snapshot after action 10")
        #expect(lines[16] == lines[12], "redo restores the snapshot after action 12")
    }

    @Test func pipelinePartsCarryTheWitness() throws {
        guard let level = ReplayLevels.fxSmall() else { return }
        let result: AuroraGeodeSolverResult = try Solver.solve(level)
        guard let found = Self.witness(result) else {
            Issue.record("fx-small: no witness: \(result)")
            return
        }
        let parts: (solution: [Edit], shortest: Int, explored: Int) = Replay.pipelineParts(found)
        #expect(parts.solution == found.moves)
        #expect(Self.texts(level, parts.solution) == ["s0 turn 3", "s0 step 5", "s1 step 4", "s0 step 7"])
        #expect(parts.shortest == 4)
        #expect(parts.shortest == found.moveCount)
        #expect(parts.explored == 2_366)
        #expect(parts.explored == found.searchWork + found.states)
    }

    // MARK: - Witnesses and certificates (T-R03G2302-011)

    @Test func certificatesProveTheirCounts() throws {
        let small: [ReplayLevels.Solved] = ReplayLevels.small()
        #expect(small.count == 24)
        let rows: [String: AuroraGeodeModelRow] = ReplayLevels.rows()
        var checked: Int = 0
        for entry in small {
            let level: Level = entry.level
            guard let kept = Self.certificate(entry.result) else {
                Issue.record("\(level.id): no certificate kept")
                continue
            }
            guard let count = Self.proven(level, kept) else { continue }
            checked += 1
            #expect(count == AuroraGeodeSolverFixtures.plainCount(level), "\(level.id) proves the plain count")
            if let row = rows[level.id] {
                #expect(count == row.solutions, "\(level.id) proves the model's count")
                #expect(kept.entries.count == row.entries, "\(level.id) entries")
            } else {
                Issue.record("\(level.id): no model row")
            }
        }
        #expect(checked == 24)
        let named: [(id: String, count: Int, entries: Int)] = [
            (id: "r03-g23-fx-small", count: 2, entries: 712), (id: "r03-g23-cx-opposite", count: 0, entries: 80),
            (id: "r03-g23-cx-spill", count: 0, entries: 80), (id: "r03-g23-cx-collide", count: 0, entries: 1_739),
        ]
        for item in named {
            guard let entry = ReplayLevels.solved(item.id), let kept = Self.certificate(entry.result) else {
                Issue.record("\(item.id): no certificate")
                continue
            }
            #expect(kept.entries.count == item.entries, "\(item.id) entries")
            #expect(Self.proven(entry.level, kept) == item.count, "\(item.id) count")
        }
        // Dead ends per constraint (0 collision, 1 dark, 2 stray) of the 15 levels whose model row lists them
        // (spec §Model predictions, `spec.md:686 … 697`, `:744 … 748`); dead ends + solutions = entries in each row.
        let split: [(id: String, deadEnds: [Int], solutions: Int, entries: Int)] = [
            (id: "r03-g23-fx-small", deadEnds: [64, 568, 78], solutions: 2, entries: 712),
            (id: "r03-g23-cx-opposite", deadEnds: [0, 80, 0], solutions: 0, entries: 80),
            (id: "r03-g23-cx-spill", deadEnds: [0, 77, 3], solutions: 0, entries: 80),
            (id: "r03-g23-cx-collide", deadEnds: [168, 1_512, 59], solutions: 0, entries: 1_739),
            (id: "r03-g23-solo", deadEnds: [0, 148, 3], solutions: 1, entries: 152),
            (id: "r03-g23-locked", deadEnds: [8, 142, 1], solutions: 1, entries: 152),
            (id: "r03-g23-plain", deadEnds: [16, 106, 90], solutions: 2, entries: 214),
            (id: "r03-g23-bevels", deadEnds: [0, 183, 0], solutions: 1, entries: 184),
            (id: "r03-g23-tight", deadEnds: [0, 68, 3], solutions: 1, entries: 72),
            (id: "r03-g23-cx-boxed", deadEnds: [24, 39, 7], solutions: 2, entries: 72),
            (id: "r03-g23-cx-detour", deadEnds: [312, 1_290, 133], solutions: 6, entries: 1_741),
            (id: "r03-g23-cx-flag", deadEnds: [8, 142, 1], solutions: 1, entries: 152),
            (id: "r03-g23-sf-01", deadEnds: [80, 719, 71], solutions: 0, entries: 870),
            (id: "r03-g23-sf-02", deadEnds: [8, 56, 0], solutions: 0, entries: 64),
            (id: "r03-g23-sf-05", deadEnds: [0, 136, 0], solutions: 0, entries: 136),
        ]
        #expect(split.count == 15)
        for row in split {
            var total: Int = row.solutions
            for count in row.deadEnds { total += count }
            #expect(total == row.entries, "\(row.id): dead ends + solutions = entries")
            guard let entry = ReplayLevels.solved(row.id), let kept = Self.certificate(entry.result) else {
                Issue.record("\(row.id): no certificate")
                continue
            }
            #expect(kept.entries.count == row.entries, "\(row.id) entries")
            #expect(AuroraGeodeSolverTests.deadEnds(kept) == row.deadEnds, "\(row.id) dead ends per constraint")
            #expect(Self.proven(entry.level, kept) == row.solutions, "\(row.id) count")
        }
    }

    @Test func tamperedCertificatesAreRefused() throws {
        guard let entry = ReplayLevels.solved("r03-g23-fx-small"),
              let original = Self.certificate(entry.result) else {
            Issue.record("fx-small: no certificate")
            return
        }
        let level: Level = entry.level
        let entries: [RefutationEntry] = original.entries
        let sizes: [Int] = original.domainSizes
        #expect(entries.count == 712)
        guard entries.count == 712 else { return }
        #expect(sizes == Crystal.domainSizes(level))
        // Preconditions: entry 0 the proper-prefix stray dead end `0 0`, entry 30 the first full-vector dead end (a
        // collision), entry 160 the first solution.
        #expect(entries[0] == RefutationEntry.deadEnd(prefix: [0, 0], constraint: 2))
        guard case .deadEnd(let full, let collision) = entries[30] else {
            Issue.record("entry 30 is not a dead end")
            return
        }
        #expect(full.count == sizes.count && collision == 0, "entry 30: a full-vector collision")
        for index in 0..<30 { #expect(Self.values(entries[index]).count < sizes.count, "entry \(index) is proper") }
        guard case .solution(let solving) = entries[160] else {
            Issue.record("entry 160 is not a solution")
            return
        }
        for index in 0..<160 {
            if case .solution = entries[index] { Issue.record("solution before entry 160 at \(index)") }
        }
        // Entry 5 removed.
        var removed: [RefutationEntry] = entries
        removed.remove(at: 5)
        #expect(removed.count == 711)
        var restored: [RefutationEntry] = removed
        restored.insert(entries[5], at: 5)
        #expect(restored == entries, "only entry 5 removed")
        #expect(Self.refusal(level, ProductRefutation(domainSizes: sizes, entries: removed)) == .gap(entry: 5))
        // Entry 30 relabelled a solution.
        let notSolved: [RefutationEntry] = Self.replacing(entries, at: 30, with: .solution(full))
        #expect(Self.differingEntries(notSolved, entries) == [30])
        #expect(Self.refusal(level, ProductRefutation(domainSizes: sizes, entries: notSolved)) == .notSolved(entry: 30))
        // Solution 160 relabelled a dead end of constraint 1.
        let solutionAsDead: [RefutationEntry] = Self.replacing(entries, at: 160,
                                                              with: .deadEnd(prefix: solving, constraint: 1))
        #expect(Self.differingEntries(solutionAsDead, entries) == [160])
        let refused160: RefutationError? = Self.refusal(level, ProductRefutation(domainSizes: sizes,
                                                                                 entries: solutionAsDead))
        #expect(refused160 == .notViolated(entry: 160))
        // Entry 0 relabelled constraint 1 (a proper prefix never violates constraint 1).
        let zeroAsDark: [RefutationEntry] = Self.replacing(entries, at: 0,
                                                           with: .deadEnd(prefix: [0, 0], constraint: 1))
        #expect(Self.differingEntries(zeroAsDark, entries) == [0])
        let refusedZero: RefutationError? = Self.refusal(level, ProductRefutation(domainSizes: sizes,
                                                                                  entries: zeroAsDark))
        #expect(refusedZero == .notViolated(entry: 0))
        // Entry 0 relabelled a solution: the size pass (a solution of 2 values) refuses it before the judgements.
        let zeroAsSolution: [RefutationEntry] = Self.replacing(entries, at: 0, with: .solution([0, 0]))
        #expect(Self.differingEntries(zeroAsSolution, entries) == [0])
        #expect(Self.isSize(Self.refusal(level, ProductRefutation(domainSizes: sizes, entries: zeroAsSolution))))
        // Domain sizes [8, 10, 8, 9]: refused before any entry.
        let wrongSizes: [Int] = [8, 10, 8, 9]
        #expect(wrongSizes != sizes)
        #expect(Self.isSize(Self.refusal(level, ProductRefutation(domainSizes: wrongSizes, entries: entries))))
        // The empty certificate.
        #expect(Self.refusal(level, ProductRefutation(domainSizes: sizes, entries: [])) == .incomplete)
        // The untampered certificate still proves 2.
        #expect(Self.proven(level, original) == 2)
    }

    @Test func everyWitnessListsItsActionsAndVerifies() throws {
        let small: [ReplayLevels.Solved] = ReplayLevels.small()
        let rows: [String: AuroraGeodeModelRow] = ReplayLevels.rows()
        var verified: [String] = []
        var refused: [String] = []
        for entry in small {
            let level: Level = entry.level
            guard let found = Self.witness(entry.result) else { continue }
            let listed: [Action] = Replay.actions(for: found, in: level)
            let count: Int = found.moves.count
            #expect(listed.count == count + 1, "\(level.id): n + 1 actions")
            guard listed.count == count + 1 else { continue }
            for index in 0..<count {
                let move: Edit = found.moves[index]
                let id: String = "s" + String(move.source)
                #expect(Crystal.sourceID(level, source: move.source) == id)
                let expected: Action = move.kind == .turn
                    ? .turn(source: id, aim: move.direction, tick: index + 1)
                    : .step(source: id, direction: move.direction, tick: index + 1)
                #expect(listed[index] == expected, "\(level.id) action \(index + 1)")
                #expect(Replay.action(move, in: level, tick: index + 1) == expected)
            }
            #expect(listed[count] == Action.commit(tick: count + 1), "\(level.id) commit")
            if let row = rows[level.id] {
                #expect(Self.texts(level, found.moves) == row.witness, "\(level.id) witness")
            }
            if Replay.verify(level, witness: found) { verified.append(level.id) } else { refused.append(level.id) }
        }
        #expect(verified == Self.verifyingIDs)
        #expect(verified.count == 15)
        #expect(refused == ["r03-g23-cx-detour", "r03-g23-cx-flag"])
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        guard let level = ReplayLevels.fxSmall() else { return }
        let result: AuroraGeodeSolverResult = try Solver.solve(level)
        guard let found = Self.witness(result) else {
            Issue.record("fx-small: no witness: \(result)")
            return
        }
        let puzzle: Puzzle = Puzzle(level: level)
        let start: Setting = level.startSetting
        let moves: [Edit] = [Self.turn(0, 3), Self.step(0, 5), Self.step(1, 4), Self.step(0, 7)]
        #expect(found.moves == moves)
        #expect(found.target.line == "3.1/3,2.1/5")
        #expect(Replay.verify(level, witness: found), "the untampered witness verifies")
        // Last edit (s0 step 7) dropped: the replay comparison refuses it.
        let dropped: Witness = Self.rebuilt(found, target: found.target, moves: Array(moves.prefix(3)))
        #expect(PuzzleReplay.replayed(puzzle, moves: dropped.moves, from: start)?.line == "2.2/3,2.1/5")
        #expect(puzzle.isBoard(dropped.target) && Crystal.physicalJudge(level, dropped.target) == .solved)
        #expect(!Replay.verify(level, witness: dropped))
        // Target one turn away (3.1/0,2.1/5): the physical judgement refuses it.
        let offTarget: Setting = AuroraGeodeFixtures.setting("3.1/0,2.1/5")
        let judged: Witness = Self.rebuilt(found, target: offTarget, moves: moves)
        #expect(puzzle.isBoard(offTarget))
        #expect(Crystal.physicalJudge(level, offTarget).canonicalText == "dark:2.0")
        #expect(!Replay.verify(level, witness: judged))
        // Target not a board (3.1/3,3.1/5, both sources on point 3.1): the board check (step 1) refuses it.
        let twoOnOne: Setting = AuroraGeodeFixtures.setting("3.1/3,3.1/5")
        let unboarded: Witness = Self.rebuilt(found, target: twoOnOne, moves: moves)
        #expect(twoOnOne.sources.count == 2 && !puzzle.isBoard(twoOnOne), "precondition: not a board")
        #expect(!Replay.verify(level, witness: unboarded))
        // Reordered (s0 turn 3, s0 step 5, s0 step 7, s1 step 4): s0's step 7 targets 3.1, still s1's point, so the
        // replay is nil at the replay step.
        let reordered: [Edit] = [Self.turn(0, 3), Self.step(0, 5), Self.step(0, 7), Self.step(1, 4)]
        let blocked: Witness = Self.rebuilt(found, target: found.target, moves: reordered)
        #expect(PuzzleReplay.replayed(puzzle, moves: reordered, from: start) == nil)
        #expect(Crystal.physicalJudge(level, blocked.target) == .solved)
        #expect(!Replay.verify(level, witness: blocked))
        // The order with s1's step first replays to the target: no tampering, it verifies.
        let fair: [Edit] = [Self.step(1, 4), Self.turn(0, 3), Self.step(0, 5), Self.step(0, 7)]
        let untampered: Witness = Self.rebuilt(found, target: found.target, moves: fair)
        #expect(PuzzleReplay.replayed(puzzle, moves: fair, from: start) == found.target)
        #expect(Replay.verify(level, witness: untampered))
    }

    @Test func overBudgetAndFlaggedWitnessesFailInThePlay() throws {
        // cx-detour: 4 edits against budget 3; the play refuses the fourth edit.
        if let level = ReplayLevels.detour() {
            let result: AuroraGeodeSolverResult = try Solver.solve(level)
            if let found = Self.witness(result) {
                #expect(level.budget == 3 && found.moves.count == 4)
                let listed: [Action] = Replay.actions(for: found, in: level)
                var play: Play = Play(level: level)
                var reasons: [Reason?] = []
                for action in listed.prefix(4) {
                    switch play.apply(action) {
                    case .success: reasons.append(nil)
                    case .failure(let rejection): reasons.append(rejection.reason)
                    }
                }
                #expect(reasons == [nil, nil, nil, Reason.budgetExhausted])
                #expect(!Replay.verify(level, witness: found))
            } else {
                Issue.record("cx-detour: no witness: \(result)")
            }
        }
        // cx-flag: the replay reaches the solving target, but the play's commit ends impossible.
        if let level = ReplayLevels.flag() {
            let result: AuroraGeodeSolverResult = try Solver.solve(level)
            if let found = Self.witness(result) {
                #expect(level.certifiedImpossible)
                #expect(found.contradictsFlag)
                let puzzle: Puzzle = Puzzle(level: level)
                #expect(PuzzleReplay.replayed(puzzle, moves: found.moves, from: level.startSetting) == found.target)
                #expect(Crystal.physicalJudge(level, found.target) == .solved)
                var play: Play = Play(level: level)
                var refused: Int = 0
                for action in Replay.actions(for: found, in: level) {
                    if case .failure = play.apply(action) { refused += 1 }
                }
                #expect(refused == 0)
                #expect(play.outcome == .impossible)
                #expect(!Replay.verify(level, witness: found))
            } else {
                Issue.record("cx-flag: no witness: \(result)")
            }
        }
    }

    // MARK: - Contrast commit (T-R03G2302-014)

    @Test func contrastCommitGivesTheContrastReason() throws {
        let small: [ReplayLevels.Solved] = ReplayLevels.small()
        let rows: [String: AuroraGeodeModelRow] = ReplayLevels.rows()
        var witnesses: [(level: Level, found: Witness)] = []
        for entry in small {
            if let found = Self.witness(entry.result) { witnesses.append((level: entry.level, found: found)) }
        }
        #expect(witnesses.count == 17)
        // fx-small's trivial witness from its solving setting 3.1/3,2.1/5.
        if let fx = ReplayLevels.fxSmall() {
            let solving: Setting = AuroraGeodeFixtures.setting("3.1/3,2.1/5")
            let result: AuroraGeodeSolverResult = try Solver.solve(fx, start: solving)
            if case .trivial(let found) = result {
                witnesses.append((level: fx, found: found))
            } else {
                Issue.record("fx-small from its target: not trivial: \(result)")
            }
        }
        #expect(witnesses.count == 18)
        // Every contrast reason is the physical judgement of the contrast setting, never solved or impossible.
        var judged: Int = 0
        for item in witnesses {
            guard let contrast = item.found.contrast else {
                Issue.record("\(item.level.id): no contrast")
                continue
            }
            guard let edited = Crystal.applied(item.level, item.found.target, contrast.move) else {
                Issue.record("\(item.level.id): the contrast is not a move of the target")
                continue
            }
            judged += 1
            #expect(contrast.reason == Crystal.physicalJudge(item.level, edited), "\(item.level.id) reason")
            #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(item.level.id) reason kind")
        }
        #expect(judged == 18)
        // The commit after the witness and the contrast, on the 8 eligible levels.
        var eligible: [String] = []
        for item in witnesses.prefix(17) {
            let fits: Bool = item.found.moves.count + 1 <= item.level.budget
            if let row = rows[item.level.id] { #expect(row.edits == item.found.moves.count, "\(item.level.id) edits") }
            guard fits, !item.level.certifiedImpossible, let contrast = item.found.contrast else { continue }
            eligible.append(item.level.id)
            let run: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(item.level, item.found,
                                                                                          contrast.move)
            #expect(run.named)
            #expect(run.refused.isEmpty, "\(item.level.id): nothing refused")
            #expect(run.play.outcome == .failedCommit(contrast.reason), "\(item.level.id) commit")
            if item.level.id == "r03-g23-fx-small" {
                #expect(run.play.outcome.canonicalText == "failedCommit:dark:2.0")
            }
        }
        #expect(eligible == Self.contrastCommitIDs)
        #expect(eligible.count == 8)
    }
}
