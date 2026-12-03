// RippleClockworkReplayTests — feature R03-G02-02 T-R03G0202-004 (agent B) (FR-R03G0202-008, 009; SC-R03G0202-004,
// 005, 006; clarifications 3 and 5; contracts/ripple-clockwork-solver.md). The replay digest, the witness actions and
// the public witness check of Ripple Clockwork:
// - Checker: on six small solvable levels the solver's witness verifies; a witness with one move removed, one with a
//   wrong target and one whose move count exceeds the level's budget do not; `actions(for:in:)` gives the moves at
//   ticks 0, 1, 2, … (dial moves as turns, selector moves as shifts) and a commit at the next tick.
// - Contrast end to end: the witness moves, then the contrast move as one action, then a commit give `blocked` with
//   exactly the reported reason.
// - Replay digest: a fixed 20-action list on the play fixture level (accepted turns, shifts, a refused turn by 0, a
//   stale tick, undo, redo, restart, commits) has a pinned digest; it equals a recomputation here from the play's
//   fingerprints; one changed action changes it; new ticks for the accepted actions alone (non-decreasing) do not.
// - Shared pipeline: on the six levels `PuzzleValidator.certify` with the start settings and the witness moves gives
//   `valid` with a shortest length equal to the move count.
//
// Pinning rule (tasks.md T-R03G0202-006): a pinned value "RECORD" prints the computed digest and records an issue; the
// lead pins the value after two host runs agree.
//
// The levels: `ClockPlayFixture` (see `RippleClockworkPlayTests`; solved by (step 2, ratio index 1), 3 moves) and five
// levels built here with one node of generous radius around the particle's tick-2 position (tick 130 for `two-gear`)
// at exactly one setting; every other setting stays more than 2,000 grid units away over the hold window. A gear of
// radius A, lift V, ratio r and phase φ sits at (A cos θ, A sin θ, V sin θ), θ = 2π (φ + 128 r t) / 65,536; the
// centres were computed independently in floating point and rounded:
// - `one-dial-up`: one gear (8,192), dial of 8 steps; step 3 solves, 3 moves of +1;
// - `one-dial-down`: the same gear; step 6 solves, 2 moves of −1 (the shorter direction);
// - `one-dial-fine`: dial of 16 steps; step 5 solves, 5 moves of +1;
// - `two-gear`: dial of 8 steps on gear 0 (8,192) and a ratio selector [1, 2, 3] on gear 1 (radius 1, lift 4,096),
//   node at tick 128; (step 1, ratio index 2) solves, 3 moves;
// - `two-dials`: dials of 4 steps on gears of 8,192 and 2,048; steps (2, 3) solve, 3 moves (+1, +1, −1).
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import RippleClockworkCore

@Suite struct RippleClockworkReplayTests {
    typealias Action = RippleClockworkAction
    typealias Play = RippleClockworkPlay
    typealias Level = RippleClockworkLevel
    typealias Replay = RippleClockworkReplay
    typealias Fixture = ClockPlayFixture

    /// The pinned digest of ``script()`` on ``scriptLevel()``, recorded after two agreeing host runs (T-R03G0202-006).
    static let pinnedDigest: String = "01904c7411c42d9dcad7e712d709912c484d7280609e661c1ca1a40214d05c23"

    /// A solvable level and the solver result it must give.
    struct Case: Sendable {
        let level: Level
        let target: ClockSettings
        let moveCount: Int
    }

    /// A level of the given gears and controls with one node (order 0) at `centre`, the given radius and tick.
    static func level(id: String, gears: [ClockGear], dials: [PhaseDial], ratios: [RatioSelector] = [],
                      centre: GridPoint, radius: Int, tick: Int = 0, budget: Int = 10) throws -> Level {
        let node: ClockNode = ClockNode(order: 0, centre: centre, radius: radius, tick: tick)
        return try Level(id: id, gears: gears, dials: dials, ratios: ratios, nodes: [node], volumes: [],
                         budget: budget)
    }

    /// The gear of the one-dial levels: radius 8,192, no lift, ratio 1, phase 0 (the dial sets it).
    static let wheel: ClockGear = ClockGear(radius: 8_192, lift: 0, ratio: 1, phase: 0)

    /// `one-dial-up`: 8 steps, step 3 solves (centre at θ = 3π/4 + 2π/256).
    static func oneDialUp(budget: Int = 10) throws -> Level {
        try level(id: "replay-one-dial-up", gears: [wheel], dials: [PhaseDial(gear: 0, steps: 8, start: 0)],
                  centre: GridPoint(x: -5_933, y: 5_649, z: 0), radius: 1_500, budget: budget)
    }

    /// The six solvable levels and their expected witnesses.
    static func cases() throws -> [Case] {
        var result: [Case] = []
        result.append(Case(level: try Fixture.level(id: "replay-fixture", budget: 10),
                           target: Fixture.settings(2, 1), moveCount: 3))
        result.append(Case(level: try oneDialUp(), target: ClockSettings(dialSteps: [3], ratioIndices: []),
                           moveCount: 3))
        let down: Level = try level(id: "replay-one-dial-down", gears: [wheel],
                                    dials: [PhaseDial(gear: 0, steps: 8, start: 0)],
                                    centre: GridPoint(x: 201, y: -8_190, z: 0), radius: 1_500)
        result.append(Case(level: down, target: ClockSettings(dialSteps: [6], ratioIndices: []), moveCount: 2))
        let fine: Level = try level(id: "replay-one-dial-fine", gears: [wheel],
                                    dials: [PhaseDial(gear: 0, steps: 16, start: 0)],
                                    centre: GridPoint(x: -3_320, y: 7_489, z: 0), radius: 1_000)
        result.append(Case(level: fine, target: ClockSettings(dialSteps: [5], ratioIndices: []), moveCount: 5))
        let lifter: ClockGear = ClockGear(radius: 1, lift: 4_096, ratio: 1, phase: 0)
        let twoGear: Level = try level(id: "replay-two-gear", gears: [wheel, lifter],
                                       dials: [PhaseDial(gear: 0, steps: 8, start: 0)],
                                       ratios: [RatioSelector(gear: 1, allowed: [1, 2, 3], start: 0)],
                                       centre: GridPoint(x: -5_933, y: 5_648, z: -4_085), radius: 1_500, tick: 128)
        result.append(Case(level: twoGear, target: ClockSettings(dialSteps: [1], ratioIndices: [2]), moveCount: 3))
        let small: ClockGear = ClockGear(radius: 2_048, lift: 0, ratio: 1, phase: 0)
        let twoDials: Level = try level(id: "replay-two-dials", gears: [wheel, small],
                                        dials: [PhaseDial(gear: 0, steps: 4, start: 0),
                                                PhaseDial(gear: 1, steps: 4, start: 0)],
                                        centre: GridPoint(x: -8_139, y: -2_248, z: 0), radius: 1_000)
        result.append(Case(level: twoDials, target: ClockSettings(dialSteps: [2, 3], ratioIndices: []),
                           moveCount: 3))
        return result
    }

    /// The solver's witness of `level` (solved or trivial), or nil with an issue recorded.
    static func witness(_ level: Level) throws -> ClockWitness? {
        let result: ClockSolveResult = try RippleClockworkSolver.solve(level)
        switch result {
        case .solved(let found), .trivial(let found):
            return found
        case .unsolvable, .undecided:
            Issue.record("expected a witness for \(level.id), got \(result)")
            return nil
        }
    }

    /// A witness of the given target and moves, with a placeholder count and no contrast.
    static func handWitness(target: ClockSettings, moves: [ClockMove]) -> ClockWitness {
        ClockWitness(target: target, moves: moves, solvingSettings: 1, work: 1, contrast: nil, noContrast: true)
    }

    /// `action` with its tick replaced by `tick`.
    static func retimed(_ action: Action, _ tick: Int) -> Action {
        switch action {
        case .turn(let dial, let by, _): .turn(dial: dial, by: by, tick: tick)
        case .set(let dial, let step, _): .set(dial: dial, step: step, tick: tick)
        case .shift(let selector, let by, _): .shift(selector: selector, by: by, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }

    /// The level of the digest script: the play fixture with a budget of 8 moves.
    static func scriptLevel() throws -> Level {
        try Fixture.level(id: "replay-script", budget: 8)
    }

    /// The fixed 20 actions (comments give the expected settings, moves and status; 4 are refused).
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.turn(dial: 0, by: 1, tick: 0))        // (1, 0), 1 move
        s.append(.turn(dial: 0, by: 1, tick: 1))        // (2, 0), 2 moves
        s.append(.turn(dial: 0, by: 0, tick: 2))        // refused: invalid amount
        s.append(.shift(selector: 0, by: 1, tick: 2))   // (2, 1), 3 moves
        s.append(.turn(dial: 0, by: 1, tick: 1))        // refused: stale tick
        s.append(.undo(tick: 3))                        // (2, 0), 2 moves
        s.append(.redo(tick: 3))                        // (2, 1), 3 moves
        s.append(.commit(tick: 4))                      // solved
        s.append(.turn(dial: 0, by: 1, tick: 5))        // refused: level ended
        s.append(.undo(tick: 5))                        // (2, 1), 3 moves, playing
        s.append(.turn(dial: 0, by: 1, tick: 6))        // (3, 1), 4 moves
        s.append(.commit(tick: 7))                      // blocked: node 0 missed
        s.append(.restart(tick: 8))                     // (0, 0), 0 moves
        s.append(.undo(tick: 9))                        // (3, 1), 4 moves, blocked
        s.append(.redo(tick: 9))                        // (0, 0), 0 moves, playing
        s.append(.shift(selector: 0, by: -1, tick: 10)) // refused: ratio out of range
        s.append(.turn(dial: 0, by: -1, tick: 10))      // (31, 0), 1 move
        s.append(.turn(dial: 0, by: 3, tick: 11))       // (2, 0), 2 moves
        s.append(.shift(selector: 0, by: 1, tick: 12))  // (2, 1), 3 moves
        s.append(.commit(tick: 13))                     // solved
        return s
    }

    /// The digest computed here: the fingerprints collected through a play, one per line with LF, hashed.
    static func recomputed(_ level: Level, actions: [Action]) -> String {
        var play: Play = Play(level: level)
        var lines: [String] = [play.state.fingerprint]
        for action in actions {
            _ = play.apply(action)
            lines.append(play.state.fingerprint)
        }
        var text: String = ""
        for line in lines {
            #expect(line.count == 64)
            text += line
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    // MARK: - Checker

    @Test func solverWitnessesVerify() throws {
        for item in try Self.cases() {
            guard let found = try Self.witness(item.level) else { continue }
            #expect(found.target == item.target, "\(item.level.id): target")
            #expect(found.moveCount == item.moveCount, "\(item.level.id): move count")
            #expect(found.moveCount <= item.level.budget, "\(item.level.id): within the budget")
            #expect(Replay.verify(item.level, witness: found), "\(item.level.id): verify")
        }
    }

    @Test func witnessWithOneMoveRemovedFails() throws {
        for item in try Self.cases() {
            guard let found = try Self.witness(item.level) else { continue }
            var moves: [ClockMove] = found.moves
            #expect(!moves.isEmpty, "\(item.level.id): a non-trivial witness")
            if moves.isEmpty { continue }
            moves.removeLast()
            let short: ClockWitness = ClockWitness(target: found.target, moves: moves,
                                                   solvingSettings: found.solvingSettings, work: found.work,
                                                   contrast: found.contrast, noContrast: found.noContrast)
            #expect(!Replay.verify(item.level, witness: short), "\(item.level.id): one move removed")
        }
    }

    @Test func witnessWithWrongTargetFails() throws {
        for item in try Self.cases() {
            guard let found = try Self.witness(item.level) else { continue }
            var target: ClockSettings = found.target
            let steps: Int = item.level.dials[0].steps
            target.dialSteps[0] = (target.dialSteps[0] + 1) % steps
            let wrong: ClockWitness = ClockWitness(target: target, moves: found.moves,
                                                   solvingSettings: found.solvingSettings, work: found.work,
                                                   contrast: found.contrast, noContrast: found.noContrast)
            #expect(!Replay.verify(item.level, witness: wrong), "\(item.level.id): wrong target")
        }
    }

    @Test func witnessBeyondMoveBudgetFails() throws {
        let tight: Level = try Self.oneDialUp(budget: 2)
        let up: ClockMove = ClockMove(control: 0, delta: 1)
        let long: ClockWitness = Self.handWitness(target: ClockSettings(dialSteps: [3], ratioIndices: []),
                                                  moves: [up, up, up])
        #expect(long.moveCount > tight.budget)
        #expect(!Replay.verify(tight, witness: long))
        let roomy: Level = try Self.oneDialUp(budget: 3)
        #expect(Replay.verify(roomy, witness: long))
    }

    @Test func actionsListMovesThenCommit() throws {
        let cases: [Case] = try Self.cases()
        let level: Level = cases[4].level
        #expect(level.dials.count == 1 && level.ratios.count == 1)
        let moves: [ClockMove] = [ClockMove(control: 0, delta: 1), ClockMove(control: 1, delta: 1),
                                  ClockMove(control: 0, delta: -1), ClockMove(control: 1, delta: -1)]
        let actions: [Action] = Replay.actions(for: Self.handWitness(target: level.startSettings, moves: moves),
                                               in: level)
        let expected: [Action] = [.turn(dial: 0, by: 1, tick: 0), .shift(selector: 0, by: 1, tick: 1),
                                  .turn(dial: 0, by: -1, tick: 2), .shift(selector: 0, by: -1, tick: 3),
                                  .commit(tick: 4)]
        #expect(actions == expected)
        let twoDials: Level = cases[5].level
        let dialMoves: [ClockMove] = [ClockMove(control: 1, delta: -1), ClockMove(control: 0, delta: 1)]
        let dialActions: [Action] = Replay.actions(for: Self.handWitness(target: twoDials.startSettings,
                                                                         moves: dialMoves), in: twoDials)
        let dialExpected: [Action] = [.turn(dial: 1, by: -1, tick: 0), .turn(dial: 0, by: 1, tick: 1),
                                      .commit(tick: 2)]
        #expect(dialActions == dialExpected)
        let none: [Action] = Replay.actions(for: Self.handWitness(target: level.startSettings, moves: []), in: level)
        #expect(none == [.commit(tick: 0)])
    }

    // MARK: - Contrast

    @Test func contrastBlocksWithItsReason() throws {
        for item in try Self.cases() {
            guard let found = try Self.witness(item.level) else { continue }
            #expect(!found.noContrast, "\(item.level.id): a contrast exists")
            guard let contrast = found.contrast else {
                Issue.record("\(item.level.id): no contrast reported")
                continue
            }
            var actions: [Action] = Replay.actions(for: found, in: item.level)
            actions.removeLast()
            let n: Int = found.moveCount
            actions.append(Replay.action(for: contrast.move, in: item.level, tick: n))
            actions.append(.commit(tick: n + 1))
            var play: Play = Play(level: item.level)
            var refused: Int = 0
            for action in actions {
                if case .failure = play.apply(action) { refused += 1 }
            }
            #expect(refused == 0, "\(item.level.id): every action accepted")
            #expect(play.state.status == .blocked(contrast.reason), "\(item.level.id): blocked by the contrast")
        }
    }

    // MARK: - Replay digest

    @Test func scriptHasRefusalsUndoRedoAndRestart() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: Int = 0
        for action in actions {
            if case .failure = play.apply(action) { refused += 1 }
        }
        #expect(refused == 4)
        #expect(play.state.status == .solved)
        #expect(play.state.settings == Fixture.settings(2, 1))
        #expect(play.state.movesSpent == 3)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try Self.scriptLevel()
        let hash: String = Replay.digest(level, actions: Self.script())
        if Self.pinnedDigest == "RECORD" {
            print("RippleClockworkReplayTests pin digest: \(hash)")
            Issue.record("replay digest not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsRecomputation() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        #expect(value == Self.recomputed(level, actions: actions))
        #expect(value.count == 64)
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).state.fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        #expect(Replay.digest(level, actions: actions) == first)
        var changed: [Action] = actions
        changed[0] = .turn(dial: 0, by: 2, tick: 0)
        #expect(Replay.digest(level, actions: changed) != first)
        var shifted: [Action] = actions
        shifted[18] = .shift(selector: 0, by: -1, tick: 12)
        #expect(Replay.digest(level, actions: shifted) != first)
    }

    @Test func digestIgnoresTicksOfAcceptedActions() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        var play: Play = Play(level: level)
        var retimed: [Action] = []
        var lastTick: Int = 0
        var changedTicks: Int = 0
        for index in 0..<actions.count {
            let action: Action = actions[index]
            switch play.apply(action) {
            case .success:
                let tick: Int = 100 + 2 * index
                #expect(tick >= lastTick)
                lastTick = tick
                if tick != action.tick { changedTicks += 1 }
                retimed.append(Self.retimed(action, tick))
            case .failure:
                retimed.append(action)
            }
        }
        #expect(changedTicks == 16)
        var check: Play = Play(level: level)
        var refused: Int = 0
        for action in retimed {
            if case .failure = check.apply(action) { refused += 1 }
        }
        #expect(refused == 4)
        #expect(Replay.digest(level, actions: retimed) == Replay.digest(level, actions: actions))
    }

    // MARK: - Shared pipeline

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        for item in try Self.cases() {
            guard let found = try Self.witness(item.level) else { continue }
            let rules: RippleClockworkPuzzle = RippleClockworkPuzzle(level: item.level)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.moveCount)
            let puzzle: PuzzleLevel<RippleClockworkPuzzle> = try PuzzleLevel<RippleClockworkPuzzle>(
                rulesID: rules.rulesID, start: item.level.startSettings, solution: found.moves, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzle, rules: rules)
            #expect(certificate.verdict == .valid, "\(item.level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(item.level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        #expect(certified >= 5)
    }
}
