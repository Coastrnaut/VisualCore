// HarmonicHelixFeedbackTests — feature R03-G01-07 T-R03G0107-010 (agent B) (FR-R03G0107-004 … 007;
// SC-R03G0107-003, 004; US3 scenarios 1 … 8; research D6, D7; data-model §HelixFeedback; contracts/guide.md). The
// feedback of Harmonic Helix: one sentence per status kind from constructed statuses (7 of 7, numbers shown from 1,
// ordinals first … fourth; `playing` → ""), and plays that really produce solved, a ring missed (the catalog
// contrast), out of moves and the impossible failure give the same sentences; hint levels 1 … 3 on hh-001, hh-041
// and hh-061 (from their start and from fixed steps) name the spiral, dial, direction and target of the solver's
// witness from the current steps; on all 100 catalog levels from their start, applying `set` to the level-3 hint
// repeatedly reaches "The braid is ready: press Check." and a commit solves within the budget (SC-004); the special
// hints (ready, not enough moves, solved, failed, no answer) have their fixed sentences; a hint never changes the
// play's state, fingerprint or move count; only the level-3 hint clears the unaided mark.
// Assumption (contract): the `dial` of `.direction` and `.step` is the level's dial index (the witness turn's dial and
// the index a `set` action takes); the text numbers it for the player.
// Explicit types, plain loops; one bounded solve per hint.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let readyText: String = "The braid is ready: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let solvedHintText: String = "The braid is solved."
    static let outOfMovesText: String = "Out of moves — undo or restart to keep playing"
    static let noAnswerText: String = "This braid has no answer."
    static let solvedText: String = "Every spiral threads its rings: solved."

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<HelixCurriculum, HelixCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<HelixCurriculum, HelixCurriculumError> {
        do {
            return .success(try HelixCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> HelixCurriculumEntry {
        let curriculum: HelixCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The witness the solver finds from the play's current steps.
    static func witness(_ play: HarmonicHelixPlay) throws -> HelixWitness {
        let result: HelixSolveResult = try HarmonicHelixSolver.solve(play.level, start: play.state.steps)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: HarmonicHelixAction, to play: inout HarmonicHelixPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// A play of `entry` set to its witness target (one set per differing dial), not committed; returns the next tick.
    static func atTarget(_ entry: HelixCurriculumEntry) -> (HarmonicHelixPlay, Int) {
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
        var tick: Int = 0
        for dial in 0..<entry.target.count where play.state.steps[dial] != entry.target[dial] {
            tick += 1
            apply(.set(dial: dial, step: entry.target[dial], tick: tick), to: &play)
        }
        return (play, tick + 1)
    }

    /// A play of `entry` with every move of the budget spent on sets that keep dial 0 where it starts.
    static func outOfMoves(_ entry: HelixCurriculumEntry) -> (HarmonicHelixPlay, Int) {
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
        let start: Int = play.state.steps[0]
        for tick in 1...entry.level.budget { apply(.set(dial: 0, step: start, tick: tick), to: &play) }
        return (play, entry.level.budget + 1)
    }

    /// The hint at `level`, checked not to change the play.
    static func hint(_ level: Int, _ play: HarmonicHelixPlay) -> HelixHint {
        let before: HarmonicHelixState = play.state
        let hint: HelixHint = HelixFeedback.hint(level: level, play: play)
        #expect(play.state == before, "a hint changes nothing")
        #expect(play.state.fingerprint == before.fingerprint)
        #expect(play.state.movesSpent == before.movesSpent)
        return hint
    }

    // MARK: Status sentences (SC-R03G0107-003, FR-R03G0107-005)

    @Test func everyStatusKindHasItsSentence() {
        let cases: [(HelixStatus, String)] = [
            (.solved, Self.solvedText),
            (.blocked(.ringMissed(spiral: 1, order: 0)), "Spiral 2 misses its first ring."),
            (.blocked(.ringMissed(spiral: 0, order: 1)), "Spiral 1 misses its second ring."),
            (.blocked(.ringMissed(spiral: 2, order: 2)), "Spiral 3 misses its third ring."),
            (.blocked(.ringMissed(spiral: 0, order: 3)), "Spiral 1 misses its fourth ring."),
            (.blocked(.outOfOrder(spiral: 0)), "Spiral 1 threads its rings out of order: bottom ring first."),
            (.blocked(.volume(HelixContact(spiral: 1, segment: 7, volume: 0))), "Spiral 2 touches sphere 1."),
            (.blocked(.heldOnly(4)), "The braid held for 4 of 6 ticks: it must hold for 6."),
            (.failed(.noMovesLeft), Self.outOfMovesText),
            (.failed(.impossible), Self.noAnswerText),
            (.playing, ""),
        ]
        var kinds: Set<String> = []
        for (status, sentence) in cases {
            #expect(HelixFeedback.sentence(for: status) == sentence, "\(status)")
            switch status {
            case .solved: kinds.insert("solved")
            case .blocked(.ringMissed): kinds.insert("ringMissed")
            case .blocked(.outOfOrder): kinds.insert("outOfOrder")
            case .blocked(.volume): kinds.insert("volume")
            case .blocked(.heldOnly): kinds.insert("heldOnly")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            case .playing: break
            }
        }
        #expect(kinds.count == 7, "7 of 7 status kinds")
    }

    @Test func playedStatusesGiveTheirSentences() throws {
        let first: HelixCurriculumEntry = try Self.entry("hh-001")
        // Solved: the witness target committed.
        let solvedStart: (HarmonicHelixPlay, Int) = Self.atTarget(first)
        var solved: HarmonicHelixPlay = solvedStart.0
        Self.apply(.commit(tick: solvedStart.1), to: &solved)
        #expect(solved.state.status == .solved)
        #expect(HelixFeedback.sentence(for: solved.state.status) == Self.solvedText)
        // A ring missed: the catalog contrast turned from the target, then committed.
        let contrast: HelixContrast = try #require(first.contrast)
        let missedStart: (HarmonicHelixPlay, Int) = Self.atTarget(first)
        var missed: HarmonicHelixPlay = missedStart.0
        let next: Int = missedStart.1
        Self.apply(.turn(dial: contrast.move.dial, by: contrast.move.delta, tick: next), to: &missed)
        Self.apply(.commit(tick: next + 1), to: &missed)
        #expect(missed.state.status == .blocked(contrast.reason))
        if case .blocked(.ringMissed(let spiral, let order)) = missed.state.status, order == 0 {
            #expect(HelixFeedback.sentence(for: missed.state.status) == "Spiral \(spiral + 1) misses its first ring.")
        }
        // Out of moves: every move spent away from the answer, then a commit.
        let failedStart: (HarmonicHelixPlay, Int) = Self.outOfMoves(first)
        var failed: HarmonicHelixPlay = failedStart.0
        Self.apply(.commit(tick: failedStart.1), to: &failed)
        #expect(failed.state.status == .failed(.noMovesLeft))
        #expect(HelixFeedback.sentence(for: failed.state.status) == Self.outOfMovesText)
        // Impossible: hh-001 marked certifiedImpossible fails on any commit.
        let level: HarmonicHelixLevel = first.level
        let impossibleLevel: HarmonicHelixLevel = try HarmonicHelixLevel(
            id: level.id, spirals: level.spirals, dials: level.dials, rings: level.rings, volumes: level.volumes,
            budget: level.budget, spin: level.spin, certifiedImpossible: true)
        var impossible: HarmonicHelixPlay = HarmonicHelixPlay(level: impossibleLevel)
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        #expect(HelixFeedback.sentence(for: impossible.state.status) == Self.noAnswerText)
    }

    // MARK: Hint levels (US3 scenario 6, FR-R03G0107-006)

    /// Checks hint levels 1 … 3 of `play` against the witness solved from its current steps.
    static func checkHintLevels(_ play: HarmonicHelixPlay, name: String) throws {
        let witness: HelixWitness = try Self.witness(play)
        let turn: HelixMove = try #require(witness.turns.first)
        let dial: Int = turn.dial
        let spiral: Int = play.level.dials[dial].spiral
        let up: Bool = turn.delta > 0
        let target: Int = witness.target[dial]

        let first: HelixHint = Self.hint(1, play)
        if case .spiral(let s) = first {
            #expect(s == spiral, "\(name) level 1 spiral")
        } else {
            Issue.record("\(name) level 1 is \(first)")
        }
        #expect(first.text.hasPrefix("Work on spiral \(spiral + 1)"), "\(name): \(first.text)")
        #expect(!first.clearsUnaided)

        let second: HelixHint = Self.hint(2, play)
        if case .direction(let s, let d, _, let u) = second {
            #expect(s == spiral && d == dial && u == up, "\(name) level 2 spiral, dial and direction")
        } else {
            Issue.record("\(name) level 2 is \(second)")
        }
        #expect(second.text.hasPrefix("Turn dial "), "\(name): \(second.text)")
        #expect(second.text.contains(" of spiral \(spiral + 1) "), "\(name): \(second.text)")
        #expect(second.text.hasSuffix(up ? " up." : " down."), "\(name): \(second.text)")
        #expect(!second.clearsUnaided)

        let third: HelixHint = Self.hint(3, play)
        if case .step(let s, let d, _, let t) = third {
            #expect(s == spiral && d == dial && t == target, "\(name) level 3 spiral, dial and step")
        } else {
            Issue.record("\(name) level 3 is \(third)")
        }
        #expect(third.text.hasPrefix("Set dial "), "\(name): \(third.text)")
        #expect(third.text.contains(" of spiral \(spiral + 1) to step "), "\(name): \(third.text)")
        #expect(third.clearsUnaided, "the level-3 hint clears the unaided mark")
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentSteps() throws {
        let ids: [String] = ["hh-001", "hh-041", "hh-061"]
        for id in ids {
            let entry: HelixCurriculumEntry = try Self.entry(id)
            let play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
            try Self.checkHintLevels(play, name: "\(id) start")
        }
        // Fixed steps: hh-041 with spiral 1's dial 0 already at its target, so the witness starts on another dial.
        let entry: HelixCurriculumEntry = try Self.entry("hh-041")
        var moved: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
        Self.apply(.set(dial: 0, step: entry.target[0], tick: 1), to: &moved)
        let witness: HelixWitness = try Self.witness(moved)
        #expect(witness.turns.first?.dial != 0, "the witness from the new steps leaves dial 0")
        try Self.checkHintLevels(moved, name: "hh-041 moved")
    }

    // MARK: Hints on all 100 levels (SC-R03G0107-004)

    @Test func levelThreeHintsSolveEveryCatalogLevel() throws {
        let curriculum: HelixCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        for entry in curriculum.entries {
            let level: HarmonicHelixLevel = entry.level
            var play: HarmonicHelixPlay = HarmonicHelixPlay(level: level)
            var tick: Int = 0
            var committed: Bool = false
            for _ in 0...level.budget {
                let hint: HelixHint = HelixFeedback.hint(level: 3, play: play)
                if case .step(let spiral, let dial, _, let step) = hint {
                    guard dial >= 0, dial < level.dials.count else {
                        Issue.record("\(level.id): hint names dial \(dial)")
                        break
                    }
                    #expect(level.dials[dial].spiral == spiral, "\(level.id) hint spiral")
                    #expect(hint.text.contains("spiral \(spiral + 1)") && hint.text.contains("dial ")
                            && hint.text.contains("step "), "\(level.id): \(hint.text)")
                    tick += 1
                    if case .failure(let rejected) = play.apply(.set(dial: dial, step: step, tick: tick)) {
                        Issue.record("\(level.id): hinted set refused: \(rejected)")
                        break
                    }
                } else if hint.text == Self.readyText {
                    tick += 1
                    _ = play.apply(.commit(tick: tick))
                    committed = true
                    break
                } else {
                    Issue.record("\(level.id): unexpected hint \(hint.text)")
                    break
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

    // MARK: Special hints (US3 scenarios 7, 8; FR-R03G0107-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: HelixCurriculumEntry = try Self.entry("hh-001")
        // Ready: the steps already solve.
        let readyStart: (HarmonicHelixPlay, Int) = Self.atTarget(first)
        var ready: HarmonicHelixPlay = readyStart.0
        let tick: Int = readyStart.1
        for level in 1...3 {
            let hint: HelixHint = Self.hint(level, ready)
            #expect(hint.text == Self.readyText, "ready at level \(level)")
            #expect(!hint.clearsUnaided)
        }
        // Solved: the hint refuses with its sentence.
        Self.apply(.commit(tick: tick), to: &ready)
        #expect(ready.state.status == .solved)
        for level in 1...3 {
            let hint: HelixHint = Self.hint(level, ready)
            #expect(hint.text == Self.solvedHintText, "solved at level \(level)")
            #expect(!hint.clearsUnaided)
        }
        // Not enough moves: no move left and the answer still differs on dial 0.
        let spentStart: (HarmonicHelixPlay, Int) = Self.outOfMoves(first)
        var spent: HarmonicHelixPlay = spentStart.0
        let last: Int = spentStart.1
        #expect(spent.state.status == .playing)
        #expect(spent.state.steps != first.target)
        for level in 1...3 {
            let hint: HelixHint = Self.hint(level, spent)
            #expect(hint.text == Self.notEnoughText, "not enough moves at level \(level)")
            #expect(!hint.clearsUnaided)
        }
        // Failed: the failure's sentence.
        Self.apply(.commit(tick: last), to: &spent)
        #expect(spent.state.status == .failed(.noMovesLeft))
        #expect(Self.hint(1, spent).text == Self.outOfMovesText)
        // Unsolvable: hh-001 with its ring moved far off every reachable path.
        let level: HarmonicHelixLevel = first.level
        var rings: [HelixRing] = []
        for ring in level.rings {
            let far: GridPoint = GridPoint(x: 900_000, y: 900_000, z: ring.centre.z)
            rings.append(HelixRing(spiral: ring.spiral, order: ring.order, centre: far, radius: ring.radius))
        }
        let unreachable: HarmonicHelixLevel = try HarmonicHelixLevel(
            id: "hh-unreachable", spirals: level.spirals, dials: level.dials, rings: rings, volumes: level.volumes,
            budget: level.budget, spin: level.spin)
        let none: HarmonicHelixPlay = HarmonicHelixPlay(level: unreachable)
        let result: HelixSolveResult = try HarmonicHelixSolver.solve(unreachable)
        guard case .unsolvable = result else {
            Issue.record("the unreachable level is \(result)")
            return
        }
        for level in 1...3 {
            let hint: HelixHint = Self.hint(level, none)
            #expect(hint.text == Self.noAnswerText, "no answer at level \(level)")
            #expect(!hint.clearsUnaided)
        }
    }
}
