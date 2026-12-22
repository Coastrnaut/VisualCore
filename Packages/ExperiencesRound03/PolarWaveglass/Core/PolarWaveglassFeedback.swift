// PolarWaveglassFeedback — feature R03-G09-07 T-R03G0907-013 (agent B) (FR-R03G0907-005 … 007; SC-R03G0907-003,
// 004; US3; clarifications 2 and 3; edge cases "hint on a solved or impossible play", "hint past the solver budget",
// "unsolvable", "a hint on a fixed dial", "a witness whose first variable needs one step", "a dial that wraps", "a
// failed check after which the player turns a dial"; research D5, D6, D11; contracts/guide.md §PolarWaveglassCore).
// The status sentence of every play, the three-level hints and the degree words of Polar Waveglass.
//
// Sentences (research D5): out of moves first (outcome not ended and moves spent ≥ the budget: the shared
// `GuideSentences.outOfMoves`, which replaces any judgement sentence since no dial step is possible); then one fixed
// sentence per outcome: a failed commit names the gate (from 1) with its spoke or window, the stray crest's spoke and
// radius, or the shard (from 1) with the exact swept interval; solved and impossible their fixed sentences; an open
// play with moves left has nothing to report (nil). A gate outside the level drops its spoke or window clause instead
// of trapping. Radii are the rules' exact integers; no sentence depends on colour.
//
// Hints (research D6, clarification 3, FR-R03G0907-006, 007): the dispatch is the shared `GuideHintRoute.route`: hint
// level 0 gives `.none`; a solved play `.solved`; an impossible play `.impossible`; otherwise one
// `PolarWaveglassSolver.solve(level, start: current setting)`: `trivial` → `.ready`, `undecided` or a solver refusal
// → `.undecided`, `unsolvable` → `.unsolvable`, `solved(witness)` → `.notEnoughMoves` when the witness's step count
// exceeds the moves left (budget − moves spent), else by hint level (1 … 3) the variable of the witness's first step
// (1), that step (2), or that variable's target value (a twist in degrees, a petal count, an amplitude) with the
// number of the witness's steps of that variable (3, counted through the shared `GuideSentences.counted`). The witness
// steps only adjustable dials (`PolarWaveglassRim.variables`), so no hint names a fixed dial. A hint never changes the
// play, its move count or its fingerprint (the play is passed by value and only read).
//
// Degree words (research D11): a twist or spoke of t steps reads "<15 · t>°" (360 ÷ 24 degrees per step, U+00B0);
// this file owns them and the R03-G09-06 input map forwards to ``PolarGuideFeedback/degrees(_:)``. Integers and fixed
// strings only; no clock, no random source. Modelled on Phase Prism's feedback (R03-G08-07).
import Foundation
import VisualCoreSimulation

/// A hint for the current play (research D6, clarification 3). Lenses are 0-based indices (the sentences name them
/// from 1); `direction` is +1 (forward: the twist + 1 mod 24, or the next entry of the dial's allowed list, wrapping)
/// or −1 (back); `value` is the target of the dial (a twist in steps of 15°, 0 … 23; a petal count; an amplitude);
/// `steps` the witness's steps of that dial (≥ 1). Invariant: the variable is an adjustable dial of the level.
///
/// Range: the cases below. Cost: O(1) to compare. Deterministic.
public enum PolarHint: Sendable, Equatable {
    /// Level 1: work on this dial (a lens's petals, amplitude or twist).
    case variable(PolarVariable)
    /// Level 2: the first step — this dial by `direction` (+1 or −1).
    case step(PolarVariable, direction: Int)
    /// Level 3: set this dial to `value`, `steps` steps of it away.
    case target(PolarVariable, value: Int, steps: Int)
    /// The current setting already solves the iris (solver `trivial`).
    case ready
    /// The fastest answer needs more steps than there are moves left.
    case notEnoughMoves
    /// The play is solved; there is nothing to hint.
    case solved
    /// The play ended as impossible (a level certified impossible).
    case impossible
    /// The solver's budget ran out first (solver `undecided`) or the solver refused the request.
    case undecided
    /// No setting of the dials solves the iris (solver `unsolvable`).
    case unsolvable
    /// No hint is shown (hint level 0).
    case none
}

/// The status sentences, hints and degree words of Polar Waveglass. Deterministic.
public enum PolarGuideFeedback {
    /// The sentence of a solved check (FR-R03G0907-005).
    static let solvedSentence: String = "Every gate holds a crest and every shard is clear: the iris blooms."
    /// The sentence of an impossible level and of an unsolvable or impossible hint (FR-R03G0907-005, 007).
    static let impossibleSentence: String = "No setting solves this iris."
    /// The hint sentence of a solved play (spec edge cases).
    static let solvedHintSentence: String = "The iris blooms."
    /// The hint sentence of a setting that already solves (spec US3 scenario 5).
    static let readySentence: String = "The iris would bloom: press Check."

    /// The degrees of one twist or spoke step: 15 (360 ÷ 24 spokes, research D11). Range: fixed. Cost: O(1).
    /// Deterministic.
    static let degreesPerSpoke: Int = 360 / PolarWaveglassLevel.spokes
    /// The degree sign, U+00B0 (research D11). Range: fixed. Cost: O(1). Deterministic.
    static let degreeSign: String = "\u{00B0}"
    /// The out-of-moves sentence: the shared `GuideSentences.outOfMoves` ("Out of moves — undo or restart to keep
    /// playing", U+2014 dash, no final stop). Range: fixed text. Cost: O(1). Deterministic.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The sentence of the acknowledge control when no acknowledge step is shown: the shared
    /// `GuideSentences.nothingToAcknowledge` (spec "Invalid actions"). Range: fixed text. Cost: O(1). Deterministic.
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    /// The degree words of a twist or spoke of `steps` steps: "<15 · steps>°" (research D11; the R03-G09-06 readings'
    /// words, which the Scene's `PolarWaveglassInputMap.degrees(_:)` forwards to).
    ///
    /// Example: `degrees(0)` is "0°", `degrees(1)` "15°", `degrees(23)` "345°".
    ///
    /// Range: any Int (not wrapped; the rules give 0 … 23). Cost: O(digits). Deterministic: pure, no locale.
    public static func degrees(_ steps: Int) -> String {
        "\(steps * degreesPerSpoke)" + degreeSign
    }

    /// Whether `play` is out of moves (clarification 2): its outcome has not ended (open or a failed commit) and its
    /// moves spent reach its level's budget, so no dial step is possible.
    ///
    /// Range: any play. Cost: O(1). Deterministic.
    public static func isOutOfMoves(_ play: PolarWaveglassPlay) -> Bool {
        !play.outcome.hasEnded && play.moves >= play.level.budget
    }

    /// The one sentence of `play` after a check (spec US3 scenarios 1 … 3, FR-R03G0907-005; research D5):
    /// - out of moves (``isOutOfMoves(_:)``, taking precedence over any judgement) → "Out of moves — undo or restart
    ///   to keep playing";
    /// - `open` with moves left → nil (the line is cleared after a step until the next check);
    /// - `failedCommit(gateMissed(g))` → "No crest reaches gate <g + 1> at spoke <s>: move a crest onto it." (s the
    ///   gate's spoke);
    /// - `failedCommit(crestOutsideWindow(g, r))` → "The crest at gate <g + 1> has radius <r>, outside <lo> to <hi>."
    ///   (lo, hi the gate's window);
    /// - `failedCommit(strayCrest(s, r))` → "A stray crest at spoke <s>, radius <r>: every crest needs a gate.";
    /// - `failedCommit(shardCrossed(k, low, high))` → "The rim crosses shard <k + 1> from <low> to <high>: it must pass
    ///   clear.";
    /// - `solved` → "Every gate holds a crest and every shard is clear: the iris blooms.";
    /// - `impossible` → "No setting solves this iris.".
    ///
    /// Example: pw-002 at its contrast setting → "The crest at gate 1 has radius 144, outside <lo> to <hi>.".
    ///
    /// Range: any play; a gate outside the level reads "No crest reaches gate <g + 1>: move a crest onto it." or "The
    /// crest at gate <g + 1> has radius <r>, outside its window." instead of trapping; a failed commit judged solved
    /// or impossible (never given by the rules) reads as that outcome. Cost: O(1). Deterministic; never depends on
    /// colour.
    public static func sentence(for play: PolarWaveglassPlay) -> String? {
        if isOutOfMoves(play) { return outOfMovesSentence }
        let gates: [PolarWaveglassLevel.Gate] = play.level.gates
        switch play.outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.solved):
            return solvedSentence
        case .impossible, .failedCommit(.impossible):
            return impossibleSentence
        case .failedCommit(.gateMissed(let gate)):
            guard gate >= 0, gate < gates.count else {
                return "No crest reaches gate \(gate + 1): move a crest onto it."
            }
            return "No crest reaches gate \(gate + 1) at spoke \(gates[gate].spoke): move a crest onto it."
        case .failedCommit(.crestOutsideWindow(let gate, let radius)):
            guard gate >= 0, gate < gates.count else {
                return "The crest at gate \(gate + 1) has radius \(radius), outside its window."
            }
            return "The crest at gate \(gate + 1) has radius \(radius), outside \(gates[gate].lo) to "
                + "\(gates[gate].hi)."
        case .failedCommit(.strayCrest(let spoke, let radius)):
            return "A stray crest at spoke \(spoke), radius \(radius): every crest needs a gate."
        case .failedCommit(.shardCrossed(let shard, let low, let high)):
            return "The rim crosses shard \(shard + 1) from \(low) to \(high): it must pass clear."
        }
    }

    /// "lens <i + 1>'s <dial>" with the dial word petals, amplitude or twist. Cost: O(1).
    static func dialName(_ variable: PolarVariable) -> String {
        "lens \(variable.lens + 1)'s " + variable.dial.rawValue
    }

    /// The target words of `value` on `dial`: degrees for a twist (``degrees(_:)``), the plain number otherwise.
    /// Cost: O(digits).
    static func valueWords(_ value: Int, dial: PolarDial) -> String {
        switch dial {
        case .twist: degrees(value)
        case .petals, .amplitude: "\(value)"
        }
    }

    /// The sentence shown and announced for `hint` (spec US3 scenarios 4 … 6, FR-R03G0907-006, 007, clarification 3,
    /// edge cases; "" for `.none`):
    /// - variable: "Work on lens 1's twist." (or "petals", "amplitude");
    /// - step: "Turn lens 1's twist forward one step." (+1) or "Turn lens 1's twist back one step." (−1);
    /// - target: "Set lens 1's twist to 0° (2 steps).", "Set lens 1's petals to 3 (1 step)." or "Set lens 1's
    ///   amplitude to 3 (1 step)." (the twist in degrees, ``degrees(_:)``; the count through the shared
    ///   `GuideSentences.counted`, "(1 step)" for one);
    /// - ready "The iris would bloom: press Check."; notEnoughMoves the shared "Not enough moves left to reach an
    ///   answer: undo or restart."; solved "The iris blooms."; impossible and unsolvable "No setting solves this
    ///   iris."; undecided the shared "No answer was found in time: try undo or restart.".
    ///
    /// Range: any hint (lenses are named index + 1 whether or not they exist; a twist value is not wrapped). Cost:
    /// O(1). Deterministic; never names a colour.
    public static func hintSentence(_ hint: PolarHint) -> String {
        switch hint {
        case .variable(let variable):
            return "Work on " + dialName(variable) + "."
        case .step(let variable, let direction):
            return "Turn " + dialName(variable) + " \(direction >= 0 ? "forward" : "back") one step."
        case .target(let variable, let value, let steps):
            return "Set " + dialName(variable) + " to " + valueWords(value, dial: variable.dial) + " ("
                + GuideSentences.counted(steps, "step") + ")."
        case .ready:
            return readySentence
        case .notEnoughMoves:
            return GuideSentences.notEnoughMoves
        case .solved:
            return solvedHintSentence
        case .impossible, .unsolvable:
            return impossibleSentence
        case .undecided:
            return GuideSentences.noAnswerInTime
        case .none:
            return ""
        }
    }

    /// The hint of hint level `ladderLevel` (the shared `HintLadder.level`, 0 … 3) for `play` of `level` (research
    /// D6, clarification 3; see the file header), dispatched by the shared `GuideHintRoute.route` with the cost
    /// `witness.moveCount` against the moves left `level.budget − moves spent`. Level 0 or below gives `.none`; above
    /// 3 is taken as 3. The play is not changed (it is passed by value and only read).
    ///
    /// Range: `play` a play of `level` (a setting that is not a board of `level` makes the solver refuse, giving
    /// `.undecided`); `budget` 1 … `PolarWaveglassSolver.maxBudget` search nodes (default
    /// `PolarWaveglassSolver.defaultBudget`, 4,000,000; a budget out of range makes the solver refuse, giving
    /// `.undecided`). Cost: at most one `PolarWaveglassSolver.solve` within `budget` (the campaign's largest witness
    /// work is 5,476 nodes) plus O(witness steps ≤ 14). Deterministic.
    public static func hint(level: PolarWaveglassLevel, play: PolarWaveglassPlay, ladderLevel: Int,
                            budget: Int = PolarWaveglassSolver.defaultBudget) -> PolarHint {
        let ended: GuidePlayEnd<PolarJudgement>?
        switch play.outcome {
        case .solved: ended = .solved
        case .impossible: ended = .failed(.impossible)
        case .open, .failedCommit: ended = nil
        }
        let setting: PolarSetting = play.setting
        let route: GuideHintRoute<PolarWitness, PolarJudgement> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.moves,
            cost: { $0.moveCount },
            solve: { () throws -> GuideSolveOutcome<PolarWitness> in
                switch try PolarWaveglassSolver.solve(level, start: setting, budget: budget) {
                case .solved(let witness): return .solved(witness)
                case .trivial: return .trivial
                case .unsolvable: return .unsolvable
                case .undecided: return .undecided
                }
            })
        switch route {
        case .none: return .none
        case .solvedAlready: return .solved
        case .failed: return .impossible
        case .ready: return .ready
        case .undecided: return .undecided
        case .unsolvable: return .unsolvable
        case .notEnoughMoves: return .notEnoughMoves
        case .witness(let witness, let hintLevel): return witnessHint(witness, ladderLevel: hintLevel)
        }
    }

    /// The hint of a solving witness at hint level `ladderLevel` (1 … 3; the route has already checked its cost): the
    /// first step's variable, the first step, or that variable's target value (a twist 0 … 23, a petal count or an
    /// amplitude, not its list index) with the number of the witness's steps of that variable. A witness without
    /// steps (never reported as `solved`) gives `.ready`. Cost: O(witness steps).
    static func witnessHint(_ witness: PolarWitness, ladderLevel: Int) -> PolarHint {
        guard let first = witness.moves.first else { return .ready }
        switch ladderLevel {
        case ...1:
            return .variable(first.variable)
        case 2:
            return .step(first.variable, direction: first.direction)
        default:
            var steps: Int = 0
            for move in witness.moves where move.variable == first.variable { steps += 1 }
            let value: Int = PolarWaveglassSolver.value(of: first.variable, in: witness.target)
            return .target(first.variable, value: value, steps: steps)
        }
    }
}
