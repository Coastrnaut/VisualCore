// HarmonicHelixExperienceCoreTests — feature R03-G01-08 T-R03G0108-007, T-R03G0108-011 and T-R03G0108-016 (agent C)
// (FR-R03G0108-001 … 009, 012; SC-R03G0108-001, 004, 006, 007; US1, US3, US4; research D6, D7, D9;
// contracts/persistence.md). Written before the code it proves.
// - `ExperienceConformance.run` passes all eight checks on seeds 1 … 3; the 12 controls, the digest domain, the schema.
// - The 12 saved states of US1 (built in HarmonicHelixSaveTests.swift): the snapshot is the save's bytes, snapshot →
//   restore gives the same digest and save, and restoring twice gives the same digest; reset equals a fresh prepare;
//   undo right after a restore is refused `r03-g01.nothingToUndo` and changes nothing; an action below the stored tick
//   is refused `r03-g01.staleTick`; the settings change the save but never the digest (FR-004); `level.open` of a
//   locked level gives `r03-g01.locked` and a value of 2.5 `r03-g01.not-whole`, digest unchanged (FR-008); the
//   outcome is `level-solved` / `level-failed`; a restore drops a kept solution that no longer solves (counted).
// - Offline completion (SC-004, SC-006): the 100 catalog witnesses played through the core (`level.open`, `dial.set`,
//   `play.commit`) solve 100 of 100 levels and keep 100 solutions that reconcile with 0 dropped; the final save is at
//   most 65,536 bytes and round-trips; save plus restore is measured and printed
//   `PROBE offline-completion 100/100 bytes=<n> ms=<m>` (never asserted).
// - Watching hh-001, hh-041 and hh-061 (1, 2 and 3 spirals): "Step p of n" at every step, the kept solution solves,
//   `r03-g01.watch-end` past the end, `r03-g01.watching` for a play action, `r03-g01.no-solution` without a kept
//   solution; stop restores the digest and the save exactly.
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probe.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
@testable import HarmonicHelixCore
@testable import HarmonicHelixScene

@Suite struct HarmonicHelixExperienceCoreTests {
    typealias Core = HarmonicHelixExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The control ids in declaration order (research D6).
    static let controlIDs: [String] = ["dial.turn", "dial.set", "play.undo", "play.redo", "play.restart",
                                       "play.commit", "level.open", "watch.start", "watch.step", "watch.stop",
                                       "settings.tutorial", "settings.clues"]

    /// The digest of `core` (the engine's convention).
    static func digest(_ core: Core) throws -> String {
        try HelixSaveStates.digest(core)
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
    static func kept(_ save: HelixSave, _ id: String) throws -> HelixKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw HelixStateError.missing("kept solution \(id)")
    }

    // MARK: - Contract (T-007)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: HelixSaveStates.experienceID))
        // On the fresh hh-001 (one dial of 16 steps, start 8, which does not solve): every action is accepted.
        let actions: [ScriptedAction] = [ScriptedAction("dial.turn", [0, 1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("dial.set", [0, 8]),
                                         ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [2]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("dial.turn", [0, 0]),
                                          ScriptedAction("dial.turn", [0, 0.5]), ScriptedAction("dial.set", [5, 0]),
                                          ScriptedAction("dial.set", [0, 16]),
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
        #expect(Core.digestDomain == "r03-g01.harmonic-helix.v2")
        #expect(Core.migrations.currentVersion == 2 && HelixSave.schema == 2)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs)
        guard Core.controls.count == 12 else { return }
        #expect(Core.controls[0].ranges == [0...5, -32...32])
        #expect(Core.controls[1].ranges == [0...5, 0...63])
        #expect(Core.controls[6].ranges == [1...100] && Core.controls[7].ranges == [1...100])
        #expect(Core.controls[10].ranges == [0...1] && Core.controls[11].ranges == [0...2])
        let plain: [Int] = [2, 3, 4, 5, 8, 9]
        for index in plain { #expect(Core.controls[index].ranges.isEmpty, "\(Self.controlIDs[index])") }
    }

    @Test func aFreshPrepareOpensLevelOneForEverySeed() async throws {
        let one: HarmonicHelixLevel = try HelixSaveStates.entry("hh-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "hh-001" && core.save.play == HarmonicHelixPlay(level: one).state)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.dropped == 0)
        }
    }

    // MARK: - Save and restore (T-007)

    @Test func snapshotThenRestoreKeepsTheDigestForTheTwelveStates() async throws {
        let states: [HelixNamedState] = try await HelixSaveStates.states()
        #expect(states.count == 12)
        for named in states {
            let core: Core = named.driver.core
            let payload: Data = try core.snapshotPayload()
            #expect(payload == core.save.encoded(), "\(named.name): the snapshot is the save")
            let once: Core = try Core.restore(payload: payload, seed: 0)
            let twice: Core = try Core.restore(payload: payload, seed: 7)
            let expected: String = try Self.digest(core)
            #expect(try Self.digest(once) == expected, "\(named.name) restore keeps the digest")
            #expect(try Self.digest(twice) == expected, "\(named.name) restore is pure")
            #expect(once.save == core.save && once.dropped == 0, "\(named.name) restores the save")
            #expect(once.watchPosition == nil, "\(named.name) restores into play mode")
            #expect(try once.snapshotPayload() == payload, "\(named.name) snapshot of the restore")
            print("PROBE state-digest \(named.name) \(expected)")
        }
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: HelixNamedState = try await HelixSaveStates.state("mid-hh-023")
        let lastTick: Int = mid.driver.core.save.play.lastTick
        #expect(lastTick > 0)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        let before: String = try Self.digest(restored)
        var driver: HelixCoreDriver = HelixCoreDriver(core: restored, tick: lastTick - 1)
        #expect(driver.act("play.undo").code == Self.rule("r03-g01.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g01.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        var stale: Core = restored
        let old: ExperienceAction = ExperienceAction(control: "dial.turn", values: [0, 1], step: lastTick - 1)
        #expect(stale.apply(old).code == Self.rule("r03-g01.staleTick"))
        #expect(try Self.digest(stale) == before)
        // The step counter continues from the stored tick: a normal action is accepted, and then undo works.
        var next: HelixCoreDriver = HelixCoreDriver(core: restored, tick: lastTick)
        try next.must("dial.turn", [0, 1])
        #expect(next.core.save.play.movesSpent == 5)
        try next.must("play.undo")
        #expect(try Self.digest(next.core) == before)
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-hh-023", "all-100", "clues-off", "watch-left"]
        for name in names {
            var core: Core = try await HelixSaveStates.state(name).driver.core
            core.reset()
            #expect(try Self.digest(core) == Self.digest(fresh), "\(name) reset digest")
            #expect(core.save == fresh.save && core.watchPosition == nil && core.dropped == 0, "\(name) reset")
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: HelixCoreDriver = HelixCoreDriver(core: try await Core.prepare(seed: 0))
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
        #expect(driver.core.save.settings == HelixGuideSettings.standard)
    }

    @Test func lockedAndNotWholeRequestsAreRefusedWithTheDigestUnchanged() async throws {
        var driver: HelixCoreDriver = HelixCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: HelixSave = driver.core.save
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g01.locked"))
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g01.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g01.not-whole"))
        #expect(driver.act("dial.set", [0, 7.5]).code == Self.rule("r03-g01.not-whole"))
        #expect(driver.act("dial.turn", [0.5, 1]).code == Self.rule("r03-g01.not-whole"))
        #expect(driver.act("dial.turn", [0, 0]).code == Self.rule("r03-g01.invalidAmount"))
        #expect(driver.act("dial.set", [0, 16]).code == Self.rule("r03-g01.stepOutOfRange"))
        #expect(driver.act("dial.set", [5, 0]).code == Self.rule("r03-g01.unknownDial"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        #expect(try await HelixSaveStates.state("fresh").driver.core.outcome == nil)
        #expect(try await HelixSaveStates.state("blocked").driver.core.outcome == nil)
        #expect(try await HelixSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
        #expect(try await HelixSaveStates.state("out-of-moves").driver.core.outcome?.code == "level-failed")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        let solved: Core = try await HelixSaveStates.state("solved").driver.core
        let original: Any = try HarmonicHelixSaveTests.object(solved.save.encoded())
        let edited: Any = try HarmonicHelixSaveTests.edited(original, path: ["kept", "0", "moves"], op: "set",
                                                            newValue: 2)
        let payload: Data = try HarmonicHelixSaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(HarmonicHelixSaveTests.decoded(payload, catalog) == .failure(.badSolution("hh-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    // MARK: - Offline completion (T-011)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        var driver: HelixCoreDriver = HelixCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            solvedLevels += 1
        }
        let save: HelixSave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(HelixLevelList(progress: save.progress).allSolved)
        let reconciled: (kept: [HelixKeptSolution], dropped: Int) = HelixSolutions.reconcile(save.kept,
                                                                                             catalog: catalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let elapsed: Duration = clock.now - start
        #expect(payload.count <= HelixSave.maxBytes, "the largest save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(HarmonicHelixSaveTests.decoded(payload, catalog) == .success(save))
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        let ms: Double = Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))")
    }

    /// T-R03G0108-025 (FR-R03G0108-011, SC-R03G0108-006): the honest worst case. Every level is solved spending its
    /// whole budget: no-op turns of the widest dial by −steps, then one set per dial off its target, then a commit,
    /// so each kept solution has budget + 1 actions of the widest form. The save must still fit 64 KiB.
    @Test func theHonestWorstCaseSaveFits() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        var driver: HelixCoreDriver = HelixCoreDriver(core: try await Core.prepare(seed: 0))
        for entry in catalog.entries {
            let level: HarmonicHelixLevel = entry.level
            try driver.must("level.open", [Double(entry.index + 1)])
            var widest: Int = 0
            for dial in 0..<level.dials.count where level.dials[dial].steps > level.dials[widest].steps {
                widest = dial
            }
            var sets: [(dial: Int, step: Int)] = []
            for dial in 0..<level.dials.count where entry.target[dial] != level.dials[dial].start {
                sets.append((dial: dial, step: entry.target[dial]))
            }
            let steps: Int = level.dials[widest].steps
            for _ in 0..<(level.budget - sets.count) {
                try driver.must("dial.turn", [Double(widest), Double(-steps)])
            }
            for set in sets { try driver.must("dial.set", [Double(set.dial), Double(set.step)]) }
            try driver.must("play.commit")
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
        }
        let save: HelixSave = driver.core.save
        var actions: Int = 0
        for kept in save.kept { actions += kept.actions.count }
        #expect(save.kept.count == 100 && HelixSolutions.reconcile(save.kept, catalog: catalog).dropped == 0)
        let payload: Data = try driver.core.snapshotPayload()
        print("PROBE worst-case-save bytes=\(payload.count) actions=\(actions)")
        #expect(payload.count <= HelixSave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.save == save && restored.dropped == 0)
    }

    // MARK: - Watching (T-016)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: HelixCoreDriver = try await HelixSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 61]
        let spirals: [Int] = [1, 2, 3]
        for index in 0..<numbers.count {
            let number: Int = numbers[index]
            let id: String = HelixSaveStates.id(number)
            let level: HarmonicHelixLevel = try HelixSaveStates.entry(id).level
            #expect(level.spirals.count == spirals[index], "\(id) spirals")
            var driver: HelixCoreDriver = all
            let solution: HelixKeptSolution = try Self.kept(driver.core.save, id)
            #expect(HelixSolutions.verifies(solution, level: level), "\(id): the kept solution ends solved")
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
            #expect(driver.act("watch.step").code == Self.rule("r03-g01.watch-end"), "\(id) past the end")
            #expect(driver.act("dial.turn", [0, 1]).code == Self.rule("r03-g01.watching"), "\(id) turn")
            #expect(driver.act("dial.set", [0, 1]).code == Self.rule("r03-g01.watching"), "\(id) set")
            #expect(driver.act("play.commit").code == Self.rule("r03-g01.watching"), "\(id) commit")
            #expect(driver.act("play.restart").code == Self.rule("r03-g01.watching"), "\(id) restart")
            try driver.must("watch.stop")
            #expect(driver.core.watchPosition == nil)
            #expect(try Self.digest(driver.core) == digest, "\(id): stop restores the digest")
            #expect(driver.core.save.encoded() == save, "\(id): stop restores the save")
        }
    }

    @Test func watchingWithoutAKeptSolutionIsRefused() async throws {
        var driver: HelixCoreDriver = HelixCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g01.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g01.not-whole"))
        #expect(!driver.act("watch.step").isAccepted)
        #expect(!driver.act("watch.stop").isAccepted)
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
    }
}
