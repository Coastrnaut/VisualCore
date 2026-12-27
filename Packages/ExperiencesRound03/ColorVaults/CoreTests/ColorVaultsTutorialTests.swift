// ColorVaultsTutorialTests — feature R03-G16-07 T-R03G1607-006 (agent B) (FR-R03G1607-001, 002; SC-R03G1607-001;
// US1 scenarios 1 … 5; edge cases "Refused or cancelled turn", "Undo, redo, restart, check in the tutorial", "cv-002
// solved the long way", "Unreadable curriculum"; contracts/core.md; data-model.md §Core values). The tutorial of
// Color Vaults: the contract, its four texts and the event mapping; a scripted new player on cv-001 and cv-002, from
// actions through `ColorVaultsPlay` to instructions and progress; refusals and controls that complete nothing; the
// restore of a stored step; where instructions and idea cards appear; the ten lessons of the spec's table replayed.
//
// The caller's mapping is written here from the contract: an accepted check that solves sends `solved(level id)`, any
// other accepted action sends `VaultTutorial.event(for:)`, the acknowledge control sends `acknowledged`, and a refused
// action sends nothing. A sweep brought back to 0 makes no action at all, so there is nothing to map and no case here.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["turn", "check", "ring", "free"]
    /// The texts in step order (data-model §Core values).
    static let texts: [String] = [
        "Sweep round a gate to turn it one hue, or select it and use the arrows.",
        "When the chamber shows the hue marked above it, press Check.",
        "A gate turns both ways and never stops: take the shorter way round.",
        "Undo, Redo and Restart are free; only turns use moves.",
    ]
    /// The card levels and their catalog notes (read from the stored curriculum).
    static let cards: [(level: String, note: String)] = [
        ("cv-021", "A gate recolours every chamber nested behind it."),
        ("cv-022", "A pinned gate cannot be turned; work around its colour."),
        ("cv-041", "Two free gates: the inner chamber adds both shifts."),
        ("cv-042", "A filter can darken a chamber; a dark mark must stay dark."),
        ("cv-061", "Neighbouring lit chambers may never share a hue."),
        ("cv-062", "Light that reaches a dark mark is light in the wrong place."),
        ("cv-081", "Three free gates, one vault."),
        ("cv-082", "A crowded vault: every marked chamber must be just right."),
    ]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ColorVaultsCurriculum, VaultCurriculumError> = Result {
        () throws(VaultCurriculumError) in
        try ColorVaultsCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> VaultCurriculumEntry {
        let curriculum: ColorVaultsCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    // MARK: Driver

    /// One player: the tutorial, the stored progress, the level being played and the instructions seen in order (the
    /// same text shown again without another between is one instruction).
    struct Player {
        var tutorial: TutorialContractProgress
        var progress: VaultProgress = VaultProgress.fresh
        var play: ColorVaultsPlay
        var tick: Int = 0
        var shown: [String] = []

        /// A player with `tutorial` who opens `level`.
        init(tutorial: TutorialContractProgress, level: ColorVaultsLevel) {
            self.tutorial = tutorial
            self.play = ColorVaultsPlay(level: level)
            open(level)
        }

        /// Opens `level` with a new play; a refusal is recorded as an issue.
        mutating func open(_ level: ColorVaultsLevel) {
            switch progress.open(level.id) {
            case .success(let next): progress = next
            case .failure(let refusal): Issue.record("\(level.id) refused: \(refusal)")
            }
            play = ColorVaultsPlay(level: level)
            tick = 0
            observe()
        }

        /// Notes the instruction now shown, if it is a new one.
        mutating func observe() {
            let text: String? = VaultTutorial.instruction(progress: tutorial, levelID: play.level.id, enabled: true)
            if let text, shown.last != text { shown.append(text) }
        }

        /// Sends `event` to the tutorial; returns whether a step completed.
        @discardableResult
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = tutorial.apply(event, in: VaultTutorial.contract)
            progress = progress.setTutorialStep(tutorial.step)
            observe()
            return advanced
        }

        /// Performs `action` as the caller does: maps an accepted one to its event and records a solve. Returns the
        /// refusal, or nil when the action was accepted.
        @discardableResult
        mutating func perform(_ action: ColorVaultsAction) -> ActionRejected.Reason? {
            switch play.apply(action) {
            case .failure(let rejected):
                return rejected.reason
            case .success(let outcome):
                tick = action.tick
                if case .commit = action, outcome == .solved {
                    progress = progress.recordSolve(play.level.id, unaided: true)
                    send(.solved(play.level.id))
                } else if let event = VaultTutorial.event(for: action) {
                    send(event)
                }
                return nil
            }
        }

        /// Turns `gate` by `direction` `count` times on the next ticks; every turn must be accepted.
        mutating func turn(_ gate: String, _ direction: Int, times count: Int) {
            for _ in 0..<count {
                let refusal: ActionRejected.Reason? = perform(.turn(gate: gate, direction: direction, tick: tick + 1))
                #expect(refusal == nil, "\(play.level.id): \(gate) \(direction) at tick \(tick + 1)")
            }
        }

        /// Presses Check on the next tick, which is never refused before the end.
        mutating func check() {
            let refusal: ActionRejected.Reason? = perform(.commit(tick: tick + 1))
            #expect(refusal == nil, "\(play.level.id): the check is accepted")
        }
    }

    // MARK: Contract (FR-R03G1607-001)

    /// The step `step` restores to, read through the shared tutorial protocol, which the enum must conform to.
    static func restoredStep<Tutorial: PuzzleTutorialText>(_ tutorial: Tutorial.Type, step: Int) -> Int {
        tutorial.restore(step: step).step
    }

    @Test func contractHasFourStepsAndTexts() throws {
        let contract: TutorialContract = VaultTutorial.contract
        #expect(contract.id == "color-vaults-basics")
        try #require(contract.steps.count == 4)
        let conditions: [TutorialCondition] = [.move, .solveLevel("cv-001"), .solveLevel("cv-002"), .acknowledge]
        for index in 0..<4 {
            #expect(contract.steps[index].id == Self.stepIDs[index])
            #expect(contract.steps[index].condition == conditions[index], "\(Self.stepIDs[index])")
            #expect(!contract.steps[index].textKey.isEmpty)
            #expect(VaultTutorial.text(stepID: Self.stepIDs[index]) == Self.texts[index], "\(Self.stepIDs[index])")
        }
        #expect(VaultTutorial.text(stepID: "unknown") == "")
        #expect(VaultTutorial.text(stepID: "") == "")
        #expect(contract.steps.count == VaultLevelRules.finishedStep)
        #expect(Self.restoredStep(VaultTutorial.self, step: 2) == 2)

        for direction in [1, -1] {
            let turn: ColorVaultsAction = .turn(gate: "g1", direction: direction, tick: 1)
            #expect(VaultTutorial.event(for: turn) == .moved, "\(turn)")
        }
        let controls: [ColorVaultsAction] = [.undo(tick: 1), .redo(tick: 1), .restart(tick: 1), .commit(tick: 1)]
        for action in controls { #expect(VaultTutorial.event(for: action) == nil, "\(action)") }
    }

    // MARK: Transcript (SC-R03G1607-001)

    @Test func transcriptShowsEachInstructionOnce() throws {
        let first: ColorVaultsLevel = try Self.entry("cv-001").level
        let second: ColorVaultsLevel = try Self.entry("cv-002").level
        let start: TutorialContractProgress = TutorialContractProgress(contract: VaultTutorial.contract)
        var player: Player = Player(tutorial: start, level: first)
        #expect(player.shown == [Self.texts[0]], "cv-001 opens with the first instruction only")

        // cv-001: a turn, one refusal on the same tick, the two turns left and the check.
        player.turn("g1", 1, times: 1)
        #expect(player.shown == Array(Self.texts[0...1]))
        let stale: ActionRejected.Reason? = player.perform(.turn(gate: "g1", direction: 1, tick: 1))
        #expect(stale == .staleTick)
        #expect(player.tutorial.step == 1 && player.play.moves == 1, "a refusal changes nothing")
        player.turn("g1", 1, times: 2)
        #expect(player.tutorial.step == 1, "the solving setting alone does not complete the check step")
        player.check()
        #expect(player.play.outcome == .solved)
        #expect(player.tutorial.step == 2)
        #expect(player.progress.solved == ["cv-001"])

        // cv-002: four turns up and the check, then the acknowledge.
        player.open(second)
        #expect(player.shown.last == Self.texts[2], "cv-002 opens with the ring instruction")
        let atRing: TutorialContractProgress = player.tutorial
        player.turn("g1", 1, times: 4)
        #expect(player.tutorial.step == 2)
        player.check()
        #expect(player.play.outcome == .solved)
        #expect(player.tutorial.step == 3)
        let movedOn: Bool = player.send(.moved)
        #expect(!movedOn, "a move does not acknowledge")
        let acknowledged: Bool = player.send(.acknowledged)
        #expect(acknowledged)
        #expect(player.tutorial.finished)
        #expect(player.shown == Self.texts, "the four instructions in order, each once")
        let pastEnd: Bool = player.send(.acknowledged)
        #expect(!pastEnd, "nothing advances a finished tutorial")
        #expect(player.shown.count == 4)
        for level in ["cv-001", "cv-002"] {
            #expect(VaultTutorial.instruction(progress: player.tutorial, levelID: level, enabled: true) == nil)
        }

        // The progress holds both levels, the finished tutorial and the last level.
        #expect(player.progress.solved == ["cv-001", "cv-002"])
        #expect(player.progress.tutorialStep == 4)
        #expect(player.progress.last == "cv-002")
        #expect(player.progress.isOpen(3) && !player.progress.isOpen(4))

        // cv-002 the long way: eight turns down spend the budget, so the play is out of moves until the free check.
        var long: Player = Player(tutorial: atRing, level: first)
        long.progress = long.progress.recordSolve("cv-001", unaided: true)
        long.open(second)
        long.turn("g1", -1, times: 8)
        #expect(long.play.moves == second.budget)
        #expect(VaultGuideFeedback.isOutOfMoves(long.play))
        #expect(long.tutorial.step == 2)
        long.check()
        #expect(long.play.outcome == .solved)
        #expect(!VaultGuideFeedback.isOutOfMoves(long.play))
        #expect(long.tutorial.step == 3, "the long way completes the ring step too")
    }

    // MARK: Refusals and controls

    @Test func refusalsAndControlsCompleteNothing() throws {
        // cv-022: gate 1 turns, gate 2 is pinned. The first step waits for a turn. The level is not open to a new
        // player, so the play is driven here without the progress.
        let level: ColorVaultsLevel = try Self.entry("cv-022").level
        #expect(level.pinned == [2])
        let first: ColorVaultsLevel = try Self.entry("cv-001").level
        let start: TutorialContractProgress = TutorialContractProgress(contract: VaultTutorial.contract)
        var player: Player = Player(tutorial: start, level: first)
        player.play = ColorVaultsPlay(level: level)
        // Accepted, but no moves: a failed check, restart, undo and redo.
        let controls: [ColorVaultsAction] = [.commit(tick: 1), .restart(tick: 2), .undo(tick: 3), .redo(tick: 4)]
        for action in controls {
            let refusal: ActionRejected.Reason? = player.perform(action)
            #expect(refusal == nil, "\(action) is accepted")
            #expect(player.tutorial == start, "\(action) completes nothing")
        }
        // Refused: a stale tick, the pinned gate, the outer vault and a bad direction.
        let refused: [(action: ColorVaultsAction, reason: ActionRejected.Reason)] = [
            (.turn(gate: "g1", direction: -1, tick: 4), .staleTick),
            (.turn(gate: "g2", direction: 1, tick: 5), .pinnedGate),
            (.turn(gate: "g0", direction: 1, tick: 5), .unknownGate),
            (.turn(gate: "g1", direction: 2, tick: 5), .badDirection),
        ]
        for item in refused {
            let before: ColorVaultsPlay = player.play
            let refusal: ActionRejected.Reason? = player.perform(item.action)
            #expect(refusal == item.reason, "\(item.action)")
            #expect(player.play == before, "\(item.action) changes nothing")
            #expect(player.tutorial == start, "\(item.action) completes nothing")
        }
        // An accepted turn completes the step; undo, redo and restart do not take it back, and the next step waits
        // for the solve.
        player.turn("g1", -1, times: 1)
        #expect(player.tutorial.step == 1)
        let after: TutorialContractProgress = player.tutorial
        let later: [ColorVaultsAction] = [.undo(tick: 6), .redo(tick: 7), .restart(tick: 8), .commit(tick: 9)]
        for action in later {
            let refusal: ActionRejected.Reason? = player.perform(action)
            #expect(refusal == nil, "\(action) is accepted")
            #expect(player.tutorial == after, "\(action) neither completes nor reverses a step")
        }
        // A turn with the budget spent is refused and completes nothing.
        var spent: Player = Player(tutorial: start, level: first)
        spent.turn("g1", 1, times: first.budget)
        spent.tutorial = start
        let beyond: ColorVaultsAction = .turn(gate: "g1", direction: 1, tick: spent.tick + 1)
        let exhausted: ActionRejected.Reason? = spent.perform(beyond)
        #expect(exhausted == .budgetExhausted)
        #expect(spent.tutorial == start)
    }

    // MARK: Restore

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = VaultTutorial.contract
        let events: [TutorialEvent] = [.moved, .solved("cv-001"), .solved("cv-002"), .acknowledged]
        var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
        for step in 0...4 {
            if step > 0 { replayed.apply(events[step - 1], in: contract) }
            let restored: TutorialContractProgress = VaultTutorial.restore(step: step)
            #expect(restored == replayed, "step \(step) equals the replay of its events")
            #expect(restored.step == step)
            #expect(restored.finished == (step == 4))
            #expect(restored.currentStep(in: contract)?.id == (step < 4 ? Self.stepIDs[step] : nil))
        }
        for below in [-1, -9, Int.min] {
            #expect(VaultTutorial.restore(step: below) == VaultTutorial.restore(step: 0), "\(below)")
        }
        for above in [5, 9, Int.max] {
            #expect(VaultTutorial.restore(step: above) == replayed, "\(above) is finished")
        }
    }

    // MARK: Where instructions appear

    @Test func instructionsOnlyOnLevelsOneAndTwo() throws {
        let curriculum: ColorVaultsCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        for step in 0...4 {
            let progress: TutorialContractProgress = VaultTutorial.restore(step: step)
            for index in 0..<curriculum.entries.count {
                let id: String = curriculum.entries[index].level.id
                let expected: String? = index < 2 && step < 4 ? Self.texts[step] : nil
                let on: String? = VaultTutorial.instruction(progress: progress, levelID: id, enabled: true)
                let off: String? = VaultTutorial.instruction(progress: progress, levelID: id, enabled: false)
                #expect(on == expected, "step \(step) on \(id)")
                #expect(off == nil, "step \(step) on \(id) while disabled")
            }
            #expect(VaultTutorial.instruction(progress: progress, levelID: "cv-101", enabled: true) == nil)
        }
    }

    // MARK: Idea cards (FR-R03G1607-002)

    @Test func cardsShowTheCatalogNoteOnce() throws {
        let curriculum: ColorVaultsCurriculum = try Self.loaded.get()
        var notes: [String: String] = [:]
        for card in Self.cards { notes[card.level] = card.note }
        let fresh: VaultProgress = VaultProgress.fresh
        var levels: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = VaultTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            #expect(card == notes[id], "\(id): its written note, or no card")
            #expect(VaultTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil, "\(id) disabled")
            guard card != nil else { continue }
            levels.append(id)
            #expect(card == entry.note, "\(id): the catalog note")
            // Seen: this card is gone, every other one still shows.
            let seen: VaultProgress = fresh.markCardSeen(id)
            for other in Self.cards {
                let again: String? = VaultTutorial.ideaCard(levelID: other.level, progress: seen, enabled: true)
                #expect(again == (other.level == id ? nil : other.note), "\(other.level) after \(id) was seen")
            }
        }
        #expect(levels == VaultTutorial.cardLevels)
        #expect(VaultTutorial.cardLevels == VaultLevelRules.cardIDs)
        #expect(levels.count == 8)
        // The table is empty when the curriculum does not load (tasks P12): the shared rule then gives no card.
        for id in levels {
            #expect(fresh.ideaCard(levelID: id, notes: [:], enabled: true) == nil, "\(id) without notes")
        }
    }

    // MARK: Lessons (SC-R03G1607-001)

    /// Turns of one gate in one direction.
    struct Sweep: Sendable {
        let gate: Int
        let direction: Int
        let count: Int
    }

    /// One row of the spec's lesson table.
    struct Lesson: Sendable {
        let level: String
        let sweeps: [Sweep]
        let moves: Int
        let budget: Int
    }

    /// The ten rows of spec §Lessons.
    static let lessons: [Lesson] = [
        Lesson(level: "cv-001", sweeps: [Sweep(gate: 1, direction: 1, count: 3)], moves: 3, budget: 7),
        Lesson(level: "cv-002", sweeps: [Sweep(gate: 1, direction: 1, count: 4)], moves: 4, budget: 8),
        Lesson(level: "cv-021", sweeps: [Sweep(gate: 1, direction: -1, count: 5)], moves: 5, budget: 9),
        Lesson(level: "cv-022", sweeps: [Sweep(gate: 1, direction: -1, count: 5)], moves: 5, budget: 9),
        Lesson(level: "cv-041", sweeps: [Sweep(gate: 1, direction: -1, count: 5),
                                         Sweep(gate: 3, direction: -1, count: 4)], moves: 9, budget: 12),
        Lesson(level: "cv-042", sweeps: [Sweep(gate: 1, direction: 1, count: 2),
                                         Sweep(gate: 3, direction: 1, count: 6)], moves: 8, budget: 11),
        Lesson(level: "cv-061", sweeps: [Sweep(gate: 1, direction: 1, count: 6),
                                         Sweep(gate: 4, direction: 1, count: 5)], moves: 11, budget: 14),
        Lesson(level: "cv-062", sweeps: [Sweep(gate: 1, direction: 1, count: 2),
                                         Sweep(gate: 2, direction: 1, count: 6)], moves: 8, budget: 11),
        Lesson(level: "cv-081", sweeps: [Sweep(gate: 1, direction: 1, count: 6),
                                         Sweep(gate: 6, direction: 1, count: 1),
                                         Sweep(gate: 7, direction: 1, count: 5)], moves: 12, budget: 14),
        Lesson(level: "cv-082", sweeps: [Sweep(gate: 1, direction: 1, count: 4),
                                         Sweep(gate: 7, direction: 1, count: 6),
                                         Sweep(gate: 8, direction: -1, count: 4)], moves: 14, budget: 16),
    ]

    /// Whether a check at the play's setting solves, tried on a copy.
    static func checkSolves(_ play: ColorVaultsPlay, tick: Int) -> Bool {
        var copy: ColorVaultsPlay = play
        _ = copy.apply(.commit(tick: tick))
        return copy.outcome == .solved
    }

    @Test func tenLessonsSolveOnlyAtTheirLastTurn() throws {
        var replayed: Int = 0
        for lesson in Self.lessons {
            let level: ColorVaultsLevel = try Self.entry(lesson.level).level
            #expect(level.budget == lesson.budget, "\(lesson.level) budget")
            var play: ColorVaultsPlay = ColorVaultsPlay(level: level)
            var solvedAt: [Int] = []
            if Self.checkSolves(play, tick: 1) { solvedAt.append(0) }
            var tick: Int = 0
            for sweep in lesson.sweeps {
                for _ in 0..<sweep.count {
                    tick += 1
                    let action: ColorVaultsAction = .turn(gate: "g\(sweep.gate)", direction: sweep.direction,
                                                          tick: tick)
                    if case .failure(let rejected) = play.apply(action) {
                        Issue.record("\(lesson.level): \(action) refused: \(rejected.reason)")
                    }
                    if Self.checkSolves(play, tick: tick + 1) { solvedAt.append(tick) }
                }
            }
            #expect(play.moves == lesson.moves, "\(lesson.level) moves")
            #expect(solvedAt == [lesson.moves], "\(lesson.level) solves only after its last turn: \(solvedAt)")
            if solvedAt == [lesson.moves] && play.moves == lesson.moves { replayed += 1 }
        }
        #expect(replayed == 10, "10 of 10 lessons")
    }
}
