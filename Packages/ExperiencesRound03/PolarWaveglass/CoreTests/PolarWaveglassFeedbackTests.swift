// PolarWaveglassFeedbackTests — feature R03-G09-07 T-R03G0907-012 (agent C) (FR-R03G0907-005 … 007;
// SC-R03G0907-003, 004; US3 scenarios 1 … 6; clarifications 2 and 3; edge cases "Hint on a solved or impossible
// play", "Hint past the solver budget", "Unsolvable", "A hint on a fixed dial", "A failed check after which the player
// steps a dial"; research D5, D6, D11; contracts/guide.md §PolarWaveglassCore; analyze amendments A2 and A3). The
// guide feedback of Polar Waveglass:
// - one sentence per state from real plays (gates, shards and lenses from 1, spokes from 0, radii exact integers):
//   pw-001 at its catalog contrast (`gateMissed:0`, "No crest reaches gate 1 at spoke 0: move a crest onto it."),
//   pw-002 at its contrast (`crestOutsideWindow:0,144`), pw-022 at its contrast (`shardCrossed:0,16,22`), a stray
//   crest (the first `strayCrest` judgement of a fixed scan: the levels in curriculum order, single puzzle steps from
//   each catalog target in control order, analyze A2), solved, out of moves (the shared text, taking precedence over
//   a failed check), impossible (a level built with the public `PolarWaveglassLevel` initialisers whose gate windows
//   no crest can meet, certified `.unsolvable` by the solver, analyze A3); an open play with moves left gives nil,
//   also after a failed check is followed by a step; the start commit of every level follows the D5 table;
// - hint levels 1 … 3 on pw-001, pw-002, pw-021, pw-041 (also after its first step) and pw-081 name the witness's
//   first-step variable, that step (forward or back) and that variable's target with the witness's count of steps
//   of it, in the words of clarification 3 (a twist in degrees, "(1 step)" for one), with pinned sentences derived
//   from the catalog witnesses;
// - on all 100 levels from their start the level-3 hint equals the witness target of its variable (`PROBE
//   hint-targets 100/100`), and making the level-2 hint's step and asking again, repeatedly, then checking at the
//   ready hint, solves the level within its budget in exactly the witness's step count (SC-004, `PROBE hint-solves
//   100/100`);
// - the ready, not-enough-moves (both sides of the bound on pw-001), solved, impossible, undecided (a solver budget
//   of 1) and unsolvable sentences;
// - a hint never names a fixed dial and never changes the play, its fingerprint or its move count;
// - `degrees(0)` = "0°", `degrees(1)` = "15°", `degrees(23)` = "345°".
// Mirrors Phase Prism's R03-G08-07 feedback tests. Explicit types, plain loops; one bounded solve per hint; no clock,
// no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    typealias Move = PolarWaveglassPuzzle.Move

    static let solvedText: String = "Every gate holds a crest and every shard is clear: the iris blooms."
    static let outOfMovesText: String = "Out of moves \u{2014} undo or restart to keep playing"
    static let impossibleText: String = "No setting solves this iris."
    static let readyText: String = "The iris would bloom: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."
    static let solvedHintText: String = "The iris blooms."

    /// The twist of lens 0.
    static let twist0: PolarVariable = PolarVariable(lens: 0, dial: .twist)

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = Result {
        () throws(PolarCurriculumError) in
        try PolarCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> PolarCurriculumEntry {
        let curriculum: PolarCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    // MARK: Helpers

    /// The play action of one step of `variable` by `direction` at `tick`.
    static func step(_ variable: PolarVariable, _ direction: Int, tick: Int) -> PolarWaveglassAction {
        .step(control: variable.controlID, direction: direction, tick: tick)
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: PolarWaveglassAction, to play: inout PolarWaveglassPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// Plays `moves` from tick `tick` on; returns the next free tick.
    @discardableResult
    static func playMoves(_ moves: [Move], on play: inout PolarWaveglassPlay, from tick: Int) -> Int {
        var next: Int = tick
        for move in moves {
            apply(step(move.variable, move.direction, tick: next), to: &play)
            next += 1
        }
        return next
    }

    /// A play of `level` with `moves` moves spent stepping `variable` alternately by `first` and −`first`; returns
    /// the play and the next free tick.
    static func spending(_ level: PolarWaveglassLevel, _ variable: PolarVariable, first: Int,
                         moves: Int) -> (PolarWaveglassPlay, Int) {
        var play: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
        var tick: Int = 1
        while tick <= moves {
            apply(step(variable, tick % 2 == 1 ? first : -first, tick: tick), to: &play)
            tick += 1
        }
        return (play, moves + 1)
    }

    /// The witness the solver finds from the play's current setting.
    static func witness(_ play: PolarWaveglassPlay) throws -> PolarWitness {
        let result: PolarSolverResult = try PolarWaveglassSolver.solve(play.level, start: play.setting)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// The value of `variable` in `setting` (a petal count, an amplitude or a twist 0 … 23); nil for a lens outside
    /// the setting.
    static func value(of variable: PolarVariable, in setting: PolarSetting) -> Int? {
        let values: [Int]
        switch variable.dial {
        case .petals: values = setting.petals
        case .amplitude: values = setting.amplitudes
        case .twist: values = setting.twists
        }
        guard variable.lens >= 0 && variable.lens < values.count else { return nil }
        return values[variable.lens]
    }

    /// The three hints a witness gives (clarification 3): its first step's variable, that step, and that variable's
    /// target value with the number of the witness's steps of that variable.
    static func expectedHints(_ witness: PolarWitness) throws -> [PolarHint] {
        let first: Move = try #require(witness.moves.first, "a witness of an unsolved iris has a step")
        var steps: Int = 0
        for move in witness.moves where move.variable == first.variable { steps += 1 }
        let target: Int = try #require(value(of: first.variable, in: witness.target), "the target names the dial")
        return [.variable(first.variable), .step(first.variable, direction: first.direction),
                .target(first.variable, value: target, steps: steps)]
    }

    /// The dial word of clarification 3.
    static func dialWord(_ dial: PolarDial) -> String {
        switch dial {
        case .petals: return "petals"
        case .amplitude: return "amplitude"
        case .twist: return "twist"
        }
    }

    /// The target word: a twist t as 15 · t degrees, a petal count or amplitude as its number.
    static func valueWord(_ variable: PolarVariable, _ value: Int) -> String {
        variable.dial == .twist ? "\(15 * value)°" : "\(value)"
    }

    /// "1 step" or "k steps".
    static func count(_ steps: Int) -> String {
        steps == 1 ? "1 step" : "\(steps) steps"
    }

    /// The sentence of a variable, step or target hint, written here from clarification 3; nil for any other hint.
    static func expectedSentence(_ hint: PolarHint) -> String? {
        switch hint {
        case .variable(let variable):
            return "Work on lens \(variable.lens + 1)'s \(dialWord(variable.dial))."
        case .step(let variable, let direction):
            let way: String = direction > 0 ? "forward" : "back"
            return "Turn lens \(variable.lens + 1)'s \(dialWord(variable.dial)) \(way) one step."
        case .target(let variable, let value, let steps):
            return "Set lens \(variable.lens + 1)'s \(dialWord(variable.dial)) to \(valueWord(variable, value)) "
                + "(\(count(steps)))."
        default:
            return nil
        }
    }

    /// The status sentence of a judgement on `level`, written here from the D5 table.
    static func expectedStatus(_ judgement: PolarJudgement, level: PolarWaveglassLevel) -> String? {
        switch judgement {
        case .solved:
            return solvedText
        case .impossible:
            return impossibleText
        case .gateMissed(let gate):
            guard gate >= 0 && gate < level.gates.count else { return nil }
            return "No crest reaches gate \(gate + 1) at spoke \(level.gates[gate].spoke): move a crest onto it."
        case .crestOutsideWindow(let gate, let radius):
            guard gate >= 0 && gate < level.gates.count else { return nil }
            let window: PolarWaveglassLevel.Gate = level.gates[gate]
            return "The crest at gate \(gate + 1) has radius \(radius), outside \(window.lo) to \(window.hi)."
        case .strayCrest(let spoke, let radius):
            return "A stray crest at spoke \(spoke), radius \(radius): every crest needs a gate."
        case .shardCrossed(let shard, let low, let high):
            return "The rim crosses shard \(shard + 1) from \(low) to \(high): it must pass clear."
        }
    }

    /// The status sentence of `play`.
    static func sentence(_ play: PolarWaveglassPlay) -> String? {
        PolarGuideFeedback.sentence(for: play)
    }

    /// The hint at `ladder`, checked not to change the play and never to name a fixed dial.
    static func hint(_ ladder: Int, _ play: PolarWaveglassPlay) -> PolarHint {
        let before: PolarWaveglassPlay = play
        let hint: PolarHint = PolarGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
        #expect(play == before, "a hint changes nothing")
        #expect(play.fingerprint == before.fingerprint)
        #expect(play.moves == before.moves)
        var named: PolarVariable? = nil
        switch hint {
        case .variable(let variable): named = variable
        case .step(let variable, _): named = variable
        case .target(let variable, _, _): named = variable
        default: break
        }
        if let named {
            #expect(PolarWaveglassRim.variables(play.level).contains(named),
                    "\(play.level.id): the hint names the fixed dial \(named.controlID)")
        }
        return hint
    }

    /// The sentence of `hint`.
    static func text(_ hint: PolarHint) -> String {
        PolarGuideFeedback.hintSentence(hint)
    }

    /// The play of `entry` at its catalog contrast: the witness, the contrast step, then a check.
    static func contrastPlay(_ entry: PolarCurriculumEntry) throws -> PolarWaveglassPlay {
        let contrast: PolarContrast = try #require(entry.contrast, "\(entry.level.id) has a catalog contrast")
        var play: PolarWaveglassPlay = PolarWaveglassPlay(level: entry.level)
        let tick: Int = playMoves(entry.moves, on: &play, from: 1)
        apply(step(contrast.move.variable, contrast.move.direction, tick: tick), to: &play)
        #expect(sentence(play) == nil, "\(entry.level.id): an open play with moves left has no sentence")
        apply(.commit(tick: tick + 1), to: &play)
        #expect(play.outcome == .failedCommit(contrast.reason), "\(entry.level.id) fails with its contrast")
        return play
    }

    /// A stray crest found by the scan of analyze A2.
    struct StrayCase {
        let entry: PolarCurriculumEntry
        let move: Move
        let judgement: PolarJudgement
    }

    /// The first `strayCrest` judgement scanning the levels in curriculum order and, from each catalog target, the
    /// single puzzle steps in control order (`PolarWaveglassPuzzle.moves(in:)`: the adjustable dials lens by lens,
    /// +1 then −1); nil when there is none.
    static func firstStray(_ curriculum: PolarCurriculum) -> StrayCase? {
        for entry in curriculum.entries {
            let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: entry.level)
            for move in puzzle.moves(in: entry.target) {
                guard let next = puzzle.apply(move, to: entry.target) else { continue }
                let judgement: PolarJudgement = PolarWaveglassRim.judge(entry.level, next)
                if case .strayCrest = judgement { return StrayCase(entry: entry, move: move, judgement: judgement) }
            }
        }
        return nil
    }

    /// A level whose gate windows no crest can meet: one lens of 2 petals (fixed) with amplitude 1 or 2 and a turning
    /// twist, gates at spokes 1 and 11 (a 2-petal rim has its crests 12 spokes apart or none), marked
    /// `certifiedImpossible` so a check reports impossible (analyze A3).
    static func impossibleLevel() throws -> PolarWaveglassLevel {
        let lens: PolarWaveglassLevel.Lens = PolarWaveglassLevel.Lens(petals: 2, allowedPetals: [2], amplitude: 1,
                                                                      allowedAmplitudes: [1, 2], twist: 0,
                                                                      twistAdjustable: true)
        let gates: [PolarWaveglassLevel.Gate] = [PolarWaveglassLevel.Gate(spoke: 1, lo: 90, hi: 94),
                                                 PolarWaveglassLevel.Gate(spoke: 11, lo: 68, hi: 72)]
        return try PolarWaveglassLevel(id: "r03-g09-07-cx-one-lens", base: 64, lenses: [lens], gates: gates,
                                       shards: [], budget: 6, certifiedImpossible: true)
    }

    // MARK: Status sentences (SC-R03G0907-003, FR-R03G0907-005)

    @Test func everyStateHasItsSentence() throws {
        var kinds: Set<String> = []
        // Gate missed (US3 scenario 1): pw-001 at its catalog contrast, one twist step past the target.
        let firstEntry: PolarCurriculumEntry = try Self.entry("pw-001")
        let first: PolarWaveglassLevel = firstEntry.level
        let missed: PolarContrast = PolarContrast(move: Move(variable: Self.twist0, direction: 1),
                                                  reason: .gateMissed(gate: 0))
        #expect(firstEntry.contrast == missed, "pw-001's contrast is gateMissed:0")
        var past: PolarWaveglassPlay = try Self.contrastPlay(firstEntry)
        let missedText: String = "No crest reaches gate 1 at spoke 0: move a crest onto it."
        #expect(Self.sentence(past) == missedText)
        if Self.sentence(past) == missedText { kinds.insert("gateMissed") }
        // A failed check followed by a step returns to open: the sentence is cleared.
        Self.apply(Self.step(Self.twist0, -1, tick: 100), to: &past)
        #expect(past.outcome == .open)
        #expect(Self.sentence(past) == nil, "a step after a failed check clears the sentence")

        // Crest outside the window (US3 scenario 2): pw-002 at its contrast, the amplitude one step past 3.
        let secondEntry: PolarCurriculumEntry = try Self.entry("pw-002")
        #expect(secondEntry.contrast?.reason == .crestOutsideWindow(gate: 0, radius: 144))
        let outside: PolarWaveglassPlay = try Self.contrastPlay(secondEntry)
        let outsideText: String = "The crest at gate 1 has radius 144, outside 126 to 130."
        #expect(Self.sentence(outside) == outsideText)
        if Self.sentence(outside) == outsideText { kinds.insert("crestOutsideWindow") }

        // Shard crossed (US3 scenario 2): pw-022 at its contrast, the deep amplitude.
        let shardEntry: PolarCurriculumEntry = try Self.entry("pw-022")
        #expect(shardEntry.contrast?.reason == .shardCrossed(shard: 0, low: 16, high: 22))
        let crossed: PolarWaveglassPlay = try Self.contrastPlay(shardEntry)
        let crossedText: String = "The rim crosses shard 1 from 16 to 22: it must pass clear."
        #expect(Self.sentence(crossed) == crossedText)
        if Self.sentence(crossed) == crossedText { kinds.insert("shardCrossed") }

        // Stray crest (analyze A2): the first of the fixed scan, reached by the witness and the scanned step.
        let curriculum: PolarCurriculum = try Self.loaded.get()
        let stray: StrayCase = try #require(Self.firstStray(curriculum), "the scan finds a stray crest")
        let strayLevel: PolarWaveglassLevel = stray.entry.level
        #expect(stray.entry.moveCount + 1 <= strayLevel.budget, "\(strayLevel.id): the stray step fits the budget")
        var strayPlay: PolarWaveglassPlay = PolarWaveglassPlay(level: strayLevel)
        let strayTick: Int = Self.playMoves(stray.entry.moves, on: &strayPlay, from: 1)
        Self.apply(Self.step(stray.move.variable, stray.move.direction, tick: strayTick), to: &strayPlay)
        Self.apply(.commit(tick: strayTick + 1), to: &strayPlay)
        #expect(strayPlay.outcome == .failedCommit(stray.judgement))
        let strayText: String? = Self.expectedStatus(stray.judgement, level: strayLevel)
        #expect(Self.sentence(strayPlay) == strayText, "\(strayLevel.id) \(stray.judgement.canonicalText)")
        // Pinned from the catalog (R03-G09-03): pw-025's target with the petal dial stepped back crests at spoke 1.
        #expect(strayLevel.id == "pw-025")
        #expect(stray.move == Move(variable: PolarVariable(lens: 0, dial: .petals), direction: -1))
        #expect(Self.sentence(strayPlay) == "A stray crest at spoke 1, radius 135: every crest needs a gate.")
        if case .strayCrest = stray.judgement, Self.sentence(strayPlay) == strayText { kinds.insert("strayCrest") }

        // Solved: the witness and a commit.
        var solved: PolarWaveglassPlay = PolarWaveglassPlay(level: first)
        let tick: Int = Self.playMoves(firstEntry.moves, on: &solved, from: 1)
        #expect(Self.sentence(solved) == nil, "an unchecked solving setting has no sentence yet")
        Self.apply(.commit(tick: tick), to: &solved)
        #expect(solved.outcome == .solved)
        #expect(Self.sentence(solved) == Self.solvedText)
        if Self.sentence(solved) == Self.solvedText { kinds.insert("solved") }

        // Out of moves: every move of pw-001 spent stepping the twist back and forth; the shared text before and
        // after a failed check (it takes precedence over the judgement sentence).
        let spentStart: (PolarWaveglassPlay, Int) = Self.spending(first, Self.twist0, first: -1, moves: first.budget)
        var spent: PolarWaveglassPlay = spentStart.0
        #expect(spent.moves == first.budget && spent.outcome == .open)
        #expect(PolarGuideFeedback.isOutOfMoves(spent))
        #expect(Self.sentence(spent) == Self.outOfMovesText)
        Self.apply(.commit(tick: spentStart.1), to: &spent)
        if case .failedCommit = spent.outcome {} else { Issue.record("the spent commit is \(spent.outcome)") }
        #expect(PolarGuideFeedback.isOutOfMoves(spent))
        #expect(Self.sentence(spent) == Self.outOfMovesText)
        if Self.sentence(spent) == Self.outOfMovesText { kinds.insert("outOfMoves") }
        #expect(!PolarGuideFeedback.isOutOfMoves(PolarWaveglassPlay(level: first)))
        #expect(!PolarGuideFeedback.isOutOfMoves(solved), "a solved play has ended")

        // Impossible: a level no setting solves, certified by the solver, reports impossible on a commit.
        let marked: PolarWaveglassLevel = try Self.impossibleLevel()
        let certified: PolarSolverResult = try PolarWaveglassSolver.solve(marked)
        if case .unsolvable = certified {} else { Issue.record("the impossible level solves to \(certified)") }
        var impossible: PolarWaveglassPlay = PolarWaveglassPlay(level: marked)
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.outcome == .impossible)
        #expect(Self.sentence(impossible) == Self.impossibleText)
        if Self.sentence(impossible) == Self.impossibleText { kinds.insert("impossible") }
        #expect(!PolarGuideFeedback.isOutOfMoves(impossible))

        #expect(kinds.count == 7, "7 of 7 status kinds: \(kinds.sorted())")
        #expect(Self.sentence(PolarWaveglassPlay(level: first)) == nil, "a fresh play gives no sentence")
        #expect(PolarGuideFeedback.outOfMovesSentence == GuideSentences.outOfMoves)
        #expect(PolarGuideFeedback.outOfMovesSentence == Self.outOfMovesText)
        #expect(PolarGuideFeedback.nothingToAcknowledge == GuideSentences.nothingToAcknowledge)
    }

    /// The sentence of every curriculum level's start commit follows the D5 table written here from the judgement
    /// and the level's gates.
    @Test func judgementSentencesFollowTheTableOnEveryStart() throws {
        let curriculum: PolarCurriculum = try Self.loaded.get()
        var matched: Int = 0
        for entry in curriculum.entries {
            let level: PolarWaveglassLevel = entry.level
            var play: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
            Self.apply(.commit(tick: 1), to: &play)
            let judgement: PolarJudgement
            switch play.outcome {
            case .failedCommit(let failed): judgement = failed
            case .solved: judgement = .solved
            case .impossible: judgement = .impossible
            case .open:
                Issue.record("\(level.id): the start commit left the play open")
                continue
            }
            let expected: String? = Self.expectedStatus(judgement, level: level)
            #expect(expected != nil && Self.sentence(play) == expected, "\(level.id) \(judgement.canonicalText)")
            if expected != nil && Self.sentence(play) == expected { matched += 1 }
        }
        #expect(matched == 100)
    }

    // MARK: Hint levels (US3 scenario 4, FR-R03G0907-006)

    /// Checks hint levels −1 … 4 of `play` against the witness solved from its current setting; returns the
    /// level-1, 2 and 3 sentences.
    @discardableResult
    static func checkHintLevels(_ play: PolarWaveglassPlay, name: String) throws -> [String] {
        let expected: [PolarHint] = try Self.expectedHints(try Self.witness(play))
        #expect(Self.hint(0, play) == .none, "\(name) level 0 shows nothing")
        #expect(Self.hint(-1, play) == .none, "\(name) level -1 shows nothing")
        #expect(Self.text(.none) == "")
        var sentences: [String] = []
        for ladder in 1...3 {
            let hint: PolarHint = Self.hint(ladder, play)
            #expect(hint == expected[ladder - 1], "\(name) level \(ladder) is \(hint)")
            let sentence: String = Self.text(hint)
            #expect(sentence == Self.expectedSentence(expected[ladder - 1]), "\(name) level \(ladder)")
            sentences.append(sentence)
        }
        #expect(Self.hint(4, play) == expected[2], "\(name): a ladder above 3 is level 3")
        return sentences
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentSetting() throws {
        // pw-001: two back steps of lens 1's twist, from 30° to 0°.
        let first: PolarCurriculumEntry = try Self.entry("pw-001")
        let firstTexts: [String] = try Self.checkHintLevels(PolarWaveglassPlay(level: first.level),
                                                            name: "pw-001 start")
        #expect(firstTexts == ["Work on lens 1's twist.", "Turn lens 1's twist back one step.",
                               "Set lens 1's twist to 0° (2 steps)."])

        // pw-002: two forward steps of lens 1's amplitude, from 1 to 3.
        let second: PolarCurriculumEntry = try Self.entry("pw-002")
        let secondTexts: [String] = try Self.checkHintLevels(PolarWaveglassPlay(level: second.level),
                                                             name: "pw-002 start")
        #expect(secondTexts == ["Work on lens 1's amplitude.", "Turn lens 1's amplitude forward one step.",
                                "Set lens 1's amplitude to 3 (2 steps)."])

        // pw-021: lens 1's petal dial back one entry, from 1 to 3 (it wraps), first.
        let petal: PolarCurriculumEntry = try Self.entry("pw-021")
        let petalTexts: [String] = try Self.checkHintLevels(PolarWaveglassPlay(level: petal.level),
                                                            name: "pw-021 start")
        #expect(petalTexts == ["Work on lens 1's petals.", "Turn lens 1's petals back one step.",
                               "Set lens 1's petals to 3 (1 step)."])

        // pw-041: lens 1's twist two steps back, from 225° to 195°; one step later, one step is left.
        let two: PolarCurriculumEntry = try Self.entry("pw-041")
        var twoPlay: PolarWaveglassPlay = PolarWaveglassPlay(level: two.level)
        let twoTexts: [String] = try Self.checkHintLevels(twoPlay, name: "pw-041 start")
        #expect(twoTexts == ["Work on lens 1's twist.", "Turn lens 1's twist back one step.",
                             "Set lens 1's twist to 195° (2 steps)."])
        Self.apply(Self.step(Self.twist0, -1, tick: 1), to: &twoPlay)
        let oneStep: [String] = try Self.checkHintLevels(twoPlay, name: "pw-041 after one step")
        #expect(oneStep == ["Work on lens 1's twist.", "Turn lens 1's twist back one step.",
                            "Set lens 1's twist to 195° (1 step)."])
        #expect(try Self.witness(twoPlay).moveCount == two.moveCount - 1, "one step closer")

        // pw-081: lens 1's twist five steps forward, from 45° to 120°.
        let four: PolarCurriculumEntry = try Self.entry("pw-081")
        let fourTexts: [String] = try Self.checkHintLevels(PolarWaveglassPlay(level: four.level),
                                                           name: "pw-081 start")
        #expect(fourTexts == ["Work on lens 1's twist.", "Turn lens 1's twist forward one step.",
                              "Set lens 1's twist to 120° (5 steps)."])

        // A failed check keeps the setting, so the hint is the one from the start.
        var failed: PolarWaveglassPlay = PolarWaveglassPlay(level: first.level)
        Self.apply(.commit(tick: 1), to: &failed)
        if case .failedCommit = failed.outcome {} else { Issue.record("pw-001 start commit: \(failed.outcome)") }
        let failedTexts: [String] = try Self.checkHintLevels(failed, name: "pw-001 failed check")
        #expect(failedTexts == firstTexts)
    }

    // MARK: Hints on all 100 levels (SC-R03G0907-004)

    @Test func levelTwoHintsSolveEveryCatalogLevel() throws {
        let curriculum: PolarCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        var targetsMatched: Int = 0
        for entry in curriculum.entries {
            let level: PolarWaveglassLevel = entry.level
            var play: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
            // At the start: the level-3 hint is the witness target of its variable, and the witness is the catalog's.
            let witness: PolarWitness = try Self.witness(play)
            #expect(witness.target == entry.target, "\(level.id): the witness solves at the catalog target")
            #expect(witness.moves == entry.moves, "\(level.id): the witness steps are the catalog's")
            let expected: [PolarHint] = try Self.expectedHints(witness)
            let third: PolarHint = Self.hint(3, play)
            var targetMatches: Bool = false
            if case .target(let variable, let value, let steps) = third {
                targetMatches = third == expected[2] && value == Self.value(of: variable, in: witness.target)
                    && steps >= 1
            }
            if targetMatches {
                targetsMatched += 1
            } else {
                Issue.record("\(level.id) level 3: \(third), expected \(expected[2])")
            }
            #expect(Self.text(third) == Self.expectedSentence(expected[2]), "\(level.id) level 3")
            // Follow the level-2 hint, asking again after every step, until it says the iris is ready.
            var tick: Int = 0
            var committed: Bool = false
            following: for _ in 0...level.budget {
                let hint: PolarHint = Self.hint(2, play)
                switch hint {
                case .step(let variable, let direction):
                    tick += 1
                    if case .failure(let rejected) = play.apply(Self.step(variable, direction, tick: tick)) {
                        Issue.record("\(level.id): hinted step \(variable.controlID) \(direction) refused: \(rejected)")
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
            #expect(play.outcome == .solved, "\(level.id) solved by the hints")
            #expect(play.moves <= level.budget, "\(level.id) within budget")
            #expect(play.moves == witness.moveCount, "\(level.id) in the witness's step count")
            if play.outcome == .solved && play.moves <= level.budget { solvedCount += 1 }
        }
        print("PROBE hint-solves \(solvedCount)/\(curriculum.entries.count)")
        print("PROBE hint-targets \(targetsMatched)/\(curriculum.entries.count)")
        #expect(solvedCount == 100)
        #expect(targetsMatched == 100)
    }

    // MARK: Special hints (US3 scenarios 5, 6; FR-R03G0907-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: PolarCurriculumEntry = try Self.entry("pw-001")
        let level: PolarWaveglassLevel = first.level
        // Ready: the setting already solves (US3 scenario 5).
        var ready: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
        let tick: Int = Self.playMoves(first.moves, on: &ready, from: 1)
        for ladder in 1...3 {
            let hint: PolarHint = Self.hint(ladder, ready)
            #expect(hint == .ready, "ready at level \(ladder)")
            #expect(Self.text(hint) == Self.readyText)
        }
        // Solved: the hint names the end with its sentence.
        Self.apply(.commit(tick: tick), to: &ready)
        #expect(ready.outcome == .solved)
        for ladder in 1...3 {
            let hint: PolarHint = Self.hint(ladder, ready)
            #expect(hint == .solved, "solved at level \(ladder)")
            #expect(Self.text(hint) == Self.solvedHintText)
        }
        // Not enough moves: no move left and the answer two steps away (US3 scenario 6), also after a failed check.
        let spentStart: (PolarWaveglassPlay, Int) = Self.spending(level, Self.twist0, first: -1, moves: level.budget)
        var spent: PolarWaveglassPlay = spentStart.0
        #expect(spent.outcome == .open)
        #expect(spent.moves == level.budget)
        for ladder in 1...3 {
            let hint: PolarHint = Self.hint(ladder, spent)
            #expect(hint == .notEnoughMoves, "not enough moves at level \(ladder)")
            #expect(Self.text(hint) == Self.notEnoughText)
        }
        Self.apply(.commit(tick: spentStart.1), to: &spent)
        #expect(Self.hint(1, spent) == .notEnoughMoves, "a failed check with no move left")
        // Both sides of the bound on pw-001 (2 witness steps from its start): stepping the twist back and forth
        // spends moves in pairs and keeps the start setting.
        var sawShort: Bool = false
        var sawEnough: Bool = false
        var pairs: Int = 0
        while 2 * pairs <= level.budget {
            let play: PolarWaveglassPlay = Self.spending(level, Self.twist0, first: -1, moves: 2 * pairs).0
            #expect(play.setting == level.startSetting)
            let left: Int = level.budget - play.moves
            let hint: PolarHint = Self.hint(3, play)
            if left < 2 {
                sawShort = true
                #expect(hint == .notEnoughMoves, "\(left) moves left for 2")
            } else {
                sawEnough = true
                #expect(hint == .target(Self.twist0, value: 0, steps: 2), "\(left) moves left for 2")
            }
            pairs += 1
        }
        #expect(sawShort && sawEnough, "both sides of the bound were reached")
        // Unsolvable: no setting of the impossible level solves (the solver ignores the certificate flag), and its
        // commit reports impossible, after which the hint names the end.
        let marked: PolarWaveglassLevel = try Self.impossibleLevel()
        var impossible: PolarWaveglassPlay = PolarWaveglassPlay(level: marked)
        let result: PolarSolverResult = try PolarWaveglassSolver.solve(marked)
        guard case .unsolvable = result else {
            Issue.record("the impossible level is \(result)")
            return
        }
        for ladder in 1...3 {
            let hint: PolarHint = Self.hint(ladder, impossible)
            #expect(hint == .unsolvable, "no answer at level \(ladder)")
            #expect(Self.text(hint) == Self.impossibleText)
        }
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.outcome == .impossible)
        let impossibleHint: PolarHint = Self.hint(2, impossible)
        #expect(impossibleHint == .impossible)
        #expect(Self.text(impossibleHint) == Self.impossibleText)
        // Undecided: with a solver budget of 1 the search stops before a verdict, the shared route gives undecided,
        // and the hint's sentence is the shared one.
        let bounded: PolarSolverResult = try PolarWaveglassSolver.solve(level, start: level.startSetting, budget: 1)
        let outcome: GuideSolveOutcome<PolarWitness>
        switch bounded {
        case .undecided: outcome = .undecided
        case .unsolvable: outcome = .unsolvable
        case .trivial: outcome = .trivial
        case .solved(let found): outcome = .solved(found)
        }
        #expect(outcome == .undecided, "a solver budget of 1 decides nothing on pw-001")
        let route: GuideHintRoute<PolarWitness, PolarJudgement> = GuideHintRoute.route(
            ladderLevel: 2, ended: nil, movesLeft: level.budget,
            cost: { (found: PolarWitness) -> Int in found.moveCount },
            solve: { () -> GuideSolveOutcome<PolarWitness> in outcome })
        #expect(route == .undecided)
        #expect(Self.text(.undecided) == Self.undecidedText)
    }

    @Test func hintTextsOfTheContract() {
        let lens3Twist: PolarVariable = PolarVariable(lens: 2, dial: .twist)
        let lens2Petals: PolarVariable = PolarVariable(lens: 1, dial: .petals)
        let lens1Amplitude: PolarVariable = PolarVariable(lens: 0, dial: .amplitude)
        let cases: [(PolarHint, String)] = [
            (.variable(lens3Twist), "Work on lens 3's twist."),
            (.variable(lens2Petals), "Work on lens 2's petals."),
            (.variable(lens1Amplitude), "Work on lens 1's amplitude."),
            (.step(lens3Twist, direction: 1), "Turn lens 3's twist forward one step."),
            (.step(lens3Twist, direction: -1), "Turn lens 3's twist back one step."),
            (.step(lens2Petals, direction: 1), "Turn lens 2's petals forward one step."),
            (.step(lens1Amplitude, direction: -1), "Turn lens 1's amplitude back one step."),
            (.target(lens3Twist, value: 9, steps: 3), "Set lens 3's twist to 135° (3 steps)."),
            (.target(lens3Twist, value: 0, steps: 1), "Set lens 3's twist to 0° (1 step)."),
            (.target(lens3Twist, value: 23, steps: 12), "Set lens 3's twist to 345° (12 steps)."),
            (.target(lens2Petals, value: 3, steps: 1), "Set lens 2's petals to 3 (1 step)."),
            (.target(lens1Amplitude, value: 3, steps: 2), "Set lens 1's amplitude to 3 (2 steps)."),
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
        #expect(GuideSentences.counted(1, "step") == "1 step")
        #expect(GuideSentences.counted(5, "step") == "5 steps")
    }

    // MARK: Degree words (research D11)

    @Test func degreeWordsOfTheTwist() {
        #expect(PolarGuideFeedback.degrees(0) == "0°")
        #expect(PolarGuideFeedback.degrees(1) == "15°")
        #expect(PolarGuideFeedback.degrees(23) == "345°")
        for steps in 0..<24 {
            #expect(PolarGuideFeedback.degrees(steps) == "\(15 * steps)°", "degrees(\(steps))")
        }
    }
}
