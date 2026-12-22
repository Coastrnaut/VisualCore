// PolarWaveglassTutorialTests — feature R03-G09-07 T-R03G0907-007 (agent C) (FR-R03G0907-001, 002;
// SC-R03G0907-001; US1 scenarios 1 … 5; edge cases "Tutorial during a refused action", "Undo, redo, restart and
// commit in the tutorial", "Leaving level 1 mid-tutorial"; research D7; contracts/guide.md §PolarWaveglassCore). The
// tutorial of Polar Waveglass: the shared `TutorialContract` "polar-waveglass-basics" with the steps turn (`.move`),
// check (`.solveLevel("pw-001")`), back (`.solveLevel("pw-002")`) and free (`.acknowledge`), the text keys
// "polar-waveglass.tutorial.<id>" and the four US1 texts; a scripted transcript on the curriculum's pw-001 and pw-002
// (on pw-001, one lens whose petal and amplitude dials are fixed and whose twist turns: a refused petal step
// (`fixedDial`, cue `lockDial`), an accepted forward twist step (which does not solve pw-001), a refused step on a
// stale tick, undo, redo, restart, a commit that does not solve, the two back witness steps and a solving commit; on
// pw-002 its two amplitude witness steps and a solving commit; a stray move; the acknowledge) shows each instruction
// exactly once in order and ends finished, while refusals, undo, redo, restart, non-solving commits and events that
// do not meet the current condition advance nothing (SC-R03G0907-001); `event(for:)` maps every `.step` to `moved`
// and undo, redo, restart and commit to nothing; refusals of every kind on pw-022 (fixed dial, unknown control, bad
// direction, stale tick) and a spent budget on pw-001 are no events; `restore(step:)` lands on step n for n = 0 … 4,
// below 0 on step 0 and above 4 finished; instructions appear only on pw-001 and pw-002 and only when enabled; the 8
// card levels give their catalog note once (a seen card gives nil, cards are off with the tutorial), and the
// `twistDial` and `amplitudeDial` levels have none.
// The caller's mapping is written here from the contract (research D7): an accepted action's
// `PolarTutorial.event(for:)`, an accepted commit that solves level id → `solved(id)`, the acknowledge control →
// `acknowledged`; refused actions are not passed in. Mirrors Phase Prism's R03-G08-07 tutorial tests. Explicit types,
// plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["turn", "check", "back", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "turn": "Sweep around a lens to turn its dial, or select it and use the arrows.",
        "check": "When every gate holds a crest and every shard is clear, press Check.",
        "back": "Dials turn both ways: one step back can beat many forward.",
        "free": "Undo, Redo and Restart are free; only dial steps use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0907-002).
    static let cardLevels: [String] = ["pw-021", "pw-022", "pw-041", "pw-042", "pw-061", "pw-062", "pw-081",
                                       "pw-082"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = Result {
        () throws(PolarCurriculumError) in
        try PolarCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> PolarCurriculumEntry {
        let curriculum: PolarCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The play action of one step of `variable` by `direction` at `tick`.
    static func step(_ variable: PolarVariable, _ direction: Int, tick: Int) -> PolarWaveglassAction {
        .step(control: variable.controlID, direction: direction, tick: tick)
    }

    /// The twist, petal and amplitude dials of lens 0.
    static let twist0: PolarVariable = PolarVariable(lens: 0, dial: .twist)
    static let petals0: PolarVariable = PolarVariable(lens: 0, dial: .petals)
    static let amplitude0: PolarVariable = PolarVariable(lens: 0, dial: .amplitude)

    // MARK: Transcript driver

    /// A tutorial run: the contract progress, the instructions shown in order (a repeat of the same text is not a
    /// new instruction) and the level being played.
    struct Run {
        var progress: TutorialContractProgress
        var shown: [String] = []
        var levelID: String

        /// Records the instruction now shown on the current level, if it differs from the last one shown.
        mutating func observe() {
            guard let text = PolarTutorial.instruction(progress: progress, levelID: levelID, enabled: true) else {
                return
            }
            if shown.last != text { shown.append(text) }
        }

        /// Applies `event` and returns whether the step advanced.
        mutating func send(_ event: TutorialEvent) -> Bool {
            let advanced: Bool = progress.apply(event, in: PolarTutorial.contract)
            observe()
            return advanced
        }
    }

    /// Applies `action` to `play` and maps it to a tutorial event as the caller does: a refusal → nil; an accepted
    /// commit that solves → `solved(level id)`; any other accepted action → `PolarTutorial.event(for:)`.
    static func event(after action: PolarWaveglassAction, on play: inout PolarWaveglassPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let outcome):
            if case .commit = action, outcome == .solved { return .solved(play.level.id) }
            return PolarTutorial.event(for: action)
        }
    }

    /// Plays the curriculum witness of `entry` from the play's current setting (which must be the level's start)
    /// and commits; returns the events. `tick` is the first tick to use.
    static func solvingEvents(_ entry: PolarCurriculumEntry, on play: inout PolarWaveglassPlay,
                              from tick: Int) -> [TutorialEvent] {
        #expect(play.setting == entry.level.startSetting, "\(entry.level.id) solved from its start")
        var events: [TutorialEvent] = []
        var next: Int = tick
        for move in entry.moves {
            if let event = event(after: step(move.variable, move.direction, tick: next), on: &play) {
                events.append(event)
            } else {
                Issue.record("\(entry.level.id): witness step \(move) refused")
            }
            next += 1
        }
        if let event = event(after: .commit(tick: next), on: &play) { events.append(event) }
        #expect(play.outcome == .solved, "\(entry.level.id) solved by its witness")
        return events
    }

    // MARK: Contract (FR-R03G0907-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = PolarTutorial.contract
        #expect(contract.id == "polar-waveglass-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("pw-001"))
            #expect(contract.steps[2].condition == .solveLevel("pw-002"))
            #expect(contract.steps[3].condition == .acknowledge)
            for index in 0..<4 {
                #expect(contract.steps[index].textKey == "polar-waveglass.tutorial." + Self.stepIDs[index],
                        "text key of \(Self.stepIDs[index])")
            }
        }
        for id in Self.stepIDs {
            #expect(PolarTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(PolarTutorial.text(stepID: "unknown") == "")
        #expect(PolarTutorial.cardLevels == Self.cardLevels)
        #expect(PolarLevelRules.cardIDs == Self.cardLevels)
        #expect(contract.steps.count == PolarLevelRules.finishedStep)
    }

    @Test func eventMappingOfEveryActionKind() {
        let steps: [PolarWaveglassAction] = [.step(control: "lens0.twist", direction: 1, tick: 1),
                                             .step(control: "lens0.twist", direction: -1, tick: 1),
                                             .step(control: "lens1.petals", direction: 1, tick: 1),
                                             .step(control: "lens3.amplitude", direction: -1, tick: 1)]
        for action in steps { #expect(PolarTutorial.event(for: action) == .moved, "\(action) is a move") }
        let free: [PolarWaveglassAction] = [.undo(tick: 1), .redo(tick: 1), .restart(tick: 1), .commit(tick: 1)]
        for action in free { #expect(PolarTutorial.event(for: action) == nil, "\(action) is no move") }
    }

    // MARK: Transcript (SC-R03G0907-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: PolarCurriculumEntry = try Self.entry("pw-001")
        let second: PolarCurriculumEntry = try Self.entry("pw-002")
        let contract: TutorialContract = PolarTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "pw-001")
        run.observe()
        #expect(run.shown == [Self.texts["turn"] ?? ""], "level 1 opens with the turn instruction only")

        // pw-001: one lens with fixed petals and amplitude whose twist turns; two back steps of the twist solve it.
        var play: PolarWaveglassPlay = PolarWaveglassPlay(level: first.level)
        let start: PolarWaveglassPlay = play
        #expect(first.level.lenses.count == 1, "pw-001 has one lens")
        if first.level.lenses.count == 1 {
            let lens: PolarWaveglassLevel.Lens = first.level.lenses[0]
            #expect(!lens.petalsAdjustable && !lens.amplitudeAdjustable && lens.twistAdjustable, "pw-001 lens")
        }
        let witness: [PolarWaveglassPuzzle.Move] = [PolarWaveglassPuzzle.Move(variable: Self.twist0, direction: -1),
                                                    PolarWaveglassPuzzle.Move(variable: Self.twist0, direction: -1)]
        #expect(first.moves == witness, "pw-001 is two back steps of the twist")
        // A refused step of the fixed petal dial changes nothing and is no event.
        switch play.apply(Self.step(Self.petals0, 1, tick: 1)) {
        case .success: Issue.record("a step of the fixed petal dial was accepted")
        case .failure(let rejected): #expect(rejected == ActionRejected(reason: .fixedDial))
        }
        #expect(ActionRejected(reason: .fixedDial).cue == .lockDial)
        #expect(play == start, "a refused step changes nothing")
        let refusedAmplitude: TutorialEvent? = Self.event(after: Self.step(Self.amplitude0, -1, tick: 1), on: &play)
        #expect(refusedAmplitude == nil, "a refused step is no event")
        #expect(play == start)
        #expect(run.progress.step == 0, "refusals advance nothing")
        // An accepted forward step (+1 does not solve pw-001).
        let stepped: TutorialEvent? = Self.event(after: Self.step(Self.twist0, 1, tick: 1), on: &play)
        #expect(stepped == .moved)
        #expect(play.outcome == .open && play.moves == 1)
        if let stepped {
            let advanced: Bool = run.send(stepped)
            #expect(advanced, "an accepted step completes the turn step")
        }
        #expect(run.progress.step == 1)
        // A step on a stale tick is refused and is no event.
        let afterStep: PolarWaveglassPlay = play
        switch play.apply(Self.step(Self.twist0, -1, tick: 1)) {
        case .success: Issue.record("a step on a stale tick was accepted")
        case .failure(let rejected): #expect(rejected.reason == .staleTick)
        }
        let stale: TutorialEvent? = Self.event(after: Self.step(Self.twist0, -1, tick: 0), on: &play)
        #expect(stale == nil, "a stale step is no event")
        #expect(play == afterStep, "a stale step changes nothing")
        // Undo, redo, restart and a commit that does not solve map to nothing.
        let controls: [PolarWaveglassAction] = [.undo(tick: 2), .redo(tick: 3), .restart(tick: 4), .commit(tick: 5)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        #expect(play.setting == first.level.startSetting, "the controls return to the start")
        #expect(play.moves == 0)
        let startJudgement: PolarJudgement = PolarWaveglassRim.judge(first.level, first.level.startSetting)
        #expect(play.outcome == .failedCommit(startJudgement), "the pw-001 start commit fails")
        #expect(play.outcome != .solved)
        #expect(run.progress.step == 1, "undo, redo, restart and commit advance nothing")
        // A move and an acknowledge do not meet the check step's condition, nor does another level's solve.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        let otherSolve: Bool = run.send(.solved("pw-002"))
        #expect(!movedInCheck && !acknowledgedInCheck && !otherSolve)
        #expect(run.progress.step == 1)
        // The solve of pw-001: the two witness steps and a commit.
        let firstEvents: [TutorialEvent] = Self.solvingEvents(first, on: &play, from: 6)
        #expect(firstEvents == [.moved, .moved, .solved("pw-001")])
        for event in firstEvents { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving pw-001 completes the check step")

        // Leaving level 1 for another level shows nothing; level 2 shows the back instruction.
        run.levelID = "pw-003"
        #expect(PolarTutorial.instruction(progress: run.progress, levelID: "pw-003", enabled: true) == nil)
        run.levelID = "pw-002"
        run.observe()
        let repeated: Bool = run.send(.solved("pw-001"))
        #expect(!repeated, "solving pw-001 again does not complete the back step")
        var secondPlay: PolarWaveglassPlay = PolarWaveglassPlay(level: second.level)
        let secondWitness: [PolarWaveglassPuzzle.Move] = [
            PolarWaveglassPuzzle.Move(variable: Self.amplitude0, direction: 1),
            PolarWaveglassPuzzle.Move(variable: Self.amplitude0, direction: 1),
        ]
        #expect(second.moves == secondWitness, "pw-002 is solved by two amplitude steps")
        let secondEvents: [TutorialEvent] = Self.solvingEvents(second, on: &secondPlay, from: 1)
        #expect(secondEvents == [.moved, .moved, .solved("pw-002")])
        for event in secondEvents { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving pw-002 completes the back step")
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
        #expect(PolarTutorial.instruction(progress: run.progress, levelID: "pw-001", enabled: true) == nil)
        #expect(PolarTutorial.instruction(progress: run.progress, levelID: "pw-002", enabled: true) == nil)
    }

    @Test func controlsAndRefusalsNeverCompleteTheTurnStep() throws {
        // pw-022: one lens, petals fixed at 2, amplitude 2 or 3, twist turning.
        let level: PolarWaveglassLevel = try Self.entry("pw-022").level
        #expect(level.lenses.count == 1, "pw-022 has one lens")
        if level.lenses.count == 1 {
            let lens: PolarWaveglassLevel.Lens = level.lenses[0]
            #expect(!lens.petalsAdjustable && lens.amplitudeAdjustable && lens.twistAdjustable, "pw-022 lens")
        }
        var fresh: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
        var untouched: TutorialContractProgress = PolarTutorial.restore(step: 0)
        // From step 0, a commit, restart, undo of the restart, redo and undo (all accepted) leave the turn step open.
        let controls: [PolarWaveglassAction] = [.commit(tick: 1), .restart(tick: 2), .undo(tick: 3), .redo(tick: 4),
                                                .undo(tick: 5)]
        for action in controls {
            var probe: PolarWaveglassPlay = fresh
            if case .failure(let rejected) = probe.apply(action) { Issue.record("\(action) refused: \(rejected)") }
            if let event = Self.event(after: action, on: &fresh) {
                _ = untouched.apply(event, in: PolarTutorial.contract)
            }
        }
        #expect(untouched.step == 0, "controls never complete the turn step")
        // Refused, each with its reason: the fixed petal dial, a lens outside the level, a dial that does not exist,
        // a step by 2 and a stale tick; none is an event.
        let refused: [(PolarWaveglassAction, ActionRejected.Reason)] = [
            (.step(control: "lens0.petals", direction: 1, tick: 6), .fixedDial),
            (.step(control: "lens1.twist", direction: 1, tick: 6), .unknownControl),
            (.step(control: "lens0.colour", direction: 1, tick: 6), .unknownControl),
            (.step(control: "lens0.twist", direction: 2, tick: 6), .badDirection),
            (.step(control: "lens0.twist", direction: 1, tick: 5), .staleTick),
        ]
        for (action, reason) in refused {
            var probe: PolarWaveglassPlay = fresh
            switch probe.apply(action) {
            case .success: Issue.record("\(action) was accepted")
            case .failure(let rejected): #expect(rejected.reason == reason, "\(action) refused as \(reason)")
            }
            let mapped: TutorialEvent? = Self.event(after: action, on: &fresh)
            #expect(mapped == nil, "\(action) is refused and no event")
        }
        // An accepted step of an adjustable dial is a move and completes the turn step.
        let moved: TutorialEvent? = Self.event(after: Self.step(Self.amplitude0, 1, tick: 7), on: &fresh)
        #expect(moved == .moved, "an amplitude step is a move")
        if let moved {
            let advanced: Bool = untouched.apply(moved, in: PolarTutorial.contract)
            #expect(advanced, "a step completes the turn step")
        }
        #expect(untouched.step == 1)

        // A spent budget: every move of pw-001 spent stepping the twist back and forth, then one more step is refused
        // (`budgetExhausted`, cue `flashBudget`) and is no event.
        let first: PolarWaveglassLevel = try Self.entry("pw-001").level
        var spent: PolarWaveglassPlay = PolarWaveglassPlay(level: first)
        var tick: Int = 1
        while tick <= first.budget {
            _ = spent.apply(Self.step(Self.twist0, tick % 2 == 1 ? -1 : 1, tick: tick))
            tick += 1
        }
        #expect(spent.moves == first.budget)
        switch spent.apply(Self.step(Self.twist0, 1, tick: tick)) {
        case .success: Issue.record("a step past the budget was accepted")
        case .failure(let rejected):
            #expect(rejected == ActionRejected(reason: .budgetExhausted))
            #expect(rejected.cue == .flashBudget)
        }
        let past: TutorialEvent? = Self.event(after: Self.step(Self.twist0, 1, tick: tick + 1), on: &spent)
        #expect(past == nil, "a step past the budget is no event")
    }

    // MARK: Restore (research D7)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = PolarTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("pw-001"), .solved("pw-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = PolarTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
        let below: [Int] = [-1, -5]
        for n in below {
            #expect(PolarTutorial.restore(step: n) == PolarTutorial.restore(step: 0), "restore(step: \(n))")
        }
        let above: [Int] = [5, 9]
        for n in above {
            let restored: TutorialContractProgress = PolarTutorial.restore(step: n)
            #expect(restored.finished, "restore(step: \(n)) is finished")
            #expect(restored == PolarTutorial.restore(step: 4))
        }
    }

    // MARK: Where instructions appear (FR-R03G0907-001, US1 scenarios 1 and 5)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["pw-003", "pw-020", "pw-021", "pw-100", "pw-101", "pp-001"]
        for n in 0...3 {
            let progress: TutorialContractProgress = PolarTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["pw-001", "pw-002"] {
                #expect(PolarTutorial.instruction(progress: progress, levelID: level, enabled: true) == text,
                        "step \(n) on \(level)")
                #expect(PolarTutorial.instruction(progress: progress, levelID: level, enabled: false) == nil,
                        "disabled on \(level)")
            }
            for level in otherLevels {
                #expect(PolarTutorial.instruction(progress: progress, levelID: level, enabled: true) == nil,
                        "step \(n) on \(level)")
            }
        }
        let finished: TutorialContractProgress = PolarTutorial.restore(step: 4)
        #expect(PolarTutorial.instruction(progress: finished, levelID: "pw-001", enabled: true) == nil)
        #expect(PolarTutorial.instruction(progress: finished, levelID: "pw-002", enabled: true) == nil)
        // US1 scenario 1: a fresh progress on level 1 shows the turn instruction.
        let fresh: TutorialContractProgress = TutorialContractProgress(contract: PolarTutorial.contract)
        #expect(PolarTutorial.instruction(progress: fresh, levelID: "pw-001", enabled: true) == Self.texts["turn"])
    }

    // MARK: Idea cards (FR-R03G0907-002, US1 scenario 4)

    @Test func ideaCardsShowTheCatalogNoteOnce() throws {
        let curriculum: PolarCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let fresh: PolarProgress = PolarProgress.fresh
        var cards: [String] = []
        for entry in curriculum.entries {
            let id: String = entry.level.id
            let card: String? = PolarTutorial.ideaCard(levelID: id, progress: fresh, enabled: true)
            if Self.cardLevels.contains(id) {
                cards.append(id)
                #expect(entry.note != nil, "\(id) has a note")
                #expect(entry.idea != nil && entry.idea != .twistDial && entry.idea != .amplitudeDial, "\(id) idea")
                #expect(card == entry.note, "\(id) card is its note")
                let seen: PolarProgress = fresh.markCardSeen(id)
                #expect(seen.cards == [id])
                #expect(PolarTutorial.ideaCard(levelID: id, progress: seen, enabled: true) == nil, "\(id) seen")
                #expect(PolarTutorial.ideaCard(levelID: id, progress: fresh, enabled: false) == nil, "\(id) off")
            } else {
                #expect(card == nil, "\(id) has no card")
            }
        }
        #expect(cards == Self.cardLevels)
        let first: PolarCurriculumEntry = try Self.entry("pw-001")
        let second: PolarCurriculumEntry = try Self.entry("pw-002")
        #expect(first.idea == .twistDial && second.idea == .amplitudeDial)
        #expect(first.note != nil && second.note != nil, "band 1's authored levels have notes but no card")
        // US1 scenario 4: level 21's note.
        #expect(PolarTutorial.ideaCard(levelID: "pw-021", progress: fresh, enabled: true)
                == "The petal dial sets how many crests bloom: one for every gate.")
        #expect(PolarTutorial.ideaCard(levelID: "pw-101", progress: fresh, enabled: true) == nil)
        // Seeing one card leaves the others to show.
        let oneSeen: PolarProgress = fresh.markCardSeen("pw-021")
        #expect(PolarTutorial.ideaCard(levelID: "pw-022", progress: oneSeen, enabled: true)
                == "Both amplitudes fit the gates, but the deep one cuts through a shard.")
    }
}
