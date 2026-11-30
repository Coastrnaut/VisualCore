// StarlightSurveyorsProgressTests — feature 545 (R02-G25-05) T-R02G2505-003 (FR-R02G2505-001, 004, 005, 006, 007, 009;
// SC-R02G2505-001, 004; clarifications Q2, Q4, Q5). The tutorial steps on levels 1 … 3 by scripted plays following
// their certified witnesses (`StarlightSurveyorsExperienceCore.generated(number:)`: level 1 turn x +1, turn z −1, zoom
// −1, lock; level 2 turn y +1, turn z −1, lock, zoom −1, lock; level 3 turn y −1 three times, lock; then the commit)
// applied to the opening play through the real kernel (aim → lock → commit → done on the winning commit); an undo and
// a redo after every witness action never moving a step; an unlock never moving a step; a first lock going from `aim`
// straight to `commit`; a failed commit ending the tutorial and a redo that commits again ending it; 500 seeded
// (SeededRandom seed 2_545) step walks that never move back; dismissal at `done` and off the tutorial levels a no-op;
// the star edges; the turns and zooms spent, undone records included, locks never; the certified lengths (3, 4, 5, 6,
// 7 by band, locks excluded) at every band's edges; a 100-level progress script (frontier, best results, a worse replay
// not replacing a better one, daily and practice rules); every calendar day 2026-01-01 … 2036-12-31 mapping into
// 1 … 100 against an independent day count, every 100 consecutive days visiting each level once; the known values of
// clarification Q4 (computed outside the code under test with Python `datetime.date` differences); negative day
// counts wrapped; impossible days nil, leap years included; Codable round trips with the stable JSON shape and the
// refused encodings. Modelled on feature 535's CrystalQuarryProgressTests. Test data uses explicit types and plain
// loops (CI type-check rule); each test well under 10 s, no wall-clock assertion. Dates are inputs.
// Feature 547 (R02-G25-07) T-R02G2507-002 (agent B) (FR-R02G2507-003, 004; clarifications Q1 … Q3; research R13):
// traced records (verified, the trace stored as given; a better win replaces, a tie keeps the earlier trace, a worse
// one keeps the stored result; practice and replay record nothing; daily records and opens nothing), `drop(level:)`
// keeping the frontier, the replay mode's Codable form `{"level": n, "mode": "replay"}` and validity (1 … 100, no
// stars, no unlocks, the campaign budget), Codable with traces (the trace only when not empty, verified only when
// true, an unknown action refused) and schema-2 entries decoding unchanged (empty trace, unverified, the same bytes).
import Foundation
import Testing
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

@Suite struct StarlightSurveyorsProgressTests {
    typealias Step = StarlightSurveyorsTutorialStep
    typealias Progress = StarlightSurveyorsProgress
    typealias Mode = StarlightSurveyorsMode
    typealias Play = StarlightSurveyorsPlay
    typealias Action = StarlightSurveyorsAction
    typealias Move = StarlightSurveyorsMove
    typealias Opening = (play: Play, actions: [Action], certified: Int)

    /// The seed of the seeded step walks.
    static let seed: UInt64 = 2_545

    /// The certified length (turns and zooms) of each band (clarification Q4).
    static let certifiedByBand: [Int] = [3, 4, 5, 6, 7]

    /// Whether `play` has ended (the commit won or failed).
    static func ended(_ play: Play) -> Bool { play.stage == .won || play.stage == .failed }

    /// The step after `action` was applied to `play` (which it mutates): an accepted turn, zoom or lock, the lock
    /// records of the opening so far and the play's real end.
    static func step(_ step: Step, applying action: Action, to play: inout Play) throws -> Step {
        try play.apply(action, expecting: play.fingerprint)
        return step.advanced(afterAction: Step.advances(action), locksThisOpening: Step.locksThisOpening(play),
                             ended: ended(play))
    }

    /// The step after an undo or a redo: no accepted turn, zoom or lock and the play's real end.
    static func stepAfterHistory(_ step: Step, _ play: Play) -> Step {
        step.advanced(afterAction: false, locksThisOpening: Step.locksThisOpening(play), ended: ended(play))
    }

    /// The play action of a puzzle move.
    static func action(_ move: Move) -> Action {
        switch move {
        case .turn(let axis, let step): return .turn(axis, step)
        case .zoom(let step): return .zoom(step)
        case .lock: return .lock
        }
    }

    /// The opening play of level `number` (begun, its kernel tutorial dismissed, stage `playing`), its certified
    /// witness's moves as play actions (no commit) and the certified length.
    static func opening(_ number: Int) throws -> Opening {
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(number: number)
        let play: Play = try StarlightSurveyorsExperienceCore.freshPlay(of: generated.level)
        var actions: [Action] = []
        for move in generated.solution.moves { actions.append(action(move)) }
        return (play, actions, Progress.certifiedLength(generated.solution.moves))
    }

    /// The expected witness actions of levels 1 … 3 (docs/games/starlight-surveyors/levels/001 … 003).
    static func expectedWitness(_ number: Int) -> [Action] {
        switch number {
        case 1: return [.turn(.x, .up), .turn(.z, .down), .zoom(.down), .lock]
        case 2: return [.turn(.y, .up), .turn(.z, .down), .lock, .zoom(.down), .lock]
        default: return [.turn(.y, .down), .turn(.y, .down), .turn(.y, .down), .lock]
        }
    }

    /// Records a win in `progress` (outside `#expect`, which cannot mutate) and returns whether the result changed.
    static func record(_ progress: inout Progress, level: Int, actionsSpent: Int, certified: Int,
                       mode: Mode = .campaign) -> Bool {
        progress.record(level: level, actionsSpent: actionsSpent, certified: certified, mode: mode)
    }

    // MARK: Tutorial

    @Test func tutorialTextsAreClarificationQ2() {
        #expect(Step.aim.text == "Aim the observatory: turn a gimbal (Turn X, Y or Z, or drag a ring) or change the "
            + "zoom (Zoom or pinch); the preview shows where each required star lands against its lens")
        #expect(Step.lock.text == "When every required star of the checkpoint sits inside its lens, press Lock to "
            + "keep that pose; Unlock takes the last lock back — a hint shows what to do next")
        #expect(Step.commit.text == "With every checkpoint locked, press Commit. A star behind the near depth or off "
            + "the viewport, a star outside its lens, a bright star glaring through a lens or an unlocked checkpoint "
            + "fails it: undo and try another pose")
        #expect(Step.done.text.isEmpty)
        #expect(Step.aim.rawValue == "aim" && Step.lock.rawValue == "lock")
        #expect(Step.commit.rawValue == "commit" && Step.done.rawValue == "done")
        #expect(Step.tutorialLevels == 1...3)
        #expect(Step.initial(tutorial: true) == .aim && Step.initial(tutorial: false) == .done)
        for level in -1...101 {
            let expected: Step = level >= 1 && level <= 3 ? .aim : .done
            #expect(Step.initial(level: level) == expected)
        }
        for step in Step.allCases { #expect(step.dismissed() == .done) }
        // Dismissal at `done` (every level without a tutorial starts there) changes nothing.
        for level in 4...100 { #expect(Step.initial(level: level).dismissed() == Step.initial(level: level)) }
        let moving: [Action] = [.turn(.x, .up), .turn(.y, .down), .turn(.z, .up), .zoom(.down), .zoom(.up), .lock]
        for action in moving { #expect(Step.advances(action)) }
        #expect(!Step.advances(.unlock) && !Step.advances(.commit))
    }

    @Test func tutorialAdvancesInOrderNeverBack() {
        for locks in 0...4 {
            let afterLock: Step = locks >= 1 ? .commit : .lock
            #expect(Step.aim.advanced(afterAction: true, locksThisOpening: locks, ended: false) == afterLock)
            #expect(Step.aim.advanced(afterAction: false, locksThisOpening: locks, ended: false) == .aim)
            #expect(Step.lock.advanced(afterAction: true, locksThisOpening: locks, ended: false) == afterLock)
            #expect(Step.lock.advanced(afterAction: false, locksThisOpening: locks, ended: false) == .lock)
            for afterAction in [false, true] {
                #expect(Step.commit.advanced(afterAction: afterAction, locksThisOpening: locks, ended: false)
                    == .commit)
                #expect(Step.done.advanced(afterAction: afterAction, locksThisOpening: locks, ended: false) == .done)
                for step in Step.allCases {
                    #expect(step.advanced(afterAction: afterAction, locksThisOpening: locks, ended: true) == .done)
                }
            }
        }
    }

    @Test func seededStepWalksNeverMoveBack() {
        let order: [Step] = [.aim, .lock, .commit, .done]
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var reachedDone: Int = 0
        var reachedCommit: Int = 0
        var reachedLock: Int = 0
        for _ in 0..<500 {
            var step: Step = .aim
            var locks: Int = 0
            for _ in 0..<12 {
                let afterAction: Bool = random.int(0...1) == 1
                if afterAction && random.int(0...3) == 0 { locks += 1 }
                let ended: Bool = random.int(0...9) == 0
                let next: Step = step.advanced(afterAction: afterAction, locksThisOpening: locks, ended: ended)
                let before: Int = order.firstIndex(of: step) ?? -1
                let after: Int = order.firstIndex(of: next) ?? -1
                #expect(after >= before)
                if next != step && next != .done { #expect(afterAction) }
                if next == .commit && step != .commit { #expect(locks >= 1) }
                if next == .lock { reachedLock += 1 }
                if next == .commit { reachedCommit += 1 }
                step = next
            }
            if step == .done { reachedDone += 1 }
        }
        #expect(reachedDone > 0 && reachedCommit > 0 && reachedLock > 0)
    }

    @Test func tutorialLevelsWitnessPlaysWalkTheSteps() throws {
        for number in 1...3 {
            let opening: Opening = try Self.opening(number)
            #expect(opening.play.level.tutorial)
            var play: Play = opening.play
            #expect(play.stage == .playing)
            #expect(opening.actions == Self.expectedWitness(number))
            #expect(opening.certified == 3)
            var step: Step = Step.initial(level: number)
            #expect(step == .aim)
            var visited: [Step] = [step]
            for action in opening.actions {
                step = try Self.step(step, applying: action, to: &play)
                #expect(play.stage == .playing)
                if visited.last != step { visited.append(step) }
            }
            #expect(step == .commit)
            step = try Self.step(step, applying: .commit, to: &play)
            visited.append(step)
            #expect(play.stage == .won)
            #expect(visited == [.aim, .lock, .commit, .done])
            #expect(Progress.actionsSpent(play) == opening.certified)
            let stars: Int = Progress.stars(actionsSpent: Progress.actionsSpent(play), certified: opening.certified)
            #expect(stars == 3)
        }
    }

    @Test func undoAndRedoNeverMoveTheStep() throws {
        for number in 1...3 {
            let opening: Opening = try Self.opening(number)
            var play: Play = opening.play
            var step: Step = .aim
            for action in opening.actions {
                step = try Self.step(step, applying: action, to: &play)
                let expected: Step = step
                try play.undo()
                step = Self.stepAfterHistory(step, play)
                #expect(step == expected)
                try play.redo()
                step = Self.stepAfterHistory(step, play)
                #expect(step == expected)
            }
            // Undo and redo records count nothing; a redo adds no turn, zoom or lock record.
            #expect(Progress.actionsSpent(play) == opening.certified)
            #expect(step == .commit)
            step = try Self.step(step, applying: .commit, to: &play)
            #expect(play.stage == .won && step == .done)
        }
    }

    @Test func firstLockGoesStraightToCommitAndUnlockNeverMoves() throws {
        let opening: Opening = try Self.opening(1)
        var play: Play = opening.play
        var step: Step = try Self.step(.aim, applying: .lock, to: &play)
        #expect(step == .commit && Step.locksThisOpening(play) == 1)
        step = try Self.step(step, applying: .unlock, to: &play)
        #expect(step == .commit && Step.locksThisOpening(play) == 1)
        #expect(Progress.actionsSpent(play) == 0)
        // An unlock at `lock` keeps `lock`; the undone lock stays counted.
        var second: Play = opening.play
        var walk: Step = try Self.step(.aim, applying: opening.actions[0], to: &second)
        #expect(walk == .lock)
        var probe: Play = second
        try probe.apply(.lock, expecting: probe.fingerprint)
        try probe.undo()
        #expect(Step.locksThisOpening(probe) == 1)
        walk = Self.stepAfterHistory(walk, probe)
        #expect(walk == .lock)
        walk = try Self.step(walk, applying: opening.actions[1], to: &probe)
        #expect(walk == .commit)
        #expect(Step.lock.advanced(afterAction: Step.advances(.unlock), locksThisOpening: 1, ended: false) == .lock)
    }

    @Test func failedCommitEndsTheTutorialAndRedoOfAFailureEndsIt() throws {
        for number in 1...3 {
            let opening: Opening = try Self.opening(number)
            var play: Play = opening.play
            // No checkpoint is locked at the start, so committing at once fails it (unfinished).
            var step: Step = try Self.step(.aim, applying: .commit, to: &play)
            #expect(play.stage == .failed)
            #expect(play.failure != nil)
            #expect(step == .done)
            // An undo lands before the end: a tutorial at `commit` stays there.
            try play.undo()
            step = Self.stepAfterHistory(.commit, play)
            #expect(play.stage == .playing && step == .commit)
            // A redo that commits again to the failure ends it.
            try play.redo()
            step = Self.stepAfterHistory(step, play)
            #expect(play.stage == .failed && step == .done)
            #expect(Progress.actionsSpent(play) == 0 && Step.locksThisOpening(play) == 0)
        }
    }

    // MARK: Stars and actions

    @Test func starEdges() {
        for certified in 3...7 {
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

    @Test func actionsSpentCountsUndoneTurnsAndZoomsButNoLocks() throws {
        let opening: Opening = try Self.opening(1)
        var play: Play = opening.play
        #expect(Progress.actionsSpent(play) == 0)
        // Records of begin and dismissTutorial count nothing.
        #expect(play.records.count == 2)
        try play.apply(opening.actions[0], expecting: play.fingerprint)
        try play.undo()
        try play.apply(opening.actions[0], expecting: play.fingerprint)
        #expect(play.actionsSpent == 1)
        #expect(Progress.actionsSpent(play) == 2)
        for index in 1..<opening.actions.count {
            try play.apply(opening.actions[index], expecting: play.fingerprint)
        }
        try play.apply(.commit, expecting: play.fingerprint)
        #expect(play.stage == .won)
        try play.handle(.showResult)
        #expect(Progress.actionsSpent(play) == 4)
        #expect(Progress.stars(actionsSpent: 4, certified: opening.certified) == 2)
        // A lock and an unlock spend nothing.
        var locked: Play = opening.play
        try locked.apply(.lock, expecting: locked.fingerprint)
        try locked.apply(.unlock, expecting: locked.fingerprint)
        #expect(Progress.actionsSpent(locked) == 0)
    }

    @Test func certifiedLengthsOfTheCatalog() throws {
        // The tutorial levels and the first and last level of every band (the catalog tests cover every level).
        let numbers: [Int] = [1, 2, 3, 20, 21, 40, 41, 60, 61, 80, 81, 100]
        for number in numbers {
            let generated: StarlightSurveyorsGeneratedLevel =
                try StarlightSurveyorsExperienceCore.generated(number: number)
            let expected: Int = Self.certifiedByBand[Progress.band(of: number) - 1]
            #expect(Progress.certifiedLength(generated.solution.moves) == expected, "level \(number)")
            var locks: Int = 0
            for move in generated.solution.moves where move == .lock { locks += 1 }
            #expect(generated.solution.moves.count == expected + locks)
            #expect(locks == generated.level.checkpoints.count)
            #expect(generated.level.tutorial == (number <= 3))
            // Two stars always fit: every budget is at least 5 above the certified length.
            #expect(generated.level.budget >= expected + 5)
        }
        let moves: [Move] = [.lock, .turn(.x, .up), .zoom(.down), .lock, .turn(.z, .down)]
        #expect(Progress.certifiedLength(moves) == 3)
        #expect(Progress.certifiedLength([]) == 0)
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
        #expect(progress.nextOpen(after: 100) == nil && progress.nextOpen(after: 99) == 100)
        #expect(!Self.record(&progress, level: 0, actionsSpent: 1, certified: 1))
        #expect(!Self.record(&progress, level: 101, actionsSpent: 1, certified: 1))
        var fresh: Progress = Progress()
        #expect(!Self.record(&fresh, level: 1, actionsSpent: 0, certified: 1))
        #expect(fresh == Progress())
        #expect(Progress.band(of: 1) == 1 && Progress.band(of: 20) == 1 && Progress.band(of: 21) == 2)
        #expect(Progress.band(of: 100) == 5 && Progress.band(of: 0) == 1 && Progress.band(of: 200) == 5)
        #expect(Progress.bands == 1...5 && Progress.levelsPerBand == 20 && Progress.levels == 1...100)
        #expect(Progress.starRange == 1...3)
    }

    @Test func modesRecordAndOpen() {
        var progress: Progress = Progress()
        // Practice never awards and never opens.
        for level in 1...100 {
            #expect(!Self.record(&progress, level: level, actionsSpent: 1, certified: 3, mode: .practice))
        }
        #expect(progress.solved.isEmpty && progress.frontier == 1)
        // Daily records the level's result but opens nothing, even a level still locked in the campaign.
        #expect(Self.record(&progress, level: 50, actionsSpent: 7, certified: 5, mode: .daily(level: 50)))
        #expect(progress.best(50) == 7 && progress.stars(of: 50) == 2 && progress.frontier == 1)
        #expect(!progress.isOpen(50) && !progress.isOpen(51))
        #expect(Self.record(&progress, level: 50, actionsSpent: 5, certified: 5, mode: .daily(level: 50)))
        #expect(progress.best(50) == 5 && progress.stars(of: 50) == 3 && progress.frontier == 1)
        #expect(Self.record(&progress, level: 1, actionsSpent: 4, certified: 3, mode: .campaign))
        #expect(progress.frontier == 2 && progress.nextOpen(after: 1) == 2)
        progress.open(through: 7)
        #expect(progress.frontier == 7)
        progress.open(through: 3)
        #expect(progress.frontier == 7)
        progress.open(through: 500)
        #expect(progress.frontier == 100)
        progress.open(through: -4)
        #expect(progress.frontier == 100)
        #expect(Mode.practiceBudget == 24 && Mode.practiceBudget == StarlightSurveyorsLevel.budgets.upperBound)
        #expect(Mode.practice.budget(base: 9) == 24 && Mode.campaign.budget(base: 9) == 9)
        #expect(Mode.daily(level: 3).budget(base: 11) == 11)
        #expect(Mode.campaign.awardsStars && Mode.daily(level: 1).awardsStars && !Mode.practice.awardsStars)
        #expect(Mode.campaign.opensLevels && !Mode.daily(level: 1).opensLevels && !Mode.practice.opensLevels)
        #expect(Mode.campaign.isValid && Mode.practice.isValid && Mode.daily(level: 100).isValid)
        #expect(Mode.daily(level: 1).isValid)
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
                    #expect(Progress.daysFromEpoch(year: year, month: month, day: day) == days)
                    #expect(value == (days * 9) % 100 + 1)
                    counts[min(max(value, 0), 100)] += 1
                    days += 1
                }
            }
        }
        #expect(days == 4_018)
        for level in 1...100 { #expect(counts[level] >= 40 && counts[level] <= 41) }
        #expect(Progress.dailyMultiplier == 9 && Progress.dailyEpochYear == 2026 && Progress.dailyYears == 1...9999)
    }

    @Test func dailyKnownValuesOfClarificationQ4() {
        // Computed independently (Python `datetime.date` differences from 2026-01-01, × 9 mod 100 + 1).
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: 1) == 1)
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: 2) == 10)
        #expect(Progress.dailyLevel(year: 2026, month: 11, day: 29) == 89)
        #expect(Progress.dailyLevel(year: 2027, month: 1, day: 1) == 86)
        #expect(Progress.dailyLevel(year: 2025, month: 12, day: 31) == 92)
        #expect(Progress.dailyLevel(year: 2028, month: 2, day: 29) == 2)
        #expect(Progress.dailyLevel(year: 2036, month: 12, day: 31) == 54)
        #expect(Progress.dailyLevel(year: 2026, month: 1, day: 5) == 37)
        #expect(Progress.dailyLevel(year: 2026, month: 2, day: 1) == 80)
        #expect(Progress.daysFromEpoch(year: 2026, month: 11, day: 29) == 332)
        #expect(Progress.daysFromEpoch(year: 2028, month: 2, day: 29) == 789)
        #expect(Progress.daysFromEpoch(year: 2036, month: 12, day: 31) == 4_017)
    }

    @Test func hundredConsecutiveDaysVisitEveryLevelOnce() {
        // Every window of 100 consecutive days in 2026-01-01 … 2036-12-31 (checked by the sequence of levels).
        var sequence: [Int] = []
        for year in 2026...2036 {
            for month in 1...12 {
                for day in 1...Progress.daysIn(month: month, year: year) {
                    sequence.append(Progress.dailyLevel(year: year, month: month, day: day) ?? 0)
                }
            }
        }
        #expect(sequence.count == 4_018)
        for start in 0...(sequence.count - 100) {
            var seen: [Bool] = [Bool](repeating: false, count: 101)
            var distinct: Int = 0
            for index in start..<(start + 100) {
                let level: Int = min(max(sequence[index], 0), 100)
                if level >= 1 && !seen[level] {
                    seen[level] = true
                    distinct += 1
                }
            }
            if distinct != 100 {
                Issue.record("window from day \(start) visits \(distinct) levels")
                break
            }
        }
    }

    @Test func negativeDayCountsWrap() {
        #expect(Progress.daysFromEpoch(year: 2025, month: 12, day: 31) == -1)
        #expect(Progress.dailyLevel(year: 2025, month: 12, day: 31) == 92)
        #expect(Progress.daysFromEpoch(year: 2025, month: 1, day: 1) == -365)
        #expect(Progress.dailyLevel(year: 2025, month: 1, day: 1) == 16)
        #expect(Progress.daysFromEpoch(year: 2000, month: 2, day: 29) == -9_438)
        #expect(Progress.dailyLevel(year: 2000, month: 2, day: 29) == 59)
        #expect(Progress.daysFromEpoch(year: 1, month: 1, day: 1) == -739_616)
        #expect(Progress.dailyLevel(year: 1, month: 1, day: 1) == 57)
        #expect(Progress.daysFromEpoch(year: 9999, month: 12, day: 31) == 2_912_442)
        #expect(Progress.dailyLevel(year: 9999, month: 12, day: 31) == 79)
        for year in [1, 1600, 1900, 2000, 2024] {
            for month in [1, 2, 7, 12] {
                let level: Int = Progress.dailyLevel(year: year, month: month, day: 28) ?? 0
                let days: Int = Progress.daysFromEpoch(year: year, month: month, day: 28) ?? 0
                #expect(days < 0)
                #expect(level >= 1 && level <= 100)
                #expect(level == ((days * 9) % 100 + 100) % 100 + 1)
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
        progress.record(level: 3, actionsSpent: 6, certified: 3, mode: .daily(level: 3))
        progress.record(level: 1, actionsSpent: 3, certified: 3, mode: .campaign)
        progress.open(through: 4)
        let data: Data = try progress.encoded()
        let decoded: Progress = try decoder.decode(Progress.self, from: data)
        #expect(decoded == progress)
        #expect(try decoded.encoded() == data)
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text == "{\"frontier\":4,\"solved\":[{\"actionsSpent\":3,\"level\":1,\"stars\":3},"
            + "{\"actionsSpent\":6,\"level\":3,\"stars\":1}]}")
        let empty: Progress = try decoder.decode(Progress.self, from: try Progress().encoded())
        #expect(empty == Progress())
        #expect(String(decoding: try Progress().encoded(), as: UTF8.self) == "{\"frontier\":1,\"solved\":[]}")
        // A full campaign round-trips too.
        var full: Progress = Progress()
        for level in 1...100 {
            full.record(level: level, actionsSpent: 3 + level % 5, certified: 3, mode: .campaign)
        }
        #expect(try decoder.decode(Progress.self, from: try full.encoded()) == full)

        let modes: [Mode] = [.campaign, .practice, .daily(level: 1), .daily(level: 89), .daily(level: 100)]
        for mode in modes {
            let modeData: Data = try encoder.encode(mode)
            #expect(try decoder.decode(Mode.self, from: modeData) == mode)
        }
        #expect(String(decoding: try encoder.encode(Mode.daily(level: 89)), as: UTF8.self)
            == "{\"level\":89,\"mode\":\"daily\"}")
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
            "{\"solved\":[]}",
            "[]"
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
        let badSteps: [String] = ["\"cleave\"", "\"Aim\"", "\"\"", "1"]
        for text in badSteps {
            #expect(throws: (any Error).self) { try decoder.decode(Step.self, from: Data(text.utf8)) }
        }
    }

    // MARK: Traces and the replay mode (feature 547)

    /// The witness actions of level 1 then the commit (docs/games/starlight-surveyors/levels/001).
    static let traceOne: [Action] = [.turn(.x, .up), .turn(.z, .down), .zoom(.down), .lock, .commit]

    /// Records a traced win in `progress` (outside `#expect`) and returns whether the result changed.
    static func recordTraced(_ progress: inout Progress, level: Int, actionsSpent: Int, certified: Int,
                             mode: Mode = .campaign, trace: [Action]) -> Bool {
        progress.record(level: level, actionsSpent: actionsSpent, certified: certified, mode: mode, trace: trace)
    }

    @Test func tracedRecordsAreVerifiedAndTiesKeepTheEarlierTrace() {
        var progress: Progress = Progress()
        let other: [Action] = [.lock, .turn(.x, .up), .turn(.z, .down), .zoom(.down), .commit]
        #expect(Self.recordTraced(&progress, level: 1, actionsSpent: 5, certified: 3, trace: Self.traceOne))
        #expect(progress.solved[1] == Progress.Result(actionsSpent: 5, stars: 2, trace: Self.traceOne,
                                                      verified: true))
        #expect(progress.frontier == 2)
        // A tie keeps the earlier trace; a worse win keeps the stored result.
        #expect(!Self.recordTraced(&progress, level: 1, actionsSpent: 5, certified: 3, trace: other))
        #expect(!Self.recordTraced(&progress, level: 1, actionsSpent: 6, certified: 3, trace: other))
        #expect(progress.solved[1]?.trace == Self.traceOne && progress.best(1) == 5)
        // A better win replaces the result and its trace.
        #expect(Self.recordTraced(&progress, level: 1, actionsSpent: 3, certified: 3, trace: other))
        #expect(progress.solved[1]?.trace == other && progress.stars(of: 1) == 3)
        #expect(progress.solved[1]?.verified == true)
        // The untraced record stays unverified, under the same rules.
        #expect(Self.record(&progress, level: 2, actionsSpent: 4, certified: 4))
        #expect(progress.solved[2]?.verified == false && progress.solved[2]?.trace.isEmpty == true)
        #expect(Self.recordTraced(&progress, level: 2, actionsSpent: 4, certified: 4, trace: Self.traceOne) == false)
        #expect(Self.recordTraced(&progress, level: 2, actionsSpent: 3, certified: 4, trace: Self.traceOne))
        #expect(progress.solved[2]?.verified == true && progress.frontier == 3)
        // Practice and replay record nothing, traced or not; daily records but opens nothing.
        let quiet: [Mode] = [.practice, .replay(level: 9), .replay(level: 1)]
        for mode in quiet {
            #expect(!Self.recordTraced(&progress, level: 9, actionsSpent: 3, certified: 3, mode: mode,
                                       trace: Self.traceOne))
            #expect(!Self.record(&progress, level: 9, actionsSpent: 3, certified: 3, mode: mode))
        }
        #expect(progress.solved[9] == nil && progress.frontier == 3)
        #expect(Self.recordTraced(&progress, level: 9, actionsSpent: 3, certified: 3, mode: .daily(level: 9),
                                  trace: Self.traceOne))
        #expect(progress.solved[9]?.verified == true && progress.frontier == 3)
        // Out-of-range levels and counts are ignored.
        #expect(!Self.recordTraced(&progress, level: 0, actionsSpent: 3, certified: 3, trace: Self.traceOne))
        #expect(!Self.recordTraced(&progress, level: 101, actionsSpent: 3, certified: 3, trace: Self.traceOne))
        #expect(!Self.recordTraced(&progress, level: 4, actionsSpent: 0, certified: 3, trace: Self.traceOne))
        // drop(level:) removes a result and keeps the frontier; dropping a level without one changes nothing.
        progress.drop(level: 2)
        #expect(progress.solved[2] == nil && progress.frontier == 3)
        let before: Progress = progress
        progress.drop(level: 50)
        #expect(progress == before)
        // The plain initializer is the untraced, unverified result.
        #expect(Progress.Result(actionsSpent: 4, stars: 2) == Progress.Result(actionsSpent: 4, stars: 2, trace: [],
                                                                              verified: false))
    }

    @Test func replayModeCodableAndRules() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let decoder: JSONDecoder = JSONDecoder()
        for level in [1, 7, 50, 100] {
            let mode: Mode = .replay(level: level)
            let data: Data = try encoder.encode(mode)
            #expect(String(decoding: data, as: UTF8.self) == "{\"level\":\(level),\"mode\":\"replay\"}")
            #expect(try decoder.decode(Mode.self, from: data) == mode)
            #expect(mode.isValid && !mode.awardsStars && !mode.opensLevels)
            #expect(mode.budget(base: 9) == 9 && mode != .replay(level: level % 100 + 1))
        }
        #expect(!Mode.replay(level: 0).isValid && !Mode.replay(level: 101).isValid)
        #expect(Mode.replay(level: 3) != Mode.daily(level: 3))
    }

    @Test func codableWithTracesAndSchemaTwoEntriesUnchanged() throws {
        let decoder: JSONDecoder = JSONDecoder()
        var progress: Progress = Progress()
        progress.record(level: 1, actionsSpent: 3, certified: 3, mode: .campaign, trace: Self.traceOne)
        progress.record(level: 3, actionsSpent: 6, certified: 3, mode: .daily(level: 3))
        let data: Data = try progress.encoded()
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text == "{\"frontier\":2,\"solved\":[{\"actionsSpent\":3,\"level\":1,\"stars\":3,\"trace\":["
            + "{\"turn\":{\"_0\":0,\"_1\":1}},{\"turn\":{\"_0\":2,\"_1\":-1}},{\"zoom\":{\"_0\":-1}},{\"lock\":{}},"
            + "{\"commit\":{}}],\"verified\":true},{\"actionsSpent\":6,\"level\":3,\"stars\":1}]}")
        let decoded: Progress = try decoder.decode(Progress.self, from: data)
        #expect(try decoded == progress && decoded.encoded() == data)
        // A schema-2 encoding decodes unverified with empty traces and encodes to the same bytes.
        let schemaTwo: String = "{\"frontier\":4,\"solved\":[{\"actionsSpent\":3,\"level\":1,\"stars\":3},"
            + "{\"actionsSpent\":6,\"level\":3,\"stars\":1}]}"
        let old: Progress = try decoder.decode(Progress.self, from: Data(schemaTwo.utf8))
        #expect(old.solved[1] == Progress.Result(actionsSpent: 3, stars: 3))
        #expect(old.solved[3]?.verified == false && old.solved[3]?.trace.isEmpty == true)
        #expect(String(decoding: try old.encoded(), as: UTF8.self) == schemaTwo)
        // A trace without the flag and the flag without a trace each keep only their own key.
        let partial: String = "{\"frontier\":1,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3,"
            + "\"trace\":[{\"commit\":{}}]},{\"actionsSpent\":2,\"level\":2,\"stars\":3,\"verified\":true}]}"
        let mixed: Progress = try decoder.decode(Progress.self, from: Data(partial.utf8))
        #expect(mixed.solved[1]?.trace == [.commit] && mixed.solved[1]?.verified == false)
        #expect(mixed.solved[2]?.trace.isEmpty == true && mixed.solved[2]?.verified == true)
        #expect(String(decoding: try mixed.encoded(), as: UTF8.self) == partial)
        // A result encodes on its own in the same form.
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let plain: Progress.Result = Progress.Result(actionsSpent: 4, stars: 2)
        #expect(String(decoding: try encoder.encode(plain), as: UTF8.self) == "{\"actionsSpent\":4,\"stars\":2}")
        let traced: Progress.Result = Progress.Result(actionsSpent: 4, stars: 2, trace: [.lock, .commit],
                                                      verified: true)
        #expect(try decoder.decode(Progress.Result.self, from: try encoder.encode(traced)) == traced)
        #expect(try decoder.decode(Progress.Result.self, from: try encoder.encode(plain)) == plain)
        // An unknown action, a malformed trace or flag, and the decoder's existing checks with traces refuse.
        let bad: [String] = [
            "{\"frontier\":1,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3,\"trace\":[{\"spin\":{}}]}]}",
            "{\"frontier\":1,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3,\"trace\":[{\"turn\":{\"_0\":3,"
                + "\"_1\":1}}]}]}",
            "{\"frontier\":1,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3,\"trace\":{}}]}",
            "{\"frontier\":1,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":3,\"verified\":1}]}",
            "{\"frontier\":1,\"solved\":[{\"actionsSpent\":2,\"level\":1,\"stars\":4,\"trace\":[{\"commit\":{}}],"
                + "\"verified\":true}]}",
            "{\"frontier\":1,\"solved\":[{\"actionsSpent\":0,\"level\":1,\"stars\":3,\"trace\":[{\"commit\":{}}],"
                + "\"verified\":true}]}"
        ]
        for text in bad {
            #expect(throws: (any Error).self) { try decoder.decode(Progress.self, from: Data(text.utf8)) }
        }
    }

    @Test func validationHelpers() {
        #expect(Progress.isValidResult(actionsSpent: 1, stars: 1) && Progress.isValidResult(actionsSpent: 24, stars: 3))
        #expect(!Progress.isValidResult(actionsSpent: 0, stars: 3))
        #expect(!Progress.isValidResult(actionsSpent: 1, stars: 0))
        #expect(!Progress.isValidResult(actionsSpent: 1, stars: 4))
        #expect(Progress.levelCount == 100)
    }
}
