// GradientLocksmithTutorialTests — feature R03-G06-07 T-R03G0607-009 (agent C) (FR-R03G0607-001, 002;
// SC-R03G0607-001; US1 scenarios 1 … 5; edge cases "Tutorial during a refused action", "Undo, redo, restart and
// commit in the tutorial", "Leaving level 1 mid-tutorial"; research D7; contracts/guide.md §GradientLocksmithCore).
// The tutorial of Gradient Locksmith: the shared `TutorialContract` "gradient-locksmith-basics" with the steps turn
// (`.move`), check (`.solveLevel("gl-001")`), back (`.solveLevel("gl-002")`) and free (`.acknowledge`) and the four
// US1 texts; a scripted transcript on the curriculum's gl-001 and gl-002 (a refused turn of the fixed core, wheel 0
// (`fixedWheel`, cue `lockWheel`), a refused turn of an unknown wheel, an accepted turn of wheel 1 the long way (−1,
// which does not open gl-001), undo, redo, restart, an undo of the restart, a second restart, a commit that does not
// solve, the witness turn and a solving commit on gl-001; the witness turns (two back) and a solving commit on gl-002;
// a stray move; the acknowledge) shows each instruction exactly once in order and ends finished, while refusals, undo,
// redo, restart, non-solving commits and events that do not meet the current condition advance nothing
// (SC-R03G0607-001); `event(for:)` maps every turn to `moved` and undo, redo, restart and commit to nothing;
// `restore(step:)` lands on step n for n = 0 … 4; instructions appear only on gl-001 and gl-002 and only when enabled;
// the 8 card levels give their catalog note once (a seen card gives nil, cards are off with the tutorial), and the
// `onePin` and `turnBack` levels have none.
// The caller's mapping is written here from the contract (research D7): an accepted action's
// `LockTutorial.event(for:)`, an accepted commit that solves level id → `solved(id)`, the acknowledge control →
// `acknowledged`; refused actions are not passed in. Mirrors Color Alchemy Spires' R03-G05-07 tutorial tests. Explicit
// types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["turn", "check", "back", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "turn": "Drag a wheel around the lock to turn it one sector, or select it and use the arrows.",
        "check": "Turn until every pin sees its colour step, then press Check.",
        "back": "A wheel turns both ways: the shorter way round may be backward.",
        "free": "Undo, Redo and Restart are free; only turns use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0607-002).
    static let cardLevels: [String] = ["gl-021", "gl-022", "gl-041", "gl-042", "gl-061", "gl-062", "gl-081",
                                       "gl-082"]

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

    /// The play action of a turn of `wheel` by `direction` at `tick`, with the canonical control id.
    static func turn(_ wheel: Int, _ direction: Int, tick: Int) -> GradientLocksmithAction {
        .turn(wheel: wheel, direction: direction, control: GradientLocksmithAction.controlID(wheel: wheel), tick: tick)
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
            guard let text = LockTutorial.instruction(progress: progress, levelID: levelID, enabled: true) else {
                return
            }
            if shown.last != text { shown.append(text) }
        }

        /// Applies `event` and returns whether the step advanced.
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = progress.apply(event, in: LockTutorial.contract)
            observe()
            return advanced
        }
    }

    /// Applies `action` to `play` and maps it to a tutorial event as the caller does: a refusal → nil; an accepted
    /// commit that solves → `solved(level id)`; any other accepted action → `LockTutorial.event(for:)`.
    static func event(after action: GradientLocksmithAction, on play: inout GradientLocksmithPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let state):
            if case .commit = action, state.status == .solved { return .solved(play.level.id) }
            return LockTutorial.event(for: action)
        }
    }

    /// Plays the curriculum witness of `entry` from the play's current offsets (which must be the level's start) and
    /// commits; returns the events. `tick` is the first tick to use.
    static func solvingEvents(_ entry: LockCurriculumEntry, on play: inout GradientLocksmithPlay,
                              from tick: Int) -> [TutorialEvent] {
        #expect(play.state.offsets == entry.level.startOffsets, "\(entry.level.id) solved from its start")
        var events: [TutorialEvent] = []
        var next: Int = tick
        for move in entry.turns {
            if let event = event(after: turn(move.wheel, move.direction, tick: next), on: &play) {
                events.append(event)
            } else {
                Issue.record("\(entry.level.id): witness turn \(move) refused")
            }
            next += 1
        }
        if let event = event(after: .commit(control: "commit", tick: next), on: &play) { events.append(event) }
        #expect(play.state.status == .solved, "\(entry.level.id) solved by its witness")
        return events
    }

    // MARK: Contract (FR-R03G0607-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = LockTutorial.contract
        #expect(contract.id == "gradient-locksmith-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("gl-001"))
            #expect(contract.steps[2].condition == .solveLevel("gl-002"))
            #expect(contract.steps[3].condition == .acknowledge)
        }
        for id in Self.stepIDs {
            #expect(LockTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(LockTutorial.text(stepID: "unknown") == "")
        #expect(LockTutorial.cardLevels == Self.cardLevels)
        #expect(LockLevelRules.cardIDs == Self.cardLevels)
        #expect(contract.steps.count == LockLevelRules.finishedStep)
    }

    @Test func eventMappingOfEveryActionKind() {
        let turns: [GradientLocksmithAction] = [Self.turn(1, 1, tick: 1), Self.turn(1, -1, tick: 1),
                                                Self.turn(3, 1, tick: 1), Self.turn(0, 1, tick: 1)]
        for action in turns { #expect(LockTutorial.event(for: action) == .moved, "\(action) is a move") }
        let free: [GradientLocksmithAction] = [.undo(control: "undo", tick: 1), .redo(control: "redo", tick: 1),
                                               .restart(control: "restart", tick: 1),
                                               .commit(control: "commit", tick: 1)]
        for action in free { #expect(LockTutorial.event(for: action) == nil, "\(action) is no move") }
    }

    // MARK: Transcript (SC-R03G0607-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: LockCurriculumEntry = try Self.entry("gl-001")
        let second: LockCurriculumEntry = try Self.entry("gl-002")
        let contract: TutorialContract = LockTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "gl-001")
        run.observe()
        #expect(run.shown == [Self.texts["turn"] ?? ""], "level 1 opens with the turn instruction only")

        // gl-001: the fixed core and a free wheel; one turn forward opens it.
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: first.level)
        let start: GradientLocksmithState = play.state
        #expect(first.level.wheels[0].kind == .fixed && first.level.wheels[1].kind == .free, "gl-001 shape")
        #expect(first.turns == [LockMove(wheel: 1, direction: 1)], "gl-001 is opened by one forward turn")
        // A refused turn of the fixed core and of a wheel outside the lock.
        switch play.apply(Self.turn(0, 1, tick: 1)) {
        case .success: Issue.record("a turn of the fixed core was accepted")
        case .failure(let rejected): #expect(rejected == ActionRejected(reason: .fixedWheel, cue: .lockWheel))
        }
        #expect(play.state == start, "a refused turn changes nothing")
        let refusedCore: TutorialEvent? = Self.event(after: Self.turn(0, -1, tick: 1), on: &play)
        let refusedWheel: TutorialEvent? = Self.event(after: Self.turn(first.level.wheels.count, 1, tick: 1),
                                                      on: &play)
        #expect(refusedCore == nil && refusedWheel == nil, "a refused turn is no event")
        #expect(play.state == start)
        #expect(run.progress.step == 0, "refusals advance nothing")
        // An accepted turn the long way round (−1 does not open gl-001).
        let turned: TutorialEvent? = Self.event(after: Self.turn(1, -1, tick: 2), on: &play)
        #expect(turned == .moved)
        #expect(play.state.status == .playing && play.state.movesSpent == 1)
        if let turned {
            let advanced: Bool = run.send(turned)
            #expect(advanced, "an accepted turn completes the turn step")
        }
        #expect(run.progress.step == 1)
        // Undo, redo, restart, an undo of the restart, a second restart and a commit that does not solve map to
        // nothing.
        let controls: [GradientLocksmithAction] = [.undo(control: "undo", tick: 3), .redo(control: "redo", tick: 4),
                                                   .restart(control: "restart", tick: 5),
                                                   .undo(control: "undo", tick: 6),
                                                   .restart(control: "restart", tick: 7),
                                                   .commit(control: "commit", tick: 8)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        #expect(play.state.offsets == first.level.startOffsets, "the controls return to the start")
        #expect(play.state.movesSpent == 0)
        if case .blocked = play.state.status {} else {
            Issue.record("the gl-001 start commit is \(play.state.status)")
        }
        #expect(run.progress.step == 1, "undo, redo, restart and commit advance nothing")
        // A move and an acknowledge do not meet the check step's condition, nor does another level's solve.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        let otherSolve: Bool = run.send(.solved("gl-002"))
        #expect(!movedInCheck && !acknowledgedInCheck && !otherSolve)
        #expect(run.progress.step == 1)
        // The solve of gl-001: a restart (free) back to a playing state, the witness turn and a commit.
        let restarted: TutorialEvent? = Self.event(after: .restart(control: "restart", tick: 9), on: &play)
        #expect(restarted == nil)
        let firstEvents: [TutorialEvent] = Self.solvingEvents(first, on: &play, from: 10)
        #expect(firstEvents == [.moved, .solved("gl-001")])
        for event in firstEvents { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving gl-001 completes the check step")

        // Leaving level 1 for another level shows nothing; level 2 shows the back instruction.
        run.levelID = "gl-003"
        #expect(LockTutorial.instruction(progress: run.progress, levelID: "gl-003", enabled: true) == nil)
        run.levelID = "gl-002"
        run.observe()
        let repeated: Bool = run.send(.solved("gl-001"))
        #expect(!repeated, "solving gl-001 again does not complete the back step")
        var secondPlay: GradientLocksmithPlay = GradientLocksmithPlay(level: second.level)
        #expect(second.turns.count == 2, "gl-002 is opened by two turns")
        for move in second.turns { #expect(move.direction == -1, "gl-002's witness turns back") }
        let secondEvents: [TutorialEvent] = Self.solvingEvents(second, on: &secondPlay, from: 1)
        #expect(secondEvents == [.moved, .moved, .solved("gl-002")])
        for event in secondEvents { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving gl-002 completes the back step")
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
        #expect(LockTutorial.instruction(progress: run.progress, levelID: "gl-001", enabled: true) == nil)
        #expect(LockTutorial.instruction(progress: run.progress, levelID: "gl-002", enabled: true) == nil)
    }

    @Test func controlsAndRefusalsNeverCompleteTheTurnStep() throws {
        let entry: LockCurriculumEntry = try Self.entry("gl-041")
        let level: GradientLocksmithLevel = entry.level
        var fresh: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        var untouched: TutorialContractProgress = LockTutorial.restore(step: 0)
        // From step 0, a commit, undo, redo, restart and an undo of the restart leave the turn step open.
        let controls: [GradientLocksmithAction] = [.commit(control: "commit", tick: 1),
                                                   .undo(control: "undo", tick: 2), .redo(control: "redo", tick: 3),
                                                   .restart(control: "restart", tick: 4),
                                                   .undo(control: "undo", tick: 5)]
        for action in controls {
            if let event = Self.event(after: action, on: &fresh) {
                _ = untouched.apply(event, in: LockTutorial.contract)
            }
        }
        #expect(untouched.step == 0, "controls never complete the turn step")
        // gl-041 has a geared wheel: its turn is refused with the driver shown, and is no event; so are a turn of the
        // fixed core, a turn by 2 and a turn with a wrong control id.
        var geared: Int? = nil
        for index in 0..<level.wheels.count where level.wheels[index].kind == .geared {
            geared = index
            break
        }
        let gearedWheel: Int = try #require(geared, "gl-041 has a geared wheel")
        let driver: Int = try #require(level.wheels[gearedWheel].driver)
        switch fresh.apply(Self.turn(gearedWheel, 1, tick: 6)) {
        case .success: Issue.record("a turn of the geared wheel \(gearedWheel) was accepted")
        case .failure(let rejected):
            #expect(rejected == ActionRejected(reason: .gearedWheel, cue: .showDriver(wheel: driver)))
        }
        let free: Int = try #require(level.freeWheels.first)
        let refused: [GradientLocksmithAction] = [
            Self.turn(gearedWheel, -1, tick: 6), Self.turn(0, 1, tick: 6), Self.turn(free, 2, tick: 6),
            .turn(wheel: free, direction: 1, control: "wheel.x", tick: 6), Self.turn(free, 1, tick: 0),
        ]
        for action in refused {
            let mapped: TutorialEvent? = Self.event(after: action, on: &fresh)
            #expect(mapped == nil, "\(action) is refused and no event")
        }
        // An accepted turn of a free wheel is a move and completes the turn step.
        let moved: TutorialEvent? = Self.event(after: Self.turn(free, 1, tick: 7), on: &fresh)
        #expect(moved == .moved, "a turn of a free wheel is a move")
        if let moved {
            let advanced: Bool = untouched.apply(moved, in: LockTutorial.contract)
            #expect(advanced, "a turn completes the turn step")
        }
        #expect(untouched.step == 1)
    }

    // MARK: Restore (research D7)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = LockTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("gl-001"), .solved("gl-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = LockTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
    }

    // MARK: Where instructions appear (FR-R03G0607-001, US1 scenarios 1 and 5)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["gl-003", "gl-020", "gl-021", "gl-100", "gl-101", "cas-001"]
        for n in 0...3 {
            let progress: TutorialContractProgress = LockTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["gl-001", "gl-002"] {
                #expect(LockTutorial.instruction(progress: progress, levelID: level, enabled: true) == text,
                        "step \(n) on \(level)")
                #expect(LockTutorial.instruction(progress: progress, levelID: level, enabled: false) == nil,
                        "disabled on \(level)")
            }
            for level in otherLevels {
                #expect(LockTutorial.instruction(progress: progress, levelID: level, enabled: true) == nil,
                        "step \(n) on \(level)")
            }
        }
        let finished: TutorialContractProgress = LockTutorial.restore(step: 4)
        #expect(LockTutorial.instruction(progress: finished, levelID: "gl-001", enabled: true) == nil)
        #expect(LockTutorial.instruction(progress: finished, levelID: "gl-002", enabled: true) == nil)
        // US1 scenario 1: a fresh progress on level 1 shows the turn instruction.
        let fresh: TutorialContractProgress = TutorialContractProgress(contract: LockTutorial.contract)
        #expect(LockTutorial.instruction(progress: fresh, levelID: "gl-001", enabled: true) == Self.texts["turn"])
    }

    // MARK: Idea cards (FR-R03G0607-002, US1 scenario 4)

    @Test func ideaCardsShowTheCatalogNoteOnce() throws {
        let curriculum: LockCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let fresh: LockProgress = LockProgress.fresh
        var cards: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = LockTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            if Self.cardLevels.contains(id) {
                cards.append(id)
                #expect(entry.note != nil, "\(id) has a note")
                #expect(entry.idea != nil && entry.idea != .onePin && entry.idea != .turnBack, "\(id) idea")
                #expect(card == entry.note, "\(id) card is its note")
                let seen: LockProgress = fresh.markCardSeen(id)
                #expect(seen.cards == [id])
                #expect(LockTutorial.ideaCard(levelID: id, progress: seen, enabled: true) == nil, "\(id) seen")
                #expect(LockTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil, "\(id) off")
            } else {
                #expect(card == nil, "\(id) has no card")
            }
        }
        #expect(cards == Self.cardLevels)
        let first: LockCurriculumEntry = try Self.entry("gl-001")
        let second: LockCurriculumEntry = try Self.entry("gl-002")
        #expect(first.idea == .onePin && second.idea == .turnBack)
        #expect(first.note != nil && second.note != nil, "band 1's authored levels have notes but no card")
        // US1 scenario 4: level 21's note.
        #expect(LockTutorial.ideaCard(levelID: "gl-021", progress: fresh, enabled: true)
                == "Two wheels turn; set the inner by its pins, then let no colour touch its twin.")
        #expect(LockTutorial.ideaCard(levelID: "gl-101", progress: fresh, enabled: true) == nil)
        // Seeing one card leaves the others to show.
        let oneSeen: LockProgress = fresh.markCardSeen("gl-021")
        #expect(LockTutorial.ideaCard(levelID: "gl-022", progress: oneSeen, enabled: true)
                == "Pins sit between outer wheels too: read each seam from the core outward.")
    }
}
