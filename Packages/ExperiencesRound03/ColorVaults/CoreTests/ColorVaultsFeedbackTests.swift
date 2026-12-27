// ColorVaultsFeedbackTests — feature R03-G16-07 T-R03G1607-012 and 014 (agent B) (FR-R03G1607-005 … 007, 009;
// SC-R03G1607-003, 004; US3 scenarios 1 … 7, US4 scenario 6; counterexamples 1 … 3; contracts/core.md;
// data-model.md §Core values, §Test levels outside the campaign; research D1, D2). The guide feedback of Color Vaults:
// the seven check sentences, the clash clause, the outer vault's name and the precedence of the out-of-moves sentence;
// the three hint levels against the solver's witness on all 100 levels, the special hints, and hints that change
// nothing; the room hints of every case.
//
// Expected words are written here from the data model. Settings are evaluated with the plain rules of
// `VaultFixtures`, not with the field the feature reads. The counts of the campaign sweeps (460 failing settings, 72
// with a clash clause, 21 naming the outer vault, 2 leaks, 123 characters; 109 / 84 / 5 / 1 room hints) come from the
// planning model. Every status sentence of a named case prints `PROBE cv-sentence <level> <text>`.
// Explicit types, plain loops; one bounded solve per hint; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let solvedText: String = "Every marked chamber is right: the vault opens."
    static let impossibleText: String = "No setting lights this vault."
    static let outOfMovesText: String = "Out of moves \u{2014} undo or restart to keep playing"
    static let readyText: String = "The vault would open: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ColorVaultsCurriculum, VaultCurriculumError> = Result {
        () throws(VaultCurriculumError) in
        try ColorVaultsCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> VaultCurriculumEntry {
        let curriculum: ColorVaultsCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// A test level whose only failure is a clash: three chambers, 1 and 2 inside the outer vault, clear glass, hue 3
    /// outside and chamber 1 wanting hue 4 (research D2).
    static func clashLevel(_ id: String, shifts: [Int]) throws -> ColorVaultsLevel {
        try ColorVaultsLevel(id: id, parents: [-1, 0, 0], source: 3, shifts: shifts, filterStarts: [0, 0, 0],
                             filterWidths: [0, 0, 0], pinned: [], targets: [-1, 4, -1], budget: 20)
    }

    // MARK: Plays

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: ColorVaultsAction, to play: inout ColorVaultsPlay) {
        if case .failure(let rejected) = play.apply(action) {
            Issue.record("\(play.level.id): \(action) refused: \(rejected.reason)")
        }
    }

    /// The tick after the play's last one.
    static func nextTick(_ play: ColorVaultsPlay) -> Int {
        (play.tick ?? 0) + 1
    }

    /// Turns gate `gate` by `direction` `count` times.
    static func turn(_ play: inout ColorVaultsPlay, _ gate: Int, _ direction: Int, times count: Int = 1) {
        for _ in 0..<count {
            apply(.turn(gate: "g\(gate)", direction: direction, tick: nextTick(play)), to: &play)
        }
    }

    /// Presses Check.
    static func check(_ play: inout ColorVaultsPlay) {
        apply(.commit(tick: nextTick(play)), to: &play)
    }

    /// A play of `entry` at its answer, reached by the stored witness and not yet checked.
    static func atAnswer(_ entry: VaultCurriculumEntry) -> ColorVaultsPlay {
        var play: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
        for move in entry.turns { turn(&play, move.control, move.direction) }
        #expect(play.setting == entry.target, "\(entry.level.id): the witness ends at the answer")
        return play
    }

    /// The status sentence of `play`, printed as a probe line.
    static func sentence(_ play: ColorVaultsPlay) -> String? {
        let text: String? = VaultGuideFeedback.sentence(for: play)
        print("PROBE cv-sentence \(play.level.id) \(text ?? "nil")")
        return text
    }

    // MARK: Expected words

    /// The name of hue `hue`: number, shape and marks.
    static func hueName(_ hue: Int) -> String {
        let shapes: [String] = ["circle", "triangle", "square", "diamond"]
        let marks: [String] = ["one mark", "two marks", "three marks"]
        return "hue \(hue) (\(shapes[hue / 3]), \(marks[hue % 3]))"
    }

    /// The sentence of a failed check of `level` at `setting` with moves left, from the plain rules and the table of
    /// data-model §Check sentence; nil when nothing is wrong.
    static func expectedFailure(_ level: ColorVaultsLevel, _ setting: VaultSetting) -> String? {
        let hues: [Int] = VaultFixtures.plainHues(level, setting)
        let lit: [Bool] = VaultFixtures.plainLit(level, setting)
        var lead: String?
        for chamber in 1..<hues.count where lead == nil {
            let target: Int = level.targets[chamber]
            guard target >= 0, target < 12, !(lit[chamber] && hues[chamber] == target) else { continue }
            let state: String = lit[chamber] ? "shows " + hueName(hues[chamber]) : "is dark"
            lead = "Chamber \(chamber) \(state), wants \(hueName(target))."
        }
        for chamber in 1..<hues.count where lead == nil && level.targets[chamber] == 12 && lit[chamber] {
            lead = "Chamber \(chamber) is lit, wants dark."
        }
        for wall in VaultFixtures.plainWalls(level) {
            guard lit[wall[0]], lit[wall[1]], hues[wall[0]] == hues[wall[1]] else { continue }
            let pair: String = wall[0] == 0 ? "The outer vault and chamber \(wall[1])"
                : "Chambers \(wall[0]) and \(wall[1])"
            if let lead { return lead + " " + pair + " also clash." }
            return pair + " are both lit \(hueName(hues[wall[0]])): neighbours may not match."
        }
        return lead
    }

    // MARK: Check sentences (SC-R03G1607-003)

    @Test func sevenKindsHaveTheirSentence() throws {
        var kinds: Set<String> = []
        let first: VaultCurriculumEntry = try Self.entry("cv-001")
        let shade: VaultCurriculumEntry = try Self.entry("cv-042")
        let fresh: ColorVaultsPlay = ColorVaultsPlay(level: first.level)
        #expect(Self.sentence(fresh) == nil, "an open play with moves left has no sentence")

        // 1 Astray and lit: cv-001 one turn past its answer.
        var lit: ColorVaultsPlay = Self.atAnswer(first)
        #expect(Self.sentence(lit) == nil, "an unchecked answer has no sentence")
        Self.turn(&lit, 1, 1)
        #expect(Self.sentence(lit) == nil)
        Self.check(&lit)
        if Self.sentence(lit) == "Chamber 1 shows hue 7 (square, two marks), wants hue 6 (square, one mark)." {
            kinds.insert("astray and lit")
        }
        // 2 Astray and dark: cv-042 with gate 1 one turn past its answer.
        var dark: ColorVaultsPlay = Self.atAnswer(shade)
        Self.turn(&dark, 1, 1)
        Self.check(&dark)
        if Self.sentence(dark) == "Chamber 1 is dark, wants hue 9 (diamond, one mark)." {
            kinds.insert("astray and dark")
        }
        // 3 Leaking: cv-042 after two turns up of gate 1.
        var leak: ColorVaultsPlay = ColorVaultsPlay(level: shade.level)
        Self.turn(&leak, 1, 1, times: 2)
        Self.check(&leak)
        if Self.sentence(leak) == "Chamber 3 is lit, wants dark." { kinds.insert("leaking") }
        // 4 Clashing only: two rooms of one hue while the target holds.
        let rooms: ColorVaultsLevel = try Self.clashLevel("cv-test-clash-rooms", shifts: [0, 1, 1])
        #expect(VaultFixtures.plainJudge(rooms, rooms.startSetting) == "unmatched:::1-2")
        var clash: ColorVaultsPlay = ColorVaultsPlay(level: rooms)
        Self.check(&clash)
        if Self.sentence(clash)
            == "Chambers 1 and 2 are both lit hue 4 (triangle, two marks): neighbours may not match." {
            kinds.insert("clashing only")
        }
        // 5 Solved.
        var solved: ColorVaultsPlay = Self.atAnswer(first)
        Self.check(&solved)
        #expect(solved.outcome == .solved)
        if Self.sentence(solved) == Self.solvedText { kinds.insert("solved") }
        // 6 Impossible.
        var impossible: ColorVaultsPlay = ColorVaultsPlay(level: try VaultFixtures.cxClash())
        Self.check(&impossible)
        #expect(impossible.outcome == .impossible)
        if Self.sentence(impossible) == Self.impossibleText { kinds.insert("impossible") }
        // 7 Out of moves.
        var spent: ColorVaultsPlay = ColorVaultsPlay(level: first.level)
        Self.turn(&spent, 1, 1, times: first.level.budget)
        if Self.sentence(spent) == Self.outOfMovesText { kinds.insert("out of moves") }

        let expected: Set<String> = ["astray and lit", "astray and dark", "leaking", "clashing only", "solved",
                                     "impossible", "out of moves"]
        #expect(kinds == expected, "missing: \(expected.subtracting(kinds).sorted())")
    }

    @Test func clashClauseFollowsAnotherKind() throws {
        // Counterexample 3: cv-061 with gate 1 one turn past its answer.
        var play: ColorVaultsPlay = Self.atAnswer(try Self.entry("cv-061"))
        Self.turn(&play, 1, 1)
        Self.check(&play)
        #expect(Self.sentence(play) == "Chamber 1 shows hue 6 (square, one mark), wants hue 5 (triangle, three marks). "
                + "Chambers 1 and 2 also clash.")

        // Every start and every state one turn past an answer reads as the table says.
        let curriculum: ColorVaultsCurriculum = try Self.loaded.get()
        var states: Int = 0
        var clauses: Int = 0
        var outer: Int = 0
        var leaks: Int = 0
        var longest: Int = 0
        for entry in curriculum.entries {
            var plays: [ColorVaultsPlay] = [ColorVaultsPlay(level: entry.level)]
            for gate in VaultFixtures.plainTurnable(entry.level) {
                for direction in [1, -1] {
                    var past: ColorVaultsPlay = Self.atAnswer(entry)
                    Self.turn(&past, gate, direction)
                    plays.append(past)
                }
            }
            for index in 0..<plays.count {
                Self.check(&plays[index])
                let text: String? = VaultGuideFeedback.sentence(for: plays[index])
                #expect(text == Self.expectedFailure(entry.level, plays[index].setting), "\(entry.level.id) \(index)")
                guard let text else { continue }
                states += 1
                if text.hasSuffix(" also clash.") { clauses += 1 }
                if text.contains("The outer vault") { outer += 1 }
                if text.contains(" is lit, wants dark.") { leaks += 1 }
                longest = max(longest, text.count)
            }
        }
        #expect(states == 460)
        #expect(clauses == 72)
        #expect(outer == 21)
        #expect(leaks == 2)
        #expect(longest == 123, "the longest sentence the panel must wrap")
    }

    @Test func outerVaultIsNamed() throws {
        var start: ColorVaultsPlay = ColorVaultsPlay(level: try Self.entry("cv-001").level)
        Self.check(&start)
        #expect(Self.sentence(start) == "Chamber 1 shows hue 3 (triangle, one mark), wants hue 6 (square, one mark). "
                + "The outer vault and chamber 1 also clash.")
        let level: ColorVaultsLevel = try Self.clashLevel("cv-test-clash-outer", shifts: [0, 1, 0])
        #expect(VaultFixtures.plainJudge(level, level.startSetting) == "unmatched:::0-2")
        var clash: ColorVaultsPlay = ColorVaultsPlay(level: level)
        Self.check(&clash)
        #expect(Self.sentence(clash) == "The outer vault and chamber 2 are both lit hue 3 (triangle, one mark): "
                + "neighbours may not match.")
    }

    @Test func outOfMovesComesFirst() throws {
        #expect(VaultGuideFeedback.outOfMovesSentence == Self.outOfMovesText)
        // cv-001 the long way: the seventh turn spends the budget, before and after a failed check.
        let first: ColorVaultsLevel = try Self.entry("cv-001").level
        var long: ColorVaultsPlay = ColorVaultsPlay(level: first)
        for move in 1...7 {
            Self.turn(&long, 1, -1)
            #expect(VaultGuideFeedback.isOutOfMoves(long) == (move == 7), "move \(move)")
            #expect(Self.sentence(long) == (move == 7 ? Self.outOfMovesText : nil), "move \(move)")
        }
        Self.check(&long)
        #expect(!long.outcome.hasEnded && long.outcome != .open, "the check failed")
        #expect(VaultGuideFeedback.isOutOfMoves(long))
        #expect(Self.sentence(long) == Self.outOfMovesText, "it hides the judgement of a failed check")
        Self.apply(.undo(tick: Self.nextTick(long)), to: &long)
        #expect(!VaultGuideFeedback.isOutOfMoves(long) && Self.sentence(long) == nil, "undo gives the move back")

        // cv-002, eight turns down: out of moves at the answer until the free check, which solves.
        var ring: ColorVaultsPlay = ColorVaultsPlay(level: try Self.entry("cv-002").level)
        Self.turn(&ring, 1, -1, times: 8)
        #expect(ring.moves == ring.level.budget)
        #expect(Self.sentence(ring) == Self.outOfMovesText)
        #expect(VaultGuideFeedback.hint(level: ring.level, play: ring, ladderLevel: 1) == .ready)
        Self.check(&ring)
        #expect(ring.outcome == .solved && !VaultGuideFeedback.isOutOfMoves(ring), "a solved play has ended")
        #expect(Self.sentence(ring) == Self.solvedText)

        // A failed check, then a turn: cleared with moves left, the shared text when it spends the last move.
        var failed: ColorVaultsPlay = ColorVaultsPlay(level: first)
        Self.turn(&failed, 1, -1, times: 5)
        Self.check(&failed)
        #expect(Self.sentence(failed) == "Chamber 1 shows hue 10 (diamond, two marks), wants hue 6 (square, one mark).")
        Self.turn(&failed, 1, -1)
        #expect(Self.sentence(failed) == nil, "a turn with moves left clears the sentence")
        Self.check(&failed)
        #expect(Self.sentence(failed) == "Chamber 1 shows hue 9 (diamond, one mark), wants hue 6 (square, one mark).")
        Self.turn(&failed, 1, -1)
        #expect(failed.outcome == .open)
        #expect(Self.sentence(failed) == Self.outOfMovesText, "the last move")

        // An impossible play ends at the check, also with the budget spent.
        let marked: ColorVaultsLevel = try VaultFixtures.cxClash()
        var ended: ColorVaultsPlay = ColorVaultsPlay(level: marked)
        Self.turn(&ended, 3, 1, times: marked.budget)
        #expect(Self.sentence(ended) == Self.outOfMovesText)
        Self.check(&ended)
        #expect(ended.outcome == .impossible && !VaultGuideFeedback.isOutOfMoves(ended))
        #expect(Self.sentence(ended) == Self.impossibleText)
    }

    // MARK: Hint levels (US3 scenario 6)

    /// The hint of `play` at `ladder`, for the play's own level.
    static func hint(_ play: ColorVaultsPlay, _ ladder: Int) -> VaultHint {
        VaultGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
    }

    /// The sentences of hint levels 1, 2 and 3 of `play`.
    static func hintTexts(_ play: ColorVaultsPlay) -> [String] {
        var texts: [String] = []
        for ladder in 1...3 { texts.append(VaultGuideFeedback.hintSentence(hint(play, ladder))) }
        return texts
    }

    @Test func hintLevelsNameTheWitness() throws {
        let level: ColorVaultsLevel = try Self.entry("cv-001").level
        var play: ColorVaultsPlay = ColorVaultsPlay(level: level)
        let six: HueStep = HueStep(wrapping: 6)
        #expect(Self.hint(play, 1) == .gate(1))
        #expect(Self.hint(play, 2) == .turn(1, direction: 1))
        #expect(Self.hint(play, 3) == .target(1, hue: six, turns: 3))
        #expect(Self.hintTexts(play) == [
            "Work on gate 1.", "Turn gate 1 up one hue (clockwise).",
            "Turn gate 1 until chamber 1 shows hue 6 (square, one mark): 3 turns.",
        ])
        // The ladder's range, and a level that is not the play's own (tasks P15).
        #expect(Self.hint(play, 0) == .none && Self.hint(play, -1) == .none)
        #expect(Self.hint(play, 4) == Self.hint(play, 3))
        let other: ColorVaultsLevel = try Self.entry("cv-002").level
        for ladder in 0...4 {
            #expect(VaultGuideFeedback.hint(level: other, play: play, ladderLevel: ladder) == .none, "\(ladder)")
        }
        #expect(VaultGuideFeedback.hintSentence(.none) == "")

        // One turn left reads "1 turn"; one turn past the answer the hint turns back, also after a failed check.
        Self.turn(&play, 1, 1, times: 2)
        #expect(Self.hintTexts(play)[2] == "Turn gate 1 until chamber 1 shows hue 6 (square, one mark): 1 turn.")
        Self.turn(&play, 1, 1, times: 2)
        let back: [String] = ["Work on gate 1.", "Turn gate 1 down one hue (counter-clockwise).",
                              "Turn gate 1 until chamber 1 shows hue 6 (square, one mark): 1 turn."]
        #expect(Self.hintTexts(play) == back)
        Self.check(&play)
        #expect(Self.hintTexts(play) == back)

        // A turn of −1 from the start: cv-021.
        let nest: ColorVaultsPlay = ColorVaultsPlay(level: try Self.entry("cv-021").level)
        #expect(Self.hintTexts(nest) == ["Work on gate 1.", "Turn gate 1 down one hue (counter-clockwise).",
                                         "Turn gate 1 until chamber 1 shows hue 9 (diamond, one mark): 5 turns."])

        // A tie of six turns goes up, on the first gate (cv-061) and on a later one (cv-042 after gate 1).
        let clash: ColorVaultsPlay = ColorVaultsPlay(level: try Self.entry("cv-061").level)
        #expect(Self.hintTexts(clash) == ["Work on gate 1.", "Turn gate 1 up one hue (clockwise).",
                                          "Turn gate 1 until chamber 1 shows hue 5 (triangle, three marks): 6 turns."])
        var shade: ColorVaultsPlay = ColorVaultsPlay(level: try Self.entry("cv-042").level)
        Self.turn(&shade, 1, 1, times: 2)
        #expect(Self.hintTexts(shade) == ["Work on gate 3.", "Turn gate 3 up one hue (clockwise).",
                                          "Turn gate 3 until chamber 3 shows hue 0 (circle, one mark): 6 turns."])
    }

    // MARK: Hints on all 100 levels (SC-R03G1607-004)

    @Test func levelTwoHintsSolveEveryLevel() throws {
        let curriculum: ColorVaultsCurriculum = try Self.loaded.get()
        var solved: Int = 0
        for entry in curriculum.entries {
            let level: ColorVaultsLevel = entry.level
            let turnable: [Int] = VaultFixtures.plainTurnable(level)
            var play: ColorVaultsPlay = ColorVaultsPlay(level: level)
            var followed: [DialTurn] = []
            var last: VaultHint = Self.hint(play, 2)
            while followed.count < level.budget, case .turn(let gate, let direction) = last {
                #expect(turnable.contains(gate), "\(level.id): gate \(gate) turns")
                #expect(Self.hint(play, 1) == .gate(gate), "\(level.id): the first level names the same gate")
                let move: DialTurn = try #require(DialTurn(control: gate, direction: direction), "\(level.id)")
                Self.turn(&play, gate, direction)
                followed.append(move)
                last = Self.hint(play, 2)
            }
            #expect(last == .ready, "\(level.id): \(last)")
            #expect(followed == entry.turns, "\(level.id): the hints follow the stored witness")
            Self.check(&play)
            #expect(play.outcome == .solved, "\(level.id)")
            #expect(play.moves <= level.budget, "\(level.id)")
            if play.outcome == .solved && play.moves <= level.budget { solved += 1 }
        }
        print("PROBE cv-hint-solves \(solved)/\(curriculum.entries.count)")
        #expect(solved == 100)
    }

    @Test func levelThreeNamesTheFinalHue() throws {
        let curriculum: ColorVaultsCurriculum = try Self.loaded.get()
        var named: Int = 0
        for entry in curriculum.entries {
            let answer: [Int] = VaultFixtures.plainHues(entry.level, entry.target)
            var play: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
            var right: Bool = true
            // At the start and before every later turn of the witness.
            for index in 0..<entry.turns.count {
                let gate: Int = entry.turns[index].control
                var left: Int = 0
                for later in index..<entry.turns.count where entry.turns[later].control == gate { left += 1 }
                let expected: VaultHint = .target(gate, hue: HueStep(wrapping: answer[gate]), turns: left)
                let hint: VaultHint = Self.hint(play, 3)
                #expect(hint == expected, "\(entry.level.id) before turn \(index + 1)")
                let noun: String = left == 1 ? "turn" : "turns"
                #expect(VaultGuideFeedback.hintSentence(hint) == "Turn gate \(gate) until chamber \(gate) shows "
                        + "\(Self.hueName(answer[gate])): \(left) \(noun).", "\(entry.level.id)")
                if hint != expected { right = false }
                Self.turn(&play, gate, entry.turns[index].direction)
                // When a gate's turns are done, its room shows the named hue.
                if left == 1 {
                    #expect(VaultFixtures.plainHues(entry.level, play.setting)[gate] == answer[gate],
                            "\(entry.level.id) gate \(gate)")
                }
            }
            if right { named += 1 }
        }
        print("PROBE cv-hint-targets \(named)/\(curriculum.entries.count)")
        #expect(named == 100)
    }

    // MARK: Special hints (US3 scenario 7, FR-R03G1607-007)

    /// Checks that hint levels 1 … 3 of `play` all give `expected` with `text`.
    static func expectHint(_ play: ColorVaultsPlay, _ expected: VaultHint, _ text: String) {
        for ladder in 1...3 {
            let hint: VaultHint = hint(play, ladder)
            #expect(hint == expected, "\(play.level.id) level \(ladder)")
            #expect(VaultGuideFeedback.hintSentence(hint) == text, "\(play.level.id) level \(ladder)")
        }
    }

    @Test func specialHints() throws {
        let first: VaultCurriculumEntry = try Self.entry("cv-001")
        // Already solving, then solved.
        var play: ColorVaultsPlay = Self.atAnswer(first)
        Self.expectHint(play, .ready, Self.readyText)
        Self.check(&play)
        Self.expectHint(play, .solved, "The vault is open.")
        #expect(Self.hint(play, 0) == .none, "no hint was asked for")

        // Not enough moves: from the start the answer is 3 turns away; pairs of turns spend moves and return.
        var pairs: ColorVaultsPlay = ColorVaultsPlay(level: first.level)
        for spent in [0, 2, 4] {
            #expect(pairs.moves == spent)
            #expect(Self.hint(pairs, 3) == .target(1, hue: HueStep(wrapping: 6), turns: 3), "\(7 - spent) moves left")
            Self.turn(&pairs, 1, 1)
            Self.turn(&pairs, 1, -1)
        }
        #expect(pairs.moves == 6 && pairs.setting == first.level.startSetting)
        Self.expectHint(pairs, .notEnoughMoves, Self.notEnoughText)

        // No answer in time: a solver budget of one node.
        let start: ColorVaultsPlay = ColorVaultsPlay(level: first.level)
        for ladder in 1...3 {
            let hint: VaultHint = VaultGuideFeedback.hint(level: first.level, play: start, ladderLevel: ladder,
                                                          budget: 1)
            #expect(hint == .undecided, "level \(ladder)")
            #expect(VaultGuideFeedback.hintSentence(hint) == Self.undecidedText)
        }

        // No setting solves the marked level: unsolvable before the check, impossible after it.
        var marked: ColorVaultsPlay = ColorVaultsPlay(level: try VaultFixtures.cxClash())
        Self.expectHint(marked, .unsolvable, Self.impossibleText)
        Self.check(&marked)
        Self.expectHint(marked, .impossible, Self.impossibleText)

        // The shared sentences (spec §Invalid actions).
        #expect(VaultGuideFeedback.nothingToAcknowledge == "Nothing to acknowledge.")
        #expect(VaultGuideFeedback.nothingToAcknowledge == GuideSentences.nothingToAcknowledge)
        #expect(VaultGuideFeedback.outOfMovesSentence == Self.outOfMovesText)
        #expect(VaultGuideFeedback.outOfMovesSentence == GuideSentences.outOfMoves)
        #expect(Self.notEnoughText == GuideSentences.notEnoughMoves)
        #expect(Self.undecidedText == GuideSentences.noAnswerInTime)
    }

    // MARK: Hints change nothing (FR-R03G1607-006)

    @Test func hintsChangeNothing() throws {
        let shade: VaultCurriculumEntry = try Self.entry("cv-042")
        var moved: ColorVaultsPlay = ColorVaultsPlay(level: shade.level)
        Self.turn(&moved, 1, 1)
        var failed: ColorVaultsPlay = moved
        Self.check(&failed)
        var solved: ColorVaultsPlay = Self.atAnswer(shade)
        Self.check(&solved)
        let plays: [ColorVaultsPlay] = [ColorVaultsPlay(level: shade.level), moved, failed, Self.atAnswer(shade),
                                        solved]
        for index in 0..<plays.count {
            let play: ColorVaultsPlay = plays[index]
            let setting: VaultSetting = play.setting
            let moves: Int = play.moves
            let fingerprint: String = play.fingerprint
            for ladder in 0...4 {
                let hint: VaultHint = Self.hint(play, ladder)
                #expect(Self.hint(play, ladder) == hint, "play \(index): the same hint again")
                #expect(play.setting == setting && play.moves == moves, "play \(index) level \(ladder)")
                #expect(play.fingerprint == fingerprint, "play \(index) level \(ladder)")
            }
        }

        // The shared ladder as the shared session drives it: an accepted turn, undo, redo or restart resets it, a
        // check does not. The reset itself is the caller's; here it shows that the next hint starts at the gate again.
        var ladder: HintLadder = HintLadder()
        for level in 1...3 {
            ladder = ladder.advanced()
            #expect(ladder.level == level && ladder.aided == (level == 3))
        }
        Self.check(&moved)
        #expect(Self.hint(moved, ladder.level) == .target(1, hue: HueStep(wrapping: 9), turns: 1), "a check keeps it")
        let tick: Int = Self.nextTick(moved)
        let actions: [ColorVaultsAction] = [.turn(gate: "g3", direction: 1, tick: tick), .undo(tick: tick + 1),
                                            .redo(tick: tick + 2), .restart(tick: tick + 3)]
        for action in actions {
            Self.apply(action, to: &moved)
            ladder = ladder.reset()
            #expect(ladder.level == 0 && ladder.aided, "\(action): level 0, still aided")
            #expect(Self.hint(moved, ladder.level) == .none, "\(action): no hint until asked")
            ladder = ladder.advanced()
            #expect(Self.hint(moved, ladder.level) == .gate(1), "\(action): the ladder starts again")
        }
    }

    // MARK: Room hints (T-R03G1607-014, FR-R03G1607-009)

    /// A readout of one chamber record of hue `hue`, lit or dark, with the stored target `target` (−1 none, 12 dark).
    static func readout(hue: Int, lit: Bool, target: Int) throws -> VaultReadout {
        let step: HueStep = HueStep(wrapping: hue)
        let wanted: VaultTarget = try #require(VaultTarget(stored: target))
        var holds: Bool?
        if target == 12 { holds = !lit }
        if target >= 0 && target < 12 { holds = lit && hue == target }
        let chamber: VaultChamberReadout = VaultChamberReadout(parent: nil, depth: 0, hue: step, glyph: step.glyph,
                                                               isLit: lit, target: wanted, targetHolds: holds)
        return VaultReadout(chambers: [chamber], gates: [], clashes: [])
    }

    /// The hint of data-model §Room hint, counted round the ring one hue at a time.
    static func expectedRoomHint(hue: Int, lit: Bool, target: Int) -> String? {
        if target < 0 { return nil }
        if target == 12 { return lit ? "Needs darkness." : nil }
        if hue == target { return lit ? nil : "Needs light." }
        var up: Int = 0
        while (hue + up) % 12 != target { up += 1 }
        return up <= 6 ? "Raise the hue by \(up)." : "Lower the hue by \(12 - up)."
    }

    @Test func roomHintsOfEveryCase() throws {
        // Every record: 12 hues, lit or dark, no target, 12 hue targets or a star.
        var texts: Set<String> = []
        for hue in 0..<12 {
            for lit in [true, false] {
                for target in -1...12 {
                    let record: VaultReadout = try Self.readout(hue: hue, lit: lit, target: target)
                    let hint: String? = VaultGuideFeedback.roomHint(0, readout: record)
                    #expect(hint == Self.expectedRoomHint(hue: hue, lit: lit, target: target),
                            "hue \(hue), lit \(lit), target \(target)")
                    if let hint { texts.insert(hint) }
                }
            }
        }
        // Raise by 1 … 6, lower by 1 … 5, light and darkness.
        #expect(texts.count == 13)
        #expect(!texts.contains("Lower the hue by 6."), "a tie of six raises")
        // Written out: the tie, a dark room with a wrong hue, the right hue in the dark, a leak.
        let tie: VaultReadout = try Self.readout(hue: 9, lit: true, target: 3)
        #expect(VaultGuideFeedback.roomHint(0, readout: tie) == "Raise the hue by 6.")
        let wrongDark: VaultReadout = try Self.readout(hue: 1, lit: false, target: 11)
        #expect(VaultGuideFeedback.roomHint(0, readout: wrongDark) == "Lower the hue by 2.")
        let rightDark: VaultReadout = try Self.readout(hue: 11, lit: false, target: 11)
        #expect(VaultGuideFeedback.roomHint(0, readout: rightDark) == "Needs light.")
        let leak: VaultReadout = try Self.readout(hue: 0, lit: true, target: 12)
        #expect(VaultGuideFeedback.roomHint(0, readout: leak) == "Needs darkness.")
        for outside in [-1, 1, Int.max] {
            #expect(VaultGuideFeedback.roomHint(outside, readout: leak) == nil, "chamber \(outside)")
        }

        // Counterexamples 1 and 2 on their levels.
        var past: ColorVaultsPlay = Self.atAnswer(try Self.entry("cv-001"))
        Self.turn(&past, 1, 1)
        let pastReadout: VaultReadout = ColorVaultsField.readout(past.level, past.setting)
        #expect(VaultGuideFeedback.roomHint(1, readout: pastReadout) == "Lower the hue by 1.")
        #expect(VaultGuideFeedback.roomHint(0, readout: pastReadout) == nil, "the outer vault has no target")
        var leaking: ColorVaultsPlay = ColorVaultsPlay(level: try Self.entry("cv-042").level)
        Self.turn(&leaking, 1, 1, times: 2)
        let leakReadout: VaultReadout = ColorVaultsField.readout(leaking.level, leaking.setting)
        #expect(VaultGuideFeedback.roomHint(1, readout: leakReadout) == nil, "room 1 holds")
        #expect(VaultGuideFeedback.roomHint(3, readout: leakReadout) == "Needs darkness.")

        // The campaign: hints at the 100 starts, none at any answer.
        let curriculum: ColorVaultsCurriculum = try Self.loaded.get()
        var counts: [String: Int] = [:]
        for entry in curriculum.entries {
            let level: ColorVaultsLevel = entry.level
            let start: VaultReadout = ColorVaultsField.readout(level, level.startSetting)
            let answer: VaultReadout = ColorVaultsField.readout(level, entry.target)
            let hues: [Int] = VaultFixtures.plainHues(level, level.startSetting)
            let lit: [Bool] = VaultFixtures.plainLit(level, level.startSetting)
            for chamber in 0..<hues.count {
                let hint: String? = VaultGuideFeedback.roomHint(chamber, readout: start)
                #expect(hint == Self.expectedRoomHint(hue: hues[chamber], lit: lit[chamber],
                                                      target: level.targets[chamber]), "\(level.id) room \(chamber)")
                #expect(VaultGuideFeedback.roomHint(chamber, readout: answer) == nil,
                        "\(level.id) room \(chamber) at the answer")
                if let hint { counts[hint.hasPrefix("Needs") ? hint : String(hint.prefix(5)), default: 0] += 1 }
            }
        }
        #expect(counts == ["Raise": 109, "Lower": 84, "Needs darkness.": 5, "Needs light.": 1])
    }
}
