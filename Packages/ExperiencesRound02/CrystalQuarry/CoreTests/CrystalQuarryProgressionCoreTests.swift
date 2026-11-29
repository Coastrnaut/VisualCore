// CrystalQuarryProgressionCoreTests — feature 535 (R02-G24-05) T-R02G2405-004 (FR-R02G2405-001, 004 … 007, 009, 010;
// SC-R02G2405-004 … 006; clarifications Q2, Q4, Q5; contracts/api.md). The adapter's teaching and progression: the
// fifteen controls in order with their ranges and the progression refusals (`r02-g24.locked`, `r02-g24.date`, the
// engine's range and count checks, `r02-g24.not-whole`) changing nothing; `level.select` of open and locked levels;
// `level.next` to the next open level and refused at the frontier and from level 100 (no wrap); a campaign win (the
// certified actions, then `quarry.commit`) records 3 stars and opens the next level, while undone detours (counted)
// give 2 or 1 stars and a worse result keeps the best one; practice (budget 24 on a copy of the level, a win records
// nothing); daily (2026-11-29 is level 97, playable while locked and not opened, a daily win records the level's best
// result; 2027-02-29 and 2026-04-31 are refused); campaign returns (the frontier when the current level is not open);
// the tutorial (cleave → lift → recover → done, advanced by a first and a second accepted split or lift and the end of
// the level, never by select, rotate, unsplit, unlift or undo, never back; `tutorial.dismiss` → done); progress and
// mode digested but never the tutorial step; a fresh play resets the lift state, the preview, the inspection and the
// orbit; the schema-2 payload round trip in every mode and damaged payloads refused; the migration of a schema-1
// payload `{"level", "records"}` of every level 1 … 100 through `migrations` (levels 1 … n open, nothing won, campaign,
// the tutorial's first step, the play replayed exactly; SC-R02G2405-005) and a newer schema refused; reset returns to
// the opening state; the certified plan exposed for hints and stars. Level facts used (the stored witnesses,
// `docs/games/crystal-quarry/levels/NNN.witness.json`, read 2026-11-29): level 1's certified plan is a split at
// (2, 0) along its first plane and a lift at (2, 0) (2 moves); a lift of level 1's first node's piece is accepted from
// its opening; the commit of an opening fails `buried` (a certified start never wins); levels 1 … 3 carry the
// tutorial; level 97's plan has 4 moves; the daily level of 2026-11-29 is 97 (332 days × 3 mod 100 + 1), of 2026-01-01
// level 1 and of 2028-02-29 level 68. No random source: every input is fixed (the feature's seed 2_535 is not needed).
// Explicit types, plain loops, no nested closure literals, no wall-clock asserts. Modelled on feature 525's
// ErosionPainterProgressionCoreTests.
// Feature 537 (R02-G24-07) T-R02G2407-003 (clarification Q5): schema 3 and digest v3, nineteen controls, wins store
// their winning trace (the splits and lifts of the final plan by piece name, a select before a split on another plane,
// an undone detour left out, then `.commit`) as a verified result, the schema-3 payload carries the traces and the
// sound choice and round-trips in replay and with the sound on beside the modes, the migration 1 → 2 → 3 of every
// level (sound off, nothing to reconcile), and the refusal of schema 4; the replay, reconciliation-on-restore and sound
// rules are in `CrystalQuarryExperienceCoreTests` and `CrystalQuarryReconciliationTests`.
import Foundation
@testable import CrystalQuarryCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

@Suite struct CrystalQuarryProgressionCoreTests {
    /// The adapter under test.
    typealias Core = CrystalQuarryExperienceCore
    /// The kernel's action.
    typealias Action = CrystalQuarryAction
    /// A lattice cell.
    typealias Cell = CrystalQuarryCell

    /// The digest of `core` as the engine computes it.
    static func digest(_ core: Core) throws -> StateDigest {
        var builder: DigestBuilder = DigestBuilder(domain: Core.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish()
    }

    /// An action of `control` with `values`.
    static func act(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// The values of `cell`: its column and row.
    static func values(_ cell: Cell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    /// The adapter action of a kernel action on `level` (a select names the plane's index in the level's planes).
    static func act(_ action: Action, in level: CrystalQuarryLevel) throws -> ExperienceAction {
        switch action {
        case .select(let plane):
            let index: Int = try #require(level.planes.firstIndex(of: plane))
            return act("plane.select", [Double(index)])
        case .rotate: return act("plane.rotate")
        case .split(let cell): return act("cell.split", values(cell))
        case .unsplit: return act("plan.unsplit")
        case .lift(let cell): return act("cell.lift", values(cell))
        case .unlift(let cell): return act("cell.unlift", values(cell))
        case .commit: return act("quarry.commit")
        }
    }

    /// The certified plan's play actions of level `number` (its selects, splits and lifts; the commit not included).
    static func plan(_ number: Int) throws -> [Action] {
        var actions: [Action] = []
        for action in try Core.generated(number: number).solution.actions where action != .commit {
            actions.append(action)
        }
        return actions
    }

    /// Applies the certified plan of `core`'s level and the commit; whether every action was accepted and the play won.
    static func win(_ core: inout Core) throws -> Bool {
        var accepted: Bool = true
        let level: CrystalQuarryLevel = try Core.level(number: core.levelNumber)
        let steps: [Action] = try plan(core.levelNumber) + [.commit]
        for step in steps {
            accepted = core.apply(try act(step, in: level)) == .accepted && accepted
        }
        return accepted && core.play.stage == .won
    }

    /// A detour on level 1: a lift of the piece of its first node (accepted from the opening).
    static func detour() throws -> ExperienceAction {
        let level: CrystalQuarryLevel = try Core.level(number: 1)
        return act("cell.lift", values(level.nodes[0].cell))
    }

    /// A second change on level 1 from its opening: the certified split at (2, 0).
    static func secondChange() -> ExperienceAction {
        act("cell.split", [2, 0])
    }

    /// The daily date 2026-11-29 and its level (97: not a tutorial level, not open on a fresh opening of level 1).
    static func plainDaily() throws -> (date: [Double], level: Int) {
        let date: [Double] = [2026, 11, 29]
        let level: Int = try #require(CrystalQuarryProgress.dailyLevel(year: 2026, month: 11, day: 29))
        try #require(level > CrystalQuarryTutorialStep.tutorialLevels.upperBound)
        return (date, level)
    }

    /// The schema-1 object `{"level", "records"}` of `core`.
    static func schemaOne(_ core: Core) throws -> [String: Any] {
        let records: Data = try Core.payloadEncoder().encode(core.play.records)
        let recordsObject: Any = try JSONSerialization.jsonObject(with: records)
        return ["level": core.levelNumber, "records": recordsObject]
    }

    @Test func theNineteenControlsAreDeclaredInOrder() {
        #expect(Core.schemaVersion == 3 && Core.digestDomain == "r02-g24.crystal-quarry.v3")
        let ids: [String] = ["plane.select", "plane.rotate", "cell.split", "plan.unsplit", "cell.lift", "cell.unlift",
                             "quarry.commit", "play.undo", "play.redo", "level.next", "level.select", "mode.daily",
                             "mode.practice", "mode.campaign", "tutorial.dismiss", "replay.start", "replay.step",
                             "replay.stop", "settings.sound"]
        var declared: [String] = []
        for control in Core.controls { declared.append(control.id) }
        #expect(Core.actionIDs == ids && declared == ids && Core.controls.count == 19)
        #expect(Core.controls[10].ranges == [1...100])
        #expect(Core.controls[11].ranges == [1...9999, 1...12, 1...31])
        #expect(Core.controls[15].ranges == [1...100] && Core.controls[18].ranges == [0...1])
        let plainIndices: [Int] = [1, 3, 6, 7, 8, 9, 12, 13, 14, 16, 17]
        for index in plainIndices { #expect(Core.controls[index].ranges.isEmpty, "\(Core.controls[index].id)") }
        #expect(Core.migrations.currentVersion == 3)
        #expect(CrystalQuarryExperienceRule.locked == "r02-g24.locked")
        #expect(CrystalQuarryExperienceRule.date == "r02-g24.date")
        #expect(CrystalQuarryExperienceRule.notWhole == "r02-g24.not-whole")
        #expect(Core.practiceBudget == 24 && CrystalQuarryMode.practiceBudget == 24)
    }

    @Test func theProgressionControlsRefuseWhatTheyMust() async throws {
        let core: Core = try await Core.prepare(seed: 0)
        let opening: StateDigest = try Self.digest(core)
        let locked: ActionResult = .rejected(.rule(code: "r02-g24.locked"))
        let date: ActionResult = .rejected(.rule(code: "r02-g24.date"))
        let notWhole: ActionResult = .rejected(.rule(code: "r02-g24.not-whole"))
        let noValues: ActionResult = .rejected(.wrongValueCount(expected: 0, found: 1))
        let actions: [ExperienceAction] = [
            Self.act("level.select", [2]), Self.act("level.select", [100]), Self.act("level.select", [0]),
            Self.act("level.select", [101]), Self.act("level.select", [1.5]), Self.act("level.select", []),
            Self.act("level.select", [1, 1]),
            Self.act("mode.daily", [0, 1, 1]), Self.act("mode.daily", [2026, 13, 1]),
            Self.act("mode.daily", [2026, 1, 32]), Self.act("mode.daily", [2026, 2, 30]),
            Self.act("mode.daily", [2027, 2, 29]), Self.act("mode.daily", [2026, 4, 31]),
            Self.act("mode.daily", [2026, 1.5, 1]), Self.act("mode.daily", [2026, 1]),
            Self.act("mode.daily", [2026, 1, 1, 1]),
            Self.act("mode.practice", [1]), Self.act("mode.campaign", [1]), Self.act("tutorial.dismiss", [1]),
            Self.act("level.next"),
        ]
        let expected: [ActionResult] = [
            locked, locked, .rejected(.outOfRange(index: 0)),
            .rejected(.outOfRange(index: 0)), notWhole, .rejected(.wrongValueCount(expected: 1, found: 0)),
            .rejected(.wrongValueCount(expected: 1, found: 2)),
            .rejected(.outOfRange(index: 0)), .rejected(.outOfRange(index: 1)),
            .rejected(.outOfRange(index: 2)), date,
            date, date,
            notWhole, .rejected(.wrongValueCount(expected: 3, found: 2)),
            .rejected(.wrongValueCount(expected: 3, found: 4)),
            noValues, noValues, noValues,
            locked,
        ]
        #expect(actions.count == expected.count)
        for index in actions.indices {
            var copy: Core = core
            #expect(copy.apply(actions[index]) == expected[index], "\(actions[index].control) \(actions[index].values)")
            let after: StateDigest = try Self.digest(copy)
            #expect(copy == core && after == opening, "\(actions[index].control) \(actions[index].values)")
            #expect(copy.tutorial == core.tutorial && copy.mode == core.mode && copy.progress == core.progress)
        }
        // A leap year's 29 February is a date.
        var leap: Core = core
        #expect(leap.apply(Self.act("mode.daily", [2028, 2, 29])) == .accepted)
        let leapLevel: Int = try #require(CrystalQuarryProgress.dailyLevel(year: 2028, month: 2, day: 29))
        #expect(leapLevel == 68)
        #expect(leap.mode == .daily(level: leapLevel) && leap.levelNumber == leapLevel)
        #expect(!leap.play.canUndo && leap.play.stage == .playing && leap.progress == core.progress)
        // Selecting the open level 1 reopens it fresh in campaign mode, dropping the records.
        var selected: Core = core
        #expect(selected.apply(try Self.detour()) == .accepted && selected.play.canUndo)
        #expect(selected.apply(Self.act("level.select", [1])) == .accepted)
        #expect(selected == core && !selected.play.canUndo)
        #expect(selected.play.selected == selected.play.level.planes[0])
    }

    @Test func campaignWinsRecordStarsAndOpenTheNextLevel() async throws {
        let actions: [Action] = try Self.plan(1)
        let certified: Int = try Core.generated(number: 1).solution.moves.count
        #expect(certified == 2 && actions == [.split(Cell(column: 2, row: 0)), .lift(Cell(column: 2, row: 0))])
        // The plan, then the commit: 3 stars, level 2 opened.
        var core: Core = try await Core.prepare(seed: 0)
        let level: CrystalQuarryLevel = core.play.level
        #expect(core.certifiedActionCount == certified && core.mode == .campaign && core.progress.frontier == 1)
        #expect(core.certifiedMoves == (try Core.generated(number: 1).solution.moves) && core.band == 1)
        for step in actions { #expect(core.apply(try Self.act(step, in: level)) == .accepted) }
        // The planning actions alone record nothing: only the winning commit does.
        #expect(core.progress.solved.isEmpty && core.progress.frontier == 1)
        #expect(core.apply(Self.act("quarry.commit")) == .accepted)
        #expect(core.play.stage == .won && core.outcome?.code == Core.wonCode)
        // Feature 537: the result carries the winning trace (the certified actions, then the commit), verified.
        let best: CrystalQuarryProgress.Result = CrystalQuarryProgress.Result(
            actionsSpent: certified, stars: 3, trace: actions + [.commit], verified: true)
        #expect(core.progress.solved[1] == best && core.progress.frontier == 2 && core.progress.stars(of: 1) == 3)
        // level.next: level 2, fresh, campaign, the tutorial at its first step.
        var next: Core = core
        #expect(next.apply(Self.act("level.next")) == .accepted)
        #expect(next.levelNumber == 2 && !next.play.canUndo && next.mode == .campaign)
        #expect(next.liftFraction(time: 90, reduceMotion: true) == 0 && next.committedAt == nil)
        let secondMoves: [CrystalQuarryMove] = try Core.generated(number: 2).solution.moves
        #expect(next.tutorial == .cleave && next.certifiedMoves == secondMoves)
        #expect(next.certifiedActionCount == secondMoves.count && secondMoves.count == 2)
        // level.next from the frontier is refused: no next open level, nothing changes.
        let frontier: Core = next
        #expect(next.apply(Self.act("level.next")) == .rejected(.rule(code: "r02-g24.locked")))
        #expect(next == frontier && next.levelNumber == 2)
        // The frontier: level 2 can be chosen, level 3 cannot.
        #expect(core.apply(Self.act("level.select", [3])) == .rejected(.rule(code: "r02-g24.locked")))
        #expect(core.apply(Self.act("level.select", [2])) == .accepted)
        #expect(core.levelNumber == 2 && core.play.stage == .playing && core.tutorial == .cleave)
        // A failed commit records nothing.
        var failed: Core = try Core.opening(number: 1)
        #expect(failed.apply(Self.act("quarry.commit")) == .accepted && failed.play.stage == .failed)
        #expect(failed.progress.solved.isEmpty && failed.progress.frontier == 1)
    }

    @Test func detoursGiveTwoOrOneStarsAndTheBestResultIsKept() async throws {
        let certified: Int = try Core.generated(number: 1).solution.moves.count
        // Feature 537: every win of level 1 below stores the same trace, the undone detours left out.
        let trace: [Action] = try Self.plan(1) + [.commit]
        let detour: ExperienceAction = try Self.detour()
        // One undone lift more than the plan: 2 stars.
        var undone: Core = try await Core.prepare(seed: 0)
        #expect(undone.apply(detour) == .accepted)
        #expect(undone.apply(Self.act("play.undo")) == .accepted)
        #expect(try Self.win(&undone))
        #expect(CrystalQuarryProgress.actionsSpent(undone.play) == certified + 1)
        let twoStars: CrystalQuarryProgress.Result = CrystalQuarryProgress.Result(
            actionsSpent: certified + 1, stars: 2, trace: trace, verified: true)
        #expect(undone.progress.solved[1] == twoStars && undone.progress.frontier == 2)
        // Two undone lifts more than the plan: still 2 stars.
        var twice: Core = try await Core.prepare(seed: 0)
        for _ in 0..<2 {
            #expect(twice.apply(detour) == .accepted)
            #expect(twice.apply(Self.act("play.undo")) == .accepted)
        }
        #expect(try Self.win(&twice))
        let twiceResult: CrystalQuarryProgress.Result = CrystalQuarryProgress.Result(
            actionsSpent: certified + 2, stars: 2, trace: trace, verified: true)
        #expect(twice.progress.solved[1] == twiceResult)
        // Three undone lifts more than the plan: 1 star.
        var many: Core = try await Core.prepare(seed: 0)
        for _ in 0..<3 {
            #expect(many.apply(detour) == .accepted)
            #expect(many.apply(Self.act("play.undo")) == .accepted)
        }
        #expect(try Self.win(&many))
        #expect(CrystalQuarryProgress.actionsSpent(many.play) == certified + 3)
        let oneStar: CrystalQuarryProgress.Result = CrystalQuarryProgress.Result(
            actionsSpent: certified + 3, stars: 1, trace: trace, verified: true)
        #expect(many.progress.solved[1] == oneStar)
        // A better result replaces the stored one; a worse one keeps it.
        #expect(many.apply(Self.act("level.select", [1])) == .accepted)
        #expect(try Self.win(&many))
        let best: CrystalQuarryProgress.Result = CrystalQuarryProgress.Result(
            actionsSpent: certified, stars: 3, trace: trace, verified: true)
        #expect(many.progress.solved[1] == best)
        #expect(many.apply(Self.act("level.select", [1])) == .accepted)
        #expect(many.apply(detour) == .accepted)
        #expect(many.apply(Self.act("play.undo")) == .accepted)
        #expect(try Self.win(&many))
        #expect(many.progress.solved[1] == best && many.progress.frontier == 2)
        // A won play is final: it cannot be undone or committed again, so it is recorded once.
        let recorded: CrystalQuarryProgress = many.progress
        #expect(many.apply(Self.act("play.undo")) == .rejected(.rule(code: "r02-g24.stage")))
        #expect(many.apply(Self.act("quarry.commit")) == .rejected(.rule(code: "r02-g24.stage")))
        #expect(many.progress == recorded)
        // A select, an unsplit or an unlift spends nothing for the stars: a select and back, then the plan.
        var selecting: Core = try Core.opening(number: 1)
        #expect(selecting.apply(Self.act("plane.select", [1])) == .accepted)
        #expect(selecting.apply(Self.act("plane.select", [0])) == .accepted)
        #expect(try Self.win(&selecting))
        #expect(selecting.progress.solved[1] == best)
        // The winning plan redone without the commit is no win.
        var plain: Core = try Core.opening(number: 1)
        let level: CrystalQuarryLevel = plain.play.level
        for step in try Self.plan(1) { #expect(plain.apply(try Self.act(step, in: level)) == .accepted) }
        #expect(plain.apply(Self.act("play.undo")) == .accepted)
        #expect(plain.apply(Self.act("play.redo")) == .accepted && plain.play.stage == .playing)
        #expect(plain.play.report.wins && plain.progress.solved.isEmpty)
        // A failed commit undone and redone commits again to the same failure and records nothing.
        var broken: Core = try Core.opening(number: 1)
        #expect(broken.apply(Self.act("quarry.commit")) == .accepted)
        #expect(broken.apply(Self.act("play.undo")) == .accepted)
        #expect(broken.apply(Self.act("play.redo")) == .accepted && broken.play.stage == .failed)
        #expect(broken.progress.solved.isEmpty)
    }

    @Test func practiceAndDailyFollowTheirRules() async throws {
        var core: Core = try await Core.prepare(seed: 0)
        let certified: CrystalQuarryLevel = try Core.level(number: 1)
        // Practice: a copy of the level with the budget raised to 24; a win records nothing and opens nothing.
        #expect(core.apply(Self.act("mode.practice")) == .accepted)
        #expect(core.mode == .practice && core.levelNumber == 1 && !core.play.canUndo)
        #expect(core.play.level.budget == 24 && core.play.actionsLeft == 24 && core.tutorial == .cleave)
        #expect(certified.budget != 24)
        let copy: CrystalQuarryLevel = core.play.level
        #expect(copy.id == certified.id && copy.seed == certified.seed && copy.difficulty == certified.difficulty)
        #expect(copy.width == certified.width && copy.height == certified.height && copy.seeds == certified.seeds)
        #expect(copy.bedrock == certified.bedrock && copy.nodes == certified.nodes && copy.seams == certified.seams)
        #expect(copy.planes == certified.planes && copy.energy == certified.energy)
        #expect(copy.tutorial == certified.tutorial)
        #expect(try Core.practiceLevel(of: certified) == copy)
        #expect(core.certifiedMoves == (try Core.generated(number: 1).solution.moves))
        let before: CrystalQuarryProgress = core.progress
        #expect(try Self.win(&core))
        #expect(core.progress == before && core.progress.solved.isEmpty && core.progress.frontier == 1)
        // Campaign returns to the current level when it is open, fresh, with the certified budget.
        #expect(core.apply(Self.act("mode.campaign")) == .accepted)
        #expect(core.mode == .campaign && core.levelNumber == 1 && !core.play.canUndo)
        #expect(core.play.level == certified && core.play.actionsLeft == certified.budget)
        // Daily: the date's level, playable while still locked; level.next from it is refused; a win records the
        // level's best result and stars and opens nothing.
        let (dailyDate, daily): ([Double], Int) = try Self.plainDaily()
        #expect(daily == 97 && !core.progress.isOpen(daily))
        #expect(core.apply(Self.act("mode.daily", dailyDate)) == .accepted)
        #expect(core.mode == .daily(level: daily) && core.levelNumber == daily && core.tutorial == .done)
        let dailyCertified: CrystalQuarryLevel = try Core.level(number: daily)
        #expect(core.play.level == dailyCertified && !core.progress.isOpen(daily))
        #expect(core.band == CrystalQuarryProgress.band(of: daily) && core.band == 5)
        #expect(core.apply(Self.act("level.next")) == .rejected(.rule(code: "r02-g24.locked")))
        let dailyMoves: [CrystalQuarryMove] = try Core.generated(number: daily).solution.moves
        #expect(core.certifiedActionCount == dailyMoves.count && dailyMoves.count == 4)
        #expect(try Self.win(&core))
        #expect(core.progress.frontier == 1 && !core.progress.isOpen(daily))
        let result: CrystalQuarryProgress.Result = try #require(core.progress.solved[daily])
        #expect(result == CrystalQuarryProgress.Result(actionsSpent: dailyMoves.count, stars: 3,
                                                       trace: try Self.plan(daily) + [.commit], verified: true))
        // Campaign from a level that is not open goes to the frontier.
        #expect(core.apply(Self.act("mode.campaign")) == .accepted)
        #expect(core.mode == .campaign && core.levelNumber == 1 && core.play.level == certified)
        // A daily tutorial level carries the tutorial: 2026-01-01 is level 1.
        #expect(CrystalQuarryProgress.dailyLevel(year: 2026, month: 1, day: 1) == 1)
        #expect(core.apply(Self.act("mode.daily", [2026, 1, 1])) == .accepted)
        #expect(core.mode == .daily(level: 1) && core.levelNumber == 1 && core.tutorial == .cleave)
        // Practice from the daily level practises that level.
        #expect(core.apply(Self.act("mode.practice")) == .accepted)
        #expect(core.mode == .practice && core.levelNumber == 1 && core.play.level.budget == 24)
    }

    @Test func aFreshPlayResetsTheLiftAndPresentationState() async throws {
        let opening: Core = try await Core.prepare(seed: 0)
        let cell: Cell = Cell(column: 2, row: 0)
        var committed: Core = opening
        #expect(committed.apply(Self.act("quarry.commit")) == .accepted)
        committed.noteShown(time: 1)
        #expect(committed.committedAt == 1)
        let controls: [ExperienceAction] = [Self.act("mode.practice"), Self.act("mode.campaign"),
                                            Self.act("mode.daily", [2026, 1, 1]), Self.act("level.select", [1])]
        for control in controls {
            var dressed: Core = committed
            dressed.inspect(cell)
            dressed.setOrbit(CrystalQuarryViewOrbit(yaw: 0.3, pitch: 0.2))
            dressed.setPreview([.lift(cell)])
            #expect(dressed.apply(control) == .accepted, "\(control.control)")
            #expect(dressed.previewed == nil && dressed.inspected == nil, "\(control.control)")
            #expect(dressed.orbit == .authored && dressed.committedAt == nil, "\(control.control)")
            #expect(dressed.liftFraction(time: 9, reduceMotion: true) == 0, "\(control.control)")
            #expect(dressed.play.stage == .playing && dressed.play.plan.splits.isEmpty, "\(control.control)")
            #expect(dressed.play.selected == dressed.play.level.planes[0], "\(control.control)")
            #expect(dressed.tutorial == .cleave, "\(control.control)")
        }
        // Dismissing the tutorial is no new play: the presentation and the lift state stay.
        var kept: Core = committed
        kept.setOrbit(CrystalQuarryViewOrbit(yaw: 0.3, pitch: 0.2))
        kept.inspect(cell)
        #expect(kept.apply(Self.act("tutorial.dismiss")) == .accepted)
        #expect(kept.committedAt == 1 && kept.inspected == cell && kept.orbit != .authored && kept.tutorial == .done)
        #expect(kept.play == committed.play)
    }

    @Test func progressAndModeAreDigestedButNotTheStep() async throws {
        // The same fresh play in another mode digests differently.
        var campaign: Core = try await Core.prepare(seed: 0)
        var practice: Core = campaign
        #expect(practice.apply(Self.act("mode.practice")) == .accepted)
        #expect(campaign.apply(Self.act("mode.campaign")) == .accepted)
        #expect(try Self.digest(practice) != (try Self.digest(campaign)))
        var dailyOne: Core = campaign
        #expect(dailyOne.apply(Self.act("mode.daily", [2026, 1, 1])) == .accepted)
        #expect(dailyOne.play == campaign.play && dailyOne.levelNumber == campaign.levelNumber)
        #expect(try Self.digest(dailyOne) != (try Self.digest(campaign)))
        // The same fresh play after a campaign win: only the progress differs, and the digest with it.
        var won: Core = campaign
        #expect(try Self.win(&won))
        #expect(won.apply(Self.act("level.select", [1])) == .accepted)
        #expect(won.play == campaign.play && won.mode == campaign.mode && won.progress != campaign.progress)
        #expect(try Self.digest(won) != (try Self.digest(campaign)))
        // The tutorial step is not digested.
        let campaignDigest: StateDigest = try Self.digest(campaign)
        var dismissed: Core = campaign
        #expect(dismissed.apply(Self.act("tutorial.dismiss")) == .accepted)
        #expect(dismissed != campaign)
        #expect(try Self.digest(dismissed) == campaignDigest)
    }

    @Test func theTutorialAdvancesOnActionsAndNeverBack() async throws {
        let detour: ExperienceAction = try Self.detour()
        let second: ExperienceAction = Self.secondChange()
        var core: Core = try await Core.prepare(seed: 0)
        #expect(core.tutorial == .cleave && core.tutorial.text.hasPrefix("Cleave the rock"))
        // Dismissing ends it; the step is state (==) and saved, but never digested.
        let digest: StateDigest = try Self.digest(core)
        var dismissed: Core = core
        #expect(dismissed.apply(Self.act("tutorial.dismiss")) == .accepted)
        #expect(dismissed.tutorial == .done && dismissed != core && dismissed.play == core.play)
        #expect(try Self.digest(dismissed) == digest)
        #expect(try dismissed.snapshotPayload() != (try core.snapshotPayload()))
        #expect(dismissed.apply(Self.act("tutorial.dismiss")) == .accepted && dismissed.tutorial == .done)
        // Select and rotate are no step: cleave stays.
        var selecting: Core = core
        #expect(selecting.apply(Self.act("plane.select", [1])) == .accepted && selecting.tutorial == .cleave)
        #expect(selecting.apply(Self.act("plane.rotate")) == .accepted && selecting.tutorial == .cleave)
        // A refused split moves nothing: the same split repeated.
        var refused: Core = core
        #expect(refused.apply(second) == .accepted && refused.tutorial == .lift)
        #expect(refused.apply(second) == .rejected(.rule(code: "r02-g24.action")) && refused.tutorial == .lift)
        // An unsplit takes the split back without moving the step back.
        #expect(refused.apply(Self.act("plan.unsplit")) == .accepted && refused.tutorial == .lift)
        // A lift: cleave → lift; an undo does not move it back, nor a redo forward.
        #expect(core.apply(detour) == .accepted)
        #expect(core.play.stage == .playing && core.tutorial == .lift)
        #expect(core.apply(Self.act("play.undo")) == .accepted && core.tutorial == .lift)
        #expect(core.apply(Self.act("play.redo")) == .accepted && core.tutorial == .lift)
        #expect(core.apply(Self.act("play.undo")) == .accepted && core.tutorial == .lift)
        // A second split or lift (the undone lift counted): lift → recover; recover lasts through undo and redo.
        #expect(core.apply(second) == .accepted)
        #expect(core.play.stage == .playing && core.tutorial == .recover)
        #expect(core.apply(Self.act("play.undo")) == .accepted && core.tutorial == .recover)
        #expect(core.apply(Self.act("play.redo")) == .accepted && core.tutorial == .recover)
        // The end of the level ends it: the certified lift and the winning commit.
        #expect(core.apply(Self.act("cell.lift", [2, 0])) == .accepted && core.tutorial == .recover)
        #expect(core.apply(Self.act("quarry.commit")) == .accepted && core.play.stage == .won)
        #expect(core.tutorial == .done)
        // The scripted witness play of each tutorial level goes cleave → lift → recover → done.
        for number in CrystalQuarryTutorialStep.tutorialLevels {
            var scripted: Core = try Core.opening(number: number)
            let level: CrystalQuarryLevel = scripted.play.level
            var steps: [CrystalQuarryTutorialStep] = [scripted.tutorial]
            for action in try Self.plan(number) + [.commit] {
                #expect(scripted.apply(try Self.act(action, in: level)) == .accepted, "level \(number)")
                if steps.last != scripted.tutorial { steps.append(scripted.tutorial) }
            }
            #expect(steps == [.cleave, .lift, .recover, .done], "level \(number)")
            #expect(scripted.play.stage == .won, "level \(number)")
        }
        // A commit moves any step straight to done: the failing commit from a fresh opening goes cleave → done; the
        // undo that retries does not bring it back; a redo that commits again ends a step restored as cleave.
        var broken: Core = try Core.opening(number: 1)
        #expect(broken.apply(Self.act("quarry.commit")) == .accepted)
        #expect(broken.play.stage == .failed && broken.tutorial == .done)
        #expect(broken.apply(Self.act("play.undo")) == .accepted)
        #expect(broken.play.stage == .playing && broken.tutorial == .done)
        let brokenText: String = String(decoding: try broken.snapshotPayload(), as: UTF8.self)
        #expect(brokenText.hasSuffix(",\"tutorial\":\"done\"}"))
        let cleaveText: String = brokenText.replacingOccurrences(of: "\"tutorial\":\"done\"",
                                                                 with: "\"tutorial\":\"cleave\"")
        var redone: Core = try Core.restore(payload: Data(cleaveText.utf8), seed: 0)
        #expect(redone.tutorial == .cleave && redone.play == broken.play && redone.play.canRedo)
        #expect(redone.apply(Self.act("play.redo")) == .accepted)
        #expect(redone.play.stage == .failed && redone.tutorial == .done)
        // Choosing a level or a mode restarts the step of that level; a level without the tutorial starts done.
        #expect(broken.apply(Self.act("mode.practice")) == .accepted && broken.tutorial == .cleave)
        for number in 1...5 {
            let opening: Core = try Core.opening(number: number)
            let expected: CrystalQuarryTutorialStep = number <= 3 ? .cleave : .done
            #expect(opening.tutorial == expected && CrystalQuarryTutorialStep.initial(level: number) == expected)
            #expect(opening.play.level.tutorial == (number <= 3))
        }
        var plain: Core = try Core.opening(number: 4)
        let plainFirst: Action = try #require(try Self.plan(4).first)
        #expect(plain.apply(try Self.act(plainFirst, in: plain.play.level)) == .accepted && plain.tutorial == .done)
        // The step is saved and restored.
        var saved: Core = try await Core.prepare(seed: 0)
        #expect(saved.apply(detour) == .accepted)
        let payload: Data = try saved.snapshotPayload()
        #expect(String(decoding: payload, as: UTF8.self).hasSuffix(",\"tutorial\":\"lift\"}"))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored == saved && restored.tutorial == .lift)
    }

    @Test func theCertifiedPlanFeedsTheHintsAndTheFailureText() async throws {
        // At the opening the exact hint is the certified plan's first move; the hint never changes the state.
        let core: Core = try await Core.prepare(seed: 0)
        let first: CrystalQuarryMove = try #require(core.certifiedMoves.first)
        #expect(first == .split(Cell(column: 2, row: 0), core.play.level.planes[0]))
        let hint: CrystalQuarryHint = try #require(core.hint(level: 3))
        #expect(hint.action == .split(Cell(column: 2, row: 0)) && hint.kind == .split && hint.level == 3)
        #expect(core.hint(level: 3) == CrystalQuarryHints.hint(level: 3, play: core.play,
                                                               certified: core.certifiedMoves))
        #expect(core.failureExplanation == nil)
        // Following the hints, then the commit, wins in the certified length with 3 stars.
        var followed: Core = core
        for _ in 0..<core.certifiedActionCount {
            let next: CrystalQuarryHint = try #require(followed.hint(level: 3))
            let action: Action = try #require(next.action)
            #expect(followed.apply(try Self.act(action, in: followed.play.level)) == .accepted)
        }
        let commit: CrystalQuarryHint = try #require(followed.hint(level: 1))
        #expect(commit.kind == .commit && commit.action == .commit)
        #expect(followed.apply(Self.act("quarry.commit")) == .accepted && followed.play.stage == .won)
        #expect(followed.hint(level: 1) == nil && followed.progress.stars(of: 1) == 3)
        // A failed commit is explained and its hint is the retry advice.
        var failed: Core = core
        #expect(failed.apply(Self.act("quarry.commit")) == .accepted && failed.play.stage == .failed)
        let explanation: CrystalQuarryFailureExplanation = try #require(failed.failureExplanation)
        #expect(explanation.text.hasSuffix(CrystalQuarryFailureExplanation.advice))
        #expect(failed.hint(level: 2)?.kind == .retry)
        // In practice mode the hints follow the same certified plan.
        var practice: Core = core
        #expect(practice.apply(Self.act("mode.practice")) == .accepted)
        #expect(practice.certifiedMoves == core.certifiedMoves && practice.hint(level: 3)?.action == hint.action)
    }

    @Test func theSchemaThreePayloadRoundTripsInEveryModeAndRefusesDamage() async throws {
        // Campaign with progress: level 1 won, level 2 reached with level.next.
        var campaign: Core = try await Core.prepare(seed: 0)
        #expect(try Self.win(&campaign))
        #expect(campaign.apply(Self.act("level.next")) == .accepted)
        #expect(campaign.levelNumber == 2 && campaign.tutorial == .cleave)
        // Practice: a lift on the practice copy.
        var practice: Core = try await Core.prepare(seed: 0)
        #expect(practice.apply(Self.act("mode.practice")) == .accepted)
        #expect(practice.apply(try Self.detour()) == .accepted)
        // Daily: the first certified action of the date's level.
        let (dailyDate, dailyLevel): ([Double], Int) = try Self.plainDaily()
        var daily: Core = try await Core.prepare(seed: 0)
        #expect(daily.apply(Self.act("mode.daily", dailyDate)) == .accepted)
        let dailyFirst: Action = try #require(try Self.plan(dailyLevel).first)
        #expect(daily.apply(try Self.act(dailyFirst, in: daily.play.level)) == .accepted)
        // Feature 537: a replay of the won level 1 after one step, and the sound on, beside the modes.
        var replay: Core = try await Core.prepare(seed: 0)
        #expect(try Self.win(&replay))
        #expect(replay.apply(Self.act("replay.start", [1])) == .accepted)
        #expect(replay.apply(Self.act("replay.step")) == .accepted && replay.mode == .replay(level: 1))
        var sounding: Core = try await Core.prepare(seed: 0)
        #expect(sounding.apply(Self.act("settings.sound", [1])) == .accepted && sounding.soundOn)
        let cores: [Core] = [campaign, practice, daily, replay, sounding]
        let openingOne: Core = try Core.opening(number: 1)
        for core in cores {
            let payload: Data = try core.snapshotPayload()
            #expect(try core.snapshotPayload() == payload)
            let restored: Core = try Core.restore(payload: payload, seed: 0)
            let restoredDigest: StateDigest = try Self.digest(restored)
            let savedDigest: StateDigest = try Self.digest(core)
            #expect(restored == core && restoredDigest == savedDigest, "\(core.mode)")
            #expect(restored.soundOn == core.soundOn && restored.replayPosition == core.replayPosition)
            #expect(restored.certifiedMoves == core.certifiedMoves && restored.openingNumber == 1)
            // Reset returns to the opening state: level 1, campaign, nothing won, the tutorial's first step.
            var reset: Core = restored
            reset.reset()
            #expect(reset == openingOne)
            #expect(reset.mode == .campaign && reset.progress.solved.isEmpty && reset.progress.frontier == 1)
            #expect(reset.certifiedMoves == openingOne.certifiedMoves)
            #expect(try Self.digest(reset) == Self.digest(openingOne))
        }
        let restoredPractice: Core = try Core.restore(payload: try practice.snapshotPayload(), seed: 0)
        #expect(restoredPractice.play.level.budget == 24 && restoredPractice.mode == .practice)
        let campaignText: String = String(decoding: try campaign.snapshotPayload(), as: UTF8.self)
        let certified: Int = try Core.generated(number: 1).solution.moves.count
        // Feature 537: each result carries its trace (the certified actions, then the commit) and its verification.
        let traceText: String = String(decoding: try Core.payloadEncoder().encode(try Self.plan(1) + [.commit]),
                                       as: UTF8.self)
        let progressText: String = "\"progress\":{\"frontier\":2,"
            + "\"solved\":[{\"actionsSpent\":\(certified),\"level\":1,\"stars\":3,\"trace\":" + traceText
            + ",\"verified\":true}]}"
        #expect(campaignText.contains(progressText))
        #expect(campaignText.contains(",\"sound\":false,\"tutorial\":\"cleave\"}"))
        let replayText: String = String(decoding: try replay.snapshotPayload(), as: UTF8.self)
        #expect(replayText.hasPrefix("{\"level\":1,\"mode\":{\"level\":1,\"mode\":\"replay\"},"))
        let soundText: String = String(decoding: try sounding.snapshotPayload(), as: UTF8.self)
        #expect(soundText.contains(",\"sound\":true,\"tutorial\":\"cleave\"}"))
        #expect(campaignText.hasPrefix("{\"level\":2,\"mode\":{\"mode\":\"campaign\"},"))
        #expect(campaignText.hasSuffix(",\"tutorial\":\"cleave\"}"))
        let dailyText: String = String(decoding: try daily.snapshotPayload(), as: UTF8.self)
        let dailyPrefix: String = "{\"level\":\(dailyLevel),\"mode\":{\"level\":\(dailyLevel)"
        #expect(dailyText.hasPrefix(dailyPrefix + ",\"mode\":\"daily\"},"))
        // Damaged: a daily mode naming another level, an unknown mode, an invalid frontier, invalid stars, actions
        // spent below 1, a won level outside 1 … 100, an unknown tutorial step, progress of the wrong type.
        let otherPrefix: String = "{\"level\":\(dailyLevel),\"mode\":{\"level\":\(dailyLevel - 1)"
        let otherDaily: Data = Data(dailyText.replacingOccurrences(of: dailyPrefix, with: otherPrefix).utf8)
        let unknownMode: Data = Data(campaignText.replacingOccurrences(of: "\"mode\":\"campaign\"",
                                                                       with: "\"mode\":\"arcade\"").utf8)
        let badFrontier: Data = Data(campaignText.replacingOccurrences(of: "\"frontier\":2",
                                                                       with: "\"frontier\":0").utf8)
        let farFrontier: Data = Data(campaignText.replacingOccurrences(of: "\"frontier\":2",
                                                                       with: "\"frontier\":101").utf8)
        let badStars: Data = Data(campaignText.replacingOccurrences(of: "\"stars\":3", with: "\"stars\":4").utf8)
        let noStars: Data = Data(campaignText.replacingOccurrences(of: "\"stars\":3", with: "\"stars\":0").utf8)
        let badSpent: Data = Data(campaignText.replacingOccurrences(of: "\"actionsSpent\":\(certified),\"level\":1",
                                                                    with: "\"actionsSpent\":0,\"level\":1").utf8)
        let badWonLevel: Data = Data(campaignText.replacingOccurrences(of: "\"level\":1,\"stars\"",
                                                                       with: "\"level\":101,\"stars\"").utf8)
        let badStep: Data = Data(campaignText.replacingOccurrences(of: "\"tutorial\":\"cleave\"",
                                                                   with: "\"tutorial\":\"later\"").utf8)
        let badProgress: Data = Data(campaignText.replacingOccurrences(of: progressText,
                                                                       with: "\"progress\":7").utf8)
        let damaged: [Data] = [otherDaily, unknownMode, badFrontier, farFrontier, badStars, noStars, badSpent,
                               badWonLevel, badStep, badProgress]
        let campaignPayload: Data = try campaign.snapshotPayload()
        let dailyPayload: Data = try daily.snapshotPayload()
        for payload in damaged {
            #expect(payload != campaignPayload && payload != dailyPayload)
            #expect(throws: CrystalQuarryRestoreRefusal.damaged) { try Core.restore(payload: payload, seed: 0) }
        }
        // A level outside 1 … 100 in an otherwise valid payload.
        let farLevel: Data = Data(campaignText.replacingOccurrences(of: "{\"level\":2,", with: "{\"level\":101,").utf8)
        #expect(throws: CrystalQuarryRestoreRefusal.levelNumber(101)) {
            try Core.restore(payload: farLevel, seed: 0)
        }
        // A trace the kernel refuses: level 2's records restored as level 3 (record 0 names another seed).
        let otherTrace: Data = Data(campaignText.replacingOccurrences(of: "{\"level\":2,",
                                                                      with: "{\"level\":3,").utf8)
        #expect(throws: CrystalQuarryRestoreRefusal.kernel(.malformed("seed 0"))) {
            try Core.restore(payload: otherTrace, seed: 0)
        }
        // A schema-1 object is no schema-3 payload (the engine migrates it first).
        #expect(throws: CrystalQuarryRestoreRefusal.damaged) {
            try Core.restore(payload: Data("{\"level\":2,\"records\":[]}".utf8), seed: 0)
        }
        // A payload without the tutorial key starts the tutorial at the level's first step.
        let noStep: Data = Data(campaignText.replacingOccurrences(of: ",\"tutorial\":\"cleave\"", with: "").utf8)
        #expect(noStep != campaignPayload)
        let restoredNoStep: Core = try Core.restore(payload: noStep, seed: 0)
        #expect(restoredNoStep == campaign)
    }

    @Test func aSchemaOnePayloadMigratesAndANewerSchemaIsRefused() async throws {
        // Level 3 after its first two certified actions (a select and a split): the tutorial has advanced, which
        // schema 1 did not save.
        var core: Core = try await Core.prepare(seed: 2)
        #expect(core.levelNumber == 3)
        let actions: [Action] = try Self.plan(3)
        #expect(actions.count == 3)
        for action in actions.prefix(2) {
            #expect(core.apply(try Self.act(action, in: core.play.level)) == .accepted)
        }
        #expect(core.tutorial == .lift)
        let schemaOne: [String: Any] = try Self.schemaOne(core)
        let migrated: [String: Any] = try Core.migratedToSchemaThree(try Core.migratedToSchemaTwo(schemaOne))
        let chained: [String: Any] = try Core.migrations.migrate(schemaOne, from: 1)
        let data: Data = try JSONSerialization.data(withJSONObject: migrated, options: [.sortedKeys])
        let chainedData: Data = try JSONSerialization.data(withJSONObject: chained, options: [.sortedKeys])
        #expect(data == chainedData)
        let restored: Core = try Core.restore(payload: data, seed: 2)
        #expect(restored.levelNumber == 3 && restored.play == core.play && restored.mode == .campaign)
        #expect(restored.progress.frontier == 3 && restored.progress.solved.isEmpty)
        #expect(restored.progress.isOpen(1) && restored.progress.isOpen(3) && !restored.progress.isOpen(4))
        #expect(restored.tutorial == .cleave && restored.tutorial == CrystalQuarryTutorialStep.initial(level: 3))
        // Feature 537: the migration 2 → 3 sets the sound off; nothing to reconcile.
        #expect(migrated["sound"] as? Bool == false && !restored.soundOn && restored.reconciliationDropped == 0)
        // The tutorial step is not digested, so the migrated state digests as the saved one.
        #expect(try Self.digest(restored) == Self.digest(core))
        // A schema-1 object that is not one is refused.
        #expect(throws: CrystalQuarryRestoreRefusal.damaged) { try Core.migratedToSchemaTwo(["level": "3"]) }
        #expect(throws: CrystalQuarryRestoreRefusal.damaged) { try Core.migratedToSchemaTwo(["level": 3]) }
        // A newer schema is refused by the chain.
        #expect(Core.schemaVersion == 3)
        #expect(throws: MigrationError.newerVersion(4)) { try Core.migrations.migrate(schemaOne, from: 4) }
    }

    /// SC-R02G2405-005: a schema-1 payload of every level 1 … 100 (after its first certified action, so the trace
    /// replays) migrates to levels 1 … n open, nothing won, campaign, the tutorial's first step, the same play and the
    /// same digest. Ten groups of ten levels. Since feature 537 the chain runs 1 → 2 → 3 (SC-R02G2407-002): the sound
    /// off and nothing dropped.
    @Test(arguments: 0..<10) func aSchemaOnePayloadOfEveryLevelMigrates(group: Int) async throws {
        for offset in 1...10 {
            let number: Int = group * 10 + offset
            var core: Core = try Core.opening(number: number)
            let first: Action = try #require(try Self.plan(number).first, "level \(number)")
            #expect(core.apply(try Self.act(first, in: core.play.level)) == .accepted, "level \(number)")
            let object: [String: Any] = try Core.migrations.migrate(try Self.schemaOne(core), from: 1)
            let data: Data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            let restored: Core = try Core.restore(payload: data, seed: UInt64(number - 1))
            #expect(restored.levelNumber == number && restored.play == core.play, "level \(number)")
            #expect(restored.mode == .campaign && restored.progress.solved.isEmpty, "level \(number)")
            #expect(restored.progress.frontier == number && restored.progress.isOpen(number), "level \(number)")
            #expect(!restored.progress.isOpen(number + 1), "level \(number)")
            let step: CrystalQuarryTutorialStep = number <= 3 ? .cleave : .done
            #expect(restored.tutorial == step, "level \(number)")
            #expect(restored.certifiedMoves == core.certifiedMoves && restored.openingNumber == number)
            #expect(try Self.digest(restored) == Self.digest(core), "level \(number)")
            #expect(object["sound"] as? Bool == false && !restored.soundOn, "level \(number)")
            #expect(restored.reconciliationDropped == 0 && restored.progress == core.progress, "level \(number)")
        }
    }

    @Test func theEngineMigratesASchemaOneEnvelopeAndRefusesANewerOne() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: Core.experienceID))
        var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: id)
        try await engine.prepare(seed: 2)
        try engine.activate()
        // Level 3: its first certified action.
        let first: Action = try #require(try Self.plan(3).first)
        let action: ExperienceAction = try Self.act(first, in: try Core.level(number: 3))
        #expect(engine.handle(control: action.control, values: action.values) == .accepted)
        let played: Core = try #require(engine.core)
        let saved: ExperienceSnapshot = try engine.snapshot()
        let schemaOne: [String: Any] = try Self.schemaOne(played)
        let schemaOneData: Data = try JSONSerialization.data(withJSONObject: schemaOne, options: [.sortedKeys])
        let old: ExperienceSnapshot = try ExperienceSnapshot(experience: id, schemaVersion: 1, seed: saved.seed,
                                                             stepIndex: saved.stepIndex, digest: saved.digest,
                                                             payload: schemaOneData)
        try engine.restore(old)
        let migrated: Core = try #require(engine.core)
        #expect(migrated.levelNumber == 3 && migrated.play == played.play && migrated.mode == .campaign)
        #expect(migrated.progress.frontier == 3 && migrated.progress.solved.isEmpty)
        #expect(migrated.tutorial == .cleave && !migrated.soundOn)
        #expect(try engine.digest() == saved.digest)
        // An envelope of schema 4 is refused and changes nothing.
        let newer: ExperienceSnapshot = try ExperienceSnapshot(experience: id, schemaVersion: 4, seed: saved.seed,
                                                               stepIndex: saved.stepIndex, digest: saved.digest,
                                                               payload: Data(saved.payload.utf8))
        var refused: Bool = false
        do {
            try engine.restore(newer)
        } catch {
            refused = error == .snapshot(.newerSchema(found: 4, current: 3))
        }
        #expect(refused)
        #expect(engine.core == migrated)
    }

    @Test func noLevelIsGatedByAnythingButBeingOpened() async throws {
        // Opening through wins: levels 1 → 2 → 3 by their certified plans, the commit and level.next.
        var core: Core = try await Core.prepare(seed: 0)
        for number in 1...3 {
            #expect(core.levelNumber == number)
            #expect(try Self.win(&core))
            #expect(core.progress.frontier == number + 1)
            #expect(core.apply(Self.act("level.next")) == .accepted)
        }
        #expect(core.levelNumber == 4 && core.tutorial == .done)
        // A fresh opening of level N has levels 1 … N open and nothing won.
        let opened: Core = try Core.opening(number: 7)
        #expect(opened.progress.frontier == 7 && opened.progress.solved.isEmpty && opened.mode == .campaign)
        var back: Core = opened
        #expect(back.apply(Self.act("level.select", [6])) == .accepted && back.levelNumber == 6)
        #expect(back.apply(Self.act("level.next")) == .accepted && back.levelNumber == 7)
        #expect(back.apply(Self.act("level.next")) == .rejected(.rule(code: "r02-g24.locked")))
        // A saved progress with every level open makes every level selectable; level.next never wraps past 100.
        var progress: CrystalQuarryProgress = CrystalQuarryProgress()
        progress.open(through: 100)
        let fresh: Core = try await Core.prepare(seed: 0)
        let text: String = String(decoding: try fresh.snapshotPayload(), as: UTF8.self)
        let progressJSON: String = String(decoding: try Core.payloadEncoder().encode(progress), as: UTF8.self)
        let allOpenText: String = text.replacingOccurrences(of: "\"progress\":{\"frontier\":1,\"solved\":[]}",
                                                            with: "\"progress\":" + progressJSON)
        #expect(allOpenText != text)
        let allOpen: Core = try Core.restore(payload: Data(allOpenText.utf8), seed: 0)
        #expect(allOpen.progress == progress)
        let samples: [Int] = [20, 40, 60, 80, 100]
        let refused: ActionResult = .rejected(.rule(code: "r02-g24.locked"))
        for number in samples {
            var copy: Core = allOpen
            #expect(copy.apply(Self.act("level.select", [Double(number)])) == .accepted, "level \(number)")
            #expect(copy.levelNumber == number && copy.mode == .campaign && copy.play.stage == .playing)
            #expect(copy.band == number / 20)
            var locked: Core = fresh
            #expect(locked.apply(Self.act("level.select", [Double(number)])) == refused)
        }
        var last: Core = allOpen
        #expect(last.apply(Self.act("level.select", [100])) == .accepted)
        #expect(last.apply(Self.act("level.next")) == refused && last.levelNumber == 100)
        // Level 100 won in the campaign still opens nothing beyond it, and level.next stays refused.
        #expect(try Self.win(&last))
        #expect(last.progress.frontier == 100 && last.progress.stars(of: 100) == 3)
        #expect(last.apply(Self.act("level.next")) == refused && last.levelNumber == 100)
        #expect(Core.nextLevel(after: 100) == nil && Core.nextLevel(after: 99) == 100)
    }
}
