// PuzzleReplayTests — feature R03-G06-02 T-R03G0602-002 (FR-R03G0602-010, 011; second-pass clarification 5). The
// shared replay over a toy counter play (digests rebuilt by hand with `FingerprintChain.digest`) and over toy
// `PuzzleRules` (states reached, nil at an unlisted or refused move).
import Testing
@testable import VisualCoreSimulation

/// A toy value-type play: a counter that adds a step and refuses any step that would make it negative.
private struct ReplayCounterPlay: Equatable {
    var value: Int
    var accepted: Int = 0

    /// Adds `step` unless the result would be negative; a refusal leaves the play unchanged.
    mutating func apply(_ step: Int) {
        let next: Int = value + step
        guard next >= 0 else { return }
        value = next
        accepted += 1
    }

    var fingerprint: String { "counter|\(value)|\(accepted)" }
}

/// The digest of `actions` over a counter starting at `start`, through `PuzzleReplay`.
private func counterDigest(_ start: Int, _ actions: [Int]) -> String {
    PuzzleReplay.digest(from: ReplayCounterPlay(value: start), actions: actions,
                        apply: { (play: inout ReplayCounterPlay, step: Int) in play.apply(step) },
                        fingerprint: { (play: ReplayCounterPlay) in play.fingerprint })
}

/// The fingerprints of the same replay collected by hand: the start, then one after every action.
private func counterFingerprints(_ start: Int, _ actions: [Int]) -> [String] {
    var play: ReplayCounterPlay = ReplayCounterPlay(value: start)
    var lines: [String] = [play.fingerprint]
    for step in actions {
        play.apply(step)
        lines.append(play.fingerprint)
    }
    return lines
}

/// Toy rules: a counter in 0 … 9 whose legal moves are +1 and +2 (only those keeping it ≤ 9), and +3 everywhere;
/// `apply` refuses +3 from an odd state and any move it does not list.
private struct ReplayStepRules: PuzzleRules {
    var rulesID: String { "replay-step" }

    func moves(in state: Int) -> [Int] {
        var result: [Int] = []
        for step in [1, 2] where state + step <= 9 { result.append(step) }
        result.append(3)
        return result
    }

    func apply(_ move: Int, to state: Int) -> Int? {
        guard move == 1 || move == 2 || move == 3 else { return nil }
        if move == 3 { return state % 2 == 0 && state + 3 <= 9 ? state + 3 : nil }
        return state + move <= 9 ? state + move : nil
    }

    func isSolved(_ state: Int) -> Bool { state == 9 }
}

@Suite struct PuzzleReplayTests {
    @Test func digestEqualsChainOfHandCollectedFingerprints() {
        let actions: [Int] = [2, 3, -1, 4]
        let lines: [String] = counterFingerprints(1, actions)
        #expect(lines.count == actions.count + 1)
        #expect(counterDigest(1, actions) == FingerprintChain.digest(lines))
        #expect(counterDigest(1, actions).count == 64)
    }

    @Test func emptyActionListHashesTheStartAlone() {
        let empty: [Int] = []
        let start: ReplayCounterPlay = ReplayCounterPlay(value: 5)
        #expect(counterDigest(5, empty) == FingerprintChain.digest([start.fingerprint]))
        #expect(counterDigest(5, empty) != counterDigest(4, empty))
    }

    @Test func oneChangedActionChangesTheDigest() {
        let base: [Int] = [1, 2, 3, 4]
        let changed: [Int] = [1, 2, 5, 4]
        #expect(counterDigest(0, base) != counterDigest(0, changed))
        #expect(counterDigest(0, base) == counterDigest(0, base))
    }

    @Test func refusedActionAppendsUnchangedFingerprint() {
        let actions: [Int] = [2, -5, 1]
        let lines: [String] = counterFingerprints(1, actions)
        #expect(lines.count == 4)
        #expect(lines[2] == lines[1])
        #expect(lines[1] == "counter|3|1")
        #expect(counterDigest(1, actions) == FingerprintChain.digest(lines))
        let skipped: [Int] = [2, 1]
        #expect(counterDigest(1, actions) != counterDigest(1, skipped))
    }

    @Test func replayedReturnsStartForNoMoves() {
        let none: [Int] = []
        #expect(PuzzleReplay.replayed(ReplayStepRules(), moves: none, from: 4) == 4)
    }

    @Test func replayedReachesExpectedStateForListedMoves() {
        let moves: [Int] = [2, 3, 1, 2]
        #expect(PuzzleReplay.replayed(ReplayStepRules(), moves: moves, from: 0) == 8)
        let single: [Int] = [1]
        #expect(PuzzleReplay.replayed(ReplayStepRules(), moves: single, from: 8) == 9)
    }

    @Test func replayedIsNilAtMoveNotListed() {
        let rules: ReplayStepRules = ReplayStepRules()
        #expect(!rules.moves(in: 8).contains(2))
        let moves: [Int] = [1, 2]
        #expect(PuzzleReplay.replayed(rules, moves: moves, from: 7) == nil)
        let unknown: [Int] = [4]
        #expect(PuzzleReplay.replayed(rules, moves: unknown, from: 0) == nil)
    }

    @Test func replayedIsNilAtListedMoveRefusedByApply() {
        let rules: ReplayStepRules = ReplayStepRules()
        #expect(rules.moves(in: 1).contains(3))
        #expect(rules.apply(3, to: 1) == nil)
        let moves: [Int] = [1, 3, 1]
        #expect(PuzzleReplay.replayed(rules, moves: moves, from: 0) == nil)
    }
}
