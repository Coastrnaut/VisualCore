// ColorAlchemySpiresFeedback — feature R03-G05-07 T-R03G0507-011 (agent B) (FR-R03G0507-005 … 007; SC-R03G0507-003,
// 004; US3; clarification 3; edge cases "hint on a solved or failed play", "hint past the solver budget",
// "unsolvable", "a hint on a fixed spire or a rock", "a witness whose first move is a lift and whose target for that
// plinth is empty"; research D5, D6; plan analysis amendment A4; contract
// specs/r03-g05-07-onboarding-progression-and-accessib/contracts/guide.md §Color Alchemy Spires Core). The sentence for
// every check outcome and the three-level hints of Color Alchemy Spires.
//
// Sentences (research D5): one fixed sentence per status kind; beams, hues, kinds, rows, columns and levels are
// numbered from 1 for the player. A wrong hue names the judge's arrival (the last hue of
// `ColorAlchemySpiresField.trace`, or the source for an empty line) and the target; a conflict names both cells in the
// words of the R03-G05-06 cell labels (`ColorAlchemySpiresInputMap.cellLabel` in the Scene target, which this Core
// target cannot import, so ``SpireGuideFeedback/cellName(_:level:)`` repeats the same words with a lower-case first
// letter; a test pins the two as equal up to that letter), the disc kind both hold and the height. `playing` has
// nothing to report (nil). The out-of-moves sentence is the literal of `SceneAnnouncements.outOfMoves`
// (VisualCoreScenes, R03-G02-06), which this Core target does not depend on; a test pins the two as equal. No sentence
// depends on colour.
//
// Hints (research D6, clarification 3, FR-R03G0507-006, 007): hint level 0 (none shown) gives `.none`; a solved play
// gives `.solved`; a failed play gives `.failed` with its failure; otherwise one `ColorAlchemySpiresSolver.solve(level,
// start: current stacks)` with the default budget: `trivial` → `.ready`; `undecided` → `.undecided`; `unsolvable` →
// `.unsolvable`; a solver refusal → `.undecided`; `solved(witness)` → `.notEnoughMoves` when the witness's move count
// exceeds the moves left (budget − moves spent), else by hint level (1 … 3, higher taken as 3) the plinth of the
// witness's first move (1), that move — a lift of the top disc, or a place of a kind (2) — or that plinth's target
// stack bottom to top with the number of the witness's moves on that plinth, its lifts plus its places (3). The
// witness lifts every plinth before it places, so its first move is always applicable from the current stacks (plan
// A4). The witness moves plinths only, so no hint names a fixed spire or a rock. A hint never changes the play, its
// move count or its fingerprint (the play is passed by value and only read). Integers and fixed strings only; no
// clock, no random source. Modelled on Harmonic Archipelago's feedback (R03-G04-07).
//
// Feature R03-G06-07 T-R03G0607-007 (agent H2) (research D2; contracts/guide.md §L1): the dispatch above runs through
// the shared `GuideHintRoute.route` (VisualCoreSimulation) with the witness's move count as the cost and budget −
// moves spent as the moves left; the route's cases map one to one onto `SpireHint` and every hint is unchanged.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A hint for the current play (research D6, clarification 3). `cell` is the 0-based row-major index of a plinth (the
/// sentences name it by row and column from 1); `kind` a 0-based tray kind (the sentences count from 1), nil for a
/// lift; `stack` the plinth's target stack, bottom to top, of 0-based kinds (empty for an empty plinth); `moves` the
/// witness's moves on that plinth (≥ 1).
///
/// Range: the cases below. Cost: O(1) to compare (O(stack) for a target). Deterministic.
public enum SpireHint: Sendable, Equatable {
    /// Level 1: work on this plinth.
    case plinth(cell: Int)
    /// Level 2: the first move on this plinth — place a disc of `kind`, or lift the top disc when `kind` is nil.
    case move(cell: Int, kind: Int?)
    /// Level 3: make this plinth hold `stack` (bottom to top), `moves` moves away.
    case target(cell: Int, stack: [Int], moves: Int)
    /// The current stacks already solve the level (solver `trivial`).
    case ready
    /// The fastest answer needs more moves than are left.
    case notEnoughMoves
    /// The play is solved; there is nothing to hint.
    case solved
    /// The play failed with this failure.
    case failed(SpireFailure)
    /// The solver's budget ran out first (solver `undecided`) or the solver refused the request.
    case undecided
    /// No stacking solves the level (solver `unsolvable`).
    case unsolvable
    /// No hint is shown (hint level 0).
    case none
}

/// The status sentences and hints of Color Alchemy Spires. Deterministic.
public enum SpireGuideFeedback {
    /// The sentence of a solved check (FR-R03G0507-005).
    static let solvedSentence: String = "Every beam arrives: solved."
    /// The sentence of an impossible level and of an unsolvable hint (FR-R03G0507-005, 007).
    static let impossibleSentence: String = "No stacking brings every beam to its hue."
    /// The out-of-moves sentence: the literal of `SceneAnnouncements.outOfMoves` (VisualCoreScenes, R03-G02-06; U+2014
    /// dash, no final stop). Repeated here because the Core target does not depend on VisualCoreScenes; a test checks
    /// equality. Range: fixed text. Cost: O(1). Deterministic.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The sentence of the acknowledge control when no acknowledge step is shown (spec "Invalid actions"). Range:
    /// fixed text. Cost: O(1). Deterministic.
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    /// The one sentence of `status` for a play of `level` at `stacks` (spec US3 scenarios 1 … 3, FR-R03G0507-005;
    /// research D5):
    /// - `playing` → nil;
    /// - `solved` → "Every beam arrives: solved.";
    /// - `blocked(wrongHue(beam: b))` → "Beam <b+1> arrives at hue <a+1> but needs hue <t+1>.", a the judge's
    ///   arrival at `stacks` and t the beam's target (raw values);
    /// - `blocked(conflict(pair, height h))` → "<First cell> and <second cell> both hold kind <k+1> at level <h+1>.",
    ///   the cells named as the R03-G05-06 cell labels ("Plinth row 1 column 2 and plinth row 1 column 3 …"; a fixed
    ///   spire "fixed spire row r column c") and k the kind the first cell holds at h (else the second's; with
    ///   neither, which no play of the level reports, "both hold the same kind at level <h+1>.");
    /// - `failed(noMovesLeft)` → "Out of moves — undo or restart to keep playing";
    /// - `failed(impossible)` → "No stacking brings every beam to its hue.".
    ///
    /// Range: `status` a status of a play of `level` at `stacks` (a beam outside the level reads "Beam <b+1> does not
    /// arrive at its hue." instead of trapping). Cost: O(1), plus one trace (O(line length)) for a wrong hue.
    /// Deterministic; never depends on colour.
    public static func sentence(for status: SpireStatus, level: ColorAlchemySpiresLevel,
                                stacks: SpireStacks) -> String? {
        switch status {
        case .playing:
            return nil
        case .solved:
            return solvedSentence
        case .blocked(.wrongHue(let beam)):
            return wrongHueSentence(beam: beam, level: level, stacks: stacks)
        case .blocked(.conflict(let conflict)):
            return conflictSentence(conflict, level: level, stacks: stacks)
        case .failed(let failure):
            return failureSentence(failure)
        }
    }

    /// The wrong-hue sentence of beam `beam` at `stacks`. Cost: O(line length).
    static func wrongHueSentence(beam: Int, level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> String {
        guard beam >= 0, beam < level.beams.count else { return "Beam \(beam + 1) does not arrive at its hue." }
        let light: SpireBeam = level.beams[beam]
        let arrival: HueStep = ColorAlchemySpiresField.trace(level, stacks: stacks, beam: beam).last ?? light.source
        return "Beam \(beam + 1) arrives at hue \(arrival.rawValue + 1) but needs hue \(light.target.rawValue + 1)."
    }

    /// The conflict sentence of `conflict` at `stacks`. Cost: O(1).
    static func conflictSentence(_ conflict: SpireConflict, level: ColorAlchemySpiresLevel,
                                 stacks: SpireStacks) -> String {
        let first: String = cellName(conflict.pair.first, level: level)
        let second: String = cellName(conflict.pair.second, level: level)
        let height: Int = conflict.height
        let kind: Int? = disc(stacks, cell: conflict.pair.first, height: height, level: level)
            ?? disc(stacks, cell: conflict.pair.second, height: height, level: level)
        let kindText: String = kind.map { "kind \($0 + 1)" } ?? "the same kind"
        return capitalized(first) + " and " + second + " both hold " + kindText + " at level \(height + 1)."
    }

    /// The disc kind of `cell` at `height` in `stacks`, or nil for a rock, an index outside the level or the stacks,
    /// a height the stack does not reach or a kind outside the tray. Cost: O(1).
    static func disc(_ stacks: SpireStacks, cell: Int, height: Int, level: ColorAlchemySpiresLevel) -> Int? {
        guard cell >= 0, cell < level.cells.count, cell < stacks.cells.count, level.cells[cell].kind != .rock,
              height >= 0, height < stacks.cells[cell].count else { return nil }
        let kind: Int = stacks.cells[cell][height]
        return kind >= 0 && kind < level.tray.count ? kind : nil
    }

    /// The sentence of a failure: the shared out-of-moves text or "No stacking brings every beam to its hue.".
    /// Cost: O(1).
    static func failureSentence(_ failure: SpireFailure) -> String {
        switch failure {
        case .noMovesLeft: outOfMovesSentence
        case .impossible: impossibleSentence
        }
    }

    /// The name of cell `cell` inside a sentence — "plinth row r column c", "rock row r column c" or "fixed spire row
    /// r column c", r and c numbered from 1 — or "cell <cell + 1>" for an index outside the level. The one owner of
    /// the cell wording: the R03-G05-06 cell label (`ColorAlchemySpiresInputMap.cellLabel`) is this name with an
    /// upper-case first letter (R03-G05-07, rule 13: no second copy).
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func cellName(_ cell: Int, level: ColorAlchemySpiresLevel) -> String {
        guard cell >= 0, cell < level.cells.count, level.grid.contains(cell) else { return "cell \(cell + 1)" }
        let place: String = "row \(level.grid.row(of: cell) + 1) column \(level.grid.column(of: cell) + 1)"
        switch level.cells[cell].kind {
        case .plinth: return "plinth " + place
        case .rock: return "rock " + place
        case .fixed: return "fixed spire " + place
        }
    }

    /// `text` with its first character upper-cased (the start of a sentence), "" for "".
    ///
    /// Range: any text. Cost: O(1) for ASCII names. Deterministic.
    public static func capitalized(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.uppercased() + text.dropFirst()
    }

    /// The sentence shown and announced for `hint` on `level` (spec US3 scenarios 4 … 6, FR-R03G0507-006, 007, edge
    /// cases; "" for `.none`):
    /// - plinth: "Work on plinth row r column c.";
    /// - move: "Lift the top disc of plinth row r column c." (kind nil) or "Place a kind k disc on plinth row r column
    ///   c." (k = kind + 1);
    /// - target: "Make plinth row r column c hold kind a, then kind b (n moves)." (kinds bottom to top, from 1; "1
    ///   move" for one) or "Make plinth row r column c empty (n moves)." for an empty target;
    /// - ready "Every beam would arrive: press Check."; notEnoughMoves "Not enough moves left to reach an answer: undo
    ///   or restart."; solved "The beams are solved."; failed the failure's status sentence; undecided "No answer was
    ///   found in time: try undo or restart."; unsolvable "No stacking brings every beam to its hue.".
    ///
    /// Range: any hint (a cell outside `level` is named "cell <cell + 1>"). Cost: O(stack). Deterministic; never names
    /// a colour.
    public static func hintSentence(_ hint: SpireHint, level: ColorAlchemySpiresLevel) -> String {
        switch hint {
        case .plinth(let cell):
            return "Work on " + cellName(cell, level: level) + "."
        case .move(let cell, let kind):
            guard let kind else { return "Lift the top disc of " + cellName(cell, level: level) + "." }
            return "Place a kind \(kind + 1) disc on " + cellName(cell, level: level) + "."
        case .target(let cell, let stack, let moves):
            let holding: String = stack.isEmpty
                ? "empty"
                : "hold " + stack.map { "kind \($0 + 1)" }.joined(separator: ", then ")
            return "Make " + cellName(cell, level: level) + " " + holding
                + " (\(moves) \(moves == 1 ? "move" : "moves"))."
        case .ready:
            return "Every beam would arrive: press Check."
        case .notEnoughMoves:
            return GuideSentences.notEnoughMoves
        case .solved:
            return "The beams are solved."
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
    /// D6, clarification 3; see the file header). Level 0 or below gives `.none`; above 3 is taken as 3. The play is
    /// not changed (it is passed by value and only read).
    ///
    /// Range: `play` a play of `level` (stacks of another board make the solver refuse, giving `.undecided`).
    /// Cost: at most one `ColorAlchemySpiresSolver.solve` within the default budget (1,000,000 visited search nodes)
    /// plus O(witness moves). Deterministic.
    public static func hint(level: ColorAlchemySpiresLevel, play: ColorAlchemySpiresPlay,
                            ladderLevel: Int) -> SpireHint {
        let ended: GuidePlayEnd<SpireFailure>?
        switch play.state.status {
        case .solved: ended = .solved
        case .failed(let failure): ended = .failed(failure)
        case .playing, .blocked: ended = nil
        }
        // A play's stacks are always a board of its level and the default budget is valid, so the solver cannot
        // refuse a play of this level; were it to, the route claims no answer (`.undecided`).
        let route: GuideHintRoute<SpireWitness, SpireFailure> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.state.movesSpent,
            cost: { $0.moveCount },
            solve: { try guideOutcome(ColorAlchemySpiresSolver.solve(level, start: play.state.stacks)) })
        switch route {
        case .none: return .none
        case .solvedAlready: return .solved
        case .failed(let failure): return .failed(failure)
        case .ready: return .ready
        case .undecided: return .undecided
        case .unsolvable: return .unsolvable
        case .notEnoughMoves: return .notEnoughMoves
        case .witness(let witness, let hintLevel): return witnessHint(witness: witness, ladderLevel: hintLevel)
        }
    }

    /// The shared solve outcome of a solver result (R03-G06-07 L1): `solved(w)` → `.solved(w)`, `trivial` →
    /// `.trivial`, `unsolvable` → `.unsolvable`, `undecided` → `.undecided` (no hint reads the payloads of the last
    /// three). Range: any result. Cost: O(1). Deterministic.
    static func guideOutcome(_ result: SpireSolverResult) -> GuideSolveOutcome<SpireWitness> {
        switch result {
        case .solved(let witness): .solved(witness)
        case .trivial: .trivial
        case .unsolvable: .unsolvable
        case .undecided: .undecided
        }
    }

    /// The hint of a solving witness at hint level `ladderLevel` (1 … 3) once the shared route has found its move
    /// count within the moves left: the first move's plinth, the first move, or that plinth's target stack and its
    /// share of the witness's moves. A witness without moves (never reported as `solved`) gives `.ready`.
    /// Cost: O(witness moves + stack).
    static func witnessHint(witness: SpireWitness, ladderLevel: Int) -> SpireHint {
        guard let first = witness.moves.first else { return .ready }
        let cell: Int
        let kind: Int?
        switch first {
        case .place(let placeCell, let placeKind):
            cell = placeCell
            kind = placeKind
        case .lift(let liftCell):
            cell = liftCell
            kind = nil
        }
        switch ladderLevel {
        case 1:
            return .plinth(cell: cell)
        case 2:
            return .move(cell: cell, kind: kind)
        default:
            var moves: Int = 0
            for move in witness.moves {
                switch move {
                case .place(let other, _), .lift(let other):
                    if other == cell { moves += 1 }
                }
            }
            let stack: [Int] = cell >= 0 && cell < witness.target.cells.count ? witness.target.cells[cell] : []
            return .target(cell: cell, stack: stack, moves: moves)
        }
    }
}
