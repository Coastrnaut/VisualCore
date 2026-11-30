// StarlightSurveyorsProgressionCoreTests — feature 545 (R02-G25-05) T-R02G2505-004 (FR-R02G2505-001, 004 … 007, 009,
// 010; SC-R02G2505-004 … 006; clarifications Q2, Q4, Q5; research R9 … R12; contracts/api.md). The adapter's teaching
// and progression: the thirteen controls in order with their ranges and the progression refusals (`r02-g25.locked`,
// `r02-g25.date`, the engine's range and count checks, `r02-g25.not-whole`) changing nothing; `level.select` of open
// and locked levels; `level.next` to the next open level and refused at the frontier and from level 100 (no wrap); a
// campaign win (the certified actions, then `alignment.commit`) records 3 stars and opens the next level, while undone
// detours (counted) give 2 or 1 stars and a worse result keeps the best one; practice (budget 24 on a copy of the
// level, a win records nothing); daily (2026-11-29 is level 89, playable while locked and not opened, a daily win
// records the level's best result; 2027-02-29 and 2026-04-31 are refused); campaign returns (the frontier when the
// current level is not open); the tutorial (aim → lock → commit → done, advanced by accepted turns, zooms and locks —
// a first lock straight to commit — and the end of the level, never by unlock, undo or redo, never back;
// `tutorial.dismiss` → done); progress and mode digested but never the tutorial step; a fresh play resets the crystal
// state, the preview, the grabbed ring, the inspection and the orbit; the certified plan feeding the hints, the stars
// and the failure explanation; the schema-2 payload round trip in every mode reproducing the digest and every damaged
// payload refused with its error; the migration of a schema-1 payload `{"level", "records"}` of every level 1 … 100
// built from its stored witness (`docs/games/starlight-surveyors/levels/NNN.witness.json`: the witness actions without
// the commit, replayed on the opening) through `migrations` (levels 1 … n open, nothing won, campaign, the tutorial's
// first step, the play replayed exactly, the same digest) in 10 groups; a newer schema refused by the chain and the
// engine; reset returns to the opening state. Level facts used (the stored witnesses, read 2026-11-29): level 1's
// certified plan is turn x +1, turn z −1, zoom −1, lock (3 turns and zooms; gimbal y fixed); the commit of an opening
// fails `unfinished` (nothing locked); levels 1 … 3 carry the tutorial; the daily level of 2026-11-29 is 89 ((332 × 9)
// mod 100 + 1), of 2026-01-01 level 1 and of 2028-02-29 level 2; band 5 plans have 7 turns and zooms. No random source:
// every input is fixed (the feature's seed 2_545 is not needed). Explicit types, plain loops, no nested closure
// literals, no wall-clock asserts. Modelled on feature 535's CrystalQuarryProgressionCoreTests.
// Feature 547 (R02-G25-07) T-R02G2507-003 (clarification Q5): schema 3 and digest v3, seventeen controls, wins store
// their winning trace (the turns, zooms and locks of the play, an undone detour and a lock taken back by an unlock left
// out, then `.commit`) as a verified result, the schema-3 payload carries the traces and the sound choice and
// round-trips in replay and with the sound on beside the modes, the migration 1 → 2 → 3 of every level (sound off,
// nothing to reconcile), and the refusal of schema 4; the schema-2 `,"tutorial":"lock"}` suffix check is kept (the
// tutorial key still sorts last). The replay, reconciliation-on-restore and sound rules are in
// `StarlightSurveyorsExperienceCoreTests` and `StarlightSurveyorsReconciliationTests`.
import Foundation
@testable import StarlightSurveyorsCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The repository's witness directory, found from this file (five levels up: CoreTests, StarlightSurveyors, the
/// package, Packages).
private let progressionWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/starlight-surveyors/levels", isDirectory: true)

@Suite struct StarlightSurveyorsProgressionCoreTests {
    /// The adapter under test.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The kernel's action.
    typealias Action = StarlightSurveyorsAction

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

    /// The adapter action of a kernel action.
    static func act(_ action: Action) -> ExperienceAction {
        switch action {
        case .turn(let axis, let step): return act("gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case .zoom(let step): return act("zoom.step", [Double(step.rawValue)])
        case .lock: return act("checkpoint.lock")
        case .unlock: return act("checkpoint.unlock")
        case .commit: return act("alignment.commit")
        }
    }

    /// The certified plan's play actions of level `number` (its turns, zooms and locks; the commit not included).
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
        let steps: [Action] = try plan(core.levelNumber) + [.commit]
        for step in steps {
            accepted = core.apply(act(step)) == .accepted && accepted
        }
        return accepted && core.play.stage == .won
    }

    /// A detour on level 1: a turn of gimbal z up (accepted from the opening; the plan turns z down).
    static func detour() -> ExperienceAction { act("gimbal.turn", [2, 1]) }

    /// The daily date 2026-11-29 and its level (89: not a tutorial level, not open on a fresh opening of level 1).
    static func plainDaily() throws -> (date: [Double], level: Int) {
        let date: [Double] = [2026, 11, 29]
        let level: Int = try #require(StarlightSurveyorsProgress.dailyLevel(year: 2026, month: 11, day: 29))
        try #require(level > StarlightSurveyorsTutorialStep.tutorialLevels.upperBound)
        return (date, level)
    }

    /// The schema-1 object `{"level", "records"}` of `core`.
    static func schemaOne(_ core: Core) throws -> [String: Any] {
        let records: Data = try Core.payloadEncoder().encode(core.play.records)
        let recordsObject: Any = try JSONSerialization.jsonObject(with: records)
        return ["level": core.levelNumber, "records": recordsObject]
    }

    /// The stored witness of level `number`, read with the witness decoder.
    static func storedWitness(_ number: Int) throws -> StarlightSurveyorsWitness {
        let name: String = String(format: "%03d.witness.json", number)
        let data: Data = try Data(contentsOf: progressionWitnessDirectory.appendingPathComponent(name))
        return try StarlightSurveyorsWitness.decode(data)
    }

    @Test func theSeventeenControlsAreDeclaredInOrder() {
        #expect(Core.schemaVersion == 3 && Core.digestDomain == "r02-g25.starlight-surveyors.v3")
        let ids: [String] = ["gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock", "alignment.commit",
                             "play.undo", "play.redo", "level.next", "level.select", "mode.daily", "mode.practice",
                             "mode.campaign", "tutorial.dismiss", "replay.start", "replay.step", "replay.stop",
                             "settings.sound"]
        var declared: [String] = []
        for control in Core.controls { declared.append(control.id) }
        #expect(Core.actionIDs == ids && declared == ids && Core.controls.count == 17)
        #expect(Core.controls[0].ranges == [0...2, -1...1] && Core.controls[1].ranges == [-1...1])
        #expect(Core.controls[8].ranges == [1...100])
        #expect(Core.controls[9].ranges == [1...9999, 1...12, 1...31])
        #expect(Core.controls[13].ranges == [1...100] && Core.controls[16].ranges == [0...1])
        let plainIndices: [Int] = [2, 3, 4, 5, 6, 7, 10, 11, 12, 14, 15]
        for index in plainIndices { #expect(Core.controls[index].ranges.isEmpty, "\(Core.controls[index].id)") }
        #expect(Core.migrations.currentVersion == 3)
        #expect(StarlightSurveyorsExperienceRule.locked == "r02-g25.locked")
        #expect(StarlightSurveyorsExperienceRule.date == "r02-g25.date")
        #expect(StarlightSurveyorsExperienceRule.notWhole == "r02-g25.not-whole")
        #expect(StarlightSurveyorsExperienceRule.step == "r02-g25.step")
        #expect(Core.practiceBudget == 24 && StarlightSurveyorsMode.practiceBudget == 24)
        #expect(StarlightSurveyorsLevel.budgets.upperBound == Core.practiceBudget)
    }

    @Test func theProgressionControlsRefuseWhatTheyMust() async throws {
        let core: Core = try await Core.prepare(seed: 0)
        let opening: StateDigest = try Self.digest(core)
        let locked: ActionResult = .rejected(.rule(code: "r02-g25.locked"))
        let date: ActionResult = .rejected(.rule(code: "r02-g25.date"))
        let notWhole: ActionResult = .rejected(.rule(code: "r02-g25.not-whole"))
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
            #expect(copy.play.records == core.play.records, "\(actions[index].control) \(actions[index].values)")
        }
        // A leap year's 29 February is a date.
        var leap: Core = core
        #expect(leap.apply(Self.act("mode.daily", [2028, 2, 29])) == .accepted)
        let leapLevel: Int = try #require(StarlightSurveyorsProgress.dailyLevel(year: 2028, month: 2, day: 29))
        #expect(leapLevel == 2)
        #expect(leap.mode == .daily(level: leapLevel) && leap.levelNumber == leapLevel)
        #expect(!leap.play.canUndo && leap.play.stage == .playing && leap.progress == core.progress)
        // Selecting the open level 1 reopens it fresh in campaign mode, dropping the records.
        var selected: Core = core
        #expect(selected.apply(Self.detour()) == .accepted && selected.play.canUndo)
        #expect(selected.apply(Self.act("level.select", [1])) == .accepted)
        #expect(selected == core && !selected.play.canUndo && selected.play.records == core.play.records)
    }

    @Test func campaignWinsRecordStarsAndOpenTheNextLevel() async throws {
        let actions: [Action] = try Self.plan(1)
        let moves: [StarlightSurveyorsMove] = try Core.generated(number: 1).solution.moves
        let certified: Int = StarlightSurveyorsProgress.certifiedLength(moves)
        #expect(certified == 3 && actions == [.turn(.x, .up), .turn(.z, .down), .zoom(.down), .lock])
        // The plan, then the commit: 3 stars, level 2 opened.
        var core: Core = try await Core.prepare(seed: 0)
        #expect(core.certifiedActionCount == certified && core.mode == .campaign && core.progress.frontier == 1)
        #expect(core.certifiedMoves == moves && core.band == 1)
        for step in actions { #expect(core.apply(Self.act(step)) == .accepted) }
        // The planning actions alone record nothing: only the winning commit does.
        #expect(core.progress.solved.isEmpty && core.progress.frontier == 1)
        #expect(core.apply(Self.act("alignment.commit")) == .accepted)
        #expect(core.play.stage == .won && core.outcome?.code == Core.wonCode)
        // Feature 547: the result carries the winning trace (the certified actions, then the commit), verified.
        let best: StarlightSurveyorsProgress.Result = StarlightSurveyorsProgress.Result(
            actionsSpent: certified, stars: 3, trace: actions + [.commit], verified: true)
        #expect(core.progress.solved[1] == best && core.progress.frontier == 2 && core.progress.stars(of: 1) == 3)
        // level.next: level 2, fresh, campaign, the tutorial at its first step.
        var next: Core = core
        #expect(next.apply(Self.act("level.next")) == .accepted)
        #expect(next.levelNumber == 2 && !next.play.canUndo && next.mode == .campaign)
        #expect(next.crystalFraction(time: 90, reduceMotion: true) == 0 && next.committedAt == nil)
        let secondMoves: [StarlightSurveyorsMove] = try Core.generated(number: 2).solution.moves
        #expect(next.tutorial == .aim && next.certifiedMoves == secondMoves)
        #expect(next.certifiedActionCount == StarlightSurveyorsProgress.certifiedLength(secondMoves))
        #expect(next.certifiedActionCount == 3)
        // level.next from the frontier is refused: no next open level, nothing changes.
        let frontier: Core = next
        #expect(next.apply(Self.act("level.next")) == .rejected(.rule(code: "r02-g25.locked")))
        #expect(next == frontier && next.levelNumber == 2)
        // The frontier: level 2 can be chosen, level 3 cannot.
        #expect(core.apply(Self.act("level.select", [3])) == .rejected(.rule(code: "r02-g25.locked")))
        #expect(core.apply(Self.act("level.select", [2])) == .accepted)
        #expect(core.levelNumber == 2 && core.play.stage == .playing && core.tutorial == .aim)
        // A failed commit records nothing.
        var failed: Core = try Core.opening(number: 1)
        #expect(failed.apply(Self.act("alignment.commit")) == .accepted && failed.play.stage == .failed)
        #expect(failed.progress.solved.isEmpty && failed.progress.frontier == 1)
    }

    @Test func detoursGiveTwoOrOneStarsAndTheBestResultIsKept() async throws {
        let certified: Int = StarlightSurveyorsProgress.certifiedLength(try Core.generated(number: 1).solution.moves)
        // Feature 547: every win of level 1 below stores the same trace, the undone detours (and a lock taken back by
        // an unlock) left out.
        let trace: [Action] = try Self.plan(1) + [.commit]
        let detour: ExperienceAction = Self.detour()
        // One undone turn more than the plan: 2 stars.
        var undone: Core = try await Core.prepare(seed: 0)
        #expect(undone.apply(detour) == .accepted)
        #expect(undone.apply(Self.act("play.undo")) == .accepted)
        #expect(try Self.win(&undone))
        #expect(StarlightSurveyorsProgress.actionsSpent(undone.play) == certified + 1)
        let twoStars: StarlightSurveyorsProgress.Result =
            StarlightSurveyorsProgress.Result(actionsSpent: certified + 1, stars: 2, trace: trace, verified: true)
        #expect(undone.progress.solved[1] == twoStars && undone.progress.frontier == 2)
        // Two undone turns more than the plan: still 2 stars.
        var twice: Core = try await Core.prepare(seed: 0)
        for _ in 0..<2 {
            #expect(twice.apply(detour) == .accepted)
            #expect(twice.apply(Self.act("play.undo")) == .accepted)
        }
        #expect(try Self.win(&twice))
        let twiceResult: StarlightSurveyorsProgress.Result =
            StarlightSurveyorsProgress.Result(actionsSpent: certified + 2, stars: 2, trace: trace, verified: true)
        #expect(twice.progress.solved[1] == twiceResult)
        // Three undone turns more than the plan: 1 star.
        var many: Core = try await Core.prepare(seed: 0)
        for _ in 0..<3 {
            #expect(many.apply(detour) == .accepted)
            #expect(many.apply(Self.act("play.undo")) == .accepted)
        }
        #expect(try Self.win(&many))
        #expect(StarlightSurveyorsProgress.actionsSpent(many.play) == certified + 3)
        let oneStar: StarlightSurveyorsProgress.Result =
            StarlightSurveyorsProgress.Result(actionsSpent: certified + 3, stars: 1, trace: trace, verified: true)
        #expect(many.progress.solved[1] == oneStar)
        // A better result replaces the stored one; a worse one keeps it.
        #expect(many.apply(Self.act("level.select", [1])) == .accepted)
        #expect(try Self.win(&many))
        let best: StarlightSurveyorsProgress.Result = StarlightSurveyorsProgress.Result(
            actionsSpent: certified, stars: 3, trace: trace, verified: true)
        #expect(many.progress.solved[1] == best)
        #expect(many.apply(Self.act("level.select", [1])) == .accepted)
        #expect(many.apply(detour) == .accepted)
        #expect(many.apply(Self.act("play.undo")) == .accepted)
        #expect(try Self.win(&many))
        #expect(many.progress.solved[1] == best && many.progress.frontier == 2)
        // A won play is final: it cannot be undone or committed again, so it is recorded once.
        let recorded: StarlightSurveyorsProgress = many.progress
        #expect(many.apply(Self.act("play.undo")) == .rejected(.rule(code: "r02-g25.stage")))
        #expect(many.apply(Self.act("alignment.commit")) == .rejected(.rule(code: "r02-g25.stage")))
        #expect(many.progress == recorded)
        // A lock and an unlock spend nothing for the stars: lock, unlock, then the plan.
        var locking: Core = try Core.opening(number: 1)
        #expect(locking.apply(Self.act("checkpoint.lock")) == .accepted)
        #expect(locking.apply(Self.act("checkpoint.unlock")) == .accepted)
        #expect(try Self.win(&locking))
        #expect(locking.progress.solved[1] == best)
        // The winning plan undone and redone without the commit is no win.
        var plain: Core = try Core.opening(number: 1)
        for step in try Self.plan(1) { #expect(plain.apply(Self.act(step)) == .accepted) }
        #expect(plain.apply(Self.act("play.undo")) == .accepted)
        #expect(plain.apply(Self.act("play.redo")) == .accepted && plain.play.stage == .playing)
        #expect(plain.play.report.wins && plain.progress.solved.isEmpty)
        // A failed commit undone and redone commits again to the same failure and records nothing.
        var broken: Core = try Core.opening(number: 1)
        #expect(broken.apply(Self.act("alignment.commit")) == .accepted)
        #expect(broken.apply(Self.act("play.undo")) == .accepted)
        #expect(broken.apply(Self.act("play.redo")) == .accepted && broken.play.stage == .failed)
        #expect(broken.progress.solved.isEmpty)
    }

    @Test func practiceAndDailyFollowTheirRules() async throws {
        var core: Core = try await Core.prepare(seed: 0)
        let certified: StarlightSurveyorsLevel = try Core.level(number: 1)
        // Practice: a copy of the level with the budget raised to 24; a win records nothing and opens nothing.
        #expect(core.apply(Self.act("mode.practice")) == .accepted)
        #expect(core.mode == .practice && core.levelNumber == 1 && !core.play.canUndo)
        #expect(core.play.level.budget == 24 && core.play.actionsLeft == 24 && core.tutorial == .aim)
        #expect(certified.budget != 24)
        let copy: StarlightSurveyorsLevel = core.play.level
        #expect(copy.id == certified.id && copy.seed == certified.seed && copy.difficulty == certified.difficulty)
        #expect(copy.stars == certified.stars && copy.lenses == certified.lenses && copy.near == certified.near)
        #expect(copy.zooms == certified.zooms && copy.zoom == certified.zoom && copy.start == certified.start)
        #expect(copy.turnable == certified.turnable && copy.checkpoints == certified.checkpoints)
        #expect(copy.tutorial == certified.tutorial && copy != certified)
        #expect(try Core.practiceLevel(of: certified) == copy)
        #expect(core.certifiedMoves == (try Core.generated(number: 1).solution.moves))
        let before: StarlightSurveyorsProgress = core.progress
        #expect(try Self.win(&core))
        #expect(core.progress == before && core.progress.solved.isEmpty && core.progress.frontier == 1)
        #expect(core.progress.stars(of: 1) == 0)
        // Campaign returns to the current level when it is open, fresh, with the certified budget.
        #expect(core.apply(Self.act("mode.campaign")) == .accepted)
        #expect(core.mode == .campaign && core.levelNumber == 1 && !core.play.canUndo)
        #expect(core.play.level == certified && core.play.actionsLeft == certified.budget)
        // Daily: the date's level, playable while still locked; level.next from it is refused; a win records the
        // level's best result and stars and opens nothing.
        let (dailyDate, daily): ([Double], Int) = try Self.plainDaily()
        #expect(daily == 89 && !core.progress.isOpen(daily))
        #expect(core.apply(Self.act("mode.daily", dailyDate)) == .accepted)
        #expect(core.mode == .daily(level: daily) && core.levelNumber == daily && core.tutorial == .done)
        let dailyCertified: StarlightSurveyorsLevel = try Core.level(number: daily)
        #expect(core.play.level == dailyCertified && !core.progress.isOpen(daily))
        #expect(core.band == StarlightSurveyorsProgress.band(of: daily) && core.band == 5)
        #expect(core.apply(Self.act("level.next")) == .rejected(.rule(code: "r02-g25.locked")))
        let dailyMoves: [StarlightSurveyorsMove] = try Core.generated(number: daily).solution.moves
        #expect(core.certifiedActionCount == StarlightSurveyorsProgress.certifiedLength(dailyMoves))
        #expect(core.certifiedActionCount == 7)
        #expect(try Self.win(&core))
        #expect(core.progress.frontier == 1 && !core.progress.isOpen(daily))
        let result: StarlightSurveyorsProgress.Result = try #require(core.progress.solved[daily])
        #expect(result == StarlightSurveyorsProgress.Result(actionsSpent: 7, stars: 3,
                                                            trace: try Self.plan(daily) + [.commit], verified: true))
        // Campaign from a level that is not open goes to the frontier.
        #expect(core.apply(Self.act("mode.campaign")) == .accepted)
        #expect(core.mode == .campaign && core.levelNumber == 1 && core.play.level == certified)
        // A daily tutorial level carries the tutorial: 2026-01-01 is level 1.
        #expect(StarlightSurveyorsProgress.dailyLevel(year: 2026, month: 1, day: 1) == 1)
        #expect(core.apply(Self.act("mode.daily", [2026, 1, 1])) == .accepted)
        #expect(core.mode == .daily(level: 1) && core.levelNumber == 1 && core.tutorial == .aim)
        // Practice from the daily level practises that level.
        #expect(core.apply(Self.act("mode.practice")) == .accepted)
        #expect(core.mode == .practice && core.levelNumber == 1 && core.play.level.budget == 24)
        // No level is gated by payment: every level's practice copy is playable with budget 24.
        for number in [1, 25, 50, 75, 100] {
            let level: StarlightSurveyorsLevel = try Core.level(number: number)
            let practice: StarlightSurveyorsLevel = try Core.practiceLevel(of: level)
            #expect(practice.budget == 24 && practice.seed == level.seed, "level \(number)")
        }
    }

    @Test func aFreshPlayResetsTheCrystalAndPresentationState() async throws {
        let opening: Core = try await Core.prepare(seed: 0)
        var won: Core = opening
        #expect(try Self.win(&won))
        won.noteShown(time: 1)
        #expect(won.committedAt == 1)
        let controls: [ExperienceAction] = [Self.act("mode.practice"), Self.act("mode.campaign"),
                                            Self.act("mode.daily", [2026, 1, 1]), Self.act("level.select", [1]),
                                            Self.act("level.next")]
        for control in controls {
            var dressed: Core = won
            dressed.inspect(.star(0))
            dressed.grab(.z)
            dressed.setOrbit(StarlightSurveyorsViewOrbit.corners[3])
            dressed.setPreview([.turn(.x, .up)])
            dressed.setQualityTier(2)
            #expect(dressed.apply(control) == .accepted, "\(control.control)")
            #expect(dressed.previewed == nil && dressed.inspected == nil, "\(control.control)")
            #expect(dressed.grabbed == nil, "\(control.control)")
            #expect(dressed.orbit == .authored && dressed.committedAt == nil, "\(control.control)")
            #expect(dressed.crystalFraction(time: 9, reduceMotion: true) == 0, "\(control.control)")
            #expect(dressed.play.stage == .playing && dressed.play.locks.isEmpty, "\(control.control)")
            #expect(dressed.play.pose == dressed.play.level.start, "\(control.control)")
            #expect(dressed.tutorial == StarlightSurveyorsTutorialStep.initial(level: dressed.levelNumber))
            #expect(dressed.qualityTier == 2, "the host's quality tier is kept")
        }
        // Dismissing the tutorial is no new play: the presentation and the crystal state stay.
        var kept: Core = won
        kept.setOrbit(StarlightSurveyorsViewOrbit.corners[3])
        kept.inspect(.star(0))
        kept.grab(.y)
        #expect(kept.apply(Self.act("tutorial.dismiss")) == .accepted)
        #expect(kept.committedAt == 1 && kept.inspected == .star(0) && kept.orbit != .authored && kept.grabbed == .y)
        #expect(kept.play == won.play && kept.tutorial == .done)
        // Reset and restore also return the presentation to its defaults.
        var reset: Core = kept
        reset.reset()
        #expect(reset.orbit == .authored && reset.inspected == nil && reset.grabbed == nil && reset == opening)
        let restored: Core = try Core.restore(payload: try kept.snapshotPayload(), seed: 0)
        #expect(restored.orbit == .authored && restored.inspected == nil && restored.grabbed == nil)
        #expect(restored == kept && restored.crystalSettled)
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
        // Presentation values are never digested.
        var dressed: Core = campaign
        dressed.setOrbit(StarlightSurveyorsViewOrbit.corners[0])
        dressed.setQualityTier(1)
        dressed.inspect(.lens(0))
        #expect(try Self.digest(dressed) == campaignDigest && dressed == campaign)
    }

    @Test func theTutorialAdvancesOnActionsAndNeverBack() async throws {
        var core: Core = try await Core.prepare(seed: 0)
        #expect(core.tutorial == .aim && core.tutorial.text.hasPrefix("Aim the observatory"))
        // Dismissing ends it; the step is state (==) and saved, but never digested.
        let digest: StateDigest = try Self.digest(core)
        var dismissed: Core = core
        #expect(dismissed.apply(Self.act("tutorial.dismiss")) == .accepted)
        #expect(dismissed.tutorial == .done && dismissed != core && dismissed.play == core.play)
        #expect(try Self.digest(dismissed) == digest)
        #expect(try dismissed.snapshotPayload() != (try core.snapshotPayload()))
        #expect(dismissed.apply(Self.act("tutorial.dismiss")) == .accepted && dismissed.tutorial == .done)
        // A refused action moves nothing: a turn of the fixed gimbal y.
        var refused: Core = core
        #expect(refused.apply(Self.act("gimbal.turn", [1, 1])) == .rejected(.rule(code: "r02-g25.action")))
        #expect(refused.tutorial == .aim)
        // A first lock goes from aim straight to commit; an unlock never moves it back.
        var locking: Core = core
        #expect(locking.apply(Self.act("checkpoint.lock")) == .accepted && locking.tutorial == .commit)
        #expect(locking.apply(Self.act("checkpoint.unlock")) == .accepted && locking.tutorial == .commit)
        #expect(locking.apply(Self.act("play.undo")) == .accepted && locking.tutorial == .commit)
        // From a fresh opening an unlock is refused (nothing locked) and moves nothing.
        var unlocking: Core = core
        #expect(unlocking.apply(Self.act("checkpoint.unlock")) == .rejected(.rule(code: "r02-g25.action")))
        #expect(unlocking.tutorial == .aim)
        // A turn: aim → lock; an undo does not move it back, nor a redo forward.
        #expect(core.apply(Self.detour()) == .accepted)
        #expect(core.play.stage == .playing && core.tutorial == .lock)
        #expect(core.apply(Self.act("play.undo")) == .accepted && core.tutorial == .lock)
        #expect(core.apply(Self.act("play.redo")) == .accepted && core.tutorial == .lock)
        #expect(core.apply(Self.act("play.undo")) == .accepted && core.tutorial == .lock)
        // More turns and zooms keep lock; a lock (the undone one counted afterwards) moves lock → commit.
        #expect(core.apply(Self.act("gimbal.turn", [0, 1])) == .accepted && core.tutorial == .lock)
        #expect(core.apply(Self.act("zoom.step", [-1])) == .accepted && core.tutorial == .lock)
        #expect(core.apply(Self.act("checkpoint.lock")) == .accepted && core.tutorial == .commit)
        #expect(core.apply(Self.act("play.undo")) == .accepted && core.tutorial == .commit)
        #expect(core.apply(Self.act("play.redo")) == .accepted && core.tutorial == .commit)
        // The end of the level ends it: a commit (failing here, as the pose is not the plan's) goes to done.
        #expect(core.apply(Self.act("alignment.commit")) == .accepted)
        #expect(core.play.stage == .won || core.play.stage == .failed)
        #expect(core.tutorial == .done)
        // The scripted witness play of each tutorial level goes aim → lock → commit → done.
        for number in StarlightSurveyorsTutorialStep.tutorialLevels {
            var scripted: Core = try Core.opening(number: number)
            var steps: [StarlightSurveyorsTutorialStep] = [scripted.tutorial]
            for action in try Self.plan(number) + [.commit] {
                #expect(scripted.apply(Self.act(action)) == .accepted, "level \(number)")
                if steps.last != scripted.tutorial { steps.append(scripted.tutorial) }
            }
            #expect(steps == [.aim, .lock, .commit, .done], "level \(number)")
            #expect(scripted.play.stage == .won, "level \(number)")
        }
        // A commit moves any step straight to done: the failing commit from a fresh opening goes aim → done; the undo
        // that retries does not bring it back; a redo that commits again ends a step restored as aim.
        var broken: Core = try Core.opening(number: 1)
        #expect(broken.apply(Self.act("alignment.commit")) == .accepted)
        #expect(broken.play.stage == .failed && broken.tutorial == .done)
        #expect(broken.apply(Self.act("play.undo")) == .accepted)
        #expect(broken.play.stage == .playing && broken.tutorial == .done)
        let brokenText: String = String(decoding: try broken.snapshotPayload(), as: UTF8.self)
        #expect(brokenText.hasSuffix(",\"tutorial\":\"done\"}"))
        let aimText: String = brokenText.replacingOccurrences(of: "\"tutorial\":\"done\"", with: "\"tutorial\":\"aim\"")
        var redone: Core = try Core.restore(payload: Data(aimText.utf8), seed: 0)
        #expect(redone.tutorial == .aim && redone.play == broken.play && redone.play.canRedo)
        #expect(redone.apply(Self.act("play.redo")) == .accepted)
        #expect(redone.play.stage == .failed && redone.tutorial == .done)
        // Choosing a level or a mode restarts the step of that level; a level without the tutorial starts done.
        #expect(broken.apply(Self.act("mode.practice")) == .accepted && broken.tutorial == .aim)
        for number in 1...5 {
            let opening: Core = try Core.opening(number: number)
            let expected: StarlightSurveyorsTutorialStep = number <= 3 ? .aim : .done
            #expect(opening.tutorial == expected && StarlightSurveyorsTutorialStep.initial(level: number) == expected)
            #expect(opening.play.level.tutorial == (number <= 3))
        }
        var plain: Core = try Core.opening(number: 4)
        let plainFirst: Action = try #require(try Self.plan(4).first)
        #expect(plain.apply(Self.act(plainFirst)) == .accepted && plain.tutorial == .done)
        // The step is saved and restored.
        var saved: Core = try await Core.prepare(seed: 0)
        #expect(saved.apply(Self.detour()) == .accepted)
        let payload: Data = try saved.snapshotPayload()
        #expect(String(decoding: payload, as: UTF8.self).hasSuffix(",\"tutorial\":\"lock\"}"))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored == saved && restored.tutorial == .lock)
    }

    @Test func theCertifiedPlanFeedsTheHintsAndTheFailureText() async throws {
        // At the opening the exact hint is the certified plan's first move; the hint never changes the state.
        let core: Core = try await Core.prepare(seed: 0)
        let first: StarlightSurveyorsMove = try #require(core.certifiedMoves.first)
        #expect(first == .turn(.x, .up))
        let hint: StarlightSurveyorsHint = try #require(core.hint(level: 3))
        #expect(hint.action == .turn(.x, .up) && hint.kind == .turn && hint.level == 3)
        #expect(core.hint(level: 3) == StarlightSurveyorsHints.hint(level: 3, play: core.play,
                                                                    certified: core.certifiedMoves))
        #expect(core.failureExplanation == nil)
        // Following the hints (every move of the plan, its lock included), then the commit, wins in the certified
        // length with 3 stars.
        var followed: Core = core
        for _ in 0..<core.certifiedMoves.count {
            let next: StarlightSurveyorsHint = try #require(followed.hint(level: 3))
            let action: Action = try #require(next.action)
            #expect(followed.apply(Self.act(action)) == .accepted)
        }
        let commit: StarlightSurveyorsHint = try #require(followed.hint(level: 1))
        #expect(commit.kind == .commit && commit.action == .commit)
        #expect(followed.apply(Self.act("alignment.commit")) == .accepted && followed.play.stage == .won)
        #expect(followed.hint(level: 1) == nil && followed.progress.stars(of: 1) == 3)
        #expect(StarlightSurveyorsProgress.actionsSpent(followed.play) == core.certifiedActionCount)
        // A failed commit is explained and its hint is the retry advice.
        var failed: Core = core
        #expect(failed.apply(Self.act("alignment.commit")) == .accepted && failed.play.stage == .failed)
        let explanation: StarlightSurveyorsFailureExplanation = try #require(failed.failureExplanation)
        #expect(explanation.text.hasSuffix(StarlightSurveyorsFailureExplanation.advice))
        #expect(explanation.text.hasPrefix("Checkpoint 1 not locked"))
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
        #expect(campaign.levelNumber == 2 && campaign.tutorial == .aim)
        // Practice: a turn on the practice copy.
        var practice: Core = try await Core.prepare(seed: 0)
        #expect(practice.apply(Self.act("mode.practice")) == .accepted)
        #expect(practice.apply(Self.detour()) == .accepted)
        // Daily: the first certified action of the date's level.
        let (dailyDate, dailyLevel): ([Double], Int) = try Self.plainDaily()
        var daily: Core = try await Core.prepare(seed: 0)
        #expect(daily.apply(Self.act("mode.daily", dailyDate)) == .accepted)
        let dailyFirst: Action = try #require(try Self.plan(dailyLevel).first)
        #expect(daily.apply(Self.act(dailyFirst)) == .accepted)
        // Feature 547: a replay of the won level 1 after one step, and the sound on, beside the modes.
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
            #expect(try restored.snapshotPayload() == payload, "\(core.mode)")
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
        let certified: Int = StarlightSurveyorsProgress.certifiedLength(try Core.generated(number: 1).solution.moves)
        // Feature 547: each result carries its trace (the certified actions, then the commit) and its verification.
        let traceText: String = String(decoding: try Core.payloadEncoder().encode(try Self.plan(1) + [.commit]),
                                       as: UTF8.self)
        let wonEntry: String = "{\"actionsSpent\":\(certified),\"level\":1,\"stars\":3,\"trace\":" + traceText
            + ",\"verified\":true}"
        let progressText: String = "\"progress\":{\"frontier\":2,\"solved\":[" + wonEntry + "]}"
        #expect(campaignText.contains(progressText))
        #expect(campaignText.contains(",\"sound\":false,\"tutorial\":\"aim\"}"))
        let replayText: String = String(decoding: try replay.snapshotPayload(), as: UTF8.self)
        #expect(replayText.hasPrefix("{\"level\":1,\"mode\":{\"level\":1,\"mode\":\"replay\"},"))
        let soundText: String = String(decoding: try sounding.snapshotPayload(), as: UTF8.self)
        #expect(soundText.contains(",\"sound\":true,\"tutorial\":\"aim\"}"))
        #expect(campaignText.hasPrefix("{\"level\":2,\"mode\":{\"mode\":\"campaign\"},"))
        #expect(campaignText.hasSuffix(",\"tutorial\":\"aim\"}"))
        let dailyText: String = String(decoding: try daily.snapshotPayload(), as: UTF8.self)
        let dailyPrefix: String = "{\"level\":\(dailyLevel),\"mode\":{\"level\":\(dailyLevel)"
        #expect(dailyText.hasPrefix(dailyPrefix + ",\"mode\":\"daily\"},"))
        // Damaged: a daily mode naming another level or level 0, a daily mode without its level, an unknown mode, an
        // invalid frontier, invalid stars, a count below 1, a won level outside 1 … 100 or listed twice, an unknown
        // tutorial step, progress of the wrong type, missing records.
        let otherPrefix: String = "{\"level\":\(dailyLevel),\"mode\":{\"level\":\(dailyLevel - 1)"
        let otherDaily: Data = Data(dailyText.replacingOccurrences(of: dailyPrefix, with: otherPrefix).utf8)
        let zeroPrefix: String = "{\"level\":\(dailyLevel),\"mode\":{\"level\":0"
        let zeroDaily: Data = Data(dailyText.replacingOccurrences(of: dailyPrefix, with: zeroPrefix).utf8)
        let noDailyLevel: Data = Data(dailyText.replacingOccurrences(of: "\"mode\":{\"level\":\(dailyLevel),",
                                                                     with: "\"mode\":{").utf8)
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
        let twiceWon: Data = Data(campaignText.replacingOccurrences(of: "[" + wonEntry + "]",
                                                                    with: "[" + wonEntry + "," + wonEntry + "]").utf8)
        let badStep: Data = Data(campaignText.replacingOccurrences(of: "\"tutorial\":\"aim\"",
                                                                   with: "\"tutorial\":\"later\"").utf8)
        let badProgress: Data = Data(campaignText.replacingOccurrences(of: progressText,
                                                                       with: "\"progress\":7").utf8)
        let noRecords: Data = Data("{\"level\":2,\"mode\":{\"mode\":\"campaign\"},\(progressText)}".utf8)
        let damaged: [Data] = [otherDaily, zeroDaily, noDailyLevel, unknownMode, badFrontier, farFrontier, badStars,
                               noStars, badSpent, badWonLevel, twiceWon, badStep, badProgress, noRecords]
        let campaignPayload: Data = try campaign.snapshotPayload()
        let dailyPayload: Data = try daily.snapshotPayload()
        for payload in damaged {
            #expect(payload != campaignPayload && payload != dailyPayload)
            #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) { try Core.restore(payload: payload, seed: 0) }
        }
        // A level outside 1 … 100 in an otherwise valid payload.
        let farLevel: Data = Data(campaignText.replacingOccurrences(of: "{\"level\":2,", with: "{\"level\":101,").utf8)
        #expect(throws: StarlightSurveyorsRestoreRefusal.levelNumber(101)) {
            try Core.restore(payload: farLevel, seed: 0)
        }
        let zeroLevel: Data = Data(campaignText.replacingOccurrences(of: "{\"level\":2,", with: "{\"level\":0,").utf8)
        #expect(throws: StarlightSurveyorsRestoreRefusal.levelNumber(0)) {
            try Core.restore(payload: zeroLevel, seed: 0)
        }
        // A trace the kernel refuses: level 2's records restored as level 3 (record 0 names another seed).
        let otherTrace: Data = Data(campaignText.replacingOccurrences(of: "{\"level\":2,",
                                                                      with: "{\"level\":3,").utf8)
        #expect(throws: StarlightSurveyorsRestoreRefusal.kernel(.malformed("seed 0"))) {
            try Core.restore(payload: otherTrace, seed: 0)
        }
        // A practice trace restored in campaign mode breaks the chain (the practice copy is another level).
        let practiceText: String = String(decoding: try practice.snapshotPayload(), as: UTF8.self)
        let practiceAsCampaign: Data = Data(practiceText.replacingOccurrences(of: "\"mode\":\"practice\"",
                                                                              with: "\"mode\":\"campaign\"").utf8)
        #expect(throws: StarlightSurveyorsRestoreRefusal.kernel(.malformed("chain 0"))) {
            try Core.restore(payload: practiceAsCampaign, seed: 0)
        }
        // A schema-1 object is no schema-3 payload (the engine migrates it first).
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
            try Core.restore(payload: Data("{\"level\":2,\"records\":[]}".utf8), seed: 0)
        }
        // A payload without the tutorial key starts the tutorial at the level's first step.
        let noStep: Data = Data(campaignText.replacingOccurrences(of: ",\"tutorial\":\"aim\"", with: "").utf8)
        #expect(noStep != campaignPayload)
        let restoredNoStep: Core = try Core.restore(payload: noStep, seed: 0)
        #expect(restoredNoStep == campaign)
    }

    @Test func aSchemaOnePayloadMigratesAndANewerSchemaIsRefused() async throws {
        // Level 2 after its first three certified actions (turn y +1, turn z −1, lock): the tutorial has advanced to
        // commit, which schema 1 did not save.
        var core: Core = try await Core.prepare(seed: 1)
        #expect(core.levelNumber == 2)
        let actions: [Action] = try Self.plan(2)
        #expect(actions == [.turn(.y, .up), .turn(.z, .down), .lock, .zoom(.down), .lock])
        for action in actions.prefix(3) { #expect(core.apply(Self.act(action)) == .accepted) }
        #expect(core.tutorial == .commit)
        let schemaOne: [String: Any] = try Self.schemaOne(core)
        let migrated: [String: Any] = try Core.migratedToSchemaThree(try Core.migratedToSchemaTwo(schemaOne))
        let chained: [String: Any] = try Core.migrations.migrate(schemaOne, from: 1)
        let data: Data = try JSONSerialization.data(withJSONObject: migrated, options: [.sortedKeys])
        let chainedData: Data = try JSONSerialization.data(withJSONObject: chained, options: [.sortedKeys])
        #expect(data == chainedData)
        let restored: Core = try Core.restore(payload: data, seed: 1)
        #expect(restored.levelNumber == 2 && restored.play == core.play && restored.mode == .campaign)
        #expect(restored.progress.frontier == 2 && restored.progress.solved.isEmpty)
        #expect(restored.progress.isOpen(1) && restored.progress.isOpen(2) && !restored.progress.isOpen(3))
        #expect(restored.tutorial == .aim && restored.tutorial == StarlightSurveyorsTutorialStep.initial(level: 2))
        // Feature 547: the migration 2 → 3 sets the sound off; nothing to reconcile.
        #expect(migrated["sound"] as? Bool == false && !restored.soundOn && restored.reconciliationDropped == 0)
        // The tutorial step is not digested, so the migrated state digests as the saved one.
        #expect(try Self.digest(restored) == Self.digest(core))
        // A schema-1 object that is not one is refused.
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) { try Core.migratedToSchemaTwo(["level": "2"]) }
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) { try Core.migratedToSchemaTwo(["level": 2]) }
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
            try Core.migratedToSchemaTwo(["level": 2, "records": 5])
        }
        // A schema-1 level outside 1 … 100 migrates and is refused by restore as the level number.
        let far: [String: Any] = try Core.migratedToSchemaTwo(["level": 101, "records": [Any]()])
        let farData: Data = try JSONSerialization.data(withJSONObject: far, options: [.sortedKeys])
        #expect(throws: StarlightSurveyorsRestoreRefusal.levelNumber(101)) {
            try Core.restore(payload: farData, seed: 0)
        }
        // A newer schema is refused by the chain.
        #expect(Core.schemaVersion == 3)
        #expect(throws: MigrationError.newerVersion(4)) { try Core.migrations.migrate(schemaOne, from: 4) }
    }

    /// SC-R02G2505-005: a schema-1 payload of every level 1 … 100, built from its stored witness (the witness actions
    /// without the commit, played on the opening), migrates to levels 1 … n open, nothing won, campaign, the tutorial's
    /// first step, the same play and the same digest. Ten groups of ten levels. Since feature 547 the chain runs 1 → 2
    /// → 3 (SC-R02G2507-002): the sound off and nothing dropped.
    @Test(arguments: 0..<10) func aSchemaOnePayloadOfEveryLevelMigrates(group: Int) async throws {
        for offset in 1...10 {
            let number: Int = group * 10 + offset
            let witness: StarlightSurveyorsWitness = try Self.storedWitness(number)
            var core: Core = try Core.opening(number: number)
            #expect(witness.number == number && witness.level == core.play.level, "level \(number)")
            for action in witness.actions where action != .commit {
                #expect(core.apply(Self.act(action)) == .accepted, "level \(number)")
            }
            #expect(core.play.report.wins && core.play.stage == .playing, "level \(number)")
            let object: [String: Any] = try Core.migrations.migrate(try Self.schemaOne(core), from: 1)
            let data: Data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            let restored: Core = try Core.restore(payload: data, seed: UInt64(number - 1))
            #expect(restored.levelNumber == number && restored.play == core.play, "level \(number)")
            #expect(restored.mode == .campaign && restored.progress.solved.isEmpty, "level \(number)")
            #expect(restored.progress.frontier == number && restored.progress.isOpen(number), "level \(number)")
            #expect(!restored.progress.isOpen(number + 1), "level \(number)")
            let step: StarlightSurveyorsTutorialStep = number <= 3 ? .aim : .done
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
        let action: ExperienceAction = Self.act(first)
        #expect(engine.handle(control: action.control, values: action.values) == .accepted)
        let played: Core = try #require(engine.core)
        #expect(played.levelNumber == 3 && played.tutorial == .lock)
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
        #expect(migrated.tutorial == .aim && !migrated.soundOn)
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
        #expect(back.apply(Self.act("level.next")) == .rejected(.rule(code: "r02-g25.locked")))
        // A saved progress with every level open makes every level selectable; level.next never wraps past 100.
        var progress: StarlightSurveyorsProgress = StarlightSurveyorsProgress()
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
        let refused: ActionResult = .rejected(.rule(code: "r02-g25.locked"))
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
        #if DEBUG || VISUALCORE_AUTOMATION
        #expect(Core.nextLevel(after: 100) == nil && Core.nextLevel(after: 99) == 100)
        let fromLast: [ScenarioStep] = Core.moveOnEntries(100)
        #expect(fromLast.count == 2 && fromLast[0].result == Core.lockedCode)
        #expect(fromLast[1].action?.control == "level.select" && fromLast[1].action?.values == [1])
        #expect(Core.moveOnEntries(1).count == 1 && Core.moveOnEntries(1)[0].action?.control == "level.next")
        #endif
    }
}
