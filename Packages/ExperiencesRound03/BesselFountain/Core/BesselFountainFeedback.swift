// BesselFountainFeedback — feature R03-G07-07 T-R03G0707-013 (agent B) (FR-R03G0707-005 … 007, 009; SC-R03G0707-003,
// 004; US3; clarifications 2 and 3; edge cases "hint on a solved or failed play", "hint past the solver budget",
// "unsolvable", "a hint on a fixed slot or a mode dial of an amplitude slot", "a witness whose first slot needs one
// step", "a level-0 target", "a crown below the water line"; research D5, D6; contracts/guide.md §BesselFountainCore).
// The side of every crown's window, the sentence for every check outcome and the three-level hints of Bessel Fountain.
//
// Crown sides (clarification 2): from `BesselFountainBasin.judge` at the given setting: `reached` exactly when the
// judgement passes the crown, else `below(by: low − h)` when the ring's height h is below the window and `above(by:
// h − high)` when above it (height units, > 0). An unreadable setting (never reached in play) passes no crown; a crown
// whose zero height then lies inside its window reads `below(by: 0)` (too low, no distance), as the R03-G07-07 crown
// direction of `BesselFountainInputMap` speaks no distance for it.
//
// Sentences (research D5): one fixed sentence per status kind; slots are numbered from 1 for the player and rings
// from 0 at the jet, the words of the R03-G07-06 readings; heights are spoken in height units ÷ 1,024 with two decimals
// through the shared `SceneAnnouncements.decimal` (so the digits never follow the device's locale). An unmet crown
// names its ring, its window and the height there and ends with the direction the water must move; a lid contact
// names the lid's span, the ring, the height and the ceiling. `playing` has nothing to report (nil). The out-of-moves
// sentence is the shared `GuideSentences.outOfMoves`. A ring or lid outside the level gives a neutral fallback
// sentence instead of trapping. No sentence depends on colour.
//
// Hints (research D6, clarification 3, FR-R03G0707-006, 007): the dispatch is the shared `GuideHintRoute.route`: hint
// level 0 gives `.none`; a solved play `.solved`; a failed play `.failed` with its failure; otherwise one
// `BesselFountainSolver.solve(level, start: current setting)` with the default budget: `trivial` → `.ready`,
// `undecided` or a solver refusal → `.undecided`, `unsolvable` → `.unsolvable`, `solved(witness)` → `.notEnoughMoves`
// when the witness's step count exceeds the moves left (budget − moves spent), else by hint level (1 … 3) the slot of
// the witness's first step (1), that step (2), or that slot's target term (mode, signed level) with the number of the
// witness's steps of that slot (3). The witness steps only adjustable dials (never a fixed slot, never an amplitude
// slot's mode dial) and its first step is accepted from the current setting, so no hint names a blocked dial. A hint
// never changes the play, its move count or its fingerprint (the play is passed by value and only read). Integers and
// fixed strings only; no clock, no random source. Modelled on Gradient Locksmith's feedback (R03-G06-07).
import Foundation
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// Where the water stands against one crown's window at a setting (clarification 2): inside it, below it or above it,
/// with the distance to the nearer edge in height units (1,024 units are 1.00 spoken).
///
/// Range: `by` > 0 for every readable setting (0 only for an unreadable one, see ``side(of:level:setting:)``).
/// Cost: O(1) to compare. Deterministic.
public enum FountainCrownSide: Sendable, Equatable {
    /// The crown is passed: low ≤ h ≤ high (the judgement's `passed`).
    case reached
    /// The water stands `by` = low − h units below the window: raise it.
    case below(by: Int)
    /// The water stands `by` = h − high units above the window: lower it.
    case above(by: Int)

    /// The side of crown `crown` (an index in the level's crown order) at `setting`, from
    /// `BesselFountainBasin.judge(level, setting:)`; nil for an index outside the level. An unreadable setting (another
    /// length than the slots or a mode outside the table) passes no crown: a crown whose window then holds the zero
    /// height reads `below(by: 0)`.
    ///
    /// Range: any index and setting. Cost: one judgement (O(slots · R + crowns + lids · R)). Deterministic; never
    /// traps.
    public static func side(of crown: Int, level: BesselFountainLevel, setting: FountainSetting) -> FountainCrownSide? {
        guard crown >= 0, crown < level.crowns.count else { return nil }
        return side(of: crown, level: level, judgement: BesselFountainBasin.judge(level, setting: setting))
    }

    /// The side of every crown at `setting`, in the level's crown order (one entry per crown).
    ///
    /// Range: any setting. Cost: one judgement plus O(crowns). Deterministic; never traps.
    public static func sides(level: BesselFountainLevel, setting: FountainSetting) -> [FountainCrownSide] {
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
        var result: [FountainCrownSide] = []
        result.reserveCapacity(level.crowns.count)
        for crown in 0..<level.crowns.count {
            result.append(side(of: crown, level: level, judgement: judgement) ?? .below(by: 0))
        }
        return result
    }

    /// The side of crown `crown` from an existing judgement of `level`; nil for an index outside the level or the
    /// judgement. Cost: O(1).
    static func side(of crown: Int, level: BesselFountainLevel, judgement: FountainJudgement) -> FountainCrownSide? {
        guard crown >= 0, crown < level.crowns.count, crown < judgement.crowns.count else { return nil }
        let state: FountainCrownState = judgement.crowns[crown]
        if state.passed { return .reached }
        let window: FountainCrown = level.crowns[crown]
        if state.height > window.high { return .above(by: state.height - window.high) }
        return .below(by: max(window.low - state.height, 0))
    }
}

/// A hint for the current play (research D6, clarification 3). `slot` is the 0-based slot index (the sentences name it
/// from 1); `dial` the dial of the step; `direction` +1 (level raised, mode dial forward) or −1 (level lowered, mode
/// dial back); `mode` and `level` the slot's target term (mode 1 … 5, level −L … L); `steps` the witness's steps of
/// that slot (≥ 1).
///
/// Range: the cases below. Cost: O(1) to compare. Deterministic.
public enum FountainHint: Sendable, Equatable {
    /// Level 1: work on this slot.
    case slot(Int)
    /// Level 2: the first step — this slot's `dial` by `direction` (+1 or −1).
    case step(slot: Int, dial: FountainDial, direction: Int)
    /// Level 3: set this slot to mode `mode` and level `level`, `steps` steps away.
    case target(slot: Int, mode: Int, level: Int, steps: Int)
    /// The current setting already raises the fountain (solver `trivial`).
    case ready
    /// The fastest answer needs more steps than are left.
    case notEnoughMoves
    /// The play is solved; there is nothing to hint.
    case solved
    /// The play failed with this failure.
    case failed(FountainFailure)
    /// The solver's budget ran out first (solver `undecided`) or the solver refused the request.
    case undecided
    /// No setting of the emitters raises the fountain (solver `unsolvable`).
    case unsolvable
    /// No hint is shown (hint level 0).
    case none
}

/// The status sentences and hints of Bessel Fountain. Deterministic.
public enum FountainGuideFeedback {
    /// The sentence of a solved check (FR-R03G0707-005).
    static let solvedSentence: String = "Every crown is reached and no lid is touched: the fountain rises."
    /// The sentence of an impossible level and of an unsolvable hint (FR-R03G0707-005, 007).
    static let impossibleSentence: String = "No setting of the emitters raises this fountain."
    /// Height units per spoken unit: 1,024 (as the R03-G07-06 readings).
    static let heightUnit: Double = 1_024
    /// The decimals of a spoken height: 2.
    static let heightPlaces: Int = 2
    /// The out-of-moves sentence: the shared `GuideSentences.outOfMoves` ("Out of moves — undo or restart to keep
    /// playing", U+2014 dash, no final stop). Range: fixed text. Cost: O(1). Deterministic.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The sentence of the acknowledge control when no acknowledge step is shown: the shared
    /// `GuideSentences.nothingToAcknowledge` (spec "Invalid actions"). Range: fixed text. Cost: O(1). Deterministic.
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    /// The one sentence of `status` for a play of `level` at `setting` (spec US3 scenarios 1 … 3, FR-R03G0707-005;
    /// research D5):
    /// - `playing` → nil;
    /// - `solved` → "Every crown is reached and no lid is touched: the fountain rises.";
    /// - `blocked(crownUnmet(ring: k))` → "The crown at ring <k> needs <low> to <high> but the water stands at <h>:
    ///   raise it." (": lower it." when the water stands above the window), from the crown over ring k and the
    ///   judgement's height there;
    /// - `blocked(lidContact(lid: l, ring: k))` → "The lid over rings <a> to <b> is touched at ring <k>: the water
    ///   stands at <h>, above its ceiling <c>.", from `level.lids[l]`;
    /// - `failed(noMovesLeft)` → "Out of moves — undo or restart to keep playing";
    /// - `failed(impossible)` → "No setting of the emitters raises this fountain.".
    ///
    /// Heights are units ÷ 1,024 with two decimals (`SceneAnnouncements.decimal`), e.g. "The crown at ring 3 needs
    /// 0.56 to 1.06 but the water stands at 0.00: raise it.".
    ///
    /// Range: `status` a status of a play of `level` at `setting`; a ring without a crown reads "A crown at ring <k> is
    /// not reached." and a lid or ring outside the level "A lid is touched at ring <k>." instead of trapping.
    /// Cost: one judgement for a blocked status, O(1) otherwise. Deterministic; never depends on colour.
    public static func sentence(for status: FountainStatus, level: BesselFountainLevel,
                                setting: FountainSetting) -> String? {
        switch status {
        case .playing:
            return nil
        case .solved:
            return solvedSentence
        case .blocked(.crownUnmet(let ring)):
            return crownSentence(ring: ring, level: level, setting: setting)
        case .blocked(.lidContact(let lid, let ring)):
            return lidSentence(lid: lid, ring: ring, level: level, setting: setting)
        case .failed(let failure):
            return failureSentence(failure)
        }
    }

    /// A height of `units` height units spoken in units ÷ 1,024 with two decimals ("0.56", "−0.20"). Cost: O(digits).
    static func height(_ units: Int) -> String {
        SceneAnnouncements.decimal(Double(units) / heightUnit, places: heightPlaces)
    }

    /// The unmet-crown sentence of the crown over ring `ring` at `setting` (the level's crown rings are distinct, so
    /// the first crown over it is the one). Cost: one judgement.
    static func crownSentence(ring: Int, level: BesselFountainLevel, setting: FountainSetting) -> String {
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
        guard let index = level.crowns.firstIndex(where: { $0.ring == ring }),
              ring >= 0, ring < judgement.heights.count else {
            return "A crown at ring \(ring) is not reached."
        }
        let crown: FountainCrown = level.crowns[index]
        let water: Int = judgement.heights[ring]
        let way: String = water > crown.high ? "lower it" : "raise it"
        return "The crown at ring \(ring) needs \(height(crown.low)) to \(height(crown.high)) but the water stands at "
            + "\(height(water)): \(way)."
    }

    /// The lid-contact sentence of lid `lid` at ring `ring` at `setting`. Cost: one judgement.
    static func lidSentence(lid: Int, ring: Int, level: BesselFountainLevel, setting: FountainSetting) -> String {
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
        guard lid >= 0, lid < level.lids.count, ring >= 0, ring < judgement.heights.count else {
            return "A lid is touched at ring \(ring)."
        }
        let cap: FountainLid = level.lids[lid]
        return "The lid over rings \(cap.first) to \(cap.last) is touched at ring \(ring): the water stands at "
            + "\(height(judgement.heights[ring])), above its ceiling \(height(cap.ceiling))."
    }

    /// The sentence of a failure: the shared out-of-moves text or "No setting of the emitters raises this
    /// fountain.". Cost: O(1).
    static func failureSentence(_ failure: FountainFailure) -> String {
        switch failure {
        case .noMovesLeft: outOfMovesSentence
        case .impossible: impossibleSentence
        }
    }

    /// The sentence shown and announced for `hint` on `level` (spec US3 scenarios 4 … 6, FR-R03G0707-006, 007, edge
    /// cases; "" for `.none`):
    /// - slot: "Work on slot 2.";
    /// - step: "Raise slot 2's level one step." (level +1), "Lower slot 2's level one step." (level −1), "Turn slot
    ///   2's mode dial forward." (mode +1) or "Turn slot 2's mode dial back." (mode −1);
    /// - target: "Set slot 2 to mode 4, level −1 (3 steps)." ("(1 step)" for one; the level "+2", "−1" with the
    ///   U+2212 minus of `SceneAnnouncements.signed`, and "0" for zero);
    /// - ready "The fountain would rise: press Check."; notEnoughMoves the shared "Not enough moves left to reach an
    ///   answer: undo or restart."; solved "The fountain has risen."; failed the failure's status sentence; undecided
    ///   the shared "No answer was found in time: try undo or restart."; unsolvable "No setting of the emitters raises
    ///   this fountain.".
    ///
    /// Range: any hint (slots are named index + 1 whether or not they exist; `level` is not read). Cost: O(1).
    /// Deterministic; never names a colour.
    public static func hintSentence(_ hint: FountainHint, level: BesselFountainLevel) -> String {
        switch hint {
        case .slot(let slot):
            return "Work on slot \(slot + 1)."
        case .step(let slot, .level, let direction):
            return "\(direction >= 0 ? "Raise" : "Lower") slot \(slot + 1)'s level one step."
        case .step(let slot, .mode, let direction):
            return "Turn slot \(slot + 1)'s mode dial \(direction >= 0 ? "forward" : "back")."
        case .target(let slot, let mode, let targetLevel, let steps):
            let signed: String = targetLevel == 0 ? "0" : SceneAnnouncements.signed(targetLevel)
            return "Set slot \(slot + 1) to mode \(mode), level \(signed) (\(steps) \(steps == 1 ? "step" : "steps"))."
        case .ready:
            return "The fountain would rise: press Check."
        case .notEnoughMoves:
            return GuideSentences.notEnoughMoves
        case .solved:
            return "The fountain has risen."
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
    /// D6, clarification 3; see the file header), dispatched by the shared `GuideHintRoute.route` with the cost
    /// `witness.stepCount` against the moves left `level.budget − movesSpent`. Level 0 or below gives `.none`; above 3
    /// is taken as 3. The play is not changed (it is passed by value and only read).
    ///
    /// Range: `play` a play of `level` (a setting that is not a board of `level` makes the solver refuse, giving
    /// `.undecided`). Cost: at most one `BesselFountainSolver.solve` within the default budget (2,000,000 visited
    /// search nodes) plus O(witness steps). Deterministic.
    public static func hint(level: BesselFountainLevel, play: BesselFountainPlay, ladderLevel: Int) -> FountainHint {
        let ended: GuidePlayEnd<FountainFailure>?
        switch play.state.status {
        case .solved: ended = .solved
        case .failed(let failure): ended = .failed(failure)
        case .playing, .blocked: ended = nil
        }
        let setting: FountainSetting = play.state.setting
        let route: GuideHintRoute<FountainWitness, FountainFailure> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.state.movesSpent,
            cost: { $0.stepCount },
            solve: { () throws -> GuideSolveOutcome<FountainWitness> in
                switch try BesselFountainSolver.solve(level, start: setting) {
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
    /// first step's slot, the first step, or that slot's target term with the number of the witness's steps of that
    /// slot (mode and level steps together). A witness without steps (never reported as `solved`) gives `.ready`.
    /// Cost: O(witness steps).
    static func witnessHint(_ witness: FountainWitness, ladderLevel: Int) -> FountainHint {
        guard let first = witness.steps.first else { return .ready }
        let slot: Int = first.slot
        switch ladderLevel {
        case ...1:
            return .slot(slot)
        case 2:
            return .step(slot: slot, dial: first.dial, direction: first.direction)
        default:
            var steps: Int = 0
            for move in witness.steps where move.slot == slot { steps += 1 }
            let term: DrumTerm = slot >= 0 && slot < witness.target.slots.count
                ? witness.target.slots[slot] : DrumTerm(mode: 0, level: 0)
            return .target(slot: slot, mode: term.mode, level: term.level, steps: steps)
        }
    }
}
