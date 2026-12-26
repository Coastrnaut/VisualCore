// TimeLockLabyrinthReplayTests — feature R03-G20-02 T-R03G2002-012 and T-R03G2002-014 (agent D) (User Stories 3, 4
// and 5; FR-R03G2002-008, 009, 010, 012; SC-R03G2002-004 … 008; spec §Model predictions and §Counterexamples; plan
// §Reasons that cannot fire rows 6, 8 and 9; contracts/solver.md). The public checks of Time-Lock Labyrinth's solver
// output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the 31 levels (`LabyrinthSolverFixtures.smallLevels()`) is accepted by
//   `verifyCertificate`, which returns the model's count (`LabyrinthSolverFixtures.rows()`) and the plain count
//   (`LabyrinthSolverFixtures.plainCount`); cx-swap and cx-hold prove 0 (1 and 4 entries), trio 16 (46 entries),
//   fx-small 4 (3,076 entries), the unsolvable locked-gate levels sf-03 and sf-06 prove 0. Tampered fx-small
//   certificates are refused: entry 5 removed → gap(entry: 5); entry 3 relabelled a solution → notSolved(entry: 3);
//   solution 41 relabelled a dead end of constraint 1 → notViolated(entry: 41); entry 0 relabelled constraint 1 →
//   notViolated(entry: 0); entry 1 relabelled a solution → `.size`; 13 domain sizes → `.size` before any entry.
// - Contrast commit: every witness's contrast reason is `physicalJudge` of the toggled target, never `escaped` or
//   `impossible` (plan row 6); with witness toggles + 1 ≤ budget on an unflagged level, the witness actions without
//   the commit, the contrast as one toggle and a commit give exactly `failedCommit(reason)` (fx-small
//   `failedCommit:caught:6:0`).
// - Witness checks: `actions(for:in:)` gives toggle i at tick i + 1 with id `g<k>`, then the commit; every witness's
//   list has n + 1 entries (plan row 9). `verify` is true for every witness within its budget on an unflagged level
//   (tight included); false for a dropped toggle, a target one toggle off, fx-b2 (the third toggle refused
//   `budgetExhausted`) and cx-flag (the commit ends `impossible`, though `PuzzleReplay.replayed` reaches its target).
// - Replay digest: the spec's 21-action list on r03-g20-fx-small (7 of the 8 refusal reasons, each once, no
//   `lockedGate`, plan row 8) equals the spec table action by action; the digest equals the pinned
//   ``TimeLockLabyrinthReplayTests/pinnedReplayDigest`` (equal to the model's) and `FingerprintChain.digest` of the
//   22 fingerprints collected here; action 5 with slot 2 changes it (plain `!=`, printed, never pinned); the empty
//   list hashes the start fingerprint alone; `lockedGate` on r03-g20-locked leaves the fingerprint as it was.
// - Shared pipeline: `PuzzleValidator.certify` (uniqueness `.goal`, maxLength the level budget) gives `valid`, shortest
//   equal to the toggle count and one solved state on cx-after and sf-17 … sf-20; `pipelineParts` gives (moves, move
//   count, work), fx-small (g0 s3, g1 s0, g2 s2), 3, 6,151.
//
// Pinning (tasks.md RECORD rule): while `pinnedReplayDigest` read "RECORD" the digest test printed
// `PROBE replay-digest <hex>` and passed (never `LabyrinthFixtures.checkPin`, which records an issue on "RECORD");
// `host-core` and `host-core-r2` printed the same value, equal to the model's, the lead wrote it in, and the test now
// compares it on every run (`host-core-r3` onward).
//
// No level and no plain enumeration is defined here: the R03-G20-01 levels are `LabyrinthFixtures`', the data-only
// levels, the seeded levels, the model table and the plain count are the solver suite's (`LabyrinthSolverFixtures`,
// written in parallel by agent C per contracts/solver.md §Tests). Every fixture call is wrapped in a do-catch that
// records an issue (``ReplayLevels``). Explicit types, plain loops, no nested closure literals, no random source, no
// clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

/// The 21-action replay list of spec §Model predictions on r03-g20-fx-small, shared by the replay digest test and the
/// probe suite (`LabyrinthSolverProbeTests`). Deterministic literal data; cost O(21) to build.
enum LabyrinthReplayScript {
    /// The rows of the list as (kind, gate id, slot, tick); id and slot are used only by toggles.
    static let table: [(kind: String, id: String, slot: Int, tick: Int)] = [
        ("undo", "", 0, 0), ("redo", "", 0, 0), ("toggle", "g3", 0, 1), ("toggle", "g0", 4, 1),
        ("toggle", "g0", 3, 1), ("toggle", "g1", 0, 1), ("commit", "", 0, 2), ("toggle", "g1", 0, 3),
        ("toggle", "g2", 2, 4), ("toggle", "g0", 0, 5), ("toggle", "g0", 0, 6), ("toggle", "g0", 0, 7),
        ("toggle", "g0", 0, 8), ("undo", "", 0, 9), ("redo", "", 0, 10), ("commit", "", 0, 11), ("undo", "", 0, 12),
        ("restart", "", 0, 13), ("undo", "", 0, 14), ("commit", "", 0, 15), ("toggle", "g0", 0, 16),
    ]

    /// The 21 actions of ``table``, built in a loop, in list order.
    static let actions: [TimeLockLabyrinthAction] = build()

    /// The actions of ``table``. Deterministic; cost O(21).
    static func build() -> [TimeLockLabyrinthAction] {
        var result: [TimeLockLabyrinthAction] = []
        for row in table {
            switch row.kind {
            case "toggle": result.append(.toggle(gate: row.id, slot: row.slot, tick: row.tick))
            case "undo": result.append(.undo(tick: row.tick))
            case "redo": result.append(.redo(tick: row.tick))
            case "restart": result.append(.restart(tick: row.tick))
            default: result.append(.commit(tick: row.tick))
            }
        }
        return result
    }

    /// ``actions`` with action 5 (index 4) holding g0 in slot 2 instead of 3. Deterministic; cost O(21).
    static func actionFiveSlotTwo() -> [TimeLockLabyrinthAction] {
        var changed: [TimeLockLabyrinthAction] = actions
        if changed.count > 4 { changed[4] = .toggle(gate: "g0", slot: 2, tick: 1) }
        return changed
    }
}

/// The fixtures used here, each loaded inside `do { … } catch { Issue.record(…) }`; the only place that names
/// `LabyrinthSolverFixtures` and `LabyrinthFixtures` levels.
private enum ReplayLevels {
    typealias Level = TimeLockLabyrinthLevel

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
            return try LabyrinthSolverFixtures.smallLevels()
        } catch {
            Issue.record("smallLevels: \(error)")
            return []
        }
    }

    /// The model rows of ``small()``, by level id.
    static func rows() -> [String: LabyrinthModelRow] {
        var result: [String: LabyrinthModelRow] = [:]
        for row in LabyrinthSolverFixtures.rows() { result[row.id] = row }
        return result
    }

    static func fxSmall() -> Level? { loaded("fx-small") { try LabyrinthFixtures.fxSmall() } }
    static func cxSwap() -> Level? { loaded("cx-swap") { try LabyrinthFixtures.cxSwap() } }
    static func cxHold() -> Level? { loaded("cx-hold") { try LabyrinthFixtures.cxHold() } }
    static func cxAfter() -> Level? { loaded("cx-after") { try LabyrinthFixtures.cxAfter() } }
    static func locked() -> Level? { loaded("locked") { try LabyrinthFixtures.locked() } }
    static func trio() -> Level? { loaded("trio") { try LabyrinthFixtures.trio() } }
    static func tight() -> Level? { loaded("tight") { try LabyrinthFixtures.tight() } }
    static func cxFlag() -> Level? { loaded("cx-flag") { try LabyrinthSolverFixtures.cxFlag() } }
    static func fxB2() -> Level? { loaded("fx-b2") { try LabyrinthSolverFixtures.fxB2() } }
    static func sf(_ n: Int) -> Level? { loaded("sf-\(n)") { try LabyrinthSolverFixtures.sf(n) } }
}

@Suite struct TimeLockLabyrinthReplayTests {
    typealias Level = TimeLockLabyrinthLevel
    typealias Run = TimeLockLabyrinthRun
    typealias Puzzle = TimeLockLabyrinthPuzzle
    typealias Play = TimeLockLabyrinthPlay
    typealias Action = TimeLockLabyrinthAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = TimeLockLabyrinthReplay
    typealias Solver = TimeLockLabyrinthSolver
    typealias F = LabyrinthFixtures

    /// The pinned digest of ``LabyrinthReplayScript/actions`` on r03-g20-fx-small: the value of two agreeing exit-0
    /// host runs (`host-core`, `host-core-r2`; tasks.md RECORD rule), equal to the model's value (spec §Model
    /// predictions), compared on every run.
    static let pinnedReplayDigest: String = "892356c3cfcb8897762c83db004baa726c68bc3fdadb3344e01d8d4b1bcd4c4b"

    // MARK: - Helpers

    /// The solver's result at the default budget from the level's start, its witness (solved or trivial, else nil)
    /// and its certificate (of the witness or of an unsolvable result); all nil after an issue.
    static func outcome(_ level: Level) -> (result: LabyrinthSolverResult?, witness: LabyrinthWitness?,
                                            certificate: ProductRefutation?) {
        let result: LabyrinthSolverResult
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
    static func witness(_ level: Level) -> LabyrinthWitness? {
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

    /// `witness` with its target and toggles replaced (changed entries = toggle count), every other field kept.
    static func rebuilt(_ witness: LabyrinthWitness, target: LabyrinthPatterns,
                        moves: [LabyrinthToggle]) -> LabyrinthWitness {
        LabyrinthWitness(target: target, moves: moves, changedEntries: moves.count,
                         solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                         certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: LabyrinthPatterns, moves: [LabyrinthToggle]) -> LabyrinthWitness {
        LabyrinthWitness(target: target, moves: moves, changedEntries: moves.count, solutionCount: 1, work: 1,
                         contrast: nil, certificate: nil, contradictsFlag: false)
    }

    /// The toggle of gate `gate` in slot `slot`.
    static func toggle(_ gate: Int, _ slot: Int) -> LabyrinthToggle {
        LabyrinthToggle(gate: gate, slot: slot)
    }

    /// The model's text of a toggle: "g<k> s<slot>".
    static func text(_ move: LabyrinthToggle) -> String {
        "g\(move.gate) s\(move.slot)"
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

    /// The witness actions without their commit, then `extra` as one toggle on tick n + 1 and a commit on n + 2,
    /// played on a fresh play of `level`; returns the play, the refusal reasons in order and whether `extra` had an id.
    static func playWithContrast(_ level: Level, _ found: LabyrinthWitness,
                                 _ extra: LabyrinthToggle) -> (play: Play, refused: [Reason], named: Bool) {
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

    // MARK: - Certificates (T-R03G2002-012, SC-R03G2002-004)

    @Test func certificatesProveTheModelAndPlainCounts() {
        let rows: [String: LabyrinthModelRow] = ReplayLevels.rows()
        var checked: Int = 0
        var unsolvable: Int = 0
        for level in ReplayLevels.small() {
            let found: (result: LabyrinthSolverResult?, witness: LabyrinthWitness?, certificate: ProductRefutation?) =
                Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate, got \(String(describing: found.result))")
                continue
            }
            guard let proven = Self.proven(level, certificate) else { continue }
            #expect(certificate.domainSizes == Run.domainSizes(level), "\(level.id): domain sizes")
            #expect(certificate.solutions.count == proven, "\(level.id): listed solutions")
            #expect(proven == LabyrinthSolverFixtures.plainCount(level), "\(level.id): the plain count")
            if let row = rows[level.id] {
                #expect(proven == row.solutions, "\(level.id): the model's count")
                #expect(certificate.entries.count == row.entries, "\(level.id): the model's entries")
                if let split = row.deadEnds {
                    #expect(Self.deadEndSplit(certificate) == split, "\(level.id): dead ends by constraint")
                }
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
        // Unsolvable: cx-swap, cx-hold, sf-02, sf-03, sf-06, sf-11.
        #expect(checked == 31)
        #expect(unsolvable == 6)
    }

    @Test func namedCertificates() {
        // cx-swap and cx-hold (both certifiedImpossible): unsolvable, proven 0 from 1 and 4 entries (spec
        // §Counterexamples 2: the flags are honest).
        let flagged: [Level?] = [ReplayLevels.cxSwap(), ReplayLevels.cxHold()]
        let entries: [Int] = [1, 4]
        let works: [Int] = [1, 7]
        var honest: Int = 0
        for index in 0..<flagged.count {
            guard let level = flagged[index] else { continue }
            let found: (result: LabyrinthSolverResult?, witness: LabyrinthWitness?, certificate: ProductRefutation?) =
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
        // cx-swap's one entry is the root, a dead end of constraint 1.
        if let swap = ReplayLevels.cxSwap(), let certificate = Self.certificate(swap) {
            let root: [RefutationEntry] = [.deadEnd(prefix: [], constraint: 1)]
            #expect(certificate.entries == root, "cx-swap: the root is a dead end of constraint 1")
        }
        // trio: 16 escaping pattern sets from 46 entries; fx-small: 4 from 3,076.
        let named: [Level?] = [ReplayLevels.trio(), ReplayLevels.fxSmall()]
        let namedCounts: [Int] = [16, 4]
        let namedEntries: [Int] = [46, 3_076]
        for index in 0..<named.count {
            guard let level = named[index] else { continue }
            guard let certificate = Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            #expect(certificate.entries.count == namedEntries[index], "\(level.id): entries")
            #expect(Self.proven(level, certificate) == namedCounts[index], "\(level.id): proven count")
        }
        // The unsolvable locked-gate levels sf-03 and sf-06 (16 entries each) prove 0.
        let lockedUnsolvable: [Int] = [3, 6]
        for n in lockedUnsolvable {
            guard let level = ReplayLevels.sf(n) else { continue }
            #expect(!level.locked.isEmpty, "\(level.id): a locked gate")
            let found: (result: LabyrinthSolverResult?, witness: LabyrinthWitness?, certificate: ProductRefutation?) =
                Self.outcome(level)
            guard case .unsolvable(let work, let certificate?)? = found.result else {
                Issue.record("\(level.id) must be unsolvable with a certificate: \(String(describing: found.result))")
                continue
            }
            #expect(work == 31, "\(level.id): work")
            #expect(certificate.entries.count == 16, "\(level.id): entries")
            #expect(Self.proven(level, certificate) == 0, "\(level.id) proves 0")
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
        #expect(certificate.entries.count == 3_076)
        let split: [Int] = [19, 3_053]
        #expect(Self.deadEndSplit(certificate) == split, "fx-small: dead ends by constraint")
        #expect(Self.proven(small, certificate) == 4)
        guard certificate.entries.count > 50 else { return }
        let original: [RefutationEntry] = certificate.entries
        // Entry 0: dead end g0 0000 by constraint 0; entry 1: g0 0001, g1 0000 by constraint 0; entry 3: the full
        // vector g0 0001, g1 0010, g2 0000 by constraint 1; the solutions are entries 41, 42, 49 and 50.
        let zero: [Int] = [0, 0, 0, 0]
        #expect(original[0] == RefutationEntry.deadEnd(prefix: zero, constraint: 0), "entry 0")
        let one: [Int] = [0, 0, 0, 1, 0, 0, 0, 0]
        #expect(original[1] == RefutationEntry.deadEnd(prefix: one, constraint: 0), "entry 1")
        let three: [Int] = [0, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0]
        #expect(original[3] == RefutationEntry.deadEnd(prefix: three, constraint: 1), "entry 3")
        var solutionIndices: [Int] = []
        for index in 0..<original.count {
            if case .solution = original[index] { solutionIndices.append(index) }
        }
        #expect(solutionIndices == [41, 42, 49, 50], "the solution entries")
        guard case .solution(let solution41) = original[41] else {
            Issue.record("entry 41 is a solution")
            return
        }
        // Entry 5 removed.
        var dropped: [RefutationEntry] = original
        dropped.remove(at: 5)
        let gap: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: dropped))
        #expect(gap == RefutationError.gap(entry: 5), "entry 5 removed")
        #expect(gap?.reasonCode == "vc.refutation.gap")
        // Entry 3 (a full-vector dead end) relabelled a solution: it does not escape.
        var asSolution: [RefutationEntry] = original
        asSolution[3] = .solution(three)
        #expect(Self.differingEntries(original, asSolution) == [3])
        let notSolved: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                entries: asSolution))
        #expect(notSolved == RefutationError.notSolved(entry: 3), "dead end 3 as a solution")
        #expect(notSolved?.reasonCode == "vc.refutation.notSolved")
        // Solution 41 relabelled a dead end of constraint 1.
        var asDeadEnd: [RefutationEntry] = original
        asDeadEnd[41] = .deadEnd(prefix: solution41, constraint: 1)
        #expect(Self.differingEntries(original, asDeadEnd) == [41])
        let notViolated41: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                    entries: asDeadEnd))
        #expect(notViolated41 == RefutationError.notViolated(entry: 41), "solution 41 as a dead end")
        #expect(notViolated41?.reasonCode == "vc.refutation.notViolated")
        // Entry 0 relabelled constraint 1 (g0 0000 alone makes no contact).
        var relabelled: [RefutationEntry] = original
        relabelled[0] = .deadEnd(prefix: zero, constraint: 1)
        #expect(Self.differingEntries(original, relabelled) == [0])
        let notViolated0: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                   entries: relabelled))
        #expect(notViolated0 == RefutationError.notViolated(entry: 0), "entry 0 as constraint 1")
        // Entry 1 (a prefix of 8 entries) relabelled a solution: the size pass refuses it before any judgement.
        var shortSolution: [RefutationEntry] = original
        shortSolution[1] = .solution(one)
        #expect(Self.differingEntries(original, shortSolution) == [1])
        let shortError: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes,
                                                                                 entries: shortSolution))
        if case .size? = shortError {} else {
            Issue.record("entry 1 as a solution: expected a size refusal, got \(String(describing: shortError))")
        }
        #expect(shortError?.reasonCode == "vc.refutation.size")
        // Domain sizes one entry longer (13 sizes, as the model's cx.py): `.size` naming both lists, before any entry.
        let longer: [Int] = Array(repeating: 2, count: 13)
        let changed: ProductRefutation = ProductRefutation(domainSizes: longer, entries: original)
        let sizeError: RefutationError? = Self.refusal(small, changed)
        if case .size(let detail)? = sizeError {
            #expect(detail.contains("differ"), "13 sizes: the size check of the level")
            #expect(detail.contains("\(longer)") && detail.contains("\(sizes)"), "both size lists named")
        } else {
            Issue.record("13 sizes: expected a size refusal, got \(String(describing: sizeError))")
        }
        #expect(sizeError?.reasonCode == "vc.refutation.size")
        // An empty certificate of the right sizes is refused (`incomplete`), never counted as 0.
        let empty: RefutationError? = Self.refusal(small, ProductRefutation(domainSizes: sizes, entries: []))
        #expect(empty == RefutationError.incomplete)
    }

    // MARK: - Contrast commit (T-R03G2002-012, SC-R03G2002-005, plan row 6)

    @Test func contrastCommitGivesTheContrastReason() {
        let rows: [String: LabyrinthModelRow] = ReplayLevels.rows()
        var contrasts: Int = 0
        var failed: Int = 0
        var others: Int = 0
        var failedIDs: [String] = []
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
            let judged: LabyrinthJudgement = Run.physicalJudge(level, moved)
            #expect(judged == contrast.reason, "\(level.id): the reason is the physical judgement")
            switch contrast.reason {
            case .escaped, .impossible: Issue.record("\(level.id): contrast reason \(contrast.reason)")
            case .caught, .stranded: break
            }
            if let row = rows[level.id] {
                let shown: String = Self.text(contrast.move) + " " + contrast.reason.canonicalText
                #expect(row.contrast == shown, "\(level.id): the model's contrast")
            }
            contrasts += 1
            let played: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(level, found,
                                                                                            contrast.move)
            #expect(played.named, "\(level.id): the contrast has a gate id")
            if found.moveCount + 1 <= level.budget && !level.certifiedImpossible {
                #expect(played.refused.isEmpty, "\(level.id): every action accepted")
                #expect(played.play.outcome == .failedCommit(contrast.reason), "\(level.id): failed commit")
                failed += 1
                failedIDs.append(level.id)
            } else {
                others += 1
                if level.certifiedImpossible {
                    #expect(played.play.outcome == .impossible, "\(level.id): a flagged level commits impossible")
                } else {
                    #expect(played.refused.contains(.budgetExhausted), "\(level.id): the toggle past the budget")
                }
            }
        }
        // 25 witnesses (spec §Model predictions: every solvable row has a contrast). Room for the contrast on an
        // unflagged level (toggles + 1 ≤ budget, from the table's toggles and budgets): fx-small, cx-after, solo,
        // pair, locked, trio and sf-01, 04, 07, 08, 09, 10, 12, 15, 16, 17, 18, 20; no room or flagged: tight,
        // cx-flag, fx-b2, sf-05, 13, 14, 19.
        #expect(contrasts == 25)
        #expect(failed == 18)
        #expect(others == 7)
        let named: [String] = ["r03-g20-fx-small", "r03-g20-cx-after", "r03-g20-solo", "r03-g20-pair",
                               "r03-g20-locked", "r03-g20-trio"]
        for id in named {
            #expect(failedIDs.contains(id), "\(id): the contrast commit fails with its reason")
        }
    }

    @Test func fxSmallContrastCommit() {
        guard let small = ReplayLevels.fxSmall() else { return }
        guard let found = Self.witness(small), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(contrast.move == Self.toggle(0, 0), "fx-small g0 s0")
        let reason: LabyrinthJudgement = .caught(tick: 6, sentinel: 0)
        #expect(contrast.reason == reason)
        let played: (play: Play, refused: [Reason], named: Bool) = Self.playWithContrast(small, found, contrast.move)
        #expect(played.refused.isEmpty)
        #expect(played.play.outcome == .failedCommit(reason))
        #expect(played.play.outcome.canonicalText == "failedCommit:caught:6:0")
        #expect(played.play.edits == 4)
        #expect(played.play.patterns.line == "1001|1000|0010")
    }

    // MARK: - Witness checks (T-R03G2002-012, FR-R03G2002-009, plan row 9)

    @Test func actionListIsAsStated() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let moves: [LabyrinthToggle] = [Self.toggle(0, 3), Self.toggle(1, 0), Self.toggle(2, 2)]
        let expected: [Action] = [
            .toggle(gate: "g0", slot: 3, tick: 1), .toggle(gate: "g1", slot: 0, tick: 2),
            .toggle(gate: "g2", slot: 2, tick: 3), .commit(tick: 4),
        ]
        let target: LabyrinthPatterns = F.patterns("0001|1000|0010")
        let hand: LabyrinthWitness = Self.handWitness(target: target, moves: moves)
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
        // No toggles: only a commit, of a start that does not escape.
        let empty: LabyrinthWitness = Self.handWitness(target: small.startPatterns, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: empty, in: small) == commitOnly)
        #expect(!Replay.verify(small, witness: empty))
        // A toggle of no gate (3, or −1), alone or after valid ones: no id, so no list and no verify.
        let strays: [LabyrinthToggle] = [Self.toggle(3, 0), Self.toggle(-1, 0)]
        for stray in strays {
            #expect(Replay.action(stray, in: small, tick: 1) == nil, "gate \(stray.gate) has no id")
            let alone: LabyrinthWitness = Self.handWitness(target: small.startPatterns, moves: [stray])
            #expect(Replay.actions(for: alone, in: small).isEmpty)
            #expect(!Replay.verify(small, witness: alone))
            var tail: [LabyrinthToggle] = moves
            tail.append(stray)
            #expect(Replay.actions(for: Self.handWitness(target: target, moves: tail), in: small).isEmpty)
        }
        // A move count that differs from the changed entries is refused.
        let miscounted: LabyrinthWitness = LabyrinthWitness(
            target: target, moves: moves, changedEntries: 4, solutionCount: 4, work: 1, contrast: nil,
            certificate: nil, contradictsFlag: false)
        #expect(!Replay.verify(small, witness: miscounted), "move count 3, changed entries 4")
    }

    @Test func everyWitnessListsItsActionsAndVerifiesWithinBudget() {
        let rows: [String: LabyrinthModelRow] = ReplayLevels.rows()
        var witnesses: Int = 0
        var verified: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            witnesses += 1
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let puzzle: Puzzle = Puzzle(level: level)
            let reached: LabyrinthPatterns? = PuzzleReplay.replayed(puzzle, moves: found.moves,
                                                                    from: level.startPatterns)
            #expect(reached == found.target, "\(level.id): the toggles reach the target")
            #expect(puzzle.isBoard(found.target), "\(level.id): the target is a board")
            #expect(puzzle.isSolved(found.target), "\(level.id): the target escapes")
            #expect(found.contradictsFlag == level.certifiedImpossible, "\(level.id): the flag contradiction")
            #expect(found.moveCount == found.changedEntries, "\(level.id): move count")
            // Plan row 9: every witness gate has an id, so the list has n + 1 entries, toggle i at tick i + 1.
            let listed: [Action] = Replay.actions(for: found, in: level)
            #expect(listed.count == found.moves.count + 1, "\(level.id): n + 1 actions")
            for index in 0..<min(listed.count, found.moves.count) {
                let move: LabyrinthToggle = found.moves[index]
                #expect(!level.locked.contains(move.gate), "\(level.id): no witness toggle of a locked gate")
                let want: Action = .toggle(gate: "g\(move.gate)", slot: move.slot, tick: index + 1)
                #expect(listed[index] == want, "\(level.id): action \(index + 1)")
            }
            #expect(listed.last == Action.commit(tick: found.moves.count + 1), "\(level.id): the commit")
            if let row = rows[level.id] {
                var shown: [String] = []
                for move in found.moves { shown.append(Self.text(move)) }
                #expect(shown == row.toggles, "\(level.id): the model's toggles")
            }
        }
        // 25 witnesses: all but fx-b2 (3 > 2) and cx-flag (flagged) verify; tight (1 ≤ 1) verifies.
        #expect(witnesses == 25)
        #expect(verified == 23)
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
            var dropped: [LabyrinthToggle] = found.moves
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
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() {
        // fx-b2: fx-small's data with budget 2; the third toggle is refused `budgetExhausted`.
        guard let short = ReplayLevels.fxB2() else { return }
        guard let found = Self.witness(short) else {
            Issue.record("fx-b2 is solvable")
            return
        }
        #expect(short.budget == 2)
        let expected: [LabyrinthToggle] = [Self.toggle(0, 3), Self.toggle(1, 0), Self.toggle(2, 2)]
        #expect(found.moves == expected, "as fx-small")
        #expect(!found.contradictsFlag)
        #expect(!Replay.verify(short, witness: found), "over budget")
        let reached: LabyrinthPatterns? = PuzzleReplay.replayed(Puzzle(level: short), moves: found.moves,
                                                                from: short.startPatterns)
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
        #expect(refusedAt == [2], "toggle 3 is refused")
        #expect(play.edits == 2)
        #expect(play.outcome != .solved, "not solved")
    }

    @Test func flaggedLevelDoesNotVerify() {
        // cx-after verifies; cx-flag (counterexample 2, cx-after's data flagged) does not, though it escapes.
        guard let after = ReplayLevels.cxAfter(), let flagged = ReplayLevels.cxFlag() else { return }
        let moves: [LabyrinthToggle] = [Self.toggle(0, 2)]
        let target: LabyrinthPatterns = F.patterns("001")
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
        #expect(found.moves == moves, "g0 s2")
        #expect(found.target == target)
        #expect(Run.physicalJudge(flagged, target) == LabyrinthJudgement.escaped(tick: 7))
        #expect(found.moveCount <= flagged.budget)
        #expect(!Replay.verify(flagged, witness: found))
        let reached: LabyrinthPatterns? = PuzzleReplay.replayed(Puzzle(level: flagged), moves: found.moves,
                                                                from: flagged.startPatterns)
        #expect(reached == found.target, "PuzzleReplay.replayed still reaches the target")
        var play: Play = Play(level: flagged)
        var refused: Int = 0
        for action in Replay.actions(for: found, in: flagged) {
            if case .failure = play.apply(action) { refused += 1 }
        }
        #expect(refused == 0)
        #expect(play.outcome == .impossible)
        #expect(play.patterns == found.target)
    }

    // MARK: - Replay digest (T-R03G2002-014, FR-R03G2002-010, SC-R03G2002-006, plan row 8)

    /// After each action: the refusal reason's raw value, or `accepted`.
    static let expectedKinds: [String] = [
        "nothingToUndo", "nothingToRedo", "unknownGate", "badSlot", "accepted", "staleTick", "accepted",
        "accepted", "accepted", "accepted", "accepted", "accepted", "budgetExhausted", "accepted", "accepted",
        "accepted", "accepted", "accepted", "accepted", "accepted", "levelEnded",
    ]
    /// After each action: the patterns line.
    static let expectedLines: [String] = [
        "0000|0000|0000", "0000|0000|0000", "0000|0000|0000", "0000|0000|0000", "0001|0000|0000", "0001|0000|0000",
        "0001|0000|0000", "0001|1000|0000", "0001|1000|0010", "1001|1000|0010", "0001|1000|0010", "1001|1000|0010",
        "1001|1000|0010", "0001|1000|0010", "1001|1000|0010", "1001|1000|0010", "0001|1000|0010", "0000|0000|0000",
        "0001|1000|0010", "0001|1000|0010", "0001|1000|0010",
    ]
    /// After each action: the edits spent.
    static let expectedEdits: [Int] = [0, 0, 0, 0, 1, 1, 1, 2, 3, 4, 5, 6, 6, 5, 6, 6, 5, 0, 5, 5, 5]
    /// After each action: the outcome's canonical text.
    static let expectedOutcomes: [String] = [
        "open", "open", "open", "open", "open", "open", "failedCommit:stranded", "open", "open", "open", "open",
        "open", "open", "open", "open", "failedCommit:caught:6:0", "open", "open", "open", "solved", "solved",
    ]
    /// The actions of the list (1-based) that are refused, so their fingerprint repeats the one before.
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
        let actions: [Action] = LabyrinthReplayScript.actions
        #expect(actions.count == 21)
        #expect(Self.expectedKinds.count == 21)
        #expect(Self.expectedLines.count == 21)
        #expect(Self.expectedEdits.count == 21)
        #expect(Self.expectedOutcomes.count == 21)
        guard actions.count == 21, Self.expectedKinds.count == 21, Self.expectedLines.count == 21,
              Self.expectedEdits.count == 21, Self.expectedOutcomes.count == 21 else { return }
        #expect(small.budget == 6)
        #expect(small.locked.isEmpty, "fx-small locks no gate")
        #expect(small.startPatterns.line == "0000|0000|0000")
        var play: Play = Play(level: small)
        var kinds: [String] = []
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            kinds.append(Self.kind(result))
            #expect(Self.kind(result) == Self.expectedKinds[index], "kind of action \(index + 1)")
            #expect(play.patterns.line == Self.expectedLines[index], "patterns after action \(index + 1)")
            #expect(play.edits == Self.expectedEdits[index], "edits after action \(index + 1)")
            #expect(play.outcome.canonicalText == Self.expectedOutcomes[index], "outcome after action \(index + 1)")
            if index == 8 {
                #expect(play.patterns == F.patterns("0001|1000|0010"), "the witness target after action 9")
                #expect(Run.physicalJudge(small, play.patterns) == LabyrinthJudgement.escaped(tick: 15))
            }
        }
        #expect(kinds == Self.expectedKinds)
        // Seven of the eight refusal reasons appear, each exactly once; lockedGate never (plan row 8), it is shown on
        // r03-g20-locked.
        var seenReasons: Int = 0
        for reason in Reason.allCases {
            var seen: Int = 0
            for found in kinds where found == reason.rawValue { seen += 1 }
            if reason == .lockedGate {
                #expect(seen == 0, "lockedGate is not in the list")
            } else {
                #expect(seen == 1, "\(reason) once")
                seenReasons += 1
            }
        }
        #expect(seenReasons == 7)
        #expect(Reason.allCases.count == 8)
        #expect(play.outcome == .solved)
    }

    @Test func lockedGateIsRefusedOnLocked() {
        guard let level = ReplayLevels.locked() else { return }
        #expect(level.locked == [1])
        var play: Play = Play(level: level)
        let before: String = play.fingerprint
        let refused: Action = .toggle(gate: "g1", slot: 0, tick: 0)
        let result: Result<Play.Outcome, ActionRejected> = play.apply(refused)
        if case .failure(let rejection) = result {
            #expect(rejection.reason == .lockedGate)
            #expect(rejection.cue == .lockGate)
        } else {
            Issue.record("toggle g1 slot 0 on locked must be refused, got \(result)")
        }
        #expect(play.fingerprint == before, "the fingerprint is unchanged")
        #expect(play.patterns == level.startPatterns)
        #expect(play.edits == 0)
        #expect(play.tick == nil, "a refusal takes no tick")
        #expect(Replay.digest(level, actions: [refused]) == FingerprintChain.digest([before, before]))
    }

    /// The digest pin through the non-failing RECORD helper (tasks.md RECORD rule; model
    /// `WavefrontWeaverCurriculumTests.digestIsPinned`): prints `PROBE replay-digest <hex>` and the model's line,
    /// asserts 64 lowercase hex characters, and compares with the pin (skipped only while a pin reads "RECORD").
    @Test func replayDigestIsPinned() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let digest: String = Replay.digest(small, actions: LabyrinthReplayScript.actions)
        print("PROBE replay-digest \(digest)")
        // MODEL: play.py "replay digest" (spec §Model predictions; printed, not asserted).
        print("PROBE replay-digest-model 892356c3cfcb8897762c83db004baa726c68bc3fdadb3344e01d8d4b1bcd4c4b")
        #expect(digest.count == 64)
        var lowerHex: Bool = true
        for scalar in digest.unicodeScalars where !"0123456789abcdef".unicodeScalars.contains(scalar) {
            lowerHex = false
        }
        #expect(lowerHex, "64 lowercase hex characters")
        #expect(digest == Replay.digest(small, actions: LabyrinthReplayScript.actions), "the same list, same digest")
        if Self.pinnedReplayDigest != "RECORD" {
            #expect(digest == Self.pinnedReplayDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = LabyrinthReplayScript.actions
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
        // the last tick); every accepted action here changes the patterns, the edits or the outcome.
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
        #expect(lines[9] != lines[11], "same patterns, more edits spent")
        // The empty list hashes the start fingerprint alone (model b86cad6e…, printed, not asserted).
        let empty: String = Replay.digest(small, actions: [])
        print("PROBE replay-digest-empty \(empty)")
        #expect(empty == FingerprintChain.digest([Play(level: small).fingerprint]))
        #expect(empty == FingerprintChain.digest([lines[0]]))
    }

    @Test func digestChangesWithActionFive() {
        guard let small = ReplayLevels.fxSmall() else { return }
        let actions: [Action] = LabyrinthReplayScript.actions
        guard actions.count == 21 else {
            Issue.record("the list has 21 actions")
            return
        }
        let digest: String = Replay.digest(small, actions: actions)
        let changedActions: [Action] = LabyrinthReplayScript.actionFiveSlotTwo()
        let changed: String = Replay.digest(small, actions: changedActions)
        // Plain inequality, never a pin; the model gives 8e59ec3c… (spec §Model predictions).
        print("PROBE replay-digest-action5-slot2 \(changed)")
        #expect(changed.count == 64)
        #expect(changed != digest)
        let original: [String] = Self.fingerprints(small, actions: actions)
        let lines: [String] = Self.fingerprints(small, actions: changedActions)
        #expect(lines[4] == original[4], "the lines before action 5 agree")
        #expect(lines[5] != original[5], "action 5 opens g0 in slot 2 instead of 3")
        var play: Play = Play(level: small)
        for index in 0..<5 { _ = play.apply(changedActions[index]) }
        #expect(play.patterns.line == "0010|0000|0000")
        #expect(play.edits == 1)
    }

    // MARK: - Shared pipeline (T-R03G2002-014, FR-R03G2002-012, SC-R03G2002-007)

    @Test func certifyAgreesWithWitnesses() {
        let levels: [Level?] = [ReplayLevels.cxAfter(), ReplayLevels.sf(17), ReplayLevels.sf(18), ReplayLevels.sf(19),
                                ReplayLevels.sf(20)]
        var certified: Int = 0
        for index in 0..<levels.count {
            guard let level = levels[index] else { continue }
            guard let found = Self.witness(level) else {
                Issue.record("\(level.id) is solvable")
                continue
            }
            #expect(found.isUnique, "\(level.id): unique")
            #expect(found.moveCount == 1, "\(level.id): toggle count")
            let rules: Puzzle = Puzzle(level: level)
            let certificate: PuzzleCertificate
            do {
                let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: level.budget)
                let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                    rulesID: rules.rulesID, start: level.startPatterns, solution: found.moves, uniqueness: .goal,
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
        #expect(certified == 5)
    }

    @Test func pipelinePartsCarryMovesCountAndWork() {
        var checked: Int = 0
        for level in ReplayLevels.small() {
            guard let found = Self.witness(level) else { continue }
            let parts: (solution: [LabyrinthToggle], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.changedEntries, "\(level.id): shortest is the changed entries")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked == 25)
        guard let small = ReplayLevels.fxSmall() else { return }
        if let found = Self.witness(small) {
            let parts: (solution: [LabyrinthToggle], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            let expected: [LabyrinthToggle] = [Self.toggle(0, 3), Self.toggle(1, 0), Self.toggle(2, 2)]
            #expect(parts.solution == expected)
            #expect(parts.shortest == 3)
            #expect(parts.explored == 6_151)
        } else {
            Issue.record("fx-small is solvable")
        }
    }
}
