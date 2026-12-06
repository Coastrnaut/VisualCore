// BesselFountainTutorialTests — feature R03-G07-07 T-R03G0707-007 (agent C) (FR-R03G0707-001, 002;
// SC-R03G0707-001; US1 scenarios 1 … 5; edge cases "Tutorial during a refused action", "Undo, redo, restart and
// commit in the tutorial", "Leaving level 1 mid-tutorial"; research D7; contracts/guide.md §BesselFountainCore).
// The tutorial of Bessel Fountain: the shared `TutorialContract` "bessel-fountain-basics" with the steps step
// (`.move`), check (`.solveLevel("bf-001")`), lower (`.solveLevel("bf-002")`) and free (`.acknowledge`) and the four
// US1 texts; a scripted transcript on the curriculum's bf-001 and bf-002 (a refused mode step of bf-001's amplitude
// slot (`modeLocked`, cue `lockSlot`), a refused step of a slot outside the basin, an accepted level step −1 (which
// does not raise bf-001), undo, redo, restart, an undo of the restart, a second restart, a commit that does not
// solve, the witness step and a solving commit on bf-001; the witness steps (two lowering steps) and a solving commit
// on bf-002; a stray move; the acknowledge) shows each instruction exactly once in order and ends finished, while
// refusals, undo, redo, restart, non-solving commits and events that do not meet the current condition advance
// nothing (SC-R03G0707-001); `event(for:)` maps every step to `moved` and undo, redo, restart and commit to nothing;
// `restore(step:)` lands on step n for n = 0 … 4, below 0 on step 0 and above 4 finished; instructions appear only
// on bf-001 and bf-002 and only when enabled; the 8 card levels give their catalog note once (a seen card gives nil,
// cards are off with the tutorial), and the `oneCrown` and `lower` levels have none.
// The caller's mapping is written here from the contract (research D7): an accepted action's
// `FountainTutorial.event(for:)`, an accepted commit that solves level id → `solved(id)`, the acknowledge control →
// `acknowledged`; refused actions are not passed in. Mirrors Gradient Locksmith's R03-G06-07 tutorial tests. Explicit
// types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["step", "check", "lower", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "step": "Sweep sideways on an emitter's column to step its level, or select it and use the arrows.",
        "check": "When the crest passes through every crown, press Check.",
        "lower": "A level can go below zero: the sunken wave lifts the outer rings.",
        "free": "Undo, Redo and Restart are free; only steps use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0707-002).
    static let cardLevels: [String] = ["bf-021", "bf-022", "bf-041", "bf-042", "bf-061", "bf-062", "bf-081",
                                       "bf-082"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = Result {
        () throws(FountainCurriculumError) in
        try FountainCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> FountainCurriculumEntry {
        let curriculum: FountainCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The play action of a step of `dial` of `slot` by `direction` at `tick`, with the canonical control id.
    static func step(_ slot: Int, _ dial: FountainDial, _ direction: Int, tick: Int) -> BesselFountainAction {
        .step(slot: slot, dial: dial, direction: direction,
              control: BesselFountainAction.controlID(slot: slot, dial: dial), tick: tick)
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
            guard let text = FountainTutorial.instruction(progress: progress, levelID: levelID, enabled: true) else {
                return
            }
            if shown.last != text { shown.append(text) }
        }

        /// Applies `event` and returns whether the step advanced.
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = progress.apply(event, in: FountainTutorial.contract)
            observe()
            return advanced
        }
    }

    /// Applies `action` to `play` and maps it to a tutorial event as the caller does: a refusal → nil; an accepted
    /// commit that solves → `solved(level id)`; any other accepted action → `FountainTutorial.event(for:)`.
    static func event(after action: BesselFountainAction, on play: inout BesselFountainPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let state):
            if case .commit = action, state.status == .solved { return .solved(play.level.id) }
            return FountainTutorial.event(for: action)
        }
    }

    /// Plays the curriculum witness of `entry` from the play's current setting (which must be the level's start)
    /// and commits; returns the events. `tick` is the first tick to use.
    static func solvingEvents(_ entry: FountainCurriculumEntry, on play: inout BesselFountainPlay,
                              from tick: Int) -> [TutorialEvent] {
        #expect(play.state.setting == entry.level.startSetting, "\(entry.level.id) solved from its start")
        var events: [TutorialEvent] = []
        var next: Int = tick
        for move in entry.steps {
            if let event = event(after: step(move.slot, move.dial, move.direction, tick: next), on: &play) {
                events.append(event)
            } else {
                Issue.record("\(entry.level.id): witness step \(move) refused")
            }
            next += 1
        }
        if let event = event(after: .commit(control: "commit", tick: next), on: &play) { events.append(event) }
        #expect(play.state.status == .solved, "\(entry.level.id) solved by its witness")
        return events
    }

    // MARK: Contract (FR-R03G0707-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = FountainTutorial.contract
        #expect(contract.id == "bessel-fountain-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("bf-001"))
            #expect(contract.steps[2].condition == .solveLevel("bf-002"))
            #expect(contract.steps[3].condition == .acknowledge)
        }
        for id in Self.stepIDs {
            #expect(FountainTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(FountainTutorial.text(stepID: "unknown") == "")
        #expect(FountainTutorial.cardLevels == Self.cardLevels)
        #expect(FountainLevelRules.cardIDs == Self.cardLevels)
        #expect(contract.steps.count == FountainLevelRules.finishedStep)
    }

    @Test func eventMappingOfEveryActionKind() {
        let steps: [BesselFountainAction] = [Self.step(0, .level, 1, tick: 1), Self.step(0, .level, -1, tick: 1),
                                             Self.step(1, .mode, 1, tick: 1), Self.step(3, .mode, -1, tick: 1)]
        for action in steps { #expect(FountainTutorial.event(for: action) == .moved, "\(action) is a move") }
        let free: [BesselFountainAction] = [.undo(control: "undo", tick: 1), .redo(control: "redo", tick: 1),
                                            .restart(control: "restart", tick: 1),
                                            .commit(control: "commit", tick: 1)]
        for action in free { #expect(FountainTutorial.event(for: action) == nil, "\(action) is no move") }
    }

    // MARK: Transcript (SC-R03G0707-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: FountainCurriculumEntry = try Self.entry("bf-001")
        let second: FountainCurriculumEntry = try Self.entry("bf-002")
        let contract: TutorialContract = FountainTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "bf-001")
        run.observe()
        #expect(run.shown == [Self.texts["step"] ?? ""], "level 1 opens with the step instruction only")

        // bf-001: one amplitude slot at level 0; one raising step solves it.
        var play: BesselFountainPlay = BesselFountainPlay(level: first.level)
        let start: BesselFountainState = play.state
        #expect(first.level.slots.count == 1 && first.level.slots[0].kind == .amplitude, "bf-001 shape")
        #expect(first.steps == [FountainMove(slot: 0, dial: .level, direction: 1)], "bf-001 is one raising step")
        // A refused mode step of the amplitude slot and a refused step of a slot outside the basin.
        switch play.apply(Self.step(0, .mode, 1, tick: 1)) {
        case .success: Issue.record("a mode step of the amplitude slot was accepted")
        case .failure(let rejected): #expect(rejected == ActionRejected(reason: .modeLocked, cue: .lockSlot))
        }
        #expect(play.state == start, "a refused step changes nothing")
        let refusedMode: TutorialEvent? = Self.event(after: Self.step(0, .mode, -1, tick: 1), on: &play)
        let refusedSlot: TutorialEvent? = Self.event(after: Self.step(1, .level, 1, tick: 1), on: &play)
        #expect(refusedMode == nil && refusedSlot == nil, "a refused step is no event")
        #expect(play.state == start)
        #expect(run.progress.step == 0, "refusals advance nothing")
        // An accepted lowering step (−1 does not raise bf-001).
        let lowered: TutorialEvent? = Self.event(after: Self.step(0, .level, -1, tick: 2), on: &play)
        #expect(lowered == .moved)
        #expect(play.state.status == .playing && play.state.movesSpent == 1)
        if let lowered {
            let advanced: Bool = run.send(lowered)
            #expect(advanced, "an accepted step completes the step step")
        }
        #expect(run.progress.step == 1)
        // Undo, redo, restart, an undo of the restart, a second restart and a commit that does not solve map to
        // nothing.
        let controls: [BesselFountainAction] = [.undo(control: "undo", tick: 3), .redo(control: "redo", tick: 4),
                                                .restart(control: "restart", tick: 5),
                                                .undo(control: "undo", tick: 6),
                                                .restart(control: "restart", tick: 7),
                                                .commit(control: "commit", tick: 8)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        #expect(play.state.setting == first.level.startSetting, "the controls return to the start")
        #expect(play.state.movesSpent == 0)
        #expect(play.state.status == .blocked(.crownUnmet(ring: 3)), "the bf-001 start commit is blocked")
        #expect(run.progress.step == 1, "undo, redo, restart and commit advance nothing")
        // A move and an acknowledge do not meet the check step's condition, nor does another level's solve.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        let otherSolve: Bool = run.send(.solved("bf-002"))
        #expect(!movedInCheck && !acknowledgedInCheck && !otherSolve)
        #expect(run.progress.step == 1)
        // The solve of bf-001: a restart (free), the witness step and a commit.
        let restarted: TutorialEvent? = Self.event(after: .restart(control: "restart", tick: 9), on: &play)
        #expect(restarted == nil)
        let firstEvents: [TutorialEvent] = Self.solvingEvents(first, on: &play, from: 10)
        #expect(firstEvents == [.moved, .solved("bf-001")])
        for event in firstEvents { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving bf-001 completes the check step")

        // Leaving level 1 for another level shows nothing; level 2 shows the lower instruction.
        run.levelID = "bf-003"
        #expect(FountainTutorial.instruction(progress: run.progress, levelID: "bf-003", enabled: true) == nil)
        run.levelID = "bf-002"
        run.observe()
        let repeated: Bool = run.send(.solved("bf-001"))
        #expect(!repeated, "solving bf-001 again does not complete the lower step")
        var secondPlay: BesselFountainPlay = BesselFountainPlay(level: second.level)
        #expect(second.steps.count == 2, "bf-002 is solved by two steps")
        for move in second.steps { #expect(move.dial == .level && move.direction == -1, "bf-002 lowers") }
        let secondEvents: [TutorialEvent] = Self.solvingEvents(second, on: &secondPlay, from: 1)
        #expect(secondEvents == [.moved, .moved, .solved("bf-002")])
        for event in secondEvents { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving bf-002 completes the lower step")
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
        #expect(FountainTutorial.instruction(progress: run.progress, levelID: "bf-001", enabled: true) == nil)
        #expect(FountainTutorial.instruction(progress: run.progress, levelID: "bf-002", enabled: true) == nil)
    }

    @Test func controlsAndRefusalsNeverCompleteTheStepStep() throws {
        // bf-042: slot 0 amplitude, slot 1 full, slot 2 fixed.
        let level: BesselFountainLevel = try Self.entry("bf-042").level
        #expect(level.slots.count == 3 && level.slots[0].kind == .amplitude && level.slots[1].kind == .full
                && level.slots[2].kind == .fixed, "bf-042 shape")
        var fresh: BesselFountainPlay = BesselFountainPlay(level: level)
        var untouched: TutorialContractProgress = FountainTutorial.restore(step: 0)
        // From step 0, a commit, undo, redo, restart and an undo of the restart leave the step step open.
        let controls: [BesselFountainAction] = [.commit(control: "commit", tick: 1),
                                                .undo(control: "undo", tick: 2), .redo(control: "redo", tick: 3),
                                                .restart(control: "restart", tick: 4),
                                                .undo(control: "undo", tick: 5)]
        for action in controls {
            if let event = Self.event(after: action, on: &fresh) {
                _ = untouched.apply(event, in: FountainTutorial.contract)
            }
        }
        #expect(untouched.step == 0, "controls never complete the step step")
        // Refused: the fixed slot, the amplitude slot's mode dial, a step by 2, a slot outside the basin, a wrong
        // control id and a stale tick; none is an event.
        switch fresh.apply(Self.step(2, .level, 1, tick: 6)) {
        case .success: Issue.record("a step of the fixed slot was accepted")
        case .failure(let rejected): #expect(rejected == ActionRejected(reason: .fixedSlot, cue: .lockSlot))
        }
        let refused: [BesselFountainAction] = [
            Self.step(2, .mode, -1, tick: 6), Self.step(0, .mode, 1, tick: 6), Self.step(1, .level, 2, tick: 6),
            Self.step(4, .level, 1, tick: 6),
            .step(slot: 1, dial: .level, direction: 1, control: "slot.x", tick: 6), Self.step(1, .level, 1, tick: 0),
        ]
        for action in refused {
            let mapped: TutorialEvent? = Self.event(after: action, on: &fresh)
            #expect(mapped == nil, "\(action) is refused and no event")
        }
        // An accepted step of the full slot's mode dial is a move and completes the step step.
        let moved: TutorialEvent? = Self.event(after: Self.step(1, .mode, 1, tick: 7), on: &fresh)
        #expect(moved == .moved, "a mode step of a full slot is a move")
        if let moved {
            let advanced: Bool = untouched.apply(moved, in: FountainTutorial.contract)
            #expect(advanced, "a step completes the step step")
        }
        #expect(untouched.step == 1)
    }

    // MARK: Restore (research D7)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = FountainTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("bf-001"), .solved("bf-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = FountainTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
        let below: [Int] = [-1, -5]
        for n in below {
            #expect(FountainTutorial.restore(step: n) == FountainTutorial.restore(step: 0), "restore(step: \(n))")
        }
        let above: [Int] = [5, 9]
        for n in above {
            let restored: TutorialContractProgress = FountainTutorial.restore(step: n)
            #expect(restored.finished, "restore(step: \(n)) is finished")
            #expect(restored == FountainTutorial.restore(step: 4))
        }
    }

    // MARK: Where instructions appear (FR-R03G0707-001, US1 scenarios 1 and 5)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["bf-003", "bf-020", "bf-021", "bf-100", "bf-101", "gl-001"]
        for n in 0...3 {
            let progress: TutorialContractProgress = FountainTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["bf-001", "bf-002"] {
                #expect(FountainTutorial.instruction(progress: progress, levelID: level, enabled: true) == text,
                        "step \(n) on \(level)")
                #expect(FountainTutorial.instruction(progress: progress, levelID: level, enabled: false) == nil,
                        "disabled on \(level)")
            }
            for level in otherLevels {
                #expect(FountainTutorial.instruction(progress: progress, levelID: level, enabled: true) == nil,
                        "step \(n) on \(level)")
            }
        }
        let finished: TutorialContractProgress = FountainTutorial.restore(step: 4)
        #expect(FountainTutorial.instruction(progress: finished, levelID: "bf-001", enabled: true) == nil)
        #expect(FountainTutorial.instruction(progress: finished, levelID: "bf-002", enabled: true) == nil)
        // US1 scenario 1: a fresh progress on level 1 shows the step instruction.
        let fresh: TutorialContractProgress = TutorialContractProgress(contract: FountainTutorial.contract)
        #expect(FountainTutorial.instruction(progress: fresh, levelID: "bf-001", enabled: true) == Self.texts["step"])
    }

    // MARK: Idea cards (FR-R03G0707-002, US1 scenario 4)

    @Test func ideaCardsShowTheCatalogNoteOnce() throws {
        let curriculum: FountainCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let fresh: FountainProgress = FountainProgress.fresh
        var cards: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = FountainTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            if Self.cardLevels.contains(id) {
                cards.append(id)
                #expect(entry.note != nil, "\(id) has a note")
                #expect(entry.idea != nil && entry.idea != .oneCrown && entry.idea != .lower, "\(id) idea")
                #expect(card == entry.note, "\(id) card is its note")
                let seen: FountainProgress = fresh.markCardSeen(id)
                #expect(seen.cards == [id])
                #expect(FountainTutorial.ideaCard(levelID: id, progress: seen, enabled: true) == nil, "\(id) seen")
                #expect(FountainTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil, "\(id) off")
            } else {
                #expect(card == nil, "\(id) has no card")
            }
        }
        #expect(cards == Self.cardLevels)
        let first: FountainCurriculumEntry = try Self.entry("bf-001")
        let second: FountainCurriculumEntry = try Self.entry("bf-002")
        #expect(first.idea == .oneCrown && second.idea == .lower)
        #expect(first.note != nil && second.note != nil, "band 1's authored levels have notes but no card")
        // US1 scenario 4: level 21's note.
        #expect(FountainTutorial.ideaCard(levelID: "bf-021", progress: fresh, enabled: true)
                == "Two emitters add their waves: set both so the crest meets each crown at once.")
        #expect(FountainTutorial.ideaCard(levelID: "bf-101", progress: fresh, enabled: true) == nil)
        // Seeing one card leaves the others to show.
        let oneSeen: FountainProgress = fresh.markCardSeen("bf-021")
        #expect(FountainTutorial.ideaCard(levelID: "bf-022", progress: oneSeen, enabled: true)
                == "A dark lid caps the inner rings: keep the crest below it while the crowns hold.")
    }
}
