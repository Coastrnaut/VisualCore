// PrismSymphonyTutorialTests — feature R03-G03-07 T-R03G0307-008 (agent E) (FR-R03G0307-001, 002;
// SC-R03G0307-001; US1 scenarios 1 … 5; edge cases "Tutorial during a refused action", "Undo, redo, restart and commit
// in the tutorial", "Leaving level 1 mid-tutorial"; research D8; contracts/guide.md §Prism Symphony Core). The
// tutorial of Prism Symphony: the shared `TutorialContract` "prism-symphony-basics" with the steps turn (`.move`),
// check (`.solveLevel("ps-001")`), back (`.solveLevel("ps-002")`) and free (`.acknowledge`) and the four US1 texts; a
// scripted transcript on the catalog's ps-001 and ps-002 (a refused turn on a fixed prism, a refused turn by 0, an
// accepted turn, undo, redo, restart, a commit that does not solve, the sets of the witness target and a solving
// commit on ps-001; the sets and a solving commit on ps-002; a stray move; the acknowledge) shows each instruction
// exactly once in order and ends finished, while refusals, undo, redo, restart, non-solving commits and events that do
// not meet the current condition advance nothing; `event(for:)` maps turn and set to `moved` and undo, redo, restart
// and commit to nothing; an accepted set is a move; `restore(step:)` lands on step n for n = 0 … 4; instructions
// appear only on ps-001 and ps-002 and only when enabled; the 8 card levels give their catalog note once (a seen card
// gives nil, cards are off with the tutorial), and the `oneChord` and `turnBack` levels have none.
// The caller's mapping is written here from the contract (research D8): an accepted action's
// `PrismTutorial.event(for:)`, an accepted commit that solves level id → `solved(id)`, the acknowledge control →
// `acknowledged`; refused actions are not passed in. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PrismSymphonyCore

@Suite struct PrismSymphonyTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["turn", "check", "back", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "turn": "Drag around a prism to turn it; the voices passing through change hue.",
        "check": "Make the three voices sound the ring's chord, then press Check.",
        "back": "A prism turns both ways: going back round its list can be shorter.",
        "free": "Undo, Redo and Restart are free; only turns and sets use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0307-002).
    static let cardLevels: [String] = ["ps-021", "ps-022", "ps-041", "ps-042", "ps-061", "ps-062", "ps-081", "ps-082"]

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

    /// The first fixed prism of `level` (one transfer), or nil.
    static func fixedPrism(_ level: PrismSymphonyLevel) -> Int? {
        for index in 0..<level.prisms.count where !level.prisms[index].isAdjustable { return index }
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
            guard let text = PrismTutorial.instruction(progress: progress, levelID: levelID, enabled: true) else {
                return
            }
            if shown.last != text { shown.append(text) }
        }

        /// Applies `event` and returns whether the step advanced.
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = progress.apply(event, in: PrismTutorial.contract)
            observe()
            return advanced
        }
    }

    /// Applies `action` to `play` and maps it to a tutorial event as the caller does: a refusal → nil; an accepted
    /// commit that solves → `solved(level id)`; any other accepted action → `PrismTutorial.event(for:)`.
    static func event(after action: PrismSymphonyAction, on play: inout PrismSymphonyPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let state):
            if case .commit = action, state.status == .solved { return .solved(play.level.id) }
            return PrismTutorial.event(for: action)
        }
    }

    /// Plays `entry` to its witness target (one set per differing prism, in prism order), then commits; returns the
    /// events. `tick` is the first tick to use.
    static func solvingEvents(_ entry: PrismCurriculumEntry, on play: inout PrismSymphonyPlay,
                              from tick: Int) -> [TutorialEvent] {
        var events: [TutorialEvent] = []
        var next: Int = tick
        let target: [Int] = entry.target.indices
        for prism in 0..<target.count where play.state.settings.indices[prism] != target[prism] {
            let action: PrismSymphonyAction = .set(prism: prism, index: target[prism], tick: next)
            if let event = event(after: action, on: &play) { events.append(event) }
            next += 1
        }
        if let event = event(after: .commit(tick: next), on: &play) { events.append(event) }
        #expect(play.state.status == .solved, "\(entry.level.id) solved by its witness target")
        return events
    }

    // MARK: Contract (FR-R03G0307-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = PrismTutorial.contract
        #expect(contract.id == "prism-symphony-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("ps-001"))
            #expect(contract.steps[2].condition == .solveLevel("ps-002"))
            #expect(contract.steps[3].condition == .acknowledge)
        }
        for id in Self.stepIDs {
            #expect(PrismTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(PrismTutorial.cardLevels == Self.cardLevels)
        #expect(PrismTutorial.cardLevels == PrismLevelRules.cardIDs)
        #expect(contract.steps.count == PrismLevelRules.finishedStep)
    }

    @Test func eventMappingOfEveryActionKind() {
        let moves: [PrismSymphonyAction] = [.turn(prism: 0, by: 1, tick: 1), .turn(prism: 1, by: -1, tick: 1),
                                            .set(prism: 0, index: 2, tick: 1)]
        for action in moves { #expect(PrismTutorial.event(for: action) == .moved, "\(action) is a move") }
        let free: [PrismSymphonyAction] = [.undo(tick: 1), .redo(tick: 1), .restart(tick: 1), .commit(tick: 1)]
        for action in free { #expect(PrismTutorial.event(for: action) == nil, "\(action) is no move") }
    }

    // MARK: Transcript (SC-R03G0307-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: PrismCurriculumEntry = try Self.entry("ps-001")
        let second: PrismCurriculumEntry = try Self.entry("ps-002")
        let contract: TutorialContract = PrismTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "ps-001")
        run.observe()
        #expect(run.shown == [Self.texts["turn"] ?? ""], "level 1 opens with the turn instruction only")

        // Level 1: a refused turn on a fixed prism, a refused turn by 0, then an accepted turn.
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: first.level)
        let fixed: Int = try #require(Self.fixedPrism(first.level), "ps-001 has a fixed prism")
        let start: PrismSymphonyState = play.state
        switch play.apply(.turn(prism: fixed, by: 1, tick: 1)) {
        case .success: Issue.record("a turn of fixed prism \(fixed + 1) was accepted")
        case .failure(let rejected): #expect(rejected == ActionRejected(reason: .fixedPrism, cue: .lockPrism))
        }
        #expect(play.state == start, "a refused turn changes nothing")
        let refusedZero: TutorialEvent? = Self.event(after: .turn(prism: 0, by: 0, tick: 1), on: &play)
        #expect(refusedZero == nil, "a refused turn is no event")
        let refusedSet: TutorialEvent? = Self.event(after: .set(prism: fixed, index: 0, tick: 1), on: &play)
        #expect(refusedSet == nil, "a refused set is no event")
        #expect(run.progress.step == 0, "refusals advance nothing")
        let turned: TutorialEvent? = Self.event(after: .turn(prism: 0, by: 1, tick: 2), on: &play)
        #expect(turned == .moved)
        if let turned {
            let advanced: Bool = run.send(turned)
            #expect(advanced, "an accepted turn completes the turn step")
        }
        #expect(run.progress.step == 1)
        // Undo, redo, restart and a commit that does not solve map to nothing.
        let controls: [PrismSymphonyAction] = [.undo(tick: 3), .redo(tick: 4), .restart(tick: 5), .commit(tick: 6)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        if case .blocked = play.state.status {} else { Issue.record("the start commit is \(play.state.status)") }
        #expect(run.progress.step == 1, "undo, redo, restart and commit advance nothing")
        // A move and an acknowledge do not meet the check step's condition, nor does another level's solve.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        let otherSolve: Bool = run.send(.solved("ps-002"))
        #expect(!movedInCheck && !acknowledgedInCheck && !otherSolve)
        #expect(run.progress.step == 1)
        // The solve of ps-001 by the witness sets and a commit.
        let firstEvents: [TutorialEvent] = Self.solvingEvents(first, on: &play, from: 7)
        #expect(firstEvents.last == .solved("ps-001"))
        for event in firstEvents { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving ps-001 completes the check step")

        // Level 2: the back instruction, completed by the solve of ps-002.
        run.levelID = "ps-002"
        run.observe()
        let repeated: Bool = run.send(.solved("ps-001"))
        #expect(!repeated, "solving ps-001 again does not complete the back step")
        var secondPlay: PrismSymphonyPlay = PrismSymphonyPlay(level: second.level)
        let secondEvents: [TutorialEvent] = Self.solvingEvents(second, on: &secondPlay, from: 1)
        #expect(secondEvents.last == .solved("ps-002"))
        for event in secondEvents { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving ps-002 completes the back step")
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
        #expect(PrismTutorial.instruction(progress: run.progress, levelID: "ps-001", enabled: true) == nil)
        #expect(PrismTutorial.instruction(progress: run.progress, levelID: "ps-002", enabled: true) == nil)
    }

    @Test func anAcceptedSetIsAMoveAndControlsAreNot() throws {
        let entry: PrismCurriculumEntry = try Self.entry("ps-002")
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: entry.level)
        let current: Int = play.state.settings.indices[0]
        let set: TutorialEvent? = Self.event(after: .set(prism: 0, index: current, tick: 1), on: &play)
        #expect(set == .moved, "a set, even to the current place, is a move")
        var progress: TutorialContractProgress = PrismTutorial.restore(step: 0)
        if let set {
            let advanced: Bool = progress.apply(set, in: PrismTutorial.contract)
            #expect(advanced, "a set completes the turn step")
        }
        #expect(progress.step == 1)
        // From step 0, undo, redo, restart and a commit leave the turn step open.
        var fresh: PrismSymphonyPlay = PrismSymphonyPlay(level: entry.level)
        var untouched: TutorialContractProgress = PrismTutorial.restore(step: 0)
        let controls: [PrismSymphonyAction] = [.commit(tick: 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4),
                                               .undo(tick: 5)]
        for action in controls {
            if let event = Self.event(after: action, on: &fresh) {
                _ = untouched.apply(event, in: PrismTutorial.contract)
            }
        }
        #expect(untouched.step == 0, "controls never complete the turn step")
        // A set past the end of the list is refused and is no event.
        let count: Int = entry.level.prisms[0].allowed.count
        let refused: TutorialEvent? = Self.event(after: .set(prism: 0, index: count, tick: 6), on: &fresh)
        #expect(refused == nil, "a refused set is no event")
    }

    // MARK: Restore (research D8)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = PrismTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("ps-001"), .solved("ps-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = PrismTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
    }

    // MARK: Where instructions appear (FR-R03G0307-001, US1 scenario 5)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["ps-003", "ps-020", "ps-021", "ps-100", "ps-101", "rc-001"]
        for n in 0...3 {
            let progress: TutorialContractProgress = PrismTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["ps-001", "ps-002"] {
                #expect(PrismTutorial.instruction(progress: progress, levelID: level, enabled: true) == text,
                        "step \(n) on \(level)")
                #expect(PrismTutorial.instruction(progress: progress, levelID: level, enabled: false) == nil,
                        "disabled on \(level)")
            }
            for level in otherLevels {
                #expect(PrismTutorial.instruction(progress: progress, levelID: level, enabled: true) == nil,
                        "step \(n) on \(level)")
            }
        }
        let finished: TutorialContractProgress = PrismTutorial.restore(step: 4)
        #expect(PrismTutorial.instruction(progress: finished, levelID: "ps-001", enabled: true) == nil)
        #expect(PrismTutorial.instruction(progress: finished, levelID: "ps-002", enabled: true) == nil)
        // US1 scenario 1: a fresh progress on level 1 shows the turn instruction.
        let fresh: TutorialContractProgress = TutorialContractProgress(contract: PrismTutorial.contract)
        #expect(PrismTutorial.instruction(progress: fresh, levelID: "ps-001", enabled: true) == Self.texts["turn"])
    }

    // MARK: Idea cards (FR-R03G0307-002, US1 scenario 4)

    @Test func ideaCardsShowTheCatalogNoteOnce() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let fresh: PrismProgress = PrismProgress.fresh
        var cards: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = PrismTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            if Self.cardLevels.contains(id) {
                cards.append(id)
                #expect(entry.note != nil, "\(id) has a note")
                #expect(entry.idea != nil && entry.idea != .oneChord && entry.idea != .turnBack, "\(id) idea")
                #expect(card == entry.note, "\(id) card is its note")
                let seen: PrismProgress = fresh.markCardSeen(id)
                #expect(seen.cards == [id])
                #expect(PrismTutorial.ideaCard(levelID: id, progress: seen, enabled: true) == nil, "\(id) seen")
                #expect(PrismTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil, "\(id) off")
            } else {
                #expect(card == nil, "\(id) has no card")
            }
        }
        #expect(cards == Self.cardLevels)
        let first: PrismCurriculumEntry = try Self.entry("ps-001")
        let second: PrismCurriculumEntry = try Self.entry("ps-002")
        #expect(first.idea == .oneChord && second.idea == .turnBack)
        #expect(first.note != nil && second.note != nil, "band 1's authored levels have notes but no card")
        #expect(PrismTutorial.ideaCard(levelID: "ps-021", progress: fresh, enabled: true)
                == "Two chords now: one sounds mid-path, the other at the ends.")
        #expect(PrismTutorial.ideaCard(levelID: "ps-101", progress: fresh, enabled: true) == nil)
        // Seeing one card leaves the others to show.
        let oneSeen: PrismProgress = fresh.markCardSeen("ps-021")
        #expect(PrismTutorial.ideaCard(levelID: "ps-022", progress: oneSeen, enabled: true)
                == "One prism carries two voices; turning it shifts both at once.")
    }
}
