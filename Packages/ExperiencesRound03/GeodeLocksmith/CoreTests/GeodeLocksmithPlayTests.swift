// GeodeLocksmithPlayTests — feature R03-G25-01 T-R03G2501-011 (agent B) (FR-R03G2501-008, 009, 011; User Stories
// 2 and 4; spec §Replay, invalid actions, UI and limits; contracts/geode-locksmith-core.md). The play of a Geode
// Locksmith level: a fixed script of 85 actions (51 on `r03-g25-fx-small`, 24 on `r03-g25-solo` and 10 on
// counterexample 1 `r03-g25-cx-mass`) gives exactly the expected states and rejections — all 9 rejection reasons,
// each with the cue of spec §Replay, invalid actions, every rejection leaving the play and its fingerprint unchanged:
// `unknownRing` for `g3`, `g0`, `x`, the empty id, `g01`, `G1` and `g9`; `stepOutOfRange` for ring steps 2 and 0, cut
// steps −2 and 2 and an offset step 0 and 2 (and step 2 on the locked `g1`: step before lock); `lockedRing` for `g1`
// on `r03-g25-solo`; `cutOutOfRange` (a shift +1 at offset 2 and −1 at offset −2); `budgetExhausted`; `levelEnded`
// for a turn, a shift, undo, redo, restart and commit after `solved` and after `impossible`; `staleTick` for an equal
// tick, a lower tick and a negative first tick; `nothingToUndo`; `nothingToRedo` — and the check order (ended, stale,
// ring, step, lock, cut, budget); US2 AS1–AS3 and US4 AS1–AS2 exactly as written; the commit outcomes (solved after
// the 4-edit witness `g1` −1, `g2` +1, `g2` +1, cut +1 from the start `51/1/1`, giving `43/2/1`; failed commits
// `missing:2.-1` and `excess:-2.2` that leave the state, the edits and the undo and redo lists unchanged and play
// open; a commit with the budget spent; a repeated commit with the same judgement; `impossible` on every
// `certifiedImpossible` level); an edit costs 1 edit, the other actions none; undo, redo and restart restore exact
// fingerprints (12 cases, among them an undone restart, a restart at the start, redo cleared by a new edit and by a
// restart); the same accepted actions on different ticks give the same fingerprints.
// The SHA-256 of the script's fingerprints, each followed by LF, is pinned (FR-R03G2501-011, label "replay.chain"):
// "RECORD" until two host runs agree; `checkPin` then prints the value and records an issue.
//
// Every state line, judgement text and rejection below was printed on 2026-12-23 by agent B's Python play model (the
// validation order of spec §Replay over the lead's independent model `judge`, `moves` and `line` in
// `.autonomy/private/lead-scripts/g2501/`), never typed from memory. The script chain depends on the level
// fingerprints, so it is read from the first host run.
//
// Fixture levels (a state line lists the ring turns, ring 1 first, then /normal/offset):
// - `r03-g25-fx-small`: R = 2, budget 6, no lock, start `51/1/1` (`missing:2.-1`); the only solving state `43/2/1`
//   (4 edits); `41/1/1`, `42/1/1`, `43/0/1`, `43/0/0`, `43/1/0` and `51/1/2` read `missing:2.-1`, `43/1/1`
//   `excess:-2.2`.
// - `r03-g25-solo`: R = 2, `g1` locked, budget 5, start `20/5/-1` (`missing:2.0`); `20/3/0` is solved (3 edits);
//   `20/4/-1` reads `excess:-1.2`, `20/3/-1` `missing:0.1`, `20/5/-2` `missing:2.0`.
// - `r03-g25-cx-mass`: budget 4, certified impossible; start `51/1/1` physically `missing:1.0`, `41/1/1` too.
// - `r03-g25-tight`: budget 1, start `13/0/1` (`missing:0.-2`); `12/0/1` is solved and `13/0/2` `missing:0.-2`.
// - `r03-g25-deep`: R = 3, start `315/5/0`; `g3` +1 gives `310/5/0`. `r03-g25-locked`: `g2` locked, start `00/2/0`.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

@Suite struct GeodeLocksmithPlayTests {
    /// The SHA-256 of the fixed script's fingerprints, each followed by LF (T-R03G2501-011, FR-R03G2501-011): one
    /// value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "39623a7bc1e675411c7dc952316ac52c43903ae52c2ed16ae288ce7010b47f65"

    typealias Action = GeodeLocksmithAction
    typealias Play = GeodeLocksmithPlay
    typealias Outcome = GeodeLocksmithPlay.Outcome
    typealias Level = GeodeLocksmithLevel
    typealias State = GeodeLocksmithState
    typealias Edit = GeodeLocksmithEdit
    typealias Geode = GeodeLocksmithGeode
    typealias Judgement = GeodeLocksmithJudgement
    typealias Cell = HexCell
    typealias Reason = ActionRejected.Reason
    typealias Cue = ActionRejected.Cue
    typealias Fixture = GeodeLocksmithFixtures
    typealias Plain = GeodeLocksmithPlain

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the state line, edits spent, outcome text and last tick.
        case state(line: String, edits: Int, outcome: String, tick: Int)
        /// Refused with this reason and cue.
        case rejected(Reason, Cue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A turn of ring `ring` by `step` on `tick`.
    static func tr(_ ring: String, _ step: Int, _ tick: Int) -> Action {
        .turnRing(ring: ring, step: step, tick: tick)
    }

    /// A turn of the cut's normal by `step` on `tick`.
    static func tc(_ step: Int, _ tick: Int) -> Action {
        .turnCut(step: step, tick: tick)
    }

    /// A shift of the cut's offset by `step` on `tick`.
    static func sc(_ step: Int, _ tick: Int) -> Action {
        .shiftCut(step: step, tick: tick)
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ line: String, _ edits: Int, _ outcome: String,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(line: line, edits: edits, outcome: outcome, tick: tick))
    }

    /// A refused scripted action with the cue of its reason, written out.
    static func reject(_ action: Action, _ reason: Reason, _ cue: Cue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The rejection carried by `result`, or nil when it was accepted.
    static func rejection(_ result: Result<Outcome, ActionRejected>) -> ActionRejected? {
        switch result {
        case .success: nil
        case .failure(let rejection): rejection
        }
    }

    /// The canonical text of the accepted outcome of `result`, or "" when it was refused.
    static func outcomeText(_ result: Result<Outcome, ActionRejected>) -> String {
        switch result {
        case .success(let outcome): outcome.canonicalText
        case .failure: ""
        }
    }

    /// The play action of `edit` on `tick` (ring id `g<n>` written here, n = ring index + 1).
    static func action(_ edit: Edit, _ tick: Int) -> Action {
        switch edit {
        case .turnRing(let ring, let step): tr("g\(ring + 1)", step, tick)
        case .turnCut(let step): tc(step, tick)
        case .shiftCut(let step): sc(step, tick)
        }
    }

    /// The start line of fx-small.
    static let smallStart: String = "51/1/1"
    /// The judgement text of fx-small's start.
    static let startMissing: String = "missing:2.-1"
    /// The judgement of fx-small's start.
    static let missing: Judgement = .missing(Cell(q: 2, r: -1))
    /// The judgement of fx-small at `43/1/1`.
    static let excess: Judgement = .excess(Cell(q: -2, r: 2))

    /// The fx-small witness (`g1` −1, `g2` +1, `g2` +1, cut +1) on ticks `from` … `from + 3`.
    static func witness(from tick: Int) -> [Action] {
        [tr("g1", -1, tick), tr("g2", 1, tick + 1), tr("g2", 1, tick + 2), tc(1, tick + 3)]
    }

    /// The state lines along the witness, after each of its 4 edits.
    static let witnessLines: [String] = ["41/1/1", "42/1/1", "43/1/1", "43/2/1"]

    /// The physical judgement texts along the witness, after each of its 4 edits.
    static let witnessTexts: [String] = ["missing:2.-1", "missing:2.-1", "excess:-2.2", "solved"]

    /// The fixed script on fx-small (budget 6, no lock). In order: empty undo and redo before the first tick; a failed
    /// commit on tick 0 and an equal stale tick; unknown rings (`g3`, `g0`, other text, the empty id, a leading zero,
    /// upper case); steps out of range (ring 2 and 0, cut −2, offset 0); ring before step, stale before ring; a shift
    /// to offset 2, the shift beyond it (`cutOutOfRange`), step before cut; undo, redo, undo; `g1` −1 (US2 AS1), redo
    /// cleared by it, its failed commit; `g2` +1; a restart and its undo; `g2` +1 and the excess commit; three edits
    /// spending the budget, a failed commit repeated; the budget refused for a turn and a shift, step and ring
    /// reported before it; three undos; the witness's cut turn, a stale tick, the solving commit and the level-ended
    /// refusals of every action kind (ended before stale).
    static func script() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        r.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 0), "51/1/1", 0, "failedCommit:missing:2.-1", 0))
        r.append(reject(.commit(tick: 0), .staleTick, .none))
        r.append(reject(Self.tr("g3", 1, 1), .unknownRing, .shakeRing))
        r.append(reject(Self.tr("g0", 1, 1), .unknownRing, .shakeRing))
        r.append(reject(Self.tr("x", 1, 1), .unknownRing, .shakeRing))
        r.append(reject(Self.tr("", 1, 1), .unknownRing, .shakeRing))
        r.append(reject(Self.tr("g01", 1, 1), .unknownRing, .shakeRing))
        r.append(reject(Self.tr("G1", -1, 1), .unknownRing, .shakeRing))
        r.append(reject(Self.tr("g1", 2, 1), .stepOutOfRange, .shakeRing))
        r.append(reject(Self.tr("g1", 0, 1), .stepOutOfRange, .shakeRing))
        r.append(reject(Self.tc(-2, 1), .stepOutOfRange, .shakeRing))
        r.append(reject(Self.sc(0, 1), .stepOutOfRange, .shakeRing))
        r.append(reject(Self.tr("g3", 2, 1), .unknownRing, .shakeRing))
        r.append(reject(Self.tr("g3", 2, 0), .staleTick, .none))
        r.append(accept(Self.sc(1, 1), "51/1/2", 1, "open", 1))
        r.append(reject(Self.sc(1, 2), .cutOutOfRange, .bumpCut))
        r.append(reject(Self.sc(2, 2), .stepOutOfRange, .shakeRing))
        r.append(accept(.undo(tick: 2), "51/1/1", 0, "open", 2))
        r.append(accept(.redo(tick: 3), "51/1/2", 1, "open", 3))
        r.append(accept(.undo(tick: 4), "51/1/1", 0, "open", 4))
        r.append(accept(Self.tr("g1", -1, 5), "41/1/1", 1, "open", 5))
        r.append(reject(.redo(tick: 6), .nothingToRedo, .none))
        r.append(accept(.commit(tick: 6), "41/1/1", 1, "failedCommit:missing:2.-1", 6))
        r.append(accept(Self.tr("g2", 1, 7), "42/1/1", 2, "open", 7))
        r.append(accept(.restart(tick: 8), "51/1/1", 0, "open", 8))
        r.append(accept(.undo(tick: 9), "42/1/1", 2, "open", 9))
        r.append(accept(Self.tr("g2", 1, 10), "43/1/1", 3, "open", 10))
        r.append(accept(.commit(tick: 11), "43/1/1", 3, "failedCommit:excess:-2.2", 11))
        r.append(accept(Self.tc(-1, 12), "43/0/1", 4, "open", 12))
        r.append(accept(Self.sc(-1, 13), "43/0/0", 5, "open", 13))
        r.append(accept(Self.tc(1, 14), "43/1/0", 6, "open", 14))
        r.append(accept(.commit(tick: 15), "43/1/0", 6, "failedCommit:missing:2.-1", 15))
        r.append(accept(.commit(tick: 16), "43/1/0", 6, "failedCommit:missing:2.-1", 16))
        r.append(reject(Self.tr("g1", 1, 17), .budgetExhausted, .flashBudget))
        r.append(reject(Self.sc(1, 17), .budgetExhausted, .flashBudget))
        r.append(reject(Self.tc(2, 17), .stepOutOfRange, .shakeRing))
        r.append(reject(Self.tr("g9", 1, 17), .unknownRing, .shakeRing))
        r.append(accept(.undo(tick: 17), "43/0/0", 5, "open", 17))
        r.append(accept(.undo(tick: 18), "43/0/1", 4, "open", 18))
        r.append(accept(.undo(tick: 19), "43/1/1", 3, "open", 19))
        r.append(accept(Self.tc(1, 20), "43/2/1", 4, "open", 20))
        r.append(reject(.undo(tick: 20), .staleTick, .none))
        r.append(accept(.commit(tick: 21), "43/2/1", 4, "solved", 21))
        r.append(reject(Self.tr("g1", 1, 22), .levelEnded, .none))
        r.append(reject(.undo(tick: 22), .levelEnded, .none))
        r.append(reject(.redo(tick: 22), .levelEnded, .none))
        r.append(reject(.restart(tick: 23), .levelEnded, .none))
        r.append(reject(.commit(tick: 23), .levelEnded, .none))
        r.append(reject(Self.tr("x", 9, -1), .levelEnded, .none))
        return r
    }

    /// The second part of the fixed script, on `r03-g25-solo` (`g1` locked, budget 5): the locked ring refused both
    /// ways, step before lock, a third ring; a failed commit (`missing:2.0`); a shift to offset −2 and the shift beyond
    /// it; two edits, three undos, a restart at the start that clears redo, the lock again; the 3-edit solution with a
    /// failed commit on the way (`missing:0.1`), the solving commit and the level-ended refusals.
    static func soloScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(Self.tr("g1", 1, 0), .lockedRing, .lockRing))
        r.append(reject(Self.tr("g1", -1, 0), .lockedRing, .lockRing))
        r.append(reject(Self.tr("g1", 2, 0), .stepOutOfRange, .shakeRing))
        r.append(reject(Self.tr("g3", 1, 0), .unknownRing, .shakeRing))
        r.append(accept(.commit(tick: 0), "20/5/-1", 0, "failedCommit:missing:2.0", 0))
        r.append(accept(Self.sc(-1, 1), "20/5/-2", 1, "open", 1))
        r.append(reject(Self.sc(-1, 2), .cutOutOfRange, .bumpCut))
        r.append(accept(Self.tc(-1, 2), "20/4/-2", 2, "open", 2))
        r.append(accept(Self.tr("g2", 1, 3), "21/4/-2", 3, "open", 3))
        r.append(accept(.undo(tick: 4), "20/4/-2", 2, "open", 4))
        r.append(accept(.undo(tick: 5), "20/5/-2", 1, "open", 5))
        r.append(accept(.undo(tick: 6), "20/5/-1", 0, "open", 6))
        r.append(accept(.restart(tick: 7), "20/5/-1", 0, "open", 7))
        r.append(reject(.redo(tick: 8), .nothingToRedo, .none))
        r.append(reject(Self.tr("g1", 1, 8), .lockedRing, .lockRing))
        r.append(accept(Self.tc(-1, 8), "20/4/-1", 1, "open", 8))
        r.append(accept(Self.tc(-1, 9), "20/3/-1", 2, "open", 9))
        r.append(accept(.commit(tick: 10), "20/3/-1", 2, "failedCommit:missing:0.1", 10))
        r.append(accept(Self.sc(1, 11), "20/3/0", 3, "open", 11))
        r.append(accept(.commit(tick: 12), "20/3/0", 3, "solved", 12))
        r.append(reject(Self.tr("g2", 1, 13), .levelEnded, .none))
        r.append(reject(Self.sc(-1, 13), .levelEnded, .none))
        r.append(reject(.undo(tick: 13), .levelEnded, .none))
        r.append(reject(.commit(tick: 14), .levelEnded, .none))
        return r
    }

    /// The third part of the fixed script, on counterexample 1 (certified impossible): a negative first tick, a third
    /// ring, a cut step 2; `g1` −1 (accepted), the impossible commit and the level-ended refusals (ended before
    /// stale).
    static func massScript() -> [ScriptStep] {
        var r: [ScriptStep] = []
        r.append(reject(.commit(tick: -1), .staleTick, .none))
        r.append(reject(Self.tr("g3", 1, 0), .unknownRing, .shakeRing))
        r.append(reject(Self.tc(2, 0), .stepOutOfRange, .shakeRing))
        r.append(accept(Self.tr("g1", -1, 0), "41/1/1", 1, "open", 0))
        r.append(accept(.commit(tick: 1), "41/1/1", 1, "impossible", 1))
        r.append(reject(Self.tr("g1", 1, 2), .levelEnded, .none))
        r.append(reject(.undo(tick: 2), .levelEnded, .none))
        r.append(reject(.commit(tick: 3), .levelEnded, .none))
        r.append(reject(Self.sc(1, 3), .levelEnded, .none))
        r.append(reject(.undo(tick: -5), .levelEnded, .none))
        return r
    }

    /// The three parts of the fixed script with their levels, in order.
    static func parts() throws -> [([ScriptStep], Level)] {
        let small: Level = try Fixture.fxSmall()
        let solo: Level = try Fixture.solo()
        let mass: Level = try Fixture.cxMass()
        return [(script(), small), (soloScript(), solo), (massScript(), mass)]
    }

    /// Runs `script` on a fresh play of `level`, checking every expectation; returns the fingerprint after each
    /// action and adds every refusal's reason to `reasons`.
    static func run(_ script: [ScriptStep], on level: Level, label: String, reasons: inout Set<Reason>) -> [String] {
        var play: Play = Play(level: level)
        var prints: [String] = []
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: Play = play
            let beforePrint: String = play.fingerprint
            let result: Result<Outcome, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let line, let edits, let outcome, let tick):
                let accepted: Outcome? = try? result.get()
                #expect(accepted == play.outcome, "\(label) action \(index)")
                #expect(play.state.line == line, "\(label) action \(index)")
                #expect(play.state == Fixture.state(line), "\(label) action \(index)")
                #expect(play.edits == edits, "\(label) action \(index)")
                #expect(play.outcome.canonicalText == outcome, "\(label) action \(index)")
                #expect(play.tick == tick, "\(label) action \(index)")
            case .rejected(let reason, let cue):
                let refused: ActionRejected? = Self.rejection(result)
                let expected: Result<Outcome, ActionRejected> = .failure(ActionRejected(reason: reason))
                #expect(refused?.reason == reason, "\(label) action \(index)")
                #expect(refused?.cue == cue, "\(label) action \(index)")
                #expect(result == expected, "\(label) action \(index)")
                #expect(Cue(reason: reason) == cue, "\(label) action \(index)")
                #expect(play == before, "\(label) action \(index)")
                #expect(play.fingerprint == beforePrint, "\(label) action \(index)")
                reasons.insert(reason)
            }
            prints.append(play.fingerprint)
        }
        #expect(play.level == level)
        return prints
    }

    @Test func fixtureStatesAreAsTheTestsAssume() throws {
        let small: Level = try Fixture.fxSmall()
        #expect(small.id == "r03-g25-fx-small")
        #expect(small.rings == 2)
        #expect(small.startState.line == Self.smallStart)
        #expect(small.budget == 6)
        #expect(small.locked == [])
        #expect(small.freeRings == [0, 1])
        #expect(!small.certifiedImpossible)
        let lines: [String] = [
            "51/1/1", "41/1/1", "42/1/1", "43/1/1", "43/2/1", "43/0/1", "43/0/0", "43/1/0", "51/1/2",
        ]
        let texts: [String] = [
            "missing:2.-1", "missing:2.-1", "missing:2.-1", "excess:-2.2", "solved", "missing:2.-1", "missing:2.-1",
            "missing:2.-1", "missing:2.-1",
        ]
        #expect(lines.count == texts.count)
        for index in 0..<lines.count {
            let state: State = Fixture.state(lines[index])
            #expect(state.line == lines[index], "\(index)")
            #expect(Geode.judge(small, state).canonicalText == texts[index], "\(index)")
            #expect(Geode.physicalJudge(small, state).canonicalText == texts[index], "\(index)")
            #expect(Plain.judgeText(small, state) == texts[index], "\(index)")
        }
        let solo: Level = try Fixture.solo()
        #expect(solo.id == "r03-g25-solo")
        #expect(solo.budget == 5)
        #expect(solo.locked == [0])
        #expect(solo.freeRings == [1])
        #expect(solo.startState.line == "20/5/-1")
        let soloLines: [String] = ["20/5/-1", "20/5/-2", "20/4/-2", "21/4/-2", "20/4/-1", "20/3/-1", "20/3/0"]
        let soloTexts: [String] = [
            "missing:2.0", "missing:2.0", "missing:0.1", "missing:2.0", "excess:-1.2", "missing:0.1", "solved",
        ]
        #expect(soloLines.count == soloTexts.count)
        for index in 0..<soloLines.count {
            let state: State = Fixture.state(soloLines[index])
            #expect(Geode.judge(solo, state).canonicalText == soloTexts[index], "solo \(index)")
            #expect(Plain.judgeText(solo, state) == soloTexts[index], "solo \(index)")
        }
        let mass: Level = try Fixture.cxMass()
        #expect(mass.certifiedImpossible)
        #expect(mass.budget == 4)
        #expect(mass.startState.line == "51/1/1")
        let turned: State = Fixture.state("41/1/1")
        #expect(Geode.judge(mass, mass.startState) == .impossible)
        #expect(Geode.physicalJudge(mass, mass.startState).canonicalText == "missing:1.0")
        #expect(Geode.judge(mass, turned) == .impossible)
        #expect(Geode.physicalJudge(mass, turned).canonicalText == "missing:1.0")
        let tight: Level = try Fixture.tight()
        #expect(tight.budget == 1)
        #expect(tight.startState.line == "13/0/1")
        #expect(Geode.judge(tight, tight.startState).canonicalText == "missing:0.-2")
        #expect(Geode.judge(tight, Fixture.state("13/0/2")).canonicalText == "missing:0.-2")
        #expect(Geode.judge(tight, Fixture.state("12/0/1")) == .solved)
        #expect(Plain.judgeText(tight, Fixture.state("12/0/1")) == "solved")
        let deep: Level = try Fixture.deep()
        #expect(deep.rings == 3)
        #expect(deep.startState.line == "315/5/0")
        let locked: Level = try Fixture.locked()
        #expect(locked.locked == [1])
        #expect(locked.startState.line == "00/2/0")
    }

    @Test func startState() throws {
        let level: Level = try Fixture.fxSmall()
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.state == level.startState)
        #expect(play.state.line == Self.smallStart)
        #expect(play.state.turns == [5, 1])
        #expect(play.state.cutNormal == 1)
        #expect(play.state.cutOffset == 1)
        #expect(play.edits == 0)
        #expect(play.tick == nil)
        #expect(play.outcome == .open)
        #expect(!play.outcome.hasEnded)
        #expect(!play.canUndo)
        #expect(!play.canRedo)
        #expect(play.fingerprint.count == 64)
        // A negative first tick is stale; tick 0 is accepted as the first tick and then stale.
        var copy: Play = play
        #expect(copy.apply(.commit(tick: -1)) == .failure(ActionRejected(reason: .staleTick)))
        #expect(copy == play)
        #expect(copy.apply(.restart(tick: 0)) == .success(.open))
        #expect(copy.tick == 0)
        #expect(copy.canUndo)
        #expect(copy.fingerprint == play.fingerprint)
        #expect(copy.apply(.restart(tick: 0)) == .failure(ActionRejected(reason: .staleTick)))
        // The solo level starts with its locked ring's stored turn.
        let solo: Play = Play(level: try Fixture.solo())
        #expect(solo.state.line == "20/5/-1")
        #expect(solo.state.turns.first == 2)
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let parts: [([ScriptStep], Level)] = try Self.parts()
        #expect(parts[0].0.count == 51)
        #expect(parts[1].0.count == 24)
        #expect(parts[2].0.count == 10)
        var reasons: Set<Reason> = []
        var total: Int = 0
        var rejections: Int = 0
        for index in 0..<parts.count {
            let prints: [String] = Self.run(parts[index].0, on: parts[index].1, label: "part \(index)",
                                            reasons: &reasons)
            #expect(prints.count == parts[index].0.count)
            total += parts[index].0.count
            for step in parts[index].0 {
                if case .rejected = step.expected { rejections += 1 }
            }
        }
        #expect(total == 85)
        #expect(total >= 40)
        #expect(rejections == 48)
        #expect(reasons == Set(Reason.allCases))
        #expect(Reason.allCases.count == 9)
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        var prints: [String] = []
        var total: Int = 0
        for part in try Self.parts() {
            var first: Play = Play(level: part.1)
            var second: Play = Play(level: part.1)
            for step in part.0 {
                let a: Result<Outcome, ActionRejected> = first.apply(step.action)
                let b: Result<Outcome, ActionRejected> = second.apply(step.action)
                #expect(a == b)
                let fa: String = first.fingerprint
                #expect(fa == second.fingerprint)
                prints.append(fa)
            }
            #expect(first == second)
            total += part.0.count
        }
        #expect(prints.count == total)
        #expect(total == 85)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        #expect(digest.count == 64)
        print("GeodeLocksmithPlayTests script chain: \(digest)")
        checkPin("replay.chain", digest, Self.pinnedScriptChain)
    }

    @Test func rejectionOrderAndCues() {
        let reasons: [Reason] = [
            .levelEnded, .staleTick, .unknownRing, .stepOutOfRange, .lockedRing, .cutOutOfRange, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        let cues: [Cue] = [.none, .none, .shakeRing, .shakeRing, .lockRing, .bumpCut, .flashBudget, .none, .none]
        #expect(Reason.allCases == reasons)
        for index in 0..<reasons.count {
            let rejected: ActionRejected = ActionRejected(reason: reasons[index])
            #expect(rejected.reason == reasons[index])
            #expect(rejected.cue == cues[index], "\(reasons[index])")
            #expect(Cue(reason: reasons[index]) == cues[index], "\(reasons[index])")
        }
        let ticks: [Int] = [
            Self.tr("g1", 1, 6).tick, Self.tc(1, 7).tick, Self.sc(-1, 8).tick, Action.undo(tick: 9).tick,
            Action.redo(tick: 10).tick, Action.restart(tick: 11).tick, Action.commit(tick: 12).tick,
        ]
        #expect(ticks == [6, 7, 8, 9, 10, 11, 12])
    }

    @Test func checkOrderBetweenNeighbouringReasons() throws {
        // Each action fails two checks; the earlier reason of spec §Replay is reported.
        var play: Play = Play(level: try Fixture.fxSmall())
        #expect(play.apply(.commit(tick: 5)) == .success(.failedCommit(Self.missing)))
        let before: Play = play
        let actions: [Action] = [
            Self.tr("g9", 9, 5),   // stale and unknown: stale
            Self.tr("g9", 9, 6),   // unknown and out of range: unknown
            Self.tr("g1", 9, 6),   // ring step out of range
            Self.tc(0, 6),         // cut step out of range
            Self.sc(2, 6),         // offset step out of range (and beyond the rim): step
        ]
        let reasons: [Reason] = [.staleTick, .unknownRing, .stepOutOfRange, .stepOutOfRange, .stepOutOfRange]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(play == before, "\(actions[index])")
        }
        // Step before lock, lock before budget, cut before budget on `r03-g25-solo` (budget 5).
        var solo: Play = Play(level: try Fixture.solo())
        let soloStart: Play = solo
        #expect(solo.apply(Self.tr("g1", 2, 0)) == .failure(ActionRejected(reason: .stepOutOfRange)))
        #expect(solo.apply(Self.tr("g1", 1, 0)) == .failure(ActionRejected(reason: .lockedRing)))
        #expect(solo == soloStart)
        let spend: [Action] = [Self.sc(-1, 0), Self.sc(1, 1), Self.sc(-1, 2), Self.sc(1, 3), Self.sc(-1, 4)]
        for action in spend { #expect(solo.apply(action) == .success(.open), "\(action)") }
        #expect(solo.state.line == "20/5/-2")
        #expect(solo.edits == 5)
        let spent: Play = solo
        let spentActions: [Action] = [Self.tr("g1", 1, 5), Self.sc(-1, 5), Self.tr("g1", 3, 5), Self.tr("g2", 1, 5)]
        let spentReasons: [Reason] = [.lockedRing, .cutOutOfRange, .stepOutOfRange, .budgetExhausted]
        for index in 0..<spentActions.count {
            let result: Result<Outcome, ActionRejected> = solo.apply(spentActions[index])
            #expect(result == .failure(ActionRejected(reason: spentReasons[index])), "\(spentActions[index])")
            #expect(solo == spent, "\(spentActions[index])")
        }
        #expect(Self.outcomeText(solo.apply(.commit(tick: 5))) == "failedCommit:missing:2.0")
        // Cut before budget at offset 2 on `r03-g25-tight` (budget 1).
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(Self.sc(1, 0)) == .success(.open))
        #expect(tight.state.line == "13/0/2")
        let tightSpent: Play = tight
        let tightActions: [Action] = [Self.sc(1, 1), Self.tr("g1", 2, 1), Self.tr("g2", -1, 1)]
        let tightReasons: [Reason] = [.cutOutOfRange, .stepOutOfRange, .budgetExhausted]
        for index in 0..<tightActions.count {
            let result: Result<Outcome, ActionRejected> = tight.apply(tightActions[index])
            #expect(result == .failure(ActionRejected(reason: tightReasons[index])), "\(tightActions[index])")
            #expect(tight == tightSpent, "\(tightActions[index])")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1RingOneByMinusOneSpendsOneEditAndStaysMissing() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        #expect(play.apply(Self.tr("g1", -1, 0)) == .success(.open))
        #expect(play.state.line == "41/1/1")
        #expect(play.edits == 1)
        #expect(Geode.judge(level, play.state) == Self.missing)
        #expect(Geode.judge(level, play.state).canonicalText == Self.startMissing)
        #expect(play.apply(.commit(tick: 1)) == .success(.failedCommit(Self.missing)))
        #expect(play.apply(Self.tr("g1", 1, 2)) == .success(.open))
        #expect(play.state == level.startState)
        #expect(play.edits == 2)
        // The same state with other edits spent has another fingerprint.
        #expect(play.fingerprint != Play(level: level).fingerprint)
        // Every edit of the start (8 of them, in the order of `moves`) changes one ring or the cut for one edit.
        let after: [String] = ["01/1/1", "41/1/1", "52/1/1", "50/1/1", "51/2/1", "51/0/1", "51/1/2", "51/1/0"]
        let edits: [Edit] = Geode.moves(level, level.startState)
        #expect(edits.count == 8)
        #expect(edits.count == after.count)
        for index in 0..<min(edits.count, after.count) {
            let edit: Edit = edits[index]
            var one: Play = Play(level: level)
            let result: Result<Outcome, ActionRejected> = one.apply(Self.action(edit, 0))
            #expect(result == .success(.open), "\(edit)")
            #expect(one.state.line == after[index], "\(edit)")
            #expect(one.state == Geode.applied(level, level.startState, edit), "\(edit)")
            #expect(one.edits == 1, "\(edit)")
            let committed: Result<Outcome, ActionRejected> = one.apply(.commit(tick: 1))
            #expect(Self.outcomeText(committed) == "failedCommit:" + Self.startMissing, "\(edit)")
        }
    }

    @Test func us2AS2RefusalsLeaveTheFingerprintUnchanged() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let before: Play = play
        let beforePrint: String = play.fingerprint
        let actions: [Action] = [Self.tr("g3", 1, 1), Self.tr("g1", 2, 1)]
        let reasons: [Reason] = [.unknownRing, .stepOutOfRange]
        let cues: [Cue] = [.shakeRing, .shakeRing]
        for index in 0..<actions.count {
            let result: Result<Outcome, ActionRejected> = play.apply(actions[index])
            #expect(result == .failure(ActionRejected(reason: reasons[index])), "\(actions[index])")
            #expect(Self.rejection(result)?.cue == cues[index], "\(actions[index])")
            #expect(play == before, "\(actions[index])")
            #expect(play.fingerprint == beforePrint, "\(actions[index])")
        }
        // The offset shifted by +1 twice: the second, from offset 2, is refused.
        #expect(play.apply(Self.sc(1, 1)) == .success(.open))
        #expect(play.state.cutOffset == 2)
        let shifted: Play = play
        let shiftedPrint: String = play.fingerprint
        let beyond: Result<Outcome, ActionRejected> = play.apply(Self.sc(1, 2))
        #expect(beyond == .failure(ActionRejected(reason: .cutOutOfRange)))
        #expect(Self.rejection(beyond)?.cue == .bumpCut)
        #expect(play == shifted)
        #expect(play.fingerprint == shiftedPrint)
        // On `r03-g25-solo` a turn of ring 1 is refused, either way; on `r03-g25-locked` ring 2 is.
        let lockedLevels: [(Level, String)] = [(try Fixture.solo(), "g1"), (try Fixture.locked(), "g2")]
        var refused: Int = 0
        for (level, id) in lockedLevels {
            var locked: Play = Play(level: level)
            let lockedBefore: Play = locked
            let lockedPrint: String = locked.fingerprint
            for step in [1, -1] {
                let result: Result<Outcome, ActionRejected> = locked.apply(Self.tr(id, step, 0))
                #expect(result == .failure(ActionRejected(reason: .lockedRing)), "\(level.id) \(step)")
                #expect(Self.rejection(result)?.cue == .lockRing, "\(level.id) \(step)")
                #expect(locked == lockedBefore, "\(level.id) \(step)")
                #expect(locked.fingerprint == lockedPrint, "\(level.id) \(step)")
                refused += 1
            }
        }
        #expect(refused == 4)
        // The free ring of `r03-g25-locked` turns.
        var free: Play = Play(level: try Fixture.locked())
        #expect(free.apply(Self.tr("g1", 1, 0)) == .success(.open))
        #expect(free.state.line == "10/2/0")
    }

    @Test func us2UnknownRingsAndStepsAreRefusedWithAShakeCue() throws {
        var small: Play = Play(level: try Fixture.fxSmall())
        let smallBefore: Play = small
        let ringIDs: [String] = [
            "g3", "g0", "g4", "g9", "g10", "g01", "g00", "G1", "g-1", "g+1", "g 1", "g1 ", " g1", "g", "x", "",
            "g1g2", "1", "ring1", "r1", "g１",
        ]
        for id in ringIDs {
            let actions: [Action] = [Self.tr(id, 1, 1), Self.tr(id, -1, 1), Self.tr(id, 2, 1), Self.tr(id, 0, 1)]
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .unknownRing)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeRing, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Steps other than ±1 on every ring, the cut's normal and its offset.
        let steps: [Int] = [2, -2, 0, 6, Int.min, Int.max]
        for step in steps {
            var actions: [Action] = [Self.tc(step, 1), Self.sc(step, 1)]
            for n in 1...2 { actions.append(Self.tr("g\(n)", step, 1)) }
            for action in actions {
                let result: Result<Outcome, ActionRejected> = small.apply(action)
                #expect(result == .failure(ActionRejected(reason: .stepOutOfRange)), "\(action)")
                #expect(Self.rejection(result)?.cue == .shakeRing, "\(action)")
                #expect(small == smallBefore, "\(action)")
            }
        }
        // Every canonical id names its ring; on R = 3, `g3` turns and `g4` is unknown.
        for n in 1...2 {
            #expect(Geode.ring(id: "g\(n)", rings: 2) == n - 1)
        }
        var deep: Play = Play(level: try Fixture.deep())
        #expect(deep.apply(Self.tr("g4", 1, 0)) == .failure(ActionRejected(reason: .unknownRing)))
        #expect(deep.apply(Self.tr("g3", 1, 0)) == .success(.open))
        #expect(deep.state.line == "310/5/0")
        #expect(deep.apply(Self.tr("g1", -1, 1)) == .success(.open))
        #expect(deep.state.line == "210/5/0")
        #expect(Self.outcomeText(deep.apply(.commit(tick: 2))) == "failedCommit:missing:2.-1")
    }

    @Test func us2AS3BudgetSpentRefusesEveryEditAndUndoStillWorks() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        var play: Play = Play(level: level)
        var prints: [String] = [play.fingerprint]
        let lines: [String] = ["01/1/1", "11/1/1", "21/1/1", "31/1/1", "41/1/1", "51/1/1"]
        for tick in 0..<6 {
            #expect(play.apply(Self.tr("g1", 1, tick)) == .success(.open))
            #expect(play.state.line == lines[tick])
            prints.append(play.fingerprint)
        }
        #expect(play.edits == 6)
        #expect(play.state.line == Self.smallStart)
        let before: Play = play
        // Every legal edit of the start is refused for the budget, with the flash cue.
        let edits: [Edit] = Geode.moves(level, play.state)
        #expect(edits.count == 8)
        for edit in edits {
            let result: Result<Outcome, ActionRejected> = play.apply(Self.action(edit, 6))
            #expect(result == .failure(ActionRejected(reason: .budgetExhausted)), "\(edit)")
            #expect(Self.rejection(result)?.cue == .flashBudget, "\(edit)")
            #expect(play == before, "\(edit)")
        }
        // Commit, restart, undo and redo are never refused for the budget; undo refunds one edit each.
        #expect(Self.outcomeText(play.apply(.commit(tick: 6))) == "failedCommit:" + Self.startMissing)
        #expect(play.edits == 6)
        for step in 0..<6 {
            #expect(play.apply(.undo(tick: 7 + step)) == .success(.open))
            #expect(play.edits == 5 - step)
            #expect(play.fingerprint == prints[5 - step])
        }
        #expect(play.apply(.undo(tick: 13)) == .failure(ActionRejected(reason: .nothingToUndo)))
        #expect(play.apply(.redo(tick: 13)) == .success(.open))
        #expect(play.edits == 1)
        #expect(play.fingerprint == prints[1])
    }

    @Test func us4AS1UndoingTwoEditsRestoresTheStartAndRedoReplays() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let start: String = play.fingerprint
        #expect(play.apply(Self.tr("g1", -1, 0)) == .success(.open))
        let one: String = play.fingerprint
        #expect(play.apply(Self.tr("g2", 1, 1)) == .success(.open))
        let two: String = play.fingerprint
        #expect(play.state.line == "42/1/1")
        #expect(play.apply(.undo(tick: 2)) == .success(.open))
        #expect(play.fingerprint == one)
        #expect(play.apply(.undo(tick: 3)) == .success(.open))
        #expect(play.fingerprint == start)
        #expect(play.state.line == Self.smallStart)
        #expect(play.edits == 0)
        #expect(!play.canUndo)
        #expect(play.canRedo)
        #expect(play.apply(.redo(tick: 4)) == .success(.open))
        #expect(play.fingerprint == one)
        #expect(play.apply(.redo(tick: 5)) == .success(.open))
        #expect(play.fingerprint == two)
        #expect(!play.canRedo)
    }

    @Test func us4AS2FailedCommitLeavesStateEditsAndHistoryAndPlayOpen() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        let witness: [Action] = Self.witness(from: 0)
        for index in 0..<3 {
            #expect(play.apply(witness[index]) == .success(.open))
            #expect(play.state.line == Self.witnessLines[index])
        }
        #expect(play.apply(.undo(tick: 3)) == .success(.open))
        let before: Play = play
        #expect(play.apply(.commit(tick: 4)) == .success(.failedCommit(Self.missing)))
        #expect(play.state == before.state)
        #expect(play.edits == before.edits)
        #expect(play.canUndo == before.canUndo)
        #expect(play.canRedo == before.canRedo)
        #expect(play.canRedo)
        #expect(!play.outcome.hasEnded)
        #expect(play.outcome.canonicalText == "failedCommit:missing:2.-1")
        #expect(play.fingerprint != before.fingerprint)
        // A repeated commit gives the same judgement; the redo list survives both commits.
        #expect(play.apply(.commit(tick: 5)) == .success(.failedCommit(Self.missing)))
        #expect(play.apply(.redo(tick: 6)) == .success(.open))
        #expect(play.state.line == Self.witnessLines[2])
        #expect(play.apply(.commit(tick: 7)) == .success(.failedCommit(Self.excess)))
        #expect(play.outcome.canonicalText == "failedCommit:excess:-2.2")
        // The next accepted action reopens play.
        #expect(play.apply(.undo(tick: 8)) == .success(.open))
        #expect(play.fingerprint == before.fingerprint)
    }

    @Test func commitOutcomesAndEditCosts() throws {
        let level: Level = try Fixture.fxSmall()
        var play: Play = Play(level: level)
        let witness: [Action] = Self.witness(from: 0)
        for index in 0..<witness.count {
            let edits: Int = play.edits
            #expect(play.apply(witness[index]) == .success(.open))
            #expect(play.edits == edits + 1)
            #expect(play.state.line == Self.witnessLines[index])
            #expect(Geode.physicalJudge(level, play.state).canonicalText == Self.witnessTexts[index])
            #expect(Plain.judgeText(level, play.state) == Self.witnessTexts[index])
        }
        // A free action costs nothing: commit (failed or not), undo refunds, redo re-spends, restart resets.
        var copy: Play = play
        #expect(copy.apply(.undo(tick: 4)) == .success(.open))
        #expect(copy.edits == 3)
        #expect(copy.apply(.commit(tick: 5)) == .success(.failedCommit(Self.excess)))
        #expect(copy.edits == 3)
        #expect(copy.apply(.redo(tick: 6)) == .success(.open))
        #expect(copy.edits == 4)
        #expect(copy.apply(.restart(tick: 7)) == .success(.open))
        #expect(copy.edits == 0)
        // The solving commit ends play.
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        #expect(play.outcome.hasEnded)
        #expect(play.edits == 4)
        #expect(play.state.line == "43/2/1")
        // A commit with the budget spent: `r03-g25-tight` (budget 1) fails, then solves after undo and a turn.
        var tight: Play = Play(level: try Fixture.tight())
        #expect(tight.apply(Self.sc(1, 0)) == .success(.open))
        #expect(tight.edits == 1)
        let tightMissing: Judgement = .missing(Cell(q: 0, r: -2))
        #expect(tight.apply(.commit(tick: 1)) == .success(.failedCommit(tightMissing)))
        #expect(tight.apply(Self.tr("g2", -1, 2)) == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(tight.apply(.undo(tick: 2)) == .success(.open))
        #expect(tight.apply(Self.tr("g2", -1, 3)) == .success(.open))
        #expect(tight.state.line == "12/0/1")
        #expect(tight.edits == tight.level.budget)
        #expect(tight.apply(.commit(tick: 4)) == .success(.solved))
        // The solo level's 3-edit solution (the locked ring never moves).
        var solo: Play = Play(level: try Fixture.solo())
        #expect(solo.apply(Self.tc(-1, 0)) == .success(.open))
        #expect(solo.state.line == "20/4/-1")
        #expect(solo.apply(.commit(tick: 1)) == .success(.failedCommit(.excess(Cell(q: -1, r: 2)))))
        #expect(solo.apply(Self.tc(-1, 2)) == .success(.open))
        #expect(solo.apply(Self.sc(1, 3)) == .success(.open))
        #expect(solo.state.line == "20/3/0")
        #expect(solo.apply(.commit(tick: 4)) == .success(.solved))
    }

    @Test func everyActionAfterASolvedCommitIsLevelEnded() throws {
        var play: Play = Play(level: try Fixture.fxSmall())
        for action in Self.witness(from: 0) { #expect(play.apply(action) == .success(.open)) }
        #expect(play.apply(.commit(tick: 4)) == .success(.solved))
        let ended: Play = play
        let actions: [Action] = [
            Self.tr("g1", 1, 5), Self.tc(1, 5), Self.sc(-1, 5), .undo(tick: 5), .redo(tick: 5), .restart(tick: 5),
            .commit(tick: 5), Self.tr("x", 9, -1), .commit(tick: 4),
        ]
        for action in actions {
            let result: Result<Outcome, ActionRejected> = play.apply(action)
            #expect(result == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(Self.rejection(result)?.cue == ActionRejected.Cue.none, "\(action)")
            #expect(play == ended, "\(action)")
        }
    }

    @Test func certifiedImpossibleLevelsReportImpossible() throws {
        let mass: Level = try Fixture.cxMass()
        var play: Play = Play(level: mass)
        #expect(play.apply(.commit(tick: 0)) == .success(.impossible))
        #expect(play.outcome.hasEnded)
        #expect(play.edits == 0)
        let ended: Play = play
        let endedActions: [Action] = [
            Self.tr("g1", 1, 1), Self.tc(1, 1), Self.sc(1, 1), .undo(tick: 1), .redo(tick: 1), .restart(tick: 1),
            .commit(tick: 1),
        ]
        for action in endedActions {
            #expect(play.apply(action) == .failure(ActionRejected(reason: .levelEnded)), "\(action)")
            #expect(play == ended, "\(action)")
        }
        // The other two counterexamples report impossible at their start too.
        let others: [Level] = [try Fixture.cxShape(), try Fixture.cxCleave()]
        for level in others {
            #expect(level.certifiedImpossible, "\(level.id)")
            var other: Play = Play(level: level)
            #expect(other.apply(.commit(tick: 0)) == .success(.impossible), "\(level.id)")
            #expect(other.outcome.canonicalText == "impossible", "\(level.id)")
        }
    }

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.fxSmall()
        let start: String = Play(level: level).fingerprint
        var cases: Int = 0
        // 1. An edit and its undo.
        var p1: Play = Play(level: level)
        #expect(p1.apply(Self.tr("g1", -1, 0)) == .success(.open))
        let afterEdit: String = p1.fingerprint
        #expect(p1.apply(.undo(tick: 1)) == .success(.open))
        #expect(p1.fingerprint == start)
        cases += 1
        // 2. Its redo.
        #expect(p1.apply(.redo(tick: 2)) == .success(.open))
        #expect(p1.fingerprint == afterEdit)
        cases += 1
        // 3. A restart at the start leaves the fingerprint and is one undoable step.
        var p3: Play = Play(level: level)
        #expect(p3.apply(.restart(tick: 0)) == .success(.open))
        #expect(p3.fingerprint == start)
        #expect(p3.canUndo)
        #expect(p3.apply(.undo(tick: 1)) == .success(.open))
        #expect(p3.fingerprint == start)
        #expect(p3.canRedo)
        cases += 1
        // 4. A restart after two edits, and the undone restart.
        var p4: Play = Play(level: level)
        #expect(p4.apply(Self.tr("g1", -1, 0)) == .success(.open))
        #expect(p4.apply(Self.tr("g2", 1, 1)) == .success(.open))
        let twoEdits: String = p4.fingerprint
        #expect(p4.apply(.restart(tick: 2)) == .success(.open))
        #expect(p4.fingerprint == start)
        #expect(p4.edits == 0)
        #expect(p4.apply(.undo(tick: 3)) == .success(.open))
        #expect(p4.fingerprint == twoEdits)
        #expect(p4.state.line == "42/1/1")
        cases += 1
        // 5. The redone restart.
        #expect(p4.apply(.redo(tick: 4)) == .success(.open))
        #expect(p4.fingerprint == start)
        cases += 1
        // 6. Redo cleared by a new edit.
        var p6: Play = Play(level: level)
        #expect(p6.apply(Self.tr("g1", -1, 0)) == .success(.open))
        #expect(p6.apply(.undo(tick: 1)) == .success(.open))
        #expect(p6.canRedo)
        #expect(p6.apply(Self.sc(-1, 2)) == .success(.open))
        #expect(!p6.canRedo)
        #expect(p6.apply(.redo(tick: 3)) == .failure(ActionRejected(reason: .nothingToRedo)))
        cases += 1
        // 7. Redo cleared by a restart.
        var p7: Play = Play(level: level)
        #expect(p7.apply(Self.tr("g1", -1, 0)) == .success(.open))
        #expect(p7.apply(.undo(tick: 1)) == .success(.open))
        #expect(p7.apply(.restart(tick: 2)) == .success(.open))
        #expect(p7.apply(.redo(tick: 3)) == .failure(ActionRejected(reason: .nothingToRedo)))
        #expect(p7.fingerprint == start)
        cases += 1
        // 8. Undo after a failed commit returns to the state before the last edit, outcome open.
        var p8: Play = Play(level: level)
        #expect(p8.apply(Self.tr("g1", -1, 0)) == .success(.open))
        #expect(Self.outcomeText(p8.apply(.commit(tick: 1))) == "failedCommit:" + Self.startMissing)
        #expect(p8.fingerprint != afterEdit)
        #expect(p8.apply(.undo(tick: 2)) == .success(.open))
        #expect(p8.fingerprint == start)
        cases += 1
        // 9. Redo after it gives the open fingerprint, not the failed commit's.
        #expect(p8.apply(.redo(tick: 3)) == .success(.open))
        #expect(p8.fingerprint == afterEdit)
        cases += 1
        // 10 and 11. A chain of six edits undone one by one and redone one by one.
        var p10: Play = Play(level: level)
        let chain: [Action] = [
            Self.tr("g1", -1, 0), Self.tr("g2", 1, 1), Self.tr("g2", 1, 2), Self.tc(-1, 3), Self.sc(-1, 4),
            Self.tc(1, 5),
        ]
        let chainLines: [String] = ["41/1/1", "42/1/1", "43/1/1", "43/0/1", "43/0/0", "43/1/0"]
        var prints: [String] = [start]
        for index in 0..<chain.count {
            #expect(p10.apply(chain[index]) == .success(.open))
            #expect(p10.state.line == chainLines[index])
            prints.append(p10.fingerprint)
        }
        #expect(Set(prints).count == 7)
        for step in 0..<6 {
            #expect(p10.apply(.undo(tick: 6 + step)) == .success(.open))
            #expect(p10.fingerprint == prints[5 - step])
        }
        cases += 1
        for step in 0..<6 {
            #expect(p10.apply(.redo(tick: 12 + step)) == .success(.open))
            #expect(p10.fingerprint == prints[step + 1])
        }
        cases += 1
        // 12. Empty lists at the start.
        var p12: Play = Play(level: level)
        #expect(p12.apply(.undo(tick: 0)) == .failure(ActionRejected(reason: .nothingToUndo)))
        #expect(p12.apply(.redo(tick: 0)) == .failure(ActionRejected(reason: .nothingToRedo)))
        #expect(p12.fingerprint == start)
        cases += 1
        #expect(cases == 12)
        #expect(cases >= 10)
    }

    @Test func sameActionsOnDifferentTicksGiveTheSameFingerprints() throws {
        // Map every tick of the two non-negative script parts through t ↦ 3t + 7 (strictly increasing, so every
        // acceptance and stale tick is kept; the one negative tick there is refused as levelEnded either way): the
        // fingerprints after each action are the same.
        let parts: [([ScriptStep], Level)] = try Self.parts()
        for partIndex in 0..<2 {
            let steps: [ScriptStep] = parts[partIndex].0
            var plain: Play = Play(level: parts[partIndex].1)
            var shifted: Play = Play(level: parts[partIndex].1)
            for step in steps {
                let moved: Action = Self.shifted(step.action)
                #expect(moved.tick == 3 * step.action.tick + 7)
                let a: Result<Outcome, ActionRejected> = plain.apply(step.action)
                let b: Result<Outcome, ActionRejected> = shifted.apply(moved)
                #expect(a == b, "\(step.action)")
                #expect(plain.fingerprint == shifted.fingerprint, "\(step.action)")
                if let tick = plain.tick { #expect(shifted.tick == 3 * tick + 7) }
            }
        }
        // Two plays reaching one state by different ticks agree; another level's play differs.
        var early: Play = Play(level: try Fixture.fxSmall())
        var late: Play = Play(level: try Fixture.fxSmall())
        #expect(early.apply(Self.tr("g1", -1, 0)) == .success(.open))
        #expect(late.apply(Self.tr("g1", -1, 1_000)) == .success(.open))
        #expect(early.fingerprint == late.fingerprint)
        #expect(early != late)
        // cx-mass shares fx-small's crystals and start but not its target: another level fingerprint.
        let other: Play = Play(level: try Fixture.cxMass())
        #expect(other.fingerprint != Play(level: try Fixture.fxSmall()).fingerprint)
    }

    /// `action` with its tick mapped through t ↦ 3t + 7.
    static func shifted(_ action: Action) -> Action {
        let tick: Int = 3 * action.tick + 7
        switch action {
        case .turnRing(let ring, let step, _): return .turnRing(ring: ring, step: step, tick: tick)
        case .turnCut(let step, _): return .turnCut(step: step, tick: tick)
        case .shiftCut(let step, _): return .shiftCut(step: step, tick: tick)
        case .undo: return .undo(tick: tick)
        case .redo: return .redo(tick: tick)
        case .restart: return .restart(tick: tick)
        case .commit: return .commit(tick: tick)
        }
    }

    @Test func outcomeTextsAndEndings() {
        let outcomes: [Outcome] = [.open, .failedCommit(Self.missing), .failedCommit(Self.excess), .solved, .impossible]
        let texts: [String] = [
            "open", "failedCommit:missing:2.-1", "failedCommit:excess:-2.2", "solved", "impossible",
        ]
        let ended: [Bool] = [false, false, false, true, true]
        for index in 0..<outcomes.count {
            #expect(outcomes[index].canonicalText == texts[index])
            #expect(outcomes[index].hasEnded == ended[index])
        }
        #expect(Set(texts).count == texts.count)
    }

    @Test func actionsRoundTripThroughJSON() throws {
        let actions: [Action] = [
            Self.tr("g1", 1, 0), Self.tr("g2", -1, 1), Self.tc(1, 2), Self.sc(-1, 3), .undo(tick: 4), .redo(tick: 5),
            .restart(tick: 6), .commit(tick: 7), Self.tr("", 9, 8),
        ]
        let data: Data = try JSONEncoder().encode(actions)
        let decoded: [Action] = try JSONDecoder().decode([Action].self, from: data)
        #expect(decoded == actions)
    }
}
