// HarmonicHelixTutorialTests — feature R03-G01-07 T-R03G0107-005 (agent B) (FR-R03G0107-001, 002;
// SC-R03G0107-001; US1 scenarios 1 … 5; research D4; data-model §HelixTutorial; contracts/guide.md). The tutorial of
// Harmonic Helix: the shared `TutorialContract` "harmonic-helix-basics" with the steps turn (`.move`), check
// (`.solveLevel("hh-001")`), order (`.solveLevel("hh-002")`) and free (`.acknowledge`) and the four US1 texts; a
// scripted transcript on the catalog's hh-001 and hh-002 (accepted turn, refused turn, undo, redo, restart, the sets
// of the witness and a solving commit on hh-001; the sets and a solving commit on hh-002; a stray acknowledge; the
// acknowledge) shows each instruction exactly once in order and ends finished, while refusals, undo, redo, restart
// and events that do not meet the current condition advance nothing; `restore(step:)` lands on step n for n = 0 … 4;
// instructions appear only on hh-001 and hh-002 and only when enabled; the 8 card levels give their catalog note once
// (a seen card gives nil, cards are off with the tutorial), and `oneDial`, `ringOrder` and generated levels have none.
// The event mapping is the caller's (data-model §HelixTutorial): accepted turn or set → `moved`, a commit that solves
// level id → `solved(id)`, the acknowledge control → `acknowledged`; undo, redo, restart and refusals → nothing.
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["turn", "check", "order", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "turn": "Drag the glowing spiral along the braid to turn its dial.",
        "check": "Thread the ring, then press Check.",
        "order": "A spiral threads its rings in order, from the bottom up.",
        "free": "Undo, Redo and Restart are free; only turns use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0107-002).
    static let cardLevels: [String] = ["hh-021", "hh-022", "hh-041", "hh-042", "hh-061", "hh-062", "hh-081", "hh-082"]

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

    // MARK: Transcript driver

    /// A tutorial run: the contract progress, the instructions shown in order (a repeat of the same text is not a
    /// new instruction) and the level being played.
    struct Run {
        var progress: TutorialContractProgress
        var shown: [String] = []
        var levelID: String

        /// Records the instruction now shown on the current level, if it differs from the last one shown.
        mutating func observe() {
            guard let text = HelixTutorial.instruction(progress: progress, levelID: levelID, enabled: true) else {
                return
            }
            if shown.last != text { shown.append(text) }
        }

        /// Applies `event` and returns whether the step advanced.
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = progress.apply(event, in: HelixTutorial.contract)
            observe()
            return advanced
        }
    }

    /// Applies `action` to `play` and maps it to a tutorial event as the caller does: an accepted turn or set →
    /// `moved`; an accepted commit that solves → `solved(level id)`; everything else → nil.
    static func event(after action: HarmonicHelixAction, on play: inout HarmonicHelixPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let state):
            switch action {
            case .turn, .set: return .moved
            case .commit: return state.status == .solved ? .solved(play.level.id) : nil
            case .undo, .redo, .restart: return nil
            }
        }
    }

    /// Plays `entry` to its witness target with one set per dial that differs, then commits; returns the events.
    static func solvingEvents(_ entry: HelixCurriculumEntry, startTick: Int) -> [TutorialEvent] {
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
        var events: [TutorialEvent] = []
        var tick: Int = startTick
        for dial in 0..<entry.target.count where play.state.steps[dial] != entry.target[dial] {
            tick += 1
            if let event = event(after: .set(dial: dial, step: entry.target[dial], tick: tick), on: &play) {
                events.append(event)
            }
        }
        tick += 1
        if let event = event(after: .commit(tick: tick), on: &play) { events.append(event) }
        return events
    }

    // MARK: Contract (FR-R03G0107-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = HelixTutorial.contract
        #expect(contract.id == "harmonic-helix-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("hh-001"))
            #expect(contract.steps[2].condition == .solveLevel("hh-002"))
            #expect(contract.steps[3].condition == .acknowledge)
        }
        for id in Self.stepIDs {
            #expect(HelixTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(HelixTutorial.cardLevels == Self.cardLevels)
    }

    // MARK: Transcript (SC-R03G0107-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: HelixCurriculumEntry = try Self.entry("hh-001")
        let second: HelixCurriculumEntry = try Self.entry("hh-002")
        let contract: TutorialContract = HelixTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "hh-001")
        run.observe()
        #expect(run.shown == [Self.texts["turn"] ?? ""], "level 1 opens with the turn instruction only")

        // Level 1: a refused turn (by 0), then an accepted turn, undo, redo and restart.
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: first.level)
        let refused: TutorialEvent? = Self.event(after: .turn(dial: 0, by: 0, tick: 1), on: &play)
        #expect(refused == nil, "a refused turn is no event")
        #expect(run.progress.step == 0, "a refused turn advances nothing")
        let turned: TutorialEvent? = Self.event(after: .turn(dial: 0, by: 1, tick: 2), on: &play)
        #expect(turned == .moved)
        if let turned {
            let advanced: Bool = run.send(turned)
            #expect(advanced, "an accepted turn completes the turn step")
        }
        #expect(run.progress.step == 1)
        let controls: [HarmonicHelixAction] = [.undo(tick: 3), .redo(tick: 4), .restart(tick: 5)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        #expect(run.progress.step == 1, "undo, redo and restart advance nothing")
        // A move and an acknowledge do not meet the check step's condition.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        #expect(!movedInCheck && !acknowledgedInCheck)
        #expect(run.progress.step == 1)
        // The solve of hh-001 by the witness sets and a commit.
        for event in Self.solvingEvents(first, startTick: 5) { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving hh-001 completes the check step")

        // Level 2: the order instruction, completed by the solve of hh-002.
        run.levelID = "hh-002"
        run.observe()
        let repeated: Bool = run.send(.solved("hh-001"))
        #expect(!repeated, "solving hh-001 again does not complete the order step")
        for event in Self.solvingEvents(second, startTick: 0) { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving hh-002 completes the order step")
        let movedInFree: Bool = run.send(.moved)
        #expect(!movedInFree, "a move does not acknowledge")
        let acknowledged: Bool = run.send(.acknowledged)
        #expect(acknowledged, "the acknowledge completes the free step")
        #expect(run.progress.finished)
        #expect(run.progress.currentStep(in: contract) == nil)

        var expected: [String] = []
        for id in Self.stepIDs { expected.append(Self.texts[id] ?? "") }
        #expect(run.shown == expected, "the four instructions in order, each once")
        #expect(HelixTutorial.instruction(progress: run.progress, levelID: "hh-001", enabled: true) == nil)
        #expect(HelixTutorial.instruction(progress: run.progress, levelID: "hh-002", enabled: true) == nil)
    }

    // MARK: Restore (research D4)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = HelixTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("hh-001"), .solved("hh-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = HelixTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
    }

    // MARK: Where instructions appear (FR-R03G0107-001)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["hh-003", "hh-020", "hh-021", "hh-100", "hh-101"]
        for n in 0...3 {
            let progress: TutorialContractProgress = HelixTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["hh-001", "hh-002"] {
                #expect(HelixTutorial.instruction(progress: progress, levelID: level, enabled: true) == text,
                        "step \(n) on \(level)")
                #expect(HelixTutorial.instruction(progress: progress, levelID: level, enabled: false) == nil,
                        "disabled on \(level)")
            }
            for level in otherLevels {
                #expect(HelixTutorial.instruction(progress: progress, levelID: level, enabled: true) == nil,
                        "step \(n) on \(level)")
            }
        }
        let finished: TutorialContractProgress = HelixTutorial.restore(step: 4)
        #expect(HelixTutorial.instruction(progress: finished, levelID: "hh-001", enabled: true) == nil)
    }

    // MARK: Idea cards (FR-R03G0107-002)

    @Test func ideaCardsShowTheCatalogNoteOnce() throws {
        let curriculum: HelixCurriculum = try Self.loaded.get()
        let fresh: HelixProgress = HelixProgress.fresh
        var cards: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = HelixTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            if Self.cardLevels.contains(id) {
                cards.append(id)
                #expect(entry.note != nil, "\(id) has a note")
                #expect(entry.idea != .oneDial && entry.idea != .ringOrder, "\(id) idea")
                #expect(card == entry.note, "\(id) card is its note")
                let seen: HelixProgress = fresh.markCardSeen(id)
                #expect(seen.cards == [id])
                #expect(HelixTutorial.ideaCard(levelID: id, progress: seen, enabled: true) == nil, "\(id) seen")
                #expect(HelixTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil, "\(id) off")
            } else {
                #expect(card == nil, "\(id) has no card")
            }
        }
        #expect(cards == Self.cardLevels)
        let first: HelixCurriculumEntry = try Self.entry("hh-001")
        let second: HelixCurriculumEntry = try Self.entry("hh-002")
        #expect(first.idea == .oneDial && second.idea == .ringOrder)
        #expect(HelixTutorial.ideaCard(levelID: "hh-021", progress: fresh, enabled: true)
                == "Two dials shape one spiral: one bends it across, one front to back.")
    }
}
