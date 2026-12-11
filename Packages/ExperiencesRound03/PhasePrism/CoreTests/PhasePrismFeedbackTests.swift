// PhasePrismFeedbackTests — feature R03-G08-07 T-R03G0807-012 (agent C) (FR-R03G0807-005 … 007, 009;
// SC-R03G0807-003, 004; US3 scenarios 1 … 6; US4 scenario 4; clarifications 2 and 3; edge cases "Hint on a solved or
// impossible play", "Hint past the solver budget", "Unsolvable", "A hint on a fixed chamber or the harmonic of a
// one-harmonic packet", "A witness whose first variable needs one turn", "A harmonic dial that wraps", "A failed
// check after which the player turns a dial"; research D5, D6, D11; contracts/guide.md §PhasePrismCore; analyze
// amendment A6). The guide feedback of Phase Prism:
// - `PrismRingShortfall` on every curriculum level at its start and at its catalog target: for every ring (the
//   packets' beads in packet order, then bead order, as the R03-G08-04 ring records) 4^k − n from the crystal's
//   exact readout written here, 0 exactly when the bead is full, the judgement's dim bead short by d − n > 0, every
//   ring full at the target; nil for a ring index outside the level; pp-001 at its catalog contrast short by 8 of 16;
// - one sentence per state from real plays (packets and layers from 1, lanes from 0; "n of d" with d = 4^k written
//   out): pp-001 at its catalog contrast setting, one turn past the target (`beadDim:0,2,0,8/16`, US3 scenario 1
//   exactly: "Packet 1's bead at layer 2, lane 0 gets 8 of 16: it needs full light."), pp-021 with chamber 2 turned
//   back (`trapLit:0,0,16/16`), pp-081 one turn of chamber 6 past its target (`trapLit:4,1,1024/4096`, packet 2),
//   solved, out of moves (the shared text, taking precedence over a failed check), impossible (a certified level);
//   an open play with moves left gives nil, also after a failed check is followed by a turn;
// - hint levels 1 … 3 on pp-001, pp-021, pp-041, pp-081 and pp-002 (after its first turn) name the witness's
//   first-move variable, that move (forward or back) and that variable's target (the pointer word of the target
//   dial, or the target harmonic value) with the witness's count of turns of it (clarification 3), with pinned
//   sentences derived from the catalog witnesses;
// - on all 100 levels from their start the level-3 hint equals the witness target of its variable (`PROBE
//   hint-targets 100/100`), and making the level-2 hint's turn and asking again, repeatedly, then checking at the
//   ready hint, solves the level within its budget in exactly the witness's turn count (SC-004, `PROBE hint-solves
//   100/100`);
// - the ready, not-enough-moves (both sides of the bound on pp-021), solved, impossible, unsolvable and undecided
//   sentences;
// - a hint never names a fixed chamber or a one-harmonic packet and never changes the play's state, fingerprint or
//   move count.
// Mirrors Bessel Fountain's R03-G07-07 feedback tests. Explicit types, plain loops; one bounded solve per hint; no
// clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

@Suite struct PhasePrismFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let solvedText: String = "Every ring is full and every cage dark: the crystal shines."
    static let outOfMovesText: String = "Out of moves \u{2014} undo or restart to keep playing"
    static let impossibleText: String = "No setting solves this crystal."
    static let readyText: String = "The crystal would shine: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."
    static let solvedHintText: String = "The crystal shines."
    /// The R03-G08-06 pointer words of dials 0 … 3.
    static let pointerWords: [String] = ["up", "right", "down", "left"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = Result {
        () throws(PrismCurriculumError) in
        try PrismCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    // MARK: Helpers

    /// The play action of one turn of `variable` by `direction` at `tick`.
    static func turn(_ variable: PrismVariable, _ direction: Int, tick: Int) -> PhasePrismAction {
        switch variable {
        case .chamber(let chamber): return .phase(chamber: chamber, direction: direction, tick: tick)
        case .harmonic(let packet): return .harmonic(packet: packet, direction: direction, tick: tick)
        }
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: PhasePrismAction, to play: inout PhasePrismPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// Plays `moves` from tick `tick` on; returns the next free tick.
    @discardableResult
    static func playMoves(_ moves: [PrismMove], on play: inout PhasePrismPlay, from tick: Int) -> Int {
        var next: Int = tick
        for move in moves {
            apply(turn(move.variable, move.direction, tick: next), to: &play)
            next += 1
        }
        return next
    }

    /// A play of `level` with `moves` moves spent turning chamber `chamber` alternately by `first` and −`first`;
    /// returns the play and the next free tick.
    static func spending(_ level: PhasePrismLevel, chamber: Int, first: Int, moves: Int) -> (PhasePrismPlay, Int) {
        var play: PhasePrismPlay = PhasePrismPlay(level: level)
        var tick: Int = 1
        while tick <= moves {
            apply(.phase(chamber: chamber, direction: tick % 2 == 1 ? first : -first, tick: tick), to: &play)
            tick += 1
        }
        return (play, moves + 1)
    }

    /// The witness the solver finds from the play's current setting.
    static func witness(_ play: PhasePrismPlay) throws -> PrismWitness {
        let result: PrismSolverResult = try PhasePrismSolver.solve(play.level, start: play.state.setting)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// The three hints a witness gives (clarification 3): its first move's variable, that move, and that
    /// variable's target with the number of the witness's turns of that variable.
    static func expectedHints(_ witness: PrismWitness) throws -> [PrismHint] {
        let first: PrismMove = try #require(witness.moves.first, "a witness of an unsolved crystal has a turn")
        var steps: Int = 0
        for move in witness.moves where move.variable == first.variable { steps += 1 }
        let target: PrismHint
        switch first.variable {
        case .chamber(let chamber):
            target = .chamberTarget(chamber: chamber, dial: witness.target.phases[chamber], steps: steps)
        case .harmonic(let packet):
            target = .harmonicTarget(packet: packet, harmonic: witness.target.harmonics[packet], steps: steps)
        }
        return [.variable(first.variable), .turn(first.variable, direction: first.direction), target]
    }

    /// "1 step" or "k steps".
    static func count(_ steps: Int) -> String {
        steps == 1 ? "1 step" : "\(steps) steps"
    }

    /// The sentence of a variable, turn or target hint, written here from clarification 3; nil for any other hint.
    static func expectedSentence(_ hint: PrismHint) -> String? {
        switch hint {
        case .variable(.chamber(let chamber)):
            return "Work on chamber \(chamber + 1)."
        case .variable(.harmonic(let packet)):
            return "Work on packet \(packet + 1)'s harmonic."
        case .turn(.chamber(let chamber), let direction):
            return "Turn chamber \(chamber + 1) \(direction > 0 ? "forward" : "back") one step."
        case .turn(.harmonic(let packet), let direction):
            return "Turn packet \(packet + 1)'s harmonic dial \(direction > 0 ? "forward" : "back") one step."
        case .chamberTarget(let chamber, let dial, let steps):
            guard dial >= 0 && dial < pointerWords.count else { return nil }
            return "Set chamber \(chamber + 1)'s pointer to \(pointerWords[dial]) (\(count(steps)))."
        case .harmonicTarget(let packet, let harmonic, let steps):
            return "Set packet \(packet + 1) to harmonic \(harmonic) (\(count(steps)))."
        default:
            return nil
        }
    }

    /// The status sentence of `play`.
    static func sentence(_ play: PhasePrismPlay) -> String? {
        PrismGuideFeedback.sentence(for: play, level: play.level)
    }

    /// The hint at `ladder`, checked not to change the play and never to name a fixed chamber or a one-harmonic
    /// packet.
    static func hint(_ ladder: Int, _ play: PhasePrismPlay) -> PrismHint {
        let before: PrismPlayState = play.state
        let hint: PrismHint = PrismGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
        #expect(play.state == before, "a hint changes nothing")
        #expect(play.state.fingerprint == before.fingerprint)
        #expect(play.state.moves == before.moves)
        let level: PhasePrismLevel = play.level
        var named: PrismVariable? = nil
        switch hint {
        case .variable(let variable): named = variable
        case .turn(let variable, _): named = variable
        case .chamberTarget(let chamber, _, _): named = .chamber(chamber)
        case .harmonicTarget(let packet, _, _): named = .harmonic(packet: packet)
        default: break
        }
        switch named {
        case .chamber(let chamber)?:
            let inside: Bool = chamber >= 0 && chamber < level.chambers.count
            #expect(inside && level.chambers[chamber].adjustable,
                    "\(level.id): the hint names fixed chamber \(chamber)")
        case .harmonic(let packet)?:
            let inside: Bool = packet >= 0 && packet < level.packets.count
            #expect(inside && level.packets[packet].isAdjustable,
                    "\(level.id): the hint names the locked harmonic of packet \(packet)")
        case nil:
            break
        }
        return hint
    }

    /// The sentence of `hint`.
    static func text(_ hint: PrismHint) -> String {
        PrismGuideFeedback.hintSentence(hint)
    }

    /// Counterexample 1 of R03-G08-01: two packets from lane 0 on one harmonic through one chamber, beads on lanes 0
    /// and 1 of layer 1; no setting solves it, and it is marked `certifiedImpossible` (a commit reports impossible).
    static func impossibleLevel() throws -> PhasePrismLevel {
        let packets: [PrismPacket] = [
            PrismPacket(source: 0, harmonic: 1, allowed: [1], beads: [PrismFacet(layer: 1, lane: 0)]),
            PrismPacket(source: 0, harmonic: 1, allowed: [1], beads: [PrismFacet(layer: 1, lane: 1)]),
        ]
        let chamber: PrismChamber = PrismChamber(lane: 0, layer: 1, arm: 1, phase: 0, adjustable: true)
        return try PhasePrismLevel(id: "r03-g08-cx-one-harmonic", lanes: 2, layers: 1, chambers: [chamber],
                                   packets: packets, traps: [], budget: 6, certifiedImpossible: true)
    }

    // MARK: Ring shortfalls (clarification 2, FR-R03G0807-009)

    @Test func ringShortfallsFollowTheReadoutOnEveryLevel() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var checked: Int = 0
        for entry in curriculum.entries {
            let level: PhasePrismLevel = entry.level
            let settings: [PrismSetting] = [level.startSetting, entry.target]
            for setting in settings {
                let judgement: PrismJudgement = PhasePrismCrystal.judge(level, setting)
                var ring: Int = 0
                var anyShort: Bool = false
                for packet in 0..<level.packets.count {
                    let light: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: packet)
                    for bead in level.packets[packet].beads {
                        let full: Int = light.denominator(layer: bead.layer)
                        let lit: Int = light.numerator(layer: bead.layer, lane: bead.lane)
                        let expected: Int = full - lit
                        let shortfall: Int? = PrismRingShortfall.shortfall(ring: ring, level: level, setting: setting)
                        #expect(shortfall == expected, "\(level.id) ring \(ring)")
                        #expect((shortfall == 0) == light.isFull(layer: bead.layer, lane: bead.lane),
                                "\(level.id) ring \(ring): 0 exactly when full")
                        #expect(expected >= 0 && expected <= full)
                        if expected > 0 { anyShort = true }
                        if case .beadDim(let p, let k, let l, let n, let d) = judgement, p == packet, k == bead.layer,
                           l == bead.lane {
                            #expect(shortfall == d - n && d - n > 0, "\(level.id) the dim ring's shortfall")
                        }
                        ring += 1
                        checked += 1
                    }
                }
                if case .beadDim = judgement { #expect(anyShort, "\(level.id): a dim bead leaves a ring short") }
                if judgement == .solved { #expect(!anyShort, "\(level.id): a solved setting fills every ring") }
                #expect(PrismRingShortfall.shortfall(ring: -1, level: level, setting: setting) == nil)
                #expect(PrismRingShortfall.shortfall(ring: ring, level: level, setting: setting) == nil)
            }
            #expect(PhasePrismCrystal.judge(level, entry.target) == .solved, "\(level.id) target solves")
        }
        #expect(checked > 400)
        // The VoiceOver example: pp-001 at its catalog contrast (dial 3) is short by 8 of 16; pp-021's start by 32
        // of 64.
        let first: PhasePrismLevel = try Self.entry("pp-001").level
        let contrast: PrismSetting = PrismSetting(phases: [3], harmonics: [1])
        #expect(PrismRingShortfall.shortfall(ring: 0, level: first, setting: contrast) == 8)
        #expect(PrismRingShortfall.shortfall(ring: 0, level: first, setting: PrismSetting(phases: [2], harmonics: [1]))
                == 0)
        let trapped: PhasePrismLevel = try Self.entry("pp-021").level
        #expect(PrismRingShortfall.shortfall(ring: 0, level: trapped, setting: trapped.startSetting) == 32)
    }

    // MARK: Status sentences (SC-R03G0807-003, FR-R03G0807-005)

    @Test func everyStateHasItsSentence() throws {
        var kinds: Set<String> = []
        // Bead dim (US3 scenario 1): pp-001 at its catalog contrast, one turn of chamber 1 past the target.
        let firstEntry: PrismCurriculumEntry = try Self.entry("pp-001")
        let first: PhasePrismLevel = firstEntry.level
        let contrast: PrismContrast = try #require(firstEntry.contrast, "pp-001 has a catalog contrast")
        let dim: PrismJudgement = .beadDim(packet: 0, layer: 2, lane: 0, numerator: 8, denominator: 16)
        #expect(contrast.move == PrismMove(variable: .chamber(0), direction: 1))
        #expect(contrast.reason == dim, "pp-001's contrast is beadDim:0,2,0,8/16")
        var past: PhasePrismPlay = PhasePrismPlay(level: first)
        var tick: Int = Self.playMoves(firstEntry.moves, on: &past, from: 1)
        Self.apply(Self.turn(contrast.move.variable, contrast.move.direction, tick: tick), to: &past)
        #expect(past.state.setting == PrismSetting(phases: [3], harmonics: [1]))
        #expect(Self.sentence(past) == nil, "an open play with moves left has no sentence")
        Self.apply(.commit(tick: tick + 1), to: &past)
        #expect(past.state.outcome == .failedCommit(dim))
        let dimText: String = "Packet 1's bead at layer 2, lane 0 gets 8 of 16: it needs full light."
        #expect(Self.sentence(past) == dimText)
        if Self.sentence(past) == dimText { kinds.insert("beadDim") }
        // A failed check followed by a turn returns to open: the sentence is cleared.
        Self.apply(.phase(chamber: 0, direction: -1, tick: tick + 2), to: &past)
        #expect(past.state.outcome == .open)
        #expect(Self.sentence(past) == nil, "a turn after a failed check clears the sentence")

        // Trap lit: pp-021 with chamber 2 turned back lights its trap at layer 2, lane 1 with all of its light.
        let trapped: PhasePrismLevel = try Self.entry("pp-021").level
        #expect(trapped.traps == [PrismFacet(layer: 2, lane: 1)])
        var lit: PhasePrismPlay = PhasePrismPlay(level: trapped)
        Self.apply(.phase(chamber: 1, direction: -1, tick: 1), to: &lit)
        Self.apply(.commit(tick: 2), to: &lit)
        #expect(lit.state.outcome == .failedCommit(.trapLit(trap: 0, packet: 0, numerator: 16, denominator: 16)))
        let trapText: String = "Packet 1 lights the trap at layer 2, lane 1 with 16 of 16: it must stay dark."
        #expect(Self.sentence(lit) == trapText)
        if Self.sentence(lit) == trapText { kinds.insert("trapLit") }

        // Trap lit by the second packet: pp-081 at its target with chamber 6 turned once more lights its trap index 4
        // (layer 6, lane 2) from packet 2 with 1024 of 4096.
        let wideEntry: PrismCurriculumEntry = try Self.entry("pp-081")
        let wide: PhasePrismLevel = wideEntry.level
        var second: PhasePrismPlay = PhasePrismPlay(level: wide)
        tick = Self.playMoves(wideEntry.moves, on: &second, from: 1)
        Self.apply(.phase(chamber: 5, direction: 1, tick: tick), to: &second)
        Self.apply(.commit(tick: tick + 1), to: &second)
        let wideJudgement: PrismJudgement = .trapLit(trap: 4, packet: 1, numerator: 1_024, denominator: 4_096)
        #expect(second.state.outcome == .failedCommit(wideJudgement))
        #expect(wide.traps.count > 4 && wide.traps[4] == PrismFacet(layer: 6, lane: 2))
        #expect(Self.sentence(second) == "Packet 2 lights the trap at layer 6, lane 2 with 1024 of 4096: it must "
                + "stay dark.")

        // Solved: the witness and a commit.
        var solved: PhasePrismPlay = PhasePrismPlay(level: first)
        tick = Self.playMoves(firstEntry.moves, on: &solved, from: 1)
        #expect(Self.sentence(solved) == nil, "an unchecked solving setting has no sentence yet")
        Self.apply(.commit(tick: tick), to: &solved)
        #expect(solved.state.outcome == .solved)
        #expect(Self.sentence(solved) == Self.solvedText)
        if Self.sentence(solved) == Self.solvedText { kinds.insert("solved") }

        // Out of moves: every move spent turning chamber 1 back and forth (ending one turn back); the shared text
        // before and after a failed check (it takes precedence over the judgement sentence).
        let spentStart: (PhasePrismPlay, Int) = Self.spending(first, chamber: 0, first: -1, moves: first.budget)
        var spent: PhasePrismPlay = spentStart.0
        #expect(spent.state.moves == first.budget && spent.state.outcome == .open)
        #expect(PrismGuideFeedback.isOutOfMoves(spent))
        #expect(Self.sentence(spent) == Self.outOfMovesText)
        Self.apply(.commit(tick: spentStart.1), to: &spent)
        if case .failedCommit = spent.state.outcome {} else { Issue.record("the spent commit is \(spent.state) ") }
        #expect(PrismGuideFeedback.isOutOfMoves(spent))
        #expect(Self.sentence(spent) == Self.outOfMovesText)
        if Self.sentence(spent) == Self.outOfMovesText { kinds.insert("outOfMoves") }
        #expect(!PrismGuideFeedback.isOutOfMoves(PhasePrismPlay(level: first)))
        #expect(!PrismGuideFeedback.isOutOfMoves(solved), "a solved play has ended")

        // Impossible: a certified level reports impossible on any commit.
        let marked: PhasePrismLevel = try Self.impossibleLevel()
        var impossible: PhasePrismPlay = PhasePrismPlay(level: marked)
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.outcome == .impossible)
        #expect(Self.sentence(impossible) == Self.impossibleText)
        if Self.sentence(impossible) == Self.impossibleText { kinds.insert("impossible") }
        #expect(!PrismGuideFeedback.isOutOfMoves(impossible))

        #expect(kinds.count == 5, "5 of 5 status kinds: \(kinds.sorted())")
        #expect(Self.sentence(PhasePrismPlay(level: first)) == nil, "a fresh play gives no sentence")
        #expect(PrismGuideFeedback.outOfMovesSentence == GuideSentences.outOfMoves)
        #expect(PrismGuideFeedback.outOfMovesSentence == Self.outOfMovesText)
        #expect(PrismGuideFeedback.nothingToAcknowledge == GuideSentences.nothingToAcknowledge)
    }

    /// The dim-bead and lit-trap sentences on every curriculum level's start follow the D5 table written here from
    /// the judgement and the level's facets.
    @Test func judgementSentencesFollowTheTableOnEveryStart() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        var matched: Int = 0
        for entry in curriculum.entries {
            let level: PhasePrismLevel = entry.level
            var play: PhasePrismPlay = PhasePrismPlay(level: level)
            Self.apply(.commit(tick: 1), to: &play)
            let expected: String
            switch play.state.outcome {
            case .failedCommit(.beadDim(let p, let k, let l, let n, let d)):
                expected = "Packet \(p + 1)'s bead at layer \(k), lane \(l) gets \(n) of \(d): it needs full light."
            case .failedCommit(.trapLit(let t, let p, let n, let d)):
                let facet: PrismFacet = level.traps[t]
                expected = "Packet \(p + 1) lights the trap at layer \(facet.layer), lane \(facet.lane) with \(n) of "
                    + "\(d): it must stay dark."
            default:
                Issue.record("\(level.id): the start commit gave \(play.state.outcome)")
                continue
            }
            #expect(Self.sentence(play) == expected, "\(level.id)")
            if Self.sentence(play) == expected { matched += 1 }
        }
        #expect(matched == 100)
    }

    // MARK: Hint levels (US3 scenario 4, FR-R03G0807-006)

    /// Checks hint levels −1 … 4 of `play` against the witness solved from its current setting; returns the
    /// level-1, 2 and 3 sentences.
    @discardableResult
    static func checkHintLevels(_ play: PhasePrismPlay, name: String) throws -> [String] {
        let expected: [PrismHint] = try Self.expectedHints(try Self.witness(play))
        #expect(Self.hint(0, play) == .none, "\(name) level 0 shows nothing")
        #expect(Self.hint(-1, play) == .none, "\(name) level -1 shows nothing")
        #expect(Self.text(.none) == "")
        var sentences: [String] = []
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, play)
            #expect(hint == expected[ladder - 1], "\(name) level \(ladder) is \(hint)")
            let sentence: String = Self.text(hint)
            #expect(sentence == Self.expectedSentence(expected[ladder - 1]), "\(name) level \(ladder)")
            sentences.append(sentence)
        }
        #expect(Self.hint(4, play) == expected[2], "\(name): a ladder above 3 is level 3")
        return sentences
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentSetting() throws {
        // pp-001: one forward turn of chamber 1 to dial 2 (down).
        let first: PrismCurriculumEntry = try Self.entry("pp-001")
        let firstPlay: PhasePrismPlay = PhasePrismPlay(level: first.level)
        let firstTexts: [String] = try Self.checkHintLevels(firstPlay, name: "pp-001 start")
        #expect(firstTexts == ["Work on chamber 1.", "Turn chamber 1 forward one step.",
                               "Set chamber 1's pointer to down (1 step)."])

        // pp-021: chamber 1 turned twice forward, from up to down.
        let trapped: PrismCurriculumEntry = try Self.entry("pp-021")
        let trappedTexts: [String] = try Self.checkHintLevels(PhasePrismPlay(level: trapped.level),
                                                              name: "pp-021 start")
        #expect(trappedTexts == ["Work on chamber 1.", "Turn chamber 1 forward one step.",
                                 "Set chamber 1's pointer to down (2 steps)."])

        // pp-002 after its first turn: chamber 2 turned back from left to down.
        let back: PrismCurriculumEntry = try Self.entry("pp-002")
        var backPlay: PhasePrismPlay = PhasePrismPlay(level: back.level)
        Self.apply(.phase(chamber: 0, direction: 1, tick: 1), to: &backPlay)
        let backTexts: [String] = try Self.checkHintLevels(backPlay, name: "pp-002 after one turn")
        #expect(backTexts == ["Work on chamber 2.", "Turn chamber 2 back one step.",
                              "Set chamber 2's pointer to down (1 step)."])

        // pp-041 (packet 1 on harmonics 1 and 3): the harmonic first, then chamber 2 from left to up.
        let harmonic: PrismCurriculumEntry = try Self.entry("pp-041")
        var harmonicPlay: PhasePrismPlay = PhasePrismPlay(level: harmonic.level)
        let harmonicTexts: [String] = try Self.checkHintLevels(harmonicPlay, name: "pp-041 start")
        #expect(harmonicTexts == ["Work on packet 1's harmonic.", "Turn packet 1's harmonic dial forward one step.",
                                  "Set packet 1 to harmonic 3 (1 step)."])
        Self.apply(.harmonic(packet: 0, direction: 1, tick: 1), to: &harmonicPlay)
        let oneTurn: [String] = try Self.checkHintLevels(harmonicPlay, name: "pp-041 after one turn")
        #expect(oneTurn == ["Work on chamber 2.", "Turn chamber 2 forward one step.",
                            "Set chamber 2's pointer to up (1 step)."])
        #expect(try Self.witness(harmonicPlay).moveCount == harmonic.moveCount - 1, "one turn closer")

        // pp-081 (packet 1 on harmonics 1, 2 and 4, starting at 4): the harmonic dial back one entry to 2.
        let wide: PrismCurriculumEntry = try Self.entry("pp-081")
        let wideTexts: [String] = try Self.checkHintLevels(PhasePrismPlay(level: wide.level), name: "pp-081 start")
        #expect(wideTexts == ["Work on packet 1's harmonic.", "Turn packet 1's harmonic dial back one step.",
                              "Set packet 1 to harmonic 2 (1 step)."])

        // A failed check keeps the setting, so the hint is the one from the start.
        var failed: PhasePrismPlay = PhasePrismPlay(level: first.level)
        Self.apply(.commit(tick: 1), to: &failed)
        if case .failedCommit = failed.state.outcome {} else { Issue.record("pp-001 start commit: \(failed.state)") }
        let failedTexts: [String] = try Self.checkHintLevels(failed, name: "pp-001 failed check")
        #expect(failedTexts == firstTexts)
    }

    // MARK: Hints on all 100 levels (SC-R03G0807-004)

    @Test func levelTwoHintsSolveEveryCatalogLevel() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        var targetsMatched: Int = 0
        for entry in curriculum.entries {
            let level: PhasePrismLevel = entry.level
            var play: PhasePrismPlay = PhasePrismPlay(level: level)
            // At the start: the level-3 hint is the witness target of its variable, and the witness is the catalog's.
            let witness: PrismWitness = try Self.witness(play)
            #expect(witness.target == entry.target, "\(level.id): the witness solves at the catalog target")
            #expect(witness.moves == entry.moves, "\(level.id): the witness turns are the catalog's")
            let expected: [PrismHint] = try Self.expectedHints(witness)
            let third: PrismHint = Self.hint(3, play)
            var targetMatches: Bool = false
            switch third {
            case .chamberTarget(let chamber, let dial, let steps):
                targetMatches = third == expected[2] && dial == witness.target.phases[chamber] && steps >= 1
            case .harmonicTarget(let packet, let harmonic, let steps):
                targetMatches = third == expected[2] && harmonic == witness.target.harmonics[packet] && steps >= 1
            default:
                targetMatches = false
            }
            if targetMatches {
                targetsMatched += 1
            } else {
                Issue.record("\(level.id) level 3: \(third), expected \(expected[2])")
            }
            #expect(Self.text(third) == Self.expectedSentence(expected[2]), "\(level.id) level 3")
            // Follow the level-2 hint, asking again after every turn, until it says the crystal is ready.
            var tick: Int = 0
            var committed: Bool = false
            following: for _ in 0...level.budget {
                let hint: PrismHint = Self.hint(2, play)
                switch hint {
                case .turn(let variable, let direction):
                    tick += 1
                    if case .failure(let rejected) = play.apply(Self.turn(variable, direction, tick: tick)) {
                        Issue.record("\(level.id): hinted turn \(variable) \(direction) refused: \(rejected)")
                        break following
                    }
                case .ready:
                    #expect(Self.text(hint) == Self.readyText)
                    tick += 1
                    _ = play.apply(.commit(tick: tick))
                    committed = true
                    break following
                default:
                    Issue.record("\(level.id): unexpected hint \(hint) \(Self.text(hint))")
                    break following
                }
            }
            #expect(committed, "\(level.id) reached the ready hint")
            #expect(play.state.outcome == .solved, "\(level.id) solved by the hints")
            #expect(play.state.moves <= level.budget, "\(level.id) within budget")
            #expect(play.state.moves == witness.moveCount, "\(level.id) in the witness's turn count")
            if play.state.outcome == .solved && play.state.moves <= level.budget { solvedCount += 1 }
        }
        print("PROBE hint-solves \(solvedCount)/\(curriculum.entries.count)")
        print("PROBE hint-targets \(targetsMatched)/\(curriculum.entries.count)")
        #expect(solvedCount == 100)
        #expect(targetsMatched == 100)
    }

    // MARK: Special hints (US3 scenarios 5, 6; FR-R03G0807-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: PrismCurriculumEntry = try Self.entry("pp-001")
        let level: PhasePrismLevel = first.level
        // Ready: the setting already solves (US3 scenario 5).
        var ready: PhasePrismPlay = PhasePrismPlay(level: level)
        let tick: Int = Self.playMoves(first.moves, on: &ready, from: 1)
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, ready)
            #expect(hint == .ready, "ready at level \(ladder)")
            #expect(Self.text(hint) == Self.readyText)
        }
        // Solved: the hint names the end with its sentence.
        Self.apply(.commit(tick: tick), to: &ready)
        #expect(ready.state.outcome == .solved)
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, ready)
            #expect(hint == .solved, "solved at level \(ladder)")
            #expect(Self.text(hint) == Self.solvedHintText)
        }
        // Not enough moves: no move left and the answer two turns away (US3 scenario 6), also after a failed check.
        let spentStart: (PhasePrismPlay, Int) = Self.spending(level, chamber: 0, first: -1, moves: level.budget)
        var spent: PhasePrismPlay = spentStart.0
        #expect(spent.state.outcome == .open)
        #expect(spent.state.moves == level.budget)
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, spent)
            #expect(hint == .notEnoughMoves, "not enough moves at level \(ladder)")
            #expect(Self.text(hint) == Self.notEnoughText)
        }
        Self.apply(.commit(tick: spentStart.1), to: &spent)
        #expect(Self.hint(1, spent) == .notEnoughMoves, "a failed check with no move left")
        // Both sides of the bound on pp-021 (3 witness turns from its start): turning chamber 1 back and forth
        // spends moves in pairs and keeps the start setting.
        let trapped: PhasePrismLevel = try Self.entry("pp-021").level
        var sawShort: Bool = false
        var sawEnough: Bool = false
        var pairs: Int = 0
        while 2 * pairs <= trapped.budget {
            let play: PhasePrismPlay = Self.spending(trapped, chamber: 0, first: -1, moves: 2 * pairs).0
            #expect(play.state.setting == trapped.startSetting)
            let left: Int = trapped.budget - play.state.moves
            let hint: PrismHint = Self.hint(3, play)
            if left < 3 {
                sawShort = true
                #expect(hint == .notEnoughMoves, "\(left) moves left for 3")
            } else {
                sawEnough = true
                #expect(hint == .chamberTarget(chamber: 0, dial: 2, steps: 2), "\(left) moves left for 3")
            }
            pairs += 1
        }
        #expect(sawShort && sawEnough, "both sides of the bound were reached")
        // Unsolvable: counterexample 1 has no solving setting (the solver ignores the certificate flag), and its
        // commit reports impossible, after which the hint names the end.
        let marked: PhasePrismLevel = try Self.impossibleLevel()
        var impossible: PhasePrismPlay = PhasePrismPlay(level: marked)
        let result: PrismSolverResult = try PhasePrismSolver.solve(marked)
        guard case .unsolvable = result else {
            Issue.record("counterexample 1 is \(result)")
            return
        }
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, impossible)
            #expect(hint == .unsolvable, "no answer at level \(ladder)")
            #expect(Self.text(hint) == Self.impossibleText)
        }
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.outcome == .impossible)
        let impossibleHint: PrismHint = Self.hint(2, impossible)
        #expect(impossibleHint == .impossible)
        #expect(Self.text(impossibleHint) == Self.impossibleText)
        // Undecided (the solver's budget ran out): the value's sentence.
        #expect(Self.text(.undecided) == Self.undecidedText)
    }

    @Test func hintTextsOfTheContract() {
        let cases: [(PrismHint, String)] = [
            (.variable(.chamber(2)), "Work on chamber 3."),
            (.variable(.chamber(0)), "Work on chamber 1."),
            (.variable(.harmonic(packet: 1)), "Work on packet 2's harmonic."),
            (.turn(.chamber(2), direction: 1), "Turn chamber 3 forward one step."),
            (.turn(.chamber(2), direction: -1), "Turn chamber 3 back one step."),
            (.turn(.harmonic(packet: 1), direction: 1), "Turn packet 2's harmonic dial forward one step."),
            (.turn(.harmonic(packet: 1), direction: -1), "Turn packet 2's harmonic dial back one step."),
            (.chamberTarget(chamber: 2, dial: 1, steps: 2), "Set chamber 3's pointer to right (2 steps)."),
            (.chamberTarget(chamber: 0, dial: 0, steps: 1), "Set chamber 1's pointer to up (1 step)."),
            (.chamberTarget(chamber: 0, dial: 3, steps: 1), "Set chamber 1's pointer to left (1 step)."),
            (.harmonicTarget(packet: 1, harmonic: 4, steps: 1), "Set packet 2 to harmonic 4 (1 step)."),
            (.harmonicTarget(packet: 0, harmonic: 2, steps: 2), "Set packet 1 to harmonic 2 (2 steps)."),
            (.ready, Self.readyText),
            (.notEnoughMoves, Self.notEnoughText),
            (.undecided, Self.undecidedText),
            (.unsolvable, Self.impossibleText),
            (.solved, Self.solvedHintText),
            (.impossible, Self.impossibleText),
            (.none, ""),
        ]
        for (hint, text) in cases {
            #expect(Self.text(hint) == text, "\(hint)")
            if let written = Self.expectedSentence(hint) { #expect(written == text, "the test's own words \(hint)") }
        }
        #expect(Self.notEnoughText == GuideSentences.notEnoughMoves)
        #expect(Self.undecidedText == GuideSentences.noAnswerInTime)
    }
}
