// HarmonicArchipelagoExperienceCoreTests — feature R03-G04-08 tasks (agent H): T-R03G0408-013, T-R03G0408-017 and
// T-R03G0408-021 (FR-R03G0408-001 … 008, 011; SC-R03G0408-001, 004, 006, 007; US1, US3, US4; clarifications 4, 5;
// research D6, D7, D9, D10; contracts/persistence.md). Written before the code it proves. Mirrors Prism Symphony's
// R03-G03-08 experience core tests.
// - `ExperienceConformance.run` passes every check on seeds 1 … 3; the 15 controls of research D6 in order with their
//   ranges, `actionIDs`, the digest domain, the schema and the migration chain.
// - The 12 saved states of US1 (built in HarmonicArchipelagoSaveTests.swift): the snapshot is the save's bytes,
//   snapshot → restore gives the same digest and save, and restoring twice gives the same digest; reset equals a
//   fresh prepare; undo right after a restore is refused `r03-g04.nothingToUndo` and an action below the stored tick
//   `r03-g04.staleTick`, changing nothing; the settings change the save but never the digest (FR-004); `level.open`
//   of a locked level gives `r03-g04.locked` and 2.5 `r03-g04.not-whole`, digest unchanged (FR-008); a mode or phase
//   control of a one-mode, one-step island gives `r03-g04.fixedIsland`; the outcome is `level-solved` /
//   `level-failed`; a restore drops a kept solution that no longer solves (counted), counterexample 3 included.
// - Hints (clarification 5): `hint.next` three times makes the play aided; the aided flag survives snapshot → restore
//   (the ladder level does not), so the solve that follows is not recorded unaided; `hint.next` at level 3 and on an
//   ended play is accepted and stays capped.
// - Offline completion (SC-004, SC-006): the 100 catalog witnesses played through the core (`level.open`, then
//   `HarmonicArchipelagoReplay.tuneActions` sent as `island.tuneMode` / `island.tunePhase` and `play.commit`) solve
//   100 of 100 levels and keep 100 solutions that reconcile with 0 dropped; the final save is at most 65,536 bytes
//   and round-trips; save plus restore is measured and printed `PROBE offline-completion 100/100 bytes=<n> ms=<m>`
//   (never asserted). The honest worst case of research D10 (each level's whole budget spent, budget + 1 actions
//   kept, the open play left with a blocked touched-volume status, all 8 idea cards seen and the tutorial finished
//   through the public progress API) fits and is printed `PROBE worst-case-save bytes=<n>`.
// - Watching ha-001, ha-041 and ha-081: "Step p of n" at every step, the kept solution ends solved,
//   `r03-g04.watch-end` past the end, `r03-g04.watching` for every play action, `level.open` and `hint.next`,
//   `r03-g04.no-solution` without a kept solution; stop restores the digest and the save exactly (SC-007).
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probes.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
@testable import HarmonicArchipelagoCore
@testable import HarmonicArchipelagoScene

@Suite struct HarmonicArchipelagoExperienceCoreTests {
    typealias Core = HarmonicArchipelagoExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The control ids in declaration order (research D6: 15 ids).
    static let controlIDs: [String] = ["island.tuneMode", "island.tunePhase", "island.setMode", "island.setPhase",
                                       "play.undo", "play.redo", "play.restart", "play.commit", "level.open",
                                       "hint.next", "watch.start", "watch.step", "watch.stop", "settings.tutorial",
                                       "settings.clues"]

    /// The digest of `core` (the engine's convention).
    static func digest(_ core: Core) throws -> String {
        try ArchipelagoSaveStates.digest(core)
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
    static func kept(_ save: HarmonicArchipelagoSave, _ id: String) throws -> ArchipelagoKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw ArchipelagoStateError.missing("kept solution \(id)")
    }

    /// The state a fresh play of `level` reaches after `actions` (refused actions leave it unchanged).
    static func replayed(_ actions: [HarmonicArchipelagoAction],
                         on level: HarmonicArchipelagoLevel) -> HarmonicArchipelagoState {
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    /// Milliseconds of `elapsed`.
    static func milliseconds(_ elapsed: Duration) -> Double {
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    // MARK: - Contract (T-013)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: ArchipelagoSaveStates.experienceID))
        let one: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-001").level
        let island: Int = try ArchipelagoSaveStates.firstAdjustable(one)
        let value: Double = Double(island)
        let start: Double = Double(one.islands[island].startMode)
        let fixed: Double = Double(try ArchipelagoSaveStates.firstFixed(one))
        let islands: Double = Double(one.islands.count)
        // On the fresh ha-001 (its start does not solve, ha-001 has one solving setting): every action is accepted;
        // the set returns the mode to its start, so the commit is blocked, which is an accepted action.
        let actions: [ScriptedAction] = [ScriptedAction("island.tunePhase", [value, 1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("island.setMode", [value, start]),
                                         ScriptedAction("hint.next"), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [2]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("island.tuneMode", [value, 0]),
                                          ScriptedAction("island.tunePhase", [value, 0.5]),
                                          ScriptedAction("island.setMode", [islands, 0]),
                                          ScriptedAction("island.tuneMode", [fixed, 1]),
                                          ScriptedAction("settings.clues", [1.5]),
                                          ScriptedAction("island.tuneMode", [0]), ScriptedAction("bogus")]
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
        #expect(Core.digestDomain == "r03-g04.harmonic-archipelago.v2")
        #expect(Core.migrations.currentVersion == 2 && HarmonicArchipelagoSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        #expect(Core.qualityTiers == 4)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs)
        #expect(Core.actionIDs == Self.controlIDs, "actionIDs are the 15 ids in declaration order")
        guard Core.controls.count == Self.controlIDs.count else { return }
        #expect(Core.controls[0].ranges == [0...7, -1...1] && Core.controls[1].ranges == [0...7, -1...1])
        #expect(Core.controls[2].ranges == [0...7, 0...5])
        #expect(Core.controls[3].ranges == [0...7, 0...15])
        #expect(Core.controls[8].ranges == [1...100] && Core.controls[10].ranges == [1...100])
        #expect(Core.controls[13].ranges == [0...1] && Core.controls[14].ranges == [0...2])
        let plain: [Int] = [4, 5, 6, 7, 9, 11, 12]
        for index in plain { #expect(Core.controls[index].ranges.isEmpty, "\(Self.controlIDs[index])") }
    }

    @Test func aFreshPrepareOpensLevelOneForEverySeed() async throws {
        let one: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "ha-001" && core.save.play == HarmonicArchipelagoPlay(level: one).state)
            #expect(core.playState == core.save.play)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.watchText == nil)
            #expect(core.dropped == 0 && core.hintLevel == 0 && !core.aided)
            #expect(core.keptSolution(level: "ha-001") == nil)
        }
    }

    // MARK: - Save and restore (T-013)

    /// One case per state: two restores of a deep state are slow in a debug build, and the time allowance applies
    /// to each case.
    @Test(arguments: ArchipelagoSaveStates.names)
    func snapshotThenRestoreKeepsTheDigestForTheTwelveStates(_ name: String) async throws {
        #expect(try await ArchipelagoSaveStates.states().count == 12)
        let core: Core = try await ArchipelagoSaveStates.state(name).driver.core
        let payload: Data = try core.snapshotPayload()
        #expect(payload == core.save.encoded(), "\(name): the snapshot is the save")
        let once: Core = try Core.restore(payload: payload, seed: 0)
        let twice: Core = try Core.restore(payload: payload, seed: 7)
        let expected: String = try Self.digest(core)
        #expect(try Self.digest(once) == expected, "\(name) restore keeps the digest")
        #expect(try Self.digest(twice) == expected, "\(name) restore is pure")
        #expect(once.save == core.save && once.dropped == 0, "\(name) restores the save")
        #expect(once.playState == core.playState, "\(name) restores the play state")
        #expect(once.aided == core.aided, "\(name) restores the aided flag")
        #expect(once.hintLevel == 0, "\(name): the ladder level is not saved")
        #expect(once.watchPosition == nil && once.watchState == nil, "\(name) restores into play mode")
        #expect(try once.snapshotPayload() == payload, "\(name) snapshot of the restore")
        print("PROBE state-digest \(name) \(expected)")
    }

    @Test func theAidedFlagIsInTheDigest() async throws {
        let fresh: Core = try await ArchipelagoSaveStates.state("fresh").driver.core
        let aided: Core = try await ArchipelagoSaveStates.state("aided").driver.core
        #expect(aided.aided && !fresh.aided)
        #expect(try Self.digest(aided) != Self.digest(fresh), "the aided flag decides a future progress fact")
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: ArchipelagoNamedState = try await ArchipelagoSaveStates.state("mid-ha-023")
        let lastTick: Int = mid.driver.core.save.play.lastTick
        #expect(lastTick > 0)
        let level: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-023").level
        let island: Int = try ArchipelagoSaveStates.firstAdjustable(level)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        let before: String = try Self.digest(restored)
        var driver: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: restored, tick: lastTick - 1)
        #expect(driver.act("play.undo").code == Self.rule("r03-g04.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g04.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        var stale: Core = restored
        let old: ExperienceAction = ExperienceAction(control: "island.tunePhase", values: [Double(island), 1],
                                                     step: lastTick - 1)
        #expect(stale.apply(old).code == Self.rule("r03-g04.staleTick"))
        #expect(try Self.digest(stale) == before)
        // The step counter continues from the stored tick: a normal action is accepted, and then undo works.
        var next: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: restored, tick: lastTick)
        try next.must("island.tunePhase", [Double(island), 1])
        #expect(next.core.save.play.movesSpent == 3)
        try next.must("play.undo")
        #expect(try Self.digest(next.core) == before)
    }

    @Test func aFixedIslandIsRefusedWithTheDigestUnchanged() async throws {
        let level: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-023").level
        let island: Double = Double(try ArchipelagoSaveStates.firstFixed(level))
        let mid: ArchipelagoCoreDriver = try await ArchipelagoSaveStates.state("mid-ha-023").driver
        var driver: ArchipelagoCoreDriver = mid
        let digest: String = try Self.digest(driver.core)
        let code: String = Self.rule("r03-g04.fixedIsland")
        #expect(driver.act("island.tuneMode", [island, 1]).code == code, "a mode tune on a one-mode island")
        #expect(driver.act("island.tunePhase", [island, 1]).code == code, "a phase tune on a one-step island")
        #expect(driver.act("island.setMode", [island, 0]).code == code, "a mode set on a one-mode island")
        #expect(driver.act("island.setPhase", [island, 0]).code == code, "a phase set on a one-step island")
        #expect(try Self.digest(driver.core) == digest && driver.core.save == mid.core.save)
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-ha-023", "all-100", "settings-changed", "aided", "blocked-crossing"]
        for name in names {
            var core: Core = try await ArchipelagoSaveStates.state(name).driver.core
            core.reset()
            #expect(try Self.digest(core) == Self.digest(fresh), "\(name) reset digest")
            #expect(core.save == fresh.save && core.watchPosition == nil && core.dropped == 0, "\(name) reset")
            #expect(core.hintLevel == 0 && !core.aided, "\(name) reset clears the ladder")
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: try await Core.prepare(seed: 0))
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
        let one: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-001").level
        let index: Int = try ArchipelagoSaveStates.firstAdjustable(one)
        let island: Double = Double(index)
        var driver: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: HarmonicArchipelagoSave = driver.core.save
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g04.locked"))
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g04.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g04.not-whole"))
        #expect(driver.act("island.setMode", [island, 0.5]).code == Self.rule("r03-g04.not-whole"))
        #expect(driver.act("island.tunePhase", [0.5, 1]).code == Self.rule("r03-g04.not-whole"))
        #expect(driver.act("island.tuneMode", [island, 0]).code == Self.rule("r03-g04.amount"))
        let past: Double = Double(one.islands.count)
        #expect(driver.act("island.setMode", [past, 0]).code == Self.rule("r03-g04.unknownControl"))
        let modes: Int = one.islands[index].modes.count
        if modes <= 5 {
            let code: String = driver.act("island.setMode", [island, Double(modes)]).code
            #expect(code == Self.rule("r03-g04.indexOutOfRange"))
        }
        let steps: Int = one.islands[index].steps
        if steps > 1 && steps <= 15 {
            let code: String = driver.act("island.setPhase", [island, Double(steps)]).code
            #expect(code == Self.rule("r03-g04.stepOutOfRange"))
        }
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        #expect(try await ArchipelagoSaveStates.state("fresh").driver.core.outcome == nil)
        #expect(try await ArchipelagoSaveStates.state("blocked-missed-stone").driver.core.outcome == nil)
        #expect(try await ArchipelagoSaveStates.state("blocked-touched-volume").driver.core.outcome == nil)
        #expect(try await ArchipelagoSaveStates.state("blocked-crossing").driver.core.outcome == nil)
        #expect(try await ArchipelagoSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
        #expect(try await ArchipelagoSaveStates.state("out-of-moves").driver.core.outcome?.code == "level-failed")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        let solved: Core = try await ArchipelagoSaveStates.state("solved").driver.core
        var edited: Any = try HarmonicArchipelagoSaveTests.object(solved.save.encoded())
        // A lone commit at the start does not solve ha-001.
        let commitOnly: [Any] = [["commit": ["tick": 1]]]
        edited = try HarmonicArchipelagoSaveTests.edited(edited, path: ["kept", "0", "actions"], op: "set",
                                                         newValue: commitOnly)
        edited = try HarmonicArchipelagoSaveTests.edited(edited, path: ["kept", "0", "moves"], op: "set",
                                                         newValue: 0)
        let payload: Data = try HarmonicArchipelagoSaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(HarmonicArchipelagoSaveTests.decoded(payload, catalog) == .failure(.badSolution("ha-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    @Test func counterexampleThreeIsDroppedOnRestore() async throws {
        // Counterexample 3: ha-006's kept solution written as ha-005's; the level stays solved, 1 dropped.
        let mid: Core = try await ArchipelagoSaveStates.state("mid-ha-023").driver.core
        #expect(mid.keptSolution(level: "ha-005") != nil, "ha-005 is kept before the edit")
        let six: ArchipelagoKeptSolution = try Self.kept(mid.save, "ha-006")
        let level: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-005").level
        let swapped: ArchipelagoKeptSolution = ArchipelagoKeptSolution(level: "ha-005", actions: six.actions,
                                                                       moves: six.moves)
        #expect(!ArchipelagoSolutions.verifies(swapped, level: level), "ha-006's witness does not solve ha-005")
        var position: Int? = nil
        for index in 0..<mid.save.kept.count where mid.save.kept[index].level == "ha-005" { position = index }
        let slot: Int = try #require(position)
        let original: Any = try HarmonicArchipelagoSaveTests.object(mid.save.encoded())
        let keptList: [Any] = try #require((original as? [String: Any])?["kept"] as? [Any])
        #expect(slot + 1 < keptList.count)
        let sixEntry: [String: Any] = try #require(keptList[slot + 1] as? [String: Any])
        #expect((sixEntry["level"] as? String) == "ha-006", "the kept list is sorted, ha-006 follows ha-005")
        let actions: Any = try #require(sixEntry["actions"])
        var edited: Any = try HarmonicArchipelagoSaveTests.edited(original, path: ["kept", String(slot), "actions"],
                                                                  op: "set", newValue: actions)
        edited = try HarmonicArchipelagoSaveTests.edited(edited, path: ["kept", String(slot), "moves"], op: "set",
                                                         newValue: six.moves)
        let payload: Data = try HarmonicArchipelagoSaveTests.serialized(edited)
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1, "counterexample 3 dropped, counted once")
        #expect(restored.keptSolution(level: "ha-005") == nil && restored.keptSolution(level: "ha-006") == six)
        #expect(restored.save.progress.solved.contains("ha-005"), "the level stays solved")
        #expect(restored.save.kept.count == mid.save.kept.count - 1)
    }

    // MARK: - Hints and the aided flag (T-013, clarification 5)

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: ArchipelagoCurriculumEntry = try ArchipelagoSaveStates.entry("ha-001")
        var driver: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: try await Core.prepare(seed: 0))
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
        var next: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: restored, tick: driver.tick)
        try next.playWitness(first)
        #expect(next.core.hintLevel == 0 && next.core.aided, "a move resets the ladder level, never the flag")
        #expect(next.core.save.play.status == .solved)
        #expect(next.core.save.progress.solved == ["ha-001"])
        #expect(!next.core.save.progress.unaided.contains("ha-001"), "an aided solve is not recorded unaided")
        // On the ended play a hint is accepted and stays capped.
        for _ in 0..<4 { try next.must("hint.next") }
        #expect(next.core.hintLevel == 3)
        // Opening a level starts a new, unaided play.
        try next.must("level.open", [2])
        #expect(!next.core.aided && !next.core.save.aided && next.core.hintLevel == 0)
        // The same solve without hints is unaided.
        var plain: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: try await Core.prepare(seed: 0))
        try plain.solve(first)
        #expect(plain.core.save.progress.unaided == ["ha-001"])
    }

    @Test func aRestartKeepsTheAidedFlag() async throws {
        let one: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-001").level
        let island: Double = Double(try ArchipelagoSaveStates.firstAdjustable(one))
        var driver: ArchipelagoCoreDriver = try await ArchipelagoSaveStates.state("aided").driver
        try driver.must("island.tunePhase", [island, 1])
        try driver.must("play.restart")
        #expect(driver.core.aided && driver.core.hintLevel == 0)
    }

    // MARK: - Offline completion (T-017)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let playStart: ContinuousClock.Instant = clock.now
        var driver: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            solvedLevels += 1
        }
        let playMs: Double = Self.milliseconds(clock.now - playStart)
        let save: HarmonicArchipelagoSave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(ArchipelagoLevelList(progress: save.progress).allSolved)
        for entry in catalog.entries {
            let solution: ArchipelagoKeptSolution = try Self.kept(save, entry.level.id)
            let witness: [HarmonicArchipelagoAction] = ArchipelagoSaveStates.witnessActions(entry)
            #expect(solution.moves == witness.count - 1 && solution.moves == entry.tuneCount,
                    "\(entry.level.id) kept moves")
            #expect(solution.actions.count == witness.count, "\(entry.level.id) kept actions")
            #expect(solution.actions.count <= 15, "\(entry.level.id): honest traces hold at most 15 actions")
            #expect(ArchipelagoSolutions.verifies(solution, level: entry.level), "\(entry.level.id) replays")
            #expect(driver.core.keptSolution(level: entry.level.id) == solution, "\(entry.level.id) lookup")
        }
        let reconciled: (kept: [ArchipelagoKeptSolution], dropped: Int) =
            ArchipelagoSolutions.reconcile(save.kept, catalog: catalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        #expect(payload.count <= HarmonicArchipelagoSave.maxBytes, "the save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(HarmonicArchipelagoSaveTests.decoded(payload, catalog) == .success(save))
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))",
              "play-ms=\(String(format: "%.1f", playMs))")
    }

    /// FR-R03G0408-011, SC-R03G0408-006, research D10: the honest worst case. Every level is solved spending its
    /// whole budget: sets of its first adjustable island's phase (or mode) to its start value (one move each, no
    /// change), then the witness tunes, then the commit, so each kept solution has budget + 1 actions. The open play
    /// is then left with a blocked touched-volume status (the longest status word). The save must still fit 64 KiB,
    /// and so must the same save with all 8 idea cards seen and the tutorial finished.
    @Test func theHonestWorstCaseSaveFits() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        var driver: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: try await Core.prepare(seed: 0))
        var budgets: Int = 0
        for entry in catalog.entries {
            let level: HarmonicArchipelagoLevel = entry.level
            let witness: [HarmonicArchipelagoAction] = ArchipelagoSaveStates.witnessActions(entry)
            let island: Int = try ArchipelagoSaveStates.firstAdjustable(level)
            let shape: ArchipelagoIsland = level.islands[island]
            try driver.must("level.open", [Double(entry.index + 1)])
            for _ in 0..<(level.budget - (witness.count - 1)) {
                if shape.hasPhaseControl {
                    try driver.must("island.setPhase", [Double(island), Double(shape.startStep)])
                } else {
                    try driver.must("island.setMode", [Double(island), Double(shape.startMode)])
                }
            }
            for action in witness { try driver.send(action) }
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
            #expect(driver.core.save.play.movesSpent == level.budget, "\(level.id) spends its whole budget")
            budgets += level.budget
        }
        #expect(budgets == 769, "the budgets sum to 769 moves (research §0, D10)")
        let volume: ArchipelagoBlockProbe = try await ArchipelagoSaveStates.probe(.touchedVolume)
        let probeLevel: HarmonicArchipelagoLevel = catalog.entries[volume.index].level
        try driver.must("level.open", [Double(volume.index + 1)])
        try driver.set(volume.settings, on: probeLevel)
        try driver.must("play.commit")
        if case .blocked(.touchedVolume) = driver.core.save.play.status {} else {
            Issue.record("the open play is not blocked by a volume: \(driver.core.save.play.status)")
        }
        let save: HarmonicArchipelagoSave = driver.core.save
        var actions: Int = 0
        for entry in catalog.entries {
            let solution: ArchipelagoKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.actions.count == entry.level.budget + 1, "\(entry.level.id) budget + 1 actions")
            #expect(solution.moves == entry.level.budget, "\(entry.level.id) kept moves")
            actions += solution.actions.count
        }
        #expect(actions == 869, "769 moves and 100 commits")
        #expect(save.kept.count == 100 && ArchipelagoSolutions.reconcile(save.kept, catalog: catalog).dropped == 0)
        #expect(save.progress.unaided.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        print("PROBE worst-case-save bytes=\(payload.count) actions=\(actions) ms=\(String(format: "%.1f", ms))")
        #expect(payload.count <= HarmonicArchipelagoSave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        // The core has no card action, so the 8 seen idea cards and the finished tutorial are added through the
        // public progress API; that save is the true worst case and must fit too.
        var progress: ArchipelagoProgress = save.progress
        for card in ArchipelagoLevelRules.cardIDs { progress = progress.markCardSeen(card) }
        progress = progress.setTutorialStep(ArchipelagoLevelRules.finishedStep)
        #expect(progress.cards == ArchipelagoLevelRules.cardIDs && progress.cards.count == 8, "all 8 cards seen")
        let full: HarmonicArchipelagoSave = HarmonicArchipelagoSave(level: save.level, play: save.play,
                                                                    aided: save.aided, progress: progress,
                                                                    kept: save.kept, settings: save.settings)
        let fullBytes: Data = full.encoded()
        print("PROBE worst-case-save-cards bytes=\(fullBytes.count) cards=\(progress.cards.count)")
        #expect(fullBytes.count <= HarmonicArchipelagoSave.maxBytes,
                "the worst case with cards fits: \(fullBytes.count)")
        #expect(fullBytes.count > payload.count, "the seen cards add bytes")
        let decoded: HarmonicArchipelagoSave = try HarmonicArchipelagoSave.decode(fullBytes, catalog: catalog)
        #expect(decoded == full && decoded.encoded() == fullBytes, "the worst case with cards round-trips")
    }

    // MARK: - Watching (T-021)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: ArchipelagoCoreDriver = try await ArchipelagoSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 81]
        for number in numbers {
            let id: String = ArchipelagoSaveStates.id(number)
            let level: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry(id).level
            let island: Double = Double(try ArchipelagoSaveStates.firstAdjustable(level))
            var driver: ArchipelagoCoreDriver = all
            let solution: ArchipelagoKeptSolution = try Self.kept(driver.core.save, id)
            #expect(driver.core.keptSolution(level: id) == solution)
            #expect(ArchipelagoSolutions.verifies(solution, level: level), "\(id): the kept solution ends solved")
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
            let watched: ArchipelagoWatching = try #require(driver.core.watchState)
            #expect(watched.play.state.status == .solved, "\(id): the last watching step is solved")
            let watching: String = Self.rule("r03-g04.watching")
            #expect(driver.act("watch.step").code == Self.rule("r03-g04.watch-end"), "\(id) past the end")
            #expect(driver.act("island.tuneMode", [island, 1]).code == watching, "\(id) mode tune")
            #expect(driver.act("island.tunePhase", [island, 1]).code == watching, "\(id) phase tune")
            #expect(driver.act("island.setMode", [island, 0]).code == watching, "\(id) mode set")
            #expect(driver.act("island.setPhase", [island, 0]).code == watching, "\(id) phase set")
            #expect(driver.act("play.commit").code == watching, "\(id) commit")
            #expect(driver.act("play.restart").code == watching, "\(id) restart")
            #expect(driver.act("play.undo").code == watching, "\(id) undo")
            #expect(driver.act("play.redo").code == watching, "\(id) redo")
            #expect(driver.act("level.open", [1]).code == watching, "\(id) open")
            #expect(driver.act("hint.next").code == watching, "\(id) hint")
            #expect(driver.core.hintLevel == 0, "\(id): a refused hint leaves the ladder")
            #expect(driver.core.save.encoded() == save, "\(id): a save while watching is the play left")
            try driver.must("watch.stop")
            #expect(driver.core.watchPosition == nil && driver.core.watchText == nil)
            #expect(try Self.digest(driver.core) == digest, "\(id): stop restores the digest")
            #expect(driver.core.save.encoded() == save, "\(id): stop restores the save")
        }
    }

    @Test func watchingWithoutAKeptSolutionIsRefused() async throws {
        var driver: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g04.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g04.not-whole"))
        #expect(driver.act("watch.step").code == Self.rule("r03-g04.no-solution"))
        #expect(driver.act("watch.stop").code == Self.rule("r03-g04.no-solution"))
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
        // A solved level without a kept solution: the solved state keeps ha-001 only, so ha-002 has none.
        var solved: ArchipelagoCoreDriver = try await ArchipelagoSaveStates.state("solved").driver
        #expect(solved.act("watch.start", [2]).code == Self.rule("r03-g04.no-solution"))
    }
}
