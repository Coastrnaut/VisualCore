// GradientLocksmithExperienceCoreTests — feature R03-G06-08 tasks (agent H): T-R03G0608-013, T-R03G0608-017 and
// T-R03G0608-021 (FR-R03G0608-001 … 008; SC-R03G0608-001, 004, 006, 007; US1, US3, US4; research D6, D7, D8, D10;
// contracts/persistence.md). Written before the code it proves. Mirrors Color Alchemy Spires' R03-G05-08 experience
// core tests.
// - `ExperienceConformance.run` passes every check on seeds 1 … 3; the 12 controls (`lock.turn [wheel 0…5,
//   direction −1…1]` and the shared 11-control tail) in order with their ranges, `actionIDs`, the digest domain, the
//   schema, the quality tiers and the migration chain.
// - The 12 saved states of US1 (built in GradientLocksmithSaveTests.swift from the fixture's recipes): the snapshot is
//   the save's bytes, snapshot → restore gives the same digest and save, and restoring twice gives the same digest
//   (printed `PROBE state-digest <name> <hex>` and compared with `pinnedStateDigests`, filled by the lead after two
//   agreeing host runs; an empty pin is skipped); reset equals a fresh prepare; undo right after a restore is refused
//   `r03-g06.nothingToUndo` and an action below the stored tick `r03-g06.staleTick`, changing nothing; the settings
//   change the save but never the digest (FR-004); `level.open` of a locked level gives `r03-g06.locked` and 2.5
//   `r03-g06.not-whole`, digest unchanged (FR-008); a turn of gl-001's fixed wheel 0 gives `r03-g06.fixedWheel`, of
//   gl-041's geared wheel 2 `r03-g06.gearedWheel`, direction 0 `r03-g06.badDirection`; the outcome is `level-solved`
//   / `level-failed`; a restore drops a kept solution that no longer solves (counted).
// - Hints: `hint.next` three times makes the play aided; the aided flag survives snapshot → restore (the ladder level
//   does not), so the solve that follows is not recorded unaided; `hint.next` at level 3 is accepted and capped.
// - Offline completion (SC-004, SC-006, research D8, D10): the 100 catalog witnesses played through the core
//   (`level.open`, each witness pair as `lock.turn [wheel, direction]`, then `play.commit`) solve 100 of 100 levels
//   and keep 100 solutions that reconcile with 0 dropped; the final save is at most 65,536 bytes and round-trips;
//   save plus restore is measured and printed `PROBE offline-completion 100/100 bytes=<n> ms=<m>` (never asserted).
//   The largest honest save of research D8 (each witness, then +1/−1 pairs on the level's first free wheel to fill
//   the even part of its slack, then the commit; all 8 idea cards seen and the tutorial finished through the public
//   progress API) fits, keeps its kept list within the bound computed from the catalog budgets at the longest action
//   form, and is printed `PROBE worst-case-save bytes=<n>`.
// - Watching gl-001, gl-041 and gl-082: "Step p of n" at every step, the kept solution ends solved,
//   `r03-g06.watch-end` past the end, `r03-g06.watching` for every play action, `level.open` and `hint.next`,
//   `r03-g06.no-solution` without a kept solution; stop restores the digest and the save exactly (SC-007).
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probes.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import GradientLocksmithCore
@testable import GradientLocksmithScene

@Suite struct GradientLocksmithExperienceCoreTests {
    typealias Core = GradientLocksmithExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The control ids in declaration order: `lock.turn`, then the shared 11-control tail (12 ids).
    static let controlIDs: [String] = ["lock.turn", "play.undo", "play.redo", "play.restart", "play.commit",
                                       "level.open", "hint.next", "watch.start", "watch.step", "watch.stop",
                                       "settings.tutorial", "settings.clues"]

    /// The pinned state digest of each state (domain the experience id). The lead fills these after two agreeing
    /// host runs (every run prints `PROBE state-digest <name> <hex>`); an empty pin means "not pinned yet" and its
    /// comparison is skipped.
    static let pinnedStateDigests: [String: String] = [
        "fresh": "334edb30087d79f172f0fa09b75768abe94b77aba194f9b1d844af6f3bda4433",
        "mid-gl-081": "8cbf133ee83dc54e16cf34f78e4a2dff5c3a4cf248a1382237dd4179d26d0247",
        "gl-041-first-turn": "ed784f1056c6a8910069df08d96f444f7efa15f69286ce127bf9c62693b2265e",
        "gl-002-first-turn": "81ef333724a6a550c556c577d0ad0cd9cae8a91bc1ac88f17788289e550d8237",
        "mid-gl-082": "5d2c0a0c56e06f1a9344fb0e88bc6c99616004cb69e88f5982145ef3e24e8101",
        "out-of-moves": "b5b7dd9d1ed8b3f63f3335a8b17a5bfcd69ee93e759b0b2c90cdb54e6e873e7a",
        "blocked-pin": "92037fe8e142fa9972244c80f7ebb2c5ec0b07340269c7d7aff251f95dbf2457",
        "blocked-conflict": "71242ea7bb539bd0e2d288307e2d1d6eefeb19aec9ae62d598715d5c098a501b",
        "solved": "58617a86f4c05b9d7e473ef1fcccdf7d32fdca298b32165a9a67a41dad76fd54",
        "all-100": "ae1d6aeba359fd17cb292a4349b44cf3a7acf97747fda6306c703d91259e515b",
        "aided": "425324e986c41354ac5b634f393724fffaf11124dae802a56963c6371541ab2b",
        "settings-changed": "334edb30087d79f172f0fa09b75768abe94b77aba194f9b1d844af6f3bda4433",
    ]

    /// The digest of `core` (the engine's convention).
    static func digest(_ core: Core) throws -> String {
        try LockSaveStates.digest(core)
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
    static func kept(_ save: GradientLocksmithSave, _ id: String) throws -> LockKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw LockStateError.missing("kept solution \(id)")
    }

    /// The state a fresh play of `level` reaches after `actions` (refused actions leave it unchanged).
    static func replayed(_ actions: [GradientLocksmithAction],
                         on level: GradientLocksmithLevel) -> GradientLocksmithState {
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    /// Milliseconds of `elapsed`.
    static func milliseconds(_ elapsed: Duration) -> Double {
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    /// The first free wheel of `level` (research D8's padding wheel).
    static func firstFreeWheel(_ level: GradientLocksmithLevel) -> Int? {
        for wheel in 0..<level.wheels.count where level.wheels[wheel].kind == .free { return wheel }
        return nil
    }

    /// The byte bound of the kept list of research D8: every level solved with its whole budget, every turn at the
    /// longest action form `{"turn":{"control":"wheel.5","direction":-1,"tick":t,"wheel":5}}`, then the commit, in
    /// a sorted-key array of `{"actions","level","moves"}` objects.
    static func keptBound(_ catalog: LockCurriculum) -> Int {
        var total: Int = 2
        for position in 0..<catalog.entries.count {
            let entry: LockCurriculumEntry = catalog.entries[position]
            let budget: Int = entry.level.budget
            if position > 0 { total += 1 }
            total += "{\"actions\":[],\"level\":\"\(entry.level.id)\",\"moves\":\(budget)}".utf8.count
            for tick in 1...budget {
                let turn: String = "{\"turn\":{\"control\":\"wheel.5\",\"direction\":-1,\"tick\":\(tick),\"wheel\":5}}"
                total += turn.utf8.count + 1
            }
            total += "{\"commit\":{\"control\":\"commit\",\"tick\":\(budget + 1)}}".utf8.count
        }
        return total
    }

    // MARK: - Contract (T-013)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: LockSaveStates.experienceID))
        // On the fresh gl-001 (S 4, wheel 0 fixed, wheel 1 free, budget 5): every action is accepted; the commit at
        // offsets [0, 0] is blocked, which is an accepted action.
        let actions: [ScriptedAction] = [ScriptedAction("lock.turn", [1, -1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("lock.turn", [1, 1]),
                                         ScriptedAction("hint.next"), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [1]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("lock.turn", [0, 1]),
                                          ScriptedAction("lock.turn", [1, 0]), ScriptedAction("lock.turn", [2, 1]),
                                          ScriptedAction("lock.turn", [1, 0.5]), ScriptedAction("lock.turn", [6, 1]),
                                          ScriptedAction("lock.turn", [1, 2]), ScriptedAction("lock.turn", [1]),
                                          ScriptedAction("settings.clues", [1.5]), ScriptedAction("bogus")]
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
        #expect(Core.digestDomain == "r03-g06.gradient-locksmith.v2")
        #expect(Core.migrations.currentVersion == 2 && GradientLocksmithSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        #expect(Core.qualityTiers == 4)
        #expect(Core.displayName == "Gradient Locksmith" && Core.firstLevelID == "gl-001")
        #expect(Core.levelNumbers == 1...100 && Core.wheelRange == 0...5 && Core.directionRange == -1...1)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs, "the 12 controls in declaration order")
        #expect(Core.actionIDs == Self.controlIDs, "actionIDs are the 12 ids in declaration order")
        guard Core.controls.count == Self.controlIDs.count else { return }
        #expect(Core.controls[0].ranges == [0...5, -1...1])
        #expect(Core.controls[5].ranges == [1...100] && Core.controls[7].ranges == [1...100])
        #expect(Core.controls[10].ranges == [0...1] && Core.controls[11].ranges == [0...2])
        let plain: [Int] = [1, 2, 3, 4, 6, 8, 9]
        for index in plain { #expect(Core.controls[index].ranges.isEmpty, "\(Self.controlIDs[index])") }
    }

    @Test func aFreshPrepareOpensLevelOneForEverySeed() async throws {
        let one: GradientLocksmithLevel = try LockSaveStates.entry("gl-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "gl-001" && core.save.play == GradientLocksmithPlay(level: one).state)
            #expect(core.playState == core.save.play)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.watchText == nil)
            #expect(core.dropped == 0 && core.hintLevel == 0 && !core.aided)
            #expect(core.keptSolution(level: "gl-001") == nil)
        }
    }

    // MARK: - Save and restore (T-013)

    /// One case per state: two restores of a deep state are slow in a debug build, and the time allowance applies
    /// to each case.
    @Test(arguments: LockSaveStates.names)
    func snapshotThenRestoreKeepsTheDigestForTheTwelveStates(_ name: String) async throws {
        #expect(try await LockSaveStates.states().count == 12)
        let named: LockNamedState = try await LockSaveStates.state(name)
        let core: Core = named.driver.core
        let payload: Data = try core.snapshotPayload()
        #expect(payload == core.save.encoded(), "\(name): the snapshot is the save")
        let once: Core = try Core.restore(payload: payload, seed: 0)
        let twice: Core = try Core.restore(payload: payload, seed: 7)
        let expected: String = try Self.digest(core)
        #expect(try Self.digest(once) == expected, "\(name) restore keeps the digest")
        #expect(try Self.digest(twice) == expected, "\(name) restore is pure")
        #expect(once.save == core.save && once.dropped == 0, "\(name) restores the save")
        #expect(once.playState == core.playState, "\(name) restores the play state")
        #expect(once.playState.offsets == core.playState.offsets, "\(name) restores the offsets in wheel order")
        #expect(once.playState.fingerprint == core.playState.fingerprint, "\(name) restores the fingerprint")
        #expect(once.aided == core.aided, "\(name) restores the aided flag")
        #expect(once.hintLevel == 0, "\(name): the ladder level is not saved")
        #expect(once.watchPosition == nil && once.watchState == nil, "\(name) restores into play mode")
        #expect(try once.snapshotPayload() == payload, "\(name) snapshot of the restore")
        print("PROBE state-digest \(name) \(expected)")
        // Every pin is filled (two agreeing host runs, 2026-12-06); an empty pin would fail the pins test below.
        let pinned: String = Self.pinnedStateDigests[name] ?? ""
        if !pinned.isEmpty { #expect(pinned == expected, "\(name) pinned state digest") }
    }

    @Test func theStateDigestPinsAreFilled() {
        var empty: [String] = []
        for name in LockSaveStates.names {
            let pin: String = Self.pinnedStateDigests[name] ?? ""
            if pin.isEmpty {
                empty.append(name)
            } else {
                #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) pin is 64 hex digits")
            }
        }
        #expect(Self.pinnedStateDigests.count == LockSaveStates.names.count, "one pin slot per state")
        // Every pin is set (two agreeing host runs, 2026-12-06): none may be empty.
        #expect(empty.isEmpty, "unpinned: \(empty)")
        print("PROBE state-digest-pins empty=\(empty.count) \(empty.joined(separator: ","))")
    }

    @Test func theAidedFlagIsInTheDigest() async throws {
        // The aided state is gl-021 after three hints and the witness turns; the same save with `play.aided` false
        // differs only by the aided flag.
        let aided: Core = try await LockSaveStates.state("aided").driver.core
        let edited: Any = try GradientLocksmithSaveTests.edited(
            try GradientLocksmithSaveTests.object(aided.save.encoded()), path: ["play", "aided"], op: "set",
            newValue: false)
        let plain: Core = try Core.restore(payload: try GradientLocksmithSaveTests.serialized(edited), seed: 0)
        #expect(aided.aided && !plain.aided)
        #expect(plain.save.play == aided.save.play && plain.save.progress == aided.save.progress)
        #expect(try Self.digest(aided) != Self.digest(plain), "the aided flag decides a future progress fact")
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: LockNamedState = try await LockSaveStates.state("mid-gl-081")
        let lastTick: Int = mid.driver.core.save.play.lastTick
        #expect(lastTick > 0)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        let before: String = try Self.digest(restored)
        let eightyOne: LockCurriculumEntry = try LockSaveStates.entry("gl-081")
        let next: LockMove = eightyOne.turns[3]
        var driver: LockCoreDriver = LockCoreDriver(core: restored, tick: lastTick - 1)
        #expect(driver.act("play.undo").code == Self.rule("r03-g06.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g06.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        var stale: Core = restored
        let old: ExperienceAction = ExperienceAction(control: "lock.turn",
                                                     values: [Double(next.wheel), Double(next.direction)],
                                                     step: lastTick - 1)
        #expect(stale.apply(old).code == Self.rule("r03-g06.staleTick"))
        #expect(try Self.digest(stale) == before)
        // The step counter continues from the stored tick: the fourth witness turn is accepted, and then undo works.
        var going: LockCoreDriver = LockCoreDriver(core: restored, tick: lastTick)
        try going.send(next)
        #expect(going.core.save.play.movesSpent == 4)
        try going.must("play.undo")
        #expect(try Self.digest(going.core) == before)
    }

    @Test func fixedAndGearedWheelsAndADirectionOfZeroAreRefusedWithTheDigestUnchanged() async throws {
        // gl-001 at its start: wheel 0 fixed, wheel 1 free, no wheel 2.
        var fresh: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
        let freshDigest: String = try Self.digest(fresh.core)
        let freshSave: GradientLocksmithSave = fresh.core.save
        #expect(fresh.act("lock.turn", [0, 1]).code == Self.rule("r03-g06.fixedWheel"), "gl-001's fixed wheel 0")
        #expect(fresh.act("lock.turn", [0, -1]).code == Self.rule("r03-g06.fixedWheel"))
        #expect(fresh.act("lock.turn", [1, 0]).code == Self.rule("r03-g06.badDirection"), "direction 0")
        #expect(fresh.act("lock.turn", [2, 1]).code == Self.rule("r03-g06.unknownControl"), "a wheel past the lock")
        #expect(try Self.digest(fresh.core) == freshDigest && fresh.core.save == freshSave)
        // gl-041 at its start: wheel 2 is geared on wheel 1.
        let base: LockCoreDriver = try await LockSaveStates.state("gl-041-start").driver
        var driver: LockCoreDriver = base
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("lock.turn", [2, 1]).code == Self.rule("r03-g06.gearedWheel"), "gl-041's geared wheel 2")
        #expect(driver.act("lock.turn", [2, -1]).code == Self.rule("r03-g06.gearedWheel"))
        #expect(driver.act("lock.turn", [0, 1]).code == Self.rule("r03-g06.fixedWheel"))
        #expect(driver.act("lock.turn", [3, 0]).code == Self.rule("r03-g06.badDirection"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == base.core.save)
    }

    @Test func theBudgetAndAnEndedLevelRefuseTurns() async throws {
        // gl-001 has a budget of 5: five turns of wheel 1, then a sixth is refused.
        var driver: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
        for _ in 0..<5 { try driver.must("lock.turn", [1, -1]) }
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("lock.turn", [1, 1]).code == Self.rule("r03-g06.budgetExhausted"))
        #expect(try Self.digest(driver.core) == digest)
        // A solved play accepts no turn or commit; undo stays allowed.
        var solved: LockCoreDriver = try await LockSaveStates.state("solved").driver
        let solvedDigest: String = try Self.digest(solved.core)
        #expect(solved.act("lock.turn", [1, 1]).code == Self.rule("r03-g06.levelEnded"))
        #expect(solved.act("play.commit").code == Self.rule("r03-g06.levelEnded"))
        #expect(try Self.digest(solved.core) == solvedDigest)
        try solved.must("play.undo")
        #expect(solved.core.save.play.status == .playing)
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-gl-081", "all-100", "settings-changed", "aided", "blocked-conflict"]
        for name in names {
            var core: Core = try await LockSaveStates.state(name).driver.core
            core.reset()
            #expect(try Self.digest(core) == Self.digest(fresh), "\(name) reset digest")
            #expect(core.save == fresh.save && core.watchPosition == nil && core.dropped == 0, "\(name) reset")
            #expect(core.hintLevel == 0 && !core.aided, "\(name) reset clears the ladder")
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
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
        // The settings-changed state has the fresh digest.
        let changed: Core = try await LockSaveStates.state("settings-changed").driver.core
        #expect(try Self.digest(changed) == digest)
    }

    @Test func lockedAndNotWholeRequestsAreRefusedWithTheDigestUnchanged() async throws {
        var driver: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: GradientLocksmithSave = driver.core.save
        // At a fresh start only gl-001 is open (R03-G06-07 progress fixture "fresh": open [1]).
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g06.locked"))
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g06.locked"))
        #expect(driver.act("level.open", [21]).code == Self.rule("r03-g06.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g06.not-whole"))
        #expect(driver.act("lock.turn", [1, 0.5]).code == Self.rule("r03-g06.not-whole"))
        #expect(driver.act("lock.turn", [0.5, 1]).code == Self.rule("r03-g06.not-whole"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        #expect(try await LockSaveStates.state("fresh").driver.core.outcome == nil)
        #expect(try await LockSaveStates.state("blocked-pin").driver.core.outcome == nil)
        #expect(try await LockSaveStates.state("blocked-conflict").driver.core.outcome == nil)
        #expect(try await LockSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
        #expect(try await LockSaveStates.state("out-of-moves").driver.core.outcome?.code == "level-failed")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        let solved: Core = try await LockSaveStates.state("gl-001-solved").driver.core
        var edited: Any = try GradientLocksmithSaveTests.object(solved.save.encoded())
        // A lone commit at the start does not open gl-001.
        let commitOnly: [Any] = [["commit": ["control": "commit", "tick": 1]]]
        edited = try GradientLocksmithSaveTests.edited(edited, path: ["kept", "0", "actions"], op: "set",
                                                       newValue: commitOnly)
        edited = try GradientLocksmithSaveTests.edited(edited, path: ["kept", "0", "moves"], op: "set", newValue: 0)
        let payload: Data = try GradientLocksmithSaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(GradientLocksmithSaveTests.decoded(payload, catalog) == .failure(.badSolution("gl-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    // MARK: - Hints and the aided flag (T-013)

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: LockCurriculumEntry = try LockSaveStates.entry("gl-001")
        var driver: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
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
        var next: LockCoreDriver = LockCoreDriver(core: restored, tick: driver.tick)
        try next.playWitnessTurns(first)
        try next.must("play.commit")
        #expect(next.core.hintLevel == 0 && next.core.aided, "a turn resets the ladder level, never the flag")
        #expect(next.core.save.play.status == .solved)
        #expect(next.core.save.progress.solved == ["gl-001"])
        #expect(!next.core.save.progress.unaided.contains("gl-001"), "an aided solve is not recorded unaided")
        // On the ended play a hint is accepted and stays capped.
        for _ in 0..<4 { try next.must("hint.next") }
        #expect(next.core.hintLevel == 3)
        // Opening a level starts a new, unaided play.
        try next.must("level.open", [2])
        #expect(!next.core.aided && !next.core.save.aided && next.core.hintLevel == 0)
        // The same solve without hints is unaided.
        var plain: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
        try plain.solve(first)
        #expect(plain.core.save.progress.unaided == ["gl-001"])
    }

    @Test func theAidedStateRestoredThenSolvedIsNotUnaided() async throws {
        let named: LockNamedState = try await LockSaveStates.state("aided")
        let restored: Core = try Self.roundTripped(named.driver.core)
        #expect(restored.aided && restored.hintLevel == 0)
        var next: LockCoreDriver = LockCoreDriver(core: restored, tick: named.driver.tick)
        try next.must("play.commit")
        #expect(next.core.save.play.status == .solved && next.core.save.progress.solved.contains("gl-021"))
        #expect(!next.core.save.progress.unaided.contains("gl-021"), "gl-021 solved after hints is not unaided")
    }

    @Test func aRestartKeepsTheAidedFlag() async throws {
        var driver: LockCoreDriver = try await LockSaveStates.state("aided").driver
        try driver.must("play.restart")
        #expect(driver.core.aided && driver.core.hintLevel == 0)
    }

    // MARK: - Offline completion (T-017)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: LockCurriculum = try LockSaveStates.catalog()
        let gameCatalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        #expect(catalog.entries.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let playStart: ContinuousClock.Instant = clock.now
        var driver: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            solvedLevels += 1
        }
        let playMs: Double = Self.milliseconds(clock.now - playStart)
        let save: GradientLocksmithSave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(LockLevelList(progress: save.progress).allSolved)
        for entry in catalog.entries {
            let solution: LockKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.moves == entry.turns.count, "\(entry.level.id) kept moves")
            #expect(solution.actions == LockSaveStates.witnessActions(entry), "\(entry.level.id) kept actions")
            #expect(solution.actions.count <= 15, "\(entry.level.id): honest traces hold at most 15 actions")
            #expect(GradientLocksmithGame.verifies(solution, level: entry.level), "\(entry.level.id) replays")
            #expect(driver.core.keptSolution(level: entry.level.id) == solution, "\(entry.level.id) lookup")
        }
        let reconciled: (kept: [LockKeptSolution], dropped: Int) =
            GradientLocksmithGame.reconcile(save.kept, catalog: gameCatalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        #expect(payload.count <= GradientLocksmithSave.maxBytes, "the save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(GradientLocksmithSaveTests.decoded(payload, gameCatalog) == .success(save))
        // Timing is printed only, never asserted (CI runners are slower).
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))",
              "play-ms=\(String(format: "%.1f", playMs))")
    }

    /// Research D8: the largest honest save. Every level is solved with its witness, then as many +1/−1 pairs on its
    /// first free wheel as its slack allows (the whole budget where the slack is even, one move less where it is
    /// odd), then a commit. The save must fit 64 KiB, its kept list must stay within the bound computed from the
    /// catalog budgets, and so must the same save with all 8 idea cards seen and the tutorial finished.
    @Test func theLargestHonestSaveFits() async throws {
        let catalog: LockCurriculum = try LockSaveStates.catalog()
        let gameCatalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        var driver: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
        var budgets: Int = 0
        var expectedActions: Int = 0
        for entry in catalog.entries {
            let level: GradientLocksmithLevel = entry.level
            let slack: Int = level.budget - entry.turns.count
            #expect(slack >= 0, "\(level.id) slack \(slack)")
            let pairs: Int = slack / 2
            let free: Int = try #require(Self.firstFreeWheel(level), "\(level.id) has a free wheel")
            try driver.must("level.open", [Double(entry.index + 1)])
            try driver.playWitnessTurns(entry)
            for _ in 0..<pairs {
                try driver.must("lock.turn", [Double(free), 1])
                try driver.must("lock.turn", [Double(free), -1])
            }
            try driver.must("play.commit")
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
            let moves: Int = entry.turns.count + 2 * pairs
            #expect(driver.core.save.play.movesSpent == moves, "\(level.id) spends \(moves) moves")
            #expect(moves == level.budget - slack % 2, "\(level.id): the whole budget, one less for an odd slack")
            budgets += level.budget
            expectedActions += moves + 1
        }
        // The catalog (checked 2026-12-06): budgets sum to 740, witnesses to 460 turns, 40 levels have an odd slack,
        // so 700 kept turns and 100 commits.
        #expect(budgets == 740, "the budgets sum to 740 moves (research D8)")
        let save: GradientLocksmithSave = driver.core.save
        var actions: Int = 0
        for entry in catalog.entries {
            let solution: LockKeptSolution = try Self.kept(save, entry.level.id)
            let slack: Int = entry.level.budget - entry.turns.count
            #expect(solution.moves == entry.turns.count + 2 * (slack / 2), "\(entry.level.id) kept moves")
            #expect(solution.actions.count == solution.moves + 1, "\(entry.level.id) kept moves and a commit")
            actions += solution.actions.count
        }
        #expect(actions == expectedActions && actions == 800, "700 kept turns and 100 commits (computed: 800)")
        #expect(save.kept.count == 100)
        #expect(GradientLocksmithGame.reconcile(save.kept, catalog: gameCatalog).dropped == 0)
        #expect(save.progress.unaided.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        let object: [String: Any] = try GradientLocksmithSaveTests.object(payload)
        let keptBytes: Int = try GradientLocksmithSaveTests.serialized(try #require(object["kept"])).count
        let bound: Int = Self.keptBound(catalog)
        #expect(keptBytes <= bound, "the kept list stays within the computed bound: \(keptBytes) of \(bound)")
        #expect(payload.count <= GradientLocksmithSave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        // The core has no card action, so the 8 seen idea cards and the finished tutorial are added through the
        // public progress API; that save is the true worst case and must fit too.
        var progress: LockProgress = save.progress
        for card in LockLevelRules.cardIDs { progress = progress.markCardSeen(card) }
        progress = progress.setTutorialStep(LockLevelRules.finishedStep)
        #expect(progress.cards == LockLevelRules.cardIDs && progress.cards.count == 8, "all 8 cards seen")
        let full: GradientLocksmithSave = GradientLocksmithSave(level: save.level, play: save.play, aided: save.aided,
                                                                progress: progress, kept: save.kept,
                                                                settings: save.settings)
        let fullBytes: Data = full.encoded()
        print("PROBE worst-case-save bytes=\(fullBytes.count) without-cards=\(payload.count)",
              "kept-bytes=\(keptBytes) kept-bound=\(bound) actions=\(actions) ms=\(String(format: "%.1f", ms))")
        #expect(fullBytes.count <= GradientLocksmithSave.maxBytes, "the worst case with cards fits: \(fullBytes.count)")
        #expect(fullBytes.count >= payload.count, "the seen cards add bytes or none")
        let decoded: GradientLocksmithSave = try GradientLocksmithSave.decode(fullBytes, catalog: gameCatalog)
        #expect(decoded == full && decoded.encoded() == fullBytes, "the worst case with cards round-trips")
    }

    // MARK: - Watching (T-021)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: LockCoreDriver = try await LockSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 82]
        for number in numbers {
            let id: String = LockSaveStates.id(number)
            let level: GradientLocksmithLevel = try LockSaveStates.entry(id).level
            var driver: LockCoreDriver = all
            let solution: LockKeptSolution = try Self.kept(driver.core.save, id)
            #expect(driver.core.keptSolution(level: id) == solution)
            #expect(GradientLocksmithGame.verifies(solution, level: level), "\(id): the kept solution ends solved")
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
            let watched: LockWatching = try #require(driver.core.watchState)
            #expect(watched.play.state.status == .solved, "\(id): the last watching step is solved")
            let watching: String = Self.rule("r03-g06.watching")
            #expect(driver.act("watch.step").code == Self.rule("r03-g06.watch-end"), "\(id) past the end")
            #expect(driver.act("lock.turn", [1, 1]).code == watching, "\(id) turn")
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
        var driver: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g06.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g06.not-whole"))
        #expect(driver.act("watch.step").code == Self.rule("r03-g06.no-solution"))
        #expect(driver.act("watch.stop").code == Self.rule("r03-g06.no-solution"))
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
        // A solved level without a kept solution: gl-001-solved keeps gl-001 only, so gl-002 has none.
        var solved: LockCoreDriver = try await LockSaveStates.state("gl-001-solved").driver
        #expect(solved.act("watch.start", [2]).code == Self.rule("r03-g06.no-solution"))
    }
}
