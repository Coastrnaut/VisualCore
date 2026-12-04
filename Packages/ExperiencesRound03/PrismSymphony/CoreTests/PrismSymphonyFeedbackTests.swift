// PrismSymphonyFeedbackTests — feature R03-G03-07 T-R03G0307-013 (agent E) (FR-R03G0307-005 … 007;
// SC-R03G0307-003, 004; US3 scenarios 1 … 7; edge cases "Hint on a solved or failed play", "Hint past the solver
// budget", "Unsolvable", "A hint on a fixed prism"; clarification 3; research D6, D7; contracts/guide.md §Prism
// Symphony Core). The guide feedback of Prism Symphony (`PrismGuideFeedback`, `PrismHint`): one sentence per status
// kind from constructed statuses (rings, prisms and places numbered from 1, voices A, B, C; `playing` → nil), and plays
// that really produce each of the 5 kinds give the same sentences (5 of 5):
// - unsounded chord: ps-001 committed at its start ("Ring 1 does not sound its major chord."), ps-061 committed at its
//   start (ring 1 has the fixed root 7: "… major chord on hue 7 (square, two marks).") and ps-061 at the setting
//   [2, 1, 0, 1, 3, 0] (3 sets), where ring 1 sounds and ring 2 does not ("Ring 2 does not sound its minor chord.");
// - linked conflict: ps-041 at [3, 3, 2, 0, 0] (3 sets): every ring sounds, and the listed pair voice A after its
//   second prism and voice C at its source both carry hue 1 (C's source), the ps-041 pair of US3 scenario 2;
// - out of moves: ps-001 with its 7 moves spent on sets that keep prism 1 at its start, then a commit;
// - impossible: ps-001 rebuilt with `certifiedImpossible`, committed (no catalog level carries the flag);
// - solved: ps-001 at its witness target.
// Hint levels 1 … 3 on ps-001, ps-041 and ps-081 from their start and from fixed settings name the prism, direction
// and target of the solver's witness from the current settings (pinned sentences: the levels have one solving setting
// each); on all 100 catalog levels from their start, applying the level-3 hint as one `set` (index = place − 1) and
// repeating until it is "ready", then committing, solves within the budget (SC-004, `PROBE hint-solves 100/100`); the
// special hints (ready, not enough moves, solved, failed, no answer found by an unsolvable level: ps-001 with its ring
// fixed to root 0) have their fixed sentences; the undecided sentence is checked on the value alone (the hint API
// takes no solver budget). A hint never names a fixed prism and never changes the play's state, fingerprint or move
// count. API (installed source): `PrismHint` carries the 0-based prism index and the 1-based place.
// Explicit types, plain loops; one bounded solve per hint; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PrismSymphonyCore

@Suite struct PrismSymphonyFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let solvedText: String = "Every ring sounds its chord: solved."
    static let outOfMovesText: String = "Out of moves \u{2014} undo or restart to keep playing"
    static let noAnswerText: String = "These chords have no answer."
    static let readyText: String = "The chords are ready: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."
    static let solvedHintText: String = "The chords are solved."

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do throws(PrismCurriculumError) {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The witness the solver finds from the play's current settings.
    static func witness(_ play: PrismSymphonyPlay) throws -> PrismWitness {
        let result: PrismSolverResult = try PrismSymphonySolver.solve(play.level, start: play.state.settings)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: PrismSymphonyAction, to play: inout PrismSymphonyPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// Sets the prisms of `play` to `indices` (one set per differing prism) from `tick` on; returns the next free tick.
    static func setPrisms(_ indices: [Int], on play: inout PrismSymphonyPlay, from tick: Int) -> Int {
        var next: Int = tick
        for prism in 0..<indices.count where play.state.settings.indices[prism] != indices[prism] {
            apply(.set(prism: prism, index: indices[prism], tick: next), to: &play)
            next += 1
        }
        return next
    }

    /// A play of `level` set to `indices`, not committed; returns the next free tick.
    static func at(_ level: PrismSymphonyLevel, _ indices: [Int]) -> (PrismSymphonyPlay, Int) {
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
        let tick: Int = setPrisms(indices, on: &play, from: 1)
        return (play, tick)
    }

    /// A play of `level` with `moves` moves spent on sets that keep its first adjustable prism at its start; returns
    /// the next free tick.
    static func spending(_ level: PrismSymphonyLevel, moves: Int) -> (PrismSymphonyPlay, Int) {
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
        let prism: Int = level.adjustablePrisms.first ?? 0
        let start: Int = play.state.settings.indices[prism]
        var tick: Int = 1
        while tick <= moves {
            apply(.set(prism: prism, index: start, tick: tick), to: &play)
            tick += 1
        }
        return (play, moves + 1)
    }

    /// `level` rebuilt with other junctions or certificate.
    static func rebuilt(_ level: PrismSymphonyLevel, id: String, junctions: [ChordJunction]? = nil,
                        certifiedImpossible: Bool = false) throws -> PrismSymphonyLevel {
        try PrismSymphonyLevel(id: id, prisms: level.prisms, voices: level.voices,
                               junctions: junctions ?? level.junctions, neighbours: level.neighbours,
                               budget: level.budget, certifiedImpossible: certifiedImpossible)
    }

    /// `level`'s junctions with junction `index` given the fixed root `root`.
    static func rooted(_ level: PrismSymphonyLevel, junction index: Int, root: Int?) -> [ChordJunction] {
        var junctions: [ChordJunction] = []
        for position in 0..<level.junctions.count {
            let junction: ChordJunction = level.junctions[position]
            junctions.append(position == index
                             ? ChordJunction(at: junction.at, kind: junction.kind, root: root) : junction)
        }
        return junctions
    }

    /// The sentence of the play's current status.
    static func sentence(_ play: PrismSymphonyPlay) -> String? {
        PrismGuideFeedback.sentence(for: play.state.status, level: play.level, settings: play.state.settings)
    }

    /// The hint at `ladder`, checked not to change the play and never to name a fixed prism.
    static func hint(_ ladder: Int, _ play: PrismSymphonyPlay) -> PrismHint {
        let before: PrismSymphonyState = play.state
        let hint: PrismHint = PrismGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
        #expect(play.state == before, "a hint changes nothing")
        #expect(play.state.fingerprint == before.fingerprint)
        #expect(play.state.movesSpent == before.movesSpent)
        var named: Int? = nil
        switch hint {
        case .prism(let prism): named = prism
        case .direction(let prism, _): named = prism
        case .target(let prism, _, _, _, _): named = prism
        default: break
        }
        if let named {
            let adjustable: Bool = named >= 0 && named < play.level.prisms.count
                && play.level.prisms[named].isAdjustable
            #expect(adjustable, "\(play.level.id): the hint names adjustable prism \(named + 1)")
        }
        return hint
    }

    // MARK: Status sentences (SC-R03G0307-003, FR-R03G0307-005)

    @Test func everyStatusKindHasItsSentence() throws {
        let first: PrismSymphonyLevel = try Self.entry("ps-001").level
        let rootLevel: PrismSymphonyLevel = try Self.entry("ps-061").level
        let linked: PrismSymphonyLevel = try Self.entry("ps-041").level
        // US3 scenario 1 exactly: ring 2 wants a minor chord (ps-061's ring 2), then the same ring with root 4.
        let rootFour: PrismSymphonyLevel = try Self.rebuilt(rootLevel, id: "ps-061-root-four",
                                                            junctions: Self.rooted(rootLevel, junction: 1, root: 4))
        let pair: NeighbourPair = NeighbourPair(a: VoicePosition(voice: 0, k: 2), b: VoicePosition(voice: 2, k: 0))
        let conflictSettings: PrismSettings = PrismSettings(indices: [3, 3, 2, 0, 0])
        let shared: NeighbourPair = NeighbourPair(a: VoicePosition(voice: 0, k: 2), b: VoicePosition(voice: 2, k: 2))
        let sharedHue: HueStep = PrismSymphonyField.hues(linked, conflictSettings)[0][2]
        let cases: [(PrismStatus, PrismSymphonyLevel, PrismSettings, String)] = [
            (.solved, first, first.startSettings, Self.solvedText),
            (.blocked(.unsoundedChord(junction: 0)), first, first.startSettings,
             "Ring 1 does not sound its major chord."),
            (.blocked(.unsoundedChord(junction: 1)), rootLevel, rootLevel.startSettings,
             "Ring 2 does not sound its minor chord."),
            (.blocked(.unsoundedChord(junction: 1)), rootFour, rootFour.startSettings,
             "Ring 2 does not sound its minor chord on hue 4 (triangle, two marks)."),
            (.blocked(.unsoundedChord(junction: 0)), rootLevel, rootLevel.startSettings,
             "Ring 1 does not sound its major chord on hue 7 (square, two marks)."),
            (.blocked(.conflict(pair)), linked, conflictSettings,
             "Linked voices A (after prism 2) and C (at its source) both carry hue 1 (circle, two marks)."),
            (.blocked(.conflict(shared)), linked, conflictSettings,
             "Linked voices A (after prism 2) and C (after prism 2) both carry \(sharedHue.name)."),
            (.failed(.noMovesLeft), first, first.startSettings, Self.outOfMovesText),
            (.failed(.impossible), first, first.startSettings, Self.noAnswerText),
        ]
        var kinds: Set<String> = []
        for (status, level, settings, text) in cases {
            let sentence: String? = PrismGuideFeedback.sentence(for: status, level: level, settings: settings)
            #expect(sentence == text, "\(status) on \(level.id)")
            switch status {
            case .solved: kinds.insert("solved")
            case .blocked(.unsoundedChord): kinds.insert("unsoundedChord")
            case .blocked(.conflict): kinds.insert("conflict")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            case .playing: break
            }
        }
        #expect(kinds.count == 5, "5 of 5 status kinds")
        #expect(PrismGuideFeedback.sentence(for: .playing, level: first, settings: first.startSettings) == nil)
        #expect(PrismGuideFeedback.nothingToAcknowledge == "Nothing to acknowledge.")
        #expect(PrismGuideFeedback.outOfMovesSentence == Self.outOfMovesText, "the SceneAnnouncements literal")
        #expect(HueStep(wrapping: 4).name == "hue 4 (triangle, two marks)")
    }

    @Test func playedStatusesGiveTheirSentences() throws {
        let first: PrismCurriculumEntry = try Self.entry("ps-001")
        var kinds: Set<String> = []
        // Solved: the witness target committed.
        let solvedStart: (PrismSymphonyPlay, Int) = Self.at(first.level, first.target.indices)
        var solved: PrismSymphonyPlay = solvedStart.0
        Self.apply(.commit(tick: solvedStart.1), to: &solved)
        #expect(solved.state.status == .solved)
        #expect(Self.sentence(solved) == Self.solvedText)
        if solved.state.status == .solved { kinds.insert("solved") }

        // Unsounded chord: ps-001 committed at its start.
        var plain: PrismSymphonyPlay = PrismSymphonyPlay(level: first.level)
        Self.apply(.commit(tick: 1), to: &plain)
        #expect(plain.state.status == .blocked(.unsoundedChord(junction: 0)))
        #expect(Self.sentence(plain) == "Ring 1 does not sound its major chord.")
        if plain.state.status == .blocked(.unsoundedChord(junction: 0)) { kinds.insert("unsoundedChord") }
        // The fixed-root form: ps-061 committed at its start (ring 1, major on root 7).
        let rootEntry: PrismCurriculumEntry = try Self.entry("ps-061")
        #expect(rootEntry.level.junctions[0].kind == .major && rootEntry.level.junctions[0].root == 7)
        var rooted: PrismSymphonyPlay = PrismSymphonyPlay(level: rootEntry.level)
        Self.apply(.commit(tick: 1), to: &rooted)
        #expect(rooted.state.status == .blocked(.unsoundedChord(junction: 0)))
        #expect(Self.sentence(rooted) == "Ring 1 does not sound its major chord on hue 7 (square, two marks).")
        // Ring 2 of ps-061 (minor, any root) unsounded while ring 1 sounds.
        let ringTwo: (PrismSymphonyPlay, Int) = Self.at(rootEntry.level, [2, 1, 0, 1, 3, 0])
        var second: PrismSymphonyPlay = ringTwo.0
        Self.apply(.commit(tick: ringTwo.1), to: &second)
        #expect(second.state.status == .blocked(.unsoundedChord(junction: 1)))
        #expect(Self.sentence(second) == "Ring 2 does not sound its minor chord.")

        // Linked conflict: ps-041 at a setting where every ring sounds and the listed pair clashes.
        let linked: PrismCurriculumEntry = try Self.entry("ps-041")
        let pair: NeighbourPair = NeighbourPair(a: VoicePosition(voice: 0, k: 2), b: VoicePosition(voice: 2, k: 0))
        #expect(linked.level.neighbours == [pair], "ps-041 lists the pair A (after prism 2) – C (at its source)")
        let clashSettings: PrismSettings = PrismSettings(indices: [3, 3, 2, 0, 0])
        let judgement: PrismJudgement = PrismSymphonyField.judge(linked.level, clashSettings)
        #expect(judgement.firstUnsounded == nil, "every ring of ps-041 sounds at the clash setting")
        #expect(judgement.conflicts.first == pair)
        let clashStart: (PrismSymphonyPlay, Int) = Self.at(linked.level, clashSettings.indices)
        var clash: PrismSymphonyPlay = clashStart.0
        Self.apply(.commit(tick: clashStart.1), to: &clash)
        #expect(clash.state.status == .blocked(.conflict(pair)))
        if case .blocked(.conflict) = clash.state.status {
            #expect(Self.sentence(clash)
                    == "Linked voices A (after prism 2) and C (at its source) both carry hue 1 (circle, two marks).")
            kinds.insert("conflict")
        } else {
            Issue.record("ps-041 clash setting gives \(clash.state.status)")
        }

        // Out of moves: every move spent away from the answer, then a commit.
        let spentStart: (PrismSymphonyPlay, Int) = Self.spending(first.level, moves: first.level.budget)
        var failed: PrismSymphonyPlay = spentStart.0
        Self.apply(.commit(tick: spentStart.1), to: &failed)
        #expect(failed.state.status == .failed(.noMovesLeft))
        #expect(Self.sentence(failed) == Self.outOfMovesText)
        if failed.state.status == .failed(.noMovesLeft) { kinds.insert("noMovesLeft") }

        // Impossible: ps-001 marked certifiedImpossible fails on any commit, even at its witness target.
        let impossibleLevel: PrismSymphonyLevel = try Self.rebuilt(first.level, id: "ps-001-impossible",
                                                                   certifiedImpossible: true)
        let impossibleStart: (PrismSymphonyPlay, Int) = Self.at(impossibleLevel, first.target.indices)
        var impossible: PrismSymphonyPlay = impossibleStart.0
        Self.apply(.commit(tick: impossibleStart.1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        #expect(Self.sentence(impossible) == Self.noAnswerText)
        if impossible.state.status == .failed(.impossible) { kinds.insert("impossible") }
        #expect(kinds.count == 5, "5 of 5 status kinds produced by plays: \(kinds.sorted())")
    }

    // MARK: Hint levels (US3 scenario 5, FR-R03G0307-006)

    /// Checks hint levels 1 … 3 of `play` against the witness solved from its current settings; returns the level-3
    /// sentence.
    @discardableResult
    static func checkHintLevels(_ play: PrismSymphonyPlay, name: String) throws -> String {
        let level: PrismSymphonyLevel = play.level
        let witness: PrismWitness = try Self.witness(play)
        let move: PrismMove = try #require(witness.turns.first)
        let prism: Int = move.prism
        let forward: Bool = move.delta > 0
        var turns: Int = 0
        for turn in witness.turns where turn.prism == prism { turns += 1 }
        let place: Int = witness.target.indices[prism] + 1
        let count: Int = level.prisms[prism].allowed.count
        #expect(level.prisms[prism].isAdjustable, "\(name): the witness turns an adjustable prism")

        #expect(Self.hint(0, play) == .none, "\(name) level 0 shows nothing")
        let first: PrismHint = Self.hint(1, play)
        #expect(first == .prism(prism), "\(name) level 1 is \(first)")
        #expect(first.text == "Work on prism \(prism + 1).", "\(name): \(first.text)")
        let second: PrismHint = Self.hint(2, play)
        #expect(second == .direction(prism: prism, forward: forward), "\(name) level 2 is \(second)")
        #expect(second.text == "Turn prism \(prism + 1) \(forward ? "forward" : "back").", "\(name): \(second.text)")
        let third: PrismHint = Self.hint(3, play)
        #expect(third == .target(prism: prism, place: place, of: count, turns: turns, forward: forward),
                "\(name) level 3 is \(third)")
        let word: String = turns == 1 ? "turn" : "turns"
        #expect(third.text == "Set prism \(prism + 1) to place \(place) of \(count) (\(turns) \(word) "
                + "\(forward ? "forward" : "back")).", "\(name): \(third.text)")
        return third.text
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentSettings() throws {
        let first: PrismCurriculumEntry = try Self.entry("ps-001")
        let firstText: String = try Self.checkHintLevels(PrismSymphonyPlay(level: first.level), name: "ps-001 start")
        #expect(firstText == "Set prism 1 to place 2 of 4 (1 turn forward).")
        #expect(Self.hint(1, PrismSymphonyPlay(level: first.level)).text == "Work on prism 1.")
        // ps-002 with prism 1 at its target: prism 2 goes back (US3 scenario 5's form).
        let back: PrismCurriculumEntry = try Self.entry("ps-002")
        let backStart: (PrismSymphonyPlay, Int) = Self.at(back.level, [2, 1, 0])
        let backText: String = try Self.checkHintLevels(backStart.0, name: "ps-002 prism 1 set")
        #expect(backText == "Set prism 2 to place 1 of 4 (1 turn back).")
        #expect(Self.hint(2, backStart.0).text == "Turn prism 2 back.")

        let linked: PrismCurriculumEntry = try Self.entry("ps-041")
        let linkedStart: [Int] = linked.level.startSettings.indices
        let linkedText: String = try Self.checkHintLevels(PrismSymphonyPlay(level: linked.level), name: "ps-041 start")
        #expect(linkedText == "Set prism 1 to place 5 of 5 (1 turn forward).")
        var oneSet: [Int] = linkedStart
        oneSet[0] = 4
        let oneText: String = try Self.checkHintLevels(Self.at(linked.level, oneSet).0, name: "ps-041 prism 1 set")
        #expect(oneText == "Set prism 2 to place 4 of 5 (1 turn forward).")
        var twoSet: [Int] = oneSet
        twoSet[1] = 3
        let twoText: String = try Self.checkHintLevels(Self.at(linked.level, twoSet).0, name: "ps-041 prisms 1-2 set")
        #expect(twoText == "Set prism 3 to place 2 of 5 (2 turns back).")

        let chords: PrismCurriculumEntry = try Self.entry("ps-081")
        let chordsText: String = try Self.checkHintLevels(PrismSymphonyPlay(level: chords.level), name: "ps-081 start")
        #expect(chordsText == "Set prism 1 to place 4 of 5 (2 turns back).")
        var chordsSet: [Int] = chords.level.startSettings.indices
        chordsSet[0] = 3
        let nextText: String = try Self.checkHintLevels(Self.at(chords.level, chordsSet).0, name: "ps-081 prism 1 set")
        #expect(nextText == "Set prism 2 to place 1 of 5 (2 turns back).")

        // A blocked commit keeps the settings, so the hint is the one from the start.
        var blocked: PrismSymphonyPlay = PrismSymphonyPlay(level: first.level)
        Self.apply(.commit(tick: 1), to: &blocked)
        if case .blocked = blocked.state.status {} else { Issue.record("ps-001 start commit: \(blocked.state.status)") }
        let blockedText: String = try Self.checkHintLevels(blocked, name: "ps-001 blocked")
        #expect(blockedText == firstText)
    }

    // MARK: Hints on all 100 levels (SC-R03G0307-004)

    @Test func levelThreeHintsSolveEveryCatalogLevel() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        for entry in curriculum.entries {
            let level: PrismSymphonyLevel = entry.level
            var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
            var tick: Int = 0
            var committed: Bool = false
            let rounds: Int = level.adjustablePrisms.count + 1
            following: for _ in 0..<rounds {
                let hint: PrismHint = Self.hint(3, play)
                switch hint {
                case .target(let prism, let place, let count, let turns, let forward):
                    guard prism >= 0, prism < level.prisms.count, level.prisms[prism].isAdjustable,
                          count == level.prisms[prism].allowed.count, place >= 1, place <= count else {
                        Issue.record("\(level.id): hint names prism \(prism) place \(place) of \(count)")
                        break following
                    }
                    #expect(turns >= 1 && turns <= count / 2, "\(level.id): \(turns) turns on \(count) places")
                    #expect(place - 1 != play.state.settings.indices[prism], "\(level.id): the hint changes a prism")
                    let word: String = turns == 1 ? "turn" : "turns"
                    #expect(hint.text == "Set prism \(prism + 1) to place \(place) of \(count) (\(turns) \(word) "
                            + "\(forward ? "forward" : "back")).", "\(level.id): \(hint.text)")
                    tick += 1
                    if case .failure(let rejected) = play.apply(.set(prism: prism, index: place - 1, tick: tick)) {
                        Issue.record("\(level.id): hinted set refused: \(rejected)")
                        break following
                    }
                case .ready:
                    #expect(hint.text == Self.readyText)
                    tick += 1
                    _ = play.apply(.commit(tick: tick))
                    committed = true
                    break following
                default:
                    Issue.record("\(level.id): unexpected hint \(hint) \(hint.text)")
                    break following
                }
            }
            #expect(committed, "\(level.id) reached the ready hint")
            #expect(play.state.status == .solved, "\(level.id) solved by the hints")
            #expect(play.state.movesSpent <= level.budget, "\(level.id) within budget")
            if play.state.status == .solved { solvedCount += 1 }
        }
        print("PROBE hint-solves \(solvedCount)/\(curriculum.entries.count)")
        #expect(solvedCount == 100)
    }

    // MARK: Special hints (US3 scenarios 6, 7; FR-R03G0307-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: PrismCurriculumEntry = try Self.entry("ps-001")
        // Ready: the settings already solve.
        let readyStart: (PrismSymphonyPlay, Int) = Self.at(first.level, first.target.indices)
        var ready: PrismSymphonyPlay = readyStart.0
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, ready)
            #expect(hint == .ready, "ready at level \(ladder)")
            #expect(hint.text == Self.readyText)
        }
        // Solved: the hint refuses with its sentence.
        Self.apply(.commit(tick: readyStart.1), to: &ready)
        #expect(ready.state.status == .solved)
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, ready)
            #expect(hint == .solvedAlready, "solved at level \(ladder)")
            #expect(hint.text == Self.solvedHintText)
        }
        // Not enough moves: no move left and the answer still differs.
        let spentStart: (PrismSymphonyPlay, Int) = Self.spending(first.level, moves: first.level.budget)
        var spent: PrismSymphonyPlay = spentStart.0
        #expect(spent.state.status == .playing)
        #expect(spent.state.settings != first.target)
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, spent)
            #expect(hint == .notEnoughMoves, "not enough moves at level \(ladder)")
            #expect(hint.text == Self.notEnoughText)
        }
        // Not enough moves with moves left: ps-021 changes 3 prisms, and only 2 moves are left.
        let three: PrismCurriculumEntry = try Self.entry("ps-021")
        let threeLevel: PrismSymphonyLevel = three.level
        var changed: Int = 0
        for prism in 0..<threeLevel.prisms.count
        where threeLevel.prisms[prism].start != three.target.indices[prism] {
            changed += 1
        }
        #expect(changed == 3, "ps-021 changes three prisms")
        let shortStart: (PrismSymphonyPlay, Int) = Self.spending(threeLevel, moves: threeLevel.budget - 2)
        let short: PrismSymphonyPlay = shortStart.0
        #expect(threeLevel.budget - short.state.movesSpent == 2)
        #expect(Self.hint(1, short) == .notEnoughMoves, "2 moves left for 3 changed prisms")
        #expect(Self.hint(3, short).text == Self.notEnoughText)
        let enoughStart: (PrismSymphonyPlay, Int) = Self.spending(threeLevel, moves: threeLevel.budget - 3)
        if case .target = Self.hint(3, enoughStart.0) {} else {
            Issue.record("3 moves left for 3 changed prisms gives \(Self.hint(3, enoughStart.0))")
        }
        // Failed: the failure's sentence.
        Self.apply(.commit(tick: spentStart.1), to: &spent)
        #expect(spent.state.status == .failed(.noMovesLeft))
        let failedHint: PrismHint = Self.hint(1, spent)
        #expect(failedHint == .failed(.noMovesLeft))
        #expect(failedHint.text == Self.outOfMovesText)
        let impossibleLevel: PrismSymphonyLevel = try Self.rebuilt(first.level, id: "ps-001-impossible",
                                                                   certifiedImpossible: true)
        var impossible: PrismSymphonyPlay = PrismSymphonyPlay(level: impossibleLevel)
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        let impossibleHint: PrismHint = Self.hint(2, impossible)
        #expect(impossibleHint == .failed(.impossible))
        #expect(impossibleHint.text == Self.noAnswerText)
        // Unsolvable: ps-001 with its ring fixed to root 0, which no setting sounds.
        let unreachable: PrismSymphonyLevel = try Self.rebuilt(
            first.level, id: "ps-001-root-zero", junctions: Self.rooted(first.level, junction: 0, root: 0))
        let result: PrismSolverResult = try PrismSymphonySolver.solve(unreachable)
        guard case .unsolvable = result else {
            Issue.record("the root-0 level is \(result)")
            return
        }
        let none: PrismSymphonyPlay = PrismSymphonyPlay(level: unreachable)
        for ladder in 1...3 {
            let hint: PrismHint = Self.hint(ladder, none)
            #expect(hint == .notFound, "no answer at level \(ladder)")
            #expect(hint.text == Self.noAnswerText)
        }
        // Undecided (the solver's budget ran out): the value's sentence.
        #expect(PrismHint.noAnswer.text == Self.undecidedText)
    }

    @Test func hintTextsOfTheContract() {
        let cases: [(PrismHint, String)] = [
            (.prism(1), "Work on prism 2."),
            (.prism(0), "Work on prism 1."),
            (.direction(prism: 1, forward: true), "Turn prism 2 forward."),
            (.direction(prism: 0, forward: false), "Turn prism 1 back."),
            (.target(prism: 1, place: 3, of: 4, turns: 1, forward: false),
             "Set prism 2 to place 3 of 4 (1 turn back)."),
            (.target(prism: 0, place: 2, of: 2, turns: 1, forward: true),
             "Set prism 1 to place 2 of 2 (1 turn forward)."),
            (.target(prism: 4, place: 1, of: 5, turns: 2, forward: true),
             "Set prism 5 to place 1 of 5 (2 turns forward)."),
            (.ready, Self.readyText),
            (.notEnoughMoves, Self.notEnoughText),
            (.noAnswer, Self.undecidedText),
            (.notFound, Self.noAnswerText),
            (.solvedAlready, Self.solvedHintText),
            (.failed(.noMovesLeft), Self.outOfMovesText),
            (.failed(.impossible), Self.noAnswerText),
            (.none, ""),
        ]
        for (hint, text) in cases { #expect(hint.text == text, "\(hint)") }
    }
}
