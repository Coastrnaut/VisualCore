// ColorAlchemySpiresFeedbackTests — feature R03-G05-07 T-R03G0507-010 (agent C) (FR-R03G0507-005 … 007;
// SC-R03G0507-003, 004; US3 scenarios 1 … 6; clarification 3; edge cases "Hint on a solved or failed play", "Hint
// past the solver budget", "Unsolvable", "A hint on a fixed spire or a rock", "A witness whose first move is a lift
// and whose target for that plinth is empty"; research D5, D6; plan A4; contracts/guide.md §ColorAlchemySpiresCore).
// The guide feedback of Color Alchemy Spires (`SpireGuideFeedback`, `SpireHint`): one sentence per status kind
// (beams, hues, kinds, rows, columns and levels numbered from 1; cells named by their label with the first letter
// lower-cased after the start of a sentence; `playing` → nil), 5 of 5 kinds:
// - constructed statuses: on the in-test level "cas-07-hue" (2 × 2 plinths, one kind of turn 3, beam 1 from hue 0 to
//   3, beam 2 from hue 0 to 6) the stacks A . / . A make beam 2 arrive at raw hue 3 where it needs raw hue 6, so
//   `wrongHue(beam: 1)` reads "Beam 2 arrives at hue 4 but needs hue 7." (US3 scenario 1 exactly); on cas-001 the
//   stacks B B B / A . A with `conflict((1, 2), 0)` read "Plinth row 1 column 2 and plinth row 1 column 3 both hold
//   kind 2 at level 1." (US3 scenario 2 exactly); fixed spires are named "fixed spire row r column c" (cas-041, and
//   cas-061 at level 2); solved, out of moves (the shared text) and impossible have their fixed sentences;
// - plays that really produce each kind: cas-001 committed at its start (beam 1 arrives at hue 6 but needs hue 10),
//   cas-001 rebuilt to B B A / A . A (both beams arrive, plinths row 1 columns 1 and 2 both hold kind 2), cas-001 at
//   its witness target (solved), cas-001 with every move spent away from the answer (out of moves), "cas-07-hue"
//   marked `certifiedImpossible` (impossible).
// Hint levels 1 … 3 on cas-001, cas-041 and cas-081 name the plinth of the first move of the witness solved from the
// current stacks, that move (place of kind k + 1, or lift of the top disc) and that plinth's target stack bottom to top
// with its share of the witness's moves (clarification 3), with pinned sentences derived from the authored recipes
// (cas-001: place an A in the gap; cas-041: lift the B of plinth row 1 column 1 first; cas-081: lift the B of plinth
// row 3 column 1, then place an A there); on all 100 catalog levels from their start the level-1, 2 and 3 hints equal
// the witness's first plinth, first move and that plinth's target and share, and making the level-2 hint's move and
// asking again, repeatedly, then checking at the ready hint, solves the level within its budget in exactly the
// witness's move count (SC-R03G0507-004, plan A4: following the level-3 target whole could be refused `trayEmpty`;
// `PROBE hint-solves 100/100`). The special hints (ready, not enough moves (both sides of the bound on cas-041),
// solved, failed, unsolvable on the in-test level "cas-07-unsolvable" whose only disc cannot reach the target) have
// their fixed sentences, and the undecided sentence is checked on the value alone (the hint API takes no solver
// budget). A hint never names a fixed spire or a rock and never changes the play's state, fingerprint or move count.
// Mirrors Harmonic Archipelago's R03-G04-07 and Prism Symphony's R03-G03-07 feedback tests. Explicit types, plain
// loops; one bounded solve per hint; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let solvedText: String = "Every beam arrives: solved."
    static let outOfMovesText: String = "Out of moves \u{2014} undo or restart to keep playing"
    static let noStackingText: String = "No stacking brings every beam to its hue."
    static let readyText: String = "Every beam would arrive: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."
    static let solvedHintText: String = "The beams are solved."

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<SpireCurriculum, SpireCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<SpireCurriculum, SpireCurriculumError> {
        do throws(SpireCurriculumError) {
            return .success(try SpireCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> SpireCurriculumEntry {
        let curriculum: SpireCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    // MARK: In-test levels

    /// A 2 × 2 board of empty plinths, one disc kind of turn 3 (`count` discs), a row beam per entry of `targets`
    /// (row r from hue 0 to `targets[r]`), budget 6.
    static func smallLevel(id: String, count: Int, targets: [Int],
                           impossible: Bool = false) throws -> ColorAlchemySpiresLevel {
        var cells: [SpireCell] = []
        for _ in 0..<4 { cells.append(SpireCell(kind: .plinth, stack: [])) }
        var beams: [SpireBeam] = []
        for row in 0..<targets.count {
            beams.append(SpireBeam(axis: .row, index: row, height: 0, source: HueStep(wrapping: 0),
                                   target: HueStep(wrapping: targets[row])))
        }
        return try ColorAlchemySpiresLevel(id: id, rows: 2, columns: 2, heights: 1, cells: cells,
                                           tray: [DiscKind(transfer: 3, count: count)], beams: beams, budget: 6,
                                           certifiedImpossible: impossible)
    }

    // MARK: Helpers

    /// The lower-case label of `cell` as a hint or a second sentence part names it: "plinth row r column c", "fixed
    /// spire row r column c" or "rock row r column c" (r and c from 1), computed here from the grid.
    static func label(_ cell: Int, _ level: ColorAlchemySpiresLevel) -> String {
        let place: String = "row \(cell / level.columns + 1) column \(cell % level.columns + 1)"
        switch level.cells[cell].kind {
        case .plinth: return "plinth " + place
        case .fixed: return "fixed spire " + place
        case .rock: return "rock " + place
        }
    }

    /// The witness the solver finds from the play's current stacks.
    static func witness(_ play: ColorAlchemySpiresPlay) throws -> SpireWitness {
        let result: SpireSolverResult = try ColorAlchemySpiresSolver.solve(play.level, start: play.state.stacks)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// The three hints a witness gives (clarification 3): its first move's plinth, that move (kind nil for a lift),
    /// and that plinth's target stack with the witness's moves on it.
    static func expectedHints(_ witness: SpireWitness) throws -> [SpireHint] {
        let first: SpireMove = try #require(witness.moves.first, "a witness of a non-solving board has a move")
        let cell: Int
        let kind: Int?
        switch first {
        case .place(let placed, let placedKind):
            cell = placed
            kind = placedKind
        case .lift(let lifted):
            cell = lifted
            kind = nil
        }
        var share: Int = 0
        for move in witness.moves {
            switch move {
            case .place(let other, _), .lift(let other):
                if other == cell { share += 1 }
            }
        }
        return [.plinth(cell: cell), .move(cell: cell, kind: kind),
                .target(cell: cell, stack: witness.target.cells[cell], moves: share)]
    }

    /// The sentence of a plinth, move or target hint, written here from US3 scenario 4; nil for any other hint.
    static func expectedSentence(_ hint: SpireHint, _ level: ColorAlchemySpiresLevel) -> String? {
        switch hint {
        case .plinth(let cell):
            return "Work on \(label(cell, level))."
        case .move(let cell, let kind):
            if let kind { return "Place a kind \(kind + 1) disc on \(label(cell, level))." }
            return "Lift the top disc of \(label(cell, level))."
        case .target(let cell, let stack, let moves):
            let count: String = moves == 1 ? "1 move" : "\(moves) moves"
            if stack.isEmpty { return "Make \(label(cell, level)) empty (\(count))." }
            var kinds: [String] = []
            for kind in stack { kinds.append("kind \(kind + 1)") }
            return "Make \(label(cell, level)) hold \(kinds.joined(separator: ", then ")) (\(count))."
        default:
            return nil
        }
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: ColorAlchemySpiresAction, to play: inout ColorAlchemySpiresPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// The play action of a puzzle move at `tick`.
    static func action(_ move: SpireMove, tick: Int) -> ColorAlchemySpiresAction {
        switch move {
        case .place(let cell, let kind): return .place(cell: cell, kind: kind, tick: tick)
        case .lift(let cell): return .lift(cell: cell, tick: tick)
        }
    }

    /// A play of `level` with `moves` moves spent alternately lifting the top disc of `cell` (a plinth holding a
    /// disc of `kind` on top at the start) and placing it back; returns the play and the next free tick.
    static func spending(_ level: ColorAlchemySpiresLevel, cell: Int, kind: Int,
                         moves: Int) -> (ColorAlchemySpiresPlay, Int) {
        var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
        var tick: Int = 1
        while tick <= moves {
            if tick % 2 == 1 {
                apply(.lift(cell: cell, tick: tick), to: &play)
            } else {
                apply(.place(cell: cell, kind: kind, tick: tick), to: &play)
            }
            tick += 1
        }
        return (play, moves + 1)
    }

    /// The sentence of the play's current status.
    static func sentence(_ play: ColorAlchemySpiresPlay) -> String? {
        SpireGuideFeedback.sentence(for: play.state.status, level: play.level, stacks: play.state.stacks)
    }

    /// The hint at `ladder`, checked not to change the play and never to name a rock or a fixed spire.
    static func hint(_ ladder: Int, _ play: ColorAlchemySpiresPlay) -> SpireHint {
        let before: ColorAlchemySpiresState = play.state
        let hint: SpireHint = SpireGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
        #expect(play.state == before, "a hint changes nothing")
        #expect(play.state.fingerprint == before.fingerprint)
        #expect(play.state.movesSpent == before.movesSpent)
        let level: ColorAlchemySpiresLevel = play.level
        var named: Int? = nil
        switch hint {
        case .plinth(let cell): named = cell
        case .move(let cell, _): named = cell
        case .target(let cell, _, _): named = cell
        default: break
        }
        if let named {
            #expect(level.isBuildable(named), "\(level.id): the hint names plinth \(named)")
        }
        return hint
    }

    /// The sentence of `hint` on `level`.
    static func text(_ hint: SpireHint, _ level: ColorAlchemySpiresLevel) -> String {
        SpireGuideFeedback.hintSentence(hint, level: level)
    }

    // MARK: Status sentences (SC-R03G0507-003, FR-R03G0507-005)

    @Test func everyStatusKindHasItsSentence() throws {
        // US3 scenario 1: beam 2 arrives at raw hue 3 and needs raw hue 6.
        let hue: ColorAlchemySpiresLevel = try Self.smallLevel(id: "cas-07-hue", count: 2, targets: [3, 6])
        let hueStacks: SpireStacks = SpireStacks(cells: [[0], [], [], [0]])
        let hueJudgement: SpireJudgement = ColorAlchemySpiresField.judge(hue, stacks: hueStacks)
        #expect(hueJudgement.reason == .wrongHue(beam: 1), "beam 1 arrives, beam 2 does not")
        #expect(hueJudgement.arrivals.count == 2 && hueJudgement.arrivals[1].rawValue == 3)
        #expect(SpireGuideFeedback.sentence(for: .blocked(.wrongHue(beam: 1)), level: hue, stacks: hueStacks)
                == "Beam 2 arrives at hue 4 but needs hue 7.")

        // US3 scenario 2 and the other kinds on cas-001 (2 × 3; A = kind 1 of turn 4, B = kind 2 of turn 5).
        let first: ColorAlchemySpiresLevel = try Self.entry("cas-001").level
        #expect(first.rows == 2 && first.columns == 3, "cas-001 shape")
        let start: SpireStacks = first.startStacks
        let pair: SpireConflict = SpireConflict(pair: CellPair(first: 1, second: 2), height: 0)
        let clash: SpireStacks = SpireStacks(cells: [[1], [1], [1], [0], [], [0]])
        let cases: [(SpireStatus, SpireStacks, String)] = [
            (.solved, start, Self.solvedText),
            (.blocked(.wrongHue(beam: 0)), start, "Beam 1 arrives at hue 6 but needs hue 10."),
            (.blocked(.conflict(pair)), clash,
             "Plinth row 1 column 2 and plinth row 1 column 3 both hold kind 2 at level 1."),
            (.failed(.noMovesLeft), start, Self.outOfMovesText),
            (.failed(.impossible), start, Self.noStackingText),
        ]
        var kinds: Set<String> = []
        for (status, stacks, text) in cases {
            let sentence: String? = SpireGuideFeedback.sentence(for: status, level: first, stacks: stacks)
            #expect(sentence == text, "\(status.canonicalText) on cas-001")
            switch status {
            case .solved: kinds.insert("solved")
            case .blocked(.wrongHue): kinds.insert("wrongHue")
            case .blocked(.conflict): kinds.insert("conflict")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            case .playing: break
            }
        }
        #expect(kinds.count == 5, "5 of 5 status kinds")
        #expect(SpireGuideFeedback.sentence(for: .playing, level: first, stacks: start) == nil)
    }

    @Test func conflictSentencesNameFixedSpiresAndLevels() throws {
        // cas-041 row 1: ". F:C . C" (kinds A, B, C = 1, 2, 3): a C beside the fixed C at level 1.
        let fixed: ColorAlchemySpiresLevel = try Self.entry("cas-041").level
        #expect(fixed.columns == 4 && fixed.cells[1].kind == .fixed && fixed.cells[1].stack == [2], "cas-041 shape")
        var west: [[Int]] = fixed.startStacks.cells
        west[0] = [2]
        #expect(SpireGuideFeedback.sentence(
            for: .blocked(.conflict(SpireConflict(pair: CellPair(first: 0, second: 1), height: 0))), level: fixed,
            stacks: SpireStacks(cells: west))
                == "Plinth row 1 column 1 and fixed spire row 1 column 2 both hold kind 3 at level 1.")
        var east: [[Int]] = fixed.startStacks.cells
        east[2] = [2]
        #expect(SpireGuideFeedback.sentence(
            for: .blocked(.conflict(SpireConflict(pair: CellPair(first: 1, second: 2), height: 0))), level: fixed,
            stacks: SpireStacks(cells: east))
                == "Fixed spire row 1 column 2 and plinth row 1 column 3 both hold kind 3 at level 1.")
        // cas-061 row 2: "R F:AB BA R": two B on top, at level 2, beside the fixed A B.
        let stacked: ColorAlchemySpiresLevel = try Self.entry("cas-061").level
        #expect(stacked.columns == 4 && stacked.heights == 2 && stacked.cells[5].kind == .fixed, "cas-061 shape")
        #expect(stacked.cells[5].stack == [0, 1], "cas-061 fixed spire holds A then B")
        var top: [[Int]] = stacked.startStacks.cells
        top[6] = [1, 1]
        #expect(SpireGuideFeedback.sentence(
            for: .blocked(.conflict(SpireConflict(pair: CellPair(first: 5, second: 6), height: 1))), level: stacked,
            stacks: SpireStacks(cells: top))
                == "Fixed spire row 2 column 2 and plinth row 2 column 3 both hold kind 2 at level 2.")
    }

    @Test func playedStatusesGiveTheirSentences() throws {
        let entry: SpireCurriculumEntry = try Self.entry("cas-001")
        let level: ColorAlchemySpiresLevel = entry.level
        try #require(level.budget >= 4, "cas-001 leaves room for the conflict rebuild")
        var kinds: Set<String> = []
        // Wrong hue: the start committed (row 1 reads B . B: 7 + 5 + 5 = hue 5, needs 9).
        var start: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
        Self.apply(.commit(tick: 1), to: &start)
        #expect(start.state.status == .blocked(.wrongHue(beam: 0)))
        #expect(Self.sentence(start) == "Beam 1 arrives at hue 6 but needs hue 10.")
        if case .blocked(.wrongHue) = start.state.status { kinds.insert("wrongHue") }
        // Conflict: B B A / A . A makes both beams arrive while plinths 1 and 2 of row 1 both hold B.
        var clash: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
        Self.apply(.lift(cell: 2, tick: 1), to: &clash)
        Self.apply(.place(cell: 1, kind: 1, tick: 2), to: &clash)
        Self.apply(.place(cell: 2, kind: 0, tick: 3), to: &clash)
        Self.apply(.commit(tick: 4), to: &clash)
        let pair: SpireConflict = SpireConflict(pair: CellPair(first: 0, second: 1), height: 0)
        #expect(clash.state.status == .blocked(.conflict(pair)))
        #expect(Self.sentence(clash) == "Plinth row 1 column 1 and plinth row 1 column 2 both hold kind 2 at level 1.")
        if case .blocked(.conflict) = clash.state.status { kinds.insert("conflict") }
        // Solved: the witness and a commit.
        var solved: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
        var tick: Int = 1
        for move in entry.moves {
            Self.apply(Self.action(move, tick: tick), to: &solved)
            tick += 1
        }
        Self.apply(.commit(tick: tick), to: &solved)
        #expect(solved.state.status == .solved)
        #expect(Self.sentence(solved) == Self.solvedText)
        if solved.state.status == .solved { kinds.insert("solved") }
        // Out of moves: every move spent lifting and replacing the B of plinth row 1 column 1, then a commit.
        let spentStart: (ColorAlchemySpiresPlay, Int) = Self.spending(level, cell: 0, kind: 1, moves: level.budget)
        var failed: ColorAlchemySpiresPlay = spentStart.0
        Self.apply(.commit(tick: spentStart.1), to: &failed)
        #expect(failed.state.status == .failed(.noMovesLeft))
        #expect(Self.sentence(failed) == Self.outOfMovesText)
        if failed.state.status == .failed(.noMovesLeft) { kinds.insert("noMovesLeft") }
        // Impossible: a level marked certifiedImpossible fails on any commit.
        let marked: ColorAlchemySpiresLevel = try Self.smallLevel(id: "cas-07-impossible", count: 2, targets: [3, 6],
                                                                  impossible: true)
        var impossible: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: marked)
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        #expect(Self.sentence(impossible) == Self.noStackingText)
        if impossible.state.status == .failed(.impossible) { kinds.insert("impossible") }
        #expect(kinds.count == 5, "5 of 5 status kinds produced by plays: \(kinds.sorted())")
        #expect(Self.sentence(ColorAlchemySpiresPlay(level: level)) == nil, "playing gives no sentence")
    }

    // MARK: Hint levels (US3 scenario 4, FR-R03G0507-006)

    /// Checks hint levels 0 … 4 of `play` against the witness solved from its current stacks; returns the level-1,
    /// 2 and 3 sentences.
    @discardableResult
    static func checkHintLevels(_ play: ColorAlchemySpiresPlay, name: String) throws -> [String] {
        let level: ColorAlchemySpiresLevel = play.level
        let expected: [SpireHint] = try Self.expectedHints(try Self.witness(play))
        #expect(Self.hint(0, play) == .none, "\(name) level 0 shows nothing")
        #expect(Self.text(.none, level) == "")
        var sentences: [String] = []
        for ladder in 1...3 {
            let hint: SpireHint = Self.hint(ladder, play)
            #expect(hint == expected[ladder - 1], "\(name) level \(ladder) is \(hint)")
            let sentence: String = Self.text(hint, level)
            #expect(sentence == Self.expectedSentence(expected[ladder - 1], level), "\(name) level \(ladder)")
            sentences.append(sentence)
        }
        #expect(Self.hint(4, play) == expected[2], "\(name): a ladder above 3 is level 3")
        return sentences
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentStacks() throws {
        // cas-001 (B . B / A . A): place an A in the gap of row 1.
        let first: SpireCurriculumEntry = try Self.entry("cas-001")
        let firstPlay: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: first.level)
        let firstTexts: [String] = try Self.checkHintLevels(firstPlay, name: "cas-001 start")
        #expect(firstTexts == ["Work on plinth row 1 column 2.", "Place a kind 1 disc on plinth row 1 column 2.",
                               "Make plinth row 1 column 2 hold kind 1 (1 move)."])

        // cas-041 (B F:C B . / C . F:C . / R B R .): the Bs of row 1 come off first, then a C and a B go on.
        let fixed: SpireCurriculumEntry = try Self.entry("cas-041")
        var fixedPlay: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: fixed.level)
        let fixedTexts: [String] = try Self.checkHintLevels(fixedPlay, name: "cas-041 start")
        #expect(fixedTexts == ["Work on plinth row 1 column 1.", "Lift the top disc of plinth row 1 column 1.",
                               "Make plinth row 1 column 1 empty (1 move)."])
        Self.apply(.lift(cell: 0, tick: 1), to: &fixedPlay)
        let secondLift: [String] = try Self.checkHintLevels(fixedPlay, name: "cas-041 after one lift")
        #expect(secondLift[2] == "Make plinth row 1 column 3 empty (1 move).")
        Self.apply(.lift(cell: 2, tick: 2), to: &fixedPlay)
        let placing: [String] = try Self.checkHintLevels(fixedPlay, name: "cas-041 after both lifts")
        #expect(placing == ["Work on plinth row 1 column 4.", "Place a kind 3 disc on plinth row 1 column 4.",
                            "Make plinth row 1 column 4 hold kind 3 (1 move)."])

        // cas-081 (wide board): the B of plinth row 3 column 1 is lifted and an A placed there.
        let wide: SpireCurriculumEntry = try Self.entry("cas-081")
        let widePlay: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: wide.level)
        let wideTexts: [String] = try Self.checkHintLevels(widePlay, name: "cas-081 start")
        #expect(wideTexts == ["Work on plinth row 3 column 1.", "Lift the top disc of plinth row 3 column 1.",
                              "Make plinth row 3 column 1 hold kind 1 (2 moves)."])

        // A blocked commit keeps the stacks, so the hint is the one from the start.
        var blocked: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: first.level)
        Self.apply(.commit(tick: 1), to: &blocked)
        if case .blocked = blocked.state.status {} else {
            Issue.record("cas-001 start commit: \(blocked.state.status)")
        }
        let blockedTexts: [String] = try Self.checkHintLevels(blocked, name: "cas-001 blocked")
        #expect(blockedTexts == firstTexts)
    }

    // MARK: Hints on all 100 levels (SC-R03G0507-004, plan A4)

    @Test func levelTwoHintsSolveEveryCatalogLevel() throws {
        let curriculum: SpireCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        var targetsMatched: Int = 0
        for entry in curriculum.entries {
            let level: ColorAlchemySpiresLevel = entry.level
            var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
            // At the start: the three hints are the witness's first plinth, first move, and that plinth's target.
            let witness: SpireWitness = try Self.witness(play)
            let expected: [SpireHint] = try Self.expectedHints(witness)
            var matched: Bool = true
            for ladder in 1...3 {
                let hint: SpireHint = Self.hint(ladder, play)
                if hint != expected[ladder - 1] {
                    matched = false
                    Issue.record("\(level.id) level \(ladder): \(hint), expected \(expected[ladder - 1])")
                }
                let sentence: String = Self.text(hint, level)
                #expect(sentence == Self.expectedSentence(hint, level), "\(level.id) level \(ladder): \(sentence)")
            }
            if matched { targetsMatched += 1 }
            // Follow the level-2 hint, asking again after every move, until it says the stacks are ready.
            var tick: Int = 0
            var committed: Bool = false
            following: for _ in 0...level.budget {
                let hint: SpireHint = Self.hint(2, play)
                switch hint {
                case .move(let cell, let kind):
                    tick += 1
                    var action: ColorAlchemySpiresAction = .lift(cell: cell, tick: tick)
                    if let kind { action = .place(cell: cell, kind: kind, tick: tick) }
                    if case .failure(let rejected) = play.apply(action) {
                        Issue.record("\(level.id): hinted move \(action) refused: \(rejected)")
                        break following
                    }
                case .ready:
                    #expect(Self.text(hint, level) == Self.readyText)
                    tick += 1
                    _ = play.apply(.commit(tick: tick))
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
            #expect(play.state.movesSpent == witness.moveCount, "\(level.id) in the witness's move count")
            if play.state.status == .solved { solvedCount += 1 }
        }
        print("PROBE hint-solves \(solvedCount)/\(curriculum.entries.count)")
        print("PROBE hint-targets \(targetsMatched)/\(curriculum.entries.count)")
        #expect(solvedCount == 100)
        #expect(targetsMatched == 100)
    }

    // MARK: Special hints (US3 scenarios 5, 6; FR-R03G0507-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: SpireCurriculumEntry = try Self.entry("cas-001")
        let level: ColorAlchemySpiresLevel = first.level
        // Ready: the stacks already solve.
        var ready: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
        var tick: Int = 1
        for move in first.moves {
            Self.apply(Self.action(move, tick: tick), to: &ready)
            tick += 1
        }
        for ladder in 1...3 {
            let hint: SpireHint = Self.hint(ladder, ready)
            #expect(hint == .ready, "ready at level \(ladder)")
            #expect(Self.text(hint, level) == Self.readyText)
        }
        // Solved: the hint refuses with its sentence.
        Self.apply(.commit(tick: tick), to: &ready)
        #expect(ready.state.status == .solved)
        for ladder in 1...3 {
            let hint: SpireHint = Self.hint(ladder, ready)
            #expect(hint == .solved, "solved at level \(ladder)")
            #expect(Self.text(hint, level) == Self.solvedHintText)
        }
        // Not enough moves: no move left and the answer still differs.
        let spentStart: (ColorAlchemySpiresPlay, Int) = Self.spending(level, cell: 0, kind: 1, moves: level.budget)
        var spent: ColorAlchemySpiresPlay = spentStart.0
        #expect(spent.state.status == .playing)
        #expect(spent.state.movesSpent == level.budget)
        for ladder in 1...3 {
            let hint: SpireHint = Self.hint(ladder, spent)
            #expect(hint == .notEnoughMoves, "not enough moves at level \(ladder)")
            #expect(Self.text(hint, level) == Self.notEnoughText)
        }
        // Both sides of the bound on cas-041 (4 witness moves from its start): lifting and replacing the B of plinth
        // row 3 column 2 spends moves in pairs and keeps the start stacks.
        let fixed: ColorAlchemySpiresLevel = try Self.entry("cas-041").level
        #expect(fixed.startStacks.cells[9] == [1], "cas-041 plinth row 3 column 2 holds a B")
        var sawShort: Bool = false
        var sawEnough: Bool = false
        var pairs: Int = 0
        while 2 * pairs <= fixed.budget {
            let play: ColorAlchemySpiresPlay = Self.spending(fixed, cell: 9, kind: 1, moves: 2 * pairs).0
            #expect(play.state.stacks == fixed.startStacks)
            let left: Int = fixed.budget - play.state.movesSpent
            let hint: SpireHint = Self.hint(3, play)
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
        Self.apply(.commit(tick: spentStart.1), to: &spent)
        #expect(spent.state.status == .failed(.noMovesLeft))
        let failedHint: SpireHint = Self.hint(1, spent)
        #expect(failedHint == .failed(.noMovesLeft))
        #expect(Self.text(failedHint, level) == Self.outOfMovesText)
        let marked: ColorAlchemySpiresLevel = try Self.smallLevel(id: "cas-07-impossible", count: 2, targets: [3, 6],
                                                                  impossible: true)
        var impossible: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: marked)
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        let impossibleHint: SpireHint = Self.hint(2, impossible)
        #expect(impossibleHint == .failed(.impossible))
        #expect(Self.text(impossibleHint, marked) == Self.noStackingText)
        // Unsolvable: one disc of turn 3 cannot bring beam 1 from hue 0 to hue 6.
        let unreachable: ColorAlchemySpiresLevel = try Self.smallLevel(id: "cas-07-unsolvable", count: 1,
                                                                       targets: [6])
        let result: SpireSolverResult = try ColorAlchemySpiresSolver.solve(unreachable)
        guard case .unsolvable = result else {
            Issue.record("the unreachable level is \(result)")
            return
        }
        let none: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: unreachable)
        for ladder in 1...3 {
            let hint: SpireHint = Self.hint(ladder, none)
            #expect(hint == .unsolvable, "no answer at level \(ladder)")
            #expect(Self.text(hint, unreachable) == Self.noStackingText)
        }
        // Undecided (the solver's budget ran out): the value's sentence.
        #expect(Self.text(.undecided, level) == Self.undecidedText)
    }

    @Test func hintTextsOfTheContract() throws {
        // cas-001 is 2 × 3: cell 5 is plinth row 2 column 3 (US3 scenario 4's examples).
        let level: ColorAlchemySpiresLevel = try Self.entry("cas-001").level
        let cases: [(SpireHint, String)] = [
            (.plinth(cell: 5), "Work on plinth row 2 column 3."),
            (.plinth(cell: 0), "Work on plinth row 1 column 1."),
            (.move(cell: 5, kind: nil), "Lift the top disc of plinth row 2 column 3."),
            (.move(cell: 5, kind: 1), "Place a kind 2 disc on plinth row 2 column 3."),
            (.target(cell: 5, stack: [1, 0], moves: 2),
             "Make plinth row 2 column 3 hold kind 2, then kind 1 (2 moves)."),
            (.target(cell: 5, stack: [], moves: 1), "Make plinth row 2 column 3 empty (1 move)."),
            (.target(cell: 0, stack: [1], moves: 3), "Make plinth row 1 column 1 hold kind 2 (3 moves)."),
            (.ready, Self.readyText),
            (.notEnoughMoves, Self.notEnoughText),
            (.undecided, Self.undecidedText),
            (.unsolvable, Self.noStackingText),
            (.solved, Self.solvedHintText),
            (.failed(.noMovesLeft), Self.outOfMovesText),
            (.failed(.impossible), Self.noStackingText),
            (.none, ""),
        ]
        for (hint, text) in cases {
            #expect(Self.text(hint, level) == text, "\(hint)")
        }
    }
}
