// PrismSymphonyExperienceCoreTests — feature R03-G03-08 tasks (agent I): T-R03G0308-015, T-R03G0308-019 and
// T-R03G0308-023 (FR-R03G0308-001 … 008, 011; SC-R03G0308-001, 004, 006, 007; US1, US3, US4; clarifications 4, 5;
// research D6, D7, D9, D10; contracts/persistence.md). Written before the code it proves.
// - `ExperienceConformance.run` passes every check on seeds 1 … 3; the 13 controls of research D6, the digest domain,
//   the schema.
// - The 12 saved states of US1 (built in PrismSymphonySaveTests.swift): the snapshot is the save's bytes, snapshot →
//   restore gives the same digest and save, and restoring twice gives the same digest; reset equals a fresh prepare;
//   undo right after a restore is refused `r03-g03.nothingToUndo` and an action below the stored tick
//   `r03-g03.staleTick`, changing nothing; the settings change the save but never the digest (FR-004); `level.open`
//   of a locked level gives `r03-g03.locked` and 2.5 `r03-g03.not-whole`, digest unchanged (FR-008); a fixed
//   prism's set gives `r03-g03.fixedPrism`; the outcome is `level-solved` / `level-failed`; a restore drops a kept
//   solution that no longer solves (counted).
// - Hints (clarification 5): `hint.next` three times makes the play aided; the aided flag survives snapshot → restore
//   (the ladder level does not), so the solve that follows is not recorded unaided; `hint.next` at level 3 and on an
//   ended play is accepted and stays capped.
// - Offline completion (SC-004, SC-006): the 100 catalog witnesses played through the core (`level.open`, the
//   committed `PrismSymphonyReplay.setActions` sent as `prism.set` and `play.commit`) solve 100 of 100 levels and
//   keep 100 solutions that reconcile with 0 dropped; the final save is at most 65,536 bytes and round-trips; save
//   plus restore is measured and printed `PROBE offline-completion 100/100 bytes=<n> ms=<m>` (never asserted). The
//   honest worst case of research D10 (each level's whole budget spent, budget + 1 actions kept, the open play left
//   with a long blocked status) fits and is printed `PROBE worst-case-save bytes=<n>`.
// - Watching ps-001, ps-041 and ps-081: "Step p of n" at every step, the kept solution ends solved,
//   `r03-g03.watch-end` past the end, `r03-g03.watching` for a play action, `level.open` and `hint.next`,
//   `r03-g03.no-solution` without a kept solution; stop restores the digest and the save exactly (SC-007).
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probes.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
@testable import PrismSymphonyCore
@testable import PrismSymphonyScene

@Suite struct PrismSymphonyExperienceCoreTests {
    typealias Core = PrismSymphonyExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The control ids in declaration order (research D6: 13 ids).
    static let controlIDs: [String] = ["prism.turn", "prism.set", "play.undo", "play.redo", "play.restart",
                                       "play.commit", "level.open", "hint.next", "watch.start", "watch.step",
                                       "watch.stop", "settings.tutorial", "settings.clues"]

    /// The digest of `core` (the engine's convention).
    static func digest(_ core: Core) throws -> String {
        try PrismSaveStates.digest(core)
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
    static func kept(_ save: PrismSymphonySave, _ id: String) throws -> PrismKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw PrismStateError.missing("kept solution \(id)")
    }

    /// The state a fresh play of `level` reaches after `actions` (refused actions leave it unchanged).
    static func replayed(_ actions: [PrismSymphonyAction], on level: PrismSymphonyLevel) -> PrismSymphonyState {
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    /// Milliseconds of `elapsed`.
    static func milliseconds(_ elapsed: Duration) -> Double {
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    // MARK: - Contract (T-015)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: PrismSaveStates.experienceID))
        let one: PrismSymphonyLevel = try PrismSaveStates.entry("ps-001").level
        let prism: Double = Double(try PrismSaveStates.firstAdjustable(one))
        let start: Double = Double(one.startSettings.indices[Int(prism)])
        let prisms: Double = Double(one.prisms.count)
        // On the fresh ps-001 (its start does not solve): every action is accepted; the set returns the prism to
        // its start, so the commit is blocked, which is an accepted action.
        let actions: [ScriptedAction] = [ScriptedAction("prism.turn", [prism, 1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("prism.set", [prism, start]),
                                         ScriptedAction("hint.next"), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [2]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("prism.turn", [prism, 0]),
                                          ScriptedAction("prism.turn", [prism, 0.5]),
                                          ScriptedAction("prism.set", [prisms, 0]),
                                          ScriptedAction("settings.clues", [1.5]),
                                          ScriptedAction("prism.turn", [0]), ScriptedAction("bogus")]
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
        #expect(Core.digestDomain == "r03-g03.prism-symphony.v2")
        #expect(Core.migrations.currentVersion == 2 && PrismSymphonySave.schema == 2)
        #expect(Core.qualityTiers == 4)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs)
        guard Core.controls.count == Self.controlIDs.count else { return }
        #expect(Core.controls[0].ranges == [0...23, -1...1])
        #expect(Core.controls[1].ranges == [0...23, 0...10])
        #expect(Core.controls[6].ranges == [1...100] && Core.controls[8].ranges == [1...100])
        #expect(Core.controls[11].ranges == [0...1] && Core.controls[12].ranges == [0...2])
        let plain: [Int] = [2, 3, 4, 5, 7, 9, 10]
        for index in plain { #expect(Core.controls[index].ranges.isEmpty, "\(Self.controlIDs[index])") }
    }

    @Test func aFreshPrepareOpensLevelOneForEverySeed() async throws {
        let one: PrismSymphonyLevel = try PrismSaveStates.entry("ps-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "ps-001" && core.save.play == PrismSymphonyPlay(level: one).state)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.watchText == nil)
            #expect(core.dropped == 0 && core.hintLevel == 0 && !core.aided)
        }
    }

    // MARK: - Save and restore (T-015)

    /// One case per state: two restores of a deep state are slow in a debug build, and the time allowance applies
    /// to each case.
    @Test(arguments: PrismSaveStates.names)
    func snapshotThenRestoreKeepsTheDigestForTheTwelveStates(_ name: String) async throws {
        #expect(try await PrismSaveStates.states().count == 12)
        let core: Core = try await PrismSaveStates.state(name).driver.core
        let payload: Data = try core.snapshotPayload()
        #expect(payload == core.save.encoded(), "\(name): the snapshot is the save")
        let once: Core = try Core.restore(payload: payload, seed: 0)
        let twice: Core = try Core.restore(payload: payload, seed: 7)
        let expected: String = try Self.digest(core)
        #expect(try Self.digest(once) == expected, "\(name) restore keeps the digest")
        #expect(try Self.digest(twice) == expected, "\(name) restore is pure")
        #expect(once.save == core.save && once.dropped == 0, "\(name) restores the save")
        #expect(once.aided == core.aided, "\(name) restores the aided flag")
        #expect(once.hintLevel == 0, "\(name): the ladder level is not saved")
        #expect(once.watchPosition == nil && once.watchState == nil, "\(name) restores into play mode")
        #expect(try once.snapshotPayload() == payload, "\(name) snapshot of the restore")
        print("PROBE state-digest \(name) \(expected)")
    }

    @Test func theAidedFlagIsInTheDigest() async throws {
        let fresh: Core = try await PrismSaveStates.state("fresh").driver.core
        let aided: Core = try await PrismSaveStates.state("aided").driver.core
        #expect(aided.aided && !fresh.aided)
        #expect(try Self.digest(aided) != Self.digest(fresh), "the aided flag decides a future progress fact")
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: PrismNamedState = try await PrismSaveStates.state("mid-ps-023")
        let lastTick: Int = mid.driver.core.save.play.lastTick
        #expect(lastTick > 0)
        let level: PrismSymphonyLevel = try PrismSaveStates.entry("ps-023").level
        let prism: Int = try PrismSaveStates.firstAdjustable(level)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        let before: String = try Self.digest(restored)
        var driver: PrismCoreDriver = PrismCoreDriver(core: restored, tick: lastTick - 1)
        #expect(driver.act("play.undo").code == Self.rule("r03-g03.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g03.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        var stale: Core = restored
        let old: ExperienceAction = ExperienceAction(control: "prism.turn", values: [Double(prism), 1],
                                                     step: lastTick - 1)
        #expect(stale.apply(old).code == Self.rule("r03-g03.staleTick"))
        #expect(try Self.digest(stale) == before)
        // The step counter continues from the stored tick: a normal action is accepted, and then undo works.
        var next: PrismCoreDriver = PrismCoreDriver(core: restored, tick: lastTick)
        try next.must("prism.turn", [Double(prism), 1])
        #expect(next.core.save.play.movesSpent == 4)
        try next.must("play.undo")
        #expect(try Self.digest(next.core) == before)
    }

    @Test func aFixedPrismIsRefusedWithTheDigestUnchanged() async throws {
        let level: PrismSymphonyLevel = try PrismSaveStates.entry("ps-023").level
        var fixed: Int? = nil
        for prism in 0..<level.prisms.count where !level.prisms[prism].isAdjustable && fixed == nil { fixed = prism }
        let prism: Int = try #require(fixed, "ps-023 has a fixed prism (research §0)")
        let mid: PrismCoreDriver = try await PrismSaveStates.state("mid-ps-023").driver
        var driver: PrismCoreDriver = mid
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("prism.set", [Double(prism), 0]).code == Self.rule("r03-g03.fixedPrism"))
        #expect(driver.act("prism.turn", [Double(prism), 1]).code == Self.rule("r03-g03.fixedPrism"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == mid.core.save)
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-ps-023", "all-100", "clues-off", "aided", "blocked-conflict"]
        for name in names {
            var core: Core = try await PrismSaveStates.state(name).driver.core
            core.reset()
            #expect(try Self.digest(core) == Self.digest(fresh), "\(name) reset digest")
            #expect(core.save == fresh.save && core.watchPosition == nil && core.dropped == 0, "\(name) reset")
            #expect(core.hintLevel == 0 && !core.aided, "\(name) reset clears the ladder")
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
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
        let one: PrismSymphonyLevel = try PrismSaveStates.entry("ps-001").level
        let prism: Double = Double(try PrismSaveStates.firstAdjustable(one))
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: PrismSymphonySave = driver.core.save
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g03.locked"))
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g03.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g03.not-whole"))
        #expect(driver.act("prism.set", [prism, 0.5]).code == Self.rule("r03-g03.not-whole"))
        #expect(driver.act("prism.turn", [0.5, 1]).code == Self.rule("r03-g03.not-whole"))
        #expect(driver.act("prism.turn", [prism, 0]).code == Self.rule("r03-g03.invalidAmount"))
        #expect(driver.act("prism.set", [Double(one.prisms.count), 0]).code == Self.rule("r03-g03.unknownControl"))
        let count: Int = one.prisms[Int(prism)].allowed.count
        if count <= 10 {
            #expect(driver.act("prism.set", [prism, Double(count)]).code == Self.rule("r03-g03.indexOutOfRange"))
        }
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        #expect(try await PrismSaveStates.state("fresh").driver.core.outcome == nil)
        #expect(try await PrismSaveStates.state("blocked-chord").driver.core.outcome == nil)
        #expect(try await PrismSaveStates.state("blocked-conflict").driver.core.outcome == nil)
        #expect(try await PrismSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
        #expect(try await PrismSaveStates.state("out-of-moves").driver.core.outcome?.code == "level-failed")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let solved: Core = try await PrismSaveStates.state("solved").driver.core
        var edited: Any = try PrismSymphonySaveTests.object(solved.save.encoded())
        // A lone commit at the start does not solve ps-001.
        let commitOnly: [Any] = [["commit": ["tick": 1]]]
        edited = try PrismSymphonySaveTests.edited(edited, path: ["kept", "0", "actions"], op: "set",
                                                   newValue: commitOnly)
        edited = try PrismSymphonySaveTests.edited(edited, path: ["kept", "0", "moves"], op: "set", newValue: 0)
        let payload: Data = try PrismSymphonySaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(PrismSymphonySaveTests.decoded(payload, catalog) == .failure(.badSolution("ps-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    // MARK: - Hints and the aided flag (T-015, clarification 5)

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: PrismCurriculumEntry = try PrismSaveStates.entry("ps-001")
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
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
        var next: PrismCoreDriver = PrismCoreDriver(core: restored, tick: driver.tick)
        try next.playWitness(first)
        #expect(next.core.hintLevel == 0 && next.core.aided, "a move resets the ladder level, never the flag")
        #expect(next.core.save.play.status == .solved)
        #expect(next.core.save.progress.solved == ["ps-001"])
        #expect(!next.core.save.progress.unaided.contains("ps-001"), "an aided solve is not recorded unaided")
        // On the ended play a hint is accepted and stays capped.
        for _ in 0..<4 { try next.must("hint.next") }
        #expect(next.core.hintLevel == 3)
        // Opening a level starts a new, unaided play.
        try next.must("level.open", [2])
        #expect(!next.core.aided && !next.core.save.aided && next.core.hintLevel == 0)
        // The same solve without hints is unaided.
        var plain: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        try plain.solve(first)
        #expect(plain.core.save.progress.unaided == ["ps-001"])
    }

    @Test func aRestartKeepsTheAidedFlag() async throws {
        let one: PrismSymphonyLevel = try PrismSaveStates.entry("ps-001").level
        let prism: Double = Double(try PrismSaveStates.firstAdjustable(one))
        var driver: PrismCoreDriver = try await PrismSaveStates.state("aided").driver
        try driver.must("prism.turn", [prism, 1])
        try driver.must("play.restart")
        #expect(driver.core.aided && driver.core.hintLevel == 0)
    }

    // MARK: - Offline completion (T-019)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let playStart: ContinuousClock.Instant = clock.now
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            solvedLevels += 1
        }
        let playMs: Double = Self.milliseconds(clock.now - playStart)
        let save: PrismSymphonySave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(PrismLevelList(progress: save.progress).allSolved)
        for entry in catalog.entries {
            let solution: PrismKeptSolution = try Self.kept(save, entry.level.id)
            let witness: [PrismSymphonyAction] = PrismSaveStates.witnessActions(entry)
            #expect(solution.moves == witness.count - 1, "\(entry.level.id) kept moves")
            #expect(solution.actions.count == witness.count, "\(entry.level.id) kept actions")
            #expect(PrismSolutions.verifies(solution, level: entry.level), "\(entry.level.id) replays to a solve")
        }
        let reconciled: (kept: [PrismKeptSolution], dropped: Int) = PrismSolutions.reconcile(save.kept,
                                                                                              catalog: catalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        #expect(payload.count <= PrismSymphonySave.maxBytes, "the save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(PrismSymphonySaveTests.decoded(payload, catalog) == .success(save))
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))",
              "play-ms=\(String(format: "%.1f", playMs))")
    }

    /// FR-R03G0308-011, SC-R03G0308-006, research D10: the honest worst case. Every level is solved spending its
    /// whole budget: sets of its first adjustable prism to its start index (one move each, no change), then the
    /// witness sets, then the commit, so each kept solution has budget + 1 actions. The open play is then left with
    /// a blocked conflict status (the longest status text). The save must still fit 64 KiB.
    @Test func theHonestWorstCaseSaveFits() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        var budgets: Int = 0
        for entry in catalog.entries {
            let level: PrismSymphonyLevel = entry.level
            let witness: [PrismSymphonyAction] = PrismSaveStates.witnessActions(entry)
            let prism: Int = try PrismSaveStates.firstAdjustable(level)
            let start: Int = level.startSettings.indices[prism]
            try driver.must("level.open", [Double(entry.index + 1)])
            for _ in 0..<(level.budget - (witness.count - 1)) {
                try driver.must("prism.set", [Double(prism), Double(start)])
            }
            for action in witness { try driver.send(action) }
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
            #expect(driver.core.save.play.movesSpent == level.budget, "\(level.id) spends its whole budget")
            budgets += level.budget
        }
        #expect(budgets == 829, "the budgets sum to 829 moves (research D10)")
        let conflict: PrismBlockProbe = try PrismSaveStates.blockProbe(catalog, .conflict)
        try driver.must("level.open", [Double(conflict.index + 1)])
        try driver.apply(conflict.changes)
        try driver.must("play.commit")
        if case .blocked(.conflict) = driver.core.save.play.status {} else {
            Issue.record("the open play is not blocked by a conflict: \(driver.core.save.play.status)")
        }
        let save: PrismSymphonySave = driver.core.save
        var actions: Int = 0
        for entry in catalog.entries {
            let solution: PrismKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.actions.count == entry.level.budget + 1, "\(entry.level.id) budget + 1 actions")
            #expect(solution.moves == entry.level.budget, "\(entry.level.id) kept moves")
            actions += solution.actions.count
        }
        #expect(save.kept.count == 100 && PrismSolutions.reconcile(save.kept, catalog: catalog).dropped == 0)
        #expect(save.progress.unaided.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        print("PROBE worst-case-save bytes=\(payload.count) actions=\(actions) ms=\(String(format: "%.1f", ms))")
        #expect(payload.count <= PrismSymphonySave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        // T-R03G0308-032 (research D10): the core has no card action, so the 8 seen idea cards and the finished
        // tutorial are added through the public progress API; that save is the true worst case and must fit too.
        var progress: PrismProgress = save.progress
        for card in PrismLevelRules.cardIDs { progress = progress.markCardSeen(card) }
        progress = progress.setTutorialStep(PrismLevelRules.finishedStep)
        #expect(progress.cards == PrismLevelRules.cardIDs, "all 8 idea cards seen")
        let full: PrismSymphonySave = PrismSymphonySave(level: save.level, play: save.play, aided: save.aided,
                                                        progress: progress, kept: save.kept,
                                                        settings: save.settings)
        let fullBytes: Data = full.encoded()
        print("PROBE worst-case-save-cards bytes=\(fullBytes.count) cards=\(progress.cards.count)")
        #expect(fullBytes.count <= PrismSymphonySave.maxBytes, "the worst case with cards fits: \(fullBytes.count)")
        #expect(fullBytes.count > payload.count, "the seen cards add bytes")
        let decoded: PrismSymphonySave = try PrismSymphonySave.decode(fullBytes, catalog: catalog)
        #expect(decoded == full && decoded.encoded() == fullBytes, "the worst case with cards round-trips")
    }

    // MARK: - Watching (T-023)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: PrismCoreDriver = try await PrismSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 81]
        for number in numbers {
            let id: String = PrismSaveStates.id(number)
            let level: PrismSymphonyLevel = try PrismSaveStates.entry(id).level
            let prism: Double = Double(try PrismSaveStates.firstAdjustable(level))
            var driver: PrismCoreDriver = all
            let solution: PrismKeptSolution = try Self.kept(driver.core.save, id)
            #expect(PrismSolutions.verifies(solution, level: level), "\(id): the kept solution ends solved")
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
            let watched: PrismWatching = try #require(driver.core.watchState)
            #expect(watched.play.state.status == .solved, "\(id): the last watching step is solved")
            #expect(driver.act("watch.step").code == Self.rule("r03-g03.watch-end"), "\(id) past the end")
            #expect(driver.act("prism.turn", [prism, 1]).code == Self.rule("r03-g03.watching"), "\(id) turn")
            #expect(driver.act("prism.set", [prism, 0]).code == Self.rule("r03-g03.watching"), "\(id) set")
            #expect(driver.act("play.commit").code == Self.rule("r03-g03.watching"), "\(id) commit")
            #expect(driver.act("play.restart").code == Self.rule("r03-g03.watching"), "\(id) restart")
            #expect(driver.act("play.undo").code == Self.rule("r03-g03.watching"), "\(id) undo")
            #expect(driver.act("level.open", [1]).code == Self.rule("r03-g03.watching"), "\(id) open")
            #expect(driver.act("hint.next").code == Self.rule("r03-g03.watching"), "\(id) hint")
            #expect(driver.core.save.encoded() == save, "\(id): a save while watching is the play left")
            try driver.must("watch.stop")
            #expect(driver.core.watchPosition == nil && driver.core.watchText == nil)
            #expect(try Self.digest(driver.core) == digest, "\(id): stop restores the digest")
            #expect(driver.core.save.encoded() == save, "\(id): stop restores the save")
        }
    }

    @Test func watchingWithoutAKeptSolutionIsRefused() async throws {
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g03.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g03.not-whole"))
        #expect(driver.act("watch.step").code == Self.rule("r03-g03.no-solution"))
        #expect(driver.act("watch.stop").code == Self.rule("r03-g03.no-solution"))
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
    }
}
