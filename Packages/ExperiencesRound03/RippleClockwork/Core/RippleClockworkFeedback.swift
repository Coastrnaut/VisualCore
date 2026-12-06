// RippleClockworkFeedback — feature R03-G02-07 T-R03G0207-016 (agent D) (FR-R03G0207-005 … 007, 012; SC-R03G0207-003,
// 004; US3; clarifications 6, 9, 10; research D6, D7; contract
// specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §Ripple Clockwork). The sentence for every
// check outcome and the three-level hints of Ripple Clockwork.
//
// Sentences (research D6): one fixed sentence per status kind; nodes and capsules are numbered from 1 for the player;
// `playing` has nothing to report (nil). The out-of-moves sentence is the literal of `SceneAnnouncements.outOfMoves`
// (VisualCoreScenes, R03-G02-06), which this Core target does not depend on; a test pins the two as equal.
//
// Hints (research D7): hint level 0 (none shown) gives `.none`; a solved play gives `.solvedAlready`; a failed play
// gives `.failed` with its failure; otherwise one `RippleClockworkSolver.solve(level, start: current settings)` with
// the default budget: `trivial` → `.ready`; `undecided` → `.noAnswer`; `unsolvable` → `.notFound`; a solver refusal →
// `.noAnswer`; `solved(witness)` → `.notEnoughMoves` when the cost of the fastest answer (one move per dial whose step
// differs from the witness target, a `set`, plus |Δ index| per selector, one `shift` each) exceeds the moves left
// (budget − moves spent), else by hint level (1 … 3, higher taken as 3) the control of the witness's first move (1),
// that control and its direction (2) or its exact target (3). The witness lists dial moves first, so the first move
// names a dial whenever any dial must change. Direction: a dial delta of +1 is "forward" (the step number rises,
// wrapping), −1 "back"; a selector +1 is "faster" (allowed ratios strictly increase), −1 "slower" (clarification 9).
// Numbering: dials and selectors are counted from 1; a dial step is shown from 1 ("step s" with s = raw step + 1),
// matching the R03-G02-06 gear value "phase step <s> of <N>" (RippleClockworkInputMap); a selector target names the
// allowed ratio value at the witness index, as the gear value "ratio <q>" does, with the shift count |Δ index|.
// A hint never changes the play, its move count or its fingerprint. Integers and fixed strings only; no clock, no
// random source.
//
// R03-G06-07 T-R03G0607-006 (agent H1) (research D2; contracts/guide.md §L1): the hint dispatch is the shared
// `GuideHintRoute.route` (VisualCoreSimulation) with `answerCost` as the cost; the route's `undecided` (or a solver
// refusal) maps to `.noAnswer` and `unsolvable` to `.notFound`, and `witnessHint` keeps its body after the cost check,
// which the route now makes. Every hint is unchanged.
import Foundation
import VisualCoreSimulation

/// The control a hint names, by 0-based index: dial `d` (0 … dials − 1) or ratio selector `k` (0 … selectors − 1).
/// The texts count both from 1. Cost: O(1). Deterministic.
public enum ClockHintControl: Sendable, Equatable {
    /// Phase dial `d` (0-based).
    case dial(Int)
    /// Ratio selector `k` (0-based).
    case selector(Int)
}

/// A hint for the current play (research D7). Indices are 0-based; `step` is the raw target step (0 … steps − 1),
/// the step a `set` names; `ratio` is the allowed ratio value (not its index) and `shifts` the number of `shift`
/// actions (≥ 1) that reach it.
///
/// Cost: O(1). Deterministic.
public enum ClockHint: Sendable, Equatable {
    /// Level 1: work on this control.
    case control(ClockHintControl)
    /// Level 2: move this control forward (dial +1, selector faster) or back (dial −1, selector slower).
    case direction(ClockHintControl, forward: Bool)
    /// Level 3: set dial `dial` (0-based) to raw step `step`.
    case dialTarget(dial: Int, step: Int)
    /// Level 3: shift selector `selector` (0-based) `shifts` times to the allowed ratio `ratio`.
    case selectorTarget(selector: Int, ratio: Int, shifts: Int)
    /// The current settings already solve the level.
    case ready
    /// The fastest answer costs more moves than are left.
    case notEnoughMoves
    /// The solver's budget ran out first (solver `undecided`) or the solver refused the request.
    case noAnswer
    /// No setting solves the level (solver `unsolvable`).
    case notFound
    /// The play is solved; there is nothing to hint.
    case solvedAlready
    /// The play failed with this failure.
    case failed(ClockFailure)
    /// No hint is shown (hint level 0).
    case none

    /// The sentence shown and announced (contract §Ripple Clockwork; "" for `.none`):
    /// - control: "Work on dial d." / "Work on selector k.";
    /// - direction: "Turn dial d forward." / "Turn dial d back." / "Shift selector k faster." / "… slower.";
    /// - dial target: "Set dial d to step s." (s = raw step + 1, as in the gear value "phase step s of N");
    /// - selector target: "Shift selector k to ratio r (n shifts)." ("(1 shift)" for one shift);
    /// - ready "The clockwork is ready: press Check."; notEnoughMoves "Not enough moves left to reach an answer: undo
    ///   or restart."; noAnswer "No answer was found in time: try undo or restart."; notFound "This clockwork has no
    ///   answer."; solvedAlready "The clockwork is solved."; failed the failure's status sentence.
    ///
    /// Cost: O(1). Deterministic; never names a colour.
    public var text: String {
        switch self {
        case .control(.dial(let dial)):
            "Work on dial \(dial + 1)."
        case .control(.selector(let selector)):
            "Work on selector \(selector + 1)."
        case .direction(.dial(let dial), let forward):
            "Turn dial \(dial + 1) \(forward ? "forward" : "back")."
        case .direction(.selector(let selector), let forward):
            "Shift selector \(selector + 1) \(forward ? "faster" : "slower")."
        case .dialTarget(let dial, let step):
            "Set dial \(dial + 1) to step \(step + 1)."
        case .selectorTarget(let selector, let ratio, let shifts):
            "Shift selector \(selector + 1) to ratio \(ratio) (\(shifts) \(shifts == 1 ? "shift" : "shifts"))."
        case .ready:
            "The clockwork is ready: press Check."
        case .notEnoughMoves:
            GuideSentences.notEnoughMoves
        case .noAnswer:
            GuideSentences.noAnswerInTime
        case .notFound:
            ClockFeedback.impossibleSentence
        case .solvedAlready:
            "The clockwork is solved."
        case .failed(let failure):
            ClockFeedback.sentence(for: .failed(failure)) ?? ""
        case .none:
            ""
        }
    }
}

/// The status sentences and hints of Ripple Clockwork. Deterministic.
public enum ClockFeedback {
    /// The sentence of a solved check (FR-R03G0207-005).
    static let solvedSentence: String = "The wave point holds in every node, in order: solved."
    /// The sentence of an impossible clockwork (FR-R03G0207-005, 007).
    static let impossibleSentence: String = "This clockwork has no answer."
    /// The out-of-moves sentence: the literal of `SceneAnnouncements.outOfMoves` (VisualCoreScenes, R03-G02-06; U+2014
    /// dash, no final stop). Repeated here because the Core target does not depend on VisualCoreScenes; a test checks
    /// equality.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The sentence of the acknowledge control when no acknowledge step is shown (spec "Invalid actions").
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    /// The one sentence of `status` (spec US3 scenarios 1 … 4, FR-R03G0207-005; research D6):
    /// - `playing` → nil;
    /// - `solved` → "The wave point holds in every node, in order: solved.";
    /// - `blocked(missedNode(order k, tick t))` → "The wave point misses node <k+1> at tick <t>.";
    /// - `blocked(touchedVolume(contact))` → "The wave point touches capsule <volume+1> at tick <tick>.";
    /// - `failed(noMovesLeft)` → "Out of moves — undo or restart to keep playing";
    /// - `failed(impossible)` → "This clockwork has no answer.".
    ///
    /// Range: ticks 0 … 511 as the play reports them, printed as given. Cost: O(1). Deterministic; never depends on
    /// colour.
    public static func sentence(for status: ClockStatus) -> String? {
        switch status {
        case .playing:
            return nil
        case .solved:
            return solvedSentence
        case .blocked(.missedNode(let order, let tick)):
            return "The wave point misses node \(order + 1) at tick \(tick)."
        case .blocked(.touchedVolume(let contact)):
            return "The wave point touches capsule \(contact.volume + 1) at tick \(contact.tick)."
        case .failed(.noMovesLeft):
            return outOfMovesSentence
        case .failed(.impossible):
            return impossibleSentence
        }
    }

    /// The hint of hint level `ladderLevel` (the shared `HintLadder.level`, 0 … 3) for `play` of `level` (research
    /// D7; see the file header). Level 0 or below gives `.none`; above 3 is taken as 3. The play is not changed.
    ///
    /// Range: `play` a play of `level` (other settings shapes make the solver refuse, giving `.noAnswer`).
    /// Cost: at most one `RippleClockworkSolver.solve` within the default budget (1,000,000 visited search nodes)
    /// plus O(controls). Deterministic.
    public static func hint(level: RippleClockworkLevel, play: RippleClockworkPlay, ladderLevel: Int) -> ClockHint {
        let current: ClockSettings = play.state.settings
        let ended: GuidePlayEnd<ClockFailure>? = switch play.state.status {
        case .solved: .solved
        case .failed(let failure): .failed(failure)
        case .playing, .blocked: nil
        }
        // A play's settings always hold one in-range value per control and the default budget is valid, so the
        // solver cannot refuse a play of this level; were it to, the route answers `undecided` (`.noAnswer`).
        let route: GuideHintRoute<ClockWitness, ClockFailure> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.state.movesSpent,
            cost: { answerCost(current: current, target: $0.target) },
            solve: { () throws -> GuideSolveOutcome<ClockWitness> in
                switch try RippleClockworkSolver.solve(level, start: current) {
                case .solved(let witness): return .solved(witness)
                case .trivial: return .trivial
                case .unsolvable: return .unsolvable
                case .undecided: return .undecided
                }
            })
        switch route {
        case .none: return .none
        case .solvedAlready: return .solvedAlready
        case .failed(let failure): return .failed(failure)
        case .ready: return .ready
        case .undecided: return .noAnswer
        case .unsolvable: return .notFound
        case .notEnoughMoves: return .notEnoughMoves
        case .witness(let witness, let ladder):
            return witnessHint(level: level, current: current, movesSpent: play.state.movesSpent, witness: witness,
                               ladderLevel: ladder)
        }
    }

    /// The hint of a solving witness at hint level `ladderLevel` (1 … 3): the first move's control, direction or
    /// target (`.ready` for a witness without a valid first move). The answer's cost was checked against the moves
    /// left by the hint route before this is called; `movesSpent` is kept in the signature and no longer read.
    /// Cost: O(controls). Deterministic.
    static func witnessHint(level: RippleClockworkLevel, current: ClockSettings, movesSpent: Int,
                            witness: ClockWitness, ladderLevel: Int) -> ClockHint {
        let dialCount: Int = level.dials.count
        guard let first = witness.moves.first, first.control >= 0,
              first.control < dialCount + level.ratios.count else { return .ready }
        let forward: Bool = first.delta > 0
        if first.control < dialCount {
            let dial: Int = first.control
            switch ladderLevel {
            case 1: return .control(.dial(dial))
            case 2: return .direction(.dial(dial), forward: forward)
            default: return .dialTarget(dial: dial, step: witness.target.dialSteps[dial])
            }
        }
        let selector: Int = first.control - dialCount
        switch ladderLevel {
        case 1: return .control(.selector(selector))
        case 2: return .direction(.selector(selector), forward: forward)
        default:
            let index: Int = witness.target.ratioIndices[selector]
            let shifts: Int = abs(index - current.ratioIndices[selector])
            return .selectorTarget(selector: selector, ratio: level.ratios[selector].allowed[index], shifts: shifts)
        }
    }

    /// The fewest player actions from `current` to `target`: one `set` per dial whose step differs plus one `shift`
    /// per selector place (Σ |Δ index|) (clarification 6). Range: both settings of one level. Cost: O(controls).
    /// Exact.
    static func answerCost(current: ClockSettings, target: ClockSettings) -> Int {
        var cost: Int = 0
        for dial in 0..<min(current.dialSteps.count, target.dialSteps.count) {
            if current.dialSteps[dial] != target.dialSteps[dial] { cost += 1 }
        }
        for selector in 0..<min(current.ratioIndices.count, target.ratioIndices.count) {
            cost += abs(target.ratioIndices[selector] - current.ratioIndices[selector])
        }
        return cost
    }
}
