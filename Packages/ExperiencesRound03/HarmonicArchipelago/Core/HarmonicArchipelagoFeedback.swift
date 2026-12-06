// HarmonicArchipelagoFeedback — feature R03-G04-07 T-R03G0407-013 (agent C) (FR-R03G0407-005 … 007; SC-R03G0407-003,
// 004; US3; edge cases "hint on a solved or failed play", "hint past the solver budget", "unsolvable", "a hint on a
// fixed control", "a two-place mode list", "an island whose one control is adjustable"; research D5, D6; plan
// analysis amendments A1, A2; contract specs/r03-g04-07-onboarding-progression-and-accessib/contracts/guide.md
// §Harmonic Archipelago Core). The sentence for every check outcome and the three-level hints of Harmonic Archipelago.
//
// Sentences (research D5): one fixed sentence per status kind; islands, bridges, stones, storms, places and steps are
// numbered from 1 for the player. On a level whose drift is above 0 the three block sentences add " at tick t + 1 of
// h" before the full stop, t the failing tick of `HarmonicArchipelagoField.judge(level, settings:)` (the status itself
// carries no tick, plan A2) and h ``HarmonicArchipelagoLevel/hold`` (7). `playing` has nothing to report (nil). The
// out-of-moves sentence is the literal of `SceneAnnouncements.outOfMoves` (VisualCoreScenes, R03-G02-06), which this
// Core target does not depend on; a test pins the two as equal. No sentence depends on colour.
//
// Hints (research D6, FR-R03G0407-006, 007): hint level 0 (none shown) gives `.none`; a solved play gives `.solved`;
// a failed play gives `.failed` with its failure; otherwise one `HarmonicArchipelagoSolver.solve(level, start: current
// settings)` with the default budget: `trivial` → `.ready`; `undecided` → `.undecided`; `unsolvable` → `.unsolvable`; a
// solver refusal → `.undecided`; `solved(witness)` → `.notEnoughMoves` when the cost of following the hints (one set
// per control whose witness target differs from the current setting) exceeds the moves left (budget − moves spent),
// else by hint level (1 … 3, higher taken as 3) the island of the witness's first tune (1), that island's control
// (crown for the phase, rock for the mode) and its direction (+1 "forward", −1 "back") (2) or its exact target (3):
// the place (the target step or mode index + 1 of the ring or list length; for the rock also the mode number) and
// the number of that control's tunes in the witness, which the solver plans the shorter way round. The witness tunes
// adjustable controls only, so no hint names a fixed control; on a two-place mode list the witness tunes +1, so the
// hint says "forward" and "1 tune". A hint never changes the play, its move count or its fingerprint. Integers and
// fixed strings only; no clock, no random source. Modelled on Prism Symphony's feedback (R03-G03-07).
//
// Feature R03-G06-07 T-R03G0607-007 (agent H2) (research D2; contracts/guide.md §L1): the dispatch above runs through
// the shared `GuideHintRoute.route` (VisualCoreSimulation) with `answerCost` as the cost and budget − moves spent as
// the moves left; the route's cases map one to one onto `ArchipelagoHint` and every hint is unchanged.
import Foundation
import VisualCoreSimulation

/// The control a hint names: an island's crown (its phase step) or its rock (its mode).
///
/// Range: two cases. Cost: O(1). Deterministic.
public enum ArchipelagoHintControl: String, Sendable, Equatable {
    /// The crown: the island's phase ring (`tunePhase`, `setPhase`).
    case crown
    /// The rock: the island's mode list (`tuneMode`, `setMode`).
    case rock
}

/// A hint for the current play (research D6). `island` is 0-based (the sentences count from 1); `place` is 1-based
/// in the control's ring or list (1 … `of`), `of` the ring's step count (4, 8 or 16) or the list's mode count
/// (2 … 8), `mode` the mode number at that place for the rock (1 … 8) and nil for the crown, `tunes` the witness's
/// tunes of that control (≥ 1) and `forward` the sign of those tunes (+1 forward, −1 back).
///
/// Cost: O(1). Deterministic.
public enum ArchipelagoHint: Sendable, Equatable {
    /// Level 1: work on this island (0-based).
    case island(Int)
    /// Level 2: tune this island's (0-based) crown or rock forward (+1) or back (−1).
    case control(island: Int, kind: ArchipelagoHintControl, forward: Bool)
    /// Level 3: set this island's (0-based) control to place `place` of `of` (1-based; for the rock the mode number
    /// `mode`), `tunes` tunes forward or back away.
    case target(island: Int, kind: ArchipelagoHintControl, place: Int, of: Int, mode: Int?, tunes: Int, forward: Bool)
    /// The current settings already solve the level (solver `trivial`).
    case ready
    /// Following the hints costs more moves than are left.
    case notEnoughMoves
    /// The play is solved; there is nothing to hint.
    case solved
    /// The play failed with this failure.
    case failed(ArchipelagoFailure)
    /// The solver's budget ran out first (solver `undecided`) or the solver refused the request.
    case undecided
    /// No setting solves the level (solver `unsolvable`).
    case unsolvable
    /// No hint is shown (hint level 0).
    case none

    /// The sentence shown and announced: ``ArchipelagoGuideFeedback/hintSentence(_:)`` of this hint. Cost: O(1).
    /// Deterministic; never names a colour.
    public var text: String { ArchipelagoGuideFeedback.hintSentence(self) }
}

/// The status sentences and hints of Harmonic Archipelago. Deterministic.
public enum ArchipelagoGuideFeedback {
    /// The sentence of a solved check (FR-R03G0407-005).
    static let solvedSentence: String = "Every bridge holds: solved."
    /// The sentence of an impossible level and of an unsolvable hint (FR-R03G0407-005, 007).
    static let impossibleSentence: String = "No setting holds every bridge."
    /// The out-of-moves sentence: the literal of `SceneAnnouncements.outOfMoves` (VisualCoreScenes, R03-G02-06; U+2014
    /// dash, no final stop). Repeated here because the Core target does not depend on VisualCoreScenes; a test checks
    /// equality.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The sentence of the acknowledge control when no acknowledge step is shown (spec "Invalid actions").
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    /// The one sentence of `status` for a play of `level` at `settings` (spec US3 scenarios 1 … 4, FR-R03G0407-005;
    /// research D5, plan A2):
    /// - `playing` → nil;
    /// - `solved` → "Every bridge holds: solved.";
    /// - `blocked(missedStone(bridge: b, stone: s))` → "Bridge <b+1> misses stone <s+1>.";
    /// - `blocked(touchedVolume(bridge: b, volume: v))` → "Bridge <b+1> touches storm <v+1>.";
    /// - `blocked(crossing(first: i, second: j))` → "Bridges <i+1> and <j+1> come too close where they cross.";
    /// - on a level with drift above 0 each block sentence ends " at tick <t+1> of 7." instead of ".", t the
    ///   `failingTick` of `HarmonicArchipelagoField.judge(level, settings: settings)` (no clause when that judgement
    ///   names no failing tick);
    /// - `failed(noMovesLeft)` → "Out of moves — undo or restart to keep playing";
    /// - `failed(impossible)` → "No setting holds every bridge.".
    ///
    /// Range: `status` a status of a play of `level` at `settings`. Cost: O(1), plus one judgement (at most 7 ticks)
    /// for a block on a drifting level. Deterministic; never depends on colour.
    public static func sentence(for status: ArchipelagoStatus, level: HarmonicArchipelagoLevel,
                                settings: ArchipelagoSettings) -> String? {
        switch status {
        case .playing:
            return nil
        case .solved:
            return solvedSentence
        case .blocked(let reason):
            return blockSentence(reason) + tickClause(level: level, settings: settings) + "."
        case .failed(let failure):
            return failureSentence(failure)
        }
    }

    /// The block sentence of `reason` without its full stop. Cost: O(1).
    static func blockSentence(_ reason: ArchipelagoReason) -> String {
        switch reason {
        case .missedStone(let bridge, let stone):
            "Bridge \(bridge + 1) misses stone \(stone + 1)"
        case .touchedVolume(let bridge, let volume):
            "Bridge \(bridge + 1) touches storm \(volume + 1)"
        case .crossing(let first, let second):
            "Bridges \(first + 1) and \(second + 1) come too close where they cross"
        }
    }

    /// " at tick <t+1> of <hold>" on a level with drift above 0 whose judgement at `settings` fails at tick t; else "".
    /// Cost: one judgement on a drifting level, else O(1).
    static func tickClause(level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) -> String {
        guard level.drift > 0 else { return "" }
        guard let tick = HarmonicArchipelagoField.judge(level, settings: settings).failingTick else { return "" }
        return " at tick \(tick + 1) of \(HarmonicArchipelagoLevel.hold)"
    }

    /// The sentence of a failure: the shared out-of-moves text or "No setting holds every bridge.". Cost: O(1).
    static func failureSentence(_ failure: ArchipelagoFailure) -> String {
        switch failure {
        case .noMovesLeft: outOfMovesSentence
        case .impossible: impossibleSentence
        }
    }

    /// The sentence shown and announced for `hint` (spec US3 scenarios 5 … 7, edge cases; "" for `.none`):
    /// - island: "Work on island i.";
    /// - control: "Tune island i's crown forward." / "Tune island i's rock back.";
    /// - target, crown: "Set island i's crown to step p of n (t tunes forward)." ("(1 tune back)" for one tune);
    /// - target, rock: "Set island i's rock to mode m, place p of n (t tunes forward).";
    /// - ready "Every bridge would hold: press Check."; notEnoughMoves "Not enough moves left to reach an answer: undo
    ///   or restart."; solved "The bridges are solved."; failed the failure's status sentence; undecided "No answer was
    ///   found in time: try undo or restart."; unsolvable "No setting holds every bridge.".
    ///
    /// Range: any hint (a rock target without a mode number reads "place p of n" alone). Cost: O(1). Deterministic;
    /// never names a colour.
    public static func hintSentence(_ hint: ArchipelagoHint) -> String {
        switch hint {
        case .island(let island):
            return "Work on island \(island + 1)."
        case .control(let island, let kind, let forward):
            return "Tune island \(island + 1)'s \(kind.rawValue) \(forward ? "forward" : "back")."
        case .target(let island, let kind, let place, let count, let mode, let tunes, let forward):
            let placeText: String
            switch kind {
            case .crown:
                placeText = "step \(place) of \(count)"
            case .rock:
                placeText = mode.map { "mode \($0), place \(place) of \(count)" } ?? "place \(place) of \(count)"
            }
            return "Set island \(island + 1)'s \(kind.rawValue) to \(placeText) "
                + "(\(tunes) \(tunes == 1 ? "tune" : "tunes") \(forward ? "forward" : "back"))."
        case .ready:
            return "Every bridge would hold: press Check."
        case .notEnoughMoves:
            return GuideSentences.notEnoughMoves
        case .solved:
            return "The bridges are solved."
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
    /// D6; see the file header). Level 0 or below gives `.none`; above 3 is taken as 3. The play is not changed (it is
    /// passed by value and only read).
    ///
    /// Range: `play` a play of `level` (other settings shapes make the solver refuse, giving `.undecided`).
    /// Cost: at most one `HarmonicArchipelagoSolver.solve` within the default budget (1,000,000 visited search nodes)
    /// plus O(islands + tunes). Deterministic.
    public static func hint(level: HarmonicArchipelagoLevel, play: HarmonicArchipelagoPlay,
                            ladderLevel: Int) -> ArchipelagoHint {
        let ended: GuidePlayEnd<ArchipelagoFailure>?
        switch play.state.status {
        case .solved: ended = .solved
        case .failed(let failure): ended = .failed(failure)
        case .playing, .blocked: ended = nil
        }
        let current: ArchipelagoSettings = play.state.settings
        // A play's settings always hold one in-range mode index and phase step per island and the default budget is
        // valid, so the solver cannot refuse a play of this level; were it to, the route claims no answer
        // (`.undecided`).
        let route: GuideHintRoute<ArchipelagoWitness, ArchipelagoFailure> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.state.movesSpent,
            cost: { answerCost(current: current, target: $0.target) },
            solve: { try guideOutcome(HarmonicArchipelagoSolver.solve(level, start: current)) })
        switch route {
        case .none: return .none
        case .solvedAlready: return .solved
        case .failed(let failure): return .failed(failure)
        case .witness(let witness, let hintLevel):
            return witnessHint(level: level, witness: witness, ladderLevel: hintLevel)
        case .notEnoughMoves: return .notEnoughMoves
        case .ready: return .ready
        case .undecided: return .undecided
        case .unsolvable: return .unsolvable
        }
    }

    /// The shared solve outcome of a solver result (R03-G06-07 L1): `solved(w)` → `.solved(w)`, `trivial` →
    /// `.trivial`, `unsolvable` → `.unsolvable`, `undecided` → `.undecided` (no hint reads the payloads of the last
    /// three). Range: any result. Cost: O(1). Deterministic.
    static func guideOutcome(_ result: ArchipelagoSolverResult) -> GuideSolveOutcome<ArchipelagoWitness> {
        switch result {
        case .solved(let witness): .solved(witness)
        case .trivial: .trivial
        case .unsolvable: .unsolvable
        case .undecided: .undecided
        }
    }

    /// The hint of a solving witness at hint level `ladderLevel` (1 … 3) once the shared route has found the answer's
    /// cost (``answerCost(current:target:)``) within the moves left: the first tune's island, control and direction,
    /// or target. Cost: O(islands + tunes).
    static func witnessHint(level: HarmonicArchipelagoLevel, witness: ArchipelagoWitness,
                            ladderLevel: Int) -> ArchipelagoHint {
        guard let first = witness.tunes.first, first.island >= 0, first.island < level.islands.count,
              first.island < witness.target.modes.count, first.island < witness.target.steps.count else {
            return .ready
        }
        let island: Int = first.island
        let kind: ArchipelagoHintControl = first.phase ? .crown : .rock
        let forward: Bool = first.by > 0
        switch ladderLevel {
        case 1: return .island(island)
        case 2: return .control(island: island, kind: kind, forward: forward)
        default:
            var tunes: Int = 0
            for move in witness.tunes where move.island == island && move.phase == first.phase {
                tunes += 1
            }
            let shape: ArchipelagoIsland = level.islands[island]
            if first.phase {
                return .target(island: island, kind: .crown, place: witness.target.steps[island] + 1,
                               of: shape.steps, mode: nil, tunes: tunes, forward: forward)
            }
            let index: Int = witness.target.modes[island]
            let mode: Int? = index >= 0 && index < shape.modes.count ? shape.modes[index] : nil
            return .target(island: island, kind: .rock, place: index + 1, of: shape.modes.count, mode: mode,
                           tunes: tunes, forward: forward)
        }
    }

    /// The moves following the hints costs from `current` to `target`: one set per control (mode index or phase step
    /// of an island) whose value differs (FR-R03G0407-007). Range: both settings of one level. Cost: O(islands).
    /// Exact.
    static func answerCost(current: ArchipelagoSettings, target: ArchipelagoSettings) -> Int {
        var cost: Int = 0
        for island in 0..<min(current.modes.count, target.modes.count)
        where current.modes[island] != target.modes[island] {
            cost += 1
        }
        for island in 0..<min(current.steps.count, target.steps.count)
        where current.steps[island] != target.steps[island] {
            cost += 1
        }
        return cost
    }
}
