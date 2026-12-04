// RippleClockworkExperienceCoreTests — feature R03-G02-08 T-R03G0208-015, T-R03G0208-019 and T-R03G0208-023
// (agent I) (FR-R03G0208-001 … 009, 011, 012; SC-R03G0208-001, 004, 006, 007; US1, US3, US4; clarifications 3, 4, 9;
// research D7, D8, D10; contracts/persistence.md). Written before the code it proves.
// - `ExperienceConformance.run` passes all eight checks on seeds 1 … 3; the 14 controls, the digest domain, the schema.
// - The 12 saved states of US1 (built in RippleClockworkSaveTests.swift): the snapshot is the save's bytes, snapshot →
//   restore gives the same digest and save, and restoring twice gives the same digest; reset equals a fresh prepare;
//   undo right after a restore is refused `r03-g02.nothingToUndo` and an action below the stored tick
//   `r03-g02.staleTick`, changing nothing; the settings change the save but never the digest (FR-004); `level.open`
//   of a locked level gives `r03-g02.locked` and a value of 2.5 `r03-g02.not-whole`, digest unchanged (FR-008); the
//   outcome is `level-solved` / `level-failed`; a restore drops a kept solution that no longer solves (counted).
// - Hints (clarification 9): `hint.next` three times makes the play aided; the aided flag survives snapshot →
//   restore (the ladder level does not), so the solve that follows is not recorded unaided; `hint.next` at level 3
//   and on an ended play is accepted and stays capped.
// - Offline completion (SC-004, SC-006): the 100 catalog witnesses played through the core (`level.open`, a
//   `dial.turn` or `selector.shift` per witness move, `play.commit`) solve 100 of 100 levels and keep 100 solutions
//   that reconcile with 0 dropped; the final save is at most 65,536 bytes and round-trips; save plus restore is
//   measured and printed `PROBE offline-completion 100/100 bytes=<n> ms=<m>` (never asserted). The honest worst case
//   (each level's whole budget spent, budget + 1 actions kept) fits and is printed `PROBE worst-case-save bytes=<n>`.
// - Watching rc-001, rc-041 and rc-081 (one dial; a dial and a selector; three dials and two selectors): "Step p of n"
//   at every step, the kept solution ends solved, `r03-g02.watch-end` past the end, `r03-g02.watching` for a play
//   action and for `hint.next`, `r03-g02.no-solution` without a kept solution; stop restores the digest and the save
//   exactly (SC-007).
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probe.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
@testable import RippleClockworkCore
@testable import RippleClockworkScene

@Suite struct RippleClockworkExperienceCoreTests {
    typealias Core = RippleClockworkExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The control ids in declaration order (research D7).
    static let controlIDs: [String] = ["dial.turn", "dial.set", "selector.shift", "play.undo", "play.redo",
                                       "play.restart", "play.commit", "level.open", "hint.next", "watch.start",
                                       "watch.step", "watch.stop", "settings.tutorial", "settings.clues"]

    /// The digest of `core` (the engine's convention).
    static func digest(_ core: Core) throws -> String {
        try ClockSaveStates.digest(core)
    }

    /// `core` restored from its own snapshot payload.
    static func roundTripped(_ core: Core) throws -> Core {
        try Core.restore(payload: try core.snapshotPayload(), seed: 0)
    }

    /// The rule code of a refusal: "action.rule." and `code`.
    static func rule(_ code: String) -> String {
        "action.rule." + code
    }

    /// The kept solution of level `id` in `save`.
    static func kept(_ save: RippleClockworkSave, _ id: String) throws -> ClockKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw ClockStateError.missing("kept solution \(id)")
    }

    /// The state a fresh play of `level` reaches after `actions` (refused actions leave it unchanged).
    static func replayed(_ actions: [RippleClockworkAction], on level: RippleClockworkLevel) -> RippleClockworkState {
        var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    // MARK: - Contract (T-015)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: ClockSaveStates.experienceID))
        // On the fresh rc-001 (one dial of 16 steps, no selector, no volume; its start does not solve): every action
        // is accepted (the commit is blocked by a missed node, which is an accepted action).
        let actions: [ScriptedAction] = [ScriptedAction("dial.turn", [0, 1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("dial.set", [0, 1]),
                                         ScriptedAction("hint.next"), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [2]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("dial.turn", [0, 0]),
                                          ScriptedAction("dial.turn", [0, 0.5]), ScriptedAction("dial.set", [2, 0]),
                                          ScriptedAction("dial.set", [0, 16]),
                                          ScriptedAction("selector.shift", [0, 1]),
                                          ScriptedAction("selector.shift", [0, 0]),
                                          ScriptedAction("settings.clues", [1.5]),
                                          ScriptedAction("dial.turn", [0]), ScriptedAction("bogus")]
        let plan: ConformancePlan = ConformancePlan(seeds: [1, 2, 3], stepsPerSegment: 2, actions: actions,
                                                    rejected: rejected)
        let report: ConformanceReport = await ExperienceConformance.run(Core.self, id: id, plan: plan)
        #expect(report.entries.count == ConformanceCheck.allCases.count)
        for entry in report.entries {
            if !entry.passed { print("conformance", entry.check, entry.detail) }
            #expect(entry.passed, "every conformance check passes")
        }
    }

    @Test func theControlsTheDomainAndTheSchema() {
        #expect(Core.digestDomain == "r03-g02.ripple-clockwork.v2")
        #expect(Core.migrations.currentVersion == 2 && RippleClockworkSave.schema == 2)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs)
        guard Core.controls.count == 14 else { return }
        #expect(Core.controls[0].ranges == [0...2, -63...63])
        #expect(Core.controls[1].ranges == [0...2, 0...63])
        #expect(Core.controls[2].ranges == [0...1, -1...1])
        #expect(Core.controls[7].ranges == [1...100] && Core.controls[9].ranges == [1...100])
        #expect(Core.controls[12].ranges == [0...1] && Core.controls[13].ranges == [0...2])
        let plain: [Int] = [3, 4, 5, 6, 8, 10, 11]
        for index in plain { #expect(Core.controls[index].ranges.isEmpty, "\(Self.controlIDs[index])") }
    }

    @Test func aFreshPrepareOpensLevelOneForEverySeed() async throws {
        let one: RippleClockworkLevel = try ClockSaveStates.entry("rc-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "rc-001" && core.save.play == RippleClockworkPlay(level: one).state)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.watchText == nil)
            #expect(core.dropped == 0 && core.hintLevel == 0 && !core.aided)
        }
    }

    // MARK: - Save and restore (T-015)

    /// One case per state (X-R03-G02, 2026-12-03): two restores of a deep state cost up to about 4 s in a debug build,
    /// and the time allowance applies to each case, so one loop over all twelve no longer meets it under the load of
    /// a full parallel simulator run.
    @Test(arguments: ClockSaveStates.names)
    func snapshotThenRestoreKeepsTheDigestForTheTwelveStates(_ name: String) async throws {
        #expect(try await ClockSaveStates.states().count == 12)
        do {
            let named: ClockNamedState = try await ClockSaveStates.state(name)
            let core: Core = named.driver.core
            let payload: Data = try core.snapshotPayload()
            #expect(payload == core.save.encoded(), "\(named.name): the snapshot is the save")
            let once: Core = try Core.restore(payload: payload, seed: 0)
            let twice: Core = try Core.restore(payload: payload, seed: 7)
            let expected: String = try Self.digest(core)
            #expect(try Self.digest(once) == expected, "\(named.name) restore keeps the digest")
            #expect(try Self.digest(twice) == expected, "\(named.name) restore is pure")
            #expect(once.save == core.save && once.dropped == 0, "\(named.name) restores the save")
            #expect(once.aided == core.aided, "\(named.name) restores the aided flag")
            #expect(once.hintLevel == 0, "\(named.name): the ladder level is not saved")
            #expect(once.watchPosition == nil, "\(named.name) restores into play mode")
            #expect(try once.snapshotPayload() == payload, "\(named.name) snapshot of the restore")
            print("PROBE state-digest \(named.name) \(expected)")
        }
    }

    @Test func theAidedFlagIsInTheDigest() async throws {
        let fresh: Core = try await ClockSaveStates.state("fresh").driver.core
        let aided: Core = try await ClockSaveStates.state("aided").driver.core
        #expect(aided.aided && !fresh.aided)
        #expect(try Self.digest(aided) != Self.digest(fresh), "the aided flag decides a future progress fact")
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: ClockNamedState = try await ClockSaveStates.state("mid-rc-081")
        let lastTick: Int = mid.driver.core.save.play.lastTick
        #expect(lastTick > 0)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        let before: String = try Self.digest(restored)
        var driver: ClockCoreDriver = ClockCoreDriver(core: restored, tick: lastTick - 1)
        #expect(driver.act("play.undo").code == Self.rule("r03-g02.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g02.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        var stale: Core = restored
        let old: ExperienceAction = ExperienceAction(control: "dial.turn", values: [0, 1], step: lastTick - 1)
        #expect(stale.apply(old).code == Self.rule("r03-g02.staleTick"))
        #expect(try Self.digest(stale) == before)
        // The step counter continues from the stored tick: a normal action is accepted, and then undo works.
        var next: ClockCoreDriver = ClockCoreDriver(core: restored, tick: lastTick)
        try next.must("dial.turn", [0, 1])
        #expect(next.core.save.play.movesSpent == 3)
        try next.must("play.undo")
        #expect(try Self.digest(next.core) == before)
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-rc-081", "all-100", "clues-off", "aided", "blocked-volume"]
        for name in names {
            var core: Core = try await ClockSaveStates.state(name).driver.core
            core.reset()
            #expect(try Self.digest(core) == Self.digest(fresh), "\(name) reset digest")
            #expect(core.save == fresh.save && core.watchPosition == nil && core.dropped == 0, "\(name) reset")
            #expect(core.hintLevel == 0 && !core.aided, "\(name) reset clears the ladder")
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: ClockCoreDriver = ClockCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let payload: Data = try driver.core.snapshotPayload()
        try driver.must("settings.tutorial", [0])
        #expect(!driver.core.save.settings.tutorial)
        #expect(try driver.core.snapshotPayload() != payload)
        #expect(try Self.digest(driver.core) == digest)
        let values: [Double] = [1, 2, 0]
        let expected: [Choice] = [.on, .off, .system]
        for index in 0..<values.count {
            try driver.must("settings.clues", [values[index]])
            #expect(driver.core.save.settings.clues == expected[index])
            #expect(try Self.digest(driver.core) == digest, "clues \(values[index])")
        }
        try driver.must("settings.tutorial", [1])
        #expect(driver.core.save.settings == GuideSettings.standard)
        #expect(try driver.core.snapshotPayload() == payload)
    }

    @Test func lockedAndNotWholeRequestsAreRefusedWithTheDigestUnchanged() async throws {
        var driver: ClockCoreDriver = ClockCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: RippleClockworkSave = driver.core.save
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g02.locked"))
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g02.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g02.not-whole"))
        #expect(driver.act("dial.set", [0, 7.5]).code == Self.rule("r03-g02.not-whole"))
        #expect(driver.act("dial.turn", [0.5, 1]).code == Self.rule("r03-g02.not-whole"))
        #expect(driver.act("selector.shift", [0, 0.5]).code == Self.rule("r03-g02.not-whole"))
        #expect(driver.act("dial.turn", [0, 0]).code == Self.rule("r03-g02.invalidAmount"))
        #expect(driver.act("dial.set", [0, 16]).code == Self.rule("r03-g02.stepOutOfRange"))
        #expect(driver.act("dial.set", [2, 0]).code == Self.rule("r03-g02.unknownControl"))
        #expect(driver.act("selector.shift", [0, 1]).code == Self.rule("r03-g02.unknownControl"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        #expect(try await ClockSaveStates.state("fresh").driver.core.outcome == nil)
        #expect(try await ClockSaveStates.state("blocked-node").driver.core.outcome == nil)
        #expect(try await ClockSaveStates.state("blocked-volume").driver.core.outcome == nil)
        #expect(try await ClockSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
        #expect(try await ClockSaveStates.state("out-of-moves").driver.core.outcome?.code == "level-failed")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        let solved: Core = try await ClockSaveStates.state("solved").driver.core
        var edited: Any = try RippleClockworkSaveTests.object(solved.save.encoded())
        // A lone commit at the start does not solve rc-001.
        let commitOnly: [Any] = [["commit": ["tick": 1]]]
        edited = try RippleClockworkSaveTests.edited(edited, path: ["kept", "0", "actions"], op: "set",
                                                     newValue: commitOnly)
        edited = try RippleClockworkSaveTests.edited(edited, path: ["kept", "0", "moves"], op: "set", newValue: 0)
        let payload: Data = try RippleClockworkSaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(RippleClockworkSaveTests.decoded(payload, catalog) == .failure(.badSolution("rc-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    // MARK: - Hints and the aided flag (T-015, clarification 9)

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: ClockCurriculumEntry = try ClockSaveStates.entry("rc-001")
        var driver: ClockCoreDriver = ClockCoreDriver(core: try await Core.prepare(seed: 0))
        let levels: [Int] = [1, 2, 3]
        for level in levels {
            try driver.must("hint.next")
            #expect(driver.core.hintLevel == level, "hint level \(level)")
        }
        #expect(driver.core.aided && driver.core.save.aided)
        // At level 3 the ladder is capped; the action is still accepted.
        try driver.must("hint.next")
        #expect(driver.core.hintLevel == 3 && driver.core.aided)
        let restored: Core = try Self.roundTripped(driver.core)
        #expect(restored.aided && restored.save.aided && restored.hintLevel == 0)
        var next: ClockCoreDriver = ClockCoreDriver(core: restored, tick: driver.tick)
        try next.playWitness(first)
        #expect(next.core.hintLevel == 0 && next.core.aided, "a move resets the ladder level, never the flag")
        try next.must("play.commit")
        #expect(next.core.save.play.status == .solved)
        #expect(next.core.save.progress.solved == ["rc-001"])
        #expect(!next.core.save.progress.unaided.contains("rc-001"), "an aided solve is not recorded unaided")
        // On the ended play a hint is accepted and stays capped.
        try next.must("hint.next")
        try next.must("hint.next")
        try next.must("hint.next")
        try next.must("hint.next")
        #expect(next.core.hintLevel == 3)
        // Opening a level starts a new, unaided play.
        try next.must("level.open", [2])
        #expect(!next.core.aided && !next.core.save.aided && next.core.hintLevel == 0)
        // The same solve without hints is unaided.
        var plain: ClockCoreDriver = ClockCoreDriver(core: try await Core.prepare(seed: 0))
        try plain.solve(first)
        #expect(plain.core.save.progress.unaided == ["rc-001"])
    }

    @Test func aRestartKeepsTheAidedFlag() async throws {
        var driver: ClockCoreDriver = try await ClockSaveStates.state("aided").driver
        try driver.must("dial.turn", [0, 1])
        try driver.must("play.restart")
        #expect(driver.core.aided && driver.core.hintLevel == 0)
    }

    // MARK: - Offline completion (T-019)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: ClockCoreDriver = ClockCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            solvedLevels += 1
        }
        let save: RippleClockworkSave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(ClockLevelList(progress: save.progress).allSolved)
        for entry in catalog.entries {
            let solution: ClockKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.moves == entry.moveCount, "\(entry.level.id) kept moves")
            #expect(ClockSolutions.verifies(solution, level: entry.level), "\(entry.level.id) replays to a solve")
        }
        let reconciled: (kept: [ClockKeptSolution], dropped: Int) = ClockSolutions.reconcile(save.kept,
                                                                                              catalog: catalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let elapsed: Duration = clock.now - start
        #expect(payload.count <= RippleClockworkSave.maxBytes, "the largest save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(RippleClockworkSaveTests.decoded(payload, catalog) == .success(save))
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        let ms: Double = Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))")
    }

    /// FR-R03G0208-011, SC-R03G0208-006: the honest worst case. Every level is solved spending its whole budget:
    /// no-op whole turns of its widest dial (by +steps, one move each, so an odd remainder needs no pair), then the
    /// witness, then a commit, so each kept solution has budget + 1 actions. The save must still fit 64 KiB.
    @Test func theHonestWorstCaseSaveFits() async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        var driver: ClockCoreDriver = ClockCoreDriver(core: try await Core.prepare(seed: 0))
        for entry in catalog.entries {
            let level: RippleClockworkLevel = entry.level
            try driver.must("level.open", [Double(entry.index + 1)])
            var widest: Int = 0
            for dial in 0..<level.dials.count where level.dials[dial].steps > level.dials[widest].steps {
                widest = dial
            }
            let steps: Int = level.dials[widest].steps
            for _ in 0..<(level.budget - entry.moveCount) {
                try driver.must("dial.turn", [Double(widest), Double(steps)])
            }
            try driver.playWitness(entry)
            try driver.must("play.commit")
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
            #expect(driver.core.save.play.movesSpent == level.budget, "\(level.id) spends its whole budget")
        }
        let save: RippleClockworkSave = driver.core.save
        var actions: Int = 0
        for entry in catalog.entries {
            let solution: ClockKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.actions.count == entry.level.budget + 1, "\(entry.level.id) budget + 1 actions")
            actions += solution.actions.count
        }
        #expect(save.kept.count == 100 && ClockSolutions.reconcile(save.kept, catalog: catalog).dropped == 0)
        let payload: Data = try driver.core.snapshotPayload()
        print("PROBE worst-case-save bytes=\(payload.count) actions=\(actions)")
        #expect(payload.count <= RippleClockworkSave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.save == save && restored.dropped == 0)
    }

    // MARK: - Watching (T-023)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: ClockCoreDriver = try await ClockSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 81]
        let dialCounts: [Int] = [1, 1, 3]
        let selectorCounts: [Int] = [0, 1, 2]
        for index in 0..<numbers.count {
            let number: Int = numbers[index]
            let id: String = ClockSaveStates.id(number)
            let level: RippleClockworkLevel = try ClockSaveStates.entry(id).level
            #expect(level.dials.count == dialCounts[index] && level.ratios.count == selectorCounts[index], "\(id)")
            var driver: ClockCoreDriver = all
            let solution: ClockKeptSolution = try Self.kept(driver.core.save, id)
            #expect(ClockSolutions.verifies(solution, level: level), "\(id): the kept solution ends solved")
            #expect(Self.replayed(solution.actions, on: level).status == .solved, "\(id): its replay solves")
            let count: Int = solution.actions.count
            let digest: String = try Self.digest(driver.core)
            let save: Data = driver.core.save.encoded()
            #expect(driver.core.watchPosition == nil && driver.core.watchText == nil)
            try driver.must("watch.start", [Double(number)])
            #expect(driver.core.watchText == "Step 0 of \(count)", "\(id) watching starts at step 0")
            let first: (step: Int, count: Int) = try #require(driver.core.watchPosition)
            #expect(first.step == 0 && first.count == count, "\(id) starts at step 0 of \(count)")
            for step in 1...count {
                try driver.must("watch.step")
                let position: (step: Int, count: Int) = try #require(driver.core.watchPosition)
                #expect(position.step == step && position.count == count, "\(id) position")
                #expect(driver.core.watchText == "Step \(step) of \(count)", "\(id) watching value")
                #expect(try Self.digest(driver.core) == digest, "\(id): watching changes no digest")
            }
            #expect(driver.act("watch.step").code == Self.rule("r03-g02.watch-end"), "\(id) past the end")
            #expect(driver.act("dial.turn", [0, 1]).code == Self.rule("r03-g02.watching"), "\(id) turn")
            #expect(driver.act("dial.set", [0, 1]).code == Self.rule("r03-g02.watching"), "\(id) set")
            #expect(driver.act("selector.shift", [0, 1]).code == Self.rule("r03-g02.watching"), "\(id) shift")
            #expect(driver.act("play.commit").code == Self.rule("r03-g02.watching"), "\(id) commit")
            #expect(driver.act("play.restart").code == Self.rule("r03-g02.watching"), "\(id) restart")
            #expect(driver.act("hint.next").code == Self.rule("r03-g02.watching"), "\(id) hint")
            #expect(driver.core.save.encoded() == save, "\(id): a save while watching is the play left")
            try driver.must("watch.stop")
            #expect(driver.core.watchPosition == nil && driver.core.watchText == nil)
            #expect(try Self.digest(driver.core) == digest, "\(id): stop restores the digest")
            #expect(driver.core.save.encoded() == save, "\(id): stop restores the save")
        }
    }

    @Test func watchingWithoutAKeptSolutionIsRefused() async throws {
        var driver: ClockCoreDriver = ClockCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g02.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g02.not-whole"))
        #expect(!driver.act("watch.step").isAccepted)
        #expect(!driver.act("watch.stop").isAccepted)
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
    }
}
