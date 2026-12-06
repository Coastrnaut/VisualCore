// GradientLocksmithFeedback — feature R03-G06-07 T-R03G0607-015 (agent B) (FR-R03G0607-005 … 007; SC-R03G0607-003,
// 004; US3; clarification 2; edge cases "hint on a solved or failed play", "hint past the solver budget",
// "unsolvable", "a hint on a fixed or geared wheel", "a witness whose first wheel needs one turn"; research D5, D6;
// contracts/guide.md §GradientLocksmithCore, §L1). The sentence for every check outcome and the three-level hints of
// Gradient Locksmith.
//
// Sentences (research D5): one fixed sentence per status kind; pins, wheels, spokes and sectors are numbered from 1 for
// the player (pin p is the pin's index in level order + 1, wheel w the wheel index + 1), hues are named by
// `HueStep.name` ("hue 7 (square, two marks)"), the words the R03-G06-06 readings use. An unmet pin names its demanded
// hue, the outer wheel and the hue that wheel shows at the pin's spoke; a conflict names both wheels of the seam, the
// hue both show and the spoke. `playing` has nothing to report (nil). The out-of-moves sentence is the shared
// `GuideSentences.outOfMoves`. No sentence depends on colour.
//
// Hints (research D6, clarification 2, FR-R03G0607-006, 007): the dispatch is the shared `GuideHintRoute.route` (lift
// L1): hint level 0 gives `.none`; a solved play `.solved`; a failed play `.failed` with its failure; otherwise one
// `GradientLocksmithSolver.solve(level, start: current offsets)` with the default budget: `trivial` → `.ready`,
// `undecided` or a solver refusal → `.undecided`, `unsolvable` → `.unsolvable`, `solved(witness)` → `.notEnoughMoves`
// when the witness's turn count exceeds the moves left (budget − moves spent), else by hint level (1 … 3) the wheel of
// the witness's first turn (1), that turn (2), or that wheel's target sector (target offset + 1 of S) with the number
// of the witness's turns of that wheel (3). The witness turns free wheels in wheel order, each the shorter way round,
// so its first turn is always applicable and no hint names a fixed or geared wheel. A hint never changes the play, its
// move count or its fingerprint (the play is passed by value and only read). Integers and fixed strings only; no
// clock, no random source. Modelled on Color Alchemy Spires' feedback (R03-G05-07), with the dispatch delegated.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A hint for the current play (research D6, clarification 2). `wheel` is the 0-based wheel index (the sentences name
/// it from 1); `direction` +1 (forward) or −1 (back); `sector` the wheel's target sector, 1 … S (its target offset +
/// 1); `turns` the witness's turns of that wheel (≥ 1).
///
/// Range: the cases below. Cost: O(1) to compare. Deterministic.
public enum LockHint: Sendable, Equatable {
    /// Level 1: work on this wheel.
    case wheel(Int)
    /// Level 2: the first turn — this wheel by `direction` (+1 forward, −1 back).
    case turn(wheel: Int, direction: Int)
    /// Level 3: set this wheel to `sector` (1 … S), `turns` turns away.
    case target(wheel: Int, sector: Int, turns: Int)
    /// The current offsets already open the lock (solver `trivial`).
    case ready
    /// The fastest answer needs more turns than are left.
    case notEnoughMoves
    /// The play is solved; there is nothing to hint.
    case solved
    /// The play failed with this failure.
    case failed(LockFailure)
    /// The solver's budget ran out first (solver `undecided`) or the solver refused the request.
    case undecided
    /// No setting of the wheels opens the lock (solver `unsolvable`).
    case unsolvable
    /// No hint is shown (hint level 0).
    case none
}

/// The status sentences and hints of Gradient Locksmith. Deterministic.
public enum LockGuideFeedback {
    /// The sentence of a solved check (FR-R03G0607-005).
    static let solvedSentence: String = "Every pin holds: the lock opens."
    /// The sentence of an impossible level and of an unsolvable hint (FR-R03G0607-005, 007).
    static let impossibleSentence: String = "No setting of the wheels opens this lock."
    /// The out-of-moves sentence: the shared `GuideSentences.outOfMoves` ("Out of moves — undo or restart to keep
    /// playing", U+2014 dash, no final stop). Range: fixed text. Cost: O(1). Deterministic.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The sentence of the acknowledge control when no acknowledge step is shown: the shared
    /// `GuideSentences.nothingToAcknowledge` (spec "Invalid actions"). Range: fixed text. Cost: O(1). Deterministic.
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    /// The one sentence of `status` for a play of `level` at `offsets` (spec US3 scenarios 1 … 3, FR-R03G0607-005;
    /// research D5):
    /// - `playing` → nil;
    /// - `solved` → "Every pin holds: the lock opens.";
    /// - `blocked(pinUnmet(seam: s, spoke: q))` → "Pin <p> needs <demand> but wheel <s+2> shows <shown> at spoke
    ///   <q+1>.", p the index + 1 of the level's pin at (s, q), the demand of that pin from the inner wheel's hue and
    ///   the hue the outer wheel s + 1 shows there (hues by `HueStep.name`);
    /// - `blocked(conflict(seam: s, spoke: q))` → "Wheel <s+1> and wheel <s+2> both show <hue> at spoke <q+1>.";
    /// - `failed(noMovesLeft)` → "Out of moves — undo or restart to keep playing";
    /// - `failed(impossible)` → "No setting of the wheels opens this lock.".
    ///
    /// Range: `status` a status of a play of `level` at `offsets`; a seam outside the lock reads "Wheel <s+1> does not
    /// fit its neighbour at spoke <q+1>." and an unmet place without a pin "A pin at wheel <s+2>, spoke <q+1> is
    /// unmet." instead of trapping. Cost: O(pins). Deterministic; never depends on colour.
    public static func sentence(for status: LockStatus, level: GradientLocksmithLevel,
                                offsets: LockOffsets) -> String? {
        switch status {
        case .playing:
            return nil
        case .solved:
            return solvedSentence
        case .blocked(.pinUnmet(let seam, let spoke)):
            return pinSentence(seam: seam, spoke: spoke, level: level, offsets: offsets)
        case .blocked(.conflict(let seam, let spoke)):
            return conflictSentence(seam: seam, spoke: spoke, level: level, offsets: offsets)
        case .failed(let failure):
            return failureSentence(failure)
        }
    }

    /// Whether seam `seam` lies inside the lock (wheels `seam` and `seam + 1` exist). Cost: O(1).
    static func seamInside(_ seam: Int, level: GradientLocksmithLevel) -> Bool {
        seam >= 0 && seam + 1 < level.wheels.count
    }

    /// The unmet-pin sentence of the pin at (`seam`, `spoke`) at `offsets`. Cost: O(pins).
    static func pinSentence(seam: Int, spoke: Int, level: GradientLocksmithLevel, offsets: LockOffsets) -> String {
        guard seamInside(seam, level: level),
              let index = level.pins.firstIndex(where: { $0.seam == seam && $0.spoke == spoke }) else {
            return "A pin at wheel \(seam + 2), spoke \(spoke + 1) is unmet."
        }
        let inner: HueStep = GradientLocksmithLock.shown(level, offsets: offsets, wheel: seam, spoke: spoke)
        let outer: HueStep = GradientLocksmithLock.shown(level, offsets: offsets, wheel: seam + 1, spoke: spoke)
        let demand: HueStep = level.pins[index].demand(inner: inner)
        return "Pin \(index + 1) needs \(demand.name) but wheel \(seam + 2) shows \(outer.name) at spoke \(spoke + 1)."
    }

    /// The conflict sentence of seam place (`seam`, `spoke`) at `offsets` (the hue the inner wheel shows, which the
    /// outer wheel shows too in a conflict). Cost: O(1).
    static func conflictSentence(seam: Int, spoke: Int, level: GradientLocksmithLevel,
                                 offsets: LockOffsets) -> String {
        guard seamInside(seam, level: level) else {
            return "Wheel \(seam + 1) does not fit its neighbour at spoke \(spoke + 1)."
        }
        let hue: HueStep = GradientLocksmithLock.shown(level, offsets: offsets, wheel: seam, spoke: spoke)
        return "Wheel \(seam + 1) and wheel \(seam + 2) both show \(hue.name) at spoke \(spoke + 1)."
    }

    /// The sentence of a failure: the shared out-of-moves text or "No setting of the wheels opens this lock.".
    /// Cost: O(1).
    static func failureSentence(_ failure: LockFailure) -> String {
        switch failure {
        case .noMovesLeft: outOfMovesSentence
        case .impossible: impossibleSentence
        }
    }

    /// The sentence shown and announced for `hint` on `level` (spec US3 scenarios 4 … 6, FR-R03G0607-006, 007, edge
    /// cases; "" for `.none`):
    /// - wheel: "Work on wheel 2.";
    /// - turn: "Turn wheel 2 forward one sector." (+1) or "Turn wheel 2 back one sector." (−1);
    /// - target: "Set wheel 2 to sector 3 of 5 (2 turns)." ("1 turn" for one; S the level's sectors);
    /// - ready "Every pin would hold: press Check."; notEnoughMoves the shared "Not enough moves left to reach an
    ///   answer: undo or restart."; solved "The lock is open."; failed the failure's status sentence; undecided the
    ///   shared "No answer was found in time: try undo or restart."; unsolvable "No setting of the wheels opens this
    ///   lock.".
    ///
    /// Range: any hint (wheels are named index + 1 whether or not they exist). Cost: O(1). Deterministic; never names
    /// a colour.
    public static func hintSentence(_ hint: LockHint, level: GradientLocksmithLevel) -> String {
        switch hint {
        case .wheel(let wheel):
            return "Work on wheel \(wheel + 1)."
        case .turn(let wheel, let direction):
            return "Turn wheel \(wheel + 1) \(direction >= 0 ? "forward" : "back") one sector."
        case .target(let wheel, let sector, let turns):
            return "Set wheel \(wheel + 1) to sector \(sector) of \(level.sectors)"
                + " (\(turns) \(turns == 1 ? "turn" : "turns"))."
        case .ready:
            return "Every pin would hold: press Check."
        case .notEnoughMoves:
            return GuideSentences.notEnoughMoves
        case .solved:
            return "The lock is open."
        case .failed(let failure):
            return failureSentence(failure)
        case .undecided:
            return GuideSentences.noAnswerInTime
        case .unsolvable:
            return impossibleSentence
        case .none:
            return ""
        }
    }

    /// The hint of hint level `ladderLevel` (the shared `HintLadder.level`, 0 … 3) for `play` of `level` (research
    /// D6, clarification 2; see the file header), dispatched by the shared `GuideHintRoute.route` with the cost
    /// `witness.turnCount` against the moves left `level.budget − movesSpent`. Level 0 or below gives `.none`; above 3
    /// is taken as 3. The play is not changed (it is passed by value and only read).
    ///
    /// Range: `play` a play of `level` (offsets of another lock make the solver refuse, giving `.undecided`).
    /// Cost: at most one `GradientLocksmithSolver.solve` within the default budget (1,000,000 visited search nodes)
    /// plus O(witness turns). Deterministic.
    public static func hint(level: GradientLocksmithLevel, play: GradientLocksmithPlay, ladderLevel: Int) -> LockHint {
        let ended: GuidePlayEnd<LockFailure>?
        switch play.state.status {
        case .solved: ended = .solved
        case .failed(let failure): ended = .failed(failure)
        case .playing, .blocked: ended = nil
        }
        let offsets: LockOffsets = play.state.offsets
        let route: GuideHintRoute<LockWitness, LockFailure> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.state.movesSpent,
            cost: { $0.turnCount },
            solve: { () throws -> GuideSolveOutcome<LockWitness> in
                switch try GradientLocksmithSolver.solve(level, start: offsets) {
                case .solved(let witness): return .solved(witness)
                case .trivial: return .trivial
                case .unsolvable: return .unsolvable
                case .undecided: return .undecided
                }
            })
        switch route {
        case .none: return .none
        case .solvedAlready: return .solved
        case .failed(let failure): return .failed(failure)
        case .ready: return .ready
        case .undecided: return .undecided
        case .unsolvable: return .unsolvable
        case .notEnoughMoves: return .notEnoughMoves
        case .witness(let witness, let hintLevel): return witnessHint(witness, ladderLevel: hintLevel)
        }
    }

    /// The hint of a solving witness at hint level `ladderLevel` (1 … 3; the route has already checked its cost): the
    /// first turn's wheel, the first turn, or that wheel's target sector (target offset + 1) with the number of the
    /// witness's turns of that wheel. A witness without turns (never reported as `solved`) gives `.ready`.
    /// Cost: O(witness turns).
    static func witnessHint(_ witness: LockWitness, ladderLevel: Int) -> LockHint {
        guard let first = witness.turns.first else { return .ready }
        let wheel: Int = first.wheel
        switch ladderLevel {
        case ...1:
            return .wheel(wheel)
        case 2:
            return .turn(wheel: wheel, direction: first.direction)
        default:
            var turns: Int = 0
            for move in witness.turns where move.wheel == wheel { turns += 1 }
            let offset: Int = wheel >= 0 && wheel < witness.target.wheels.count ? witness.target.wheels[wheel] : 0
            return .target(wheel: wheel, sector: offset + 1, turns: turns)
        }
    }
}
