// BesselFountainFeedbackTests — feature R03-G07-07 T-R03G0707-012 (agent C) (FR-R03G0707-005 … 007;
// SC-R03G0707-003, 004; US3 scenarios 1 … 6; clarifications 2 and 3; edge cases "Hint on a solved or failed play",
// "Hint past the solver budget", "Unsolvable", "A hint on a fixed slot or a mode dial of an amplitude slot", "A
// witness whose first slot needs one step", "A level-0 target"; research D5, D6; contracts/guide.md
// §BesselFountainCore). The guide feedback of Bessel Fountain:
// - `FountainCrownSide` on every curriculum level at its start and at its catalog target: `reached` exactly when the
//   judgement passes the crown, else `below(by: low − h)` or `above(by: h − high)` with a distance > 0;
// - one sentence per status kind (rings from 0, slots from 1; heights in units ÷ 1,024 with two decimals, checked
//   against `units(_:)`, an independent exact integer formatter written here: ties to even, as the shared decimal
//   prints an exact binary value; "−" U+2212 for a negative height), 6 of 6 from constructed states: bf-001 at its
//   start (US3 scenario 1 exactly: "The crown at ring 3 needs 0.56 to 1.06 but the water stands at 0.00: raise
//   it."), bf-002 at (mode 2, level −2) where ring 5 stands at 764 above its window 254 … 510 (": lower it."),
//   bf-022 at its start where ring 1 stands at 1,001 under the lid over rings 1 to 2 with ceiling 619, solved, out
//   of moves (the shared text), impossible; `playing` gives nil; an out-of-range ring or lid gives the fallback
//   sentences; the same kinds produced by real plays;
// - hint levels 1 … 3 on bf-001, bf-041 and bf-081 name the first-step slot of the witness solved from the current
//   setting, that step (the four step words) and that slot's target mode and signed level with the witness's steps
//   of that slot (clarification 3), with pinned sentences derived from the catalog witnesses (bf-001: raise slot 1
//   to mode 1, level +1 in 1 step; bf-041: lower slot 1 to mode 1, level −1 in 2 steps, then after that step slot 2's
//   mode dial forward to mode 2, level +2 in 2 steps; bf-081: raise slot 1 to mode 1, level +1 in 2 steps);
// - on all 100 catalog levels from their start the level-3 hint equals the witness target of its slot (`PROBE
//   hint-targets 100/100`), and making the level-2 hint's step and asking again, repeatedly, then checking at the
//   ready hint, solves the level within its budget in exactly the witness's step count (SC-004, `PROBE hint-solves
//   100/100`);
// - the special hints (ready, not enough moves on both sides of the bound on bf-002, solved, failed, unsolvable on
//   counterexample 2) have their fixed sentences, and the undecided sentence is checked on the value alone;
// - a hint never names a fixed slot or the mode dial of an amplitude slot and never changes the play's state,
//   fingerprint or move count.
// Mirrors Gradient Locksmith's R03-G06-07 feedback tests. Explicit types, plain loops; one bounded solve per hint; no
// clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let solvedText: String = "Every crown is reached and no lid is touched: the fountain rises."
    static let outOfMovesText: String = "Out of moves \u{2014} undo or restart to keep playing"
    static let impossibleText: String = "No setting of the emitters raises this fountain."
    static let readyText: String = "The fountain would rise: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."
    static let solvedHintText: String = "The fountain has risen."
    static let minus: String = "\u{2212}"

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = Result {
        () throws(FountainCurriculumError) in
        try FountainCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> FountainCurriculumEntry {
        let curriculum: FountainCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    // MARK: Independent formatters

    /// `value` height units as units ÷ 1,024 with two decimals, by exact integer arithmetic: hundredths
    /// q = |value| · 100 ÷ 1,024 rounded to nearest, ties to even; "−" before a nonzero negative result.
    static func units(_ value: Int) -> String {
        let magnitude: Int = abs(value) * 100
        var hundredths: Int = magnitude / 1_024
        let remainder: Int = magnitude % 1_024
        if remainder > 512 || (remainder == 512 && hundredths % 2 == 1) { hundredths += 1 }
        let fraction: Int = hundredths % 100
        let text: String = "\(hundredths / 100)." + (fraction < 10 ? "0" : "") + "\(fraction)"
        return value < 0 && hundredths > 0 ? minus + text : text
    }

    /// A target level: "0", "+k" or "−k" (clarification 3, edge case "A level-0 target").
    static func signedLevel(_ value: Int) -> String {
        if value == 0 { return "0" }
        return value > 0 ? "+\(value)" : minus + "\(-value)"
    }

    @Test func independentFormatterSamples() {
        let cases: [(Int, String)] = [
            (0, "0.00"), (570, "0.56"), (1_082, "1.06"), (619, "0.60"), (650, "0.63"), (640, "0.62"),
            (764, "0.75"), (1_001, "0.98"), (1_024, "1.00"), (-205, Self.minus + "0.20"), (-2, "0.00"),
            (12_288, "12.00"),
        ]
        for (value, text) in cases { #expect(Self.units(value) == text, "units(\(value))") }
        #expect(Self.signedLevel(0) == "0")
        #expect(Self.signedLevel(2) == "+2")
        #expect(Self.signedLevel(-1) == Self.minus + "1")
    }

    // MARK: Helpers

    /// The play action of a step of `dial` of `slot` by `direction` at `tick`, with the canonical control id.
    static func step(_ slot: Int, _ dial: FountainDial, _ direction: Int, tick: Int) -> BesselFountainAction {
        .step(slot: slot, dial: dial, direction: direction,
              control: BesselFountainAction.controlID(slot: slot, dial: dial), tick: tick)
    }

    /// The commit action at `tick`.
    static func commit(tick: Int) -> BesselFountainAction {
        .commit(control: "commit", tick: tick)
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: BesselFountainAction, to play: inout BesselFountainPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// The witness the solver finds from the play's current setting.
    static func witness(_ play: BesselFountainPlay) throws -> FountainWitness {
        let result: FountainSolverResult = try BesselFountainSolver.solve(play.level, start: play.state.setting)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// The three hints a witness gives (clarification 3): its first step's slot, that step, and that slot's target
    /// term with the number of the witness's steps of that slot.
    static func expectedHints(_ witness: FountainWitness) throws -> [FountainHint] {
        let first: FountainMove = try #require(witness.steps.first, "a witness of an unrisen fountain has a step")
        var steps: Int = 0
        for move in witness.steps where move.slot == first.slot { steps += 1 }
        let term: DrumTerm = witness.target.slots[first.slot]
        return [.slot(first.slot), .step(slot: first.slot, dial: first.dial, direction: first.direction),
                .target(slot: first.slot, mode: term.mode, level: term.level, steps: steps)]
    }

    /// The sentence of a slot, step or target hint, written here from US3 scenario 4; nil for any other hint.
    static func expectedSentence(_ hint: FountainHint) -> String? {
        switch hint {
        case .slot(let slot):
            return "Work on slot \(slot + 1)."
        case .step(let slot, let dial, let direction):
            if dial == .level {
                return "\(direction > 0 ? "Raise" : "Lower") slot \(slot + 1)'s level one step."
            }
            return "Turn slot \(slot + 1)'s mode dial \(direction > 0 ? "forward" : "back")."
        case .target(let slot, let mode, let level, let steps):
            let count: String = steps == 1 ? "1 step" : "\(steps) steps"
            return "Set slot \(slot + 1) to mode \(mode), level \(signedLevel(level)) (\(count))."
        default:
            return nil
        }
    }

    /// A play of `level` with `moves` moves spent stepping the level dial of `slot` alternately by `first` and
    /// −`first`; returns the play and the next free tick.
    static func spending(_ level: BesselFountainLevel, slot: Int, first: Int,
                         moves: Int) -> (BesselFountainPlay, Int) {
        var play: BesselFountainPlay = BesselFountainPlay(level: level)
        var tick: Int = 1
        while tick <= moves {
            apply(step(slot, .level, tick % 2 == 1 ? first : -first, tick: tick), to: &play)
            tick += 1
        }
        return (play, moves + 1)
    }

    /// The sentence of the play's current status.
    static func sentence(_ play: BesselFountainPlay) -> String? {
        FountainGuideFeedback.sentence(for: play.state.status, level: play.level, setting: play.state.setting)
    }

    /// The hint at `ladder`, checked not to change the play and never to name a fixed slot or an amplitude slot's
    /// mode dial.
    static func hint(_ ladder: Int, _ play: BesselFountainPlay) -> FountainHint {
        let before: BesselFountainState = play.state
        let hint: FountainHint = FountainGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
        #expect(play.state == before, "a hint changes nothing")
        #expect(play.state.fingerprint == before.fingerprint)
        #expect(play.state.movesSpent == before.movesSpent)
        let level: BesselFountainLevel = play.level
        var named: Int? = nil
        var modeDial: Bool = false
        switch hint {
        case .slot(let slot): named = slot
        case .step(let slot, let dial, _):
            named = slot
            modeDial = dial == .mode
        case .target(let slot, _, _, _): named = slot
        default: break
        }
        if let named {
            let inside: Bool = named >= 0 && named < level.slots.count
            #expect(inside && level.slots[named].kind != .fixed, "\(level.id): the hint names fixed slot \(named)")
            if modeDial {
                #expect(inside && level.slots[named].kind == .full,
                        "\(level.id): the hint names the mode dial of slot \(named), which is not full")
            }
        }
        return hint
    }

    /// The sentence of `hint` on `level`.
    static func text(_ hint: FountainHint, _ level: BesselFountainLevel) -> String {
        FountainGuideFeedback.hintSentence(hint, level: level)
    }

    // MARK: Crown sides (clarification 2, FR-R03G0707-009)

    @Test func crownSidesFollowTheJudgementOnEveryLevel() throws {
        let curriculum: FountainCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var checked: Int = 0
        for entry in curriculum.entries {
            let level: BesselFountainLevel = entry.level
            let settings: [FountainSetting] = [level.startSetting, entry.target]
            for setting in settings {
                let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
                let sides: [FountainCrownSide] = FountainCrownSide.sides(level: level, setting: setting)
                #expect(sides.count == level.crowns.count, "\(level.id) one side per crown")
                for index in 0..<level.crowns.count {
                    let crown: FountainCrown = level.crowns[index]
                    let height: Int = judgement.heights[crown.ring]
                    let expected: FountainCrownSide
                    if judgement.crowns[index].passed {
                        expected = .reached
                    } else if height < crown.low {
                        expected = .below(by: crown.low - height)
                    } else {
                        expected = .above(by: height - crown.high)
                    }
                    let side: FountainCrownSide? = FountainCrownSide.side(of: index, level: level, setting: setting)
                    #expect(side == expected, "\(level.id) crown \(index)")
                    if index < sides.count { #expect(sides[index] == expected, "\(level.id) sides[\(index)]") }
                    switch expected {
                    case .reached: #expect(crown.passes(height))
                    case .below(let by), .above(let by): #expect(by > 0, "\(level.id) crown \(index) distance")
                    }
                    checked += 1
                }
                #expect(FountainCrownSide.side(of: -1, level: level, setting: setting) == nil)
                #expect(FountainCrownSide.side(of: level.crowns.count, level: level, setting: setting) == nil)
            }
            // At the catalog target every crown is reached.
            for side in FountainCrownSide.sides(level: level, setting: entry.target) {
                #expect(side == .reached, "\(level.id) target reaches every crown")
            }
        }
        #expect(checked > 200)
        // The sentence cases: bf-001's start is 570 below, bf-002 at level −2 is 254 above.
        let first: BesselFountainLevel = try Self.entry("bf-001").level
        #expect(FountainCrownSide.side(of: 0, level: first, setting: first.startSetting) == .below(by: 570))
        let second: BesselFountainLevel = try Self.entry("bf-002").level
        let sunk: FountainSetting = FountainSetting(slots: [DrumTerm(mode: 2, level: -2)])
        #expect(FountainCrownSide.side(of: 0, level: second, setting: sunk) == .above(by: 254))
    }

    // MARK: Status sentences (SC-R03G0707-003, FR-R03G0707-005)

    @Test func everyStatusKindHasItsSentence() throws {
        // US3 scenario 1: bf-001 at its start (the crown over ring 3 needs 570 … 1,082; the water stands at 0).
        let first: BesselFountainLevel = try Self.entry("bf-001").level
        let start: FountainSetting = first.startSetting
        let judgement: FountainJudgement = BesselFountainBasin.judge(first, setting: start)
        #expect(judgement.reason == .crownUnmet(ring: 3), "bf-001's start leaves the crown at ring 3 unmet")
        #expect(first.crowns == [FountainCrown(ring: 3, low: 570, high: 1_082)] && judgement.heights[3] == 0)
        // A crown above its window: bf-002 (mode 2) at level −2 stands at 764 at ring 5, window 254 … 510.
        let second: BesselFountainLevel = try Self.entry("bf-002").level
        let sunk: FountainSetting = FountainSetting(slots: [DrumTerm(mode: 2, level: -2)])
        let sunkHeight: Int = BesselFountainBasin.heights(second, setting: sunk)[5]
        #expect(sunkHeight == 764 && sunkHeight == FountainPlayRecompute.heights(rings: 8, sunk)[5])
        #expect(second.crowns == [FountainCrown(ring: 5, low: 254, high: 510)])
        // A lid contact: bf-022 at its start stands at 1,001 at ring 1 under the lid over rings 1 to 2 (ceiling 619).
        let lidded: BesselFountainLevel = try Self.entry("bf-022").level
        let liddedStart: FountainSetting = lidded.startSetting
        let liddedJudgement: FountainJudgement = BesselFountainBasin.judge(lidded, setting: liddedStart)
        #expect(liddedJudgement.reason == .lidContact(lid: 0, ring: 1), "bf-022's start touches its lid at ring 1")
        #expect(lidded.lids == [FountainLid(first: 1, last: 2, ceiling: 619)])
        let water: Int = liddedJudgement.heights[1]
        #expect(water == 1_001)

        let raiseText: String = "The crown at ring 3 needs \(Self.units(570)) to \(Self.units(1_082)) but the water "
            + "stands at \(Self.units(0)): raise it."
        let lowerText: String = "The crown at ring 5 needs \(Self.units(254)) to \(Self.units(510)) but the water "
            + "stands at \(Self.units(764)): lower it."
        let lidText: String = "The lid over rings 1 to 2 is touched at ring 1: the water stands at "
            + "\(Self.units(water)), above its ceiling \(Self.units(619))."
        #expect(raiseText == "The crown at ring 3 needs 0.56 to 1.06 but the water stands at 0.00: raise it.")
        #expect(lowerText == "The crown at ring 5 needs 0.25 to 0.50 but the water stands at 0.75: lower it.")
        #expect(lidText == "The lid over rings 1 to 2 is touched at ring 1: the water stands at 0.98, above its "
                + "ceiling 0.60.")
        let cases: [(FountainStatus, BesselFountainLevel, FountainSetting, String)] = [
            (.blocked(.crownUnmet(ring: 3)), first, start, raiseText),
            (.blocked(.crownUnmet(ring: 5)), second, sunk, lowerText),
            (.blocked(.lidContact(lid: 0, ring: 1)), lidded, liddedStart, lidText),
            (.solved, first, FountainSetting(slots: [DrumTerm(mode: 1, level: 1)]), Self.solvedText),
            (.failed(.noMovesLeft), first, start, Self.outOfMovesText),
            (.failed(.impossible), first, start, Self.impossibleText),
        ]
        var matched: Int = 0
        for (status, level, setting, text) in cases {
            let sentence: String? = FountainGuideFeedback.sentence(for: status, level: level, setting: setting)
            #expect(sentence == text, "\(status) on \(level.id)")
            if sentence == text { matched += 1 }
        }
        #expect(matched == 6, "6 of 6 status sentences")
        #expect(FountainGuideFeedback.sentence(for: .playing, level: first, setting: start) == nil)
        #expect(FountainGuideFeedback.outOfMovesSentence == GuideSentences.outOfMoves)
        #expect(FountainGuideFeedback.outOfMovesSentence == Self.outOfMovesText)
        #expect(FountainGuideFeedback.nothingToAcknowledge == GuideSentences.nothingToAcknowledge)
        // A ring or lid outside the level gives the neutral fallback sentences instead of trapping.
        #expect(FountainGuideFeedback.sentence(for: .blocked(.crownUnmet(ring: 7)), level: first, setting: start)
                == "A crown at ring 7 is not reached.")
        #expect(FountainGuideFeedback.sentence(for: .blocked(.crownUnmet(ring: 99)), level: first, setting: start)
                == "A crown at ring 99 is not reached.")
        #expect(FountainGuideFeedback.sentence(for: .blocked(.lidContact(lid: 3, ring: 1)), level: lidded,
                                               setting: liddedStart) == "A lid is touched at ring 1.")
    }

    @Test func playedStatusesGiveTheirSentences() throws {
        let entry: FountainCurriculumEntry = try Self.entry("bf-001")
        let level: BesselFountainLevel = entry.level
        var kinds: Set<String> = []
        // Crown unmet, raise: the start committed (US3 scenario 1).
        var start: BesselFountainPlay = BesselFountainPlay(level: level)
        Self.apply(Self.commit(tick: 1), to: &start)
        #expect(start.state.status == .blocked(.crownUnmet(ring: 3)))
        #expect(Self.sentence(start)
                == "The crown at ring 3 needs 0.56 to 1.06 but the water stands at 0.00: raise it.")
        if start.state.status == .blocked(.crownUnmet(ring: 3)) { kinds.insert("raise") }
        // Crown unmet, lower: bf-002 lowered three times to level −2.
        let second: BesselFountainLevel = try Self.entry("bf-002").level
        var sunk: BesselFountainPlay = BesselFountainPlay(level: second)
        for tick in 1...3 { Self.apply(Self.step(0, .level, -1, tick: tick), to: &sunk) }
        Self.apply(Self.commit(tick: 4), to: &sunk)
        #expect(sunk.state.status == .blocked(.crownUnmet(ring: 5)))
        #expect(Self.sentence(sunk)
                == "The crown at ring 5 needs 0.25 to 0.50 but the water stands at 0.75: lower it.")
        if sunk.state.status == .blocked(.crownUnmet(ring: 5)) { kinds.insert("lower") }
        // Lid contact: bf-022's start committed.
        let lidded: BesselFountainLevel = try Self.entry("bf-022").level
        var touched: BesselFountainPlay = BesselFountainPlay(level: lidded)
        Self.apply(Self.commit(tick: 1), to: &touched)
        #expect(touched.state.status == .blocked(.lidContact(lid: 0, ring: 1)))
        #expect(Self.sentence(touched) == "The lid over rings 1 to 2 is touched at ring 1: the water stands at "
                + "0.98, above its ceiling 0.60.")
        if touched.state.status == .blocked(.lidContact(lid: 0, ring: 1)) { kinds.insert("lid") }
        // Solved: the witness and a commit.
        var solved: BesselFountainPlay = BesselFountainPlay(level: level)
        var tick: Int = 1
        for move in entry.steps {
            Self.apply(Self.step(move.slot, move.dial, move.direction, tick: tick), to: &solved)
            tick += 1
        }
        Self.apply(Self.commit(tick: tick), to: &solved)
        #expect(solved.state.status == .solved)
        #expect(Self.sentence(solved) == Self.solvedText)
        if solved.state.status == .solved { kinds.insert("solved") }
        // Out of moves: every move spent stepping slot 1 down and up (ending one step down), then a commit.
        let spentStart: (BesselFountainPlay, Int) = Self.spending(level, slot: 0, first: -1, moves: level.budget)
        var failed: BesselFountainPlay = spentStart.0
        #expect(failed.state.movesSpent == level.budget)
        Self.apply(Self.commit(tick: spentStart.1), to: &failed)
        #expect(failed.state.status == .failed(.noMovesLeft))
        #expect(Self.sentence(failed) == Self.outOfMovesText)
        if failed.state.status == .failed(.noMovesLeft) { kinds.insert("noMovesLeft") }
        // Impossible: a level marked certifiedImpossible fails on any commit.
        let marked: BesselFountainLevel = try FountainPlayFixture.counterexample2(id: "bf-07-impossible")
        var impossible: BesselFountainPlay = BesselFountainPlay(level: marked)
        Self.apply(Self.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        #expect(Self.sentence(impossible) == Self.impossibleText)
        if impossible.state.status == .failed(.impossible) { kinds.insert("impossible") }
        #expect(kinds.count == 6, "6 of 6 status kinds produced by plays: \(kinds.sorted())")
        #expect(Self.sentence(BesselFountainPlay(level: level)) == nil, "playing gives no sentence")
    }

    // MARK: Hint levels (US3 scenario 4, FR-R03G0707-006)

    /// Checks hint levels 0 … 4 of `play` against the witness solved from its current setting; returns the level-1,
    /// 2 and 3 sentences.
    @discardableResult
    static func checkHintLevels(_ play: BesselFountainPlay, name: String) throws -> [String] {
        let level: BesselFountainLevel = play.level
        let expected: [FountainHint] = try Self.expectedHints(try Self.witness(play))
        #expect(Self.hint(0, play) == .none, "\(name) level 0 shows nothing")
        #expect(Self.hint(-1, play) == .none, "\(name) level -1 shows nothing")
        #expect(Self.text(.none, level) == "")
        var sentences: [String] = []
        for ladder in 1...3 {
            let hint: FountainHint = Self.hint(ladder, play)
            #expect(hint == expected[ladder - 1], "\(name) level \(ladder) is \(hint)")
            let sentence: String = Self.text(hint, level)
            #expect(sentence == Self.expectedSentence(expected[ladder - 1]), "\(name) level \(ladder)")
            sentences.append(sentence)
        }
        #expect(Self.hint(4, play) == expected[2], "\(name): a ladder above 3 is level 3")
        return sentences
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentSetting() throws {
        // bf-001: one raising step of slot 1.
        let first: FountainCurriculumEntry = try Self.entry("bf-001")
        let firstPlay: BesselFountainPlay = BesselFountainPlay(level: first.level)
        let firstTexts: [String] = try Self.checkHintLevels(firstPlay, name: "bf-001 start")
        #expect(firstTexts == ["Work on slot 1.", "Raise slot 1's level one step.",
                               "Set slot 1 to mode 1, level +1 (1 step)."])

        // bf-041 (slot 1 amplitude, slot 2 full on modes 2 and 4): slot 1 lowered twice, slot 2's mode dial turned
        // forward (4 wraps to 2) and its level raised once.
        let modal: FountainCurriculumEntry = try Self.entry("bf-041")
        var modalPlay: BesselFountainPlay = BesselFountainPlay(level: modal.level)
        let modalTexts: [String] = try Self.checkHintLevels(modalPlay, name: "bf-041 start")
        #expect(modalTexts == ["Work on slot 1.", "Lower slot 1's level one step.",
                               "Set slot 1 to mode 1, level " + Self.minus + "1 (2 steps)."])
        Self.apply(Self.step(0, .level, -1, tick: 1), to: &modalPlay)
        let oneStep: [String] = try Self.checkHintLevels(modalPlay, name: "bf-041 after one step")
        #expect(oneStep == ["Work on slot 2.", "Turn slot 2's mode dial forward.",
                            "Set slot 2 to mode 2, level +2 (2 steps)."])
        #expect(try Self.witness(modalPlay).stepCount == modal.stepCount - 1, "one step closer")

        // bf-081 (16 rings, three slots): slot 1 raised twice first.
        let wide: FountainCurriculumEntry = try Self.entry("bf-081")
        let widePlay: BesselFountainPlay = BesselFountainPlay(level: wide.level)
        let wideTexts: [String] = try Self.checkHintLevels(widePlay, name: "bf-081 start")
        #expect(wideTexts == ["Work on slot 1.", "Raise slot 1's level one step.",
                              "Set slot 1 to mode 1, level +1 (2 steps)."])

        // A blocked commit keeps the setting, so the hint is the one from the start.
        var blocked: BesselFountainPlay = BesselFountainPlay(level: first.level)
        Self.apply(Self.commit(tick: 1), to: &blocked)
        #expect(blocked.state.status == .blocked(.crownUnmet(ring: 3)))
        let blockedTexts: [String] = try Self.checkHintLevels(blocked, name: "bf-001 blocked")
        #expect(blockedTexts == firstTexts)
    }

    // MARK: Hints on all 100 levels (SC-R03G0707-004)

    @Test func levelTwoHintsSolveEveryCatalogLevel() throws {
        let curriculum: FountainCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        var targetsMatched: Int = 0
        for entry in curriculum.entries {
            let level: BesselFountainLevel = entry.level
            var play: BesselFountainPlay = BesselFountainPlay(level: level)
            // At the start: the level-3 hint is the witness target of its slot, and the witness is the catalog's.
            let witness: FountainWitness = try Self.witness(play)
            #expect(witness.target == entry.target, "\(level.id): the witness rises at the catalog target")
            #expect(witness.steps == entry.steps, "\(level.id): the witness steps are the catalog's")
            let expected: [FountainHint] = try Self.expectedHints(witness)
            let third: FountainHint = Self.hint(3, play)
            if case .target(let slot, let mode, let value, let steps) = third, third == expected[2],
               mode == witness.target.slots[slot].mode, value == witness.target.slots[slot].level, steps >= 1 {
                targetsMatched += 1
            } else {
                Issue.record("\(level.id) level 3: \(third), expected \(expected[2])")
            }
            #expect(Self.text(third, level) == Self.expectedSentence(expected[2]), "\(level.id) level 3")
            // Follow the level-2 hint, asking again after every step, until it says the fountain is ready.
            var tick: Int = 0
            var committed: Bool = false
            following: for _ in 0...level.budget {
                let hint: FountainHint = Self.hint(2, play)
                switch hint {
                case .step(let slot, let dial, let direction):
                    tick += 1
                    if case .failure(let rejected) = play.apply(Self.step(slot, dial, direction, tick: tick)) {
                        Issue.record("\(level.id): hinted step \(slot) \(dial) \(direction) refused: \(rejected)")
                        break following
                    }
                case .ready:
                    #expect(Self.text(hint, level) == Self.readyText)
                    tick += 1
                    _ = play.apply(Self.commit(tick: tick))
                    committed = true
                    break following
                default:
                    Issue.record("\(level.id): unexpected hint \(hint) \(Self.text(hint, level))")
                    break following
                }
            }
            #expect(committed, "\(level.id) reached the ready hint")
            #expect(play.state.status == .solved, "\(level.id) solved by the hints")
            #expect(play.state.movesSpent <= level.budget, "\(level.id) within budget")
            #expect(play.state.movesSpent == witness.stepCount, "\(level.id) in the witness's step count")
            if play.state.status == .solved && play.state.movesSpent <= level.budget { solvedCount += 1 }
        }
        print("PROBE hint-solves \(solvedCount)/\(curriculum.entries.count)")
        print("PROBE hint-targets \(targetsMatched)/\(curriculum.entries.count)")
        #expect(solvedCount == 100)
        #expect(targetsMatched == 100)
    }

    // MARK: Special hints (US3 scenarios 5, 6; FR-R03G0707-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: FountainCurriculumEntry = try Self.entry("bf-001")
        let level: BesselFountainLevel = first.level
        // Ready: the setting already raises the fountain (US3 scenario 5).
        var ready: BesselFountainPlay = BesselFountainPlay(level: level)
        var tick: Int = 1
        for move in first.steps {
            Self.apply(Self.step(move.slot, move.dial, move.direction, tick: tick), to: &ready)
            tick += 1
        }
        for ladder in 1...3 {
            let hint: FountainHint = Self.hint(ladder, ready)
            #expect(hint == .ready, "ready at level \(ladder)")
            #expect(Self.text(hint, level) == Self.readyText)
        }
        // Solved: the hint names the end with its sentence.
        Self.apply(Self.commit(tick: tick), to: &ready)
        #expect(ready.state.status == .solved)
        for ladder in 1...3 {
            let hint: FountainHint = Self.hint(ladder, ready)
            #expect(hint == .solved, "solved at level \(ladder)")
            #expect(Self.text(hint, level) == Self.solvedHintText)
        }
        // Not enough moves: no move left and the answer two steps away (US3 scenario 6).
        let spentStart: (BesselFountainPlay, Int) = Self.spending(level, slot: 0, first: -1, moves: level.budget)
        var spent: BesselFountainPlay = spentStart.0
        #expect(spent.state.status == .playing)
        #expect(spent.state.movesSpent == level.budget)
        for ladder in 1...3 {
            let hint: FountainHint = Self.hint(ladder, spent)
            #expect(hint == .notEnoughMoves, "not enough moves at level \(ladder)")
            #expect(Self.text(hint, level) == Self.notEnoughText)
        }
        // Both sides of the bound on bf-002 (2 witness steps from its start): stepping slot 1 down and up spends
        // moves in pairs and keeps the start setting.
        let lowering: BesselFountainLevel = try Self.entry("bf-002").level
        var sawShort: Bool = false
        var sawEnough: Bool = false
        var pairs: Int = 0
        while 2 * pairs <= lowering.budget {
            let play: BesselFountainPlay = Self.spending(lowering, slot: 0, first: -1, moves: 2 * pairs).0
            #expect(play.state.setting == lowering.startSetting)
            let left: Int = lowering.budget - play.state.movesSpent
            let hint: FountainHint = Self.hint(3, play)
            if left < 2 {
                sawShort = true
                #expect(hint == .notEnoughMoves, "\(left) moves left for 2")
            } else {
                sawEnough = true
                #expect(hint == .target(slot: 0, mode: 2, level: -1, steps: 2), "\(left) moves left for 2")
            }
            pairs += 1
        }
        #expect(sawShort && sawEnough, "both sides of the bound were reached")
        // Failed: the failure's sentence.
        Self.apply(Self.commit(tick: spentStart.1), to: &spent)
        #expect(spent.state.status == .failed(.noMovesLeft))
        let failedHint: FountainHint = Self.hint(1, spent)
        #expect(failedHint == .failed(.noMovesLeft))
        #expect(Self.text(failedHint, level) == Self.outOfMovesText)
        // Unsolvable: counterexample 2 cannot raise the jet and level the waist within its pump.
        let marked: BesselFountainLevel = try FountainPlayFixture.counterexample2(id: "bf-07-impossible")
        var impossible: BesselFountainPlay = BesselFountainPlay(level: marked)
        let result: FountainSolverResult = try BesselFountainSolver.solve(marked)
        guard case .unsolvable = result else {
            Issue.record("counterexample 2 is \(result)")
            return
        }
        for ladder in 1...3 {
            let hint: FountainHint = Self.hint(ladder, impossible)
            #expect(hint == .unsolvable, "no answer at level \(ladder)")
            #expect(Self.text(hint, marked) == Self.impossibleText)
        }
        Self.apply(Self.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        let impossibleHint: FountainHint = Self.hint(2, impossible)
        #expect(impossibleHint == .failed(.impossible))
        #expect(Self.text(impossibleHint, marked) == Self.impossibleText)
        // Undecided (the solver's budget ran out): the value's sentence.
        #expect(Self.text(.undecided, level) == Self.undecidedText)
    }

    @Test func hintTextsOfTheContract() throws {
        let level: BesselFountainLevel = try Self.entry("bf-041").level
        let cases: [(FountainHint, String)] = [
            (.slot(1), "Work on slot 2."),
            (.slot(0), "Work on slot 1."),
            (.step(slot: 1, dial: .level, direction: 1), "Raise slot 2's level one step."),
            (.step(slot: 1, dial: .level, direction: -1), "Lower slot 2's level one step."),
            (.step(slot: 1, dial: .mode, direction: 1), "Turn slot 2's mode dial forward."),
            (.step(slot: 1, dial: .mode, direction: -1), "Turn slot 2's mode dial back."),
            (.target(slot: 1, mode: 4, level: -1, steps: 3), "Set slot 2 to mode 4, level " + Self.minus
                + "1 (3 steps)."),
            (.target(slot: 1, mode: 2, level: 2, steps: 1), "Set slot 2 to mode 2, level +2 (1 step)."),
            (.target(slot: 0, mode: 1, level: 0, steps: 1), "Set slot 1 to mode 1, level 0 (1 step)."),
            (.ready, Self.readyText),
            (.notEnoughMoves, Self.notEnoughText),
            (.undecided, Self.undecidedText),
            (.unsolvable, Self.impossibleText),
            (.solved, Self.solvedHintText),
            (.failed(.noMovesLeft), Self.outOfMovesText),
            (.failed(.impossible), Self.impossibleText),
            (.none, ""),
        ]
        for (hint, text) in cases {
            #expect(Self.text(hint, level) == text, "\(hint)")
        }
        #expect(Self.notEnoughText == GuideSentences.notEnoughMoves)
        #expect(Self.undecidedText == GuideSentences.noAnswerInTime)
    }
}
