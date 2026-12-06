// ScenarioScript+Pairs — feature R03-G07-10 T-R03G0710-003 (agent B) (research R2 B2, B3; FR-R03G0710-012;
// contract specs/r03-g07-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience").
// The pair loops Gradient Locksmith and Color Alchemy Spires copied, lifted with the same checks, entries and steps
// in the same order so both games' committed `scenario-manifest.json` regenerate byte-identical:
//
//   B2 failOnFirstUnsolvedPair  their `fail`: the level at its start and unsolved there, the first move pair whose
//                               move applies and leaves the level unsolved, the budget spent alternating it, then
//                               `play.commit`, which must fail (the shared `spendAndFail`, S2);
//   B2 sweepFirstPair           their `sweep`: the level at its start, the first move pair alternated while the budget
//                               allows (the shared `sendAlternating`, S2); no commit;
//   B3 orderedIfLegal           their `compatibilityTurns` (GL) and `targetBuild` (CAS): a reordered move list when
//                               the game's own precheck holds, it fits the moves left, every move applies in order and
//                               the end state is the game's goal; else the witness's own moves.
//
// The game keeps the choice of pairs, its own judge, its own move rule and its own precheck. A failed check marks the
// script broken exactly where the games' loops did (`require`), and the loops go on as theirs did. Compiles only under
// DEBUG or VISUALCORE_AUTOMATION, as `ScenarioScript` does.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation

extension ScenarioScript {
    /// Fails the open level by spending its budget on the first unsolved move pair (B2, the `fail` of Gradient
    /// Locksmith and Color Alchemy Spires): requires `atStart` and then requires `startSolved` false (each marks the
    /// script broken and play goes on, as the games' loops do); picks the first of `pairs` whose `move` applies and
    /// leaves the level unsolved (`solvesAfter(move)` is `false`; `nil`, a move that does not apply, and `true`, a
    /// move that solves, skip the pair); then ``spendAndFail(_:_:count:failedCode:)`` alternates `command(move)` and
    /// `command(back)` `remaining` times and commits, which must give `failedCode`. When no pair qualifies the
    /// script is marked broken and nothing is sent.
    ///
    /// With the start unsolved and the moved state unsolved, the state the budget ends on (the start for an even
    /// `remaining`, the moved state for an odd one) never solves, so the commit fails the level.
    ///
    /// Cost: at most one `solvesAfter` per pair plus `remaining` + 1 ``send(_:_:steps:expect:)``.
    public mutating func failOnFirstUnsolvedPair<Move>(_ pairs: [(move: Move, back: Move)], atStart: Bool,
                                                       startSolved: Bool, solvesAfter: (Move) -> Bool?,
                                                       command: (Move) -> (control: String, values: [Double]),
                                                       remaining: Int, failedCode: String) {
        require(atStart)
        require(!startSolved)
        let unsolved: (move: Move, back: Move)? = pairs.first(where: { (pair: (move: Move, back: Move)) -> Bool in
            solvesAfter(pair.move) == false
        })
        guard let pair = unsolved else {
            require(false)
            return
        }
        spendAndFail(command(pair.move), command(pair.back), count: remaining, failedCode: failedCode)
    }

    /// The longest legal sweep of the open level over its first move pair (B2, the `sweep` of Gradient Locksmith and
    /// Color Alchemy Spires): requires `atStart` (marks the script broken and play goes on); then
    /// ``sendAlternating(_:_:count:firstSteps:)`` alternates `command(move)` and `command(back)` of the first of
    /// `pairs` `remaining` times, the first after `firstSteps` steps and the others 1 step apart, each accepted; no
    /// commit. With no pair, or `remaining` 0 or below, the script is marked broken and nothing is sent.
    ///
    /// Cost: `remaining` ``send(_:_:steps:expect:)``.
    public mutating func sweepFirstPair<Move>(_ pairs: [(move: Move, back: Move)], atStart: Bool,
                                              command: (Move) -> (control: String, values: [Double]),
                                              remaining: Int, firstSteps: Int) {
        require(atStart)
        guard let pair = pairs.first else {
            require(false)
            return
        }
        sendAlternating(command(pair.move), command(pair.back), count: remaining, firstSteps: firstSteps)
    }

    /// The reordered moves when they are a legal play to the goal, else the fallback (B3, Gradient Locksmith's
    /// `compatibilityTurns` and Color Alchemy Spires' `targetBuild`): `ordered` when `precheck` holds,
    /// `ordered.count <= movesLeft`, every move applies in order from `start` (`apply` non-nil) and the state they end
    /// on is `reached`; otherwise `fallback`. Moves after the first that does not apply are not tried. Pure.
    ///
    /// Cost: at most `ordered.count` `apply` calls plus one `reached`.
    public static func orderedIfLegal<Move, State>(_ ordered: [Move], fallback: [Move], start: State, movesLeft: Int,
                                                   precheck: Bool, apply: (Move, State) -> State?,
                                                   reached: (State) -> Bool) -> [Move] {
        guard precheck, ordered.count <= movesLeft else { return fallback }
        var state: State = start
        for move in ordered {
            guard let next = apply(move, state) else { return fallback }
            state = next
        }
        return reached(state) ? ordered : fallback
    }
}
#endif
