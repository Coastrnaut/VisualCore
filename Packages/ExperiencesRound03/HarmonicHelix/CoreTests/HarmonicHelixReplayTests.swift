// HarmonicHelixReplayTests — feature R03-G01-02 T-R03G0102-005 (agent B) (FR-R03G0102-008, 009; SC-R03G0102-005;
// clarification 4; research D3; contracts/solver.md). The replay digest and the public witness check: a fixed list of
// 20 actions on the play fixture level (budget 4) with 7 refused actions and two accepted undos gives a pinned digest
// (pinned after two agreeing host runs; while the constant is "RECORD" the test prints
// `PROBE replay-digest <value>` and fails with the value); a recomputation here from the fingerprints collected through
// `HarmonicHelixPlay` and hashed with `StableHash` equals the digest; the digest repeats, and changing one action
// changes it. `verify` accepts hand-built witnesses (16 turns of +1 to step 16, 16 turns of −1 to step 48) and the
// solver's witness of the fixture, and refuses a witness with one turn removed, a witness whose move count differs
// from its turns and a witness longer than the level's move budget. `actions(for:)` gives the turns at ticks 0, 1, 2,
// … then one commit. The level is `HarmonicHelixPlayTests.level` (one dial of 64 steps, start 0; steps 16 and 48 pass
// the ring, every other step misses it). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixReplayTests {
    typealias Action = HarmonicHelixAction
    typealias Play = HarmonicHelixPlay
    typealias Level = HarmonicHelixLevel
    typealias Replay = HarmonicHelixReplay

    /// The pinned digest of ``script()`` on ``scriptLevel()``, recorded after two agreeing host runs (T-R03G0102-008).
    static let pinnedDigest: String = "72b1466efb73381ed0a90f502b6daddbf95dfb0173b59dfdf7bec23a09328f9d"

    /// The level of the digest script: the play fixture with a budget of 4 moves.
    static func scriptLevel() throws -> Level {
        try HarmonicHelixPlayTests.level(id: "replay-script", budget: 4)
    }

    /// The fixed 20 actions (comments give the expected outcome; 7 are refused, two undos are accepted).
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.turn(dial: 0, by: 1, tick: 0))        // [1], 1 move
        s.append(.turn(dial: 1, by: 1, tick: 1))        // refused: unknown dial
        s.append(.turn(dial: 0, by: 0, tick: 1))        // refused: invalid amount
        s.append(.turn(dial: 0, by: 15, tick: 1))       // [16], 2 moves
        s.append(.undo(tick: 2))                        // [1], 1 move
        s.append(.redo(tick: 2))                        // [16], 2 moves
        s.append(.turn(dial: 0, by: 1, tick: 1))        // refused: stale tick
        s.append(.commit(tick: 3))                      // solved
        s.append(.turn(dial: 0, by: 1, tick: 4))        // refused: level ended
        s.append(.undo(tick: 4))                        // [16], 2 moves, playing
        s.append(.set(dial: 0, step: 64, tick: 5))      // refused: step out of range
        s.append(.set(dial: 0, step: 30, tick: 5))      // [30], 3 moves
        s.append(.commit(tick: 6))                      // blocked: ring missed
        s.append(.turn(dial: 0, by: 1, tick: 7))        // [31], 4 moves
        s.append(.turn(dial: 0, by: 1, tick: 8))        // refused: budget exhausted
        s.append(.commit(tick: 9))                      // failed: no moves left
        s.append(.restart(tick: 10))                    // [0], 0 moves
        s.append(.redo(tick: 10))                       // refused: nothing to redo
        s.append(.turn(dial: 0, by: -16, tick: 11))     // [48], 1 move
        s.append(.commit(tick: 12))                     // solved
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
            text += line
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// A witness with `turns`, its move count (defaults to the turn count) and a placeholder contrast.
    static func witness(_ turns: [HelixMove], target: [Int], moves: Int? = nil) -> HelixWitness {
        let contrast: HelixContrast = HelixContrast(move: HelixMove(dial: 0, delta: 1),
                                                    reason: .ringMissed(spiral: 0, order: 0))
        return HelixWitness(target: target, turns: turns, moves: moves ?? turns.count, solvingSettings: 2, work: 64,
                            contrast: contrast, noContrast: false)
    }

    /// `count` turns of dial 0 by `delta`.
    static func repeated(_ delta: Int, count: Int) -> [HelixMove] {
        var turns: [HelixMove] = []
        for _ in 0..<count { turns.append(HelixMove(dial: 0, delta: delta)) }
        return turns
    }

    @Test func scriptHasRefusalsAndAnUndo() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: Int = 0
        var undone: Int = 0
        for action in actions {
            let result: Result<HarmonicHelixState, ActionRejected> = play.apply(action)
            switch result {
            case .failure:
                refused += 1
            case .success:
                if case .undo = action { undone += 1 }
            }
        }
        #expect(refused == 7)
        #expect(undone == 2)
        #expect(play.state.status == .solved)
        #expect(play.state.steps == [48])
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try Self.scriptLevel()
        let value: String = Replay.digest(level, actions: Self.script())
        if Self.pinnedDigest == "RECORD" {
            print("PROBE replay-digest \(value)")
            Issue.record("replay digest not pinned yet; record this value: \(value)")
        } else {
            #expect(value == Self.pinnedDigest)
        }
    }

    @Test func digestEqualsRecomputation() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        let expected: String = Self.recomputed(level, actions: actions)
        #expect(value == expected)
        #expect(value.count == 64)
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).state.fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestRepeatsAndChangesWithOneAction() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        let second: String = Replay.digest(level, actions: actions)
        #expect(first == second)
        var changed: [Action] = actions
        changed[3] = .turn(dial: 0, by: 14, tick: 1)
        let other: String = Replay.digest(level, actions: changed)
        #expect(other != first)
        var refusedChanged: [Action] = actions
        refusedChanged[1] = .turn(dial: 0, by: 2, tick: 1)
        let third: String = Replay.digest(level, actions: refusedChanged)
        #expect(third != first)
    }

    @Test func actionsListTurnsThenCommit() {
        let turns: [HelixMove] = [HelixMove(dial: 0, delta: 1), HelixMove(dial: 1, delta: -1),
                                  HelixMove(dial: 0, delta: 1)]
        let actions: [Action] = Replay.actions(for: Self.witness(turns, target: [2, 7]))
        let expected: [Action] = [.turn(dial: 0, by: 1, tick: 0), .turn(dial: 1, by: -1, tick: 1),
                                  .turn(dial: 0, by: 1, tick: 2), .commit(tick: 3)]
        #expect(actions == expected)
        let none: [Action] = Replay.actions(for: Self.witness([], target: [0]))
        #expect(none == [.commit(tick: 0)])
    }

    @Test func handBuiltWitnessesVerify() throws {
        let level: Level = try HarmonicHelixPlayTests.level(id: "replay-verify", budget: 20)
        let forward: HelixWitness = Self.witness(Self.repeated(1, count: 16), target: [16])
        let backward: HelixWitness = Self.witness(Self.repeated(-1, count: 16), target: [48])
        #expect(Replay.verify(level, witness: forward))
        #expect(Replay.verify(level, witness: backward))
    }

    @Test func witnessWithOneTurnRemovedFails() throws {
        let level: Level = try HarmonicHelixPlayTests.level(id: "replay-verify", budget: 20)
        var turns: [HelixMove] = Self.repeated(1, count: 16)
        turns.removeLast()
        let short: HelixWitness = Self.witness(turns, target: [16])
        #expect(!Replay.verify(level, witness: short))
        let miscounted: HelixWitness = Self.witness(turns, target: [16], moves: 16)
        #expect(!Replay.verify(level, witness: miscounted))
        let overstated: HelixWitness = Self.witness(Self.repeated(1, count: 16), target: [16], moves: 15)
        #expect(!Replay.verify(level, witness: overstated))
    }

    @Test func witnessBeyondMoveBudgetFails() throws {
        let level: Level = try HarmonicHelixPlayTests.level(id: "replay-budget", budget: 10)
        let long: HelixWitness = Self.witness(Self.repeated(1, count: 16), target: [16])
        #expect(long.moves > level.budget)
        #expect(!Replay.verify(level, witness: long))
    }

    @Test func solverWitnessVerifies() throws {
        let level: Level = try HarmonicHelixPlayTests.level(id: "replay-solver", budget: 20)
        let result: HelixSolveResult = try HarmonicHelixSolver.solve(level)
        switch result {
        case .solved(let found):
            #expect(found.moves == found.turns.count)
            #expect(Replay.verify(level, witness: found))
            var turns: [HelixMove] = found.turns
            if !turns.isEmpty { turns.removeLast() }
            let short: HelixWitness = Self.witness(turns, target: found.target)
            #expect(!Replay.verify(level, witness: short))
        case .trivial, .unsolvable, .undecided:
            Issue.record("expected a solved result, got \(result)")
        }
    }
}
