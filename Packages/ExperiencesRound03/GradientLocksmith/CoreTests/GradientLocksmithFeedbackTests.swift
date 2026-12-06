// GradientLocksmithFeedbackTests — feature R03-G06-07 T-R03G0607-014 (agent C) (FR-R03G0607-005 … 007;
// SC-R03G0607-003, 004; US3 scenarios 1 … 6; clarification 2; edge cases "Hint on a solved or failed play", "Hint
// past the solver budget", "Unsolvable", "A hint on a fixed or geared wheel", "A witness whose first wheel needs one
// turn"; research D5, D6; contracts/guide.md §GradientLocksmithCore). The guide feedback of Gradient Locksmith
// (`LockGuideFeedback`, `LockHint`): one sentence per status kind (wheels, pins, spokes and sectors numbered from 1;
// hues by `HueStep.name`; `playing` → nil), 5 of 5 kinds:
// - constructed statuses: gl-001 at its start is `pinUnmet(seam: 0, spoke: 0)` with pin 1 needing hue 7 where wheel 2
//   shows hue 1, "Pin 1 needs hue 7 (square, two marks) but wheel 2 shows hue 1 (circle, two marks) at spoke 1." (US3
//   scenario 1 exactly); the in-test level "gl-07-clash" (S = 4; wheel 0 fixed 0 3 6 9, wheels 1 and 2 free 7 5 4 6
//   and 11 8 4 1; pins (0, 0, δ 6) and (1, 0, δ 4)) shows hue 4 on wheels 2 and 3 at spoke 3 at its start, so
//   `conflict(seam: 1, spoke: 2)` reads "Wheel 2 and wheel 3 both show hue 4 (triangle, two marks) at spoke 3." (US3
//   scenario 2 exactly); solved, out of moves (the shared text) and impossible have their fixed sentences;
// - plays that really produce each kind: gl-001 committed at its start (pin unmet), the fixture `r03-g06-fx-small`
//   turned to (0, 1, 1) and committed (pin 2 unmet on seam 1; sentence parts recomputed with plain arithmetic), the
//   play fixture's script level turned to r = 1 and committed (conflict on seam 1 at spoke 4), gl-001 at its witness
//   target (solved), gl-001 with every move spent away from the answer (out of moves), the fixture counterexample 2
//   marked `certifiedImpossible` (impossible).
// Hint levels 1 … 3 on gl-001, gl-041 and gl-081 name the first-turn wheel of the witness solved from the current
// offsets, that turn ("forward" or "back") and that wheel's target sector of S with the witness's turns of that wheel
// (clarification 2), with pinned sentences derived from the catalog witnesses (gl-001: wheel 2 forward to sector 2 of
// 4 in 1 turn; gl-041: wheel 2 forward to sector 3 of 7 in 3 turns, then after one turn in 2, and after three turns
// wheel 4 back to sector 7 of 7 in 1; gl-081: wheel 2 forward to sector 4 of 9 in 2 turns). On all 100 catalog levels
// from their start the level-3 hint equals the witness target of its wheel (`PROBE hint-targets 100/100`), and making
// the level-2 hint's turn and asking again, repeatedly, then checking at the ready hint, solves the level within its
// budget in exactly the witness's turn count (SC-R03G0607-004, `PROBE hint-solves 100/100`). The special hints (ready,
// not enough moves on both sides of the bound on gl-041, solved, failed, unsolvable on counterexample 2) have their
// fixed sentences, and the undecided sentence is checked on the value alone (the hint API takes no solver budget). A
// hint never names a fixed or geared wheel and never changes the play's state, fingerprint or move count.
// Mirrors Color Alchemy Spires' R03-G05-07 feedback tests. Explicit types, plain loops; one bounded solve per hint; no
// clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let solvedText: String = "Every pin holds: the lock opens."
    static let outOfMovesText: String = "Out of moves \u{2014} undo or restart to keep playing"
    static let impossibleText: String = "No setting of the wheels opens this lock."
    static let readyText: String = "Every pin would hold: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."
    static let solvedHintText: String = "The lock is open."

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<LockCurriculum, LockCurriculumError> = Result { () throws(LockCurriculumError) in
        try LockCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> LockCurriculumEntry {
        let curriculum: LockCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    // MARK: In-test level

    /// "gl-07-clash" (file header): wheels 2 and 3 both show hue 4 at spoke 3 at the start.
    static func clashLevel() throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [
            LocksmithPlayFixture.wheel([0, 3, 6, 9], .fixed), LocksmithPlayFixture.wheel([7, 5, 4, 6], .free),
            LocksmithPlayFixture.wheel([11, 8, 4, 1], .free),
        ]
        let pins: [LockPin] = [LocksmithPlayFixture.pin(0, 0, 6), LocksmithPlayFixture.pin(1, 0, 4)]
        return try GradientLocksmithLevel(id: "gl-07-clash", sectors: 4, wheels: wheels, pins: pins, budget: 6)
    }

    // MARK: Helpers

    /// The play action of a turn of `wheel` by `direction` at `tick`, with the canonical control id.
    static func turn(_ wheel: Int, _ direction: Int, tick: Int) -> GradientLocksmithAction {
        .turn(wheel: wheel, direction: direction, control: GradientLocksmithAction.controlID(wheel: wheel), tick: tick)
    }

    /// The commit action at `tick`.
    static func commit(tick: Int) -> GradientLocksmithAction {
        .commit(control: "commit", tick: tick)
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: GradientLocksmithAction, to play: inout GradientLocksmithPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// The witness the solver finds from the play's current offsets.
    static func witness(_ play: GradientLocksmithPlay) throws -> LockWitness {
        let result: LockSolverResult = try GradientLocksmithSolver.solve(play.level, start: play.state.offsets)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// The three hints a witness gives (clarification 2): its first turn's wheel, that turn, and that wheel's target
    /// sector (offset + 1) with the number of the witness's turns of that wheel.
    static func expectedHints(_ witness: LockWitness) throws -> [LockHint] {
        let first: LockMove = try #require(witness.turns.first, "a witness of a closed lock has a turn")
        var turns: Int = 0
        for move in witness.turns where move.wheel == first.wheel { turns += 1 }
        let sector: Int = witness.target.wheels[first.wheel] + 1
        return [.wheel(first.wheel), .turn(wheel: first.wheel, direction: first.direction),
                .target(wheel: first.wheel, sector: sector, turns: turns)]
    }

    /// The sentence of a wheel, turn or target hint, written here from US3 scenario 4; nil for any other hint.
    static func expectedSentence(_ hint: LockHint, _ level: GradientLocksmithLevel) -> String? {
        switch hint {
        case .wheel(let wheel):
            return "Work on wheel \(wheel + 1)."
        case .turn(let wheel, let direction):
            return "Turn wheel \(wheel + 1) \(direction > 0 ? "forward" : "back") one sector."
        case .target(let wheel, let sector, let turns):
            let count: String = turns == 1 ? "1 turn" : "\(turns) turns"
            return "Set wheel \(wheel + 1) to sector \(sector) of \(level.sectors) (\(count))."
        default:
            return nil
        }
    }

    /// A play of `level` with `moves` moves spent turning the free wheel `wheel` alternately back and forward
    /// (back first); returns the play and the next free tick.
    static func spending(_ level: GradientLocksmithLevel, wheel: Int, moves: Int) -> (GradientLocksmithPlay, Int) {
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        var tick: Int = 1
        while tick <= moves {
            apply(turn(wheel, tick % 2 == 1 ? -1 : 1, tick: tick), to: &play)
            tick += 1
        }
        return (play, moves + 1)
    }

    /// The sentence of the play's current status.
    static func sentence(_ play: GradientLocksmithPlay) -> String? {
        LockGuideFeedback.sentence(for: play.state.status, level: play.level, offsets: play.state.offsets)
    }

    /// The hint at `ladder`, checked not to change the play and never to name a fixed or geared wheel.
    static func hint(_ ladder: Int, _ play: GradientLocksmithPlay) -> LockHint {
        let before: GradientLocksmithState = play.state
        let hint: LockHint = LockGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
        #expect(play.state == before, "a hint changes nothing")
        #expect(play.state.fingerprint == before.fingerprint)
        #expect(play.state.movesSpent == before.movesSpent)
        let level: GradientLocksmithLevel = play.level
        var named: Int? = nil
        switch hint {
        case .wheel(let wheel): named = wheel
        case .turn(let wheel, _): named = wheel
        case .target(let wheel, _, _): named = wheel
        default: break
        }
        if let named {
            let free: Bool = named >= 0 && named < level.wheels.count && level.wheels[named].kind == .free
            #expect(free, "\(level.id): the hint names wheel \(named), which is not free")
        }
        return hint
    }

    /// The sentence of `hint` on `level`.
    static func text(_ hint: LockHint, _ level: GradientLocksmithLevel) -> String {
        LockGuideFeedback.hintSentence(hint, level: level)
    }

    // MARK: Status sentences (SC-R03G0607-003, FR-R03G0607-005)

    @Test func everyStatusKindHasItsSentence() throws {
        // US3 scenario 1: gl-001 at its start (pin 1 on seam 0 at spoke 0 needs hue 0 + 7, wheel 2 shows hue 1).
        let first: GradientLocksmithLevel = try Self.entry("gl-001").level
        let start: LockOffsets = first.startOffsets
        let judgement: LockJudgement = GradientLocksmithLock.judge(first, offsets: start)
        #expect(judgement.reason == .pinUnmet(seam: 0, spoke: 0), "gl-001's start is pin 1 unmet")
        #expect(judgement.pins.count == 1 && judgement.pins[0].inner.rawValue == 0
                && judgement.pins[0].outer.rawValue == 1, "gl-001 shows hue 0 inside and hue 1 outside")

        // US3 scenario 2: "gl-07-clash" shows hue 4 on wheels 2 and 3 at spoke 3.
        let clash: GradientLocksmithLevel = try Self.clashLevel()
        let clashStart: LockOffsets = clash.startOffsets
        let clashJudgement: LockJudgement = GradientLocksmithLock.judge(clash, offsets: clashStart)
        #expect(clashJudgement.conflicts.contains(.conflict(seam: 1, spoke: 2)), "wheels 2 and 3 clash at spoke 3")
        #expect(GradientLocksmithLock.shown(clash, offsets: clashStart, wheel: 1, spoke: 2).rawValue == 4)
        #expect(GradientLocksmithLock.shown(clash, offsets: clashStart, wheel: 2, spoke: 2).rawValue == 4)

        let cases: [(LockStatus, GradientLocksmithLevel, LockOffsets, String)] = [
            (.blocked(.pinUnmet(seam: 0, spoke: 0)), first, start,
             "Pin 1 needs hue 7 (square, two marks) but wheel 2 shows hue 1 (circle, two marks) at spoke 1."),
            (.blocked(.conflict(seam: 1, spoke: 2)), clash, clashStart,
             "Wheel 2 and wheel 3 both show hue 4 (triangle, two marks) at spoke 3."),
            (.solved, first, LockOffsets(wheels: [0, 1]), Self.solvedText),
            (.failed(.noMovesLeft), first, start, Self.outOfMovesText),
            (.failed(.impossible), first, start, Self.impossibleText),
        ]
        var kinds: Set<String> = []
        for (status, level, offsets, text) in cases {
            let sentence: String? = LockGuideFeedback.sentence(for: status, level: level, offsets: offsets)
            #expect(sentence == text, "\(status) on \(level.id)")
            switch status {
            case .solved: kinds.insert("solved")
            case .blocked(.pinUnmet): kinds.insert("pinUnmet")
            case .blocked(.conflict): kinds.insert("conflict")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            case .playing: break
            }
        }
        #expect(kinds.count == 5, "5 of 5 status kinds")
        #expect(LockGuideFeedback.sentence(for: .playing, level: first, offsets: start) == nil)
        #expect(LockGuideFeedback.outOfMovesSentence == GuideSentences.outOfMoves)
        #expect(LockGuideFeedback.outOfMovesSentence == Self.outOfMovesText)
        #expect(LockGuideFeedback.nothingToAcknowledge == GuideSentences.nothingToAcknowledge)
    }

    @Test func playedStatusesGiveTheirSentences() throws {
        let entry: LockCurriculumEntry = try Self.entry("gl-001")
        let level: GradientLocksmithLevel = entry.level
        var kinds: Set<String> = []
        // Pin unmet: the start committed (US3 scenario 1).
        var start: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        Self.apply(Self.commit(tick: 1), to: &start)
        #expect(start.state.status == .blocked(.pinUnmet(seam: 0, spoke: 0)))
        #expect(Self.sentence(start)
                == "Pin 1 needs hue 7 (square, two marks) but wheel 2 shows hue 1 (circle, two marks) at spoke 1.")
        if case .blocked(.pinUnmet) = start.state.status { kinds.insert("pinUnmet") }
        // Pin unmet on an outer seam: fx-small at (0, 1, 1) leaves pin 2 (seam 1, spoke 2) unmet.
        let small: GradientLocksmithLevel = try LocksmithPlayFixture.small()
        var outer: GradientLocksmithPlay = GradientLocksmithPlay(level: small)
        Self.apply(Self.turn(1, 1, tick: 1), to: &outer)
        Self.apply(Self.turn(2, 1, tick: 2), to: &outer)
        Self.apply(Self.commit(tick: 3), to: &outer)
        #expect(outer.state.status == LocksmithPlayFixture.pin12)
        let inner: Int = LocksmithPlayRecompute.shown(small, [0, 1, 1], 1, 2)
        let shown: Int = LocksmithPlayRecompute.shown(small, [0, 1, 1], 2, 2)
        let demand: HueStep = HueStep(wrapping: inner + 6)
        #expect(demand.rawValue != shown, "pin 2 is unmet at (0, 1, 1)")
        #expect(Self.sentence(outer) == "Pin 2 needs \(demand.name) but wheel 3 shows "
                + "\(HueStep(wrapping: shown).name) at spoke 3.")
        // Conflict: the script level at r = 1 (wheel 1 turned once, its geared wheel 3 dragged back) has both pins
        // holding and wheels 2 and 3 showing one hue at spoke 4.
        let script: GradientLocksmithLevel = try LocksmithPlayFixture.script()
        var clash: GradientLocksmithPlay = GradientLocksmithPlay(level: script)
        Self.apply(Self.turn(1, 1, tick: 1), to: &clash)
        Self.apply(Self.commit(tick: 2), to: &clash)
        #expect(clash.state.status == LocksmithPlayFixture.conflict13)
        let clashed: [Int] = clash.state.offsets.wheels
        let hue: Int = LocksmithPlayRecompute.shown(script, clashed, 1, 3)
        #expect(hue == LocksmithPlayRecompute.shown(script, clashed, 2, 3), "one hue on both sides")
        #expect(Self.sentence(clash) == "Wheel 2 and wheel 3 both show \(HueStep(wrapping: hue).name) at spoke 4.")
        if case .blocked(.conflict) = clash.state.status { kinds.insert("conflict") }
        // Solved: the witness and a commit.
        var solved: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        var tick: Int = 1
        for move in entry.turns {
            Self.apply(Self.turn(move.wheel, move.direction, tick: tick), to: &solved)
            tick += 1
        }
        Self.apply(Self.commit(tick: tick), to: &solved)
        #expect(solved.state.status == .solved)
        #expect(Self.sentence(solved) == Self.solvedText)
        if solved.state.status == .solved { kinds.insert("solved") }
        // Out of moves: every move spent turning wheel 2 back and forward (ending one sector back), then a commit.
        let spentStart: (GradientLocksmithPlay, Int) = Self.spending(level, wheel: 1, moves: level.budget)
        var failed: GradientLocksmithPlay = spentStart.0
        #expect(failed.state.movesSpent == level.budget)
        Self.apply(Self.commit(tick: spentStart.1), to: &failed)
        #expect(failed.state.status == .failed(.noMovesLeft))
        #expect(Self.sentence(failed) == Self.outOfMovesText)
        if failed.state.status == .failed(.noMovesLeft) { kinds.insert("noMovesLeft") }
        // Impossible: a level marked certifiedImpossible fails on any commit.
        let marked: GradientLocksmithLevel = try LocksmithPlayFixture.counterexample2(id: "gl-07-impossible")
        var impossible: GradientLocksmithPlay = GradientLocksmithPlay(level: marked)
        Self.apply(Self.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        #expect(Self.sentence(impossible) == Self.impossibleText)
        if impossible.state.status == .failed(.impossible) { kinds.insert("impossible") }
        #expect(kinds.count == 5, "5 of 5 status kinds produced by plays: \(kinds.sorted())")
        #expect(Self.sentence(GradientLocksmithPlay(level: level)) == nil, "playing gives no sentence")
    }

    // MARK: Hint levels (US3 scenario 4, FR-R03G0607-006)

    /// Checks hint levels 0 … 4 of `play` against the witness solved from its current offsets; returns the level-1,
    /// 2 and 3 sentences.
    @discardableResult
    static func checkHintLevels(_ play: GradientLocksmithPlay, name: String) throws -> [String] {
        let level: GradientLocksmithLevel = play.level
        let expected: [LockHint] = try Self.expectedHints(try Self.witness(play))
        #expect(Self.hint(0, play) == .none, "\(name) level 0 shows nothing")
        #expect(Self.hint(-1, play) == .none, "\(name) level -1 shows nothing")
        #expect(Self.text(.none, level) == "")
        var sentences: [String] = []
        for ladder in 1...3 {
            let hint: LockHint = Self.hint(ladder, play)
            #expect(hint == expected[ladder - 1], "\(name) level \(ladder) is \(hint)")
            let sentence: String = Self.text(hint, level)
            #expect(sentence == Self.expectedSentence(expected[ladder - 1], level), "\(name) level \(ladder)")
            sentences.append(sentence)
        }
        #expect(Self.hint(4, play) == expected[2], "\(name): a ladder above 3 is level 3")
        return sentences
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentOffsets() throws {
        // gl-001: one forward turn of wheel 2.
        let first: LockCurriculumEntry = try Self.entry("gl-001")
        let firstPlay: GradientLocksmithPlay = GradientLocksmithPlay(level: first.level)
        let firstTexts: [String] = try Self.checkHintLevels(firstPlay, name: "gl-001 start")
        #expect(firstTexts == ["Work on wheel 2.", "Turn wheel 2 forward one sector.",
                               "Set wheel 2 to sector 2 of 4 (1 turn)."])

        // gl-041 (S = 7; wheel 3 geared on wheel 2): wheel 2 forward three times, then wheel 4 back once.
        let geared: LockCurriculumEntry = try Self.entry("gl-041")
        var gearedPlay: GradientLocksmithPlay = GradientLocksmithPlay(level: geared.level)
        let gearedTexts: [String] = try Self.checkHintLevels(gearedPlay, name: "gl-041 start")
        #expect(gearedTexts == ["Work on wheel 2.", "Turn wheel 2 forward one sector.",
                                "Set wheel 2 to sector 3 of 7 (3 turns)."])
        Self.apply(Self.turn(1, 1, tick: 1), to: &gearedPlay)
        let oneTurn: [String] = try Self.checkHintLevels(gearedPlay, name: "gl-041 after one turn")
        #expect(oneTurn[2] == "Set wheel 2 to sector 3 of 7 (2 turns).")
        Self.apply(Self.turn(1, 1, tick: 2), to: &gearedPlay)
        Self.apply(Self.turn(1, 1, tick: 3), to: &gearedPlay)
        let lastWheel: [String] = try Self.checkHintLevels(gearedPlay, name: "gl-041 after three turns")
        #expect(lastWheel == ["Work on wheel 4.", "Turn wheel 4 back one sector.",
                              "Set wheel 4 to sector 7 of 7 (1 turn)."])

        // gl-081 (six wheels, S = 9): wheel 2 forward twice first.
        let big: LockCurriculumEntry = try Self.entry("gl-081")
        let bigPlay: GradientLocksmithPlay = GradientLocksmithPlay(level: big.level)
        let bigTexts: [String] = try Self.checkHintLevels(bigPlay, name: "gl-081 start")
        #expect(bigTexts == ["Work on wheel 2.", "Turn wheel 2 forward one sector.",
                             "Set wheel 2 to sector 4 of 9 (2 turns)."])

        // A blocked commit keeps the offsets, so the hint is the one from the start.
        var blocked: GradientLocksmithPlay = GradientLocksmithPlay(level: first.level)
        Self.apply(Self.commit(tick: 1), to: &blocked)
        if case .blocked = blocked.state.status {} else {
            Issue.record("gl-001 start commit: \(blocked.state.status)")
        }
        let blockedTexts: [String] = try Self.checkHintLevels(blocked, name: "gl-001 blocked")
        #expect(blockedTexts == firstTexts)
    }

    // MARK: Hints on all 100 levels (SC-R03G0607-004)

    @Test func levelTwoHintsSolveEveryCatalogLevel() throws {
        let curriculum: LockCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        var targetsMatched: Int = 0
        for entry in curriculum.entries {
            let level: GradientLocksmithLevel = entry.level
            var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
            // At the start: the level-3 hint is the witness target of its wheel, and the witness is the catalog's.
            let witness: LockWitness = try Self.witness(play)
            #expect(witness.target == entry.target, "\(level.id): the witness opens at the catalog target")
            #expect(witness.turns == entry.turns, "\(level.id): the witness turns are the catalog's")
            let expected: [LockHint] = try Self.expectedHints(witness)
            let third: LockHint = Self.hint(3, play)
            if case .target(let wheel, let sector, let turns) = third, third == expected[2],
               sector == entry.target.wheels[wheel] + 1, turns >= 1 {
                targetsMatched += 1
            } else {
                Issue.record("\(level.id) level 3: \(third), expected \(expected[2])")
            }
            #expect(Self.text(third, level) == Self.expectedSentence(expected[2], level), "\(level.id) level 3")
            // Follow the level-2 hint, asking again after every turn, until it says the lock is ready.
            var tick: Int = 0
            var committed: Bool = false
            following: for _ in 0...level.budget {
                let hint: LockHint = Self.hint(2, play)
                switch hint {
                case .turn(let wheel, let direction):
                    tick += 1
                    if case .failure(let rejected) = play.apply(Self.turn(wheel, direction, tick: tick)) {
                        Issue.record("\(level.id): hinted turn of wheel \(wheel) by \(direction) refused: \(rejected)")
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
            #expect(play.state.movesSpent == witness.turnCount, "\(level.id) in the witness's turn count")
            if play.state.status == .solved && play.state.movesSpent <= level.budget { solvedCount += 1 }
        }
        print("PROBE hint-solves \(solvedCount)/\(curriculum.entries.count)")
        print("PROBE hint-targets \(targetsMatched)/\(curriculum.entries.count)")
        #expect(solvedCount == 100)
        #expect(targetsMatched == 100)
    }

    // MARK: Special hints (US3 scenarios 5, 6; FR-R03G0607-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: LockCurriculumEntry = try Self.entry("gl-001")
        let level: GradientLocksmithLevel = first.level
        // Ready: the offsets already open the lock (US3 scenario 5).
        var ready: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        var tick: Int = 1
        for move in first.turns {
            Self.apply(Self.turn(move.wheel, move.direction, tick: tick), to: &ready)
            tick += 1
        }
        for ladder in 1...3 {
            let hint: LockHint = Self.hint(ladder, ready)
            #expect(hint == .ready, "ready at level \(ladder)")
            #expect(Self.text(hint, level) == Self.readyText)
        }
        // Solved: the hint refuses with its sentence.
        Self.apply(Self.commit(tick: tick), to: &ready)
        #expect(ready.state.status == .solved)
        for ladder in 1...3 {
            let hint: LockHint = Self.hint(ladder, ready)
            #expect(hint == .solved, "solved at level \(ladder)")
            #expect(Self.text(hint, level) == Self.solvedHintText)
        }
        // Not enough moves: no move left and the answer two turns away (US3 scenario 6).
        let spentStart: (GradientLocksmithPlay, Int) = Self.spending(level, wheel: 1, moves: level.budget)
        var spent: GradientLocksmithPlay = spentStart.0
        #expect(spent.state.status == .playing)
        #expect(spent.state.movesSpent == level.budget)
        for ladder in 1...3 {
            let hint: LockHint = Self.hint(ladder, spent)
            #expect(hint == .notEnoughMoves, "not enough moves at level \(ladder)")
            #expect(Self.text(hint, level) == Self.notEnoughText)
        }
        // Both sides of the bound on gl-041 (4 witness turns from its start): turning wheel 4 back and forward
        // spends moves in pairs and keeps the start offsets.
        let geared: GradientLocksmithLevel = try Self.entry("gl-041").level
        #expect(geared.wheels[3].kind == .free, "gl-041 wheel 4 is free")
        var sawShort: Bool = false
        var sawEnough: Bool = false
        var pairs: Int = 0
        while 2 * pairs <= geared.budget {
            let play: GradientLocksmithPlay = Self.spending(geared, wheel: 3, moves: 2 * pairs).0
            #expect(play.state.offsets == geared.startOffsets)
            let left: Int = geared.budget - play.state.movesSpent
            let hint: LockHint = Self.hint(3, play)
            if left < 4 {
                sawShort = true
                #expect(hint == .notEnoughMoves, "\(left) moves left for 4")
            } else {
                sawEnough = true
                if case .target = hint {} else { Issue.record("\(left) moves left for 4 gives \(hint)") }
            }
            pairs += 1
        }
        #expect(sawShort && sawEnough, "both sides of the bound were reached")
        // Failed: the failure's sentence.
        Self.apply(Self.commit(tick: spentStart.1), to: &spent)
        #expect(spent.state.status == .failed(.noMovesLeft))
        let failedHint: LockHint = Self.hint(1, spent)
        #expect(failedHint == .failed(.noMovesLeft))
        #expect(Self.text(failedHint, level) == Self.outOfMovesText)
        let marked: GradientLocksmithLevel = try LocksmithPlayFixture.counterexample2(id: "gl-07-impossible")
        var impossible: GradientLocksmithPlay = GradientLocksmithPlay(level: marked)
        // Unsolvable: counterexample 2 can light each pin but never both, so the solver finds no setting.
        let result: LockSolverResult = try GradientLocksmithSolver.solve(marked)
        guard case .unsolvable = result else {
            Issue.record("counterexample 2 is \(result)")
            return
        }
        for ladder in 1...3 {
            let hint: LockHint = Self.hint(ladder, impossible)
            #expect(hint == .unsolvable, "no answer at level \(ladder)")
            #expect(Self.text(hint, marked) == Self.impossibleText)
        }
        Self.apply(Self.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        let impossibleHint: LockHint = Self.hint(2, impossible)
        #expect(impossibleHint == .failed(.impossible))
        #expect(Self.text(impossibleHint, marked) == Self.impossibleText)
        // Undecided (the solver's budget ran out): the value's sentence.
        #expect(Self.text(.undecided, level) == Self.undecidedText)
    }

    @Test func hintTextsOfTheContract() throws {
        // gl-041 has 7 sectors (US3 scenario 4's forms).
        let level: GradientLocksmithLevel = try Self.entry("gl-041").level
        #expect(level.sectors == 7)
        let cases: [(LockHint, String)] = [
            (.wheel(1), "Work on wheel 2."),
            (.wheel(3), "Work on wheel 4."),
            (.turn(wheel: 1, direction: 1), "Turn wheel 2 forward one sector."),
            (.turn(wheel: 3, direction: -1), "Turn wheel 4 back one sector."),
            (.target(wheel: 1, sector: 3, turns: 2), "Set wheel 2 to sector 3 of 7 (2 turns)."),
            (.target(wheel: 3, sector: 7, turns: 1), "Set wheel 4 to sector 7 of 7 (1 turn)."),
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
