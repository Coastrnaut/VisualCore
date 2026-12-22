// PhasePrismFeedback — feature R03-G08-07 T-R03G0807-013 (agent B) (FR-R03G0807-005 … 007, 009; SC-R03G0807-003,
// 004; US3; clarifications 2 and 3; edge cases "hint on a solved or impossible play", "hint past the solver budget",
// "unsolvable", "a hint on a fixed chamber or the harmonic of a one-harmonic packet", "a witness whose first variable
// needs one turn", "a harmonic dial that wraps", "a failed check after which the player turns a dial"; research D5,
// D6; contracts/guide.md §PhasePrismCore). The shortfall of every target ring, the status sentence of every play and
// the three-level hints of Phase Prism.
//
// Ring shortfall (clarification 2): ring r is the r-th bead in packet order, then bead order (the order of the scene's
// ring records and of the R03-G08-06 ring elements); its shortfall at a setting is 4^k − n, k the bead's layer and n
// its packet's exact `PhasePrismCrystal.readout` numerator on the bead's facet: 0 exactly when the bead is full (the
// judgement's ring passes), above 0 otherwise. Nil for a ring index outside the level or a setting of another shape
// than the level's (as the R03-G08-06 ring value is "" there).
//
// Sentences (research D5): out of moves first (outcome not ended and moves spent ≥ the budget: the shared
// `GuideSentences.outOfMoves`, which replaces any judgement sentence since no turn is possible); then one fixed
// sentence per outcome: a failed commit with `beadDim` names the packet (from 1), layer and lane (lane from 0) and the
// exact "n of 4^k"; with `trapLit` the packet, the trap's facet and the exact intensity; solved and impossible their
// fixed sentences; an open play with moves left has nothing to report (nil). A trap outside the level gives a neutral
// fallback sentence instead of trapping. No sentence depends on colour.
//
// Hints (research D6, clarification 3, FR-R03G0807-006, 007): the dispatch is the shared `GuideHintRoute.route`: hint
// level 0 gives `.none`; a solved play `.solved`; an impossible play `.impossible`; otherwise one
// `PhasePrismSolver.solve(level, start: current setting)` with the default budget: `trivial` → `.ready`, `undecided` or
// a solver refusal → `.undecided`, `unsolvable` → `.unsolvable`, `solved(witness)` → `.notEnoughMoves` when the
// witness's turn count exceeds the moves left (budget − moves spent), else by hint level (1 … 3) the variable of the
// witness's first turn (1), that turn (2), or that variable's target value (a chamber's pointer word, a packet's
// harmonic) with the number of the witness's turns of that variable (3). The witness turns only adjustable dials
// (never a fixed chamber, never a one-harmonic packet) and its first turn is accepted from the current setting, so no
// hint names a locked dial. A hint never changes the play, its move count or its fingerprint (the play is passed by
// value and only read). Integers and fixed strings only; no clock, no random source. Modelled on Bessel Fountain's
// feedback (R03-G07-07).
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The exact shortfall of a target ring to full light (clarification 2, FR-R03G0807-009). Deterministic.
public enum PrismRingShortfall {
    /// The bead of ring `ring` (packet order, then bead order) with its packet; nil for an index outside the level.
    /// Cost: O(packets).
    static func bead(_ ring: Int, level: PhasePrismLevel) -> (packet: Int, bead: PrismFacet)? {
        guard ring >= 0 else { return nil }
        var rest: Int = ring
        for packet in level.packets.indices {
            let beads: [PrismFacet] = level.packets[packet].beads
            if rest < beads.count { return (packet, beads[rest]) }
            rest -= beads.count
        }
        return nil
    }

    /// The shortfall of ring `ring` at `setting`: 4^k − n, k the ring's layer and n its packet's exact readout
    /// numerator on the ring's facet (``PhasePrismCrystal/readout(_:_:packet:)``); 0 exactly when the ring is full.
    ///
    /// Example: pp-001 one turn past its target, ring 0 at layer 2 with 8 of 16 → 8.
    ///
    /// Range: any index and setting; nil for an index outside 0 … beads − 1 (all packets) or a setting without one
    /// phase per chamber and one harmonic per packet; otherwise 0 … 4^k − 1 ≤ 65,535. Cost: one packet readout
    /// (O(layers · (lanes + chambers))). Deterministic; never traps.
    public static func shortfall(ring: Int, level: PhasePrismLevel, setting: PrismSetting) -> Int? {
        guard let found = bead(ring, level: level),
              setting.phases.count == level.chambers.count,
              setting.harmonics.count == level.packets.count else { return nil }
        let readout: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: found.packet)
        let full: Int = readout.denominator(layer: found.bead.layer)
        return max(full - readout.numerator(layer: found.bead.layer, lane: found.bead.lane), 0)
    }
}

/// A hint for the current play (research D6, clarification 3). Chambers and packets are 0-based indices (the
/// sentences name them from 1); `direction` is +1 (forward: a chamber's quarter turn clockwise, a packet's next allowed
/// harmonic) or −1 (back); `dial` a chamber's target phase 0 … 3; `harmonic` a packet's target harmonic value 1 … 4;
/// `steps` the witness's turns of that variable (≥ 1).
///
/// Range: the cases below. Cost: O(1) to compare. Deterministic.
public enum PrismHint: Sendable, Equatable {
    /// Level 1: work on this dial (a chamber's phase or a packet's harmonic).
    case variable(PrismVariable)
    /// Level 2: the first turn — this dial by `direction` (+1 or −1).
    case turn(PrismVariable, direction: Int)
    /// Level 3: set chamber `chamber`'s pointer to phase `dial`, `steps` turns away.
    case chamberTarget(chamber: Int, dial: Int, steps: Int)
    /// Level 3: set packet `packet` to harmonic `harmonic`, `steps` turns away.
    case harmonicTarget(packet: Int, harmonic: Int, steps: Int)
    /// The current setting already solves the crystal (solver `trivial`).
    case ready
    /// The fastest answer needs more turns than are left.
    case notEnoughMoves
    /// The play is solved; there is nothing to hint.
    case solved
    /// The play ended as impossible (a level certified impossible).
    case impossible
    /// The solver's budget ran out first (solver `undecided`) or the solver refused the request.
    case undecided
    /// No setting of the dials solves the crystal (solver `unsolvable`).
    case unsolvable
    /// No hint is shown (hint level 0).
    case none
}

/// The status sentences and hints of Phase Prism. Deterministic.
public enum PrismGuideFeedback {
    /// The sentence of a solved check (FR-R03G0807-005).
    static let solvedSentence: String = "Every ring is full and every cage dark: the crystal shines."
    /// The sentence of an impossible level and of an unsolvable hint (FR-R03G0807-005, 007).
    static let impossibleSentence: String = "No setting solves this crystal."
    /// The hint sentence of a solved play (spec edge cases, §Invalid actions).
    static let solvedHintSentence: String = "The crystal shines."
    /// The hint sentence of a setting that already solves (spec US3 scenario 5).
    static let readySentence: String = "The crystal would shine: press Check."

    /// The pointer word of a chamber dial at phase 0 … 3: "up", "right", "down", "left" (the R03-G08-06 words of
    /// `PhasePrismInputMap`, clarification 3). Range: 4 fixed words. Cost: O(1). Deterministic.
    public static let pointerWords: [String] = ["up", "right", "down", "left"]
    /// The out-of-moves sentence: the shared `GuideSentences.outOfMoves` ("Out of moves — undo or restart to keep
    /// playing", U+2014 dash, no final stop). Range: fixed text. Cost: O(1). Deterministic.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The sentence of the acknowledge control when no acknowledge step is shown: the shared
    /// `GuideSentences.nothingToAcknowledge` (spec "Invalid actions"). Range: fixed text. Cost: O(1). Deterministic.
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    /// Whether `play` is out of moves (clarification 2): its outcome has not ended (open or a failed commit) and its
    /// moves spent reach its level's budget, so no turn is possible.
    ///
    /// Range: any play. Cost: O(1). Deterministic.
    public static func isOutOfMoves(_ play: PhasePrismPlay) -> Bool {
        !play.state.outcome.hasEnded && play.state.moves >= play.level.budget
    }

    /// The one sentence of `play` of `level` after a check (spec US3 scenarios 1 … 3, FR-R03G0807-005; research D5):
    /// - out of moves (``isOutOfMoves(_:)``, taking precedence over any judgement) → "Out of moves — undo or restart
    ///   to keep playing";
    /// - `open` with moves left → nil (the line is cleared after a turn until the next check);
    /// - `failedCommit(beadDim(p, k, l, n, d))` → "Packet <p + 1>'s bead at layer <k>, lane <l> gets <n> of <d>: it
    ///   needs full light.";
    /// - `failedCommit(trapLit(t, p, n, d))` → "Packet <p + 1> lights the trap at layer <k>, lane <l> with <n> of <d>:
    ///   it must stay dark." (k, l the facet of trap t in `level`);
    /// - `solved` → "Every ring is full and every cage dark: the crystal shines.";
    /// - `impossible` → "No setting solves this crystal.".
    ///
    /// Example: pp-001 one turn past its target → "Packet 1's bead at layer 2, lane 0 gets 8 of 16: it needs full
    /// light.".
    ///
    /// Range: any play; a trap outside `level` reads "Packet <p + 1> lights a trap with <n> of <d>: it must stay
    /// dark." instead of trapping; a failed commit judged solved or impossible (never given by the rules) reads as
    /// that outcome. Cost: O(1). Deterministic; never depends on colour.
    public static func sentence(for play: PhasePrismPlay, level: PhasePrismLevel) -> String? {
        if isOutOfMoves(play) { return outOfMovesSentence }
        switch play.state.outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.solved):
            return solvedSentence
        case .impossible, .failedCommit(.impossible):
            return impossibleSentence
        case .failedCommit(.beadDim(let packet, let layer, let lane, let numerator, let denominator)):
            return "Packet \(packet + 1)'s bead at layer \(layer), lane \(lane) gets \(numerator) of \(denominator): "
                + "it needs full light."
        case .failedCommit(.trapLit(let trap, let packet, let numerator, let denominator)):
            guard trap >= 0, trap < level.traps.count else {
                return "Packet \(packet + 1) lights a trap with \(numerator) of \(denominator): it must stay dark."
            }
            let facet: PrismFacet = level.traps[trap]
            return "Packet \(packet + 1) lights the trap at layer \(facet.layer), lane \(facet.lane) with "
                + "\(numerator) of \(denominator): it must stay dark."
        }
    }

    /// The pointer word of phase `dial` (taken mod 4 with a non-negative remainder). Cost: O(1).
    static func pointerWord(_ dial: Int) -> String {
        pointerWords[RingTurns.wrapped(dial, count: pointerWords.count)]
    }

    /// "(1 step)" or "(<k> steps)". Cost: O(digits).
    static func stepCount(_ steps: Int) -> String {
        "(" + GuideSentences.counted(steps, "step") + ")"
    }

    /// The sentence shown and announced for `hint` (spec US3 scenarios 4 … 6, FR-R03G0807-006, 007, clarification 3,
    /// edge cases; "" for `.none`):
    /// - variable: "Work on chamber 3." or "Work on packet 2's harmonic.";
    /// - turn: "Turn chamber 3 forward one step." (+1) or "Turn chamber 3 back one step." (−1); "Turn packet 2's
    ///   harmonic dial forward one step." or "Turn packet 2's harmonic dial back one step.";
    /// - chamberTarget: "Set chamber 3's pointer to right (2 steps)." (the pointer word of the target phase,
    ///   ``pointerWords``); harmonicTarget: "Set packet 2 to harmonic 4 (1 step)." ("(1 step)" for one);
    /// - ready "The crystal would shine: press Check."; notEnoughMoves the shared "Not enough moves left to reach an
    ///   answer: undo or restart."; solved "The crystal shines."; impossible and unsolvable "No setting solves this
    ///   crystal."; undecided the shared "No answer was found in time: try undo or restart.".
    ///
    /// Range: any hint (chambers and packets are named index + 1 whether or not they exist; a phase outside 0 … 3 is
    /// taken mod 4). Cost: O(1). Deterministic; never names a colour.
    public static func hintSentence(_ hint: PrismHint) -> String {
        switch hint {
        case .variable(.chamber(let chamber)):
            return "Work on chamber \(chamber + 1)."
        case .variable(.harmonic(let packet)):
            return "Work on packet \(packet + 1)'s harmonic."
        case .turn(.chamber(let chamber), let direction):
            return "Turn chamber \(chamber + 1) \(direction >= 0 ? "forward" : "back") one step."
        case .turn(.harmonic(let packet), let direction):
            return "Turn packet \(packet + 1)'s harmonic dial \(direction >= 0 ? "forward" : "back") one step."
        case .chamberTarget(let chamber, let dial, let steps):
            return "Set chamber \(chamber + 1)'s pointer to \(pointerWord(dial)) \(stepCount(steps))."
        case .harmonicTarget(let packet, let harmonic, let steps):
            return "Set packet \(packet + 1) to harmonic \(harmonic) \(stepCount(steps))."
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
    /// `.undecided`). Cost: at most one `PhasePrismSolver.solve` within the default budget (4,000,000 visited search
    /// nodes over at most 1,000,000 settings) plus O(witness turns ≤ 22). Deterministic.
    public static func hint(level: PhasePrismLevel, play: PhasePrismPlay, ladderLevel: Int) -> PrismHint {
        let ended: GuidePlayEnd<PrismJudgement>?
        switch play.state.outcome {
        case .solved: ended = .solved
        case .impossible: ended = .failed(.impossible)
        case .open, .failedCommit: ended = nil
        }
        let setting: PrismSetting = play.state.setting
        let route: GuideHintRoute<PrismWitness, PrismJudgement> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.state.moves,
            cost: { $0.moveCount },
            solve: { () throws -> GuideSolveOutcome<PrismWitness> in
                switch try PhasePrismSolver.solve(level, start: setting) {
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
    /// first turn's variable, the first turn, or that variable's target value (a chamber's phase, a packet's harmonic
    /// value, not its list index) with the number of the witness's turns of that variable. A witness without turns
    /// (never reported as `solved`) gives `.ready`. Cost: O(witness turns).
    static func witnessHint(_ witness: PrismWitness, ladderLevel: Int) -> PrismHint {
        guard let first = witness.moves.first else { return .ready }
        switch ladderLevel {
        case ...1:
            return .variable(first.variable)
        case 2:
            return .turn(first.variable, direction: first.direction)
        default:
            var steps: Int = 0
            for move in witness.moves where move.variable == first.variable { steps += 1 }
            switch first.variable {
            case .chamber(let chamber):
                let phases: [Int] = witness.target.phases
                let dial: Int = chamber >= 0 && chamber < phases.count ? phases[chamber] : 0
                return .chamberTarget(chamber: chamber, dial: dial, steps: steps)
            case .harmonic(let packet):
                let harmonics: [Int] = witness.target.harmonics
                let harmonic: Int = packet >= 0 && packet < harmonics.count ? harmonics[packet] : 0
                return .harmonicTarget(packet: packet, harmonic: harmonic, steps: steps)
            }
        }
    }
}
