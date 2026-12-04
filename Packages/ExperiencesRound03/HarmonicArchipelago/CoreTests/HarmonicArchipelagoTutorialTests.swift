// HarmonicArchipelagoTutorialTests — feature R03-G04-07 T-R03G0407-007 (agent D) (FR-R03G0407-001, 002;
// SC-R03G0407-001; US1 scenarios 1 … 5; edge cases "Tutorial during a refused action", "Undo, redo, restart and
// commit in the tutorial", "Leaving level 1 mid-tutorial"; research D7; contracts/guide.md §HarmonicArchipelagoCore).
// The tutorial of Harmonic Archipelago: the shared `TutorialContract` "harmonic-archipelago-basics" with the steps
// tune (`.move`), check (`.solveLevel("ha-001")`), back (`.solveLevel("ha-002")`) and free (`.acknowledge`) and the
// four US1 texts; a scripted transcript on the curriculum's ha-001 and ha-002 (a refused phase tune on fixed island
// 2 (`fixedIsland`, cue `lockIsland`), a refused tune by 0, a refused set on the fixed island, an accepted mode tune,
// undo, redo, restart, a commit that does not solve, the sets of the witness target and a solving commit on ha-001;
// the sets and a solving commit on ha-002; a stray move; the acknowledge) shows each instruction exactly once in order
// and ends finished, while refusals, undo, redo, restart, non-solving commits and events that do not meet the current
// condition advance nothing; `event(for:)` maps every tune and set to `moved` and undo, redo, restart and commit to
// nothing; `restore(step:)` lands on step n for n = 0 … 4; instructions appear only on ha-001 and ha-002 and only
// when enabled; the 8 card levels give their curriculum note once (a seen card gives nil, cards are off with the
// tutorial), and the `oneBridge` and `tuneBack` levels have none.
// The caller's mapping is written here from the contract (research D7): an accepted action's
// `ArchipelagoTutorial.event(for:)`, an accepted commit that solves level id → `solved(id)`, the acknowledge
// control → `acknowledged`; refused actions are not passed in. Mirrors Prism Symphony's R03-G03-07 tutorial tests.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["tune", "check", "back", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "tune": "Twist an island's crown to shift its wave, or drag its rock to change the wave's shape.",
        "check": "Make the bridge pass both stepping stones in order, then press Check.",
        "back": "Tunes wrap round: one step back can be shorter than three forward.",
        "free": "Undo, Redo and Restart are free; only tunes and sets use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0407-002).
    static let cardLevels: [String] = ["ha-021", "ha-022", "ha-041", "ha-042", "ha-061", "ha-062", "ha-081", "ha-082"]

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

    /// The first island of `level` with no adjustable control, or nil.
    static func fixedIsland(_ level: HarmonicArchipelagoLevel) -> Int? {
        for index in 0..<level.islands.count where !level.islands[index].isAdjustable { return index }
        return nil
    }

    // MARK: Transcript driver

    /// A tutorial run: the contract progress, the instructions shown in order (a repeat of the same text is not a
    /// new instruction) and the level being played.
    struct Run {
        var progress: TutorialContractProgress
        var shown: [String] = []
        var levelID: String

        /// Records the instruction now shown on the current level, if it differs from the last one shown.
        mutating func observe() {
            guard let text = ArchipelagoTutorial.instruction(progress: progress, levelID: levelID, enabled: true) else {
                return
            }
            if shown.last != text { shown.append(text) }
        }

        /// Applies `event` and returns whether the step advanced.
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = progress.apply(event, in: ArchipelagoTutorial.contract)
            observe()
            return advanced
        }
    }

    /// Applies `action` to `play` and maps it to a tutorial event as the caller does: a refusal → nil; an accepted
    /// commit that solves → `solved(level id)`; any other accepted action → `ArchipelagoTutorial.event(for:)`.
    static func event(after action: HarmonicArchipelagoAction,
                      on play: inout HarmonicArchipelagoPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let status):
            if case .commit = action, status == .solved { return .solved(play.level.id) }
            return ArchipelagoTutorial.event(for: action)
        }
    }

    /// Plays `entry` to its witness target (one set per differing control, per island its mode then its phase), then
    /// commits; returns the events. `tick` is the first tick to use.
    static func solvingEvents(_ entry: ArchipelagoCurriculumEntry, on play: inout HarmonicArchipelagoPlay,
                              from tick: Int) -> [TutorialEvent] {
        var events: [TutorialEvent] = []
        var next: Int = tick
        let target: ArchipelagoSettings = entry.target
        for island in 0..<target.modes.count {
            if play.state.settings.modes[island] != target.modes[island] {
                let action: HarmonicArchipelagoAction = .setMode(island: island, index: target.modes[island],
                                                                 tick: next)
                if let event = event(after: action, on: &play) { events.append(event) }
                next += 1
            }
            if play.state.settings.steps[island] != target.steps[island] {
                let action: HarmonicArchipelagoAction = .setPhase(island: island, step: target.steps[island],
                                                                  tick: next)
                if let event = event(after: action, on: &play) { events.append(event) }
                next += 1
            }
        }
        if let event = event(after: .commit(tick: next), on: &play) { events.append(event) }
        #expect(play.state.status == .solved, "\(entry.level.id) solved by its witness target")
        return events
    }

    // MARK: Contract (FR-R03G0407-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = ArchipelagoTutorial.contract
        #expect(contract.id == "harmonic-archipelago-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("ha-001"))
            #expect(contract.steps[2].condition == .solveLevel("ha-002"))
            #expect(contract.steps[3].condition == .acknowledge)
        }
        for id in Self.stepIDs {
            #expect(ArchipelagoTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(ArchipelagoTutorial.text(stepID: "unknown") == "")
        #expect(ArchipelagoTutorial.cardLevels == Self.cardLevels)
        #expect(ArchipelagoTutorial.cardLevels == ArchipelagoLevelRules.cardIDs)
        #expect(contract.steps.count == ArchipelagoLevelRules.finishedStep)
    }

    @Test func eventMappingOfEveryActionKind() {
        let moves: [HarmonicArchipelagoAction] = [
            .tuneMode(island: 0, by: 1, tick: 1), .tuneMode(island: 1, by: -1, tick: 1),
            .tunePhase(island: 0, by: 1, tick: 1), .tunePhase(island: 2, by: -1, tick: 1),
            .setMode(island: 0, index: 2, tick: 1), .setPhase(island: 0, step: 3, tick: 1),
        ]
        for action in moves { #expect(ArchipelagoTutorial.event(for: action) == .moved, "\(action) is a move") }
        let free: [HarmonicArchipelagoAction] = [.undo(tick: 1), .redo(tick: 1), .restart(tick: 1), .commit(tick: 1)]
        for action in free { #expect(ArchipelagoTutorial.event(for: action) == nil, "\(action) is no move") }
    }

    // MARK: Transcript (SC-R03G0407-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: ArchipelagoCurriculumEntry = try Self.entry("ha-001")
        let second: ArchipelagoCurriculumEntry = try Self.entry("ha-002")
        let contract: TutorialContract = ArchipelagoTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "ha-001")
        run.observe()
        #expect(run.shown == [Self.texts["tune"] ?? ""], "level 1 opens with the tune instruction only")

        // Level 1: a refused tune on the fixed island, a refused tune by 0, a refused set, then an accepted tune.
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: first.level)
        let fixed: Int = try #require(Self.fixedIsland(first.level), "ha-001 has a fixed island")
        let start: HarmonicArchipelagoState = play.state
        switch play.apply(.tunePhase(island: fixed, by: 1, tick: 1)) {
        case .success: Issue.record("a crown tune of fixed island \(fixed + 1) was accepted")
        case .failure(let rejected): #expect(rejected == ActionRejected(reason: .fixedIsland, cue: .lockIsland))
        }
        #expect(play.state == start, "a refused tune changes nothing")
        let refusedFixed: TutorialEvent? = Self.event(after: .tuneMode(island: fixed, by: 1, tick: 1), on: &play)
        #expect(refusedFixed == nil, "a refused rock tune on the fixed island is no event")
        let refusedZero: TutorialEvent? = Self.event(after: .tuneMode(island: 0, by: 0, tick: 1), on: &play)
        #expect(refusedZero == nil, "a refused tune is no event")
        let refusedSet: TutorialEvent? = Self.event(after: .setPhase(island: fixed, step: 0, tick: 1), on: &play)
        #expect(refusedSet == nil, "a refused set is no event")
        #expect(play.state == start, "refusals change nothing")
        #expect(run.progress.step == 0, "refusals advance nothing")
        let tuned: TutorialEvent? = Self.event(after: .tuneMode(island: 0, by: 1, tick: 2), on: &play)
        #expect(tuned == .moved)
        if let tuned {
            let advanced: Bool = run.send(tuned)
            #expect(advanced, "an accepted tune completes the tune step")
        }
        #expect(run.progress.step == 1)
        // Undo, redo, restart and a commit that does not solve map to nothing.
        let controls: [HarmonicArchipelagoAction] = [.undo(tick: 3), .redo(tick: 4), .restart(tick: 5),
                                                     .commit(tick: 6)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        if case .blocked = play.state.status {} else { Issue.record("the start commit is \(play.state.status)") }
        #expect(run.progress.step == 1, "undo, redo, restart and commit advance nothing")
        // A move and an acknowledge do not meet the check step's condition, nor does another level's solve.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        let otherSolve: Bool = run.send(.solved("ha-002"))
        #expect(!movedInCheck && !acknowledgedInCheck && !otherSolve)
        #expect(run.progress.step == 1)
        // The solve of ha-001 by the witness sets and a commit.
        let firstEvents: [TutorialEvent] = Self.solvingEvents(first, on: &play, from: 7)
        #expect(firstEvents.last == .solved("ha-001"))
        for event in firstEvents { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving ha-001 completes the check step")

        // Leaving level 1 for another level shows nothing; level 2 shows the back instruction.
        run.levelID = "ha-003"
        #expect(ArchipelagoTutorial.instruction(progress: run.progress, levelID: "ha-003", enabled: true) == nil)
        run.levelID = "ha-002"
        run.observe()
        let repeated: Bool = run.send(.solved("ha-001"))
        #expect(!repeated, "solving ha-001 again does not complete the back step")
        var secondPlay: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: second.level)
        let secondEvents: [TutorialEvent] = Self.solvingEvents(second, on: &secondPlay, from: 1)
        #expect(secondEvents.last == .solved("ha-002"))
        for event in secondEvents { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving ha-002 completes the back step")
        let movedInFree: Bool = run.send(.moved)
        #expect(!movedInFree, "a move does not acknowledge")
        let acknowledged: Bool = run.send(.acknowledged)
        #expect(acknowledged, "the acknowledge completes the free step")
        #expect(run.progress.finished)
        #expect(run.progress.currentStep(in: contract) == nil)
        let afterEnd: Bool = run.send(.acknowledged)
        #expect(!afterEnd, "nothing advances a finished tutorial")

        var expected: [String] = []
        for id in Self.stepIDs { expected.append(Self.texts[id] ?? "") }
        #expect(run.shown == expected, "the four instructions in order, each once")
        #expect(ArchipelagoTutorial.instruction(progress: run.progress, levelID: "ha-001", enabled: true) == nil)
        #expect(ArchipelagoTutorial.instruction(progress: run.progress, levelID: "ha-002", enabled: true) == nil)
    }

    @Test func anAcceptedSetIsAMoveAndControlsAreNot() throws {
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-002")
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: entry.level)
        let current: Int = play.state.settings.steps[0]
        let set: TutorialEvent? = Self.event(after: .setPhase(island: 0, step: current, tick: 1), on: &play)
        #expect(set == .moved, "a set, even to the current step, is a move")
        var progress: TutorialContractProgress = ArchipelagoTutorial.restore(step: 0)
        if let set {
            let advanced: Bool = progress.apply(set, in: ArchipelagoTutorial.contract)
            #expect(advanced, "a set completes the tune step")
        }
        #expect(progress.step == 1)
        // From step 0, undo, redo, restart and a commit leave the tune step open.
        var fresh: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: entry.level)
        var untouched: TutorialContractProgress = ArchipelagoTutorial.restore(step: 0)
        let controls: [HarmonicArchipelagoAction] = [.commit(tick: 1), .undo(tick: 2), .redo(tick: 3),
                                                     .restart(tick: 4), .undo(tick: 5)]
        for action in controls {
            if let event = Self.event(after: action, on: &fresh) {
                _ = untouched.apply(event, in: ArchipelagoTutorial.contract)
            }
        }
        #expect(untouched.step == 0, "controls never complete the tune step")
        // A set past the end of the mode list or phase ring is refused and is no event.
        let modes: Int = entry.level.islands[0].modes.count
        let steps: Int = entry.level.islands[0].steps
        let refusedMode: TutorialEvent? = Self.event(after: .setMode(island: 0, index: modes, tick: 6), on: &fresh)
        let refusedStep: TutorialEvent? = Self.event(after: .setPhase(island: 0, step: steps, tick: 6), on: &fresh)
        #expect(refusedMode == nil && refusedStep == nil, "a refused set is no event")
    }

    // MARK: Restore (research D7)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = ArchipelagoTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("ha-001"), .solved("ha-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = ArchipelagoTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
    }

    // MARK: Where instructions appear (FR-R03G0407-001, US1 scenario 5)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["ha-003", "ha-020", "ha-021", "ha-100", "ha-101", "ps-001"]
        for n in 0...3 {
            let progress: TutorialContractProgress = ArchipelagoTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["ha-001", "ha-002"] {
                #expect(ArchipelagoTutorial.instruction(progress: progress, levelID: level, enabled: true) == text,
                        "step \(n) on \(level)")
                #expect(ArchipelagoTutorial.instruction(progress: progress, levelID: level, enabled: false) == nil,
                        "disabled on \(level)")
            }
            for level in otherLevels {
                #expect(ArchipelagoTutorial.instruction(progress: progress, levelID: level, enabled: true) == nil,
                        "step \(n) on \(level)")
            }
        }
        let finished: TutorialContractProgress = ArchipelagoTutorial.restore(step: 4)
        #expect(ArchipelagoTutorial.instruction(progress: finished, levelID: "ha-001", enabled: true) == nil)
        #expect(ArchipelagoTutorial.instruction(progress: finished, levelID: "ha-002", enabled: true) == nil)
        // US1 scenario 1: a fresh progress on level 1 shows the tune instruction.
        let fresh: TutorialContractProgress = TutorialContractProgress(contract: ArchipelagoTutorial.contract)
        #expect(ArchipelagoTutorial.instruction(progress: fresh, levelID: "ha-001", enabled: true)
                == Self.texts["tune"])
    }

    // MARK: Idea cards (FR-R03G0407-002, US1 scenario 4)

    @Test func ideaCardsShowTheCurriculumNoteOnce() throws {
        let curriculum: ArchipelagoCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let fresh: ArchipelagoProgress = ArchipelagoProgress.fresh
        var cards: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = ArchipelagoTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            if Self.cardLevels.contains(id) {
                cards.append(id)
                #expect(entry.note != nil, "\(id) has a note")
                #expect(entry.idea != nil && entry.idea != .oneBridge && entry.idea != .tuneBack, "\(id) idea")
                #expect(card == entry.note, "\(id) card is its note")
                let seen: ArchipelagoProgress = fresh.markCardSeen(id)
                #expect(seen.cards == [id])
                #expect(ArchipelagoTutorial.ideaCard(levelID: id, progress: seen, enabled: true) == nil, "\(id) seen")
                #expect(ArchipelagoTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil,
                        "\(id) off")
            } else {
                #expect(card == nil, "\(id) has no card")
            }
        }
        #expect(cards == Self.cardLevels)
        let first: ArchipelagoCurriculumEntry = try Self.entry("ha-001")
        let second: ArchipelagoCurriculumEntry = try Self.entry("ha-002")
        #expect(first.idea == .oneBridge && second.idea == .tuneBack)
        #expect(first.note != nil && second.note != nil, "band 1's authored levels have notes but no card")
        #expect(ArchipelagoTutorial.ideaCard(levelID: "ha-021", progress: fresh, enabled: true)
                == "The middle island drives both bridges; tuning it moves the two at once.")
        #expect(ArchipelagoTutorial.ideaCard(levelID: "ha-101", progress: fresh, enabled: true) == nil)
        // Seeing one card leaves the others to show.
        let oneSeen: ArchipelagoProgress = fresh.markCardSeen("ha-021")
        #expect(ArchipelagoTutorial.ideaCard(levelID: "ha-022", progress: oneSeen, enabled: true)
                == "Storm clouds break any bridge that touches them; steer the wave around.")
    }
}
