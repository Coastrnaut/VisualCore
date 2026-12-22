// ScenarioScript+Open — feature R03-G09-10 T-R03G0910-006 (agent B) (research R2; FR-R03G0910-012; contract
// specs/r03-g09-10-implementation-lock-and-device-read/contracts/api.md, D1 in section "VisualCoreExperience").
// The open-ended Failure analog Phase Prism wrote as its own `fail()` (PhasePrismScenarios.swift lines 485–505 at
// R03-G08-10), lifted with the same checks, entries and steps in the same order so Phase Prism's committed
// `scenario-manifest.json` regenerates byte-identical and Polar Waveglass, whose non-solving commit also leaves the
// play open, calls it instead of copying it:
//
//   D1 failOpenOnFirstUnsolvedPair  the level at its start and unsolved there, the first move pair whose move applies
//                                   and leaves the level unsolved (C5 `firstUnsolvedPair`), the budget spent
//                                   alternating it (S2 `sendAlternating`), then `play.commit`, accepted with no
//                                   outcome and the game's open failed-commit state, then the pair's move once more,
//                                   refused with the game's budget code. Never `level-failed` (unlike B2
//                                   `failOnFirstUnsolvedPair` and S2 `spendAndFail`).
//
// The game keeps the choice of pairs, its own judge, its own "left open" test and its own budget code. A failed check
// marks the script broken exactly where Phase Prism's body did (`require`), and the play goes on as it did. Compiles
// only under DEBUG or VISUALCORE_AUTOMATION, as `ScenarioScript` does.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation

extension ScenarioScript {
    /// The open-ended Failure analog (D1, Phase Prism's `fail()` of R03-G08-10, lifted): requires `atStart` and then
    /// requires `startSolved` false (each marks the script broken and play goes on, as B2 does); picks the first of
    /// `pairs` whose move applies and leaves the level unsolved (C5 ``firstUnsolvedPair(_:solvesAfter:)``; `nil`, a
    /// move that does not apply, and `true`, a move that solves, skip the pair; when none qualifies the script is
    /// marked broken and nothing is sent); alternates `command(move)` and `command(back)` `remaining` times, the first
    /// after 1 step and the others 1 apart, each accepted (S2 ``sendAlternating(_:_:count:firstSteps:)``); sends
    /// `play.commit` 1 step later, which must be accepted, leave `core.outcome == nil` and satisfy `leftOpen(core)`
    /// (the game's open failed-commit state); then sends `command(move)` once more 1 step later, which must be refused
    /// with exactly `exhaustedCode`. Never expects `level-failed`. The same entries, steps and order as Phase Prism's
    /// former body, so its manifest regenerates byte-identical.
    ///
    /// Every failing check (not at the start, a solved start, no qualifying pair, a refused move, a refused commit, a
    /// commit that ends the level or does not leave it open, a last move accepted or refused with another code) marks
    /// the script broken, so its `spec` and the game's `manifest(for:)` are nil.
    ///
    /// Cost: at most one `solvesAfter` per pair plus `remaining` + 2 ``send(_:_:steps:expect:)`` and one `leftOpen`.
    /// Deterministic: the same script and arguments give the same entries.
    public mutating func failOpenOnFirstUnsolvedPair<Move>(_ pairs: [(move: Move, back: Move)], atStart: Bool,
                                                          startSolved: Bool, solvesAfter: (Move) -> Bool?,
                                                          command: (Move) -> (control: String, values: [Double]),
                                                          remaining: Int, leftOpen: (Core) -> Bool,
                                                          exhaustedCode: String) {
        require(atStart)
        require(!startSolved)
        let unsolved: (move: Move, back: Move)? = Self.firstUnsolvedPair(pairs, solvesAfter: solvesAfter)
        guard let pair = unsolved else {
            require(false)
            return
        }
        let move: (control: String, values: [Double]) = command(pair.move)
        sendAlternating(move, command(pair.back), count: remaining, firstSteps: 1)
        let commit: String = "play.commit"
        send(commit, expect: .accepted)
        require(core.outcome == nil)
        require(leftOpen(core))
        let refused: String = send(move.control, move.values, expect: .refused)
        require(refused == exhaustedCode)
    }
}
#endif
