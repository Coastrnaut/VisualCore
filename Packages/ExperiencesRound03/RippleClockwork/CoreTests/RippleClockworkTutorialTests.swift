// RippleClockworkTutorialTests — feature R03-G02-07 T-R03G0207-010 (agent E) (FR-R03G0207-001, 002;
// SC-R03G0207-001; US1 scenarios 1 … 5; edge cases "Undo, redo, restart and commit in the tutorial", "Leaving level 1
// mid-tutorial", "A shift in the tutorial"; research D8; contracts/guide.md §Ripple Clockwork). The tutorial of Ripple
// Clockwork: the shared `TutorialContract` "ripple-clockwork-basics" with the steps turn (`.move`), check
// (`.solveLevel("rc-001")`), order (`.solveLevel("rc-002")`) and free (`.acknowledge`) and the four US1 texts; a
// scripted transcript on the catalog's rc-001 and rc-002 (a refused turn, an accepted turn, undo, redo, restart, a
// commit that does not solve, a refused shift, the set of the witness and a solving commit on rc-001; the set and a
// solving commit on rc-002; a stray move; the acknowledge) shows each instruction exactly once in order and ends
// finished, while refusals, undo, redo, restart, non-solving commits and events that do not meet the current
// condition advance nothing; an accepted shift is a move; `restore(step:)` lands on step n for n = 0 … 4;
// instructions appear only on rc-001 and rc-002 and only when enabled; the 8 card levels give their catalog note once
// (a seen card gives nil, cards are off with the tutorial), and the `oneDial` and `nodeOrder` levels have none.
// The event mapping is written here from the contract alone (data-model §ClockTutorial): an accepted turn, set or
// shift → `moved`, an accepted commit that solves level id → `solved(id)`, the acknowledge control → `acknowledged`;
// undo, redo, restart, other commits and refusals → nothing. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import RippleClockworkCore

@Suite struct RippleClockworkTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["turn", "check", "order", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "turn": "Drag around a gear to turn its dial; the wave point follows.",
        "check": "Bring the wave point into the node, then press Check.",
        "order": "Visit the nodes in order: circle first, then triangle.",
        "free": "Undo, Redo and Restart are free; only turns and shifts use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0207-002).
    static let cardLevels: [String] = ["rc-021", "rc-022", "rc-041", "rc-042", "rc-061", "rc-062", "rc-081", "rc-082"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ClockCurriculum, ClockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ClockCurriculum, ClockCurriculumError> {
        do throws(ClockCurriculumError) {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> ClockCurriculumEntry {
        let curriculum: ClockCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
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
            guard let text = ClockTutorial.instruction(progress: progress, levelID: levelID, enabled: true) else {
                return
            }
            if shown.last != text { shown.append(text) }
        }

        /// Applies `event` and returns whether the step advanced.
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = progress.apply(event, in: ClockTutorial.contract)
            observe()
            return advanced
        }
    }

    /// Applies `action` to `play` and maps it to a tutorial event as the caller does: an accepted turn, set or shift →
    /// `moved`; an accepted commit that solves → `solved(level id)`; everything else → nil.
    static func event(after action: RippleClockworkAction, on play: inout RippleClockworkPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let state):
            switch action {
            case .turn, .set, .shift: return .moved
            case .commit: return state.status == .solved ? .solved(play.level.id) : nil
            case .undo, .redo, .restart: return nil
            }
        }
    }

    /// Plays `entry` to its witness target (one set per differing dial, then the selector shifts), then commits;
    /// returns the events.
    static func solvingEvents(_ entry: ClockCurriculumEntry, startTick: Int) -> [TutorialEvent] {
        var play: RippleClockworkPlay = RippleClockworkPlay(level: entry.level)
        var events: [TutorialEvent] = []
        var tick: Int = startTick
        let target: ClockSettings = entry.target
        for dial in 0..<target.dialSteps.count where play.state.settings.dialSteps[dial] != target.dialSteps[dial] {
            tick += 1
            let action: RippleClockworkAction = .set(dial: dial, step: target.dialSteps[dial], tick: tick)
            if let event = event(after: action, on: &play) { events.append(event) }
        }
        for selector in 0..<target.ratioIndices.count {
            let delta: Int = target.ratioIndices[selector] - play.state.settings.ratioIndices[selector]
            let sign: Int = delta > 0 ? 1 : -1
            for _ in 0..<abs(delta) {
                tick += 1
                if let event = event(after: .shift(selector: selector, by: sign, tick: tick), on: &play) {
                    events.append(event)
                }
            }
        }
        tick += 1
        if let event = event(after: .commit(tick: tick), on: &play) { events.append(event) }
        #expect(play.state.status == .solved, "\(entry.level.id) solved by its witness target")
        return events
    }

    // MARK: Contract (FR-R03G0207-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = ClockTutorial.contract
        #expect(contract.id == "ripple-clockwork-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("rc-001"))
            #expect(contract.steps[2].condition == .solveLevel("rc-002"))
            #expect(contract.steps[3].condition == .acknowledge)
        }
        for id in Self.stepIDs {
            #expect(ClockTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(ClockTutorial.cardLevels == Self.cardLevels)
        #expect(ClockTutorial.cardLevels == ClockLevelRules.cardIDs)
        #expect(contract.steps.count == ClockLevelRules.finishedStep)
    }

    // MARK: Transcript (SC-R03G0207-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: ClockCurriculumEntry = try Self.entry("rc-001")
        let second: ClockCurriculumEntry = try Self.entry("rc-002")
        let contract: TutorialContract = ClockTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "rc-001")
        run.observe()
        #expect(run.shown == [Self.texts["turn"] ?? ""], "level 1 opens with the turn instruction only")

        // Level 1: a refused turn (by 0), a refused shift (rc-001 has no selector), then an accepted turn.
        var play: RippleClockworkPlay = RippleClockworkPlay(level: first.level)
        let refused: TutorialEvent? = Self.event(after: .turn(dial: 0, by: 0, tick: 1), on: &play)
        #expect(refused == nil, "a refused turn is no event")
        let refusedShift: TutorialEvent? = Self.event(after: .shift(selector: 0, by: 1, tick: 1), on: &play)
        #expect(refusedShift == nil, "a refused shift is no event")
        #expect(run.progress.step == 0, "refusals advance nothing")
        let turned: TutorialEvent? = Self.event(after: .turn(dial: 0, by: 1, tick: 2), on: &play)
        #expect(turned == .moved)
        if let turned {
            let advanced: Bool = run.send(turned)
            #expect(advanced, "an accepted turn completes the turn step")
        }
        #expect(run.progress.step == 1)
        // Undo, redo, restart and a commit that does not solve map to nothing.
        let controls: [RippleClockworkAction] = [.undo(tick: 3), .redo(tick: 4), .restart(tick: 5), .commit(tick: 6)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        if case .blocked = play.state.status {} else { Issue.record("the start commit is \(play.state.status)") }
        #expect(run.progress.step == 1, "undo, redo, restart and commit advance nothing")
        // A move and an acknowledge do not meet the check step's condition.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        let otherSolve: Bool = run.send(.solved("rc-002"))
        #expect(!movedInCheck && !acknowledgedInCheck && !otherSolve)
        #expect(run.progress.step == 1)
        // The solve of rc-001 by the witness set and a commit.
        for event in Self.solvingEvents(first, startTick: 6) { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving rc-001 completes the check step")

        // Level 2: the order instruction, completed by the solve of rc-002.
        run.levelID = "rc-002"
        run.observe()
        let repeated: Bool = run.send(.solved("rc-001"))
        #expect(!repeated, "solving rc-001 again does not complete the order step")
        for event in Self.solvingEvents(second, startTick: 0) { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving rc-002 completes the order step")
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
        #expect(ClockTutorial.instruction(progress: run.progress, levelID: "rc-001", enabled: true) == nil)
        #expect(ClockTutorial.instruction(progress: run.progress, levelID: "rc-002", enabled: true) == nil)
    }

    @Test func anAcceptedShiftIsAMove() throws {
        let entry: ClockCurriculumEntry = try Self.entry("rc-041")
        #expect(!entry.level.ratios.isEmpty, "rc-041 has a ratio selector")
        var play: RippleClockworkPlay = RippleClockworkPlay(level: entry.level)
        let start: Int = play.state.settings.ratioIndices[0]
        let by: Int = start + 1 < entry.level.ratios[0].allowed.count ? 1 : -1
        let shifted: TutorialEvent? = Self.event(after: .shift(selector: 0, by: by, tick: 1), on: &play)
        #expect(shifted == .moved, "an accepted shift maps to a move")
        var progress: TutorialContractProgress = ClockTutorial.restore(step: 0)
        if let shifted {
            let advanced: Bool = progress.apply(shifted, in: ClockTutorial.contract)
            #expect(advanced, "a shift completes the turn step")
        }
        #expect(progress.step == 1)
        // A shift past the end is refused and is no event.
        var edge: RippleClockworkPlay = RippleClockworkPlay(level: entry.level)
        let outward: Int = start == 0 ? -1 : 1
        var tick: Int = 0
        if outward == 1 {
            for _ in start..<(entry.level.ratios[0].allowed.count - 1) {
                tick += 1
                _ = edge.apply(.shift(selector: 0, by: 1, tick: tick))
            }
        }
        let refused: TutorialEvent? = Self.event(after: .shift(selector: 0, by: outward, tick: tick + 1), on: &edge)
        #expect(refused == nil, "a refused shift is no event")
    }

    // MARK: Restore (research D8)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = ClockTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("rc-001"), .solved("rc-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = ClockTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
    }

    // MARK: Where instructions appear (FR-R03G0207-001)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["rc-003", "rc-020", "rc-021", "rc-100", "rc-101", "hh-001"]
        for n in 0...3 {
            let progress: TutorialContractProgress = ClockTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["rc-001", "rc-002"] {
                #expect(ClockTutorial.instruction(progress: progress, levelID: level, enabled: true) == text,
                        "step \(n) on \(level)")
                #expect(ClockTutorial.instruction(progress: progress, levelID: level, enabled: false) == nil,
                        "disabled on \(level)")
            }
            for level in otherLevels {
                #expect(ClockTutorial.instruction(progress: progress, levelID: level, enabled: true) == nil,
                        "step \(n) on \(level)")
            }
        }
        let finished: TutorialContractProgress = ClockTutorial.restore(step: 4)
        #expect(ClockTutorial.instruction(progress: finished, levelID: "rc-001", enabled: true) == nil)
        #expect(ClockTutorial.instruction(progress: finished, levelID: "rc-002", enabled: true) == nil)
    }

    // MARK: Idea cards (FR-R03G0207-002)

    @Test func ideaCardsShowTheCatalogNoteOnce() throws {
        let curriculum: ClockCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let fresh: ClockProgress = ClockProgress.fresh
        var cards: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = ClockTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            if Self.cardLevels.contains(id) {
                cards.append(id)
                #expect(entry.note != nil, "\(id) has a note")
                #expect(entry.idea != nil && entry.idea != .oneDial && entry.idea != .nodeOrder, "\(id) idea")
                #expect(card == entry.note, "\(id) card is its note")
                let seen: ClockProgress = fresh.markCardSeen(id)
                #expect(seen.cards == [id])
                #expect(ClockTutorial.ideaCard(levelID: id, progress: seen, enabled: true) == nil, "\(id) seen")
                #expect(ClockTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil, "\(id) off")
            } else {
                #expect(card == nil, "\(id) has no card")
            }
        }
        #expect(cards == Self.cardLevels)
        let first: ClockCurriculumEntry = try Self.entry("rc-001")
        let second: ClockCurriculumEntry = try Self.entry("rc-002")
        #expect(first.idea == .oneDial && second.idea == .nodeOrder)
        #expect(first.note != nil && second.note != nil, "band 1's authored levels have notes but no card")
        #expect(ClockTutorial.ideaCard(levelID: "rc-021", progress: fresh, enabled: true)
                == "Two dials each turn a gear; the wave point is their sum.")
        #expect(ClockTutorial.ideaCard(levelID: "rc-101", progress: fresh, enabled: true) == nil)
    }
}
