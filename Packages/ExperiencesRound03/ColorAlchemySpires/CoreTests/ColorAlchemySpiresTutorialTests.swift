// ColorAlchemySpiresTutorialTests — feature R03-G05-07 T-R03G0507-005 (agent C) (FR-R03G0507-001, 002;
// SC-R03G0507-001; US1 scenarios 1 … 5; edge cases "Tutorial during a refused action", "Undo, redo, restart and
// commit in the tutorial", "Leaving level 1 mid-tutorial"; research D7; plan A1; contracts/guide.md
// §ColorAlchemySpiresCore). The tutorial of Color Alchemy Spires: the shared `TutorialContract`
// "color-alchemy-spires-basics" with the steps place (`.move`), check (`.solveLevel("cas-001")`), lift
// (`.solveLevel("cas-002")`) and free (`.acknowledge`) and the four US1 texts; a scripted transcript on the
// curriculum's cas-001 and cas-002 (a refused place on a full stack of cas-001 (`stackFull`, cue `shakeSpire`), a
// refused place on the rock of cas-022 (`rock`, cue `shakeSpire`; cas-001 and cas-002 have no rock, so the refusal is
// made on the rock level and, like every refusal, is not passed to the tutorial), an accepted place, undo, redo,
// restart, an undo of the restart, a second restart, commits that do not solve, the witness move and a solving commit
// on cas-001; the witness moves (a lift, then a place) and a solving commit on cas-002; a stray move; the acknowledge)
// shows each instruction exactly once in order and ends finished, while refusals, undo, redo, restart, non-solving
// commits and events that do not meet the current condition advance nothing (SC-R03G0507-001); `event(for:)` maps
// every place and lift to `moved` and undo, redo, restart and commit to nothing (plan A1); `restore(step:)` lands on
// step n for n = 0 … 4; instructions appear only on cas-001 and cas-002 and only when enabled; the 8 card levels give
// their curriculum note once (a seen card gives nil, cards are off with the tutorial), and the `oneBeam` and
// `liftFirst` levels have none.
// The caller's mapping is written here from the contract (research D7, plan A1): an accepted action's
// `SpireTutorial.event(for:)`, an accepted commit that solves level id → `solved(id)`, the acknowledge control →
// `acknowledged`; refused actions are not passed in. Mirrors Harmonic Archipelago's R03-G04-07 and Prism Symphony's
// R03-G03-07 tutorial tests. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["place", "check", "lift", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "place": "Drag a disc from the tray onto a plinth, or tap a tray disc and then the plinth.",
        "check": "Make every beam arrive at the hue its receiver shows, then press Check.",
        "lift": "A wrong disc must come off first: drag it back to the tray.",
        "free": "Undo, Redo and Restart are free; only places and lifts use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0507-002).
    static let cardLevels: [String] = ["cas-021", "cas-022", "cas-041", "cas-042", "cas-061", "cas-062", "cas-081",
                                       "cas-082"]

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

    /// The first cell of `level` of `kind`, or nil.
    static func firstCell(_ level: ColorAlchemySpiresLevel, kind: SpireCellKind) -> Int? {
        for index in 0..<level.cells.count where level.cells[index].kind == kind { return index }
        return nil
    }

    /// The play action of a puzzle move at `tick`.
    static func action(_ move: SpireMove, tick: Int) -> ColorAlchemySpiresAction {
        switch move {
        case .place(let cell, let kind): return .place(cell: cell, kind: kind, tick: tick)
        case .lift(let cell): return .lift(cell: cell, tick: tick)
        }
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
            guard let text = SpireTutorial.instruction(progress: progress, levelID: levelID, enabled: true) else {
                return
            }
            if shown.last != text { shown.append(text) }
        }

        /// Applies `event` and returns whether the step advanced.
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = progress.apply(event, in: SpireTutorial.contract)
            observe()
            return advanced
        }
    }

    /// Applies `action` to `play` and maps it to a tutorial event as the caller does: a refusal → nil; an accepted
    /// commit that solves → `solved(level id)`; any other accepted action → `SpireTutorial.event(for:)`.
    static func event(after action: ColorAlchemySpiresAction,
                      on play: inout ColorAlchemySpiresPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let state):
            if case .commit = action, state.status == .solved { return .solved(play.level.id) }
            return SpireTutorial.event(for: action)
        }
    }

    /// Plays the curriculum witness of `entry` from the play's current stacks (which must be the level's start) and
    /// commits; returns the events. `tick` is the first tick to use.
    static func solvingEvents(_ entry: SpireCurriculumEntry, on play: inout ColorAlchemySpiresPlay,
                              from tick: Int) -> [TutorialEvent] {
        #expect(play.state.stacks == entry.level.startStacks, "\(entry.level.id) solved from its start")
        var events: [TutorialEvent] = []
        var next: Int = tick
        for move in entry.moves {
            if let event = event(after: action(move, tick: next), on: &play) {
                events.append(event)
            } else {
                Issue.record("\(entry.level.id): witness move \(move) refused")
            }
            next += 1
        }
        if let event = event(after: .commit(tick: next), on: &play) { events.append(event) }
        #expect(play.state.status == .solved, "\(entry.level.id) solved by its witness")
        return events
    }

    // MARK: Contract (FR-R03G0507-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = SpireTutorial.contract
        #expect(contract.id == "color-alchemy-spires-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("cas-001"))
            #expect(contract.steps[2].condition == .solveLevel("cas-002"))
            #expect(contract.steps[3].condition == .acknowledge)
        }
        for id in Self.stepIDs {
            #expect(SpireTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(SpireTutorial.text(stepID: "unknown") == "")
        #expect(SpireLevelRules.cardIDs == Self.cardLevels)
        #expect(contract.steps.count == SpireLevelRules.finishedStep)
    }

    @Test func eventMappingOfEveryActionKind() {
        let moves: [ColorAlchemySpiresAction] = [
            .place(cell: 0, kind: 0, tick: 1), .place(cell: 3, kind: 2, tick: 1),
            .lift(cell: 0, tick: 1), .lift(cell: 5, tick: 1),
        ]
        for action in moves { #expect(SpireTutorial.event(for: action) == .moved, "\(action) is a move") }
        let free: [ColorAlchemySpiresAction] = [.undo(tick: 1), .redo(tick: 1), .restart(tick: 1), .commit(tick: 1)]
        for action in free { #expect(SpireTutorial.event(for: action) == nil, "\(action) is no move") }
    }

    // MARK: Transcript (SC-R03G0507-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: SpireCurriculumEntry = try Self.entry("cas-001")
        let second: SpireCurriculumEntry = try Self.entry("cas-002")
        let rocky: SpireCurriculumEntry = try Self.entry("cas-022")
        let contract: TutorialContract = SpireTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "cas-001")
        run.observe()
        #expect(run.shown == [Self.texts["place"] ?? ""], "level 1 opens with the place instruction only")

        // Level 1: a refused place on a full stack, a refused place on a rock, then an accepted place.
        var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: first.level)
        let start: ColorAlchemySpiresState = play.state
        let solving: SpireMove = try #require(first.moves.first, "cas-001 has a witness move")
        guard case .place(let gap, let kind) = solving else {
            Issue.record("cas-001's witness starts with \(solving), not a place")
            return
        }
        #expect(first.moves.count == 1, "cas-001 is solved by one place")
        var full: Int? = nil
        for cell in 0..<first.level.cells.count
        where first.level.isBuildable(cell) && start.stacks.cells[cell].count >= first.level.heights {
            full = cell
            break
        }
        let fullCell: Int = try #require(full, "cas-001 has a full plinth at its start")
        switch play.apply(.place(cell: fullCell, kind: kind, tick: 1)) {
        case .success: Issue.record("a place on the full plinth \(fullCell) was accepted")
        case .failure(let rejected): #expect(rejected == ActionRejected(reason: .stackFull, cue: .shakeSpire))
        }
        #expect(play.state == start, "a refused place changes nothing")
        let refusedFull: TutorialEvent? = Self.event(after: .place(cell: fullCell, kind: kind, tick: 1), on: &play)
        #expect(refusedFull == nil, "a refused place is no event")
        var rockPlay: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: rocky.level)
        let rock: Int = try #require(Self.firstCell(rocky.level, kind: .rock), "cas-022 has a rock")
        let rockStart: ColorAlchemySpiresState = rockPlay.state
        switch rockPlay.apply(.place(cell: rock, kind: 0, tick: 1)) {
        case .success: Issue.record("a place on the rock \(rock) was accepted")
        case .failure(let rejected): #expect(rejected == ActionRejected(reason: .rock, cue: .shakeSpire))
        }
        #expect(rockPlay.state == rockStart, "a refused rock place changes nothing")
        let refusedRock: TutorialEvent? = Self.event(after: .place(cell: rock, kind: 0, tick: 2), on: &rockPlay)
        #expect(refusedRock == nil, "a refused rock place is no event")
        #expect(run.progress.step == 0, "refusals advance nothing")
        let placed: TutorialEvent? = Self.event(after: .place(cell: gap, kind: kind, tick: 2), on: &play)
        #expect(placed == .moved)
        if let placed {
            let advanced: Bool = run.send(placed)
            #expect(advanced, "an accepted place completes the place step")
        }
        #expect(run.progress.step == 1)
        // Undo, redo, restart, an undo of the restart, a second restart and a commit that does not solve map to
        // nothing.
        let controls: [ColorAlchemySpiresAction] = [.undo(tick: 3), .redo(tick: 4), .restart(tick: 5),
                                                    .undo(tick: 6), .restart(tick: 7), .commit(tick: 8)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        #expect(play.state.stacks == first.level.startStacks, "the controls return to the start")
        #expect(play.state.movesSpent == 0)
        #expect(run.progress.step == 1, "undo, redo, restart and commit advance nothing")
        // A move and an acknowledge do not meet the check step's condition, nor does another level's solve.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        let otherSolve: Bool = run.send(.solved("cas-002"))
        #expect(!movedInCheck && !acknowledgedInCheck && !otherSolve)
        #expect(run.progress.step == 1)
        // The solve of cas-001 by its witness and a commit; a blocked commit first.
        let blocked: TutorialEvent? = Self.event(after: .commit(tick: 9), on: &play)
        #expect(blocked == nil, "a commit that does not solve is no event")
        if case .blocked = play.state.status {} else {
            Issue.record("the cas-001 start commit is \(play.state.status)")
        }
        let firstEvents: [TutorialEvent] = Self.solvingEvents(first, on: &play, from: 10)
        #expect(firstEvents.last == .solved("cas-001"))
        for event in firstEvents { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving cas-001 completes the check step")

        // Leaving level 1 for another level shows nothing; level 2 shows the lift instruction.
        run.levelID = "cas-003"
        #expect(SpireTutorial.instruction(progress: run.progress, levelID: "cas-003", enabled: true) == nil)
        run.levelID = "cas-002"
        run.observe()
        let repeated: Bool = run.send(.solved("cas-001"))
        #expect(!repeated, "solving cas-001 again does not complete the lift step")
        var secondPlay: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: second.level)
        let liftFirst: SpireMove = try #require(second.moves.first, "cas-002 has a witness move")
        if case .lift = liftFirst {} else { Issue.record("cas-002's witness starts with \(liftFirst), not a lift") }
        let secondEvents: [TutorialEvent] = Self.solvingEvents(second, on: &secondPlay, from: 1)
        #expect(secondEvents.count == second.moves.count + 1)
        #expect(secondEvents.last == .solved("cas-002"))
        for event in secondEvents { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving cas-002 completes the lift step")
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
        #expect(SpireTutorial.instruction(progress: run.progress, levelID: "cas-001", enabled: true) == nil)
        #expect(SpireTutorial.instruction(progress: run.progress, levelID: "cas-002", enabled: true) == nil)
    }

    @Test func anAcceptedLiftIsAMoveAndControlsAreNot() throws {
        let entry: SpireCurriculumEntry = try Self.entry("cas-002")
        var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: entry.level)
        let liftMove: SpireMove = try #require(entry.moves.first)
        guard case .lift(let cell) = liftMove else {
            Issue.record("cas-002's witness starts with \(liftMove)")
            return
        }
        let lifted: TutorialEvent? = Self.event(after: .lift(cell: cell, tick: 1), on: &play)
        #expect(lifted == .moved, "a lift is a move")
        var progress: TutorialContractProgress = SpireTutorial.restore(step: 0)
        if let lifted {
            let advanced: Bool = progress.apply(lifted, in: SpireTutorial.contract)
            #expect(advanced, "a lift completes the place step")
        }
        #expect(progress.step == 1)
        // From step 0, undo, redo, restart and a commit leave the place step open.
        var fresh: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: entry.level)
        var untouched: TutorialContractProgress = SpireTutorial.restore(step: 0)
        let controls: [ColorAlchemySpiresAction] = [.commit(tick: 1), .undo(tick: 2), .redo(tick: 3),
                                                    .restart(tick: 4), .undo(tick: 5)]
        for action in controls {
            if let event = Self.event(after: action, on: &fresh) {
                _ = untouched.apply(event, in: SpireTutorial.contract)
            }
        }
        #expect(untouched.step == 0, "controls never complete the place step")
        // A lift from an empty plinth, a place of an unknown kind and a place off the board are refused: no event.
        var empty: Int? = nil
        for index in 0..<entry.level.cells.count
        where entry.level.isBuildable(index) && fresh.state.stacks.cells[index].isEmpty {
            empty = index
            break
        }
        let emptyCell: Int = try #require(empty, "cas-002 has an empty plinth")
        let refusedLift: TutorialEvent? = Self.event(after: .lift(cell: emptyCell, tick: 6), on: &fresh)
        let refusedKind: TutorialEvent? = Self.event(after: .place(cell: emptyCell, kind: entry.level.tray.count,
                                                                   tick: 6), on: &fresh)
        let refusedCell: TutorialEvent? = Self.event(after: .place(cell: entry.level.cells.count, kind: 0, tick: 6),
                                                     on: &fresh)
        #expect(refusedLift == nil && refusedKind == nil && refusedCell == nil, "a refused action is no event")
    }

    // MARK: Restore (research D7)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = SpireTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("cas-001"), .solved("cas-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = SpireTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
    }

    // MARK: Where instructions appear (FR-R03G0507-001, US1 scenarios 1 and 5)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["cas-003", "cas-020", "cas-021", "cas-100", "cas-101", "ha-001"]
        for n in 0...3 {
            let progress: TutorialContractProgress = SpireTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["cas-001", "cas-002"] {
                #expect(SpireTutorial.instruction(progress: progress, levelID: level, enabled: true) == text,
                        "step \(n) on \(level)")
                #expect(SpireTutorial.instruction(progress: progress, levelID: level, enabled: false) == nil,
                        "disabled on \(level)")
            }
            for level in otherLevels {
                #expect(SpireTutorial.instruction(progress: progress, levelID: level, enabled: true) == nil,
                        "step \(n) on \(level)")
            }
        }
        let finished: TutorialContractProgress = SpireTutorial.restore(step: 4)
        #expect(SpireTutorial.instruction(progress: finished, levelID: "cas-001", enabled: true) == nil)
        #expect(SpireTutorial.instruction(progress: finished, levelID: "cas-002", enabled: true) == nil)
        // US1 scenario 1: a fresh progress on level 1 shows the place instruction.
        let fresh: TutorialContractProgress = TutorialContractProgress(contract: SpireTutorial.contract)
        #expect(SpireTutorial.instruction(progress: fresh, levelID: "cas-001", enabled: true) == Self.texts["place"])
    }

    // MARK: Idea cards (FR-R03G0507-002, US1 scenario 4)

    @Test func ideaCardsShowTheCurriculumNoteOnce() throws {
        let curriculum: SpireCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let fresh: SpireProgress = SpireProgress.fresh
        var cards: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = SpireTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            if Self.cardLevels.contains(id) {
                cards.append(id)
                #expect(entry.note != nil, "\(id) has a note")
                #expect(entry.idea != nil && entry.idea != .oneBeam && entry.idea != .liftFirst, "\(id) idea")
                #expect(card == entry.note, "\(id) card is its note")
                let seen: SpireProgress = fresh.markCardSeen(id)
                #expect(seen.cards == [id])
                #expect(SpireTutorial.ideaCard(levelID: id, progress: seen, enabled: true) == nil, "\(id) seen")
                #expect(SpireTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil, "\(id) off")
            } else {
                #expect(card == nil, "\(id) has no card")
            }
        }
        #expect(cards == Self.cardLevels)
        let first: SpireCurriculumEntry = try Self.entry("cas-001")
        let second: SpireCurriculumEntry = try Self.entry("cas-002")
        #expect(first.idea == .oneBeam && second.idea == .liftFirst)
        #expect(first.note != nil && second.note != nil, "band 1's authored levels have notes but no card")
        #expect(SpireTutorial.ideaCard(levelID: "cas-021", progress: fresh, enabled: true)
                == "A row beam and a column beam can read the same spire; satisfy both at once.")
        #expect(SpireTutorial.ideaCard(levelID: "cas-101", progress: fresh, enabled: true) == nil)
        // Seeing one card leaves the others to show.
        let oneSeen: SpireProgress = fresh.markCardSeen("cas-021")
        #expect(SpireTutorial.ideaCard(levelID: "cas-022", progress: oneSeen, enabled: true)
                == "Rocks hold no disc and never turn a beam; the light passes over them unchanged.")
    }
}
