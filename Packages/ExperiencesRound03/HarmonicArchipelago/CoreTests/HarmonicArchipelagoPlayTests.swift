// HarmonicArchipelagoPlayTests — feature R03-G04-01 T-R03G0401-011 (agent C) (FR-R03G0401-008, 009, 011; User
// Stories 2 and 4; edge cases "Mode and phase wrap", "Stale actions", "Ended level"; data-model.md "Play";
// contracts/harmonic-archipelago-core.md). The play of a Harmonic Archipelago level: a fixed script of 64 actions
// gives exactly the expected states and rejections (every rejection reason, each with its cue, and every rejection
// leaves the state and its fingerprint unchanged); a mode tune wraps last → 0 and 0 → last and a phase tune wraps
// S − 1 → 0; a set to the current value costs 1 move; a commit gives solved, blocked(.missedStone),
// blocked(.touchedVolume), blocked(.crossing), failed(.noMovesLeft) and, on a certifiedImpossible level,
// failed(.impossible); undo, redo and restart restore exact fingerprints (16 cases: undo from failed and from solved,
// an undone restart, redo cleared by a new tune); the fingerprint ignores the last tick only.
//
// The fixture levels (`ArchipelagoPlayFixture`) are built from the contract only, so each judgement follows from the
// geometry with wide margins (no outcome depends on a rounding unit or an uncertain verdict). Common ground: anchors at
// z = 200,000; island 0 at (−40,000, 0) with amplitude 8,192; island 1 at (40,000, 0), fixed (mode 1, one step,
// amplitude 2, so it moves bridge 0 by at most 2 units); bridge 0 from island 0 to island 1 with 8 segments, so
// sample k lies at x = −40,000 + 10,000 · k and the midpoint k = 4 is (0, 0, 200,000) raised by
// w = 8,192 · sin(π n / 2) · cos(θ) (+ at most 2). Drift 0, so all 7 ticks are the same and a failure is at tick 0.
// - Stone level: island 0 modes [1, 3, 5] (start index 1), 8 steps (start 2), phase 0; island 2 at (40,000, 80,000),
//   one mode, 4 steps (phase only, amplitude 2), joined to island 1 by bridge 1 (no stone, no volume, clearance 0).
//   One stone on bridge 0 at (0, 0, 208,192), radius 1,000. sin(π n / 2) is +1, −1, +1 for n = 1, 3, 5, and
//   cos(θ) is ±1 only at steps 0 and 4 (|cos| ≤ 0.707 elsewhere, so w ≤ 5,793 + 2). The stone is passed exactly
//   when w = +8,192: settings (mode index, step) (0, 0), (2, 0) and (1, 4), whatever island 2's step. Any other
//   setting keeps every segment ≥ 2,399 below the stone near x = 0 (segments not ending at k = 4 are ≥ 10,000 away
//   in x), so it misses: blocked(.missedStone(bridge: 0, stone: 0)).
// - Volume level: islands 0 and 1 only, no stone; one sphere volume at (0, 0, 200,000), radius 100,000. Every sample
//   is within √(40,000² + 8,194²) ≈ 40,831 of its centre: touchedVolume(bridge: 0, volume: 0) in every setting.
// - Crossing level: islands 0 and 1, plus fixed islands 2 at (−40,000, 1,000) and 3 at (40,000, 1,000) joined by
//   bridge 1; no shared island, so nothing is exempt. Clearance 100,000, while the bridges stay within
//   √(1,000² + 8,196²) < 9,000 of each other: crossing(first: 0, second: 1) in every setting.
// `fixtureJudgementsAreAsTheScriptAssumes` checks every setting of the three levels through the field first, with an
// explicit recomputation of the stone level's solving set.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicArchipelagoCore

/// The fixture levels of the play and puzzle tests (see the file header of `HarmonicArchipelagoPlayTests`).
enum ArchipelagoPlayFixture {
    /// The height of every anchor.
    static let baseZ: Int = 200_000
    /// The reason of every non-solving setting of the stone level.
    static let missed: ArchipelagoReason = .missedStone(bridge: 0, stone: 0)

    /// A level from its parts (schema 1, hold 7). Cost: the level's validation.
    static func make(id: String, islands: [ArchipelagoIsland], bridges: [ArchipelagoBridge],
                     stones: [ArchipelagoStone], volumes: [ArchipelagoVolume], clearance: Int, budget: Int,
                     impossible: Bool) throws -> HarmonicArchipelagoLevel {
        try HarmonicArchipelagoLevel(id: id, islands: islands, bridges: bridges, stones: stones, volumes: volumes,
                                     clearance: clearance, drift: 0, budget: budget, certifiedImpossible: impossible)
    }

    /// An island at (x, y, baseZ) with phase offset 0.
    static func island(x: Int, y: Int, amplitude: Int, modes: [Int], startMode: Int, steps: Int,
                       startStep: Int) -> ArchipelagoIsland {
        ArchipelagoIsland(anchor: GridPoint(x: x, y: y, z: baseZ), amplitude: amplitude, modes: modes,
                          startMode: startMode, steps: steps, startStep: startStep, phase: 0)
    }

    /// A fixed island at (x, y, baseZ): mode 1, one step, amplitude 2.
    static func fixedIsland(x: Int, y: Int) -> ArchipelagoIsland {
        island(x: x, y: y, amplitude: 2, modes: [1], startMode: 0, steps: 1, startStep: 0)
    }

    /// A bridge of 8 segments and no fixed mode.
    static func bridge(_ from: Int, _ to: Int) -> ArchipelagoBridge {
        ArchipelagoBridge(from: from, to: to, segments: 8, fixed: [])
    }

    /// The stone above the midpoint of bridge 0, passed only when the midpoint rises by the full 8,192.
    static let stone: ArchipelagoStone = ArchipelagoStone(bridge: 0, order: 0,
                                                          centre: GridPoint(x: 0, y: 0, z: baseZ + 8_192),
                                                          radius: 1_000)

    /// The stone level (file header) with the given id, budget and impossibility flag.
    static func stoneLevel(id: String, budget: Int, impossible: Bool = false) throws -> HarmonicArchipelagoLevel {
        let islands: [ArchipelagoIsland] = [
            island(x: -40_000, y: 0, amplitude: 8_192, modes: [1, 3, 5], startMode: 1, steps: 8, startStep: 2),
            fixedIsland(x: 40_000, y: 0),
            island(x: 40_000, y: 80_000, amplitude: 2, modes: [2], startMode: 0, steps: 4, startStep: 0),
        ]
        return try make(id: id, islands: islands, bridges: [bridge(0, 1), bridge(1, 2)], stones: [stone],
                        volumes: [], clearance: 0, budget: budget, impossible: impossible)
    }

    /// Island 0 of the volume and crossing levels: modes [1, 3, 5] (start 1), 8 steps (start 2).
    static var tunedIsland: ArchipelagoIsland {
        island(x: -40_000, y: 0, amplitude: 8_192, modes: [1, 3, 5], startMode: 1, steps: 8, startStep: 2)
    }

    /// The volume level (file header).
    static func volumeLevel(id: String, budget: Int) throws -> HarmonicArchipelagoLevel {
        let volume: ArchipelagoVolume = ArchipelagoVolume(a: GridPoint(x: 0, y: 0, z: baseZ),
                                                          b: GridPoint(x: 0, y: 0, z: baseZ), radius: 100_000)
        return try make(id: id, islands: [tunedIsland, fixedIsland(x: 40_000, y: 0)], bridges: [bridge(0, 1)],
                        stones: [], volumes: [volume], clearance: 0, budget: budget, impossible: false)
    }

    /// The crossing level (file header).
    static func crossingLevel(id: String, budget: Int) throws -> HarmonicArchipelagoLevel {
        let islands: [ArchipelagoIsland] = [
            tunedIsland, fixedIsland(x: 40_000, y: 0), fixedIsland(x: -40_000, y: 1_000),
            fixedIsland(x: 40_000, y: 1_000),
        ]
        return try make(id: id, islands: islands, bridges: [bridge(0, 1), bridge(2, 3)], stones: [], volumes: [],
                        clearance: 100_000, budget: budget, impossible: false)
    }

    /// The stone level's settings: island 0 at mode index `mode` and step `step`, island 2 at step `third`.
    static func settings(_ mode: Int, _ step: Int, _ third: Int) -> ArchipelagoSettings {
        ArchipelagoSettings(modes: [mode, 0, 0], steps: [step, 0, third])
    }

    /// Whether the stone level solves at island 0's (mode index, step), recomputed: the midpoint rises by the full
    /// amplitude exactly when sin(π n / 2) · cos(θ) = +1 (n = 1, 3, 5 gives +1, −1, +1; cos is +1 at step 0, −1 at
    /// step 4 and of size ≤ 0.707 elsewhere).
    static func stoneSolves(mode: Int, step: Int) -> Bool {
        let sine: [Int] = [1, -1, 1]
        let cosine: Int = step == 0 ? 1 : (step == 4 ? -1 : 0)
        return sine[mode] * cosine == 1
    }
}

@Suite struct HarmonicArchipelagoPlayTests {
    /// The SHA-256 of the fixed script's state fingerprints, each followed by LF (T-R03G0401-022, FR-R03G0401-011):
    /// one value that the host and both simulators must reproduce. Pinned on 2026-12-04 from two agreeing host runs;
    /// "RECORD" would print the value and record an issue.
    static let pinnedScriptChain: String = "9d4998364febe80bfbde12105aa77977164e106e7dd2a9aab6d001d73da9ccb7"

    typealias Action = HarmonicArchipelagoAction
    typealias Play = HarmonicArchipelagoPlay
    typealias State = HarmonicArchipelagoState
    typealias Level = HarmonicArchipelagoLevel
    typealias Fixture = ArchipelagoPlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with island 0's mode index and step, island 2's step, moves spent, status and last tick.
        case state(mode: Int, step: Int, third: Int, moves: Int, status: ArchipelagoStatus, tick: Int)
        /// Refused with this reason and cue.
        case rejected(ArchipelagoRejection, ArchipelagoCue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// The block of a commit at a setting of the stone level that misses the stone.
    static let missed: ArchipelagoStatus = .blocked(ArchipelagoPlayFixture.missed)

    /// An accepted scripted action.
    static func accept(_ action: Action, _ mode: Int, _ step: Int, _ third: Int, _ moves: Int,
                       _ status: ArchipelagoStatus, _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(mode: mode, step: step, third: third, moves: moves,
                                                    status: status, tick: tick))
    }

    /// A refused scripted action.
    static func reject(_ action: Action, _ reason: ArchipelagoRejection, _ cue: ArchipelagoCue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The fixed script on the stone level of budget 12 (start: mode index 1, step 2, island 2 at step 0).
    static func script() -> [ScriptStep] {
        var s: [ScriptStep] = []
        s.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        s.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        s.append(accept(.tuneMode(island: 0, by: 1, tick: 1), 2, 2, 0, 1, .playing, 1))
        // Mode wraps last → 0, then 0 → last.
        s.append(accept(.tuneMode(island: 0, by: 1, tick: 2), 0, 2, 0, 2, .playing, 2))
        s.append(accept(.tuneMode(island: 0, by: -1, tick: 3), 2, 2, 0, 3, .playing, 3))
        s.append(accept(.tunePhase(island: 0, by: -1, tick: 4), 2, 1, 0, 4, .playing, 4))
        s.append(reject(.tuneMode(island: 3, by: 1, tick: 5), .unknownControl, .shakeIsland))
        s.append(reject(.tunePhase(island: -1, by: 1, tick: 5), .unknownControl, .shakeIsland))
        s.append(reject(.setPhase(island: 7, step: 0, tick: 5), .unknownControl, .shakeIsland))
        s.append(reject(.tuneMode(island: 1, by: 1, tick: 5), .fixedIsland, .lockIsland))
        s.append(reject(.tunePhase(island: 1, by: 1, tick: 5), .fixedIsland, .lockIsland))
        s.append(reject(.tuneMode(island: 2, by: 1, tick: 5), .fixedIsland, .lockIsland))
        s.append(reject(.setMode(island: 2, index: 0, tick: 5), .fixedIsland, .lockIsland))
        s.append(reject(.tuneMode(island: 1, by: 0, tick: 5), .fixedIsland, .lockIsland))
        s.append(reject(.tuneMode(island: 0, by: 0, tick: 5), .amount, .shakeIsland))
        s.append(reject(.tunePhase(island: 0, by: 2, tick: 5), .amount, .shakeIsland))
        s.append(reject(.tunePhase(island: 2, by: -2, tick: 5), .amount, .shakeIsland))
        s.append(reject(.setMode(island: 0, index: 3, tick: 5), .indexOutOfRange, .shakeIsland))
        s.append(reject(.setMode(island: 0, index: -1, tick: 5), .indexOutOfRange, .shakeIsland))
        s.append(reject(.setPhase(island: 0, step: 8, tick: 5), .stepOutOfRange, .shakeIsland))
        s.append(reject(.setPhase(island: 0, step: -1, tick: 5), .stepOutOfRange, .shakeIsland))
        s.append(reject(.setPhase(island: 2, step: 4, tick: 5), .stepOutOfRange, .shakeIsland))
        s.append(reject(.tuneMode(island: 0, by: 1, tick: 3), .staleTick, .none))
        s.append(reject(.tuneMode(island: 9, by: 0, tick: 3), .staleTick, .none))
        // An equal tick is accepted; n = 5 at step 1 misses; a blocked play goes on.
        s.append(accept(.commit(tick: 4), 2, 1, 0, 4, missed, 4))
        s.append(accept(.tunePhase(island: 0, by: -1, tick: 5), 2, 0, 0, 5, .playing, 5))
        s.append(accept(.tunePhase(island: 2, by: 1, tick: 5), 2, 0, 1, 6, .playing, 5))
        s.append(accept(.commit(tick: 6), 2, 0, 1, 6, .solved, 6))
        s.append(reject(.tuneMode(island: 0, by: 1, tick: 7), .levelEnded, .none))
        s.append(reject(.setPhase(island: 0, step: 0, tick: 7), .levelEnded, .none))
        s.append(reject(.commit(tick: 7), .levelEnded, .none))
        s.append(reject(.tuneMode(island: 9, by: 0, tick: 1), .levelEnded, .none))
        s.append(reject(.undo(tick: 3), .staleTick, .none))
        // Undo from solved returns to the setting before the solving commit.
        s.append(accept(.undo(tick: 7), 2, 0, 1, 6, .playing, 7))
        s.append(accept(.undo(tick: 7), 2, 0, 0, 5, .playing, 7))
        s.append(accept(.redo(tick: 8), 2, 0, 1, 6, .playing, 8))
        // A set to the current step costs 1 move and clears redo.
        s.append(accept(.setPhase(island: 0, step: 0, tick: 8), 2, 0, 1, 7, .playing, 8))
        s.append(reject(.redo(tick: 8), .nothingToRedo, .none))
        // Phase wraps S − 1 → 0.
        s.append(accept(.setPhase(island: 0, step: 7, tick: 9), 2, 7, 1, 8, .playing, 9))
        s.append(accept(.tunePhase(island: 0, by: 1, tick: 9), 2, 0, 1, 9, .playing, 9))
        s.append(accept(.setMode(island: 0, index: 1, tick: 10), 1, 0, 1, 10, .playing, 10))
        s.append(accept(.tunePhase(island: 2, by: -1, tick: 10), 1, 0, 0, 11, .playing, 10))
        s.append(accept(.commit(tick: 11), 1, 0, 0, 11, missed, 11))
        s.append(accept(.setPhase(island: 0, step: 3, tick: 12), 1, 3, 0, 12, .playing, 12))
        s.append(reject(.tunePhase(island: 0, by: 1, tick: 13), .budgetExhausted, .flashBudget))
        s.append(reject(.setMode(island: 0, index: 0, tick: 13), .budgetExhausted, .flashBudget))
        s.append(reject(.tuneMode(island: 1, by: 1, tick: 13), .fixedIsland, .lockIsland))
        s.append(reject(.setPhase(island: 0, step: 8, tick: 13), .stepOutOfRange, .shakeIsland))
        s.append(reject(.tunePhase(island: 0, by: 0, tick: 13), .amount, .shakeIsland))
        s.append(accept(.commit(tick: 13), 1, 3, 0, 12, .failed(.noMovesLeft), 13))
        s.append(reject(.tunePhase(island: 0, by: 1, tick: 14), .levelEnded, .none))
        s.append(reject(.setMode(island: 0, index: 0, tick: 14), .levelEnded, .none))
        s.append(reject(.commit(tick: 14), .levelEnded, .none))
        // Undo from failed, redo back, then an undone restart.
        s.append(accept(.undo(tick: 14), 1, 3, 0, 12, .playing, 14))
        s.append(accept(.redo(tick: 14), 1, 3, 0, 12, .failed(.noMovesLeft), 14))
        s.append(reject(.redo(tick: 14), .nothingToRedo, .none))
        s.append(accept(.restart(tick: 15), 1, 2, 0, 0, .playing, 15))
        s.append(accept(.undo(tick: 15), 1, 3, 0, 12, .failed(.noMovesLeft), 15))
        s.append(accept(.redo(tick: 15), 1, 2, 0, 0, .playing, 15))
        s.append(accept(.setPhase(island: 0, step: 4, tick: 16), 1, 4, 0, 1, .playing, 16))
        s.append(accept(.commit(tick: 16), 1, 4, 0, 1, .solved, 16))
        s.append(accept(.restart(tick: 17), 1, 2, 0, 0, .playing, 17))
        s.append(reject(.redo(tick: 17), .nothingToRedo, .none))
        s.append(reject(.tuneMode(island: 0, by: 1, tick: 2), .staleTick, .none))
        return s
    }

    @Test func fixtureJudgementsAreAsTheScriptAssumes() throws {
        let stones: Level = try Fixture.stoneLevel(id: "play-fixture", budget: 12)
        var solving: [ArchipelagoSettings] = []
        for mode in 0..<3 {
            for step in 0..<8 {
                for third in 0..<4 {
                    let settings: ArchipelagoSettings = Fixture.settings(mode, step, third)
                    let judgement: ArchipelagoJudgement = HarmonicArchipelagoField.judge(stones, settings: settings)
                    let expected: Bool = Fixture.stoneSolves(mode: mode, step: step)
                    #expect(judgement.isSolved == expected, "settings \(settings)")
                    if judgement.isSolved {
                        if third == 0 { solving.append(settings) }
                    } else {
                        #expect(judgement.reason == Fixture.missed, "settings \(settings)")
                        #expect(judgement.failingTick == 0, "settings \(settings)")
                        #expect(Play.reason(of: judgement) == Fixture.missed, "settings \(settings)")
                    }
                }
            }
        }
        let expectedSolving: [ArchipelagoSettings] = [
            Fixture.settings(0, 0, 0), Fixture.settings(1, 4, 0), Fixture.settings(2, 0, 0),
        ]
        #expect(solving == expectedSolving)

        let volume: Level = try Fixture.volumeLevel(id: "play-fixture-volume", budget: 12)
        let crossing: Level = try Fixture.crossingLevel(id: "play-fixture-crossing", budget: 12)
        for mode in 0..<3 {
            for step in 0..<8 {
                let two: ArchipelagoSettings = ArchipelagoSettings(modes: [mode, 0], steps: [step, 0])
                let touched: ArchipelagoJudgement = HarmonicArchipelagoField.judge(volume, settings: two)
                #expect(!touched.isSolved, "volume \(two)")
                #expect(touched.reason == .touchedVolume(bridge: 0, volume: 0), "volume \(two)")
                let four: ArchipelagoSettings = ArchipelagoSettings(modes: [mode, 0, 0, 0], steps: [step, 0, 0, 0])
                let crossed: ArchipelagoJudgement = HarmonicArchipelagoField.judge(crossing, settings: four)
                #expect(!crossed.isSolved, "crossing \(four)")
                #expect(crossed.reason == .crossing(first: 0, second: 1), "crossing \(four)")
            }
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.stoneLevel(id: "play-start", budget: 12)
        let play: Play = Play(level: level)
        #expect(play.state.levelFingerprint == level.fingerprint)
        #expect(play.settings == Fixture.settings(1, 2, 0))
        #expect(play.settings == Play.start(of: level))
        #expect(play.movesSpent == 0)
        #expect(play.state.lastTick == 0)
        #expect(play.status == .playing)
        #expect(play.fingerprint.count == 64)
        #expect(play.fingerprint == play.state.fingerprint)
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let level: Level = try Fixture.stoneLevel(id: "play-script", budget: 12)
        let script: [ScriptStep] = Self.script()
        #expect(script.count >= 40)
        var play: Play = Play(level: level)
        var reasons: Set<ArchipelagoRejection> = []
        var rejections: Int = 0
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: State = play.state
            let beforePrint: String = play.fingerprint
            let result: Result<ArchipelagoStatus, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let mode, let phase, let third, let moves, let status, let tick):
                let accepted: ArchipelagoStatus? = try? result.get()
                #expect(accepted == status, "action \(index)")
                #expect(play.settings == Fixture.settings(mode, phase, third), "action \(index)")
                #expect(play.movesSpent == moves, "action \(index)")
                #expect(play.status == status, "action \(index)")
                #expect(play.state.lastTick == tick, "action \(index)")
                #expect(play.state.levelFingerprint == level.fingerprint, "action \(index)")
            case .rejected(let reason, let cue):
                let expected: Result<ArchipelagoStatus, ActionRejected> =
                    .failure(ActionRejected(reason: reason, cue: cue))
                #expect(result == expected, "action \(index)")
                #expect(play.state == before, "action \(index)")
                let afterPrint: String = play.fingerprint
                #expect(afterPrint == beforePrint, "action \(index)")
                reasons.insert(reason)
                rejections += 1
            }
        }
        #expect(rejections >= 30)
        let all: Set<ArchipelagoRejection> = [
            .unknownControl, .fixedIsland, .amount, .indexOutOfRange, .stepOutOfRange, .levelEnded, .staleTick,
            .budgetExhausted, .nothingToUndo, .nothingToRedo,
        ]
        #expect(reasons == all)
        #expect(play.level == level)
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let level: Level = try Fixture.stoneLevel(id: "play-script", budget: 12)
        let script: [ScriptStep] = Self.script()
        var first: Play = Play(level: level)
        var second: Play = Play(level: level)
        var prints: [String] = []
        for step in script {
            let a: Result<ArchipelagoStatus, ActionRejected> = first.apply(step.action)
            let b: Result<ArchipelagoStatus, ActionRejected> = second.apply(step.action)
            #expect(a == b)
            let fa: String = first.fingerprint
            let fb: String = second.fingerprint
            #expect(fa == fb)
            prints.append(fa)
        }
        #expect(prints.count == script.count)
        #expect(first == second)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        if Self.pinnedScriptChain == "RECORD" {
            print("HarmonicArchipelagoPlayTests script chain: \(digest)")
            Issue.record("script chain not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedScriptChain, "the replay's fingerprints are those of every platform")
        }
    }

    @Test func tunesWrapBothWays() throws {
        let level: Level = try Fixture.stoneLevel(id: "play-wrap", budget: 50)
        var play: Play = Play(level: level)
        let actions: [Action] = [
            .setMode(island: 0, index: 2, tick: 0), .tuneMode(island: 0, by: 1, tick: 0),
            .tuneMode(island: 0, by: -1, tick: 0), .setPhase(island: 0, step: 7, tick: 0),
            .tunePhase(island: 0, by: 1, tick: 0), .tunePhase(island: 0, by: -1, tick: 0),
            .tunePhase(island: 2, by: -1, tick: 0), .tunePhase(island: 2, by: 1, tick: 0),
        ]
        let expected: [ArchipelagoSettings] = [
            Fixture.settings(2, 2, 0), Fixture.settings(0, 2, 0), Fixture.settings(2, 2, 0),
            Fixture.settings(2, 7, 0), Fixture.settings(2, 0, 0), Fixture.settings(2, 7, 0),
            Fixture.settings(2, 7, 3), Fixture.settings(2, 7, 0),
        ]
        #expect(actions.count == expected.count)
        for index in 0..<actions.count {
            let result: Result<ArchipelagoStatus, ActionRejected> = play.apply(actions[index])
            let status: ArchipelagoStatus? = try? result.get()
            #expect(status == .playing, "action \(index)")
            #expect(play.settings == expected[index], "action \(index)")
        }
        #expect(play.movesSpent == actions.count)
        let outside: Result<ArchipelagoStatus, ActionRejected> = play.apply(.setMode(island: 0, index: 3, tick: 0))
        #expect(outside == .failure(ActionRejected(reason: .indexOutOfRange, cue: .shakeIsland)))
        let ring: Result<ArchipelagoStatus, ActionRejected> = play.apply(.setPhase(island: 0, step: 8, tick: 0))
        #expect(ring == .failure(ActionRejected(reason: .stepOutOfRange, cue: .shakeIsland)))
    }

    @Test func setToCurrentValueCostsOneMove() throws {
        let level: Level = try Fixture.stoneLevel(id: "play-same", budget: 12)
        let sets: [Action] = [.setMode(island: 0, index: 1, tick: 0), .setPhase(island: 0, step: 2, tick: 0)]
        for action in sets {
            var play: Play = Play(level: level)
            let startPrint: String = play.fingerprint
            let same: Result<ArchipelagoStatus, ActionRejected> = play.apply(action)
            let status: ArchipelagoStatus? = try? same.get()
            #expect(status == .playing, "\(action)")
            #expect(play.settings == Fixture.settings(1, 2, 0), "\(action)")
            #expect(play.movesSpent == 1, "\(action)")
            let samePrint: String = play.fingerprint
            #expect(samePrint != startPrint, "\(action)")
            let undo: Result<ArchipelagoStatus, ActionRejected> = play.apply(.undo(tick: 0))
            #expect((try? undo.get()) == .playing, "\(action)")
            #expect(play.movesSpent == 0, "\(action)")
            let undonePrint: String = play.fingerprint
            #expect(undonePrint == startPrint, "\(action)")
        }
    }

    @Test func budgetSpentRefusesMovesButNotUndoOrRestart() throws {
        let level: Level = try Fixture.stoneLevel(id: "play-budget", budget: 14)
        var play: Play = Play(level: level)
        for tick in 0..<14 {
            let result: Result<ArchipelagoStatus, ActionRejected> = play.apply(.tunePhase(island: 0, by: 1,
                                                                                        tick: tick))
            #expect((try? result.get()) == .playing, "tune \(tick)")
            #expect(play.movesSpent == tick + 1, "tune \(tick)")
        }
        #expect(play.settings == Fixture.settings(1, (2 + 14) % 8, 0))
        let spentPrint: String = play.fingerprint
        let refusedActions: [Action] = [
            .tunePhase(island: 0, by: 1, tick: 14), .tuneMode(island: 0, by: -1, tick: 14),
            .setMode(island: 0, index: 0, tick: 14), .setPhase(island: 2, step: 1, tick: 14),
        ]
        for action in refusedActions {
            let refused: Result<ArchipelagoStatus, ActionRejected> = play.apply(action)
            #expect(refused == .failure(ActionRejected(reason: .budgetExhausted, cue: .flashBudget)), "\(action)")
            let refusedPrint: String = play.fingerprint
            #expect(refusedPrint == spentPrint, "\(action)")
        }
        let undo: Result<ArchipelagoStatus, ActionRejected> = play.apply(.undo(tick: 14))
        #expect((try? undo.get()) == .playing)
        #expect(play.movesSpent == 13)
        let restart: Result<ArchipelagoStatus, ActionRejected> = play.apply(.restart(tick: 15))
        #expect((try? restart.get()) == .playing)
        #expect(play.movesSpent == 0)
        #expect(play.settings == Play.start(of: level))
    }

    @Test func commitOnCertifiedImpossibleLevelFails() throws {
        let level: Level = try Fixture.stoneLevel(id: "play-impossible", budget: 12, impossible: true)
        var play: Play = Play(level: level)
        // Even a solving setting fails: the certificate takes precedence over the judgement.
        let set: Result<ArchipelagoStatus, ActionRejected> = play.apply(.setPhase(island: 0, step: 4, tick: 1))
        #expect((try? set.get()) == .playing)
        #expect(play.settings == Fixture.settings(1, 4, 0))
        let solving: Bool = HarmonicArchipelagoField.judge(level, settings: play.settings).isSolved
        #expect(solving)
        let setPrint: String = play.fingerprint
        let commit: Result<ArchipelagoStatus, ActionRejected> = play.apply(.commit(tick: 1))
        #expect((try? commit.get()) == .failed(.impossible))
        let failedPrint: String = play.fingerprint
        let tune: Result<ArchipelagoStatus, ActionRejected> = play.apply(.tuneMode(island: 0, by: 1, tick: 1))
        #expect(tune == .failure(ActionRejected(reason: .levelEnded, cue: .none)))
        let undo: Result<ArchipelagoStatus, ActionRejected> = play.apply(.undo(tick: 1))
        #expect((try? undo.get()) == .playing)
        let undonePrint: String = play.fingerprint
        #expect(undonePrint == setPrint)
        let redo: Result<ArchipelagoStatus, ActionRejected> = play.apply(.redo(tick: 1))
        #expect((try? redo.get()) == .failed(.impossible))
        let redonePrint: String = play.fingerprint
        #expect(redonePrint == failedPrint)
        // The start setting fails the same way.
        var fresh: Play = Play(level: level)
        let freshCommit: Result<ArchipelagoStatus, ActionRejected> = fresh.apply(.commit(tick: 0))
        #expect((try? freshCommit.get()) == .failed(.impossible))
        #expect(play.level == level)
    }

    @Test func commitGivesEveryOutcome() throws {
        // Stone level, budget 2: missed, then solved, then (undone) a non-solving setting with no move left.
        let stones: Level = try Fixture.stoneLevel(id: "play-outcomes", budget: 2)
        var play: Play = Play(level: stones)
        var statuses: [ArchipelagoStatus] = []
        let actions: [Action] = [
            .commit(tick: 0), .setPhase(island: 0, step: 4, tick: 0), .commit(tick: 0), .undo(tick: 0),
            .tunePhase(island: 2, by: 1, tick: 0), .commit(tick: 0), .undo(tick: 0), .undo(tick: 0),
            .tunePhase(island: 0, by: 1, tick: 0), .commit(tick: 0),
        ]
        for action in actions {
            let result: Result<ArchipelagoStatus, ActionRejected> = play.apply(action)
            statuses.append((try? result.get()) ?? .playing)
        }
        let expected: [ArchipelagoStatus] = [
            Self.missed, .playing, .solved, .playing, .playing, .solved, .playing, .playing, .playing,
            .failed(.noMovesLeft),
        ]
        #expect(statuses == expected)
        #expect(play.settings == Fixture.settings(1, 5, 0))
        #expect(play.movesSpent == 2)

        let volume: Level = try Fixture.volumeLevel(id: "play-outcome-volume", budget: 5)
        var touched: Play = Play(level: volume)
        let touchedCommit: Result<ArchipelagoStatus, ActionRejected> = touched.apply(.commit(tick: 0))
        #expect((try? touchedCommit.get()) == .blocked(.touchedVolume(bridge: 0, volume: 0)))
        let retune: Result<ArchipelagoStatus, ActionRejected> = touched.apply(.tuneMode(island: 0, by: 1, tick: 0))
        #expect((try? retune.get()) == .playing)

        let crossing: Level = try Fixture.crossingLevel(id: "play-outcome-crossing", budget: 5)
        var crossed: Play = Play(level: crossing)
        let crossedCommit: Result<ArchipelagoStatus, ActionRejected> = crossed.apply(.commit(tick: 0))
        #expect((try? crossedCommit.get()) == .blocked(.crossing(first: 0, second: 1)))
        let fixed: Result<ArchipelagoStatus, ActionRejected> = crossed.apply(.tuneMode(island: 3, by: 1, tick: 0))
        #expect(fixed == .failure(ActionRejected(reason: .fixedIsland, cue: .lockIsland)))
    }

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        // Every action at tick 0, so the last tick never differs between the states compared.
        let level: Level = try Fixture.stoneLevel(id: "play-undo", budget: 3)
        var play: Play = Play(level: level)
        var cases: Int = 0
        let start: String = play.fingerprint

        _ = play.apply(.tunePhase(island: 0, by: 1, tick: 0))
        let one: String = play.fingerprint
        _ = play.apply(.commit(tick: 0))
        let blocked: String = play.fingerprint
        #expect(play.status == Self.missed)

        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == one)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == start)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        #expect(play.fingerprint == one)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        #expect(play.fingerprint == blocked)
        cases += 1

        _ = play.apply(.restart(tick: 0))
        #expect(play.fingerprint == start)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == blocked)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        #expect(play.fingerprint == start)
        cases += 1

        // Steps 3, 4 and 5 spend the budget; n = 3 at step 5 misses, so the commit fails.
        _ = play.apply(.tunePhase(island: 0, by: 1, tick: 0))
        _ = play.apply(.tunePhase(island: 0, by: 1, tick: 0))
        let solving: String = play.fingerprint
        _ = play.apply(.tunePhase(island: 0, by: 1, tick: 0))
        let spent: String = play.fingerprint
        #expect(play.settings == Fixture.settings(1, 5, 0))
        _ = play.apply(.commit(tick: 0))
        let failed: String = play.fingerprint
        #expect(play.status == .failed(.noMovesLeft))

        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == spent)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        #expect(play.fingerprint == failed)
        cases += 1
        _ = play.apply(.restart(tick: 0))
        #expect(play.fingerprint == start)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == failed)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == spent)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == solving)
        #expect(play.settings == Fixture.settings(1, 4, 0))
        #expect(play.movesSpent == 2)

        // Undo from solved, redo back, then a new tune clears redo.
        _ = play.apply(.commit(tick: 0))
        #expect(play.status == .solved)
        let solved: String = play.fingerprint
        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == solving)
        cases += 1
        _ = play.apply(.redo(tick: 0))
        #expect(play.fingerprint == solved)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        _ = play.apply(.tunePhase(island: 2, by: 1, tick: 0))
        #expect(play.settings == Fixture.settings(1, 4, 1))
        let tuned: String = play.fingerprint
        let redo: Result<ArchipelagoStatus, ActionRejected> = play.apply(.redo(tick: 0))
        #expect(redo == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))
        #expect(play.fingerprint == tuned)
        cases += 1
        _ = play.apply(.undo(tick: 0))
        #expect(play.fingerprint == solving)
        cases += 1

        #expect(cases >= 10)
        #expect(play.level == level)
    }

    @Test func fingerprintIgnoresLastTickOnly() throws {
        let level: Level = try Fixture.stoneLevel(id: "play-print", budget: 12)
        var early: Play = Play(level: level)
        var late: Play = Play(level: level)
        _ = early.apply(.tuneMode(island: 0, by: 1, tick: 3))
        _ = late.apply(.tuneMode(island: 0, by: 1, tick: 900))
        #expect(early.state.lastTick != late.state.lastTick)
        #expect(early.fingerprint == late.fingerprint)
        _ = late.apply(.commit(tick: 900))
        #expect(late.fingerprint != early.fingerprint)

        let statuses: [ArchipelagoStatus] = [
            .playing, .solved, .blocked(.missedStone(bridge: 0, stone: 0)), .blocked(.missedStone(bridge: 0, stone: 1)),
            .blocked(.missedStone(bridge: 1, stone: 0)), .blocked(.touchedVolume(bridge: 0, volume: 0)),
            .blocked(.crossing(first: 0, second: 1)), .failed(.noMovesLeft), .failed(.impossible),
        ]
        var prints: Set<String> = []
        var texts: Set<String> = []
        for status in statuses {
            let state: State = State(levelFingerprint: level.fingerprint, settings: Fixture.settings(0, 0, 0),
                                     movesSpent: 1, lastTick: 4, status: status)
            prints.insert(state.fingerprint)
            texts.insert(status.canonicalText)
        }
        #expect(prints.count == statuses.count)
        #expect(texts.count == statuses.count)
        #expect(ArchipelagoStatus.blocked(.crossing(first: 2, second: 5)).canonicalText == "blocked crossing 2 5")
        #expect(ArchipelagoStatus.failed(.noMovesLeft).canonicalText == "failed noMovesLeft")

        let base: State = State(levelFingerprint: level.fingerprint, settings: Fixture.settings(0, 0, 0),
                                movesSpent: 1, lastTick: 4, status: .playing)
        let variants: [State] = [
            State(levelFingerprint: level.fingerprint, settings: Fixture.settings(0, 0, 0), movesSpent: 1,
                  lastTick: 5, status: .playing),
            State(levelFingerprint: level.fingerprint, settings: Fixture.settings(1, 0, 0), movesSpent: 1,
                  lastTick: 4, status: .playing),
            State(levelFingerprint: level.fingerprint, settings: Fixture.settings(0, 1, 0), movesSpent: 1,
                  lastTick: 4, status: .playing),
            State(levelFingerprint: level.fingerprint, settings: Fixture.settings(0, 0, 0), movesSpent: 2,
                  lastTick: 4, status: .playing),
            State(levelFingerprint: "0", settings: Fixture.settings(0, 0, 0), movesSpent: 1, lastTick: 4,
                  status: .playing),
        ]
        #expect(variants[0].fingerprint == base.fingerprint)
        for index in 1..<variants.count {
            #expect(variants[index].fingerprint != base.fingerprint, "variant \(index)")
        }
    }

    @Test func controlIDsAndTicksAreStable() throws {
        let actions: [Action] = [
            .tuneMode(island: 3, by: 1, tick: 1), .tunePhase(island: 3, by: -1, tick: 2),
            .setMode(island: 0, index: 2, tick: 3), .setPhase(island: 7, step: 5, tick: 4), .undo(tick: 5),
            .redo(tick: 6), .restart(tick: 7), .commit(tick: 8),
        ]
        let ids: [String] = [
            "island.3.mode", "island.3.phase", "island.0.mode", "island.7.phase", "undo", "redo", "restart", "commit",
        ]
        #expect(actions.count == ids.count)
        for index in 0..<actions.count {
            #expect(actions[index].controlID == ids[index], "action \(index)")
            #expect(actions[index].tick == index + 1, "action \(index)")
        }
    }

    @Test func actionsCodeExactly() throws {
        let actions: [Action] = [
            .tuneMode(island: 1, by: -1, tick: 2), .tunePhase(island: 0, by: 1, tick: 3),
            .setMode(island: 0, index: 2, tick: 4), .setPhase(island: 2, step: 3, tick: 5), .undo(tick: 6),
            .redo(tick: 7), .restart(tick: 8), .commit(tick: 9),
        ]
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder: JSONDecoder = JSONDecoder()
        for action in actions {
            let data: Data = try encoder.encode(action)
            let decoded: Action = try decoder.decode(Action.self, from: data)
            #expect(decoded == action)
            let again: Data = try encoder.encode(decoded)
            #expect(again == data)
        }
    }
}
