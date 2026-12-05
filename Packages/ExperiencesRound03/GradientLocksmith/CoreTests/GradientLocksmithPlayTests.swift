// GradientLocksmithPlayTests — feature R03-G06-01 T-R03G0601-011 (agent C) (FR-R03G0601-008, 009, 011; User
// Stories 2, 3 and 4; SC-R03G0601-003, 005; clarifications 2, 3 and 4; spec §Invalid action, edge cases "Stale
// actions" and "Ended level"; contracts/gradient-locksmith-core.md). The play of a Gradient Locksmith level: a fixed
// script of 50 actions gives exactly the expected states and rejections (all 9 rejection reasons, each with its cue
// of spec §Invalid action, and every rejection leaves the state and its fingerprint unchanged; wheels −1 and W are
// `unknownControl`, as is a control that is not the action's canonical id); the validation order (ended, stale,
// control, wheel, kind, direction, budget); US2 AS1–AS4 and US3 AS1–AS2 exactly as written; a commit gives solved,
// blocked(.pinUnmet), blocked(.conflict), failed(.noMovesLeft) and, on a certifiedImpossible level,
// failed(.impossible); a turn costs 1 move however many wheels it drags, the others none; a turn that opens the lock
// leaves the status `playing`; undo, redo and restart restore exact fingerprints (13 cases: undo of a turn that
// dragged a geared wheel, undo from failed and from solved, an undone restart, redo cleared by a new turn and by a
// restart); the fingerprint ignores the last tick only. The SHA-256 of the script's state fingerprints, each followed
// by LF, is pinned (FR-R03G0601-011 replay).
//
// Pinning rule (tasks.md T-R03G0601-011): a pinned value "RECORD" prints the computed value and records an issue;
// the lead pins the value after two host runs agree.
//
// Fixture levels (`LocksmithPlayFixture`), built from the contract only; every judgement below was checked by an
// independent enumeration, and `fixtureJudgementsAreAsTheTestsAssume` repeats it with plain integer arithmetic.
// - `small`: the spec's certified fixture `r03-g06-fx-small` (S = 4; wheel 0 fixed 0 3 6 9, wheel 1 free 7 5 3 6,
//   wheel 2 free 11 8 3 1; pins (0, 0, δ 6) and (1, 2, δ 6); budget 6). Only offsets (0, 1, 2) open; the start is
//   pinUnmet(0, 0); (0, 1, 1) and (0, 1, 0) are pinUnmet(1, 2).
// - `counterexample1` (spec counterexample 1, S = 6): offset 5 lights the pin but is conflict(0, 1) (and (0, 4)
//   in the list); offset 3 is the only open setting.
// - `counterexample2` (spec counterexample 2, S = 4, certifiedImpossible): no setting opens.
// - `counterexample3` (spec counterexample 3, S = 6; wheel 3 geared on wheel 1 with sign −1): a turn of wheel 1 by +1
//   gives (0, 1, 0, 5); the only open setting is (0, 3, 0, 3).
// - `script` (S = 4, budget 6): wheel 0 fixed 0 3 6 9; wheel 1 free 10 11 7 11; wheel 2 fixed 5 11 1 7 (a non-core
//   fixed wheel on both sides of a pin); wheel 3 geared on wheel 1 with sign −1, painting 4 2 4 8; pins (1, 2, δ 2)
//   and (2, 1, δ 5). Its offsets are (0, r, 0, −r mod 4): r = 0 pinUnmet(1, 2), r = 1 conflict(1, 3) with both pins
//   holding, r = 2 pinUnmet(1, 2), r = 3 open.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
@testable import GradientLocksmithCore

/// The fixture levels of the play and puzzle tests (see the file header of `GradientLocksmithPlayTests`).
enum LocksmithPlayFixture {
    /// A wheel of the given painting (hues 0 … 11), kind, driver, sign and start.
    static func wheel(_ hues: [Int], _ kind: WheelKind, driver: Int? = nil, sign: Int? = nil,
                      start: Int = 0) -> LockWheel {
        var steps: [HueStep] = []
        for hue in hues { steps.append(HueStep(wrapping: hue)) }
        return LockWheel(hues: steps, kind: kind, driver: driver, sign: sign, start: start)
    }

    /// A pin on `seam` at `spoke` with difference `delta`.
    static func pin(_ seam: Int, _ spoke: Int, _ delta: Int) -> LockPin {
        LockPin(seam: seam, spoke: spoke, delta: delta)
    }

    /// Offsets of the given values in wheel order.
    static func offsets(_ values: [Int]) -> LockOffsets {
        LockOffsets(wheels: values)
    }

    /// The spec's certified fixture `r03-g06-fx-small` with the given id, budget and impossibility flag.
    static func small(id: String = "r03-g06-fx-small", budget: Int = 6,
                      impossible: Bool = false) throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [
            wheel([0, 3, 6, 9], .fixed), wheel([7, 5, 3, 6], .free), wheel([11, 8, 3, 1], .free),
        ]
        return try GradientLocksmithLevel(id: id, sectors: 4, wheels: wheels, pins: [pin(0, 0, 6), pin(1, 2, 6)],
                                          budget: budget, certifiedImpossible: impossible)
    }

    /// Spec counterexample 1 (lit pins are not an open lock).
    static func counterexample1(id: String, budget: Int = 6) throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [wheel([0, 2, 4, 6, 8, 10], .fixed), wheel([1, 6, 2, 6, 7, 8], .free)]
        return try GradientLocksmithLevel(id: id, sectors: 6, wheels: wheels, pins: [pin(0, 0, 6)], budget: budget)
    }

    /// Spec counterexample 2 (each pin can be lit, never both), carrying its impossibility certificate.
    static func counterexample2(id: String) throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [
            wheel([0, 3, 6, 9], .fixed), wheel([5, 1, 7, 10], .free), wheel([2, 4, 8, 11], .free),
        ]
        return try GradientLocksmithLevel(id: id, sectors: 4, wheels: wheels, pins: [pin(0, 0, 1), pin(0, 1, 2)],
                                          budget: 8, certifiedImpossible: true)
    }

    /// Spec counterexample 3 (the gear defeats the greedy order).
    static func counterexample3(id: String, budget: Int = 10) throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [
            wheel([0, 2, 4, 6, 8, 10], .fixed), wheel([10, 6, 9, 10, 0, 9], .free),
            wheel([0, 1, 11, 8, 2, 10], .free), wheel([4, 0, 11, 3, 5, 9], .geared, driver: 1, sign: -1),
        ]
        let pins: [LockPin] = [pin(0, 0, 10), pin(1, 2, 2), pin(2, 4, 10)]
        return try GradientLocksmithLevel(id: id, sectors: 6, wheels: wheels, pins: pins, budget: budget)
    }

    /// The script level (file header).
    static func script(id: String = "gl-play-script", budget: Int = 6) throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [
            wheel([0, 3, 6, 9], .fixed), wheel([10, 11, 7, 11], .free), wheel([5, 11, 1, 7], .fixed),
            wheel([4, 2, 4, 8], .geared, driver: 1, sign: -1),
        ]
        return try GradientLocksmithLevel(id: id, sectors: 4, wheels: wheels, pins: [pin(1, 2, 2), pin(2, 1, 5)],
                                          budget: budget)
    }

    /// The status of a commit on the script level at r = 0 or r = 2, and on fx-small's (0, 1, 1).
    static let pin12: LockStatus = .blocked(.pinUnmet(seam: 1, spoke: 2))
    /// The status of a commit on the script level at r = 1.
    static let conflict13: LockStatus = .blocked(.conflict(seam: 1, spoke: 3))
}

/// An independent evaluation of a lock with plain integer arithmetic (no lock code).
enum LocksmithPlayRecompute {
    /// The hue wheel `wheel` shows at `spoke` with `offsets`: its painting at (spoke − offset) mod S.
    static func shown(_ level: GradientLocksmithLevel, _ offsets: [Int], _ wheel: Int, _ spoke: Int) -> Int {
        let sectors: Int = level.sectors
        let index: Int = ((spoke - offsets[wheel]) % sectors + sectors) % sectors
        return level.wheels[wheel].hues[index].rawValue
    }

    /// The one reason by brute force: the first pin (pin order) whose outer hue is not inner + δ mod 12, else the
    /// first unpinned seam place (seam-major, then spoke) showing one hue on both sides; nil when open.
    static func reason(_ level: GradientLocksmithLevel, _ offsets: [Int]) -> LockReason? {
        for pin in level.pins {
            let inner: Int = shown(level, offsets, pin.seam, pin.spoke)
            let outer: Int = shown(level, offsets, pin.seam + 1, pin.spoke)
            if outer != (inner + pin.delta) % 12 { return .pinUnmet(seam: pin.seam, spoke: pin.spoke) }
        }
        for seam in 0..<(level.wheels.count - 1) {
            for spoke in 0..<level.sectors {
                var pinned: Bool = false
                for pin in level.pins where pin.seam == seam && pin.spoke == spoke { pinned = true }
                if pinned { continue }
                if shown(level, offsets, seam, spoke) == shown(level, offsets, seam + 1, spoke) {
                    return .conflict(seam: seam, spoke: spoke)
                }
            }
        }
        return nil
    }
}

@Suite struct GradientLocksmithPlayTests {
    /// The SHA-256 of the fixed script's state fingerprints, each followed by LF (T-R03G0601-011, FR-R03G0601-011):
    /// one value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "2f068b6b102a19c8f932d268b176cd216f4147da3322d3a2ff6e82e3e1c67cbb"

    typealias Action = GradientLocksmithAction
    typealias Play = GradientLocksmithPlay
    typealias State = GradientLocksmithState
    typealias Level = GradientLocksmithLevel
    typealias Fixture = LocksmithPlayFixture
    typealias Recompute = LocksmithPlayRecompute

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the offsets, moves spent, status and last tick.
        case state(offsets: [Int], moves: Int, status: LockStatus, tick: Int)
        /// Refused with this reason and cue.
        case rejected(LockRejectReason, LockCue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// A turn of `wheel` by `direction` on `tick` with its canonical control, or `control` when given.
    static func turnAt(_ wheel: Int, _ direction: Int, _ tick: Int, control: String? = nil) -> Action {
        .turn(wheel: wheel, direction: direction, control: control ?? Action.controlID(wheel: wheel), tick: tick)
    }

    /// An undo on `tick` (control `undo` unless given).
    static func undoAt(_ tick: Int, control: String = "undo") -> Action { .undo(control: control, tick: tick) }

    /// A redo on `tick` (control `redo` unless given).
    static func redoAt(_ tick: Int, control: String = "redo") -> Action { .redo(control: control, tick: tick) }

    /// A restart on `tick` (control `restart` unless given).
    static func restartAt(_ tick: Int, control: String = "restart") -> Action {
        .restart(control: control, tick: tick)
    }

    /// A commit on `tick` (control `commit` unless given).
    static func commitAt(_ tick: Int, control: String = "commit") -> Action { .commit(control: control, tick: tick) }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ offsets: [Int], _ moves: Int, _ status: LockStatus,
                       _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(offsets: offsets, moves: moves, status: status, tick: tick))
    }

    /// A refused scripted action.
    static func reject(_ action: Action, _ reason: LockRejectReason, _ cue: LockCue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The fixed script on the script level of budget 6 (start offsets (0, 0, 0, 0)).
    static func script() -> [ScriptStep] {
        let pin12: LockStatus = Fixture.pin12
        let conflict: LockStatus = Fixture.conflict13
        let failed: LockStatus = .failed(.noMovesLeft)
        let shake: LockCue = .shakeWheel
        let start: [Int] = [0, 0, 0, 0]
        let one: [Int] = [0, 1, 0, 3]
        let two: [Int] = [0, 2, 0, 2]
        let open: [Int] = [0, 3, 0, 1]
        var s: [ScriptStep] = []
        s.append(reject(undoAt(0), .nothingToUndo, .none))
        s.append(reject(redoAt(0), .nothingToRedo, .none))
        s.append(accept(commitAt(0), start, 0, pin12, 0))
        // US2 AS3: the core and the other fixed wheel; the geared wheel points at its driver.
        s.append(reject(turnAt(0, 1, 1), .fixedWheel, .lockWheel))
        s.append(reject(turnAt(2, 1, 1), .fixedWheel, .lockWheel))
        s.append(reject(turnAt(3, 1, 1), .gearedWheel, .showDriver(wheel: 1)))
        // Wheels −1 and W, and controls that are not the canonical id.
        s.append(reject(turnAt(-1, 1, 1), .unknownControl, shake))
        s.append(reject(turnAt(4, 1, 1), .unknownControl, shake))
        s.append(reject(turnAt(1, 1, 1, control: "wheel.2"), .unknownControl, shake))
        s.append(reject(undoAt(1, control: "redo"), .unknownControl, shake))
        s.append(reject(turnAt(1, 0, 1), .badDirection, shake))
        s.append(reject(turnAt(1, 2, 1), .badDirection, shake))
        // A turn from blocked returns to playing; a commit at r = 1 is a conflict with both pins holding.
        s.append(accept(turnAt(1, 1, 1), one, 1, .playing, 1))
        s.append(accept(commitAt(2), one, 1, conflict, 2))
        s.append(reject(turnAt(1, 1, 0), .staleTick, .none))
        s.append(reject(undoAt(1), .staleTick, .none))
        // Order: kind before direction, stale before control and wheel.
        s.append(reject(turnAt(0, 0, 2), .fixedWheel, .lockWheel))
        s.append(reject(turnAt(3, 5, 2), .gearedWheel, .showDriver(wheel: 1)))
        s.append(reject(turnAt(9, 0, 1), .staleTick, .none))
        // Two turns back the other way: the second opens the lock and the status stays playing (clarification 2).
        s.append(accept(turnAt(1, -1, 3), start, 2, .playing, 3))
        s.append(accept(turnAt(1, -1, 3), open, 3, .playing, 3))
        s.append(accept(commitAt(4), open, 3, .solved, 4))
        s.append(reject(turnAt(1, 1, 5), .levelEnded, .none))
        s.append(reject(commitAt(5), .levelEnded, .none))
        s.append(reject(turnAt(-1, 0, 0), .levelEnded, .none))
        // Undo from solved returns to the offsets before the solving commit, then further back.
        s.append(accept(undoAt(5), open, 3, .playing, 5))
        s.append(accept(undoAt(5), start, 2, .playing, 5))
        s.append(accept(redoAt(6), open, 3, .playing, 6))
        // A new turn clears redo.
        s.append(accept(turnAt(1, 1, 6), start, 4, .playing, 6))
        s.append(reject(redoAt(6), .nothingToRedo, .none))
        s.append(accept(turnAt(1, 1, 7), one, 5, .playing, 7))
        s.append(accept(turnAt(1, 1, 7), two, 6, .playing, 7))
        // 6 of 6 moves spent: turns are refused, the status stays playing (clarification 3); kind and direction first.
        s.append(reject(turnAt(1, 1, 8), .budgetExhausted, .flashBudget))
        s.append(reject(turnAt(0, 1, 8), .fixedWheel, .lockWheel))
        s.append(reject(turnAt(1, 0, 8), .badDirection, shake))
        s.append(accept(commitAt(8), two, 6, failed, 8))
        s.append(reject(turnAt(1, 1, 9), .levelEnded, .none))
        s.append(reject(commitAt(9), .levelEnded, .none))
        // Undo from failed, redo back, then an undone restart (clarification 4).
        s.append(accept(undoAt(9), two, 6, .playing, 9))
        s.append(accept(redoAt(9), two, 6, failed, 9))
        s.append(accept(restartAt(10), start, 0, .playing, 10))
        s.append(accept(undoAt(10), two, 6, failed, 10))
        s.append(accept(redoAt(11), start, 0, .playing, 11))
        s.append(reject(redoAt(11), .nothingToRedo, .none))
        s.append(accept(turnAt(1, -1, 12), open, 1, .playing, 12))
        s.append(reject(restartAt(12, control: "commit"), .unknownControl, shake))
        s.append(accept(restartAt(12), start, 0, .playing, 12))
        s.append(reject(commitAt(12, control: "turn"), .unknownControl, shake))
        s.append(accept(commitAt(12), start, 0, pin12, 12))
        s.append(reject(undoAt(2), .staleTick, .none))
        return s
    }

    @Test func fixtureJudgementsAreAsTheTestsAssume() throws {
        let level: Level = try Fixture.script()
        #expect(level.freeWheels == [1])
        let reasons: [LockReason?] = [
            .pinUnmet(seam: 1, spoke: 2), .conflict(seam: 1, spoke: 3), .pinUnmet(seam: 1, spoke: 2), nil,
        ]
        for r in 0..<4 {
            let values: [Int] = [0, r, 0, (4 - r) % 4]
            let judgement: LockJudgement = GradientLocksmithLock.judge(level, offsets: Fixture.offsets(values))
            #expect(Recompute.reason(level, values) == reasons[r], "script r \(r)")
            #expect(judgement.reason == reasons[r], "script r \(r)")
            #expect(judgement.isOpen == (reasons[r] == nil), "script r \(r)")
            var turned: LockOffsets = level.startOffsets
            for _ in 0..<r { turned = GradientLocksmithLock.turned(level, offsets: turned, wheel: 1, by: 1) }
            #expect(turned == Fixture.offsets(values), "script r \(r)")
        }
        // At r = 1 both pins hold; the conflict alone blocks.
        let pins: [LockPinState] = GradientLocksmithLock.judge(level, offsets: Fixture.offsets([0, 1, 0, 3])).pins
        #expect(pins.count == 2)
        for state in pins { #expect(state.holds) }

        let small: Level = try Fixture.small()
        var open: [[Int]] = []
        for a in 0..<4 {
            for b in 0..<4 {
                let values: [Int] = [0, a, b]
                let judged: LockReason? = GradientLocksmithLock.judge(small, offsets: Fixture.offsets(values)).reason
                #expect(judged == Recompute.reason(small, values), "small \(values)")
                if judged == nil { open.append(values) }
            }
        }
        #expect(open == [[0, 1, 2]])
        #expect(Recompute.reason(small, [0, 0, 0]) == .pinUnmet(seam: 0, spoke: 0))

        let impossible: Level = try Fixture.counterexample2(id: "gl-play-cx2")
        for a in 0..<4 {
            for b in 0..<4 {
                #expect(Recompute.reason(impossible, [0, a, b]) != nil, "cx2 \(a) \(b)")
            }
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.script(id: "gl-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.state.levelFingerprint == level.fingerprint)
        #expect(play.state.offsets == level.startOffsets)
        #expect(play.state.offsets == Fixture.offsets([0, 0, 0, 0]))
        #expect(play.state.movesSpent == 0)
        #expect(play.state.lastTick == 0)
        #expect(play.state.status == .playing)
        #expect(play.state.fingerprint.count == 64)
        #expect(play.judgement == GradientLocksmithLock.judge(level, offsets: level.startOffsets))
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let level: Level = try Fixture.script()
        let script: [ScriptStep] = Self.script()
        #expect(script.count >= 40)
        #expect(script.count == 50)
        var play: Play = Play(level: level)
        var reasons: Set<LockRejectReason> = []
        var rejections: Int = 0
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: State = play.state
            let beforePrint: String = play.state.fingerprint
            let result: Result<State, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let offsets, let moves, let status, let tick):
                let accepted: State? = try? result.get()
                #expect(accepted == play.state, "action \(index)")
                #expect(play.state.offsets == Fixture.offsets(offsets), "action \(index)")
                #expect(play.state.movesSpent == moves, "action \(index)")
                #expect(play.state.status == status, "action \(index)")
                #expect(play.state.lastTick == tick, "action \(index)")
                #expect(play.state.levelFingerprint == level.fingerprint, "action \(index)")
            case .rejected(let reason, let cue):
                let expected: Result<State, ActionRejected> = .failure(ActionRejected(reason: reason, cue: cue))
                #expect(result == expected, "action \(index)")
                #expect(play.state == before, "action \(index)")
                #expect(play.state.fingerprint == beforePrint, "action \(index)")
                reasons.insert(reason)
                rejections += 1
            }
        }
        #expect(rejections == 29)
        let all: Set<LockRejectReason> = [
            .levelEnded, .staleTick, .unknownControl, .fixedWheel, .gearedWheel, .badDirection, .budgetExhausted,
            .nothingToUndo, .nothingToRedo,
        ]
        #expect(reasons == all)
        #expect(play.level == level)
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let level: Level = try Fixture.script()
        let script: [ScriptStep] = Self.script()
        var first: Play = Play(level: level)
        var second: Play = Play(level: level)
        var prints: [String] = []
        for step in script {
            let a: Result<State, ActionRejected> = first.apply(step.action)
            let b: Result<State, ActionRejected> = second.apply(step.action)
            #expect(a == b)
            let fa: String = first.state.fingerprint
            let fb: String = second.state.fingerprint
            #expect(fa == fb)
            prints.append(fa)
        }
        #expect(prints.count == script.count)
        #expect(first == second)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        if Self.pinnedScriptChain == "RECORD" {
            print("GradientLocksmithPlayTests script chain: \(digest)")
            Issue.record("script chain not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedScriptChain, "the replay's fingerprints are those of every platform")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1TurnOfWheelOneOnTheCertifiedFixture() throws {
        var play: Play = Play(level: try Fixture.small())
        #expect(play.state.offsets == Fixture.offsets([0, 0, 0]))
        let result: Result<State, ActionRejected> = play.apply(Self.turnAt(1, 1, 0))
        let accepted: State? = try? result.get()
        #expect(accepted != nil)
        #expect(play.state.movesSpent == 1)
        #expect(play.state.offsets.wheels[1] == 1)
        #expect(play.state.offsets == Fixture.offsets([0, 1, 0]))
        #expect(play.state.status == .playing)
    }

    @Test func us2AS2GearedWheelNamesItsDriverAndFollowsIt() throws {
        var play: Play = Play(level: try Fixture.counterexample3(id: "gl-us2-as2"))
        let before: State = play.state
        let geared: Result<State, ActionRejected> = play.apply(Self.turnAt(3, 1, 0))
        #expect(geared == .failure(ActionRejected(reason: .gearedWheel, cue: .showDriver(wheel: 1))))
        let gearedBack: Result<State, ActionRejected> = play.apply(Self.turnAt(3, -1, 0))
        #expect(gearedBack == .failure(ActionRejected(reason: .gearedWheel, cue: .showDriver(wheel: 1))))
        #expect(play.state == before)
        let driven: Result<State, ActionRejected> = play.apply(Self.turnAt(1, 1, 0))
        #expect((try? driven.get()) != nil)
        #expect(play.state.offsets.wheels[1] == 1)
        #expect(play.state.offsets.wheels[3] == 5)
        #expect(play.state.offsets == Fixture.offsets([0, 1, 0, 5]))
        #expect(play.state.movesSpent == 1)
    }

    @Test func us2AS3TurningTheCoreIsAFixedWheelOnEveryLock() throws {
        let levels: [Level] = [
            try Fixture.small(), try Fixture.counterexample1(id: "gl-us2-as3-cx1"),
            try Fixture.counterexample2(id: "gl-us2-as3-cx2"), try Fixture.counterexample3(id: "gl-us2-as3-cx3"),
            try Fixture.script(id: "gl-us2-as3-script"),
        ]
        let directions: [Int] = [1, -1]
        for level in levels {
            var play: Play = Play(level: level)
            let before: State = play.state
            for direction in directions {
                let result: Result<State, ActionRejected> = play.apply(Self.turnAt(0, direction, 0))
                #expect(result == .failure(ActionRejected(reason: .fixedWheel, cue: .lockWheel)), "\(level.id)")
                #expect(play.state == before, "\(level.id)")
            }
        }
    }

    @Test func us2AS4BudgetExhaustedUntilCommitWhileUndoRedoAndRestartWork() throws {
        let level: Level = try Fixture.small(id: "gl-us2-as4", budget: 14)
        #expect(level.budget == 14)
        var play: Play = Play(level: level)
        let startPrint: String = play.state.fingerprint
        var prints: [String] = [startPrint]
        for _ in 0..<14 {
            _ = play.apply(Self.turnAt(1, 1, 0))
            prints.append(play.state.fingerprint)
        }
        #expect(play.state.movesSpent == 14)
        #expect(play.state.offsets == Fixture.offsets([0, 2, 0]))
        let before: State = play.state
        let over: Result<State, ActionRejected> = play.apply(Self.turnAt(2, 1, 0))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted, cue: .flashBudget)))
        #expect(play.state == before)
        #expect(play.state.status == .playing)
        let undone: Result<State, ActionRejected> = play.apply(Self.undoAt(0))
        #expect((try? undone.get())?.movesSpent == 13)
        #expect(play.state.fingerprint == prints[13])
        let redone: Result<State, ActionRejected> = play.apply(Self.redoAt(0))
        #expect((try? redone.get())?.movesSpent == 14)
        #expect(play.state.fingerprint == prints[14])
        #expect(play.state.status == .playing)
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? committed.get())?.status == .failed(.noMovesLeft))
        let restarted: Result<State, ActionRejected> = play.apply(Self.restartAt(0))
        #expect((try? restarted.get())?.movesSpent == 0)
        #expect(play.state.fingerprint == startPrint)
    }

    @Test func us3AS1WitnessCommitSolvesWithEveryPinReported() throws {
        let level: Level = try Fixture.small()
        var play: Play = Play(level: level)
        let witness: [Action] = [Self.turnAt(1, 1, 0), Self.turnAt(2, 1, 0), Self.turnAt(2, 1, 0)]
        for action in witness { _ = play.apply(action) }
        #expect(play.state.offsets == Fixture.offsets([0, 1, 2]))
        #expect(play.state.status == .playing)
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(1))
        #expect((try? committed.get())?.status == .solved)
        let judgement: LockJudgement = play.judgement
        #expect(judgement.isOpen)
        #expect(judgement.reason == nil)
        #expect(judgement.conflicts.isEmpty)
        #expect(judgement.pins.count == level.pins.count)
        let inner: [Int] = [0, 5]
        let outer: [Int] = [6, 11]
        for index in 0..<judgement.pins.count {
            let state: LockPinState = judgement.pins[index]
            let pin: LockPin = level.pins[index]
            #expect(state.pin == index)
            #expect(state.holds)
            #expect(state.inner.rawValue == inner[index])
            #expect(state.outer.rawValue == outer[index])
            #expect(state.inner.rawValue == Recompute.shown(level, [0, 1, 2], pin.seam, pin.spoke))
            #expect(state.outer.rawValue == Recompute.shown(level, [0, 1, 2], pin.seam + 1, pin.spoke))
        }
    }

    @Test func us3AS2LitPinWithASeamConflictIsBlockedNeverSolved() throws {
        let level: Level = try Fixture.counterexample1(id: "gl-us3-as2")
        var play: Play = Play(level: level)
        _ = play.apply(Self.turnAt(1, -1, 0))
        #expect(play.state.offsets == Fixture.offsets([0, 5]))
        let judgement: LockJudgement = play.judgement
        #expect(judgement.pins.count == 1)
        #expect(judgement.pins[0].holds)
        #expect(Recompute.shown(level, [0, 5], 0, 1) == 2)
        #expect(Recompute.shown(level, [0, 5], 1, 1) == 2)
        #expect(judgement.conflicts == [.conflict(seam: 0, spoke: 1), .conflict(seam: 0, spoke: 4)])
        #expect(judgement.reason == .conflict(seam: 0, spoke: 1))
        #expect(Recompute.reason(level, [0, 5]) == .conflict(seam: 0, spoke: 1))
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? committed.get())?.status == .blocked(.conflict(seam: 0, spoke: 1)))
        #expect(play.state.status != .solved)
    }

    // MARK: Commit outcomes and costs

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.small(id: "gl-play-commit")
        var play: Play = Play(level: level)
        let free: [Action] = [Self.commitAt(0), Self.undoAt(0), Self.redoAt(0), Self.restartAt(0)]
        for action in free {
            let spent: Int = play.state.movesSpent
            _ = play.apply(action)
            #expect(play.state.movesSpent == spent, "\(action) is free")
        }
        let start: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? start.get())?.status == .blocked(.pinUnmet(seam: 0, spoke: 0)))
        _ = play.apply(Self.turnAt(1, 1, 0))
        #expect(play.state.status == .playing)
        _ = play.apply(Self.turnAt(2, 1, 0))
        let short: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? short.get())?.status == Fixture.pin12)

        // A turn that drags a geared wheel costs 1 move.
        var geared: Play = Play(level: try Fixture.counterexample3(id: "gl-play-drag"))
        _ = geared.apply(Self.turnAt(1, -1, 0))
        #expect(geared.state.offsets == Fixture.offsets([0, 5, 0, 1]))
        #expect(geared.state.movesSpent == 1)

        // A conflict commit.
        var lit: Play = Play(level: try Fixture.counterexample1(id: "gl-play-lit"))
        _ = lit.apply(Self.turnAt(1, -1, 0))
        let conflict: Result<State, ActionRejected> = lit.apply(Self.commitAt(0))
        #expect((try? conflict.get())?.status == .blocked(.conflict(seam: 0, spoke: 1)))

        // Every move spent on a closed lock: the commit fails with noMovesLeft.
        var spent: Play = Play(level: try Fixture.small(id: "gl-play-spent", budget: 1))
        _ = spent.apply(Self.turnAt(2, 1, 0))
        let failed: Result<State, ActionRejected> = spent.apply(Self.commitAt(0))
        #expect((try? failed.get())?.status == .failed(.noMovesLeft))

        // An opening commit with every move spent still solves.
        var tight: Play = Play(level: try Fixture.small(id: "gl-play-tight", budget: 3))
        let witness: [Action] = [Self.turnAt(1, 1, 0), Self.turnAt(2, -1, 0), Self.turnAt(2, -1, 0)]
        for action in witness { _ = tight.apply(action) }
        #expect(tight.state.movesSpent == 3)
        #expect(tight.judgement.isOpen)
        #expect(tight.state.status == .playing)
        let solved: Result<State, ActionRejected> = tight.apply(Self.commitAt(0))
        #expect((try? solved.get())?.status == .solved)

        // The static rule agrees with the play.
        let cases: [([Int], Int, LockStatus)] = [
            ([0, 1, 2], 0, .solved), ([0, 1, 2], 6, .solved), ([0, 0, 0], 5, .blocked(.pinUnmet(seam: 0, spoke: 0))),
            ([0, 1, 1], 2, Fixture.pin12), ([0, 1, 1], 6, .failed(.noMovesLeft)),
        ]
        for item in cases {
            let status: LockStatus = Play.committedStatus(level: level, offsets: Fixture.offsets(item.0),
                                                          movesSpent: item.1)
            #expect(status == item.2, "\(item.0) \(item.1)")
        }
    }

    @Test func certifiedImpossibleLevelFailsWithImpossible() throws {
        let level: Level = try Fixture.counterexample2(id: "gl-play-impossible")
        #expect(level.certifiedImpossible)
        var play: Play = Play(level: level)
        let startPrint: String = play.state.fingerprint
        let committed: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? committed.get())?.status == .failed(.impossible))
        let ended: Result<State, ActionRejected> = play.apply(Self.turnAt(1, 1, 0))
        #expect(ended == .failure(ActionRejected(reason: .levelEnded, cue: .none)))
        _ = play.apply(Self.undoAt(0))
        #expect(play.state.fingerprint == startPrint)
        _ = play.apply(Self.turnAt(1, 1, 0))
        let again: Result<State, ActionRejected> = play.apply(Self.commitAt(0))
        #expect((try? again.get())?.status == .failed(.impossible))

        // The flag wins over an open lock: the fixture's witness fails when the level is so marked.
        var marked: Play = Play(level: try Fixture.small(id: "gl-play-marked", impossible: true))
        let witness: [Action] = [Self.turnAt(1, 1, 0), Self.turnAt(2, 1, 0), Self.turnAt(2, 1, 0)]
        for action in witness { _ = marked.apply(action) }
        #expect(marked.judgement.isOpen)
        let markedCommit: Result<State, ActionRejected> = marked.apply(Self.commitAt(0))
        #expect((try? markedCommit.get())?.status == .failed(.impossible))
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.counterexample3(id: "gl-play-undo")
        var play: Play = Play(level: level)
        let start: String = play.state.fingerprint
        var cases: Int = 0

        _ = play.apply(Self.turnAt(1, 1, 1))
        let dragged: String = play.state.fingerprint
        #expect(play.state.offsets == Fixture.offsets([0, 1, 0, 5]))
        _ = play.apply(Self.undoAt(2))
        #expect(play.state.fingerprint == start)  // 1: undo of a turn that dragged the geared wheel
        #expect(play.state.offsets == Fixture.offsets([0, 0, 0, 0]))
        cases += 1
        _ = play.apply(Self.redoAt(3))
        #expect(play.state.fingerprint == dragged)  // 2: redo restores the geared wheel too
        #expect(play.state.offsets == Fixture.offsets([0, 1, 0, 5]))
        cases += 1
        _ = play.apply(Self.turnAt(2, -1, 4))
        #expect(play.state.offsets == Fixture.offsets([0, 1, 5, 5]))
        #expect(play.state.movesSpent == 2)
        _ = play.apply(Self.undoAt(5))
        #expect(play.state.fingerprint == dragged)  // 3: undo of a turn restores the moves spent
        #expect(play.state.movesSpent == 1)
        cases += 1
        _ = play.apply(Self.commitAt(6))
        #expect(play.state.status == .blocked(.pinUnmet(seam: 0, spoke: 0)))
        let blocked: String = play.state.fingerprint
        #expect(blocked != dragged)
        _ = play.apply(Self.undoAt(6))
        #expect(play.state.fingerprint == dragged)  // 4: undo of a blocked commit
        cases += 1
        _ = play.apply(Self.turnAt(1, 1, 7))
        _ = play.apply(Self.turnAt(1, 1, 7))
        #expect(play.state.offsets == Fixture.offsets([0, 3, 0, 3]))
        #expect(play.state.status == .playing)
        let witness: String = play.state.fingerprint
        _ = play.apply(Self.commitAt(8))
        #expect(play.state.status == .solved)
        let solved: String = play.state.fingerprint
        _ = play.apply(Self.undoAt(9))
        #expect(play.state.fingerprint == witness)  // 5: undo from solved
        #expect(play.state.status == .playing)
        cases += 1
        _ = play.apply(Self.redoAt(9))
        #expect(play.state.fingerprint == solved)  // 6: redo back to solved
        cases += 1
        _ = play.apply(Self.restartAt(10))
        #expect(play.state.fingerprint == start)  // 7: restart from solved
        cases += 1
        _ = play.apply(Self.undoAt(10))
        #expect(play.state.fingerprint == solved)  // 8: an undone restart returns
        cases += 1
        _ = play.apply(Self.redoAt(11))
        #expect(play.state.fingerprint == start)  // 9: redo of a restart
        cases += 1
        _ = play.apply(Self.undoAt(11))
        _ = play.apply(Self.undoAt(11))
        #expect(play.state.fingerprint == witness)
        _ = play.apply(Self.turnAt(2, 1, 12))
        let afterTurn: Result<State, ActionRejected> = play.apply(Self.redoAt(12))
        #expect(afterTurn == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))  // 10: cleared by a turn
        cases += 1
        _ = play.apply(Self.undoAt(12))
        #expect(play.state.fingerprint == witness)
        _ = play.apply(Self.restartAt(13))
        let afterRestart: Result<State, ActionRejected> = play.apply(Self.redoAt(13))
        #expect(afterRestart == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))  // 11: by a restart
        #expect(play.state.fingerprint == start)
        cases += 1

        let short: Level = try Fixture.small(id: "gl-play-undo-failed", budget: 2)
        var failing: Play = Play(level: short)
        let shortStart: String = failing.state.fingerprint
        _ = failing.apply(Self.turnAt(1, 1, 0))
        _ = failing.apply(Self.turnAt(2, 1, 0))
        let spent: String = failing.state.fingerprint
        _ = failing.apply(Self.commitAt(0))
        #expect(failing.state.status == .failed(.noMovesLeft))
        _ = failing.apply(Self.undoAt(0))
        #expect(failing.state.fingerprint == spent)  // 12: undo from failed
        #expect(failing.state.movesSpent == 2)
        #expect(failing.state.offsets == Fixture.offsets([0, 1, 1]))
        cases += 1
        _ = failing.apply(Self.undoAt(0))
        _ = failing.apply(Self.undoAt(0))
        #expect(failing.state.fingerprint == shortStart)  // 13: undo all the way to the start
        let empty: Result<State, ActionRejected> = failing.apply(Self.undoAt(0))
        #expect(empty == .failure(ActionRejected(reason: .nothingToUndo, cue: .none)))
        #expect(failing.state.fingerprint == shortStart)
        cases += 1
        #expect(cases >= 10)
        #expect(play.level == level)
        #expect(failing.level == short)
    }

    @Test func fingerprintIgnoresTheLastTickOnly() throws {
        let level: Level = try Fixture.script(id: "gl-play-tick")
        var early: Play = Play(level: level)
        var late: Play = Play(level: level)
        _ = early.apply(Self.turnAt(1, 1, 1))
        _ = late.apply(Self.turnAt(1, 1, 900))
        #expect(early.state.lastTick != late.state.lastTick)
        #expect(early.state.fingerprint == late.state.fingerprint)
        let base: State = early.state
        let other: [State] = [
            State(levelFingerprint: base.levelFingerprint, offsets: base.offsets, movesSpent: base.movesSpent + 1,
                  lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: base.levelFingerprint, offsets: base.offsets, movesSpent: base.movesSpent,
                  lastTick: base.lastTick, status: .solved),
            State(levelFingerprint: base.levelFingerprint, offsets: base.offsets, movesSpent: base.movesSpent,
                  lastTick: base.lastTick, status: Fixture.conflict13),
            State(levelFingerprint: base.levelFingerprint, offsets: level.startOffsets, movesSpent: base.movesSpent,
                  lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: base.levelFingerprint, offsets: Fixture.offsets([0, 1, 0, 0]),
                  movesSpent: base.movesSpent, lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: String(repeating: "0", count: 64), offsets: base.offsets,
                  movesSpent: base.movesSpent, lastTick: base.lastTick, status: base.status),
        ]
        var seen: Set<String> = [base.fingerprint]
        for state in other { seen.insert(state.fingerprint) }
        #expect(seen.count == 7)
        let ticked: State = State(levelFingerprint: base.levelFingerprint, offsets: base.offsets,
                                  movesSpent: base.movesSpent, lastTick: 12_345, status: base.status)
        #expect(ticked.fingerprint == base.fingerprint)
    }

    @Test func statusTextsAreDistinct() {
        let statuses: [LockStatus] = [
            .playing, .solved, .blocked(.pinUnmet(seam: 0, spoke: 1)), .blocked(.pinUnmet(seam: 1, spoke: 0)),
            .blocked(.conflict(seam: 0, spoke: 1)), .blocked(.conflict(seam: 1, spoke: 0)), .failed(.noMovesLeft),
            .failed(.impossible),
        ]
        let texts: [String] = [
            "playing", "solved", "blocked pinUnmet 0 1", "blocked pinUnmet 1 0", "blocked conflict 0 1",
            "blocked conflict 1 0", "failed noMovesLeft", "failed impossible",
        ]
        for index in 0..<statuses.count {
            #expect(statuses[index].canonicalText == texts[index])
        }
    }

    @Test func controlIDsAndTicks() {
        let actions: [Action] = [
            Self.turnAt(4, 1, 3), Self.undoAt(5), Self.redoAt(6), Self.restartAt(7), Self.commitAt(8),
            Self.turnAt(-1, -1, 9), .turn(wheel: 2, direction: 1, control: "other", tick: 10),
        ]
        let controls: [String] = ["wheel.4", "undo", "redo", "restart", "commit", "wheel.-1", "other"]
        let ticks: [Int] = [3, 5, 6, 7, 8, 9, 10]
        for index in 0..<actions.count {
            #expect(actions[index].control == controls[index])
            #expect(actions[index].tick == ticks[index])
        }
        #expect(Action.controlID(wheel: 0) == "wheel.0")
        #expect(Action.controlID(wheel: 5) == "wheel.5")
    }
}
