// PhaseGardenReplayTests — feature R03-G21-02 T-R03G2102-009, T-R03G2102-012 and T-R03G2102-013 (agent D) (User
// Stories 1, 3, 4 and 5; FR-R03G2102-008, 009, 010, 012; SC-R03G2102-004 … 008; spec §Model predictions, §Replay,
// invalid actions, UI and limits and §Counterexamples; plan §Reasons that cannot fire rows 5, 7 and 8;
// contracts/solver.md). The public checks of Phase Garden's solver output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the 24 small levels (`BloomSolverFixtures.smallLevels()`) is accepted by
//   `verifyCertificate`, which returns the model's count (`BloomSolverFixtures.rows()`) and the plain count
//   (`BloomSolverFixtures.plainCount`); fx-small proves 68 (3,775 entries), cx-cascade 1 (9), the flagged cx-wilt 0
//   (3) and cx-late 0 (9). Six tampered fx-small certificates are refused (entries 0 … 3 are the full-vector dead
//   ends `000000` … `000003` by constraint 1, the first solution is entry 170, entry 252 is the first dead end shorter
//   than a full vector, a 5-entry prefix): entry 5 removed → gap(entry: 5); entry 3 relabelled a solution →
//   notSolved(entry: 3); solution 170 relabelled a dead end of constraint 1 → notViolated(entry: 170); entry 0
//   relabelled constraint 0 → notViolated(entry: 0); entry 252 relabelled a solution → `.size`; domain sizes 5 per
//   variable → `.size` before any entry.
// - Contrast commit (plan row 5): every contrast reason is `physicalJudge` of the target with the contrast edit,
//   never `synced` or `impossible`; on the 10 eligible levels (witness edits + 1 ≤ budget, not flagged: fx-small,
//   cx-cascade, pair, trio, quad, locked, cx-line, sf-06, sf-08, sf-10) the witness actions without the commit, the
//   contrast as one edit and a commit give exactly `failedCommit` of the contrast's reason (fx-small
//   `failedCommit:wilted:8:2`).
// - Witness checks (plan row 7): `actions(for:in:)` gives edit i at tick i + 1 with ids `s<k>` and `calm` or `f<k>`,
//   then the commit; every witness's list has n + 1 entries. `verify` is true for every witness within its budget on
//   an unflagged level (tight included); false for a dropped edit, a target one edit off, fx-b2 (the play refuses the
//   third edit `budgetExhausted`) and cx-flag (the commit ends `impossible`, though `PuzzleReplay.replayed` reaches its
//   target).
// - Replay digest (plan row 8): the spec's 22-action list on r03-g21-fx-small (`BloomReplayScript`; 8 of the 9
//   refusal reasons, no `lockedSlot`) equals the spec table action by action; the digest goes through the non-failing
//   RECORD helper (``PhaseGardenReplayTests/pinnedReplayDigest``) and equals `FingerprintChain.digest` of the 23
//   fingerprints collected here; action 5 with `f2` changes it (plain `!=`, printed, never pinned); the empty list
//   hashes the start fingerprint alone; `lockedSlot` on r03-g21-locked leaves the fingerprint as it was.
// - Shared pipeline (FR-R03G2102-012, SC-R03G2102-007): `PuzzleValidator.certify` (uniqueness `.goal`, maxLength the
//   level budget) gives `valid`, shortest equal to the edit count and one solved state on cx-cascade, sf-01, sf-10 and
//   sf-12 (explored 9, 7, 4, 7); `pipelineParts` gives (edits, move count, work), fx-small (s1 f1, s3 f1, s5 f1), 3,
//   5,033.
//
// Pinning (tasks.md RECORD rule): the replay digest is read through the non-failing helper `replayDigestIsPinned`,
// which prints `PROBE replay-digest <hex>`, asserts 64 lowercase hex characters and compares with the pin whenever
// the pin holds a digest; `checkPin` (which records an issue on a placeholder) is never used for it.
//
// No level and no plain enumeration is defined here: the R03-G21-01 levels are `PhaseGardenFixtures`', the data-only
// levels, the seeded levels, the model table and the plain count are the solver suite's (`BloomSolverFixtures`,
// contracts/solver.md §Tests). Every fixture call is wrapped in a do-catch that records an issue (`ReplayLevels`).
// Expected values are the g2102 model's (spec §Model predictions). Explicit types, plain loops, no nested closure or
// nested array literals, no random source, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

/// The 22-action replay list of spec §Model predictions on r03-g21-fx-small, shared by the replay digest tests and
/// the probe suite (`PhaseGardenSolverProbeTests`). Deterministic literal data; cost O(22) to build.
enum BloomReplayScript {
    /// The rows of the list, one ";"-separated line each: kind (setGust, undo, redo, restart, commit), slot id,
    /// flower id ("" unless setGust), tick, the expected result ("ok" or the `ActionRejected.Reason` raw value), the
    /// loop line, the edits spent and the outcome's canonical text after the action.
    static let table: [String] = [
        "undo;;;0;nothingToUndo;010101;0;open",
        "redo;;;0;nothingToRedo;010101;0;open",
        "setGust;s6;f1;1;unknownSlot;010101;0;open",
        "setGust;s1;f3;1;unknownFlower;010101;0;open",
        "setGust;s1;f1;1;ok;020101;1;open",
        "setGust;s3;f1;1;staleTick;020101;1;open",
        "commit;;;2;ok;020101;1;failedCommit:wilted:8:2",
        "setGust;s1;f1;3;unchanged;020101;1;failedCommit:wilted:8:2",
        "setGust;s3;f1;3;ok;020201;2;open",
        "setGust;s5;f1;4;ok;020202;3;open",
        "setGust;s0;f0;5;ok;120202;4;open",
        "setGust;s0;calm;6;ok;020202;5;open",
        "setGust;s0;f0;7;ok;120202;6;open",
        "setGust;s0;calm;8;budgetExhausted;120202;6;open",
        "undo;;;9;ok;020202;5;open",
        "redo;;;10;ok;120202;6;open",
        "commit;;;11;ok;120202;6;failedCommit:wilted:8:2",
        "undo;;;12;ok;020202;5;open",
        "restart;;;13;ok;010101;0;open",
        "undo;;;14;ok;020202;5;open",
        "commit;;;15;ok;020202;5;solved",
        "setGust;s0;f0;16;levelEnded;020202;5;solved",
    ]

    /// The 22 actions of ``table``, built once in a loop, in list order.
    static let actions: [PhaseGardenAction] = build()

    /// The fields of row `row` of ``table`` (8 fields; empty fields kept). Deterministic; cost O(row length).
    static func fields(_ row: String) -> [String] {
        var result: [String] = []
        for part in row.split(separator: ";", omittingEmptySubsequences: false) { result.append(String(part)) }
        return result
    }

    /// The actions of ``table``. A row whose tick does not parse becomes tick −1 (refused `staleTick`), so a typo
    /// shows up in the table test. Deterministic; cost O(22).
    static func build() -> [PhaseGardenAction] {
        var result: [PhaseGardenAction] = []
        for row in table {
            let parts: [String] = fields(row)
            guard parts.count == 8 else { continue }
            let tick: Int = Int(parts[3]) ?? -1
            switch parts[0] {
            case "setGust": result.append(.setGust(slot: parts[1], flower: parts[2], tick: tick))
            case "undo": result.append(.undo(tick: tick))
            case "redo": result.append(.redo(tick: tick))
            case "restart": result.append(.restart(tick: tick))
            default: result.append(.commit(tick: tick))
            }
        }
        return result
    }

    /// ``actions`` with row 5's flower `f1` replaced by `f2` (`setGust(slot: "s1", flower: "f2", tick: 1)`).
    /// Deterministic; cost O(22).
    static func actionFiveF2() -> [PhaseGardenAction] {
        var changed: [PhaseGardenAction] = actions
        if changed.count > 4 { changed[4] = .setGust(slot: "s1", flower: "f2", tick: 1) }
        return changed
    }
}

/// The fixtures used here, each loaded inside `do { … } catch { Issue.record(…) }`; the only place that names
/// `BloomSolverFixtures` and `PhaseGardenFixtures` levels.
private enum ReplayLevels {
    typealias Level = PhaseGardenLevel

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
            return try BloomSolverFixtures.smallLevels()
        } catch {
            Issue.record("smallLevels: \(error)")
            return []
        }
    }

    /// The model rows of ``small()``, by level id.
    static func rows() -> [String: BloomModelRow] {
        var result: [String: BloomModelRow] = [:]
        for row in BloomSolverFixtures.rows() { result[row.id] = row }
        return result
    }

    static func fxSmall() -> Level? { loaded("fx-small") { try PhaseGardenFixtures.fxSmall() } }
    static func cxCascade() -> Level? { loaded("cx-cascade") { try PhaseGardenFixtures.cxCascade() } }
    static func cxWilt() -> Level? { loaded("cx-wilt") { try PhaseGardenFixtures.cxWilt() } }
    static func cxLate() -> Level? { loaded("cx-late") { try PhaseGardenFixtures.cxLate() } }
    static func locked() -> Level? { loaded("locked") { try PhaseGardenFixtures.locked() } }
    static func tight() -> Level? { loaded("tight") { try PhaseGardenFixtures.tight() } }
    static func fxB2() -> Level? { loaded("fx-b2") { try BloomSolverFixtures.fxB2() } }
    static func cxFlag() -> Level? { loaded("cx-flag") { try BloomSolverFixtures.cxFlag() } }
    static func sf(_ n: Int) -> Level? { loaded("sf-\(n)") { try BloomSolverFixtures.sf(n) } }
}

@Suite struct PhaseGardenReplayTests {
    typealias Level = PhaseGardenLevel
    typealias Run = PhaseGardenRun
    typealias Puzzle = PhaseGardenPuzzle
    typealias Play = PhaseGardenPlay
    typealias Action = PhaseGardenAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = PhaseGardenReplay
    typealias Solver = PhaseGardenSolver

    /// The pinned digest of ``BloomReplayScript/actions`` on r03-g21-fx-small (tasks.md RECORD rule): the value two
    /// agreeing exit-0 host runs print, written here by the lead; ``replayDigestIsPinned()`` compares it on every run
    /// once it holds a digest and only prints the computed value while it holds the placeholder.
    static let pinnedReplayDigest: String = "b552787b86d8df327510e2f0df53e98e28f9241595d201961afbcca5ff731ff7"

    /// The digest of the model (spec §Model predictions), printed beside the computed one, never asserted.
    static let modelReplayDigest: String = "b552787b86d8df327510e2f0df53e98e28f9241595d201961afbcca5ff731ff7"

    // MARK: - Helpers

    /// The solver's result at the default budget from the level's start, its witness (solved or trivial, else nil)
    /// and its certificate (of the witness or of an unsolvable result); all nil after an issue.
    static func outcome(_ level: Level) -> (result: BloomSolverResult?, witness: BloomWitness?,
                                            certificate: ProductRefutation?) {
        let result: BloomSolverResult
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
    static func witness(_ level: Level) -> BloomWitness? {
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

    /// `witness` with its target and edits replaced (changed entries = edit count), every other field kept.
    static func rebuilt(_ witness: BloomWitness, target: GustLoop, moves: [GustEdit]) -> BloomWitness {
        BloomWitness(target: target, moves: moves, changedEntries: moves.count, solutionCount: witness.solutionCount,
                     work: witness.work, contrast: witness.contrast, certificate: witness.certificate,
                     contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: GustLoop, moves: [GustEdit]) -> BloomWitness {
        BloomWitness(target: target, moves: moves, changedEntries: moves.count, solutionCount: 1, work: 1,
                     contrast: nil, certificate: nil, contradictsFlag: false)
    }

    /// The edit of slot `slot` to value `value`.
    static func edit(_ slot: Int, _ value: Int) -> GustEdit {
        GustEdit(slot: slot, value: value)
    }

    /// The loop of the digits of `line` (one digit per slot).
    static func loop(_ line: String) -> GustLoop {
        var values: [Int] = []
        for character in line { values.append(character.wholeNumberValue ?? -1) }
        return GustLoop(values: values)
    }

    /// The model's text of an edit: "s<k> <flower>" (`calm` or `f<i>`; "?" for a value without an id).
    static func text(_ move: GustEdit, in level: Level) -> String {
        "s\(move.slot) " + (Run.flowerID(level, value: move.value) ?? "?")
    }

    /// The number of dead ends of `certificate` under constraint 0 and 1 (others not counted).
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

    /// Whether `judgement` is `synced`.
    static func isSynced(_ judgement: BloomJudgement) -> Bool {
        if case .synced = judgement { return true }
        return false
    }

    /// The witness actions without their commit, then `extra` as one edit on tick n + 1 and a commit on n + 2,
    /// played on a fresh play of `level`; returns the play, the refusal reasons in order and whether `extra` had ids.
    static func playWithContrast(_ level: Level, _ found: BloomWitness,
                                 _ extra: GustEdit) -> (play: Play, refused: [Reason], named: Bool) {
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

    // MARK: - Certificates (T-R03G2102-009, SC-R03G2102-004)

    @Test func certificatesProveTheModelAndPlainCounts() {
        let rows: [String: BloomModelRow] = ReplayLevels.rows()
        var checked: Int = 0
        var unsolvable: Int = 0
        for level in ReplayLevels.small() {
            let found: (result: BloomSolverResult?, witness: BloomWitness?, certificate: ProductRefutation?) =
                Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate, got \(String(describing: found.result))")
                continue
            }
            guard let proven = Self.proven(level, certificate) else { continue }
            #expect(certificate.domainSizes == Run.domainSizes(level), "\(level.id): domain sizes")
            #expect(certificate.solutions.count == proven, "\(level.id): listed solutions")
            #expect(proven == BloomSolverFixtures.plainCount(level), "\(level.id): the plain count")
            if let row = rows[level.id] {
                #expect(proven == row.solutions, "\(level.id): the model's count")
                #expect(certificate.entries.count == row.entries, "\(level.id): the model's entries")
                #expect(Self.deadEndSplit(certificate) == row.deadEnds, "\(level.id): dead ends by constraint")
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
        // Unsolvable: cx-wilt, cx-late, sf-03, sf-04, sf-05.
        #expect(checked == 24)
        #expect(unsolvable == 5)
    }

    @Test func namedCertificates() {
        // fx-small 68 from 3,775 entries; cx-cascade 1 from 9; cx-wilt and cx-late (both certifiedImpossible) 0 from
        // 3 and 9: the flags are honest (spec §Counterexamples 2).
        let levels: [Level?] = [ReplayLevels.fxSmall(), ReplayLevels.cxCascade(), ReplayLevels.cxWilt(),
                                ReplayLevels.cxLate()]
        let counts: [Int] = [68, 1, 0, 0]
        let entries: [Int] = [3_775, 9, 3, 9]
        let works: [Int] = [5_033, 13, 4, 13]
        var proven: Int = 0
        for index in 0..<levels.count {
            guard let level = levels[index] else { continue }
            let found: (result: BloomSolverResult?, witness: BloomWitness?, certificate: ProductRefutation?) =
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
            }
            proven += 1
        }
        #expect(proven == 4)
    }

    @Test func tamperedFxSmallCertificatesAreRefused() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let certificate = Self.certificate(small) else {
            Issue.record("fx-small: no certificate")
            return
        }
        let sizes: [Int] = Array(repeating: 4, count: 6)
        #expect(certificate.domainSizes == sizes)
        #expect(certificate.entries.count == 3_775)
        let split: [Int] = [0, 3_707]
        #expect(Self.deadEndSplit(certificate) == split, "fx-small: dead ends by constraint")
        #expect(Self.proven(small, certificate) == 68)
        guard certificate.entries.count > 252 else { return }
        let original: [RefutationEntry] = certificate.entries
        // Entries 0 … 3: the full-vector dead ends 000000 … 000003 by constraint 1.
        for k in 0...3 {
            let vector: [Int] = [0, 0, 0, 0, 0, k]
            #expect(original[k] == RefutationEntry.deadEnd(prefix: vector, constraint: 1), "entry \(k)")
        }
        // The first solution is entry 170; entry 252 is the first dead end shorter than a full vector (5 entries).
        var firstSolution: Int = -1
        var firstShort: Int = -1
        for index in 0..<original.count {
            switch original[index] {
            case .solution:
                if firstSolution < 0 { firstSolution = index }
            case .deadEnd(let prefix, _):
                if firstShort < 0 && prefix.count < 6 { firstShort = index }
            }
        }
        #expect(firstSolution == 170, "the first solution entry")
        #expect(firstShort == 252, "the first dead end shorter than a full vector")
        guard case .solution(let solution170) = original[170] else {
            Issue.record("entry 170 is a solution")
            return
        }
        guard case .deadEnd(let prefix252, _) = original[252] else {
            Issue.record("entry 252 is a dead end")
            return
        }
        #expect(prefix252.count == 5, "entry 252 is a 5-entry prefix")
        // Entry 5 removed.
        var dropped: [RefutationEntry] = original
        dropped.remove(at: 5)
        #expect(dropped.count == original.count - 1)
        let gap: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: dropped))
        #expect(gap == RefutationError.gap(entry: 5), "entry 5 removed")
        #expect(gap?.reasonCode == "vc.refutation.gap")
        // Entry 3 (a full-vector dead end) relabelled a solution: it does not sync.
        var asSolution: [RefutationEntry] = original
        let three: [Int] = [0, 0, 0, 0, 0, 3]
        asSolution[3] = .solution(three)
        #expect(Self.differingEntries(original, asSolution) == [3])
        let notSolved: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                entries: asSolution))
        #expect(notSolved == RefutationError.notSolved(entry: 3), "dead end 3 as a solution")
        #expect(notSolved?.reasonCode == "vc.refutation.notSolved")
        // Solution 170 relabelled a dead end of constraint 1.
        var asDeadEnd: [RefutationEntry] = original
        asDeadEnd[170] = .deadEnd(prefix: solution170, constraint: 1)
        #expect(Self.differingEntries(original, asDeadEnd) == [170])
        let notViolated170: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                     entries: asDeadEnd))
        #expect(notViolated170 == RefutationError.notViolated(entry: 170), "solution 170 as a dead end")
        #expect(notViolated170?.reasonCode == "vc.refutation.notViolated")
        // Entry 0 relabelled constraint 0 (000000 can still sync by the horizon; it wilts).
        var relabelled: [RefutationEntry] = original
        let zero: [Int] = [0, 0, 0, 0, 0, 0]
        relabelled[0] = .deadEnd(prefix: zero, constraint: 0)
        #expect(Self.differingEntries(original, relabelled) == [0])
        let notViolated0: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                   entries: relabelled))
        #expect(notViolated0 == RefutationError.notViolated(entry: 0), "entry 0 as constraint 0")
        // Entry 252 (a prefix of 5 entries) relabelled a solution: the size pass refuses it before any judgement.
        var shortSolution: [RefutationEntry] = original
        shortSolution[252] = .solution(prefix252)
        #expect(Self.differingEntries(original, shortSolution) == [252])
        let shortError: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                 entries: shortSolution))
        if case .size? = shortError {} else {
            Issue.record("entry 252 as a solution: expected a size refusal, got \(String(describing: shortError))")
        }
        #expect(shortError?.reasonCode == "vc.refutation.size")
        // Domain sizes 5 per variable: `.size` naming both lists, before any entry.
        let five: [Int] = Array(repeating: 5, count: 6)
        let changed: ProductRefutation = ProductRefutation(domainSizes: five, entries: original)
        #expect(changed.entries == original, "only the sizes differ")
        let sizeError: RefutationError? = Self.refusal(small, changed)
        if case .size(let detail)? = sizeError {
            #expect(detail.contains("\(five)") && detail.contains("\(sizes)"), "both size lists named")
        } else {
            Issue.record("5 per variable: expected a size refusal, got \(String(describing: sizeError))")
        }
        #expect(sizeError?.reasonCode == "vc.refutation.size")
        // An empty certificate of the right sizes is refused (`incomplete`), never counted as 0.
        let empty: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: []))
        #expect(empty == RefutationError.incomplete)
    }

    // MARK: - Contrast commit (T-R03G2102-012, SC-R03G2102-005, plan row 5)

    @Test func contrastCommitGivesTheContrastReason() {
        let rows: [String: BloomModelRow] = ReplayLevels.rows()
        var contrasts: Int = 0
        var eligible: Int = 0
        var others: Int = 0
        var eligibleIDs: [String] = []
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): every model witness from the start carries a contrast")
                continue
            }
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(Run.moves(level, found.target).contains(contrast.move), "\(level.id): a listed edit")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: BloomJudgement = Run.physicalJudge(level, moved)
            #expect(judged == contrast.reason, "\(level.id): the reason is the physical judgement")
            switch contrast.reason {
            case .synced, .impossible: Issue.record("\(level.id): contrast reason \(contrast.reason)")
            case .wilted, .unsynced: break
            }
            if let row = rows[level.id] {
                let shown: String = Self.text(contrast.move, in: level) + " " + contrast.reason.canonicalText
                #expect(row.contrast == shown, "\(level.id): the model's contrast")
            }
            contrasts += 1
            let played: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(level, found,
                                                                                            contrast.move)
            #expect(played.named, "\(level.id): the contrast has ids")
            if found.moveCount + 1 <= level.budget && !level.certifiedImpossible {
                #expect(played.refused.isEmpty, "\(level.id): every action accepted")
                #expect(played.play.outcome == .failedCommit(contrast.reason), "\(level.id): failed commit")
                #expect(played.play.gusts == moved, "\(level.id): the contrast loop")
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
        // 19 witnesses, each with a contrast; 10 eligible (computed above), 9 without room or flagged: tight,
        // fx-b2, cx-flag, sf-01, sf-02, sf-07, sf-09, sf-11, sf-12.
        #expect(contrasts == 19)
        #expect(eligible == 10)
        #expect(others == 9)
        let named: [String] = ["r03-g21-fx-small", "r03-g21-cx-cascade", "r03-g21-pair", "r03-g21-trio",
                               "r03-g21-quad", "r03-g21-locked", "r03-g21-cx-line", "r03-g21-sf-06",
                               "r03-g21-sf-08", "r03-g21-sf-10"]
        #expect(eligibleIDs.sorted() == named.sorted(), "the 10 eligible levels")
    }

    @Test func fxSmallContrastCommit() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let found = Self.witness(small), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(contrast.move == Self.edit(0, 1), "fx-small s0 f0")
        let reason: BloomJudgement = .wilted(tick: 8, flower: 2)
        #expect(contrast.reason == reason)
        let played: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(small, found, contrast.move)
        #expect(played.refused.isEmpty)
        #expect(played.play.outcome == .failedCommit(reason))
        #expect(played.play.outcome.canonicalText == "failedCommit:wilted:8:2")
        #expect(played.play.edits == 4)
        #expect(played.play.gusts.line == "120202")
    }

    // MARK: - Witness checks (T-R03G2102-009, FR-R03G2102-009, plan row 7)

    @Test func witnessActionsAreEditsThenCommit() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let moves: [GustEdit] = [Self.edit(1, 2), Self.edit(3, 2), Self.edit(5, 2)]
        let expected: [Action] = [
            .setGust(slot: "s1", flower: "f1", tick: 1), .setGust(slot: "s3", flower: "f1", tick: 2),
            .setGust(slot: "s5", flower: "f1", tick: 3), .commit(tick: 4),
        ]
        let target: GustLoop = Self.loop("020202")
        let hand: BloomWitness = Self.handWitness(target: target, moves: moves)
        #expect(Replay.actions(for: hand, in: small) == expected)
        #expect(Replay.verify(small, witness: hand))
        if let found = Self.witness(small) {
            #expect(found.moves == moves, "the solver's witness")
            #expect(found.target == target)
            #expect(Replay.actions(for: found, in: small) == expected)
            #expect(Replay.verify(small, witness: found))
        } else {
            Issue.record("fx-small is solvable")
        }
        // Calm is named `calm`.
        #expect(Replay.action(Self.edit(0, 0), in: small, tick: 7) == Action.setGust(slot: "s0", flower: "calm",
                                                                                      tick: 7))
        // No edits: only a commit, of a start that does not sync.
        let empty: BloomWitness = Self.handWitness(target: small.startGusts, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: empty, in: small) == commitOnly)
        #expect(!Replay.verify(small, witness: empty))
        // An edit of no slot (6, −1) or of no value (4, −1): no id, so no list and no verify.
        let strays: [GustEdit] = [Self.edit(6, 1), Self.edit(-1, 1), Self.edit(0, 4), Self.edit(0, -1)]
        for stray in strays {
            #expect(Replay.action(stray, in: small, tick: 1) == nil, "s\(stray.slot) value \(stray.value) has no id")
            let alone: BloomWitness = Self.handWitness(target: small.startGusts, moves: [stray])
            #expect(Replay.actions(for: alone, in: small).isEmpty)
            #expect(!Replay.verify(small, witness: alone))
            var tail: [GustEdit] = moves
            tail.append(stray)
            #expect(Replay.actions(for: Self.handWitness(target: target, moves: tail), in: small).isEmpty)
        }
        // A move count that differs from the changed entries is refused.
        let miscounted: BloomWitness = BloomWitness(target: target, moves: moves, changedEntries: 4, solutionCount: 68,
                                                    work: 1, contrast: nil, certificate: nil, contradictsFlag: false)
        #expect(!Replay.verify(small, witness: miscounted), "move count 3, changed entries 4")
        // A target that is not a board (7 slots) is refused.
        let long: BloomWitness = Self.handWitness(target: Self.loop("0202020"), moves: moves)
        #expect(!Replay.verify(small, witness: long), "not a board")
    }

    @Test func everyWitnessListsItsActionsAndVerifies() {
        let rows: [String: BloomModelRow] = ReplayLevels.rows()
        var witnesses: Int = 0
        var verified: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            witnesses += 1
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let puzzle: Puzzle = Puzzle(level: level)
            let reached: GustLoop? = PuzzleReplay.replayed(puzzle, moves: found.moves, from: level.startGusts)
            #expect(reached == found.target, "\(level.id): the edits reach the target")
            #expect(puzzle.isBoard(found.target), "\(level.id): the target is a board")
            #expect(puzzle.isSolved(found.target), "\(level.id): the target syncs")
            #expect(found.contradictsFlag == level.certifiedImpossible, "\(level.id): the flag contradiction")
            #expect(found.moveCount == found.changedEntries, "\(level.id): move count")
            // Plan row 7: every witness edit has ids, so the list has n + 1 entries, edit i at tick i + 1.
            let listed: [Action] = Replay.actions(for: found, in: level)
            #expect(listed.count == found.moves.count + 1, "\(level.id): n + 1 actions")
            for index in 0..<min(listed.count, found.moves.count) {
                let move: GustEdit = found.moves[index]
                let flower: String = Run.flowerID(level, value: move.value) ?? "?"
                let want: Action = .setGust(slot: "s\(move.slot)", flower: flower, tick: index + 1)
                #expect(listed[index] == want, "\(level.id): action \(index + 1)")
            }
            #expect(listed.last == Action.commit(tick: found.moves.count + 1), "\(level.id): the commit")
            if let row = rows[level.id] {
                var shown: [String] = []
                for move in found.moves { shown.append(Self.text(move, in: level)) }
                #expect(shown == row.edits, "\(level.id): the model's edits")
                #expect(found.target.line == row.target, "\(level.id): the model's target")
                #expect(Run.physicalJudge(level, found.target).canonicalText == row.judgement,
                        "\(level.id): the model's judgement")
            }
        }
        // 19 witnesses: all but fx-b2 (3 > 2) and cx-flag (flagged) verify; tight (1 ≤ 1) verifies.
        #expect(witnesses == 19)
        #expect(verified == 17)
        if let tight = ReplayLevels.tight(), let found = Self.witness(tight) {
            #expect(found.moveCount == tight.budget, "tight: the witness uses the whole budget")
            #expect(Replay.verify(tight, witness: found), "tight verifies")
        }
    }

    @Test func tamperedWitnessesDoNotVerify() {
        var tampered: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [GustEdit] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one edit dropped")
            guard let step = Run.moves(level, found.target).first,
                  let off = Run.applied(level, found.target, step) else {
                Issue.record("\(level.id): an edit at the target")
                continue
            }
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: off, moves: found.moves)),
                    "\(level.id): target one edit off")
            tampered += 1
        }
        #expect(tampered == 17)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() {
        // fx-b2: fx-small's data with budget 2; the third edit is refused `budgetExhausted`.
        guard let short = ReplayLevels.fxB2() else { return }
        guard let found = Self.witness(short) else {
            Issue.record("fx-b2 is solvable")
            return
        }
        #expect(short.budget == 2)
        let expected: [GustEdit] = [Self.edit(1, 2), Self.edit(3, 2), Self.edit(5, 2)]
        #expect(found.moves == expected, "as fx-small")
        #expect(!found.contradictsFlag)
        #expect(!Replay.verify(short, witness: found), "over budget")
        let reached: GustLoop? = PuzzleReplay.replayed(Puzzle(level: short), moves: found.moves,
                                                       from: short.startGusts)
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
        #expect(refusedAt == [2], "edit 3 is refused")
        #expect(play.edits == 2)
        #expect(play.outcome != .solved, "not solved")
    }

    @Test func flaggedLevelDoesNotVerify() {
        // cx-cascade verifies; cx-flag (counterexample 2, cx-cascade's data flagged) does not, though it syncs.
        guard let cascade = ReplayLevels.cxCascade(), let flagged = ReplayLevels.cxFlag() else { return }
        let moves: [GustEdit] = [Self.edit(0, 2), Self.edit(1, 2)]
        let target: GustLoop = Self.loop("22")
        if let plain = Self.witness(cascade) {
            #expect(plain.moves == moves)
            #expect(plain.target == target)
            #expect(Replay.verify(cascade, witness: plain))
            #expect(!plain.contradictsFlag)
        } else {
            Issue.record("cx-cascade is solvable")
        }
        guard let found = Self.witness(flagged) else {
            Issue.record("cx-flag is physically solvable")
            return
        }
        #expect(flagged.certifiedImpossible)
        #expect(found.contradictsFlag)
        #expect(found.moves == moves, "s0 f1, s1 f1")
        #expect(found.target == target)
        #expect(Run.physicalJudge(flagged, target) == BloomJudgement.synced(tick: 3))
        #expect(found.moveCount <= flagged.budget)
        #expect(!Replay.verify(flagged, witness: found))
        let reached: GustLoop? = PuzzleReplay.replayed(Puzzle(level: flagged), moves: found.moves,
                                                       from: flagged.startGusts)
        #expect(reached == found.target, "PuzzleReplay.replayed still reaches the target")
        var play: Play = Play(level: flagged)
        var refused: Int = 0
        for action in Replay.actions(for: found, in: flagged) {
            if case .failure = play.apply(action) { refused += 1 }
        }
        #expect(refused == 0)
        #expect(play.outcome == .impossible)
        #expect(play.gusts == found.target)
    }

    // MARK: - Replay digest (T-R03G2102-013, FR-R03G2102-010, SC-R03G2102-006, plan row 8)

    /// The actions of the list (1-based) that are refused, so their fingerprint repeats the one before.
    static let refusedActions: Set<Int> = [1, 2, 3, 4, 6, 8, 14, 22]

    @Test func actionListIsAsStated() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = BloomReplayScript.actions
        let table: [String] = BloomReplayScript.table
        #expect(actions.count == 22)
        #expect(table.count == 22)
        guard actions.count == 22, table.count == 22 else { return }
        #expect(small.budget == 6)
        #expect(small.locked.isEmpty, "fx-small locks no slot")
        #expect(small.startGusts.line == "010101")
        var play: Play = Play(level: small)
        var kinds: [String] = []
        for index in 0..<actions.count {
            let parts: [String] = BloomReplayScript.fields(table[index])
            #expect(parts.count == 8, "row \(index + 1) has 8 fields")
            guard parts.count == 8 else { continue }
            #expect(actions[index].tick == Int(parts[3]), "tick of action \(index + 1)")
            let before: String = play.fingerprint
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            let kind: String = Self.kind(result)
            kinds.append(kind)
            #expect(kind == parts[4], "result of action \(index + 1)")
            #expect(play.gusts.line == parts[5], "loop after action \(index + 1)")
            #expect(String(play.edits) == parts[6], "edits after action \(index + 1)")
            #expect(play.outcome.canonicalText == parts[7], "outcome after action \(index + 1)")
            if case .failure(let rejection) = result {
                #expect(rejection.cue == ActionRejected.Cue(reason: rejection.reason), "cue of action \(index + 1)")
                #expect(play.fingerprint == before, "a refusal changes nothing (action \(index + 1))")
                #expect(Self.refusedActions.contains(index + 1), "action \(index + 1) refused")
            } else {
                #expect(!Self.refusedActions.contains(index + 1), "action \(index + 1) accepted")
            }
            if index == 9 {
                #expect(play.gusts == Self.loop("020202"), "the witness target after action 10")
                #expect(Run.physicalJudge(small, play.gusts) == BloomJudgement.synced(tick: 8))
                #expect(play.outcome == .open, "not committed")
            }
        }
        // The cues of spec §Model predictions: shakeSlot for actions 3 and 4, flashBudget for 14.
        var cues: [ActionRejected.Cue] = []
        var probe: Play = Play(level: small)
        for action in actions {
            if case .failure(let rejection) = probe.apply(action) { cues.append(rejection.cue) }
        }
        let expectedCues: [ActionRejected.Cue] = [.none, .none, .shakeSlot, .shakeSlot, .none, .none, .flashBudget,
                                                  .none]
        #expect(cues == expectedCues)
        // Eight of the nine refusal reasons appear, each exactly once; lockedSlot never (plan row 8), it is shown on
        // r03-g21-locked.
        var seenReasons: Int = 0
        for reason in Reason.allCases {
            var seen: Int = 0
            for found in kinds where found == reason.rawValue { seen += 1 }
            if reason == .lockedSlot {
                #expect(seen == 0, "lockedSlot is not in the list")
            } else {
                #expect(seen == 1, "\(reason) once")
                seenReasons += 1
            }
        }
        #expect(seenReasons == 8)
        #expect(Reason.allCases.count == 9)
        #expect(play.outcome == .solved)
    }

    @Test func lockedSlotIsRefusedOnLocked() {
        guard let level = ReplayLevels.locked() else { return }
        #expect(level.locked.contains(1))
        var play: Play = Play(level: level)
        let before: String = play.fingerprint
        let refused: Action = .setGust(slot: "s1", flower: "f0", tick: 0)
        let result: Result<Play.Outcome, ActionRejected> = play.apply(refused)
        if case .failure(let rejection) = result {
            #expect(rejection.reason == .lockedSlot)
            #expect(rejection.cue == .lockSlot)
        } else {
            Issue.record("setGust s1 f0 on locked must be refused, got \(result)")
        }
        #expect(play.fingerprint == before, "the fingerprint is unchanged")
        #expect(play.gusts == level.startGusts)
        #expect(play.edits == 0)
        #expect(play.tick == nil, "a refusal takes no tick")
        #expect(Replay.digest(level, actions: [refused]) == FingerprintChain.digest([before, before]))
    }

    /// The digest pin through the non-failing RECORD helper (tasks.md RECORD rule; model
    /// `WavefrontWeaverCurriculumTests.digestIsPinned`): prints `PROBE replay-digest <hex>` and the model's line,
    /// asserts 64 lowercase hex characters, and compares with the pin whenever the pin holds a digest.
    @Test func replayDigestIsPinned() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let digest: String = Replay.digest(small, actions: BloomReplayScript.actions)
        print("PROBE replay-digest \(digest)")
        // MODEL: replay.py "replay-digest" (spec §Model predictions; printed, not asserted).
        print("PROBE replay-digest-model \(Self.modelReplayDigest)")
        #expect(digest.count == 64)
        var lowerHex: Bool = true
        for scalar in digest.unicodeScalars where !"0123456789abcdef".unicodeScalars.contains(scalar) {
            lowerHex = false
        }
        #expect(lowerHex, "64 lowercase hex characters")
        #expect(digest == Replay.digest(small, actions: BloomReplayScript.actions), "the same list, same digest")
        if Self.pinnedReplayDigest != "RECORD" {
            #expect(digest == Self.pinnedReplayDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = BloomReplayScript.actions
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
        // the last tick); every accepted action here changes the loop, the edits or the outcome.
        for k in 1...22 {
            if Self.refusedActions.contains(k) {
                #expect(lines[k] == lines[k - 1], "action \(k) refused")
            } else {
                #expect(lines[k] != lines[k - 1], "action \(k) accepted")
            }
        }
        #expect(lines[15] == lines[12], "undo restores the snapshot after action 12")
        #expect(lines[16] == lines[13], "redo restores the snapshot after action 13")
        #expect(lines[18] == lines[15], "undo after the failed commit restores the target")
        #expect(lines[19] == lines[0], "restart returns to the start fingerprint")
        #expect(lines[20] == lines[18], "undo of the restart")
        #expect(lines[10] != lines[12], "same loop, more edits spent")
        // The empty list hashes the start fingerprint alone (model c72331ba…, printed, not asserted).
        let empty: String = Replay.digest(small, actions: [])
        print("PhaseGardenReplayTests empty-list digest \(empty) (model c72331ba…)")
        #expect(empty == FingerprintChain.digest([Play(level: small).fingerprint]))
        #expect(empty == FingerprintChain.digest([lines[0]]))
        #expect(empty != value)
    }

    @Test func digestChangesWithActionFive() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = BloomReplayScript.actions
        guard actions.count == 22 else {
            Issue.record("the list has 22 actions")
            return
        }
        let digest: String = Replay.digest(small, actions: actions)
        let changedActions: [Action] = BloomReplayScript.actionFiveF2()
        #expect(changedActions.count == 22)
        #expect(changedActions[4] == Action.setGust(slot: "s1", flower: "f2", tick: 1))
        let changed: String = Replay.digest(small, actions: changedActions)
        // Plain inequality, never a pin; the model gives 8af9bbfa… (spec §Model predictions).
        print("PhaseGardenReplayTests action5-f2 digest \(changed) (model 8af9bbfa…)")
        #expect(changed.count == 64)
        #expect(changed != digest)
        let original: [String] = Self.fingerprints(small, actions: actions)
        let lines: [String] = Self.fingerprints(small, actions: changedActions)
        #expect(lines[4] == original[4], "the lines before action 5 agree")
        #expect(lines[5] != original[5], "action 5 sets s1 to f2 instead of f1")
        var play: Play = Play(level: small)
        for index in 0..<5 { _ = play.apply(changedActions[index]) }
        #expect(play.gusts.line == "030101")
        #expect(play.edits == 1)
    }

    // MARK: - Shared pipeline (T-R03G2102-013, FR-R03G2102-012, SC-R03G2102-007)

    @Test func certifyAgreesWithWitnesses() {
        let levels: [Level?] = [ReplayLevels.cxCascade(), ReplayLevels.sf(1), ReplayLevels.sf(10), ReplayLevels.sf(12)]
        let explored: [Int] = [9, 7, 4, 7]
        let shortest: [Int] = [2, 1, 1, 1]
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
                    rulesID: rules.rulesID, start: level.startGusts, solution: found.moves, uniqueness: .goal,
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
        #expect(certified == 4)
    }

    @Test func pipelinePartsCarryMovesCountAndWork() {
        var checked: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            let parts: (solution: [GustEdit], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.changedEntries, "\(level.id): shortest is the changed entries")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked == 19)
        guard let small = ReplayLevels.fxSmall() else { return }
        if let found = Self.witness(small) {
            let parts: (solution: [GustEdit], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            let expected: [GustEdit] = [Self.edit(1, 2), Self.edit(3, 2), Self.edit(5, 2)]
            #expect(parts.solution == expected)
            #expect(parts.shortest == 3)
            #expect(parts.explored == 5_033)
        } else {
            Issue.record("fx-small is solvable")
        }
    }
}
