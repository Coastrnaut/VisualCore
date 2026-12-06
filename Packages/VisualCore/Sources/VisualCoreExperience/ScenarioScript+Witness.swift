// ScenarioScript+Witness — feature R03-G06-10 T-R03G0610-005 (agent D) (research R2 S1 … S3; FR-R03G0610-012;
// contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience").
// The play loops every round-three puzzle's scenario script repeated, lifted with the same entries in the same order
// so every committed `scenario-manifest.json` regenerates byte-identical:
//
//   S1 playWitness      the witness win of Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago
//                       and Color Alchemy Spires: the moves (the first after `firstSteps` steps, the others `gap`
//                       apart), then `play.commit` (after 1 step, or `firstSteps` for an empty witness), which must
//                       give the solved code;
//   S2 sendAlternating  the longest legal sweep of Prism Symphony, Harmonic Archipelago (one command twice) and
//                       Color Alchemy Spires (a move and its inverse): `count` moves alternating, the first after
//                       `firstSteps` steps, the others 1 apart, at least one;
//   S2 spendAndFail     the fail of the same three games: `count` moves alternating 1 step apart, then
//                       `play.commit`, which must give the failed code;
//   S3 failByPatterns   the fail of Harmonic Helix and Ripple Clockwork: the first pattern whose budget of moves and
//                       commit, played on a copy, fails the level is kept; none breaks the script.
//
// Every move must be accepted. The game keeps the choice of moves (its witness, its pair, its patterns) and its own
// checks around them. Compiles only under DEBUG or VISUALCORE_AUTOMATION, as `ScenarioScript` does.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation

extension ScenarioScript {
    /// The control that judges a puzzle's play, `play.commit` (the commit of `PuzzleCoreParts.tailControls`).
    ///
    /// Cost: O(1).
    private static var commitControl: String { "play.commit" }

    /// Wins the open level by its certified witness (S1): each of `moves` must be accepted, the first after
    /// `firstSteps` steps and the others `gap` steps apart; then `play.commit` (after 1 step, or after `firstSteps`
    /// when `moves` is empty) must be accepted and leave the outcome `solvedCode`. A refused move or commit, or
    /// another outcome, marks the script broken; the entries are recorded either way.
    ///
    /// Cost: one ``send(_:_:steps:expect:)`` per move plus one for the commit.
    public mutating func playWitness(_ moves: [(control: String, values: [Double])], firstSteps: Int, gap: Int,
                                     solvedCode: String) {
        for (index, command) in moves.enumerated() {
            send(command.control, command.values, steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        send(Self.commitControl, steps: moves.isEmpty ? firstSteps : 1, expect: .accepted)
        require(core.outcome?.code == solvedCode)
    }

    /// Sends `count` moves alternating `first` (even indices) and `second` (odd indices), each must be accepted: the
    /// first after `firstSteps` steps, the others 1 step apart; no commit (S2, the longest legal sweep). Passing the
    /// same command twice sends it `count` times. A count of 0 or below sends nothing and marks the script broken.
    ///
    /// Cost: one ``send(_:_:steps:expect:)`` per move.
    public mutating func sendAlternating(_ first: (control: String, values: [Double]),
                                         _ second: (control: String, values: [Double]), count: Int,
                                         firstSteps: Int) {
        require(count > 0)
        for index in 0..<max(count, 0) {
            let command: (control: String, values: [Double]) = index % 2 == 0 ? first : second
            send(command.control, command.values, steps: index == 0 ? firstSteps : 1, expect: .accepted)
        }
    }

    /// Spends `count` moves alternating `first` (even indices) and `second` (odd indices), each 1 step after the
    /// last and each must be accepted, then `play.commit` (1 step later) must be accepted and leave the outcome
    /// `failedCode` (S2). A count of 0 or below sends only the commit. A refused move or commit, or another outcome,
    /// marks the script broken.
    ///
    /// Cost: one ``send(_:_:steps:expect:)`` per move plus one for the commit.
    public mutating func spendAndFail(_ first: (control: String, values: [Double]),
                                      _ second: (control: String, values: [Double]), count: Int,
                                      failedCode: String) {
        for index in 0..<max(count, 0) {
            let command: (control: String, values: [Double]) = index % 2 == 0 ? first : second
            send(command.control, command.values, expect: .accepted)
        }
        send(Self.commitControl, expect: .accepted)
        require(core.outcome?.code == failedCode)
    }

    /// Fails the open level by the first of `patterns` that fails it (S3): for each pattern in order, a copy of the
    /// script sends `budget` moves `control` with `prefix` followed by the pattern's value at the move's index modulo
    /// the pattern's length (each 1 step after the last, each must be accepted), then `play.commit`; the first copy
    /// that is not broken and whose outcome is `failedCode` replaces the script. An empty pattern is skipped. When no
    /// pattern fails the level, the script keeps its entries and is marked broken.
    ///
    /// Cost: at most one copy of the script and `budget` + 1 ``send(_:_:steps:expect:)`` per pattern.
    public mutating func failByPatterns(control: String, prefix: [Double], patterns: [[Double]], budget: Int,
                                        failedCode: String) {
        for pattern in patterns where !pattern.isEmpty {
            var trial: ScenarioScript<Core> = self
            for index in 0..<max(budget, 0) {
                trial.send(control, prefix + [pattern[index % pattern.count]], expect: .accepted)
            }
            trial.send(Self.commitControl, expect: .accepted)
            if !trial.broken && trial.core.outcome?.code == failedCode {
                self = trial
                return
            }
        }
        require(false)
    }
}
#endif
