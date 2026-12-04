// HarmonicArchipelagoFeedbackTests — feature R03-G04-07 T-R03G0407-012 (agent D) (FR-R03G0407-005 … 007;
// SC-R03G0407-003, 004; US3 scenarios 1 … 7; edge cases "Hint on a solved or failed play", "Hint past the solver
// budget", "Unsolvable", "A hint on a fixed control", "A two-place mode list"; research D5, D6; plan A2;
// contracts/guide.md §HarmonicArchipelagoCore). The guide feedback of Harmonic Archipelago
// (`ArchipelagoGuideFeedback`, `ArchipelagoHint`): one sentence per status kind (islands, bridges, stones, storms,
// places and steps numbered from 1; `playing` → nil), 6 of 6 kinds:
// - constructed statuses on ha-062 (drift 0, 4 bridges, 2 storms) give the exact US3 texts without a tick clause;
// - the same block statuses on the drift fixture "ha-07-drift-tick3" (the shared `ArchipelagoFixtures.drift` geometry
//   with a stone of radius 100: the crest sinks about 48 below the stone at tick 2 and about 108 at tick 3, so the
//   judgement fails first at tick 3) end " at tick 4 of 7." (the tick from `HarmonicArchipelagoField.judge`, plan A2);
//   ha-081 (drift above 0) at its start ends with the clause of its own judgement's failing tick;
// - plays that really produce each kind: the play fixtures' stone, volume and crossing levels committed at their
//   start (missed stone 1 of bridge 1, storm 1 touched by bridge 1, bridges 1 and 2 crossing), ha-001 at its witness
//   target (solved), ha-001 with every move spent keeping its start (out of moves), `ArchipelagoFixtures.impossible`
//   (impossible).
// Hint levels 1 … 3 on ha-001, ha-041 and ha-081 from their start and from fixed settings name the island, control,
// direction and target of the solver's witness from the current settings (pinned sentences: these authored levels
// have one solving setting each; their witness tunes follow from the recipe's start and target); on all 100 levels
// from their start, applying the level-3 hint as one set (`setPhase` for the crown at step place − 1, `setMode` for
// the rock at index place − 1) and repeating until it is "ready", then committing, solves within the budget
// (SC-R03G0407-004, `PROBE hint-solves 100/100`, one solve per hint); the special hints (ready, not enough moves,
// solved, failed, unsolvable on the span fixture with an unreachable stone) have their fixed sentences, and the
// undecided sentence is checked on the value alone (the hint API takes no solver budget). A hint never names a fixed
// control and never changes the play's state, fingerprint or move count. Mirrors Prism Symphony's R03-G03-07
// feedback tests. Explicit types, plain loops; one bounded solve per hint; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoFeedbackTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    static let solvedText: String = "Every bridge holds: solved."
    static let outOfMovesText: String = "Out of moves \u{2014} undo or restart to keep playing"
    static let noSettingText: String = "No setting holds every bridge."
    static let readyText: String = "Every bridge would hold: press Check."
    static let notEnoughText: String = "Not enough moves left to reach an answer: undo or restart."
    static let undecidedText: String = "No answer was found in time: try undo or restart."
    static let solvedHintText: String = "The bridges are solved."

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> {
        do throws(ArchipelagoCurriculumError) {
            return .success(try ArchipelagoCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> ArchipelagoCurriculumEntry {
        let curriculum: ArchipelagoCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The witness the solver finds from the play's current settings.
    static func witness(_ play: HarmonicArchipelagoPlay) throws -> ArchipelagoWitness {
        let result: ArchipelagoSolverResult = try HarmonicArchipelagoSolver.solve(play.level,
                                                                                  start: play.state.settings)
        guard case .solved(let witness) = result else { throw TestError.missing("no witness: \(result)") }
        return witness
    }

    /// Applies `action`, recording a refusal as an issue.
    static func apply(_ action: HarmonicArchipelagoAction, to play: inout HarmonicArchipelagoPlay) {
        if case .failure(let rejected) = play.apply(action) { Issue.record("\(action) refused: \(rejected)") }
    }

    /// Sets the controls of `play` to `settings` (one set per differing control, per island its mode then its phase)
    /// from `tick` on; returns the next free tick.
    static func setControls(_ settings: ArchipelagoSettings, on play: inout HarmonicArchipelagoPlay,
                            from tick: Int) -> Int {
        var next: Int = tick
        for island in 0..<settings.modes.count {
            if play.state.settings.modes[island] != settings.modes[island] {
                apply(.setMode(island: island, index: settings.modes[island], tick: next), to: &play)
                next += 1
            }
            if play.state.settings.steps[island] != settings.steps[island] {
                apply(.setPhase(island: island, step: settings.steps[island], tick: next), to: &play)
                next += 1
            }
        }
        return next
    }

    /// A play of `level` set to `settings`, not committed; returns the next free tick.
    static func at(_ level: HarmonicArchipelagoLevel,
                   _ settings: ArchipelagoSettings) -> (HarmonicArchipelagoPlay, Int) {
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
        let tick: Int = setControls(settings, on: &play, from: 1)
        return (play, tick)
    }

    /// A play of `level` with `moves` moves spent on sets that keep its first adjustable island at its start (its
    /// mode when it has a rock, else its phase); returns the next free tick.
    static func spending(_ level: HarmonicArchipelagoLevel, moves: Int) -> (HarmonicArchipelagoPlay, Int) {
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
        let island: Int = level.adjustableIslands.first ?? 0
        let rock: Bool = level.islands[island].hasModeControl
        var tick: Int = 1
        while tick <= moves {
            if rock {
                apply(.setMode(island: island, index: play.state.settings.modes[island], tick: tick), to: &play)
            } else {
                apply(.setPhase(island: island, step: play.state.settings.steps[island], tick: tick), to: &play)
            }
            tick += 1
        }
        return (play, moves + 1)
    }

    /// The sentence of the play's current status.
    static func sentence(_ play: HarmonicArchipelagoPlay) -> String? {
        ArchipelagoGuideFeedback.sentence(for: play.state.status, level: play.level, settings: play.state.settings)
    }

    /// The hint at `ladder`, checked not to change the play and never to name a fixed control.
    static func hint(_ ladder: Int, _ play: HarmonicArchipelagoPlay) -> ArchipelagoHint {
        let before: HarmonicArchipelagoState = play.state
        let hint: ArchipelagoHint = ArchipelagoGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladder)
        #expect(play.state == before, "a hint changes nothing")
        #expect(play.state.fingerprint == before.fingerprint)
        #expect(play.state.movesSpent == before.movesSpent)
        let level: HarmonicArchipelagoLevel = play.level
        var named: (island: Int, kind: ArchipelagoHintControl?)? = nil
        switch hint {
        case .island(let island): named = (island, nil)
        case .control(let island, let kind, _): named = (island, kind)
        case .target(let island, let kind, _, _, _, _, _): named = (island, kind)
        default: break
        }
        if let named {
            let known: Bool = named.island >= 0 && named.island < level.islands.count
            #expect(known && level.islands[named.island].isAdjustable,
                    "\(level.id): the hint names adjustable island \(named.island + 1)")
            if known, let kind = named.kind {
                let shape: ArchipelagoIsland = level.islands[named.island]
                let adjustable: Bool = kind == .crown ? shape.hasPhaseControl : shape.hasModeControl
                #expect(adjustable, "\(level.id): the hint names island \(named.island + 1)'s adjustable \(kind)")
            }
        }
        #expect(hint.text == ArchipelagoGuideFeedback.hintSentence(hint))
        return hint
    }

    /// The drift fixture whose judgement fails first at tick 3 (file header): `ArchipelagoFixtures.drift` with a stone
    /// of radius 100.
    static func tickThreeLevel() throws -> HarmonicArchipelagoLevel {
        typealias F = ArchipelagoFixtures
        return try HarmonicArchipelagoLevel(
            id: "ha-07-drift-tick3", islands: [F.driver(F.west, amplitude: 10_000), F.quiet(F.east)],
            bridges: [F.bridge(0, 1)], stones: [F.stone(0, 0, F.point(4_000, 0, 11_000), radius: 100)],
            volumes: [], clearance: 0, drift: 512, budget: 14, certifiedImpossible: false)
    }

    // MARK: Status sentences (SC-R03G0407-003, FR-R03G0407-005)

    @Test func everyStatusKindHasItsSentence() throws {
        let still: HarmonicArchipelagoLevel = try Self.entry("ha-062").level
        #expect(still.drift == 0 && still.bridges.count >= 3 && still.volumes.count >= 2, "ha-062 shape")
        let start: ArchipelagoSettings = still.startSettings
        let cases: [(ArchipelagoStatus, String)] = [
            (.solved, Self.solvedText),
            (.blocked(.missedStone(bridge: 1, stone: 0)), "Bridge 2 misses stone 1."),
            (.blocked(.touchedVolume(bridge: 0, volume: 1)), "Bridge 1 touches storm 2."),
            (.blocked(.crossing(first: 0, second: 2)), "Bridges 1 and 3 come too close where they cross."),
            (.failed(.noMovesLeft), Self.outOfMovesText),
            (.failed(.impossible), Self.noSettingText),
        ]
        var kinds: Set<String> = []
        for (status, text) in cases {
            let sentence: String? = ArchipelagoGuideFeedback.sentence(for: status, level: still, settings: start)
            #expect(sentence == text, "\(status) on \(still.id)")
            switch status {
            case .solved: kinds.insert("solved")
            case .blocked(.missedStone): kinds.insert("missedStone")
            case .blocked(.touchedVolume): kinds.insert("touchedVolume")
            case .blocked(.crossing): kinds.insert("crossing")
            case .failed(.noMovesLeft): kinds.insert("noMovesLeft")
            case .failed(.impossible): kinds.insert("impossible")
            case .playing: break
            }
        }
        #expect(kinds.count == 6, "6 of 6 status kinds")
        #expect(ArchipelagoGuideFeedback.sentence(for: .playing, level: still, settings: start) == nil)
        #expect(ArchipelagoGuideFeedback.nothingToAcknowledge == "Nothing to acknowledge.")
        #expect(ArchipelagoGuideFeedback.outOfMovesSentence == Self.outOfMovesText, "the SceneAnnouncements literal")
    }

    @Test func blockSentencesOnADriftingLevelNameTheFailingTick() throws {
        // US3 scenarios 1 … 3 exactly: a judgement that fails at tick 3 (0-based).
        let drifting: HarmonicArchipelagoLevel = try Self.tickThreeLevel()
        let settings: ArchipelagoSettings = drifting.startSettings
        let judgement: ArchipelagoJudgement = HarmonicArchipelagoField.judge(drifting, settings: settings)
        #expect(judgement.failingTick == 3, "the tick-3 fixture fails first at tick 3: \(judgement)")
        #expect(judgement.reason == .missedStone(bridge: 0, stone: 0))
        let cases: [(ArchipelagoReason, String)] = [
            (.missedStone(bridge: 1, stone: 0), "Bridge 2 misses stone 1 at tick 4 of 7."),
            (.touchedVolume(bridge: 0, volume: 1), "Bridge 1 touches storm 2 at tick 4 of 7."),
            (.crossing(first: 0, second: 2), "Bridges 1 and 3 come too close where they cross at tick 4 of 7."),
        ]
        for (reason, text) in cases {
            #expect(ArchipelagoGuideFeedback.sentence(for: .blocked(reason), level: drifting, settings: settings)
                    == text, "\(reason)")
        }
        var played: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: drifting)
        Self.apply(.commit(tick: 1), to: &played)
        #expect(played.state.status == .blocked(.missedStone(bridge: 0, stone: 0)))
        #expect(Self.sentence(played) == "Bridge 1 misses stone 1 at tick 4 of 7.")
        // The shared drift fixture fails at tick 4: "at tick 5 of 7"; the same geometry without drift has no clause.
        let shared: HarmonicArchipelagoLevel = try ArchipelagoFixtures.drift()
        #expect(ArchipelagoGuideFeedback.sentence(for: .blocked(.missedStone(bridge: 0, stone: 0)), level: shared,
                                                  settings: shared.startSettings)
                == "Bridge 1 misses stone 1 at tick 5 of 7.")
        let calm: HarmonicArchipelagoLevel = try ArchipelagoFixtures.drift(id: "ha-07-calm", drift: 0)
        #expect(ArchipelagoGuideFeedback.sentence(for: .blocked(.missedStone(bridge: 0, stone: 0)), level: calm,
                                                  settings: calm.startSettings) == "Bridge 1 misses stone 1.")

        // ha-081 (drift above 0) committed at its start: the clause of its own judgement's failing tick.
        let band5: HarmonicArchipelagoLevel = try Self.entry("ha-081").level
        #expect(band5.drift > 0, "ha-081 drifts")
        var start: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: band5)
        Self.apply(.commit(tick: 1), to: &start)
        let judged: ArchipelagoJudgement = HarmonicArchipelagoField.judge(band5, settings: band5.startSettings)
        let tick: Int = try #require(judged.failingTick, "ha-081 does not hold at its start")
        guard case .blocked(let reason) = start.state.status else {
            Issue.record("ha-081 start commit is \(start.state.status)")
            return
        }
        let base: String
        switch reason {
        case .missedStone(let bridge, let stone): base = "Bridge \(bridge + 1) misses stone \(stone + 1)"
        case .touchedVolume(let bridge, let volume): base = "Bridge \(bridge + 1) touches storm \(volume + 1)"
        case .crossing(let first, let second):
            base = "Bridges \(first + 1) and \(second + 1) come too close where they cross"
        }
        #expect(Self.sentence(start) == base + " at tick \(tick + 1) of 7.", "ha-081 start")
        print("PROBE feedback-drift ha-081 start tick \(tick + 1) \(reason)")
    }

    @Test func playedStatusesGiveTheirSentences() throws {
        let first: ArchipelagoCurriculumEntry = try Self.entry("ha-001")
        var kinds: Set<String> = []
        // Solved: the witness target committed.
        let solvedStart: (HarmonicArchipelagoPlay, Int) = Self.at(first.level, first.target)
        var solved: HarmonicArchipelagoPlay = solvedStart.0
        Self.apply(.commit(tick: solvedStart.1), to: &solved)
        #expect(solved.state.status == .solved)
        #expect(Self.sentence(solved) == Self.solvedText)
        if solved.state.status == .solved { kinds.insert("solved") }

        // The three blocks from the play fixtures (drift 0; file header of HarmonicArchipelagoPlayTests).
        var stone: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(
            level: try ArchipelagoPlayFixture.stoneLevel(id: "feedback-stone", budget: 12))
        Self.apply(.commit(tick: 1), to: &stone)
        #expect(stone.state.status == .blocked(.missedStone(bridge: 0, stone: 0)))
        #expect(Self.sentence(stone) == "Bridge 1 misses stone 1.")
        if case .blocked(.missedStone) = stone.state.status { kinds.insert("missedStone") }
        var storm: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(
            level: try ArchipelagoPlayFixture.volumeLevel(id: "feedback-volume", budget: 5))
        Self.apply(.commit(tick: 1), to: &storm)
        #expect(storm.state.status == .blocked(.touchedVolume(bridge: 0, volume: 0)))
        #expect(Self.sentence(storm) == "Bridge 1 touches storm 1.")
        if case .blocked(.touchedVolume) = storm.state.status { kinds.insert("touchedVolume") }
        var cross: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(
            level: try ArchipelagoPlayFixture.crossingLevel(id: "feedback-crossing", budget: 5))
        Self.apply(.commit(tick: 1), to: &cross)
        #expect(cross.state.status == .blocked(.crossing(first: 0, second: 1)))
        #expect(Self.sentence(cross) == "Bridges 1 and 2 come too close where they cross.")
        if case .blocked(.crossing) = cross.state.status { kinds.insert("crossing") }

        // Out of moves: every move spent away from the answer, then a commit.
        let spentStart: (HarmonicArchipelagoPlay, Int) = Self.spending(first.level, moves: first.level.budget)
        var failed: HarmonicArchipelagoPlay = spentStart.0
        Self.apply(.commit(tick: spentStart.1), to: &failed)
        #expect(failed.state.status == .failed(.noMovesLeft))
        #expect(Self.sentence(failed) == Self.outOfMovesText)
        if failed.state.status == .failed(.noMovesLeft) { kinds.insert("noMovesLeft") }

        // Impossible: the span fixture marked certifiedImpossible fails on any commit.
        var impossible: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: try ArchipelagoFixtures.impossible())
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        #expect(Self.sentence(impossible) == Self.noSettingText)
        if impossible.state.status == .failed(.impossible) { kinds.insert("impossible") }
        #expect(kinds.count == 6, "6 of 6 status kinds produced by plays: \(kinds.sorted())")
    }

    // MARK: Hint levels (US3 scenario 5, FR-R03G0407-006)

    /// Checks hint levels 0 … 3 of `play` against the witness solved from its current settings; returns the level-3
    /// sentence.
    @discardableResult
    static func checkHintLevels(_ play: HarmonicArchipelagoPlay, name: String) throws -> String {
        let level: HarmonicArchipelagoLevel = play.level
        let witness: ArchipelagoWitness = try Self.witness(play)
        let move: HarmonicArchipelagoPuzzle.Move = try #require(witness.tunes.first)
        let island: Int = move.island
        let kind: ArchipelagoHintControl = move.phase ? .crown : .rock
        let forward: Bool = move.by > 0
        var tunes: Int = 0
        for tune in witness.tunes where tune.island == island && tune.phase == move.phase { tunes += 1 }
        let shape: ArchipelagoIsland = level.islands[island]
        let place: Int = (move.phase ? witness.target.steps[island] : witness.target.modes[island]) + 1
        let count: Int = move.phase ? shape.steps : shape.modes.count
        let mode: Int? = move.phase ? nil : shape.modes[place - 1]
        #expect(move.phase ? shape.hasPhaseControl : shape.hasModeControl, "\(name): the witness tunes a control")

        #expect(Self.hint(0, play) == .none, "\(name) level 0 shows nothing")
        #expect(Self.hint(0, play).text == "")
        let first: ArchipelagoHint = Self.hint(1, play)
        #expect(first == .island(island), "\(name) level 1 is \(first)")
        #expect(first.text == "Work on island \(island + 1).", "\(name): \(first.text)")
        let second: ArchipelagoHint = Self.hint(2, play)
        #expect(second == .control(island: island, kind: kind, forward: forward), "\(name) level 2 is \(second)")
        #expect(second.text == "Tune island \(island + 1)'s \(move.phase ? "crown" : "rock") "
                + "\(forward ? "forward" : "back").", "\(name): \(second.text)")
        let third: ArchipelagoHint = Self.hint(3, play)
        #expect(third == .target(island: island, kind: kind, place: place, of: count, mode: mode, tunes: tunes,
                                 forward: forward), "\(name) level 3 is \(third)")
        #expect(Self.hint(4, play) == third, "\(name): a ladder above 3 is level 3")
        let word: String = tunes == 1 ? "tune" : "tunes"
        let targetText: String = move.phase ? "crown to step \(place) of \(count)"
            : "rock to mode \(mode ?? 0), place \(place) of \(count)"
        #expect(third.text == "Set island \(island + 1)'s \(targetText) (\(tunes) \(word) "
                + "\(forward ? "forward" : "back")).", "\(name): \(third.text)")
        return third.text
    }

    @Test func hintLevelsNameTheWitnessFromTheCurrentSettings() throws {
        // ha-001: island 1 (modes [1, 2, 3], 4 steps) from (0, 0) to (1, 2): a rock tune forward, then two crown
        // tunes forward (an exact half goes +1).
        let first: ArchipelagoCurriculumEntry = try Self.entry("ha-001")
        let firstPlay: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: first.level)
        let firstText: String = try Self.checkHintLevels(firstPlay, name: "ha-001 start")
        #expect(firstText == "Set island 1's rock to mode 2, place 2 of 3 (1 tune forward).")
        #expect(Self.hint(2, firstPlay).text == "Tune island 1's rock forward.")
        let rockSet: ArchipelagoSettings = ArchipelagoSettings(modes: [1, 0], steps: [0, 0])
        let crownText: String = try Self.checkHintLevels(Self.at(first.level, rockSet).0, name: "ha-001 rock set")
        #expect(crownText == "Set island 1's crown to step 3 of 4 (2 tunes forward).")
        // ha-002: island 1 (modes [2, 3, 5]) from (0, 1) to (2, 0): both controls go back (US3 scenario 5's form).
        let back: ArchipelagoCurriculumEntry = try Self.entry("ha-002")
        let backPlay: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: back.level)
        let backText: String = try Self.checkHintLevels(backPlay, name: "ha-002 start")
        #expect(backText == "Set island 1's rock to mode 5, place 3 of 3 (1 tune back).")
        #expect(Self.hint(2, backPlay).text == "Tune island 1's rock back.")
        let backCrown: ArchipelagoSettings = ArchipelagoSettings(modes: [2, 0], steps: [1, 0])
        let backCrownText: String = try Self.checkHintLevels(Self.at(back.level, backCrown).0, name: "ha-002 rock set")
        #expect(backCrownText == "Set island 1's crown to step 1 of 4 (1 tune back).")

        // ha-041: islands 1 and 3 tuned; from the start island 1's rock, then with island 1 at its target island 3's
        // rock goes back.
        let linked: ArchipelagoCurriculumEntry = try Self.entry("ha-041")
        let linkedText: String = try Self.checkHintLevels(HarmonicArchipelagoPlay(level: linked.level),
                                                          name: "ha-041 start")
        #expect(linkedText == "Set island 1's rock to mode 3, place 2 of 3 (1 tune forward).")
        let islandOne: ArchipelagoSettings = ArchipelagoSettings(modes: [1, 0, 0, 0], steps: [2, 0, 1, 0])
        let oneText: String = try Self.checkHintLevels(Self.at(linked.level, islandOne).0, name: "ha-041 island 1 set")
        #expect(oneText == "Set island 3's rock to mode 5, place 3 of 3 (1 tune back).")
        let islandThree: ArchipelagoSettings = ArchipelagoSettings(modes: [1, 0, 2, 0], steps: [2, 0, 1, 0])
        let threeText: String = try Self.checkHintLevels(Self.at(linked.level, islandThree).0,
                                                         name: "ha-041 rocks set")
        #expect(threeText == "Set island 3's crown to step 4 of 4 (2 tunes forward).")

        // ha-081 (drift): island 1's rock first, then its crown.
        let drift: ArchipelagoCurriculumEntry = try Self.entry("ha-081")
        let driftText: String = try Self.checkHintLevels(HarmonicArchipelagoPlay(level: drift.level),
                                                         name: "ha-081 start")
        #expect(driftText == "Set island 1's rock to mode 2, place 2 of 3 (1 tune forward).")
        var driftSet: ArchipelagoSettings = drift.level.startSettings
        driftSet.modes[0] = 1
        let driftNext: String = try Self.checkHintLevels(Self.at(drift.level, driftSet).0, name: "ha-081 rock set")
        #expect(driftNext == "Set island 1's crown to step 2 of 4 (1 tune forward).")

        // A blocked commit keeps the settings, so the hint is the one from the start.
        var blocked: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: first.level)
        Self.apply(.commit(tick: 1), to: &blocked)
        if case .blocked = blocked.state.status {} else { Issue.record("ha-001 start commit: \(blocked.state.status)") }
        let blockedText: String = try Self.checkHintLevels(blocked, name: "ha-001 blocked")
        #expect(blockedText == firstText)
    }

    // MARK: Hints on all 100 levels (SC-R03G0407-004)

    @Test func levelThreeHintsSolveEveryCatalogLevel() throws {
        let curriculum: ArchipelagoCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        var solvedCount: Int = 0
        for entry in curriculum.entries {
            let level: HarmonicArchipelagoLevel = entry.level
            var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
            var tick: Int = 0
            var committed: Bool = false
            let rounds: Int = 2 * level.islands.count + 1
            following: for _ in 0..<rounds {
                let hint: ArchipelagoHint = Self.hint(3, play)
                switch hint {
                case .target(let island, let kind, let place, let count, let mode, let tunes, let forward):
                    guard island >= 0, island < level.islands.count, place >= 1, place <= count else {
                        Issue.record("\(level.id): hint names island \(island) place \(place) of \(count)")
                        break following
                    }
                    let shape: ArchipelagoIsland = level.islands[island]
                    let crown: Bool = kind == .crown
                    #expect(count == (crown ? shape.steps : shape.modes.count), "\(level.id): \(count) places")
                    #expect(mode == (crown ? nil : shape.modes[place - 1]), "\(level.id): mode number")
                    #expect(tunes >= 1 && tunes <= max(1, count / 2), "\(level.id): \(tunes) tunes on \(count)")
                    let current: Int = crown ? play.state.settings.steps[island] : play.state.settings.modes[island]
                    #expect(place - 1 != current, "\(level.id): the hint changes a control")
                    #expect(forward || count > 2, "\(level.id): a two-place control is tuned forward")
                    tick += 1
                    let action: HarmonicArchipelagoAction = crown
                        ? .setPhase(island: island, step: place - 1, tick: tick)
                        : .setMode(island: island, index: place - 1, tick: tick)
                    if case .failure(let rejected) = play.apply(action) {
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

    // MARK: Special hints (US3 scenarios 6, 7; FR-R03G0407-007)

    @Test func specialHintsHaveTheirSentences() throws {
        let first: ArchipelagoCurriculumEntry = try Self.entry("ha-001")
        // Ready: the settings already solve.
        let readyStart: (HarmonicArchipelagoPlay, Int) = Self.at(first.level, first.target)
        var ready: HarmonicArchipelagoPlay = readyStart.0
        for ladder in 1...3 {
            let hint: ArchipelagoHint = Self.hint(ladder, ready)
            #expect(hint == .ready, "ready at level \(ladder)")
            #expect(hint.text == Self.readyText)
        }
        // Solved: the hint refuses with its sentence.
        Self.apply(.commit(tick: readyStart.1), to: &ready)
        #expect(ready.state.status == .solved)
        for ladder in 1...3 {
            let hint: ArchipelagoHint = Self.hint(ladder, ready)
            #expect(hint == .solved, "solved at level \(ladder)")
            #expect(hint.text == Self.solvedHintText)
        }
        // Not enough moves: no move left and the answer still differs.
        let spentStart: (HarmonicArchipelagoPlay, Int) = Self.spending(first.level, moves: first.level.budget)
        var spent: HarmonicArchipelagoPlay = spentStart.0
        #expect(spent.state.status == .playing)
        #expect(spent.state.settings != first.target)
        for ladder in 1...3 {
            let hint: ArchipelagoHint = Self.hint(ladder, spent)
            #expect(hint == .notEnoughMoves, "not enough moves at level \(ladder)")
            #expect(hint.text == Self.notEnoughText)
        }
        // Not enough moves with moves left: ha-041 changes 4 controls (both of islands 1 and 3).
        let four: ArchipelagoCurriculumEntry = try Self.entry("ha-041")
        let fourLevel: HarmonicArchipelagoLevel = four.level
        var changed: Int = 0
        let fourStart: ArchipelagoSettings = fourLevel.startSettings
        for island in 0..<fourLevel.islands.count {
            if fourStart.modes[island] != four.target.modes[island] { changed += 1 }
            if fourStart.steps[island] != four.target.steps[island] { changed += 1 }
        }
        #expect(changed == 4, "ha-041 changes four controls")
        let short: HarmonicArchipelagoPlay = Self.spending(fourLevel, moves: fourLevel.budget - 3).0
        #expect(fourLevel.budget - short.state.movesSpent == 3)
        #expect(Self.hint(1, short) == .notEnoughMoves, "3 moves left for 4 changed controls")
        #expect(Self.hint(3, short).text == Self.notEnoughText)
        let enough: HarmonicArchipelagoPlay = Self.spending(fourLevel, moves: fourLevel.budget - 4).0
        if case .target = Self.hint(3, enough) {} else {
            Issue.record("4 moves left for 4 changed controls gives \(Self.hint(3, enough))")
        }
        // Failed: the failure's sentence.
        Self.apply(.commit(tick: spentStart.1), to: &spent)
        #expect(spent.state.status == .failed(.noMovesLeft))
        let failedHint: ArchipelagoHint = Self.hint(1, spent)
        #expect(failedHint == .failed(.noMovesLeft))
        #expect(failedHint.text == Self.outOfMovesText)
        var impossible: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: try ArchipelagoFixtures.impossible())
        Self.apply(.commit(tick: 1), to: &impossible)
        #expect(impossible.state.status == .failed(.impossible))
        let impossibleHint: ArchipelagoHint = Self.hint(2, impossible)
        #expect(impossibleHint == .failed(.impossible))
        #expect(impossibleHint.text == Self.noSettingText)
        // Unsolvable: the span fixture with a stone 48,000 above any crest its driver reaches.
        let unreachable: HarmonicArchipelagoLevel = try ArchipelagoFixtures.base(
            id: "ha-unreachable", stones: [ArchipelagoFixtures.stone(0, 0, ArchipelagoFixtures.point(4_000, 0, 50_000),
                                                                     radius: 1)])
        let result: ArchipelagoSolverResult = try HarmonicArchipelagoSolver.solve(unreachable)
        guard case .unsolvable = result else {
            Issue.record("the unreachable level is \(result)")
            return
        }
        let none: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: unreachable)
        for ladder in 1...3 {
            let hint: ArchipelagoHint = Self.hint(ladder, none)
            #expect(hint == .unsolvable, "no answer at level \(ladder)")
            #expect(hint.text == Self.noSettingText)
        }
        // Undecided (the solver's budget ran out): the value's sentence.
        #expect(ArchipelagoHint.undecided.text == Self.undecidedText)
    }

    @Test func hintTextsOfTheContract() {
        let cases: [(ArchipelagoHint, String)] = [
            (.island(1), "Work on island 2."),
            (.island(0), "Work on island 1."),
            (.control(island: 1, kind: .crown, forward: true), "Tune island 2's crown forward."),
            (.control(island: 1, kind: .rock, forward: false), "Tune island 2's rock back."),
            (.target(island: 1, kind: .crown, place: 3, of: 4, mode: nil, tunes: 1, forward: false),
             "Set island 2's crown to step 3 of 4 (1 tune back)."),
            (.target(island: 1, kind: .rock, place: 2, of: 3, mode: 3, tunes: 1, forward: true),
             "Set island 2's rock to mode 3, place 2 of 3 (1 tune forward)."),
            (.target(island: 0, kind: .rock, place: 2, of: 2, mode: 4, tunes: 1, forward: true),
             "Set island 1's rock to mode 4, place 2 of 2 (1 tune forward)."),
            (.target(island: 4, kind: .crown, place: 1, of: 8, mode: nil, tunes: 3, forward: true),
             "Set island 5's crown to step 1 of 8 (3 tunes forward)."),
            (.ready, Self.readyText),
            (.notEnoughMoves, Self.notEnoughText),
            (.undecided, Self.undecidedText),
            (.unsolvable, Self.noSettingText),
            (.solved, Self.solvedHintText),
            (.failed(.noMovesLeft), Self.outOfMovesText),
            (.failed(.impossible), Self.noSettingText),
            (.none, ""),
        ]
        for (hint, text) in cases {
            #expect(hint.text == text, "\(hint)")
            #expect(ArchipelagoGuideFeedback.hintSentence(hint) == text, "\(hint)")
        }
    }
}
