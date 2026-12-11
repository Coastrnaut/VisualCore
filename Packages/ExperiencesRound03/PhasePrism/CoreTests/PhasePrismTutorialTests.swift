// PhasePrismTutorialTests — feature R03-G08-07 T-R03G0807-007 (agent C) (FR-R03G0807-001, 002;
// SC-R03G0807-001; US1 scenarios 1 … 5; edge cases "Tutorial during a refused action", "Undo, redo, restart and
// commit in the tutorial", "Leaving level 1 mid-tutorial"; research D7; contracts/guide.md §PhasePrismCore; analyze
// amendment A6). The tutorial of Phase Prism: the shared `TutorialContract` "phase-prism-basics" with the steps turn
// (`.move`), check (`.solveLevel("pp-001")`), back (`.solveLevel("pp-002")`) and free (`.acknowledge`) and the four
// US1 texts; a scripted transcript on the curriculum's pp-001 and pp-002 (on pp-001, which has one adjustable chamber
// and a one-harmonic packet and so no fixed chamber: a refused harmonic turn (`harmonicLocked`, cue `lockDial`), a
// refused turn of a chamber outside the crystal, an accepted back turn of chamber 1 (which does not solve pp-001),
// undo, redo, restart, an undo of the restart, a second restart, a commit that does not solve, the witness turn and a
// solving commit; on pp-002 its two witness turns (forward, then back) and a solving commit; a stray move; the
// acknowledge) shows each instruction exactly once in order and ends finished, while refusals, undo, redo, restart,
// non-solving commits and events that do not meet the current condition advance nothing (SC-R03G0807-001);
// `event(for:)` maps every phase and harmonic turn to `moved` and undo, redo, restart and commit to nothing;
// refusals of every kind on pp-022 (fixed chamber, locked harmonic, bad direction, unknown chamber and packet, stale
// tick) and a spent budget on pp-001 are no events; `restore(step:)` lands on step n for n = 0 … 4, below 0 on
// step 0 and above 4 finished; instructions appear only on pp-001 and pp-002 and only when enabled; the 8 card levels
// give their catalog note once (a seen card gives nil, cards are off with the tutorial), and the `beads` and
// `turnBack` levels have none.
// The caller's mapping is written here from the contract (research D7): an accepted action's
// `PrismTutorial.event(for:)`, an accepted commit that solves level id → `solved(id)`, the acknowledge control →
// `acknowledged`; refused actions are not passed in. Mirrors Bessel Fountain's R03-G07-07 tutorial tests. Explicit
// types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

@Suite struct PhasePrismTutorialTests {
    enum TestError: Error, Sendable {
        case missing(String)
    }

    /// The step ids in order.
    static let stepIDs: [String] = ["turn", "check", "back", "free"]
    /// The US1 texts by step id.
    static let texts: [String: String] = [
        "turn": "Sweep around a chamber to turn its dial, or select it and use the arrows.",
        "check": "When every gold ring is full and every cage dark, press Check.",
        "back": "Dials turn both ways: one step back can beat three forward.",
        "free": "Undo, Redo and Restart are free; only turns use moves.",
    ]
    /// The 8 idea-card levels (FR-R03G0807-002).
    static let cardLevels: [String] = ["pp-021", "pp-022", "pp-041", "pp-042", "pp-061", "pp-062", "pp-081",
                                       "pp-082"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = Result {
        () throws(PrismCurriculumError) in
        try PrismCurriculum.load()
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw TestError.missing("level \(id)")
    }

    /// The play action of one turn of `variable` by `direction` at `tick`.
    static func turn(_ variable: PrismVariable, _ direction: Int, tick: Int) -> PhasePrismAction {
        switch variable {
        case .chamber(let chamber): return .phase(chamber: chamber, direction: direction, tick: tick)
        case .harmonic(let packet): return .harmonic(packet: packet, direction: direction, tick: tick)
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
    static func event(after action: PhasePrismAction, on play: inout PhasePrismPlay) -> TutorialEvent? {
        switch play.apply(action) {
        case .failure:
            return nil
        case .success(let state):
            if case .commit = action, state.outcome == .solved { return .solved(play.level.id) }
            return PrismTutorial.event(for: action)
        }
    }

    /// Plays the curriculum witness of `entry` from the play's current setting (which must be the level's start)
    /// and commits; returns the events. `tick` is the first tick to use.
    static func solvingEvents(_ entry: PrismCurriculumEntry, on play: inout PhasePrismPlay,
                              from tick: Int) -> [TutorialEvent] {
        #expect(play.state.setting == entry.level.startSetting, "\(entry.level.id) solved from its start")
        var events: [TutorialEvent] = []
        var next: Int = tick
        for move in entry.moves {
            if let event = event(after: turn(move.variable, move.direction, tick: next), on: &play) {
                events.append(event)
            } else {
                Issue.record("\(entry.level.id): witness turn \(move) refused")
            }
            next += 1
        }
        if let event = event(after: .commit(tick: next), on: &play) { events.append(event) }
        #expect(play.state.outcome == .solved, "\(entry.level.id) solved by its witness")
        return events
    }

    // MARK: Contract (FR-R03G0807-001)

    @Test func contractHasTheFourStepsAndTexts() {
        let contract: TutorialContract = PrismTutorial.contract
        #expect(contract.id == "phase-prism-basics")
        #expect(contract.steps.count == 4)
        var ids: [String] = []
        for step in contract.steps { ids.append(step.id) }
        #expect(ids == Self.stepIDs)
        if contract.steps.count == 4 {
            #expect(contract.steps[0].condition == .move)
            #expect(contract.steps[1].condition == .solveLevel("pp-001"))
            #expect(contract.steps[2].condition == .solveLevel("pp-002"))
            #expect(contract.steps[3].condition == .acknowledge)
        }
        for id in Self.stepIDs {
            #expect(PrismTutorial.text(stepID: id) == Self.texts[id], "text of \(id)")
        }
        #expect(PrismTutorial.text(stepID: "unknown") == "")
        #expect(PrismTutorial.cardLevels == Self.cardLevels)
        #expect(PrismLevelRules.cardIDs == Self.cardLevels)
        #expect(contract.steps.count == PrismLevelRules.finishedStep)
    }

    @Test func eventMappingOfEveryActionKind() {
        let turns: [PhasePrismAction] = [.phase(chamber: 0, direction: 1, tick: 1),
                                         .phase(chamber: 2, direction: -1, tick: 1),
                                         .harmonic(packet: 0, direction: 1, tick: 1),
                                         .harmonic(packet: 1, direction: -1, tick: 1)]
        for action in turns { #expect(PrismTutorial.event(for: action) == .moved, "\(action) is a move") }
        let free: [PhasePrismAction] = [.undo(tick: 1), .redo(tick: 1), .restart(tick: 1), .commit(tick: 1)]
        for action in free { #expect(PrismTutorial.event(for: action) == nil, "\(action) is no move") }
    }

    // MARK: Transcript (SC-R03G0807-001)

    @Test func transcriptShowsEachInstructionOnceAndEndsFinished() throws {
        let first: PrismCurriculumEntry = try Self.entry("pp-001")
        let second: PrismCurriculumEntry = try Self.entry("pp-002")
        let contract: TutorialContract = PrismTutorial.contract
        var run: Run = Run(progress: TutorialContractProgress(contract: contract), levelID: "pp-001")
        run.observe()
        #expect(run.shown == [Self.texts["turn"] ?? ""], "level 1 opens with the turn instruction only")

        // pp-001: one adjustable chamber and a one-harmonic packet (no fixed chamber, analyze A6); one forward turn
        // of chamber 1 solves it.
        var play: PhasePrismPlay = PhasePrismPlay(level: first.level)
        let start: PrismPlayState = play.state
        #expect(first.level.chambers.count == 1 && first.level.chambers[0].adjustable, "pp-001 chamber")
        #expect(first.level.packets.count == 1 && !first.level.packets[0].isAdjustable, "pp-001 packet")
        #expect(first.moves == [PrismMove(variable: .chamber(0), direction: 1)], "pp-001 is one forward turn")
        // A refused harmonic turn of the one-harmonic packet and a refused turn of a chamber outside the crystal.
        switch play.apply(.harmonic(packet: 0, direction: 1, tick: 1)) {
        case .success: Issue.record("a harmonic turn of a one-harmonic packet was accepted")
        case .failure(let rejected): #expect(rejected == PrismRejection(reason: .harmonicLocked))
        }
        #expect(PrismRejection(reason: .harmonicLocked).cue == .lockDial)
        #expect(play.state == start, "a refused turn changes nothing")
        let refusedHarmonic: TutorialEvent? = Self.event(after: .harmonic(packet: 0, direction: -1, tick: 1),
                                                         on: &play)
        let refusedChamber: TutorialEvent? = Self.event(after: .phase(chamber: 1, direction: 1, tick: 1), on: &play)
        #expect(refusedHarmonic == nil && refusedChamber == nil, "a refused turn is no event")
        #expect(play.state == start)
        #expect(run.progress.step == 0, "refusals advance nothing")
        // An accepted back turn (−1 does not solve pp-001).
        let turned: TutorialEvent? = Self.event(after: .phase(chamber: 0, direction: -1, tick: 2), on: &play)
        #expect(turned == .moved)
        #expect(play.state.outcome == .open && play.state.moves == 1)
        if let turned {
            let advanced: Bool = run.send(turned)
            #expect(advanced, "an accepted turn completes the turn step")
        }
        #expect(run.progress.step == 1)
        // Undo, redo, restart, an undo of the restart, a second restart and a commit that does not solve map to
        // nothing.
        let controls: [PhasePrismAction] = [.undo(tick: 3), .redo(tick: 4), .restart(tick: 5), .undo(tick: 6),
                                            .restart(tick: 7), .commit(tick: 8)]
        for action in controls {
            let mapped: TutorialEvent? = Self.event(after: action, on: &play)
            #expect(mapped == nil, "\(action) maps to nothing")
        }
        #expect(play.state.setting == first.level.startSetting, "the controls return to the start")
        #expect(play.state.moves == 0)
        #expect(play.state.outcome == .failedCommit(PhasePrismCrystal.judge(first.level, first.level.startSetting)),
                "the pp-001 start commit fails")
        #expect(play.state.outcome != .solved)
        #expect(run.progress.step == 1, "undo, redo, restart and commit advance nothing")
        // A move and an acknowledge do not meet the check step's condition, nor does another level's solve.
        let movedInCheck: Bool = run.send(.moved)
        let acknowledgedInCheck: Bool = run.send(.acknowledged)
        let otherSolve: Bool = run.send(.solved("pp-002"))
        #expect(!movedInCheck && !acknowledgedInCheck && !otherSolve)
        #expect(run.progress.step == 1)
        // The solve of pp-001: a restart (free), the witness turn and a commit.
        let restarted: TutorialEvent? = Self.event(after: .restart(tick: 9), on: &play)
        #expect(restarted == nil)
        let firstEvents: [TutorialEvent] = Self.solvingEvents(first, on: &play, from: 10)
        #expect(firstEvents == [.moved, .solved("pp-001")])
        for event in firstEvents { _ = run.send(event) }
        #expect(run.progress.step == 2, "solving pp-001 completes the check step")

        // Leaving level 1 for another level shows nothing; level 2 shows the back instruction.
        run.levelID = "pp-003"
        #expect(PrismTutorial.instruction(progress: run.progress, levelID: "pp-003", enabled: true) == nil)
        run.levelID = "pp-002"
        run.observe()
        let repeated: Bool = run.send(.solved("pp-001"))
        #expect(!repeated, "solving pp-001 again does not complete the back step")
        var secondPlay: PhasePrismPlay = PhasePrismPlay(level: second.level)
        let secondWitness: [PrismMove] = [PrismMove(variable: .chamber(0), direction: 1),
                                          PrismMove(variable: .chamber(1), direction: -1)]
        #expect(second.moves == secondWitness, "pp-002 is solved by a forward and a back turn")
        let secondEvents: [TutorialEvent] = Self.solvingEvents(second, on: &secondPlay, from: 1)
        #expect(secondEvents == [.moved, .moved, .solved("pp-002")])
        for event in secondEvents { _ = run.send(event) }
        #expect(run.progress.step == 3, "solving pp-002 completes the back step")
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
        #expect(PrismTutorial.instruction(progress: run.progress, levelID: "pp-001", enabled: true) == nil)
        #expect(PrismTutorial.instruction(progress: run.progress, levelID: "pp-002", enabled: true) == nil)
    }

    @Test func controlsAndRefusalsNeverCompleteTheTurnStep() throws {
        // pp-022: chambers 1 and 2 adjustable, chamber 3 fixed; one packet with one allowed harmonic.
        let level: PhasePrismLevel = try Self.entry("pp-022").level
        #expect(level.chambers.count == 3 && level.chambers[0].adjustable && level.chambers[1].adjustable
                && !level.chambers[2].adjustable, "pp-022 shape")
        #expect(level.packets.count == 1 && !level.packets[0].isAdjustable, "pp-022 packet")
        var fresh: PhasePrismPlay = PhasePrismPlay(level: level)
        var untouched: TutorialContractProgress = PrismTutorial.restore(step: 0)
        // From step 0, a commit, undo, redo, restart and an undo of the restart leave the turn step open.
        let controls: [PhasePrismAction] = [.commit(tick: 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4),
                                            .undo(tick: 5)]
        for action in controls {
            if let event = Self.event(after: action, on: &fresh) {
                _ = untouched.apply(event, in: PrismTutorial.contract)
            }
        }
        #expect(untouched.step == 0, "controls never complete the turn step")
        // Refused, each with its reason: the fixed chamber, the locked harmonic, a turn by 2, a chamber and a packet
        // outside the crystal and a stale tick; none is an event.
        let refused: [(PhasePrismAction, PrismRejectReason)] = [
            (.phase(chamber: 2, direction: 1, tick: 6), .fixedChamber),
            (.harmonic(packet: 0, direction: -1, tick: 6), .harmonicLocked),
            (.phase(chamber: 1, direction: 2, tick: 6), .badDirection),
            (.phase(chamber: 3, direction: 1, tick: 6), .unknownControl),
            (.harmonic(packet: 1, direction: 1, tick: 6), .unknownControl),
            (.phase(chamber: 1, direction: 1, tick: 0), .staleTick),
        ]
        for (action, reason) in refused {
            var probe: PhasePrismPlay = fresh
            switch probe.apply(action) {
            case .success: Issue.record("\(action) was accepted")
            case .failure(let rejected): #expect(rejected.reason == reason, "\(action) refused as \(reason)")
            }
            let mapped: TutorialEvent? = Self.event(after: action, on: &fresh)
            #expect(mapped == nil, "\(action) is refused and no event")
        }
        // An accepted turn of an adjustable chamber is a move and completes the turn step.
        let moved: TutorialEvent? = Self.event(after: .phase(chamber: 1, direction: 1, tick: 7), on: &fresh)
        #expect(moved == .moved, "a chamber turn is a move")
        if let moved {
            let advanced: Bool = untouched.apply(moved, in: PrismTutorial.contract)
            #expect(advanced, "a turn completes the turn step")
        }
        #expect(untouched.step == 1)

        // A spent budget: every move of pp-001 spent turning chamber 1 back and forth, then one more turn is refused
        // (`budgetExhausted`, cue `flashBudget`) and is no event.
        let first: PhasePrismLevel = try Self.entry("pp-001").level
        var spent: PhasePrismPlay = PhasePrismPlay(level: first)
        var tick: Int = 1
        while tick <= first.budget {
            _ = spent.apply(.phase(chamber: 0, direction: tick % 2 == 1 ? -1 : 1, tick: tick))
            tick += 1
        }
        #expect(spent.state.moves == first.budget)
        switch spent.apply(.phase(chamber: 0, direction: 1, tick: tick)) {
        case .success: Issue.record("a turn past the budget was accepted")
        case .failure(let rejected):
            #expect(rejected == PrismRejection(reason: .budgetExhausted))
            #expect(rejected.cue == .flashBudget)
        }
        let past: TutorialEvent? = Self.event(after: .phase(chamber: 0, direction: 1, tick: tick + 1), on: &spent)
        #expect(past == nil, "a turn past the budget is no event")
    }

    // MARK: Restore (research D7)

    @Test func restoreLandsOnEveryStep() {
        let contract: TutorialContract = PrismTutorial.contract
        let canonical: [TutorialEvent] = [.moved, .solved("pp-001"), .solved("pp-002"), .acknowledged]
        for n in 0...4 {
            let restored: TutorialContractProgress = PrismTutorial.restore(step: n)
            #expect(restored.step == n, "restore(step: \(n))")
            #expect(restored.finished == (n == 4))
            #expect(restored.contractID == contract.id)
            var replayed: TutorialContractProgress = TutorialContractProgress(contract: contract)
            for index in 0..<n { replayed.apply(canonical[index], in: contract) }
            #expect(restored == replayed, "restore(step: \(n)) equals the replay of the first \(n) events")
        }
        let below: [Int] = [-1, -5]
        for n in below {
            #expect(PrismTutorial.restore(step: n) == PrismTutorial.restore(step: 0), "restore(step: \(n))")
        }
        let above: [Int] = [5, 9]
        for n in above {
            let restored: TutorialContractProgress = PrismTutorial.restore(step: n)
            #expect(restored.finished, "restore(step: \(n)) is finished")
            #expect(restored == PrismTutorial.restore(step: 4))
        }
    }

    // MARK: Where instructions appear (FR-R03G0807-001, US1 scenarios 1 and 5)

    @Test func instructionsOnlyOnLevelsOneAndTwoAndOnlyWhenEnabled() {
        let otherLevels: [String] = ["pp-003", "pp-020", "pp-021", "pp-100", "pp-101", "bf-001"]
        for n in 0...3 {
            let progress: TutorialContractProgress = PrismTutorial.restore(step: n)
            let text: String? = Self.texts[Self.stepIDs[n]]
            for level in ["pp-001", "pp-002"] {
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
        #expect(PrismTutorial.instruction(progress: finished, levelID: "pp-001", enabled: true) == nil)
        #expect(PrismTutorial.instruction(progress: finished, levelID: "pp-002", enabled: true) == nil)
        // US1 scenario 1: a fresh progress on level 1 shows the turn instruction.
        let fresh: TutorialContractProgress = TutorialContractProgress(contract: PrismTutorial.contract)
        #expect(PrismTutorial.instruction(progress: fresh, levelID: "pp-001", enabled: true) == Self.texts["turn"])
    }

    // MARK: Idea cards (FR-R03G0807-002, US1 scenario 4)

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
                #expect(entry.idea != nil && entry.idea != .beads && entry.idea != .turnBack, "\(id) idea")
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
        let first: PrismCurriculumEntry = try Self.entry("pp-001")
        let second: PrismCurriculumEntry = try Self.entry("pp-002")
        #expect(first.idea == .beads && second.idea == .turnBack)
        #expect(first.note != nil && second.note != nil, "band 1's authored levels have notes but no card")
        // US1 scenario 4: level 21's note.
        #expect(PrismTutorial.ideaCard(levelID: "pp-021", progress: fresh, enabled: true)
                == "A trap must stay dark: send the light around it and bring it back.")
        #expect(PrismTutorial.ideaCard(levelID: "pp-101", progress: fresh, enabled: true) == nil)
        // Seeing one card leaves the others to show.
        let oneSeen: PrismProgress = fresh.markCardSeen("pp-021")
        #expect(PrismTutorial.ideaCard(levelID: "pp-022", progress: oneSeen, enabled: true)
                == "This chamber never turns: set the others so its fixed split rejoins the light.")
    }
}
