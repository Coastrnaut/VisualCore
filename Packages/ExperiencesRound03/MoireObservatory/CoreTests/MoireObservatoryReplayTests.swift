// MoireObservatoryReplayTests — feature R03-G22-02 T-R03G2202-008, T-R03G2202-011 and T-R03G2202-012 (agent D) (User
// Stories 1, 3, 4 and 5; FR-R03G2202-008, 009, 010, 012; SC-R03G2202-004 … 008; spec §Model predictions, §Replay,
// invalid actions, UI and limits and §Counterexamples; plan §Reasons that cannot fire rows 6 and 8;
// contracts/solver.md). The public checks of Moire Observatory's solver output, the replay digest and the shared
// pipeline:
// - Certificates: every certificate of the 24 small levels (`MoireSolverFixtures.smallLevels()`) is accepted by
//   `verifyCertificate`, which returns the model's count (`MoireSolverFixtures.rows()`) and the plain count
//   (`MoireSolverFixtures.plainCount`); fx-small proves 1 (272 entries), wide 36 (1,066), the flagged cx-parity,
//   cx-forbidden and cx-strays 0 (1, 16 and 16). Six tampered fx-small certificates are refused (entry 0 is the dead
//   end `0 0` by constraint 0, entry 1 the first full-vector dead end, the first solution entry 10): entry 5 removed →
//   gap(entry: 5); entry 1 relabelled a solution → notSolved(entry: 1); solution 10 relabelled a dead end of
//   constraint 1 → notViolated(entry: 10); entry 0 relabelled constraint 2 → notViolated(entry: 0); entry 0
//   relabelled a solution → `.size`; domain sizes 8 per variable → `.size` before any entry.
// - Contrast commit (plan row 6): every contrast reason is `physicalJudge` of the target with the contrast edit,
//   never `solved` or `impossible`; on the 12 eligible levels (witness edits + 1 ≤ budget, not flagged: fx-small,
//   pair, trio, quad, locked, wide, sf-02, sf-03, sf-04, sf-06, sf-10, sf-12) the witness actions without the commit,
//   the contrast as one edit and a commit give exactly `failedCommit` of the contrast's reason (fx-small
//   `failedCommit:missing:5.2`).
// - Witness checks (plan row 8): `actions(for:in:)` gives edit i at tick i + 1 with ids `l<k>`, then the commit;
//   every witness's list has n + 1 entries. `verify` is true for every witness within its budget on an unflagged
//   level (tight included) and false, each at its named step (`MoireObservatoryReplay.verify`), for a dropped edit
//   (the replay step), a target one edit off (the judgement step), a changed count (the count step), a trivial
//   witness (the replay step), fx-b3 (the play refuses the fourth edit `budgetExhausted`) and cx-flag (the commit ends
//   `impossible`, though `PuzzleReplay.replayed` reaches its target).
// - Replay digest: the spec's 22-action list on r03-g22-fx-small (`MoireReplayScript`; all nine refusal reasons, each
//   once, `lockedLayer` on l0 included) equals the spec table action by action; the digest goes through the
//   non-failing pin helper (``MoireObservatoryReplayTests/pinnedReplayDigest``) and equals `FingerprintChain.digest`
//   of the 23 fingerprints collected here; action 7 with rotation 4 changes it (plain `!=`, printed, never pinned);
//   the empty list hashes the start fingerprint alone.
// - Shared pipeline (FR-R03G2202-012, SC-R03G2202-007): `PuzzleValidator.certify` (uniqueness `.goal`, maxLength the
//   level budget) gives `valid`, shortest equal to the edit count and one solved state on fx-small, locked, sf-10,
//   sf-11 and sf-12 (shortest 4, 1, 4, 1, 4; explored 768, 40, 1,280, 12, 768); `pipelineParts` gives (edits, move
//   count, work), fx-small (its 4 edits, 4, 353).
//
// Pinning (tasks.md, the pin rule of the replay digest): the digest is read through the non-failing helper
// `replayDigestIsPinned`, which prints `PROBE replay-digest <hex>`, asserts 64 lowercase hex characters and compares
// with the pin whenever the pin holds a digest; `checkPin` (which records an issue on a placeholder) is never used for
// it.
//
// No level and no plain enumeration is defined here: the R03-G22-01 levels are `MoireObservatoryFixtures`', the
// data-only levels, the seeded levels, the model table and the plain count are the solver suite's
// (`MoireSolverFixtures`, contracts/solver.md §Tests). Every fixture call is wrapped in a do-catch that records an
// issue (`ReplayLevels`). Expected values are the g2202 model's (spec §Model predictions). Explicit types, plain loops,
// no nested closure or nested array literals, no random source, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

/// The 22-action replay list of spec §Model predictions on r03-g22-fx-small, shared by the replay digest tests and
/// the probe suite (`MoireObservatorySolverProbeTests`). Deterministic literal data; cost O(22) to build.
enum MoireReplayScript {
    /// The rows of the list, one ";"-separated line each (9 fields): kind (setRotation, setOffset, undo, redo,
    /// restart, commit), layer id ("" unless an edit), value ("" unless an edit), tick, the expected result ("ok" or
    /// the `ActionRejected.Reason` raw value), the cue's raw value ("" for an accepted action), and after the action
    /// the setting line, the edits spent and the outcome's canonical text.
    static let table: [String] = [
        "undo;;;0;nothingToUndo;none;2/1,7/0,5/3;0;open",
        "redo;;;0;nothingToRedo;none;2/1,7/0,5/3;0;open",
        "setRotation;l3;0;1;unknownLayer;shakeDial;2/1,7/0,5/3;0;open",
        "setOffset;l1;3;1;valueOutOfRange;shakeDial;2/1,7/0,5/3;0;open",
        "setRotation;l0;0;1;lockedLayer;lockDial;2/1,7/0,5/3;0;open",
        "setRotation;l1;7;1;unchanged;none;2/1,7/0,5/3;0;open",
        "setRotation;l1;0;1;ok;;2/1,0/0,5/3;1;open",
        "setOffset;l1;1;1;staleTick;none;2/1,0/0,5/3;1;open",
        "commit;;;2;ok;;2/1,0/0,5/3;1;failedCommit:missing:5.2",
        "setOffset;l1;1;3;ok;;2/1,0/1,5/3;2;open",
        "setRotation;l2;2;4;ok;;2/1,0/1,2/3;3;open",
        "setOffset;l2;1;5;ok;;2/1,0/1,2/1;4;open",
        "setRotation;l1;1;6;ok;;2/1,1/1,2/1;5;open",
        "commit;;;7;ok;;2/1,1/1,2/1;5;failedCommit:missing:5.2",
        "undo;;;8;ok;;2/1,0/1,2/1;4;open",
        "redo;;;9;ok;;2/1,1/1,2/1;5;open",
        "setRotation;l1;0;10;ok;;2/1,0/1,2/1;6;open",
        "setRotation;l1;1;11;budgetExhausted;flashBudget;2/1,0/1,2/1;6;open",
        "restart;;;12;ok;;2/1,7/0,5/3;0;open",
        "undo;;;13;ok;;2/1,0/1,2/1;6;open",
        "commit;;;14;ok;;2/1,0/1,2/1;6;solved",
        "setRotation;l1;1;15;levelEnded;none;2/1,0/1,2/1;6;solved",
    ]

    /// The 22 actions of ``table``, built once in a loop, in list order (= ``build()``).
    static let actions: [MoireObservatoryAction] = build()

    /// The fields of row `row` of ``table`` (9 fields; empty fields kept). Deterministic; cost O(row length).
    static func fields(_ row: String) -> [String] {
        var result: [String] = []
        for part in row.split(separator: ";", omittingEmptySubsequences: false) { result.append(String(part)) }
        return result
    }

    /// The actions of ``table``, one per row of 9 fields (a row of another length is skipped, so the count test
    /// fails). A value or tick that does not parse becomes −1 (refused `valueOutOfRange` or `staleTick`), so a typo
    /// shows up in the table test. Deterministic; cost O(22).
    static func build() -> [MoireObservatoryAction] {
        var result: [MoireObservatoryAction] = []
        for row in table {
            let parts: [String] = fields(row)
            guard parts.count == 9 else { continue }
            let value: Int = Int(parts[2]) ?? -1
            let tick: Int = Int(parts[3]) ?? -1
            switch parts[0] {
            case "setRotation": result.append(.setRotation(layer: parts[1], value: value, tick: tick))
            case "setOffset": result.append(.setOffset(layer: parts[1], value: value, tick: tick))
            case "undo": result.append(.undo(tick: tick))
            case "redo": result.append(.redo(tick: tick))
            case "restart": result.append(.restart(tick: tick))
            default: result.append(.commit(tick: tick))
            }
        }
        return result
    }

    /// ``actions`` with row 7's rotation 0 replaced by 4 (`setRotation(layer: "l1", value: 4, tick: 1)`).
    /// Deterministic; cost O(22).
    static func actionSevenR4() -> [MoireObservatoryAction] {
        var changed: [MoireObservatoryAction] = actions
        if changed.count > 6 { changed[6] = .setRotation(layer: "l1", value: 4, tick: 1) }
        return changed
    }
}

/// The fixtures used here, each loaded inside `do { … } catch { Issue.record(…) }`; the only place that names
/// `MoireSolverFixtures` and `MoireObservatoryFixtures` levels.
private enum ReplayLevels {
    typealias Level = MoireObservatoryLevel

    /// The level `make` builds, or nil after recording an issue naming `label`.
    static func loaded(_ label: String, _ make: () throws -> Level) -> Level? {
        do {
            return try make()
        } catch {
            Issue.record("\(label): the level does not build: \(error)")
            return nil
        }
    }

    /// The 24 levels of the model table, in its order (empty after an issue).
    static func small() -> [Level] {
        do {
            return try MoireSolverFixtures.smallLevels()
        } catch {
            Issue.record("smallLevels: \(error)")
            return []
        }
    }

    /// The 24 levels of ``small()``, then r03-g22-wide (at the default budget, 1,345 nodes).
    static func smallAndWide() -> [Level] {
        var result: [Level] = small()
        if let wide = wide() { result.append(wide) }
        return result
    }

    /// The model rows of ``small()``, by level id.
    static func rows() -> [String: MoireModelRow] {
        var result: [String: MoireModelRow] = [:]
        for row in MoireSolverFixtures.rows() { result[row.id] = row }
        return result
    }

    static func fxSmall() -> Level? { loaded("fx-small") { try MoireObservatoryFixtures.fxSmall() } }
    static func cxParity() -> Level? { loaded("cx-parity") { try MoireObservatoryFixtures.cxParity() } }
    static func cxForbidden() -> Level? { loaded("cx-forbidden") { try MoireObservatoryFixtures.cxForbidden() } }
    static func cxStrays() -> Level? { loaded("cx-strays") { try MoireObservatoryFixtures.cxStrays() } }
    static func locked() -> Level? { loaded("locked") { try MoireObservatoryFixtures.locked() } }
    static func wide() -> Level? { loaded("wide") { try MoireObservatoryFixtures.wide() } }
    static func tight() -> Level? { loaded("tight") { try MoireObservatoryFixtures.tight() } }
    static func fxB3() -> Level? { loaded("fx-b3") { try MoireSolverFixtures.fxB3() } }
    static func cxFlag() -> Level? { loaded("cx-flag") { try MoireSolverFixtures.cxFlag() } }
    static func sf(_ n: Int) -> Level? { loaded("sf-\(n)") { try MoireSolverFixtures.sf(n) } }
}

@Suite struct MoireObservatoryReplayTests {
    typealias Level = MoireObservatoryLevel
    typealias Sky = MoireObservatorySky
    typealias Puzzle = MoireObservatoryPuzzle
    typealias Play = MoireObservatoryPlay
    typealias Action = MoireObservatoryAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = MoireObservatoryReplay
    typealias Solver = MoireObservatorySolver

    /// The pinned digest of ``MoireReplayScript/actions`` on r03-g22-fx-small (tasks.md, the pin rule of the replay
    /// digest): the value two agreeing exit-0 host runs print, written here by the lead; ``replayDigestIsPinned()``
    /// compares it on every run once it holds a digest and only prints the computed value while it holds the
    /// placeholder word.
    static let pinnedReplayDigest: String = "12dd59bc88311f93ea731626db0b3416653ae08fe5d29d2e5d91b13cf7b490b0"

    /// The digest of the model (spec §Model predictions), printed beside the computed one, never asserted.
    static let modelReplayDigest: String = "12dd59bc88311f93ea731626db0b3416653ae08fe5d29d2e5d91b13cf7b490b0"

    // MARK: - Helpers

    /// The solver's result at the default budget from the level's start, its witness (solved or trivial, else nil)
    /// and its certificate (of the witness or of an unsolvable result); all nil after an issue.
    static func outcome(_ level: Level) -> (result: MoireSolverResult?, witness: MoireWitness?,
                                            certificate: ProductRefutation?) {
        let result: MoireSolverResult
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
    static func witness(_ level: Level) -> MoireWitness? {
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

    /// `witness` with its target, edits and changed entries replaced, every other field kept (memberwise init).
    static func rebuilt(_ witness: MoireWitness, target: MoireSetting, moves: [MoireDialEdit],
                        changedEntries: Int) -> MoireWitness {
        MoireWitness(target: target, moves: moves, changedEntries: changedEntries,
                     solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                     certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (changed entries = edit count; no contrast, no certificate).
    static func handWitness(target: MoireSetting, moves: [MoireDialEdit]) -> MoireWitness {
        MoireWitness(target: target, moves: moves, changedEntries: moves.count, solutionCount: 1, work: 1,
                     contrast: nil, certificate: nil, contradictsFlag: false)
    }

    /// The rotation edit of layer `layer` to `value`.
    static func rotation(_ layer: Int, _ value: Int) -> MoireDialEdit {
        MoireDialEdit(layer: layer, dial: .rotation, value: value)
    }

    /// The offset edit of layer `layer` to `value`.
    static func offset(_ layer: Int, _ value: Int) -> MoireDialEdit {
        MoireDialEdit(layer: layer, dial: .offset, value: value)
    }

    /// The setting of `line` ("r/o,r/o,…"; `IndependentSky.setting`, R03-G22-01's test parser).
    static func setting(_ line: String) -> MoireSetting {
        IndependentSky.setting(line)
    }

    /// r03-g22-fx-small's witness edits of spec §Counterexamples 1: l1 r0, l1 o1, l2 r2, l2 o1.
    static func fxSmallMoves() -> [MoireDialEdit] {
        [rotation(1, 0), offset(1, 1), rotation(2, 2), offset(2, 1)]
    }

    /// The model's text of an edit: "l<k> r<v>" for a rotation, "l<k> o<v>" for an offset.
    static func text(_ move: MoireDialEdit) -> String {
        "l\(move.layer) " + (move.dial == .rotation ? "r" : "o") + String(move.value)
    }

    /// The number of dead ends of `certificate` under constraints 0, 1 and 2 (others not counted).
    static func deadEndSplit(_ certificate: ProductRefutation) -> [Int] {
        var result: [Int] = [0, 0, 0]
        for entry in certificate.entries {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 3 { result[constraint] += 1 }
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

    /// Whether `judgement` is `solved`.
    static func isSolved(_ judgement: MoireJudgement) -> Bool {
        if case .solved = judgement { return true }
        return false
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

    /// The witness actions without their commit, then `extra` as one edit on tick n + 1 and a commit on n + 2,
    /// played on a fresh play of `level`; returns the play, the refusal reasons in order and whether `extra` had an
    /// id.
    static func playWithContrast(_ level: Level, _ found: MoireWitness,
                                 _ extra: MoireDialEdit) -> (play: Play, refused: [Reason], named: Bool) {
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

    /// The kind of one `apply` result: the refusal reason's raw value, else `ok`.
    static func kind(_ result: Result<Play.Outcome, ActionRejected>) -> String {
        switch result {
        case .failure(let rejection): return rejection.reason.rawValue
        case .success: return "ok"
        }
    }

    // MARK: - Certificates (T-R03G2202-008, SC-R03G2202-004)

    @Test func certificatesProveTheModelAndPlainCounts() {
        let rows: [String: MoireModelRow] = ReplayLevels.rows()
        var checked: Int = 0
        var unsolvable: Int = 0
        for level in ReplayLevels.small() {
            let found: (result: MoireSolverResult?, witness: MoireWitness?, certificate: ProductRefutation?) =
                Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate, got \(String(describing: found.result))")
                continue
            }
            guard let proven = Self.proven(level, certificate) else { continue }
            #expect(certificate.domainSizes == Sky.domainSizes(level), "\(level.id): domain sizes")
            #expect(certificate.solutions.count == proven, "\(level.id): listed solutions")
            #expect(proven == MoireSolverFixtures.plainCount(level), "\(level.id): the plain count")
            if let row = rows[level.id] {
                #expect(proven == row.solutions, "\(level.id): the model's count")
                #expect(certificate.entries.count == row.entries, "\(level.id): the model's entries")
                #expect((proven == 0) == (row.kind == "unsolvable"), "\(level.id): the model's verdict")
            } else {
                Issue.record("\(level.id): no model row")
            }
            if let witness = found.witness {
                #expect(witness.solutionCount == proven, "\(level.id): solution count")
                #expect(witness.isUnique == (proven == 1), "\(level.id): uniqueness")
            }
            if proven == 0 { unsolvable += 1 }
            checked += 1
        }
        // Unsolvable: cx-parity, cx-forbidden, cx-strays, sf-01, sf-07, sf-09.
        #expect(checked == 24)
        #expect(unsolvable == 6)
    }

    @Test func namedCertificates() {
        // fx-small 1 from 272 entries; wide 36 from 1,066; cx-parity, cx-forbidden and cx-strays (each
        // certifiedImpossible) 0 from 1, 16 and 16: the flags are honest (spec §Counterexamples 2).
        let levels: [Level?] = [ReplayLevels.fxSmall(), ReplayLevels.wide(), ReplayLevels.cxParity(),
                                ReplayLevels.cxForbidden(), ReplayLevels.cxStrays()]
        let counts: [Int] = [1, 36, 0, 0, 0]
        let entries: [Int] = [272, 1_066, 1, 16, 16]
        let works: [Int] = [353, 1_345, 1, 25, 25]
        var proven: Int = 0
        for index in 0..<levels.count {
            guard let level = levels[index] else { continue }
            let found: (result: MoireSolverResult?, witness: MoireWitness?, certificate: ProductRefutation?) =
                Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate, got \(String(describing: found.result))")
                continue
            }
            #expect(certificate.entries.count == entries[index], "\(level.id): entries")
            #expect(Self.proven(level, certificate) == counts[index], "\(level.id): proven count")
            if counts[index] == 0 {
                #expect(level.certifiedImpossible, "\(level.id): flagged")
                if case .unsolvable(let work, _)? = found.result {
                    #expect(work == works[index], "\(level.id): work")
                } else {
                    Issue.record("\(level.id) must be unsolvable: \(String(describing: found.result))")
                }
            } else {
                #expect(found.witness?.work == works[index], "\(level.id): work")
                #expect(found.witness?.solutionCount == counts[index], "\(level.id): solution count")
            }
            proven += 1
        }
        #expect(proven == 5)
    }

    @Test func tamperedFxSmallCertificatesAreRefused() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let certificate = Self.certificate(small) else {
            Issue.record("fx-small: no certificate")
            return
        }
        let sizes: [Int] = [8, 3, 8, 4]
        #expect(certificate.domainSizes == sizes)
        #expect(certificate.entries.count == 272)
        let split: [Int] = [264, 1, 6]
        #expect(Self.deadEndSplit(certificate) == split, "fx-small: dead ends by constraint")
        #expect(Self.proven(small, certificate) == 1)
        guard certificate.entries.count > 10 else { return }
        let original: [RefutationEntry] = certificate.entries
        // Entry 0: the dead end `0 0` (l1 rotation 0, offset 0) by constraint 0.
        let zeroZero: [Int] = [0, 0]
        #expect(original[0] == RefutationEntry.deadEnd(prefix: zeroZero, constraint: 0), "entry 0")
        // Entry 1: the first full-vector dead end; the first solution is entry 10.
        var firstFull: Int = -1
        var firstSolution: Int = -1
        for index in 0..<original.count {
            switch original[index] {
            case .solution:
                if firstSolution < 0 { firstSolution = index }
            case .deadEnd(let prefix, _):
                if firstFull < 0 && prefix.count == sizes.count { firstFull = index }
            }
        }
        #expect(firstFull == 1, "the first full-vector dead end")
        #expect(firstSolution == 10, "the first solution entry")
        guard case .deadEnd(let prefix1, _) = original[1] else {
            Issue.record("entry 1 is a dead end")
            return
        }
        guard case .solution(let solution10) = original[10] else {
            Issue.record("entry 10 is a solution")
            return
        }
        #expect(Sky.setting(small, values: solution10) == Self.setting("2/1,0/1,2/1"), "the one solution")
        // Entry 5 removed.
        var dropped: [RefutationEntry] = original
        dropped.remove(at: 5)
        #expect(dropped.count == original.count - 1)
        let gap: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: dropped))
        #expect(gap == RefutationError.gap(entry: 5), "entry 5 removed")
        #expect(gap?.reasonCode == "vc.refutation.gap")
        // Entry 1 (a full-vector dead end) relabelled a solution: it does not reveal the sky.
        var asSolution: [RefutationEntry] = original
        asSolution[1] = .solution(prefix1)
        #expect(Self.differingEntries(original, asSolution) == [1])
        let notSolved: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                entries: asSolution))
        #expect(notSolved == RefutationError.notSolved(entry: 1), "dead end 1 as a solution")
        #expect(notSolved?.reasonCode == "vc.refutation.notSolved")
        // Solution 10 relabelled a dead end of constraint 1 (no forbidden point is a star there).
        var asDeadEnd: [RefutationEntry] = original
        asDeadEnd[10] = .deadEnd(prefix: solution10, constraint: 1)
        #expect(Self.differingEntries(original, asDeadEnd) == [10])
        let notViolated10: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                    entries: asDeadEnd))
        #expect(notViolated10 == RefutationError.notViolated(entry: 10), "solution 10 as a dead end")
        #expect(notViolated10?.reasonCode == "vc.refutation.notViolated")
        // Entry 0 relabelled constraint 2: a proper prefix never violates constraint 2.
        var relabelled: [RefutationEntry] = original
        relabelled[0] = .deadEnd(prefix: zeroZero, constraint: 2)
        #expect(Self.differingEntries(original, relabelled) == [0])
        let notViolated0: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                   entries: relabelled))
        #expect(notViolated0 == RefutationError.notViolated(entry: 0), "entry 0 as constraint 2")
        // Entry 0 (a 2-entry prefix) relabelled a solution: the size pass refuses it before any judgement.
        var shortSolution: [RefutationEntry] = original
        shortSolution[0] = .solution(zeroZero)
        #expect(Self.differingEntries(original, shortSolution) == [0])
        let shortError: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                 entries: shortSolution))
        if case .size? = shortError {} else {
            Issue.record("entry 0 as a solution: expected a size refusal, got \(String(describing: shortError))")
        }
        #expect(shortError?.reasonCode == "vc.refutation.size")
        // Domain sizes 8 per variable: `.size` naming both lists, before any entry.
        let eights: [Int] = [8, 8, 8, 8]
        let changed: ProductRefutation = ProductRefutation(domainSizes: eights, entries: original)
        #expect(changed.entries == original, "only the sizes differ")
        let sizeError: RefutationError? = Self.refusal(small, changed)
        if case .size(let detail)? = sizeError {
            #expect(detail.contains("\(eights)") && detail.contains("\(sizes)"), "both size lists named")
        } else {
            Issue.record("8 per variable: expected a size refusal, got \(String(describing: sizeError))")
        }
        #expect(sizeError?.reasonCode == "vc.refutation.size")
        // An empty certificate of the right sizes is refused (`incomplete`), never counted as 0.
        let empty: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: []))
        #expect(empty == RefutationError.incomplete)
    }

    // MARK: - Contrast commit (T-R03G2202-011, SC-R03G2202-005, plan row 6)

    @Test func contrastCommitGivesTheContrastReason() {
        let rows: [String: MoireModelRow] = ReplayLevels.rows()
        var contrasts: Int = 0
        var eligible: Int = 0
        var others: Int = 0
        var eligibleIDs: [String] = []
        for level in ReplayLevels.smallAndWide() {
            guard let found = Self.witness(level) else { continue }
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): every model witness from the start carries a contrast")
                continue
            }
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(Sky.moves(level, found.target).contains(contrast.move), "\(level.id): a listed edit")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: MoireJudgement = Sky.physicalJudge(level, moved)
            #expect(judged == contrast.reason, "\(level.id): the reason is the physical judgement")
            switch contrast.reason {
            case .solved, .impossible: Issue.record("\(level.id): contrast reason \(contrast.reason)")
            case .missing, .forbidden, .strays: break
            }
            if let row = rows[level.id] {
                let shown: String = Self.text(contrast.move) + " " + contrast.reason.canonicalText
                #expect(row.contrast == shown, "\(level.id): the model's contrast")
            }
            contrasts += 1
            let played: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(level, found,
                                                                                            contrast.move)
            #expect(played.named, "\(level.id): the contrast has an id")
            if found.moveCount + 1 <= level.budget && !level.certifiedImpossible {
                #expect(played.refused.isEmpty, "\(level.id): every action accepted")
                #expect(played.play.outcome == .failedCommit(contrast.reason), "\(level.id): failed commit")
                #expect(played.play.setting == moved, "\(level.id): the contrast setting")
                eligible += 1
                eligibleIDs.append(level.id)
            } else {
                others += 1
                if level.certifiedImpossible {
                    #expect(played.play.outcome == .impossible, "\(level.id): a flagged level commits impossible")
                } else {
                    #expect(played.refused.contains(.budgetExhausted), "\(level.id): the edit past the budget")
                }
            }
        }
        // 19 witnesses (18 of the 24 and wide), each with a contrast; 12 eligible (computed above), 7 without room or
        // flagged: tight, fx-b3, cx-flag, cx-ring, sf-05, sf-08, sf-11.
        #expect(contrasts == 19)
        #expect(eligible == 12)
        #expect(others == 7)
        let named: [String] = ["r03-g22-fx-small", "r03-g22-pair", "r03-g22-trio", "r03-g22-quad", "r03-g22-locked",
                               "r03-g22-wide", "r03-g22-sf-02", "r03-g22-sf-03", "r03-g22-sf-04", "r03-g22-sf-06",
                               "r03-g22-sf-10", "r03-g22-sf-12"]
        #expect(eligibleIDs.sorted() == named.sorted(), "the 12 eligible levels")
        // Wide is not in the model table of the 24: its contrast is l0 r0 missing:2.3 (spec §Model predictions).
        if let wide = ReplayLevels.wide(), let found = Self.witness(wide) {
            #expect(found.contrast?.move == Self.rotation(0, 0), "wide: contrast l0 r0")
            #expect(found.contrast?.reason.canonicalText == "missing:2.3", "wide: contrast reason")
        }
    }

    @Test func fxSmallContrastCommit() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let found = Self.witness(small), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(contrast.move == Self.rotation(1, 1), "fx-small l1 r1")
        let reason: MoireJudgement = .missing(MoirePoint(x: 5, y: 2))
        #expect(contrast.reason == reason)
        let played: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(small, found, contrast.move)
        #expect(played.refused.isEmpty)
        #expect(played.play.outcome == .failedCommit(reason))
        #expect(played.play.outcome.canonicalText == "failedCommit:missing:5.2")
        #expect(played.play.edits == 5)
        #expect(played.play.setting.line == "2/1,1/1,2/1")
    }

    // MARK: - Witness checks (T-R03G2202-008, FR-R03G2202-009, plan row 8)

    @Test func witnessActionsAreEditsThenCommit() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let moves: [MoireDialEdit] = Self.fxSmallMoves()
        let expected: [Action] = [
            .setRotation(layer: "l1", value: 0, tick: 1), .setOffset(layer: "l1", value: 1, tick: 2),
            .setRotation(layer: "l2", value: 2, tick: 3), .setOffset(layer: "l2", value: 1, tick: 4),
            .commit(tick: 5),
        ]
        let target: MoireSetting = Self.setting("2/1,0/1,2/1")
        let hand: MoireWitness = Self.handWitness(target: target, moves: moves)
        #expect(Replay.actions(for: hand, in: small) == expected)
        #expect(Replay.verify(small, witness: hand))
        guard let found = Self.witness(small) else {
            Issue.record("fx-small is solvable")
            return
        }
        #expect(found.moves == moves, "the solver's witness")
        #expect(found.target == target)
        let listed: [Action] = Replay.actions(for: found, in: small)
        #expect(listed == expected)
        #expect(Replay.verify(small, witness: found))
        // All five accepted, the play ends solved at the target.
        var play: Play = Play(level: small)
        var lines: [String] = [play.fingerprint]
        var refused: Int = 0
        for action in listed {
            if case .failure = play.apply(action) { refused += 1 }
            lines.append(play.fingerprint)
        }
        #expect(refused == 0)
        #expect(play.outcome == .solved)
        #expect(play.setting == target)
        #expect(play.edits == 4)
        // The digest of the five actions is the chain of the 6 fingerprints collected above.
        #expect(lines.count == 6)
        let digest: String = Replay.digest(small, actions: listed)
        #expect(digest == FingerprintChain.digest(lines))
        let model: String = "e6b6ed959c02deb18b9049f3e88d3215fbca09a6bfa24bcf6e46c60074b65170"
        let agrees: String = digest == model ? "agrees" : "DIFFERS, trace it"
        print("MoireObservatoryReplayTests witness-actions digest \(digest) (model e6b6ed95…, \(agrees))")
        // A locked layer still has an id (the play refuses it); a layer outside the level has none.
        #expect(Replay.action(Self.rotation(0, 3), in: small, tick: 7) == Action.setRotation(layer: "l0", value: 3,
                                                                                             tick: 7))
        #expect(Replay.action(Self.offset(2, 2), in: small, tick: 8) == Action.setOffset(layer: "l2", value: 2,
                                                                                         tick: 8))
        let strays: [MoireDialEdit] = [Self.rotation(3, 1), Self.offset(-1, 0)]
        for stray in strays {
            #expect(Replay.action(stray, in: small, tick: 1) == nil, "layer \(stray.layer) has no id")
            var tail: [MoireDialEdit] = moves
            tail.append(stray)
            let named: MoireWitness = Self.handWitness(target: target, moves: tail)
            #expect(Replay.actions(for: named, in: small).isEmpty)
            #expect(!Replay.verify(small, witness: named))
        }
        // A trivial witness (0 edits; its target the solving setting): only a commit, and false at the replay step,
        // because the level's start never solves, so the empty list stays at the start.
        let trivial: MoireWitness = Self.handWitness(target: target, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: trivial, in: small) == commitOnly)
        #expect(Puzzle(level: small).isBoard(target), "precondition: a board")
        #expect(Self.isSolved(Sky.physicalJudge(small, target)), "precondition: solved")
        #expect(trivial.moveCount == trivial.changedEntries, "precondition: the count agrees")
        let stayed: MoireSetting? = PuzzleReplay.replayed(Puzzle(level: small), moves: [], from: small.startSetting)
        #expect(stayed == small.startSetting && stayed != target, "the replay step stays at the start")
        #expect(!Replay.verify(small, witness: trivial))
        // The solver's own trivial witness from the solving setting does not verify either.
        do {
            let fromTarget: MoireSolverResult = try Solver.solve(small, start: target)
            if case .trivial(let zero) = fromTarget {
                #expect(zero.moves.isEmpty)
                #expect(zero.target == target)
                #expect(!Replay.verify(small, witness: zero))
            } else {
                Issue.record("fx-small from its solving setting is trivial, got \(fromTarget)")
            }
        } catch {
            Issue.record("fx-small from its solving setting: \(error)")
        }
        // A target that is not a board (a fourth layer) is refused at the board step.
        let long: MoireWitness = Self.handWitness(target: Self.setting("2/1,0/1,2/1,0/0"), moves: moves)
        #expect(!Replay.verify(small, witness: long), "not a board")
    }

    @Test func everyWitnessListsItsActionsAndVerifies() {
        let rows: [String: MoireModelRow] = ReplayLevels.rows()
        var witnesses: Int = 0
        var verified: Int = 0
        for level in ReplayLevels.smallAndWide() {
            guard let found = Self.witness(level) else { continue }
            witnesses += 1
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let puzzle: Puzzle = Puzzle(level: level)
            let reached: MoireSetting? = PuzzleReplay.replayed(puzzle, moves: found.moves, from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the edits reach the target")
            #expect(puzzle.isBoard(found.target), "\(level.id): the target is a board")
            #expect(puzzle.isSolved(found.target), "\(level.id): the target is revealed")
            #expect(found.contradictsFlag == level.certifiedImpossible, "\(level.id): the flag contradiction")
            #expect(found.moveCount == found.changedEntries, "\(level.id): move count")
            // Plan row 8: every witness edit has an id, so the list has n + 1 entries, edit i at tick i + 1.
            let listed: [Action] = Replay.actions(for: found, in: level)
            #expect(listed.count == found.moves.count + 1, "\(level.id): n + 1 actions")
            for index in 0..<min(listed.count, found.moves.count) {
                let move: MoireDialEdit = found.moves[index]
                let id: String = "l\(move.layer)"
                let want: Action = move.dial == .rotation
                    ? .setRotation(layer: id, value: move.value, tick: index + 1)
                    : .setOffset(layer: id, value: move.value, tick: index + 1)
                #expect(listed[index] == want, "\(level.id): action \(index + 1)")
            }
            #expect(listed.last == Action.commit(tick: found.moves.count + 1), "\(level.id): the commit")
            if let row = rows[level.id] {
                var shown: [String] = []
                for move in found.moves { shown.append(Self.text(move)) }
                #expect(shown == row.edits, "\(level.id): the model's edits")
                #expect(found.target.line == row.target, "\(level.id): the model's target")
                #expect(Sky.physicalJudge(level, found.target).canonicalText == row.judgement,
                        "\(level.id): the model's judgement")
            }
        }
        // 19 witnesses (18 of the 24 and wide): all but fx-b3 (4 > 3) and cx-flag (flagged) verify; tight, cx-ring,
        // sf-05, sf-08 and sf-11 use their whole budget and verify.
        #expect(witnesses == 19)
        #expect(verified == 17)
        if let tight = ReplayLevels.tight(), let found = Self.witness(tight) {
            #expect(found.moveCount == tight.budget, "tight: the witness uses the whole budget")
            #expect(Replay.verify(tight, witness: found), "tight verifies")
        }
    }

    @Test func tamperedWitnessesDoNotVerify() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let found = Self.witness(small) else {
            Issue.record("fx-small is solvable")
            return
        }
        #expect(Replay.verify(small, witness: found), "the untouched witness verifies")
        let puzzle: Puzzle = Puzzle(level: small)
        let moves: [MoireDialEdit] = Self.fxSmallMoves()
        #expect(found.moves == moves)
        // 1. A dropped edit (the last edit l2 o1 removed, changed entries 3): fails at the replay step.
        var shorter: [MoireDialEdit] = moves
        shorter.removeLast()
        let dropped: MoireWitness = Self.rebuilt(found, target: found.target, moves: shorter, changedEntries: 3)
        #expect(puzzle.isBoard(dropped.target), "dropped: the board step passes")
        #expect(Self.isSolved(Sky.physicalJudge(small, dropped.target)), "dropped: the judgement step passes")
        #expect(dropped.moveCount == dropped.changedEntries, "dropped: the count step passes")
        let partial: MoireSetting? = PuzzleReplay.replayed(puzzle, moves: dropped.moves, from: small.startSetting)
        #expect(partial?.line == "2/1,0/1,2/3", "dropped: the replay step reaches 2/1,0/1,2/3")
        #expect(partial != dropped.target)
        #expect(!Replay.verify(small, witness: dropped), "one edit dropped")
        // 2. A target one edit off (the contrast setting 2/1,1/1,2/1): fails at the judgement step.
        let off: MoireSetting = Self.setting("2/1,1/1,2/1")
        let moved: MoireWitness = Self.rebuilt(found, target: off, moves: moves, changedEntries: 4)
        #expect(puzzle.isBoard(moved.target), "moved: the board step passes")
        #expect(Sky.physicalJudge(small, off).canonicalText == "missing:5.2", "moved: the judgement step fails")
        #expect(!Replay.verify(small, witness: moved), "target one edit off")
        // 3. A changed count (changed entries 5 with the 4 edits): fails at the count step.
        let miscounted: MoireWitness = Self.rebuilt(found, target: found.target, moves: moves, changedEntries: 5)
        #expect(puzzle.isBoard(miscounted.target), "miscounted: the board step passes")
        #expect(Self.isSolved(Sky.physicalJudge(small, miscounted.target)), "miscounted: the judgement step passes")
        #expect(miscounted.moveCount == 4 && miscounted.changedEntries == 5, "miscounted: the count step fails")
        #expect(PuzzleReplay.replayed(puzzle, moves: moves, from: small.startSetting) == found.target,
                "miscounted: the replay alone would pass")
        #expect(!Replay.verify(small, witness: miscounted), "changed count")
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() {
        // fx-b3: fx-small's data with budget 3; the fourth edit is refused `budgetExhausted`.
        guard let short = ReplayLevels.fxB3() else { return }
        guard let found = Self.witness(short) else {
            Issue.record("fx-b3 is solvable")
            return
        }
        #expect(short.budget == 3)
        #expect(found.moves == Self.fxSmallMoves(), "as fx-small")
        #expect(!found.contradictsFlag)
        #expect(!Replay.verify(short, witness: found), "over budget")
        let reached: MoireSetting? = PuzzleReplay.replayed(Puzzle(level: short), moves: found.moves,
                                                           from: short.startSetting)
        #expect(reached == found.target, "the puzzle check alone would accept it")
        var play: Play = Play(level: short)
        var reasons: [Reason] = []
        var refusedAt: [Int] = []
        let actions: [Action] = Replay.actions(for: found, in: short)
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                reasons.append(rejection.reason)
                refusedAt.append(index)
            }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons, "refusals")
        #expect(refusedAt == [3], "edit 4 is refused")
        #expect(play.edits == 3)
        #expect(play.outcome != .solved, "not solved")
    }

    @Test func flaggedLevelDoesNotVerify() {
        // locked verifies; cx-flag (counterexample 2, locked's data flagged) does not, though it is revealed.
        guard let plainLevel = ReplayLevels.locked(), let flagged = ReplayLevels.cxFlag() else { return }
        let moves: [MoireDialEdit] = [Self.rotation(2, 0)]
        let target: MoireSetting = Self.setting("4/2,5/0,0/1")
        if let plain = Self.witness(plainLevel) {
            #expect(plain.moves == moves)
            #expect(plain.target == target)
            #expect(Replay.verify(plainLevel, witness: plain))
            #expect(!plain.contradictsFlag)
        } else {
            Issue.record("locked is solvable")
        }
        guard let found = Self.witness(flagged) else {
            Issue.record("cx-flag is physically solvable")
            return
        }
        #expect(flagged.certifiedImpossible)
        #expect(found.contradictsFlag)
        #expect(found.moves == moves, "l2 r0")
        #expect(found.target == target)
        #expect(Sky.physicalJudge(flagged, target) == MoireJudgement.solved(strays: 0))
        #expect(found.moveCount <= flagged.budget)
        #expect(!Replay.verify(flagged, witness: found))
        let reached: MoireSetting? = PuzzleReplay.replayed(Puzzle(level: flagged), moves: found.moves,
                                                           from: flagged.startSetting)
        #expect(reached == found.target, "PuzzleReplay.replayed still reaches the target")
        var play: Play = Play(level: flagged)
        var refused: Int = 0
        for action in Replay.actions(for: found, in: flagged) {
            if case .failure = play.apply(action) { refused += 1 }
        }
        #expect(refused == 0)
        #expect(play.outcome == .impossible)
        #expect(play.setting == found.target)
    }

    // MARK: - Replay digest (T-R03G2202-012, FR-R03G2202-010, SC-R03G2202-006)

    /// The actions of the list (1-based) that are refused, so their fingerprint repeats the one before.
    static let refusedActions: Set<Int> = [1, 2, 3, 4, 5, 6, 8, 18, 22]

    @Test func actionListIsAsStated() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = MoireReplayScript.actions
        let table: [String] = MoireReplayScript.table
        #expect(actions.count == 22)
        #expect(table.count == 22)
        guard actions.count == 22, table.count == 22 else { return }
        #expect(small.budget == 6)
        #expect(small.locked == [0], "fx-small locks l0")
        #expect(small.startSetting.line == "2/1,7/0,5/3")
        var play: Play = Play(level: small)
        var kinds: [String] = []
        for index in 0..<actions.count {
            let parts: [String] = MoireReplayScript.fields(table[index])
            #expect(parts.count == 9, "row \(index + 1) has 9 fields")
            guard parts.count == 9 else { continue }
            #expect(actions[index].tick == Int(parts[3]), "tick of action \(index + 1)")
            let before: String = play.fingerprint
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            let kind: String = Self.kind(result)
            kinds.append(kind)
            #expect(kind == parts[4], "result of action \(index + 1)")
            #expect(play.setting.line == parts[6], "setting after action \(index + 1)")
            #expect(String(play.edits) == parts[7], "edits after action \(index + 1)")
            #expect(play.outcome.canonicalText == parts[8], "outcome after action \(index + 1)")
            if case .failure(let rejection) = result {
                #expect(rejection.cue.rawValue == parts[5], "cue of action \(index + 1)")
                #expect(rejection.cue == ActionRejected.Cue(reason: rejection.reason), "cue rule \(index + 1)")
                #expect(play.fingerprint == before, "a refusal changes nothing (action \(index + 1))")
                #expect(Self.refusedActions.contains(index + 1), "action \(index + 1) refused")
            } else {
                #expect(parts[5].isEmpty, "no cue for accepted action \(index + 1)")
                #expect(!Self.refusedActions.contains(index + 1), "action \(index + 1) accepted")
            }
            if index == 11 {
                #expect(play.setting == Self.setting("2/1,0/1,2/1"), "the witness target after action 12")
                #expect(Sky.physicalJudge(small, play.setting) == MoireJudgement.solved(strays: 2))
                #expect(play.outcome == .open, "not committed")
            }
            if index == 12 {
                #expect(play.setting == Self.setting("2/1,1/1,2/1"), "the contrast setting after action 13")
            }
        }
        // The cues of spec §Model predictions: shakeDial for actions 3 and 4, lockDial for 5, flashBudget for 18.
        var cues: [ActionRejected.Cue] = []
        var probe: Play = Play(level: small)
        for action in actions {
            if case .failure(let rejection) = probe.apply(action) { cues.append(rejection.cue) }
        }
        let expectedCues: [ActionRejected.Cue] = [.none, .none, .shakeDial, .shakeDial, .lockDial, .none, .none,
                                                  .flashBudget, .none]
        #expect(cues == expectedCues)
        // All nine refusal reasons appear, each exactly once; lockedLayer on l0.
        var seenReasons: Int = 0
        for reason in Reason.allCases {
            var seen: Int = 0
            for found in kinds where found == reason.rawValue { seen += 1 }
            #expect(seen == 1, "\(reason) once")
            if seen == 1 { seenReasons += 1 }
        }
        #expect(seenReasons == 9)
        #expect(Reason.allCases.count == 9)
        #expect(actions[4] == Action.setRotation(layer: "l0", value: 0, tick: 1), "lockedLayer names l0")
        #expect(play.outcome == .solved)
    }

    /// The digest pin through the non-failing pin helper (tasks.md, the pin rule of the replay digest; model
    /// `PhaseGardenReplayTests.replayDigestIsPinned`): prints `PROBE replay-digest <hex>` and the model's line,
    /// asserts 64 lowercase hex characters, and compares with the pin whenever the pin holds a digest; a pin that
    /// holds no digest must be the placeholder word (capital letters only), so a partial digest fails.
    @Test func replayDigestIsPinned() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let digest: String = Replay.digest(small, actions: MoireReplayScript.actions)
        print("PROBE replay-digest \(digest)")
        // MODEL: replay.py "replay-digest" (spec §Model predictions; printed, not asserted).
        print("PROBE replay-digest-model \(Self.modelReplayDigest)")
        #expect(digest.count == 64)
        #expect(Self.holdsDigest(digest), "64 lowercase hex characters")
        #expect(digest == Replay.digest(small, actions: MoireReplayScript.actions), "the same list, same digest")
        let pinned: String = Self.pinnedReplayDigest
        if Self.holdsDigest(pinned) {
            #expect(digest == pinned, "pinned replay digest")
        } else {
            #expect(Self.isPlaceholderWord(pinned), "the pin is a digest or the placeholder word")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = MoireReplayScript.actions
        let value: String = Replay.digest(small, actions: actions)
        let lines: [String] = Self.fingerprints(small, actions: actions)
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
        // the last tick); every accepted action here changes the setting, the edits or the outcome.
        for k in 1...22 {
            if Self.refusedActions.contains(k) {
                #expect(lines[k] == lines[k - 1], "action \(k) refused")
            } else {
                #expect(lines[k] != lines[k - 1], "action \(k) accepted")
            }
        }
        #expect(lines[15] == lines[12], "undo after the failed commit restores the snapshot after action 12")
        #expect(lines[16] == lines[13], "redo restores the snapshot after action 13")
        #expect(lines[19] == lines[0], "restart returns to the start fingerprint")
        #expect(lines[20] == lines[17], "undo of the restart")
        #expect(lines[17] != lines[12], "same setting, more edits spent")
        // The empty list hashes the start fingerprint alone (model 1fb6443b…, printed, not asserted).
        let empty: String = Replay.digest(small, actions: [])
        let model: String = "1fb6443b34a1bf02e28922b0666ecc9a2da87496abfc1bfb4b297a24797ecc2b"
        let agrees: String = empty == model ? "agrees" : "DIFFERS, trace it"
        print("MoireObservatoryReplayTests empty-list digest \(empty) (model 1fb6443b…, \(agrees))")
        #expect(empty == FingerprintChain.digest([Play(level: small).fingerprint]))
        #expect(empty == FingerprintChain.digest([lines[0]]))
        #expect(empty != value)
    }

    @Test func digestChangesWithActionSeven() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = MoireReplayScript.actions
        guard actions.count == 22 else {
            Issue.record("the list has 22 actions")
            return
        }
        let digest: String = Replay.digest(small, actions: actions)
        let changedActions: [Action] = MoireReplayScript.actionSevenR4()
        #expect(changedActions.count == 22)
        #expect(changedActions[6] == Action.setRotation(layer: "l1", value: 4, tick: 1))
        let changed: String = Replay.digest(small, actions: changedActions)
        // Plain inequality, never a pin; the model gives 52409c87… (spec §Model predictions).
        let model: String = "52409c877f477b164bb2dfc8faba768f771afd101ac77bc6df3766275317d43c"
        let agrees: String = changed == model ? "agrees" : "DIFFERS, trace it"
        print("MoireObservatoryReplayTests action7-r4 digest \(changed) (model 52409c87…, \(agrees))")
        #expect(changed.count == 64)
        #expect(changed != digest)
        let original: [String] = Self.fingerprints(small, actions: actions)
        let lines: [String] = Self.fingerprints(small, actions: changedActions)
        #expect(lines[6] == original[6], "the lines before action 7 agree")
        #expect(lines[7] != original[7], "action 7 sets l1 to rotation 4 instead of 0")
        var play: Play = Play(level: small)
        for index in 0..<7 { _ = play.apply(changedActions[index]) }
        #expect(play.setting.line == "2/1,4/0,5/3")
        #expect(play.edits == 1)
    }

    // MARK: - Shared pipeline (T-R03G2202-012, FR-R03G2202-012, SC-R03G2202-007)

    @Test func certifyAgreesWithWitnesses() {
        let levels: [Level?] = [ReplayLevels.fxSmall(), ReplayLevels.locked(), ReplayLevels.sf(10),
                                ReplayLevels.sf(11), ReplayLevels.sf(12)]
        let shortest: [Int] = [4, 1, 4, 1, 4]
        let explored: [Int] = [768, 40, 1_280, 12, 768]
        var certified: Int = 0
        for index in 0..<levels.count {
            guard let level = levels[index] else { continue }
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
                    rulesID: rules.rulesID, start: level.startSetting, solution: found.moves, uniqueness: .goal,
                    budget: budget)
                certificate = PuzzleValidator.certify(stored, rules: rules)
            } catch {
                Issue.record("\(level.id): the stored level does not build: \(error)")
                continue
            }
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            #expect(certificate.solvedStates == 1, "\(level.id): one solved state")
            #expect(certificate.explored == explored[index], "\(level.id): explored")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        #expect(certified == 5)
    }

    @Test func pipelinePartsCarryMovesCountAndWork() {
        var checked: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            let parts: (solution: [MoireDialEdit], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.changedEntries, "\(level.id): shortest is the changed entries")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked == 18)
        guard let small = ReplayLevels.fxSmall() else { return }
        if let found = Self.witness(small) {
            let parts: (solution: [MoireDialEdit], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == Self.fxSmallMoves())
            #expect(parts.shortest == 4)
            #expect(parts.explored == 353)
        } else {
            Issue.record("fx-small is solvable")
        }
    }
}
