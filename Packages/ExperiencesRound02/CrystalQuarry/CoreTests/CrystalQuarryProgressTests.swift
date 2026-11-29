// CrystalQuarryProgressTests — feature 535 (R02-G24-05) T-R02G2405-003 (FR-R02G2405-001, 004, 005, 006, 009;
// SC-R02G2405-001, 004; clarifications Q2, Q4). The tutorial steps on levels 1 … 3 by scripted plays following their
// certified witnesses (`CrystalQuarryExperienceCore.generated(number:)`: split (2, 0) and lift (2, 0) on levels 1 and
// 2; select horizontal plane 2, split (0, 0) and lift (0, 2) on level 3; then the commit) applied to the opening play
// through the real kernel (cleave → lift → recover → done on the winning commit, a select never moving a step); a
// three-action detour (an extra lift, the witness, the unlift) with an undo and a redo after every action that never
// move a step back; select, rotate, unsplit and unlift never moving a step; a failed commit ending the tutorial and a
// redo that commits again to the failure ending it; 500 seeded (SeededRandom seed 2_535) flag walks that never move a
// step back; the star thresholds at their edges; the actions spent, undone records included; the certified
// split-and-lift counts (2, 2, 3, 3, 4 by band) at every band's edges; a 100-level progress script (frontier, best
// results, a worse replay not replacing a better one, daily and practice rules); every calendar day 2026-01-01 …
// 2036-12-31 mapping into 1 … 100, stably, against an independent day count, with the known values of clarification Q4
// (computed outside the code under test with Python `datetime.date` differences), and 100 consecutive days visiting
// every level once; negative day counts wrapped; impossible days nil, leap years included; Codable round trips with the
// stable JSON shape and the validation helpers. Modelled on feature 525's ErosionPainterProgressTests. Test data uses
// explicit types and plain loops (CI type-check rule); each test well under 10 s, no wall-clock assertion. Dates are
// inputs. Dismissal is the adapter's and is tested there; only the step logic is tested here.
// Feature 537 (R02-G24-07) T-R02G2407-002 (FR-R02G2407-001 … 004; clarifications Q2, Q3): traced results — a traced
// record is verified and stores its trace, replaces a stored result only with fewer actions spent (a tie keeps the
// earlier trace), practice and replay record nothing, a daily traced win opens nothing; the untraced record stays
// unverified; `drop(level:)` keeps the frontier; schema 2 encodings decode with an empty trace, unverified, and an
// untraced result keeps the schema 2 encoding; traced encodings (select, rotate, split, unsplit, lift, unlift and
// commit actions) round-trip; the replay mode awards and opens nothing and encodes as
// `{"level": n, "mode": "replay"}` (the one changed assertion: `{"mode":"replay","level":1}` is no longer a bad mode);
// 300 seeded (SeededRandom seed 5_370) traced and untraced records keep the best result and round-trip.
import Foundation
import Testing
import VisualCoreSimulation
@testable import CrystalQuarryCore

@Suite struct CrystalQuarryProgressTests {
    typealias Step = CrystalQuarryTutorialStep
    typealias Progress = CrystalQuarryProgress
    typealias Mode = CrystalQuarryMode
    typealias Play = CrystalQuarryPlay
    typealias Action = CrystalQuarryAction
    typealias Cell = CrystalQuarryCell
    typealias Opening = (play: Play, actions: [Action], certified: Int)

    /// The seed of the seeded flag walks.
    static let seed: UInt64 = 2_535

    /// The certified split-and-lift count of each band (clarification Q4).
    static let certifiedByBand: [Int] = [2, 2, 3, 3, 4]

    /// Whether `play` has ended (the commit won or failed).
    static func ended(_ play: Play) -> Bool { play.stage == .won || play.stage == .failed }

    /// The step after `action` was applied to `play` (which it mutates): an accepted split or lift, the splits and
    /// lifts of the opening so far and the play's real end.
    static func step(_ step: Step, applying action: Action, to play: inout Play) throws -> Step {
        try play.apply(action, expecting: play.fingerprint)
        return step.advanced(afterAction: Step.advances(action), actionsThisOpening: Progress.actionsSpent(play),
                             ended: ended(play))
    }

    /// The step after an undo or a redo: no accepted split or lift and the play's real end.
    static func stepAfterHistory(_ step: Step, _ play: Play) -> Step {
        step.advanced(afterAction: false, actionsThisOpening: Progress.actionsSpent(play), ended: ended(play))
    }

    /// The certified witness's planning actions (its play actions without the closing commit; selects included).
    static func planningActions(_ actions: [Action]) -> [Action] {
        var result: [Action] = []
        for action in actions where action != .commit { result.append(action) }
        return result
    }

    /// The opening play of level `number` (begun, its tutorial dismissed, stage `playing`), its certified witness's
    /// planning actions and the certified split-and-lift count (the solution's puzzle moves).
    static func opening(_ number: Int) throws -> Opening {
        let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: number)
        let play: Play = try CrystalQuarryExperienceCore.freshPlay(of: generated.level)
        return (play, planningActions(generated.solution.actions), generated.solution.moves.count)
    }

    /// The expected witness planning actions of levels 1 … 3 (docs/games/crystal-quarry/levels/001 … 003).
    static func expectedWitness(_ number: Int) -> [Action] {
        if number == 3 {
            return [.select(CrystalQuarryPlane(direction: .horizontal, offset: 2)), .split(Cell(column: 0, row: 0)),
                    .lift(Cell(column: 0, row: 2))]
        }
        return [.split(Cell(column: 2, row: 0)), .lift(Cell(column: 2, row: 0))]
    }

    /// A detour script from the opening that wins with three accepted splits and lifts: a lift of a piece the witness
    /// neither splits nor lifts, the witness actions, then the unlift of that piece. nil when no lift gives one.
    static func detour(_ opening: Opening) -> [Action]? {
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: opening.play.level)
        let start: CrystalQuarryPuzzle.Position =
            CrystalQuarryPuzzle.Position(plan: opening.play.plan, actionsSpent: 0)
        let moves: [CrystalQuarryMove] = puzzle.moves(in: start)
        for move in moves {
            guard case .lift(let cell) = move, !opening.actions.contains(.lift(cell)) else { continue }
            var script: [Action] = [.lift(cell)]
            script.append(contentsOf: opening.actions)
            script.append(.unlift(cell))
            var play: Play = opening.play
            var accepted: Bool = true
            for action in script {
                do { try play.apply(action, expecting: play.fingerprint) } catch { accepted = false }
                if !accepted { break }
            }
            if accepted && play.report.wins { return script }
        }
        return nil
    }

    /// Records a win in `progress` (outside `#expect`, which cannot mutate) and returns whether the result changed.
    static func record(_ progress: inout Progress, level: Int, actionsSpent: Int, certified: Int,
                       mode: Mode = .campaign) -> Bool {
        progress.record(level: level, actionsSpent: actionsSpent, certified: certified, mode: mode)
    }

    // MARK: Tutorial

    @Test func tutorialTextsAreClarificationQ2() {
        #expect(Step.cleave.text == "Cleave the rock: choose a cleavage plane (Plane or Rotate), pick a piece and "
            + "press Split; the ghost fracture shows the cut and its energy cost")
        #expect(Step.lift.text == "Lift loose pieces to expose the target gems: pick a piece and press Lift; keep "
            + "critical gems whole and every other piece supported — a hint shows what to do next")
        #expect(Step.recover.text == "Press Commit to break the rock along the plan. Too little energy, a cleaved "
            + "critical seam, a critical gem carried away, an unsupported piece or a buried target fails it: undo and "
            + "try another plan")
        #expect(Step.done.text.isEmpty)
        #expect(Step.cleave.rawValue == "cleave" && Step.lift.rawValue == "lift")
        #expect(Step.recover.rawValue == "recover" && Step.done.rawValue == "done")
        #expect(Step.initial(tutorial: true) == .cleave && Step.initial(tutorial: false) == .done)
        for level in 1...100 {
            let expected: Step = level <= 3 ? .cleave : .done
            #expect(Step.initial(level: level) == expected)
        }
        for step in Step.allCases { #expect(step.dismissed() == .done) }
        let cell: Cell = Cell(column: 1, row: 1)
        let plane: CrystalQuarryPlane = CrystalQuarryPlane(direction: .vertical, offset: 1)
        #expect(Step.advances(.split(cell)) && Step.advances(.lift(cell)))
        let quiet: [Action] = [.select(plane), .rotate, .unsplit, .unlift(cell), .commit]
        for action in quiet { #expect(!Step.advances(action)) }
    }

    @Test func tutorialAdvancesInOrderNeverBack() {
        for count in 0...4 {
            #expect(Step.cleave.advanced(afterAction: true, actionsThisOpening: count, ended: false) == .lift)
            #expect(Step.cleave.advanced(afterAction: false, actionsThisOpening: count, ended: false) == .cleave)
            let afterSecond: Step = count >= 2 ? .recover : .lift
            #expect(Step.lift.advanced(afterAction: true, actionsThisOpening: count, ended: false) == afterSecond)
            #expect(Step.lift.advanced(afterAction: false, actionsThisOpening: count, ended: false) == .lift)
            for afterAction in [false, true] {
                #expect(Step.recover.advanced(afterAction: afterAction, actionsThisOpening: count, ended: false)
                    == .recover)
                #expect(Step.done.advanced(afterAction: afterAction, actionsThisOpening: count, ended: false) == .done)
                for step in Step.allCases {
                    #expect(step.advanced(afterAction: afterAction, actionsThisOpening: count, ended: true) == .done)
                }
            }
        }
    }

    @Test func seededFlagWalksNeverMoveBack() {
        let order: [Step] = [.cleave, .lift, .recover, .done]
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var reachedDone: Int = 0
        var reachedRecover: Int = 0
        for _ in 0..<500 {
            var step: Step = .cleave
            var count: Int = 0
            for _ in 0..<12 {
                let afterAction: Bool = random.int(0...1) == 1
                if afterAction { count += 1 }
                let ended: Bool = random.int(0...7) == 0
                let next: Step = step.advanced(afterAction: afterAction, actionsThisOpening: count, ended: ended)
                let before: Int = order.firstIndex(of: step) ?? -1
                let after: Int = order.firstIndex(of: next) ?? -1
                #expect(after >= before)
                #expect(after <= before + 1 || next == .done)
                if step == .cleave && next == .lift { #expect(afterAction) }
                if step == .lift && next == .recover { #expect(afterAction && count >= 2) }
                if next == .recover { reachedRecover += 1 }
                step = next
            }
            if step == .done { reachedDone += 1 }
        }
        #expect(reachedDone > 0 && reachedRecover > 0)
    }

    @Test func tutorialLevelsWitnessPlaysWalkTheSteps() throws {
        for number in 1...3 {
            let opening: Opening = try Self.opening(number)
            #expect(opening.play.level.tutorial)
            var fresh: Play = Play(level: opening.play.level)
            try fresh.handle(.begin)
            #expect(fresh.stage == .tutorial)
            var play: Play = opening.play
            #expect(play.stage == .playing)
            #expect(opening.actions == Self.expectedWitness(number))
            #expect(opening.certified == 2)
            var step: Step = Step.initial(level: number)
            #expect(step == .cleave)
            var visited: [Step] = [step]
            for action in opening.actions {
                step = try Self.step(step, applying: action, to: &play)
                #expect(play.stage == .playing)
                if visited.last != step { visited.append(step) }
                // A select never moves the step.
                if case .select = action { #expect(step == .cleave) }
            }
            #expect(step == .recover)
            step = try Self.step(step, applying: .commit, to: &play)
            visited.append(step)
            #expect(play.stage == .won)
            #expect(visited == [.cleave, .lift, .recover, .done])
            #expect(Progress.actionsSpent(play) == opening.certified)
            let stars: Int = Progress.stars(actionsSpent: Progress.actionsSpent(play), certified: opening.certified)
            #expect(stars == 3)
        }
    }

    @Test func detourReachesRecoverAndUndoRedoNeverMoveBack() throws {
        for number in 1...3 {
            let opening: Opening = try Self.opening(number)
            let script: [Action]? = Self.detour(opening)
            #expect(script != nil)
            guard let script else { continue }
            var play: Play = opening.play
            var step: Step = .cleave
            var counted: Int = 0
            for action in script {
                step = try Self.step(step, applying: action, to: &play)
                if Step.advances(action) { counted += 1 }
                let expected: Step = counted == 1 ? .lift : (counted >= 2 ? .recover : .cleave)
                #expect(step == expected)
                // An undo and a redo after each action never move the step back.
                try play.undo()
                step = Self.stepAfterHistory(step, play)
                #expect(step == expected)
                try play.redo()
                step = Self.stepAfterHistory(step, play)
                #expect(step == expected)
            }
            // Undo and redo records count nothing; the undone records stay counted; the unlift counts nothing.
            #expect(Progress.actionsSpent(play) == opening.certified + 1)
            step = try Self.step(step, applying: .commit, to: &play)
            #expect(play.stage == .won && step == .done)
            let stars: Int = Progress.stars(actionsSpent: Progress.actionsSpent(play), certified: opening.certified)
            #expect(stars == 2)
        }
    }

    @Test func selectRotateUnsplitUnliftNeverMoveTheStep() throws {
        for number in 1...3 {
            let opening: Opening = try Self.opening(number)
            var play: Play = opening.play
            var step: Step = .cleave
            // A select of another plane and a rotate (when the level has two directions) keep `cleave`.
            for plane in play.level.planes where plane != play.selected {
                step = try Self.step(step, applying: .select(plane), to: &play)
                #expect(step == .cleave)
                break
            }
            var rotated: Play = play
            var rotateAccepted: Bool = true
            do { try rotated.apply(.rotate, expecting: rotated.fingerprint) } catch { rotateAccepted = false }
            if rotateAccepted {
                step = try Self.step(step, applying: .rotate, to: &play)
                #expect(step == .cleave)
            }
            #expect(Progress.actionsSpent(play) == 0)
            // The witness's selects and its first split or lift; the opening's selection may differ now, so a select
            // of the witness plane goes before a split.
            var first: Action? = nil
            for action in opening.actions where Step.advances(action) {
                first = action
                break
            }
            guard let first else {
                Issue.record("level \(number) witness has no split or lift")
                continue
            }
            let plane: CrystalQuarryPlane = Self.witnessPlane(opening.actions) ?? opening.play.selected
            if case .split = first, plane != play.selected {
                step = try Self.step(step, applying: .select(plane), to: &play)
                #expect(step == .cleave)
            }
            step = try Self.step(step, applying: first, to: &play)
            #expect(step == .lift)
            // Its reversal (unsplit or unlift) keeps `lift`; the split or lift stays counted.
            let back: Action
            switch first {
            case .lift(let cell): back = .unlift(cell)
            default: back = .unsplit
            }
            step = try Self.step(step, applying: back, to: &play)
            #expect(step == .lift && Progress.actionsSpent(play) == 1)
            try play.undo()
            step = Self.stepAfterHistory(step, play)
            #expect(step == .lift)
            try play.redo()
            step = Self.stepAfterHistory(step, play)
            #expect(step == .lift)
            // Applying it again is the second accepted split or lift of the opening.
            step = try Self.step(step, applying: first, to: &play)
            #expect(step == .recover)
            #expect(Progress.actionsSpent(play) == 2 && play.actionsSpent == 2)
            step = try Self.step(step, applying: back, to: &play)
            #expect(step == .recover)
        }
    }

    /// The plane of the witness's first select, or nil for a witness without a select (it splits along the opening's
    /// selected plane, the level's first).
    static func witnessPlane(_ actions: [Action]) -> CrystalQuarryPlane? {
        for action in actions {
            if case .select(let plane) = action { return plane }
        }
        return nil
    }

    @Test func failedCommitEndsTheTutorialAndRedoOfAFailureEndsIt() throws {
        for number in 1...3 {
            let opening: Opening = try Self.opening(number)
            var play: Play = opening.play
            // A level never starts won (its targets are buried), so committing at once fails it.
            var step: Step = try Self.step(.cleave, applying: .commit, to: &play)
            #expect(play.stage == .failed)
            #expect(play.failure != nil)
            #expect(step == .done)
            // An undo lands before the end: a tutorial at `recover` stays there.
            try play.undo()
            step = Self.stepAfterHistory(.recover, play)
            #expect(play.stage == .playing && step == .recover)
            // A redo that commits again to the failure ends it.
            try play.redo()
            step = Self.stepAfterHistory(step, play)
            #expect(play.stage == .failed && step == .done)
            #expect(Progress.actionsSpent(play) == 0)
        }
    }

    // MARK: Stars and actions

    @Test func starThresholds() {
        for certified in 1...5 {
            for spent in 1...24 {
                let expected: Int = spent <= certified ? 3 : (spent <= certified + 2 ? 2 : 1)
                #expect(Progress.stars(actionsSpent: spent, certified: certified) == expected)
            }
            #expect(Progress.stars(actionsSpent: certified, certified: certified) == 3)
            #expect(Progress.stars(actionsSpent: certified + 1, certified: certified) == 2)
            #expect(Progress.stars(actionsSpent: certified + 2, certified: certified) == 2)
            #expect(Progress.stars(actionsSpent: certified + 3, certified: certified) == 1)
        }
    }

    @Test func actionsSpentCountsUndoneRecords() throws {
        let opening: Opening = try Self.opening(2)
        var play: Play = opening.play
        #expect(Progress.actionsSpent(play) == 0)
        // Records of begin and dismissTutorial count nothing.
        #expect(play.records.count == 2)
        try play.apply(opening.actions[0], expecting: play.fingerprint)
        try play.undo()
        try play.apply(opening.actions[0], expecting: play.fingerprint)
        #expect(play.actionsSpent == 1)
        #expect(Progress.actionsSpent(play) == 2)
        try play.apply(opening.actions[1], expecting: play.fingerprint)
        try play.apply(.commit, expecting: play.fingerprint)
        #expect(play.stage == .won)
        try play.handle(.showResult)
        #expect(Progress.actionsSpent(play) == 3)
        #expect(Progress.stars(actionsSpent: 3, certified: opening.certified) == 2)
    }

    @Test func refusedActionsCountNothing() throws {
        let opening: Opening = try Self.opening(1)
        var play: Play = opening.play
        try play.apply(opening.actions[0], expecting: play.fingerprint)
        let before: Int = Progress.actionsSpent(play)
        #expect(before == 1)
        // A repeated split and a lift off the lattice are refused and record nothing.
        #expect(throws: CrystalQuarryError.self) {
            var copy: Play = play
            try copy.apply(opening.actions[0], expecting: copy.fingerprint)
        }
        #expect(throws: CrystalQuarryError.self) {
            var copy: Play = play
            try copy.apply(.lift(Cell(column: -1, row: -1)), expecting: copy.fingerprint)
        }
        #expect(Progress.actionsSpent(play) == before)
    }

    @Test func certifiedSplitAndLiftCountsOfTheCatalog() throws {
        // The tutorial levels and the first and last level of every band (the catalog tests cover every level).
        let numbers: [Int] = [1, 2, 3, 20, 21, 40, 41, 60, 61, 80, 81, 100]
        for number in numbers {
            let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: number)
            let expected: Int = Self.certifiedByBand[Progress.band(of: number) - 1]
            #expect(generated.solution.moves.count == expected)
            var counted: Int = 0
            for action in generated.solution.actions where Step.advances(action) { counted += 1 }
            #expect(counted == expected)
            #expect(generated.solution.actions.last == .commit)
            #expect(generated.level.tutorial == (number <= 3))
            #expect(Progress.stars(actionsSpent: expected, certified: expected) == 3)
            // Two stars always fit: every budget is at least 6 above the certified count.
            #expect(generated.level.budget >= expected + 6)
        }
    }

    // MARK: Progress

    @Test func hundredLevelScript() {
        var progress: Progress = Progress()
        #expect(progress.frontier == 1 && progress.isOpen(1) && !progress.isOpen(2) && !progress.isOpen(0))
        #expect(progress.best(1) == nil && progress.stars(of: 1) == 0)
        #expect(progress.nextOpen(after: 1) == nil)
        for level in 1...100 {
            #expect(progress.isOpen(level))
            if level < 100 { #expect(!progress.isOpen(level + 1)) }
            let certified: Int = Self.certifiedByBand[Progress.band(of: level) - 1]
            let spent: Int = certified + level % 4
            let changed: Bool = Self.record(&progress, level: level, actionsSpent: spent, certified: certified)
            #expect(changed)
            #expect(progress.best(level) == spent)
            #expect(progress.stars(of: level) == Progress.stars(actionsSpent: spent, certified: certified))
            #expect(progress.frontier == min(level + 1, 100))
            #expect(progress.isValid)
        }
        #expect(progress.frontier == 100 && progress.solved.count == 100)
        // A worse or equal replay keeps the better result; a better one replaces it.
        for level in 1...100 {
            let certified: Int = Self.certifiedByBand[Progress.band(of: level) - 1]
            let spent: Int = certified + level % 4
            #expect(!Self.record(&progress, level: level, actionsSpent: spent + 1, certified: certified))
            #expect(!Self.record(&progress, level: level, actionsSpent: spent, certified: certified))
            #expect(progress.best(level) == spent)
            if spent > certified {
                #expect(Self.record(&progress, level: level, actionsSpent: certified, certified: certified))
                #expect(progress.best(level) == certified && progress.stars(of: level) == 3)
            }
        }
        #expect(progress.frontier == 100)
        #expect(progress.nextOpen(after: 100) == nil)
        #expect(!Self.record(&progress, level: 0, actionsSpent: 1, certified: 1))
        #expect(!Self.record(&progress, level: 101, actionsSpent: 1, certified: 1))
        var fresh: Progress = Progress()
        #expect(!Self.record(&fresh, level: 1, actionsSpent: 0, certified: 1))
        #expect(fresh == Progress())
        #expect(Progress.band(of: 1) == 1 && Progress.band(of: 20) == 1 && Progress.band(of: 21) == 2)
        #expect(Progress.band(of: 100) == 5 && Progress.band(of: 0) == 1 && Progress.band(of: 200) == 5)
        #expect(Progress.bands == 1...5 && Progress.levelsPerBand == 20 && Progress.levelCount == 100)
    }

    @Test func modesRecordAndOpen() {
        var progress: Progress = Progress()
        // Practice never awards and never opens.
        for level in 1...100 {
            #expect(!Self.record(&progress, level: level, actionsSpent: 1, certified: 1, mode: .practice))
        }
        #expect(progress.solved.isEmpty && progress.frontier == 1)
        // Daily records the level's result but opens nothing, even a level still locked in the campaign.
        #expect(Self.record(&progress, level: 50, actionsSpent: 5, certified: 3, mode: .daily(level: 50)))
        #expect(progress.best(50) == 5 && progress.stars(of: 50) == 2 && progress.frontier == 1)
        #expect(!progress.isOpen(50) && !progress.isOpen(51))
        #expect(Self.record(&progress, level: 50, actionsSpent: 3, certified: 3, mode: .daily(level: 50)))
        #expect(progress.best(50) == 3 && progress.stars(of: 50) == 3 && progress.frontier == 1)
        #expect(Self.record(&progress, level: 1, actionsSpent: 3, certified: 2, mode: .campaign))
        #expect(progress.frontier == 2 && progress.nextOpen(after: 1) == 2)
        progress.open(through: 7)
        #expect(progress.frontier == 7)
        progress.open(through: 3)
        #expect(progress.frontier == 7)
        progress.open(through: 500)
        #expect(progress.frontier == 100)
        progress.open(through: -4)
        #expect(progress.frontier == 100)
        #expect(Mode.practiceBudget == 24 && Mode.practiceBudget == CrystalQuarryLevel.budgets.upperBound)
        #expect(Mode.practice.budget(base: 9) == 24 && Mode.campaign.budget(base: 9) == 9)
        #expect(Mode.daily(level: 3).budget(base: 11) == 11)
        #expect(Mode.campaign.awardsStars && Mode.daily(level: 1).awardsStars && !Mode.practice.awardsStars)
        #expect(Mode.campaign.opensLevels && !Mode.daily(level: 1).opensLevels && !Mode.practice.opensLevels)
        #expect(Mode.campaign.isValid && Mode.practice.isValid && Mode.daily(level: 100).isValid)
        #expect(!Mode.daily(level: 0).isValid && !Mode.daily(level: 101).isValid)
    }

    // MARK: Daily level

    @Test func dailyLevelOverElevenYears() {
        let monthDays: [Int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        var days: Int = 0
        var counts: [Int] = [Int](repeating: 0, count: 101)
        for year in 2026...2036 {
            let leap: Bool = year % 4 == 0
            for month in 1...12 {
                let length: Int = month == 2 && leap ? 29 : monthDays[month - 1]
                #expect(Progress.daysIn(month: month, year: year) == length)
                for day in 1...length {
                    let level: Int? = Progress.dailyLevel(year: year, month: month, day: day)
                    #expect(level != nil)
                    let value: Int = level ?? 0
                    #expect(value >= 1 && value <= 100)
                    #expect(Progress.dailyLevel(year: year, month: month, day: day) == level)
                    #expect(Progress.daysFromEpoch(year: year, month: month, day: day) == days)
                    #expect(value == (days * 3) % 100 + 1)
                    counts[min(max(value, 0), 100)] += 1
                    days += 1
                }
            }
        }
        #expect(days == 4_018)
        for level in 1...100 { #expect(counts[level] >= 40 && counts[level] <= 41) }
        #expect(Progress.dailyMultiplier == 3)
    }

    @Test func dailyKnownValuesOfClarificationQ4() {
        // Computed independently (Python `datetime.date` differences from 2026-01-01, × 3 mod 100 + 1).
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: 1) == 1)
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: 2) == 4)
        #expect(Progress.dailyLevel(year: 2026, month: 11, day: 29) == 97)
        #expect(Progress.dailyLevel(year: 2027, month: 1, day: 1) == 96)
        #expect(Progress.dailyLevel(year: 2025, month: 12, day: 31) == 98)
        #expect(Progress.dailyLevel(year: 2028, month: 2, day: 29) == 68)
        #expect(Progress.dailyLevel(year: 2036, month: 12, day: 31) == 52)
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: 5) == 13)
        #expect(Progress.dailyLevel(year: 2026, month: 2, day: 1) == 94)
        #expect(Progress.daysFromEpoch(year: 2026, month: 11, day: 29) == 332)
        #expect(Progress.daysFromEpoch(year: 2028, month: 2, day: 29) == 789)
        #expect(Progress.daysFromEpoch(year: 2036, month: 12, day: 31) == 4_017)
    }

    @Test func hundredConsecutiveDaysVisitEveryLevelOnce() {
        let startYears: [Int] = [2026, 2026, 2028, 2031, 2036]
        let startMonths: [Int] = [1, 11, 2, 12, 10]
        let startDays: [Int] = [1, 29, 10, 1, 1]
        for index in 0..<startYears.count {
            var year: Int = startYears[index]
            var month: Int = startMonths[index]
            var day: Int = startDays[index]
            var seen: Set<Int> = []
            for _ in 0..<100 {
                seen.insert(Progress.dailyLevel(year: year, month: month, day: day) ?? 0)
                day += 1
                if day > Progress.daysIn(month: month, year: year) {
                    day = 1
                    month += 1
                    if month > 12 {
                        month = 1
                        year += 1
                    }
                }
            }
            #expect(seen.count == 100 && !seen.contains(0))
        }
    }

    @Test func negativeDayCountsWrap() {
        #expect(Progress.daysFromEpoch(year: 2025, month: 12, day: 31) == -1)
        #expect(Progress.dailyLevel(year: 2025, month: 12, day: 31) == 98)
        #expect(Progress.daysFromEpoch(year: 2025, month: 1, day: 1) == -365)
        #expect(Progress.dailyLevel(year: 2025, month: 1, day: 1) == 6)
        #expect(Progress.daysFromEpoch(year: 2000, month: 2, day: 29) == -9_438)
        #expect(Progress.dailyLevel(year: 2000, month: 2, day: 29) == 87)
        #expect(Progress.daysFromEpoch(year: 1, month: 1, day: 1) == -739_616)
        #expect(Progress.dailyLevel(year: 1, month: 1, day: 1) == 53)
        #expect(Progress.dailyLevel(year: 9999, month: 12, day: 31) == 27)
        for year in [1, 1600, 1900, 2000, 2024] {
            for month in [1, 2, 7, 12] {
                let level: Int = Progress.dailyLevel(year: year, month: month, day: 28) ?? 0
                let days: Int = Progress.daysFromEpoch(year: year, month: month, day: 28) ?? 0
                #expect(days < 0)
                #expect(level >= 1 && level <= 100)
                #expect(level == ((days * 3) % 100 + 100) % 100 + 1)
            }
        }
    }

    @Test func impossibleDaysAreNilAndLeapYears() {
        #expect(Progress.dailyLevel(year: 2027, month: 2, day: 29) == nil)
        #expect(Progress.dailyLevel(year: 2026, month: 13, day: 1) == nil)
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: 0) == nil)
        #expect(Progress.dailyLevel(year: 0, month: 1, day: 1) == nil)
        #expect(Progress.dailyLevel(year: 10_000, month: 1, day: 1) == nil)
        #expect(Progress.dailyLevel(year: 2026, month: 2, day: 30) == nil)
        #expect(Progress.dailyLevel(year: 2026, month: 2, day: 29) == nil)
        #expect(Progress.dailyLevel(year: 2024, month: 4, day: 31) == nil)
        #expect(Progress.dailyLevel(year: 2026, month: 0, day: 1) == nil)
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: 32) == nil)
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: -1) == nil)
        #expect(Progress.dailyLevel(year: 2100, month: 2, day: 29) == nil)
        #expect(Progress.dailyLevel(year: -1, month: 1, day: 1) == nil)
        #expect(Progress.dailyLevel(year: 2026, month: 11, day: 31) == nil)
        #expect(Progress.daysFromEpoch(year: 2027, month: 2, day: 29) == nil)
        #expect(Progress.dailyLevel(year: 2028, month: 2, day: 29) != nil)
        #expect(Progress.dailyLevel(year: 2000, month: 2, day: 29) != nil)
        #expect(Progress.dailyLevel(year: 2024, month: 2, day: 29) != nil)
        #expect(Progress.daysIn(month: 2, year: 2028) == 29 && Progress.daysIn(month: 2, year: 2026) == 28)
        #expect(Progress.daysIn(month: 2, year: 2000) == 29 && Progress.daysIn(month: 2, year: 1900) == 28)
        #expect(Progress.daysIn(month: 11, year: 2026) == 30 && Progress.daysIn(month: 12, year: 2026) == 31)
    }

    // MARK: Codable and validation

    @Test func codableRoundTrips() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder: JSONDecoder = JSONDecoder()
        var progress: Progress = Progress()
        progress.record(level: 3, actionsSpent: 6, certified: 2, opens: false)
        progress.record(level: 1, actionsSpent: 2, certified: 2)
        progress.open(through: 4)
        let data: Data = try progress.encoded()
        let decoded: Progress = try decoder.decode(Progress.self, from: data)
        #expect(decoded == progress)
        #expect(decoded.isValid)
        #expect(try decoded.encoded() == data)
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text == "{\"frontier\":4,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3},"
            + "{\"actionsSpent\":6,\"level\":3,\"stars\":1}]}")
        let empty: Progress = try decoder.decode(Progress.self, from: try Progress().encoded())
        #expect(empty == Progress())
        #expect(String(decoding: try Progress().encoded(), as: UTF8.self) == "{\"frontier\":1,\"solved\":[]}")

        let modes: [Mode] = [.campaign, .practice, .daily(level: 1), .daily(level: 97), .daily(level: 100)]
        for mode in modes {
            let modeData: Data = try encoder.encode(mode)
            #expect(try decoder.decode(Mode.self, from: modeData) == mode)
        }
        #expect(String(decoding: try encoder.encode(Mode.daily(level: 97)), as: UTF8.self)
            == "{\"level\":97,\"mode\":\"daily\"}")
        #expect(String(decoding: try encoder.encode(Mode.campaign), as: UTF8.self) == "{\"mode\":\"campaign\"}")
        #expect(String(decoding: try encoder.encode(Mode.practice), as: UTF8.self) == "{\"mode\":\"practice\"}")
        for step in Step.allCases {
            let stepData: Data = try encoder.encode(step)
            #expect(try decoder.decode(Step.self, from: stepData) == step)
            #expect(String(decoding: stepData, as: UTF8.self) == "\"\(step.rawValue)\"")
        }
    }

    @Test func invalidEncodingsAreRefused() {
        let decoder: JSONDecoder = JSONDecoder()
        let badProgress: [String] = [
            "{\"frontier\":0,\"solved\":[]}",
            "{\"frontier\":101,\"solved\":[]}",
            "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":0,\"stars\":3}]}",
            "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":101,\"stars\":3}]}",
            "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":4}]}",
            "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":0}]}",
            "{\"frontier\":2,\"solved\":[{\"actionsSpent\":0,\"level\":1,\"stars\":3}]}",
            "{\"frontier\":2,\"solved\":[{\"actionsSpent\":-1,\"level\":1,\"stars\":3}]}",
            "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3},"
                + "{\"actionsSpent\":2,\"level\":1,\"stars\":3}]}",
            "{\"frontier\":2}",
            "{\"solved\":[]}"
        ]
        for text in badProgress {
            #expect(throws: (any Error).self) { try decoder.decode(Progress.self, from: Data(text.utf8)) }
        }
        let badModes: [String] = [
            "{\"mode\":\"replay\"}",
            "{\"mode\":\"replay\",\"level\":0}",
            "{\"mode\":\"replay\",\"level\":101}",
            "{\"mode\":\"tutorial\",\"level\":1}",
            "{\"mode\":\"daily\"}",
            "{\"mode\":\"daily\",\"level\":0}",
            "{\"mode\":\"daily\",\"level\":101}",
            "{\"level\":1}"
        ]
        for text in badModes {
            #expect(throws: (any Error).self) { try decoder.decode(Mode.self, from: Data(text.utf8)) }
        }
        #expect(throws: (any Error).self) { try decoder.decode(Step.self, from: Data("\"shape\"".utf8)) }
    }

    // MARK: Traced results (feature 537)

    /// The seed of the seeded traced records (feature 537).
    static let traceSeed: UInt64 = 5_370

    /// A short trace for the progress tests (the kernel is not consulted here): `count` lifts on row `row`, then the
    /// commit.
    static func trace(_ count: Int, row: Int = 0) -> [Action] {
        var actions: [Action] = []
        for index in 0..<count { actions.append(.lift(Cell(column: index, row: row))) }
        actions.append(.commit)
        return actions
    }

    @Test func tracedRecordsAreVerifiedAndTiesKeepTheEarlierTrace() {
        var progress: Progress = Progress()
        let first: [Action] = Self.trace(3)
        let r1: Bool = progress.record(level: 5, actionsSpent: 5, certified: 3, trace: first)
        #expect(r1)
        #expect(progress.solved[5] == Progress.Result(actionsSpent: 5, stars: 2, trace: first, verified: true))
        #expect(progress.frontier == 6)
        // A tie keeps the earlier trace; a worse result keeps it too.
        let r2: Bool = progress.record(level: 5, actionsSpent: 5, certified: 3, trace: Self.trace(3, row: 2))
        #expect(!r2)
        let r3: Bool = progress.record(level: 5, actionsSpent: 6, certified: 3, trace: Self.trace(2))
        #expect(!r3)
        #expect(progress.solved[5]?.trace == first)
        // Fewer actions replace it, trace and all.
        let better: [Action] = Self.trace(2, row: 4)
        let r4: Bool = progress.record(level: 5, actionsSpent: 3, certified: 3, trace: better)
        #expect(r4)
        #expect(progress.solved[5] == Progress.Result(actionsSpent: 3, stars: 3, trace: better, verified: true))
        // An untraced record never replaces a traced one on a tie and is unverified when it is first.
        let r5: Bool = progress.record(level: 5, actionsSpent: 3, certified: 3, mode: .campaign)
        #expect(!r5)
        #expect(progress.solved[5]?.verified == true)
        let r6: Bool = progress.record(level: 9, actionsSpent: 4, certified: 3, mode: .campaign)
        #expect(r6)
        #expect(progress.solved[9] == Progress.Result(actionsSpent: 4, stars: 2))
        #expect(progress.solved[9]?.verified == false && progress.solved[9]?.trace == [])
        // Practice and replay record nothing; daily records without opening.
        let r7: Bool = progress.record(level: 40, actionsSpent: 1, certified: 1, mode: .practice, trace: Self.trace(1))
        #expect(!r7)
        let r8: Bool = progress.record(level: 40, actionsSpent: 1, certified: 1,
                                       mode: .replay(level: 40), trace: Self.trace(1))
        #expect(!r8)
        let r9: Bool = progress.record(level: 40, actionsSpent: 1, certified: 1, mode: .replay(level: 40))
        #expect(!r9)
        #expect(progress.solved[40] == nil && progress.frontier == 10)
        let r10: Bool = progress.record(level: 40, actionsSpent: 1, certified: 1,
                                        mode: .daily(level: 40), trace: Self.trace(1))
        #expect(r10)
        #expect(progress.solved[40]?.verified == true && progress.frontier == 10)
        // Levels outside 1 … 100 and actions spent below 1 are ignored.
        let r11: Bool = progress.record(level: 0, actionsSpent: 1, certified: 1, trace: Self.trace(1))
        #expect(!r11)
        let r12: Bool = progress.record(level: 101, actionsSpent: 1, certified: 1, trace: Self.trace(1))
        #expect(!r12)
        let r13: Bool = progress.record(level: 3, actionsSpent: 0, certified: 1, trace: Self.trace(0))
        #expect(!r13)
        #expect(progress.solved[3] == nil)
    }

    @Test func dropKeepsTheFrontier() {
        var progress: Progress = Progress()
        for level in 1...10 { progress.record(level: level, actionsSpent: 2, certified: 2, trace: Self.trace(2)) }
        #expect(progress.frontier == 11 && progress.solved.count == 10)
        progress.drop(level: 4)
        progress.drop(level: 10)
        progress.drop(level: 77)
        #expect(progress.solved.count == 8 && progress.solved[4] == nil && progress.solved[10] == nil)
        #expect(progress.frontier == 11 && progress.isOpen(11) && progress.isValid)
    }

    @Test func schemaTwoEncodingsDecodeUnverifiedAndTracesRoundTrip() throws {
        let decoder: JSONDecoder = JSONDecoder()
        let schemaTwo: String = "{\"frontier\":4,\"solved\":[{\"actionsSpent\":1,\"level\":1,\"stars\":3},"
            + "{\"actionsSpent\":4,\"level\":3,\"stars\":1}]}"
        let old: Progress = try decoder.decode(Progress.self, from: Data(schemaTwo.utf8))
        #expect(old.solved[1] == Progress.Result(actionsSpent: 1, stars: 3, trace: [], verified: false))
        #expect(old.solved[3] == Progress.Result(actionsSpent: 4, stars: 1, trace: [], verified: false))
        // An untraced, unverified result keeps the schema 2 encoding exactly.
        #expect(String(decoding: try old.encoded(), as: UTF8.self) == schemaTwo)
        var traced: Progress = old
        let plane: CrystalQuarryPlane = CrystalQuarryPlane(direction: .rising, offset: 3)
        let cell: Cell = Cell(column: 2, row: 1)
        let actions: [Action] = [.select(plane), .rotate, .split(cell), .unsplit, .split(Cell(column: 0, row: 0)),
                                 .lift(cell), .unlift(cell), .lift(Cell(column: 1, row: 2)), .commit]
        traced.record(level: 2, actionsSpent: 6, certified: 4, trace: actions)
        let data: Data = try traced.encoded()
        let decoded: Progress = try decoder.decode(Progress.self, from: data)
        #expect(decoded == traced && decoded.solved[2]?.trace == actions && decoded.solved[2]?.verified == true)
        #expect(decoded.solved[2]?.stars == 2)
        #expect(try decoded.encoded() == data)
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.contains("\"level\":2,\"stars\":2,\"trace\":[") && text.contains("\"verified\":true}"))
        #expect(text.contains("{\"commit\":{}}") && !text.contains("\"verified\":false"))
        // Explicit empty trace and false flag decode as untraced and re-encode without them.
        let explicit: String = "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3,"
            + "\"trace\":[],\"verified\":false}]}"
        let plain: Progress = try decoder.decode(Progress.self, from: Data(explicit.utf8))
        #expect(plain.solved[1] == Progress.Result(actionsSpent: 2, stars: 3))
        #expect(String(decoding: try plain.encoded(), as: UTF8.self)
            == "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3}]}")
        // A claimed-verified empty trace survives decoding (reconciliation drops it) and round-trips.
        let claimed: String = "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3,"
            + "\"verified\":true}]}"
        let claim: Progress = try decoder.decode(Progress.self, from: Data(claimed.utf8))
        #expect(claim.solved[1]?.verified == true && claim.solved[1]?.trace == [])
        #expect(String(decoding: try claim.encoded(), as: UTF8.self) == claimed)
        // A damaged trace is refused.
        let damaged: String = "{\"frontier\":2,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3,"
            + "\"trace\":[{\"grow\":{}}]}]}"
        #expect(throws: (any Error).self) { try decoder.decode(Progress.self, from: Data(damaged.utf8)) }
        // The result type's own coding follows the same rules.
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let result: Progress.Result = Progress.Result(actionsSpent: 3, stars: 2, trace: actions, verified: true)
        #expect(try decoder.decode(Progress.Result.self, from: try encoder.encode(result)) == result)
        #expect(String(decoding: try encoder.encode(Progress.Result(actionsSpent: 3, stars: 2)), as: UTF8.self)
            == "{\"actionsSpent\":3,\"stars\":2}")
        #expect(try decoder.decode(Progress.Result.self, from: Data("{\"actionsSpent\":3,\"stars\":2}".utf8))
            == Progress.Result(actionsSpent: 3, stars: 2, trace: [], verified: false))
    }

    @Test func replayModeAwardsAndOpensNothing() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder: JSONDecoder = JSONDecoder()
        #expect(!Mode.replay(level: 1).awardsStars && !Mode.replay(level: 1).opensLevels)
        #expect(Mode.replay(level: 8).budget(base: 13) == 13)
        #expect(Mode.replay(level: 1).isValid && Mode.replay(level: 100).isValid)
        #expect(!Mode.replay(level: 0).isValid && !Mode.replay(level: 101).isValid)
        #expect(String(decoding: try encoder.encode(Mode.replay(level: 42)), as: UTF8.self)
            == "{\"level\":42,\"mode\":\"replay\"}")
        let modes: [Mode] = [.replay(level: 1), .replay(level: 42), .replay(level: 100)]
        for mode in modes {
            let modeData: Data = try encoder.encode(mode)
            #expect(try decoder.decode(Mode.self, from: modeData) == mode)
        }
        #expect(try decoder.decode(Mode.self, from: Data("{\"mode\":\"replay\",\"level\":1}".utf8))
            == Mode.replay(level: 1))
        #expect(Mode.replay(level: 42) != Mode.daily(level: 42))
    }

    @Test func seededTracedRecordsKeepTheBestAndRoundTrip() throws {
        var random: SeededRandom = SeededRandom(seed: Self.traceSeed)
        var progress: Progress = Progress()
        var best: [Int: Int] = [:]
        var bestTrace: [Int: [Action]] = [:]
        for _ in 0..<300 {
            let level: Int = random.int(1...100)
            let spent: Int = random.int(1...12)
            let traced: Bool = random.int(0...2) > 0
            let actions: [Action] = Self.trace(random.int(0...5), row: random.int(0...6))
            let changed: Bool
            if traced {
                changed = progress.record(level: level, actionsSpent: spent, certified: 3, trace: actions)
            } else {
                changed = progress.record(level: level, actionsSpent: spent, certified: 3, mode: .campaign)
            }
            var improves: Bool = true
            if let stored = best[level] { improves = spent < stored }
            #expect(changed == improves)
            if improves {
                best[level] = spent
                bestTrace[level] = traced ? actions : []
            }
        }
        for (level, spent) in best {
            #expect(progress.best(level) == spent && progress.solved[level]?.trace == bestTrace[level])
            #expect(progress.solved[level]?.verified == !(bestTrace[level] ?? []).isEmpty)
        }
        let decoded: Progress = try JSONDecoder().decode(Progress.self, from: try progress.encoded())
        #expect(decoded == progress && decoded.isValid)
    }

    @Test func validationHelpers() {
        #expect(Progress.isValid(level: 1) && Progress.isValid(level: 100))
        #expect(!Progress.isValid(level: 0) && !Progress.isValid(level: 101))
        #expect(Progress.isValidResult(actionsSpent: 1, stars: 1) && Progress.isValidResult(actionsSpent: 24, stars: 3))
        #expect(!Progress.isValidResult(actionsSpent: 0, stars: 3))
        #expect(!Progress.isValidResult(actionsSpent: 1, stars: 0))
        #expect(!Progress.isValidResult(actionsSpent: 1, stars: 4))
        #expect(Progress.Result(actionsSpent: 3, stars: 2).isValid)
        #expect(!Progress.Result(actionsSpent: 0, stars: 2).isValid)
        #expect(Progress().isValid)
        #expect(Progress.levels == 1...100 && Progress.starRange == 1...3)
        #expect(Progress.dailyEpochYear == 2026 && Progress.dailyYears == 1...9999)
    }
}
