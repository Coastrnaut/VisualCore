// ColorVaultsFeedback — feature R03-G16-07 T-R03G1607-013, 015 (agent A) (FR-R03G1607-005 … 007, 009; SC-R03G1607-003,
// 004; US3, US4; research D1, D2; plan rulings R4; tasks P15; data-model.md §Core values; contracts/core.md). The
// status sentence of every play, the three-level hints and the room hints of Color Vaults.
//
// Status (first match wins): out of moves (the play has not ended and its budget is spent: the shared sentence),
// solved, impossible, then the first entry of the first non-empty list of the last check's judgement: astray (lit or
// dark), leaks, clashes. When a wall clashes and another kind leads, one clause names the first clashing wall. Chamber
// 0 is "the outer vault" in both clash texts, as the accessibility elements call it. An open play with moves left has
// nothing to report. The announcements of R03-G16-06 (`ColorVaultsInputMap.commitText`) keep their own pinned texts.
//
// Hints: the dispatch is the shared `GuideHintRoute.route` over one `ColorVaultsSolver.solve` at the current setting.
// The witness turns gate after gate, only turnable ones, so no hint names a pinned gate; once a gate's turns are done
// its chamber shows its final hue, so level 3 may name that hue. A hint reads the play and never changes it.
//
// Hues are always `HueStep.name`, which spells the colour-free glyph out. Integers and fixed strings only; no clock, no
// random source.
import VisualCoreMath
import VisualCoreSimulation

/// A hint for the current play (FR-R03G1607-006, 007). Gates and chambers carry the same number, 1 … n − 1.
///
/// Range: the cases below; a named gate is a turnable gate of the level. Cost: O(1) to compare. Deterministic.
public enum VaultHint: Sendable, Equatable {
    /// Level 1: work on this gate.
    case gate(Int)
    /// Level 2: turn this gate by one hue, `direction` +1 (up, clockwise) or −1 (down, counter-clockwise).
    case turn(Int, direction: Int)
    /// Level 3: turn this gate until its chamber shows `hue`, `turns` (≥ 1) turns away.
    case target(Int, hue: HueStep, turns: Int)
    /// The current setting already solves the vault.
    case ready
    /// The shortest answer needs more turns than there are moves left.
    case notEnoughMoves
    /// The play is solved; there is nothing to hint.
    case solved
    /// The play ended as impossible.
    case impossible
    /// The solver's budget ran out first, or the solver refused the request.
    case undecided
    /// The solver proved that no setting solves the vault.
    case unsolvable
    /// No hint is shown.
    case none
}

/// The status sentences, hints and room hints of Color Vaults.
///
/// Range: see each member. Cost: see each member. Deterministic: pure functions of their inputs.
public enum VaultGuideFeedback {
    /// The sentence of a solved check.
    static let solvedSentence: String = "Every marked chamber is right: the vault opens."
    /// The sentence of an impossible play and of an impossible or unsolvable hint.
    static let impossibleSentence: String = "No setting lights this vault."
    /// The hint sentence of a solved play.
    static let solvedHintSentence: String = "The vault is open."
    /// The hint sentence of a setting that already solves.
    static let readySentence: String = "The vault would open: press Check."

    /// The out-of-moves sentence: the shared `GuideSentences.outOfMoves`.
    ///
    /// Range: fixed text. Cost: O(1). Deterministic.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The answer to an acknowledge with nothing waiting: the shared `GuideSentences.nothingToAcknowledge`.
    ///
    /// Range: fixed text. Cost: O(1). Deterministic.
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    // MARK: - Status

    /// Whether `play` is out of moves: it has not ended (open or a failed check) and its moves spent reach its level's
    /// budget, so no turn is possible.
    ///
    /// Range: any play. Cost: O(1). Deterministic.
    public static func isOutOfMoves(_ play: ColorVaultsPlay) -> Bool {
        !play.outcome.hasEnded && play.moves >= play.level.budget
    }

    /// The one sentence of `play` (FR-R03G1607-005; see the file header for the precedence):
    /// - out of moves: ``outOfMovesSentence``;
    /// - solved: "Every marked chamber is right: the vault opens."; impossible: "No setting lights this vault.";
    /// - astray: "Chamber <k> shows <hue name>, wants <hue name>." or "Chamber <k> is dark, wants <hue name>.";
    /// - leak: "Chamber <k> is lit, wants dark.";
    /// - clash only: "Chambers <a> and <b> are both lit <hue name>: neighbours may not match.";
    /// - after an astray or leak sentence, for the first clashing wall: " Chambers <a> and <b> also clash.";
    /// - open with moves left: nil.
    ///
    /// Example: "Chamber 1 shows hue 7 (square, two marks), wants hue 6 (square, one mark)."
    ///
    /// Range: any play; nil too for a judgement that names a chamber the readout lacks (never given by the rules).
    /// Cost: at most one readout, O(chambers²). Deterministic; never depends on colour alone.
    public static func sentence(for play: ColorVaultsPlay) -> String? {
        if isOutOfMoves(play) { return outOfMovesSentence }
        switch play.outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.solved):
            return solvedSentence
        case .impossible, .failedCommit(.impossible):
            return impossibleSentence
        case .failedCommit(.unmatched(let astray, let leaks, let clashes)):
            // Every accepted action after a check reopens the play, so the setting is still the one it judged.
            return unmatchedSentence(astray: astray, leaks: leaks, clashes: clashes,
                                     readout: ColorVaultsField.readout(play.level, play.setting))
        }
    }

    /// The sentence of an unmatched judgement over `readout`: the first entry of the first non-empty list, with the
    /// clash clause when another kind leads. Range: nil for three empty lists, a chamber outside the readout, an astray
    /// chamber without a hue target or a wall that is not a pair. Cost: O(1). Deterministic.
    static func unmatchedSentence(astray: [Int], leaks: [Int], clashes: [[Int]], readout: VaultReadout) -> String? {
        let lead: String
        if let chamber = astray.first {
            guard readout.chambers.indices.contains(chamber),
                  case .hue(let wanted) = readout.chambers[chamber].target else { return nil }
            let room: VaultChamberReadout = readout.chambers[chamber]
            let state: String = room.isLit ? "shows " + room.hue.name : "is dark"
            lead = "Chamber \(chamber) " + state + ", wants " + wanted.name + "."
        } else if let chamber = leaks.first {
            guard readout.chambers.indices.contains(chamber) else { return nil }
            lead = "Chamber \(chamber) is lit, wants dark."
        } else {
            guard let wall = clashes.first, let pair = wallName(wall, readout: readout) else { return nil }
            return pair + " are both lit " + readout.chambers[wall[0]].hue.name + ": neighbours may not match."
        }
        guard let wall = clashes.first else { return lead }
        guard let pair = wallName(wall, readout: readout) else { return nil }
        return lead + " " + pair + " also clash."
    }

    /// The two chambers of `wall` = [lower, higher] at the start of a sentence: "Chambers <a> and <b>", or "The outer
    /// vault and chamber <b>" when a is 0 (plan ruling R4). Range: nil unless `wall` is a pair of chambers of the
    /// readout. Cost: O(1). Deterministic.
    static func wallName(_ wall: [Int], readout: VaultReadout) -> String? {
        guard wall.count == 2, readout.chambers.indices.contains(wall[0]),
              readout.chambers.indices.contains(wall[1]) else { return nil }
        if wall[0] == 0 { return "The outer vault and chamber \(wall[1])" }
        return "Chambers \(wall[0]) and \(wall[1])"
    }

    // MARK: - Hints

    /// The hint of hint level `ladderLevel` (the shared `HintLadder.level`) for `play`, dispatched by the shared
    /// `GuideHintRoute.route` with the cost `witness.moveCount` against the moves left, `level.budget − play.moves`.
    /// Level 1 names the gate of the shortest answer's first turn, level 2 that turn, level 3 the hue that gate's
    /// chamber shows at the answer and the answer's number of turns of that gate. The play is not changed.
    ///
    /// Range: `level` is the play's own; any other gives ``VaultHint/none``. A `ladderLevel` of 0 or less gives
    /// ``VaultHint/none``; above 3 counts as 3. `budget` 1 … ``ColorVaultsSolver/maxBudget`` search nodes; one outside
    /// gives ``VaultHint/undecided``. Cost: at most one ``ColorVaultsSolver/solve(_:start:budget:)`` within `budget`
    /// (at most 22,621 nodes on a legal level) plus O(turns + chambers). Deterministic.
    public static func hint(level: ColorVaultsLevel, play: ColorVaultsPlay, ladderLevel: Int,
                            budget: Int = ColorVaultsSolver.defaultBudget) -> VaultHint {
        guard level == play.level else { return .none }
        let ended: GuidePlayEnd<VaultJudgement>?
        switch play.outcome {
        case .solved: ended = .solved
        case .impossible: ended = .failed(.impossible)
        case .open, .failedCommit: ended = nil
        }
        let setting: VaultSetting = play.setting
        let route: GuideHintRoute<VaultWitness, VaultJudgement> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.moves,
            cost: { $0.moveCount },
            solve: { () throws -> GuideSolveOutcome<VaultWitness> in
                switch try ColorVaultsSolver.solve(level, start: setting, budget: budget) {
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
        case .witness(let witness, let hintLevel):
            return witnessHint(witness, level: level, ladderLevel: hintLevel)
        }
    }

    /// The hint of a solving witness at hint level `ladderLevel` (1 … 3; the route has checked its cost). Range: a
    /// witness without turns (never reported as solved) gives `.ready`. Cost: O(turns + chambers). Deterministic.
    static func witnessHint(_ witness: VaultWitness, level: ColorVaultsLevel, ladderLevel: Int) -> VaultHint {
        guard let first = witness.moves.first else { return .ready }
        let gate: Int = first.control
        switch ladderLevel {
        case ...1:
            return .gate(gate)
        case 2:
            return .turn(gate, direction: first.direction)
        default:
            var turns: Int = 0
            for move in witness.moves where move.control == gate { turns += 1 }
            return .target(gate, hue: ColorVaultsField.hues(level, witness.target)[gate], turns: turns)
        }
    }

    /// The sentence shown and announced for `hint` (FR-R03G1607-006, 007):
    /// - gate: "Work on gate <k>.";
    /// - turn: "Turn gate <k> up one hue (clockwise)." or "Turn gate <k> down one hue (counter-clockwise).";
    /// - target: "Turn gate <k> until chamber <k> shows <hue name>: <n> turns." ("1 turn" for one);
    /// - ready: "The vault would open: press Check."; solved: "The vault is open."; impossible and unsolvable: "No
    ///   setting lights this vault."; notEnoughMoves and undecided: the shared `GuideSentences`; none: "".
    ///
    /// Example: "Turn gate 1 until chamber 1 shows hue 6 (square, one mark): 3 turns."
    ///
    /// Range: any hint (numbers are printed as given; a direction of 0 or more reads up). Cost: O(length).
    /// Deterministic.
    public static func hintSentence(_ hint: VaultHint) -> String {
        switch hint {
        case .gate(let gate):
            return "Work on gate \(gate)."
        case .turn(let gate, let direction):
            return "Turn gate \(gate) " + (direction >= 0 ? "up one hue (clockwise)."
                : "down one hue (counter-clockwise).")
        case .target(let gate, let hue, let turns):
            return "Turn gate \(gate) until chamber \(gate) shows " + hue.name + ": "
                + GuideSentences.counted(turns, "turn") + "."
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

    // MARK: - Room hints

    /// What chamber `chamber` still needs, as its accessibility hint (FR-R03G1607-009):
    /// - "Needs darkness." for a dark target that is lit;
    /// - "Needs light." for the right hue in the dark;
    /// - otherwise "Raise the hue by <d>." or "Lower the hue by <d>." by `HueStep.difference(to:)`: the shorter way
    ///   round, raise on a tie of 6; a dark chamber with a wrong hue gets this hint too, since its hue must change.
    ///
    /// Range: d 1 … 6; nil for a chamber outside the readout, without a target or whose target holds. Cost: O(1).
    /// Deterministic.
    public static func roomHint(_ chamber: Int, readout: VaultReadout) -> String? {
        guard readout.chambers.indices.contains(chamber) else { return nil }
        let room: VaultChamberReadout = readout.chambers[chamber]
        guard room.targetHolds == false else { return nil }
        switch room.target {
        case .none:
            return nil
        case .dark:
            return "Needs darkness."
        case .hue(let wanted):
            let steps: Int = room.hue.difference(to: wanted)
            if steps == 0 { return "Needs light." }
            return steps > 0 ? "Raise the hue by \(steps)." : "Lower the hue by \(-steps)."
        }
    }
}
