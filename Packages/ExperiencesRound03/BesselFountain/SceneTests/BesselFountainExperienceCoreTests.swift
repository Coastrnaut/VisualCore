// BesselFountainExperienceCoreTests — feature R03-G07-08 tasks (agent F): T-R03G0708-011, T-R03G0708-015 and
// T-R03G0708-019 (FR-R03G0708-001 … 008, 011, 012; SC-R03G0708-001, 004, 006, 007; US1, US3, US4; research D6, D7,
// D8, D10; contracts/persistence.md). Written before the code it proves. Mirrors Gradient Locksmith's R03-G06-08
// experience core tests.
// - `ExperienceConformance.run` passes every check on seeds 1 … 3; the 12 controls (`fountain.step [slot 0…3, dial
//   0…1, direction −1…1]` and the shared 11-control tail) in order with their ranges, `actionIDs`, the digest domain,
//   the schema, the quality tiers and the migration chain.
// - The 12 saved states of US1 (built in BesselFountainSaveTests.swift from the fixture's recipes): the snapshot is
//   the save's bytes, snapshot → restore gives the same digest and save, and restoring twice gives the same digest
//   (printed `PROBE state-digest <name> <hex>` and compared with `pinnedStateDigests`, pinned after two agreeing host
//   runs; a "PIN" placeholder fails); reset equals a fresh prepare; undo
//   right after a restore is refused `r03-g07.nothingToUndo` and an action below the stored tick `r03-g07.staleTick`,
//   changing nothing; the settings change the save but never the digest (FR-004); `level.open` of a locked level
//   gives `r03-g07.locked` and 2.5 `r03-g07.not-whole`, digest unchanged (FR-008); a step of bf-084's fixed slot 2
//   gives `r03-g07.fixedSlot`, the mode dial of bf-001's amplitude slot 0 `r03-g07.modeLocked`, direction 0
//   `r03-g07.badDirection`, slot 3 on bf-001 `r03-g07.unknownControl`; the level limit and the pump refuse with
//   their codes; the outcome is `level-solved` / `level-failed`; a restore drops a kept solution that no longer
//   solves (counted).
// - Hints: `hint.next` three times makes the play aided; the aided flag survives snapshot → restore (the ladder level
//   does not), so the solve that follows is not recorded unaided; `hint.next` at level 3 is accepted and capped.
// - Offline completion (SC-004, SC-006, research D8, D10): the 100 catalog witnesses played through the core
//   (`level.open`, each witness triple as `fountain.step [slot, dial (0 mode, 1 level), direction]`, then
//   `play.commit`) solve 100 of 100 levels and keep 100 solutions that reconcile with 0 dropped; the final save fits
//   and round-trips; save plus restore is measured and printed `PROBE offline-completion 100/100 bytes=<n> ms=<m>`
//   (never asserted). The largest honest save of research D8 (each witness, then +1/−1 level pairs on the first
//   adjustable slot that accepts them at the solved setting, the other order or a mode pair of a full slot when the
//   limit or the pump refuses, to fill the even part of the slack, then the commit; all 8 idea cards seen and the
//   tutorial finished through the public progress API) is above the shared 65,536 and at most the game's 131,072
//   bytes, round-trips, and is printed `PROBE worst-case-save bytes=<n>`.
// - Watching bf-001, bf-041 and bf-084: "Step p of n" at every step, the kept solution ends solved,
//   `r03-g07.watch-end` past the end, `r03-g07.watching` for every play action, `level.open` and `hint.next`,
//   `r03-g07.no-solution` without a kept solution; stop restores the digest and the save exactly (SC-007).
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probes.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import BesselFountainCore
@testable import BesselFountainScene

@Suite struct BesselFountainExperienceCoreTests {
    typealias Core = BesselFountainExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The control ids in declaration order: `fountain.step`, then the shared 11-control tail (12 ids).
    static let controlIDs: [String] = ["fountain.step", "play.undo", "play.redo", "play.restart", "play.commit",
                                       "level.open", "hint.next", "watch.start", "watch.step", "watch.stop",
                                       "settings.tutorial", "settings.clues"]

    /// The pinned state digest of each state (domain the experience id), from two agreeing host runs (every run
    /// prints `PROBE state-digest <name> <hex>`); `theStateDigestPinsAreWellFormed` fails on a "PIN" placeholder.
    static let pinnedStateDigests: [String: String] = [
        "fresh":
            "062e9022b71b81c979a10a2b92153af88b40ad57f119f9a0cf65b6377db6fe27",
        "mid-bf-081":
            "f872592dbbab8356ab74eb31be8ec240568f618d8f80508fef5e7df80f9f7eb1",
        "bf-041-mode-step":
            "659da4349c37a89b58e7402895b184788dc3ba4468a5f56ae8010a4b1120c27c",
        "bf-002-first-step":
            "fd5ff75d272edcfd85ab7ddbe6fc8dc5d995941c8b67aea1e4627fb65d1ae078",
        "mid-bf-084":
            "7e198b9c5482a4a936b0bc163ec08cb8b25359007b350bf058a61ffdb8643aa6",
        "out-of-moves":
            "6dbf3bf8e91f86ffd06fa4070f4d9b1b47aa0a04db384d3de7bb8e18852f6733",
        "blocked-crown":
            "20fba93710a9165d588f58066fe0d93751596691062f93f91138bb17ade3375d",
        "blocked-lid":
            "c80041eb12fc2f538118d794ec181186301559e6357b4867edcc8bde724410aa",
        "solved":
            "c5bb9b27fed68c0b5e376b086ada1a6092e8ff42cd7d9a556b962744595b5734",
        "all-100":
            "5108e3b426c19f20692d4da85e86956bc015e403e3f805081b387fb0ae77ff0b",
        "aided":
            "58a2d1963b8ba34c56c32cfe10c3449da5925752d347c2994b61da655d7c55e3",
        "settings-changed":
            "062e9022b71b81c979a10a2b92153af88b40ad57f119f9a0cf65b6377db6fe27",
    ]

    /// The digest of `core` (the engine's convention).
    static func digest(_ core: Core) throws -> String {
        try FountainSaveStates.digest(core)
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
    static func kept(_ save: BesselFountainSave, _ id: String) throws -> FountainKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw FountainStateError.missing("kept solution \(id)")
    }

    /// The state a fresh play of `level` reaches after `actions` (refused actions leave it unchanged).
    static func replayed(_ actions: [BesselFountainAction], on level: BesselFountainLevel) -> BesselFountainState {
        var play: BesselFountainPlay = BesselFountainPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    /// Milliseconds of `elapsed`.
    static func milliseconds(_ elapsed: Duration) -> Double {
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    /// Research D8's padding pair at `setting` (the solved witness setting of `level`): the first adjustable slot,
    /// ascending, whose level dial accepts +1 then −1, else −1 then +1, else (a full slot) whose mode dial accepts
    /// +1 then −1; each pair returns to `setting`. Nil when no slot accepts a pair.
    static func paddingPair(_ level: BesselFountainLevel,
                            at setting: FountainSetting) -> (first: FountainMove, second: FountainMove)? {
        let orders: [(dial: FountainDial, direction: Int)] = [(.level, 1), (.level, -1), (.mode, 1)]
        for slot in level.adjustableSlots {
            for order in orders {
                if order.dial == .mode && level.slots[slot].kind != .full { continue }
                let first: FountainMove = FountainMove(slot: slot, dial: order.dial, direction: order.direction)
                let second: FountainMove = FountainMove(slot: slot, dial: order.dial, direction: -order.direction)
                guard case .success(let middle) = BesselFountainPlay.stepped(
                    level, setting: setting, slot: slot, dial: order.dial, direction: order.direction) else { continue }
                guard case .success(let back) = BesselFountainPlay.stepped(
                    level, setting: middle, slot: slot, dial: order.dial, direction: -order.direction) else { continue }
                if back == setting { return (first: first, second: second) }
            }
        }
        return nil
    }

    /// The byte bound of the kept list of research D8: every level solved with its whole budget, every step at the
    /// longest action form `{"step":{"control":"slot.3.level","dial":"level","direction":-1,"slot":3,"tick":t}}`,
    /// then the commit, in a sorted-key array of `{"actions","level","moves"}` objects.
    static func keptBound(_ catalog: FountainCurriculum) -> Int {
        var total: Int = 2
        for position in 0..<catalog.entries.count {
            let entry: FountainCurriculumEntry = catalog.entries[position]
            let budget: Int = entry.level.budget
            if position > 0 { total += 1 }
            total += "{\"actions\":[],\"level\":\"\(entry.level.id)\",\"moves\":\(budget)}".utf8.count
            for tick in 1...budget {
                let step: String = "{\"step\":{\"control\":\"slot.3.level\",\"dial\":\"level\",\"direction\":-1,"
                    + "\"slot\":3,\"tick\":\(tick)}}"
                total += step.utf8.count + 1
            }
            total += "{\"commit\":{\"control\":\"commit\",\"tick\":\(budget + 1)}}".utf8.count
        }
        return total
    }

    // MARK: - Contract (T-011)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: FountainSaveStates.experienceID))
        // On the fresh bf-001 (one amplitude slot at level 0, L 1, P 1, budget 5): every action is accepted; the
        // commit at level 0 is blocked, which is an accepted action.
        let actions: [ScriptedAction] = [ScriptedAction("fountain.step", [0, 1, -1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("fountain.step", [0, 1, 1]),
                                         ScriptedAction("hint.next"), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [1]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("fountain.step", [0, 0, 1]),
                                          ScriptedAction("fountain.step", [0, 1, 0]),
                                          ScriptedAction("fountain.step", [3, 1, 1]),
                                          ScriptedAction("fountain.step", [1, 1, 1]),
                                          ScriptedAction("fountain.step", [0, 1, 0.5]),
                                          ScriptedAction("fountain.step", [4, 1, 1]),
                                          ScriptedAction("fountain.step", [0, 2, 1]),
                                          ScriptedAction("fountain.step", [0, 1, 2]),
                                          ScriptedAction("fountain.step", [0, 1]),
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
        #expect(Core.digestDomain == "r03-g07.bessel-fountain.v2")
        #expect(Core.migrations.currentVersion == 2 && BesselFountainSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        #expect(Core.qualityTiers == 4)
        #expect(Core.displayName == "Bessel Fountain" && Core.firstLevelID == "bf-001")
        #expect(Core.levelNumbers == 1...100 && Core.slotRange == 0...3)
        #expect(Core.dialRange == 0...1 && Core.directionRange == -1...1)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs, "the 12 controls in declaration order")
        #expect(Core.actionIDs == Self.controlIDs, "actionIDs are the 12 ids in declaration order")
        guard Core.controls.count == Self.controlIDs.count else { return }
        #expect(Core.controls[0].ranges == [0...3, 0...1, -1...1])
        #expect(Core.controls[5].ranges == [1...100] && Core.controls[7].ranges == [1...100])
        #expect(Core.controls[10].ranges == [0...1] && Core.controls[11].ranges == [0...2])
        let plain: [Int] = [1, 2, 3, 4, 6, 8, 9]
        for index in plain { #expect(Core.controls[index].ranges.isEmpty, "\(Self.controlIDs[index])") }
    }

    @Test func aFreshPrepareOpensLevelOneForEverySeed() async throws {
        let one: BesselFountainLevel = try FountainSaveStates.entry("bf-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "bf-001" && core.save.play == BesselFountainPlay(level: one).state)
            #expect(core.playState == core.save.play)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.watchText == nil)
            #expect(core.dropped == 0 && core.hintLevel == 0 && !core.aided)
            #expect(core.keptSolution(level: "bf-001") == nil)
        }
    }

    // MARK: - Save and restore (T-011)

    /// One case per state: two restores of a deep state are slow in a debug build, and the time allowance applies
    /// to each case.
    @Test(arguments: FountainSaveStates.names)
    func snapshotThenRestoreKeepsTheDigestForTheTwelveStates(_ name: String) async throws {
        #expect(try await FountainSaveStates.states().count == 12)
        let named: FountainNamedState = try await FountainSaveStates.state(name)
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
        #expect(once.playState.setting == core.playState.setting, "\(name) restores the setting in slot order")
        #expect(once.playState.fingerprint == core.playState.fingerprint, "\(name) restores the fingerprint")
        #expect(once.aided == core.aided, "\(name) restores the aided flag")
        #expect(once.hintLevel == 0, "\(name): the ladder level is not saved")
        #expect(once.watchPosition == nil && once.watchState == nil, "\(name) restores into play mode")
        #expect(try once.snapshotPayload() == payload, "\(name) snapshot of the restore")
        print("PROBE state-digest \(name) \(expected)")
        // Every pin is filled (a placeholder fails the pins test) and must match.
        let pinned: String = Self.pinnedStateDigests[name] ?? FountainSaveStates.unpinned
        if pinned != FountainSaveStates.unpinned { #expect(pinned == expected, "\(name) pinned state digest") }
    }

    @Test func theStateDigestPinsAreWellFormed() {
        var placeholders: [String] = []
        for name in FountainSaveStates.names {
            let pin: String = Self.pinnedStateDigests[name] ?? ""
            if pin == FountainSaveStates.unpinned {
                placeholders.append(name)
                Issue.record("\(name) is not pinned")
            } else {
                #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) pin is 64 hex digits")
            }
        }
        #expect(Self.pinnedStateDigests.count == FountainSaveStates.names.count, "one pin slot per state")
        // Every state is pinned (two agreeing host runs, 2026-12-06); a placeholder fails, so nothing is skipped.
        print("PROBE state-digest-pins placeholders=\(placeholders.count) \(placeholders.joined(separator: ","))")
    }

    @Test func theAidedFlagIsInTheDigest() async throws {
        // The aided state is bf-021 after three hints and the witness steps; the same save with `play.aided` false
        // differs only by the aided flag.
        let aided: Core = try await FountainSaveStates.state("aided").driver.core
        let edited: Any = try BesselFountainSaveTests.edited(
            try BesselFountainSaveTests.object(aided.save.encoded()), path: ["play", "aided"], op: "set",
            newValue: false)
        let plain: Core = try Core.restore(payload: try BesselFountainSaveTests.serialized(edited), seed: 0)
        #expect(aided.aided && !plain.aided)
        #expect(plain.save.play == aided.save.play && plain.save.progress == aided.save.progress)
        #expect(try Self.digest(aided) != Self.digest(plain), "the aided flag decides a future progress fact")
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: FountainNamedState = try await FountainSaveStates.state("mid-bf-081")
        let lastTick: Int = mid.driver.core.save.play.lastTick
        #expect(lastTick > 0)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        let before: String = try Self.digest(restored)
        let eightyOne: FountainCurriculumEntry = try FountainSaveStates.entry("bf-081")
        let next: FountainMove = eightyOne.steps[3]
        var driver: FountainCoreDriver = FountainCoreDriver(core: restored, tick: lastTick - 1)
        #expect(driver.act("play.undo").code == Self.rule("r03-g07.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g07.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        var stale: Core = restored
        let old: ExperienceAction = ExperienceAction(control: "fountain.step",
                                                     values: [Double(next.slot),
                                                              FountainSaveStates.dialValue(next.dial),
                                                              Double(next.direction)],
                                                     step: lastTick - 1)
        #expect(stale.apply(old).code == Self.rule("r03-g07.staleTick"))
        #expect(try Self.digest(stale) == before)
        // The step counter continues from the stored tick: the fourth witness step is accepted, and then undo works.
        var going: FountainCoreDriver = FountainCoreDriver(core: restored, tick: lastTick)
        try going.send(next)
        #expect(going.core.save.play.movesSpent == 4)
        try going.must("play.undo")
        #expect(try Self.digest(going.core) == before)
    }

    @Test func lockedDialsAndBadStepsAreRefusedWithTheDigestUnchanged() async throws {
        // bf-001 at its start: one amplitude slot 0 (mode dial locked), no slot 1 … 3.
        var fresh: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        let freshDigest: String = try Self.digest(fresh.core)
        let freshSave: BesselFountainSave = fresh.core.save
        #expect(fresh.act("fountain.step", [0, 0, 1]).code == Self.rule("r03-g07.modeLocked"),
                "the mode dial of bf-001's amplitude slot 0")
        #expect(fresh.act("fountain.step", [0, 0, -1]).code == Self.rule("r03-g07.modeLocked"))
        #expect(fresh.act("fountain.step", [0, 1, 0]).code == Self.rule("r03-g07.badDirection"), "direction 0")
        #expect(fresh.act("fountain.step", [3, 1, 1]).code == Self.rule("r03-g07.unknownControl"),
                "slot 3 on bf-001")
        #expect(fresh.act("fountain.step", [1, 0, 1]).code == Self.rule("r03-g07.unknownControl"))
        #expect(try Self.digest(fresh.core) == freshDigest && fresh.core.save == freshSave)
        // bf-084 at its start: slot 2 fixed, slots 1 and 3 amplitude, slot 0 full.
        let base: FountainCoreDriver = try await FountainSaveStates.state("bf-084-start").driver
        var driver: FountainCoreDriver = base
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("fountain.step", [2, 1, 1]).code == Self.rule("r03-g07.fixedSlot"),
                "bf-084's fixed slot 2")
        #expect(driver.act("fountain.step", [2, 0, 1]).code == Self.rule("r03-g07.fixedSlot"))
        #expect(driver.act("fountain.step", [2, 1, -1]).code == Self.rule("r03-g07.fixedSlot"))
        #expect(driver.act("fountain.step", [1, 0, 1]).code == Self.rule("r03-g07.modeLocked"))
        #expect(driver.act("fountain.step", [3, 1, 0]).code == Self.rule("r03-g07.badDirection"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == base.core.save)
    }

    @Test func theLimitThePumpTheBudgetAndAnEndedLevelRefuseSteps() async throws {
        // bf-001 (L 1, budget 5): level +1 is accepted, a second +1 is past the limit.
        var limit: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        try limit.must("fountain.step", [0, 1, 1])
        let limitDigest: String = try Self.digest(limit.core)
        #expect(limit.act("fountain.step", [0, 1, 1]).code == Self.rule("r03-g07.levelLimit"))
        #expect(try Self.digest(limit.core) == limitDigest)
        // bf-084 (L 2, P 6, Σ |start level| 2): slot 0 to +2, slot 1 to +2 (Σ 6), then slot 3 to −2 would draw 7.
        var pump: FountainCoreDriver = try await FountainSaveStates.state("bf-084-start").driver
        let raises: [[Double]] = [[0, 1, 1], [0, 1, 1], [1, 1, 1], [1, 1, 1]]
        for values in raises { try pump.must("fountain.step", values) }
        let pumpDigest: String = try Self.digest(pump.core)
        #expect(pump.act("fountain.step", [3, 1, -1]).code == Self.rule("r03-g07.pumpOverrun"))
        #expect(try Self.digest(pump.core) == pumpDigest)
        // Lowering never draws more: slot 3 by +1 is accepted.
        try pump.must("fountain.step", [3, 1, 1])
        // bf-001 has a budget of 5: five steps of slot 0, then a sixth is refused.
        var driver: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        let alternating: [Double] = [-1, 1, -1, 1, -1]
        for direction in alternating { try driver.must("fountain.step", [0, 1, direction]) }
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("fountain.step", [0, 1, 1]).code == Self.rule("r03-g07.budgetExhausted"))
        #expect(try Self.digest(driver.core) == digest)
        // A solved play accepts no step or commit; undo stays allowed.
        var solved: FountainCoreDriver = try await FountainSaveStates.state("solved").driver
        let solvedDigest: String = try Self.digest(solved.core)
        #expect(solved.act("fountain.step", [0, 1, 1]).code == Self.rule("r03-g07.levelEnded"))
        #expect(solved.act("play.commit").code == Self.rule("r03-g07.levelEnded"))
        #expect(try Self.digest(solved.core) == solvedDigest)
        try solved.must("play.undo")
        #expect(solved.core.save.play.status == .playing)
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-bf-081", "all-100", "settings-changed", "aided", "blocked-lid"]
        for name in names {
            var core: Core = try await FountainSaveStates.state(name).driver.core
            core.reset()
            #expect(try Self.digest(core) == Self.digest(fresh), "\(name) reset digest")
            #expect(core.save == fresh.save && core.watchPosition == nil && core.dropped == 0, "\(name) reset")
            #expect(core.hintLevel == 0 && !core.aided, "\(name) reset clears the ladder")
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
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
        let changed: Core = try await FountainSaveStates.state("settings-changed").driver.core
        #expect(try Self.digest(changed) == digest)
    }

    @Test func lockedAndNotWholeRequestsAreRefusedWithTheDigestUnchanged() async throws {
        var driver: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: BesselFountainSave = driver.core.save
        // At a fresh start only bf-001 is open (R03-G07-07 progress fixture "fresh": open [1]).
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g07.locked"))
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g07.locked"))
        #expect(driver.act("level.open", [21]).code == Self.rule("r03-g07.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g07.not-whole"))
        #expect(driver.act("fountain.step", [0, 1, 0.5]).code == Self.rule("r03-g07.not-whole"))
        #expect(driver.act("fountain.step", [0, 0.5, 1]).code == Self.rule("r03-g07.not-whole"))
        #expect(driver.act("fountain.step", [0.5, 1, 1]).code == Self.rule("r03-g07.not-whole"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        #expect(try await FountainSaveStates.state("fresh").driver.core.outcome == nil)
        #expect(try await FountainSaveStates.state("blocked-crown").driver.core.outcome == nil)
        #expect(try await FountainSaveStates.state("blocked-lid").driver.core.outcome == nil)
        #expect(try await FountainSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
        #expect(try await FountainSaveStates.state("out-of-moves").driver.core.outcome?.code == "level-failed")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        let solved: Core = try await FountainSaveStates.state("bf-001-solved").driver.core
        var edited: Any = try BesselFountainSaveTests.object(solved.save.encoded())
        // A lone commit at the start does not raise bf-001's fountain.
        let commitOnly: [Any] = [["commit": ["control": "commit", "tick": 1]]]
        edited = try BesselFountainSaveTests.edited(edited, path: ["kept", "0", "actions"], op: "set",
                                                    newValue: commitOnly)
        edited = try BesselFountainSaveTests.edited(edited, path: ["kept", "0", "moves"], op: "set", newValue: 0)
        let payload: Data = try BesselFountainSaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(BesselFountainSaveTests.decoded(payload, catalog) == .failure(.badSolution("bf-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    // MARK: - Hints and the aided flag (T-011)

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: FountainCurriculumEntry = try FountainSaveStates.entry("bf-001")
        var driver: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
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
        var next: FountainCoreDriver = FountainCoreDriver(core: restored, tick: driver.tick)
        try next.playWitnessSteps(first)
        try next.must("play.commit")
        #expect(next.core.hintLevel == 0 && next.core.aided, "a step resets the ladder level, never the flag")
        #expect(next.core.save.play.status == .solved)
        #expect(next.core.save.progress.solved == ["bf-001"])
        #expect(!next.core.save.progress.unaided.contains("bf-001"), "an aided solve is not recorded unaided")
        // On the ended play a hint is accepted and stays capped.
        for _ in 0..<4 { try next.must("hint.next") }
        #expect(next.core.hintLevel == 3)
        // Opening a level starts a new, unaided play.
        try next.must("level.open", [2])
        #expect(!next.core.aided && !next.core.save.aided && next.core.hintLevel == 0)
        // The same solve without hints is unaided.
        var plain: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        try plain.solve(first)
        #expect(plain.core.save.progress.unaided == ["bf-001"])
    }

    @Test func theAidedStateRestoredThenSolvedIsNotUnaided() async throws {
        let named: FountainNamedState = try await FountainSaveStates.state("aided")
        let restored: Core = try Self.roundTripped(named.driver.core)
        #expect(restored.aided && restored.hintLevel == 0)
        var next: FountainCoreDriver = FountainCoreDriver(core: restored, tick: named.driver.tick)
        try next.must("play.commit")
        #expect(next.core.save.play.status == .solved && next.core.save.progress.solved.contains("bf-021"))
        #expect(!next.core.save.progress.unaided.contains("bf-021"), "bf-021 solved after hints is not unaided")
    }

    @Test func aRestartKeepsTheAidedFlag() async throws {
        var driver: FountainCoreDriver = try await FountainSaveStates.state("aided").driver
        try driver.must("play.restart")
        #expect(driver.core.aided && driver.core.hintLevel == 0)
    }

    // MARK: - Offline completion (T-015)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: FountainCurriculum = try FountainSaveStates.catalog()
        let gameCatalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        #expect(catalog.entries.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let playStart: ContinuousClock.Instant = clock.now
        var driver: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            solvedLevels += 1
        }
        let playMs: Double = Self.milliseconds(clock.now - playStart)
        let save: BesselFountainSave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(FountainLevelList(progress: save.progress).allSolved)
        for entry in catalog.entries {
            let solution: FountainKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.moves == entry.steps.count, "\(entry.level.id) kept moves")
            #expect(solution.actions == FountainSaveStates.witnessActions(entry), "\(entry.level.id) kept actions")
            #expect(solution.actions.count <= 15, "\(entry.level.id): honest traces hold at most 15 actions")
            #expect(BesselFountainGame.verifies(solution, level: entry.level), "\(entry.level.id) replays")
            #expect(driver.core.keptSolution(level: entry.level.id) == solution, "\(entry.level.id) lookup")
        }
        let reconciled: (kept: [FountainKeptSolution], dropped: Int) =
            BesselFountainGame.reconcile(save.kept, catalog: gameCatalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        #expect(payload.count <= BesselFountainSave.maxBytes, "the save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(BesselFountainSaveTests.decoded(payload, gameCatalog) == .success(save))
        // Timing is printed only, never asserted (CI runners are slower).
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))",
              "play-ms=\(String(format: "%.1f", playMs))")
    }

    /// Research D8: the largest honest save. Every level is solved with its witness, then as many padding pairs
    /// (`paddingPair`) as its slack allows (the whole budget where the slack is even, one move less where it is odd),
    /// then a commit. The save must exceed the shared 65,536 bytes, fit the game's 131,072, keep its kept list within
    /// the bound computed from the catalog budgets, and so must the same save with all 8 idea cards seen and the
    /// tutorial finished.
    @Test func theLargestHonestSaveFits() async throws {
        let catalog: FountainCurriculum = try FountainSaveStates.catalog()
        let gameCatalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        var driver: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        var budgets: Int = 0
        var witnessSteps: Int = 0
        var expectedActions: Int = 0
        for entry in catalog.entries {
            let level: BesselFountainLevel = entry.level
            let slack: Int = level.budget - entry.steps.count
            #expect(slack >= 0, "\(level.id) slack \(slack)")
            let pairs: Int = slack / 2
            let solvedSetting: FountainSetting = try FountainSaveStates.setting(after: entry.steps, on: level)
            let pair: (first: FountainMove, second: FountainMove) =
                try #require(Self.paddingPair(level, at: solvedSetting), "\(level.id) has a padding pair")
            try driver.must("level.open", [Double(entry.index + 1)])
            try driver.playWitnessSteps(entry)
            for _ in 0..<pairs {
                try driver.send(pair.first)
                try driver.send(pair.second)
            }
            try driver.must("play.commit")
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
            let moves: Int = entry.steps.count + 2 * pairs
            #expect(driver.core.save.play.movesSpent == moves, "\(level.id) spends \(moves) moves")
            #expect(moves == level.budget - slack % 2, "\(level.id): the whole budget, one less for an odd slack")
            budgets += level.budget
            witnessSteps += entry.steps.count
            expectedActions += moves + 1
        }
        // The catalog (checked 2026-12-06): budgets sum to 741, witnesses to 461 steps, 40 levels have an odd slack,
        // so 701 kept steps and 100 commits.
        #expect(budgets == 741, "the budgets sum to 741 moves (research D8)")
        #expect(witnessSteps == 461, "the witnesses sum to 461 steps")
        let save: BesselFountainSave = driver.core.save
        var actions: Int = 0
        for entry in catalog.entries {
            let solution: FountainKeptSolution = try Self.kept(save, entry.level.id)
            let slack: Int = entry.level.budget - entry.steps.count
            #expect(solution.moves == entry.steps.count + 2 * (slack / 2), "\(entry.level.id) kept moves")
            #expect(solution.actions.count == solution.moves + 1, "\(entry.level.id) kept moves and a commit")
            #expect(solution.actions.count <= 64, "\(entry.level.id) within the shared 64-action bound")
            actions += solution.actions.count
        }
        #expect(actions == expectedActions && actions == 801, "701 kept steps and 100 commits (computed: 801)")
        #expect(save.kept.count == 100)
        #expect(BesselFountainGame.reconcile(save.kept, catalog: gameCatalog).dropped == 0)
        #expect(save.progress.unaided.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        let object: [String: Any] = try BesselFountainSaveTests.object(payload)
        let keptBytes: Int = try BesselFountainSaveTests.serialized(try #require(object["kept"])).count
        let bound: Int = Self.keptBound(catalog)
        #expect(keptBytes <= bound, "the kept list stays within the computed bound: \(keptBytes) of \(bound)")
        #expect(payload.count > 65_536, "the honest worst case exceeds the shared limit: \(payload.count) bytes")
        #expect(payload.count <= BesselFountainSave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        // The core has no card action, so the 8 seen idea cards and the finished tutorial are added through the
        // public progress API; that save is the true worst case and must fit too.
        var progress: FountainProgress = save.progress
        for card in FountainLevelRules.cardIDs { progress = progress.markCardSeen(card) }
        progress = progress.setTutorialStep(FountainLevelRules.finishedStep)
        #expect(progress.cards == FountainLevelRules.cardIDs && progress.cards.count == 8, "all 8 cards seen")
        let full: BesselFountainSave = BesselFountainSave(level: save.level, play: save.play, aided: save.aided,
                                                          progress: progress, kept: save.kept,
                                                          settings: save.settings)
        let fullBytes: Data = full.encoded()
        print("PROBE worst-case-save bytes=\(fullBytes.count) without-cards=\(payload.count)",
              "kept-bytes=\(keptBytes) kept-bound=\(bound) actions=\(actions) ms=\(String(format: "%.1f", ms))")
        #expect(fullBytes.count > 65_536, "the worst case with cards exceeds the shared limit: \(fullBytes.count)")
        #expect(fullBytes.count <= BesselFountainSave.maxBytes, "the worst case with cards fits: \(fullBytes.count)")
        #expect(fullBytes.count >= payload.count, "the seen cards add bytes or none")
        let decoded: BesselFountainSave = try BesselFountainSave.decode(fullBytes, catalog: gameCatalog)
        #expect(decoded == full && decoded.encoded() == fullBytes, "the worst case with cards round-trips")
    }

    // MARK: - Watching (T-019)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: FountainCoreDriver = try await FountainSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 84]
        for number in numbers {
            let id: String = FountainSaveStates.id(number)
            let level: BesselFountainLevel = try FountainSaveStates.entry(id).level
            var driver: FountainCoreDriver = all
            let solution: FountainKeptSolution = try Self.kept(driver.core.save, id)
            #expect(driver.core.keptSolution(level: id) == solution)
            #expect(BesselFountainGame.verifies(solution, level: level), "\(id): the kept solution ends solved")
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
            let watched: FountainWatching = try #require(driver.core.watchState)
            #expect(watched.play.state.status == .solved, "\(id): the last watching step is solved")
            let watching: String = Self.rule("r03-g07.watching")
            #expect(driver.act("watch.step").code == Self.rule("r03-g07.watch-end"), "\(id) past the end")
            #expect(driver.act("fountain.step", [0, 1, 1]).code == watching, "\(id) step")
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
        var driver: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g07.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g07.not-whole"))
        #expect(driver.act("watch.step").code == Self.rule("r03-g07.no-solution"))
        #expect(driver.act("watch.stop").code == Self.rule("r03-g07.no-solution"))
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
        // A solved level without a kept solution: bf-001-solved keeps bf-001 only, so bf-002 has none.
        var solved: FountainCoreDriver = try await FountainSaveStates.state("bf-001-solved").driver
        #expect(solved.act("watch.start", [2]).code == Self.rule("r03-g07.no-solution"))
    }
}
