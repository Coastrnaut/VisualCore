// PhasePrismExperienceCoreTests — feature R03-G08-08 tasks (agent F): T-R03G0808-012, T-R03G0808-016 and
// T-R03G0808-020 (FR-R03G0808-001 … 009, 011, 012; SC-R03G0808-001, 004, 006, 007; US1, US3, US4; research D6, D7,
// D8, D10; contracts/persistence.md). Written before the code it proves. Mirrors Bessel Fountain's R03-G07-08
// experience core tests.
// - `ExperienceConformance.run` passes every check on seeds 1 … 3; the 13 controls (`prism.phase [chamber 0…23,
//   direction −1…1]`, `prism.harmonic [packet 0…2, direction −1…1]` and the shared 11-control tail) in order with
//   their ranges, `actionIDs`, the digest domain, the schema, the quality tiers and the migration chain.
// - The 12 saved states of US1 (built in PhasePrismSaveTests.swift from the fixture's recipes): the snapshot is the
//   save's bytes, snapshot → restore gives the same digest and save, and restoring twice gives the same digest
//   (printed `PROBE state-digest <name> <hex>` and compared with `pinnedStateDigests`, pinned after two agreeing host
//   runs; a "PIN" placeholder fails); reset equals a fresh prepare; undo right after a restore is refused
//   `r03-g08.nothingToUndo` and an action at the stored tick `r03-g08.staleTick` (Prism refuses a tick not above the
//   last one), changing nothing; the settings change the save but never the digest (FR-004); `level.open` of a
//   locked level gives `r03-g08.locked` and 2.5 `r03-g08.not-whole`, digest unchanged (FR-008); `prism.phase` of
//   pp-041's fixed chamber 0 gives `r03-g08.fixedChamber`, `prism.harmonic` of pp-001's packet 0
//   `r03-g08.harmonicLocked`, direction 0 `r03-g08.badDirection`, chamber 5 on pp-001 `r03-g08.unknownControl`; the
//   budget and an ended level refuse with their codes (an ended play refuses undo and restart too); the outcome is
//   `level-solved` for a solve and nil while open; a restore drops a kept solution that no longer solves (counted).
// - Hints: `hint.next` three times makes the play aided; the aided flag survives snapshot → restore (the ladder level
//   does not), so the solve that follows is not recorded unaided; `hint.next` at level 3 is accepted and capped.
// - Offline completion (SC-004, SC-006, research D8, D10): the 100 catalog witnesses played through the core
//   (`level.open`, each witness move `["chamber.<c>", d]` as `prism.phase [c, d]` and `["harmonic.<p>", d]` as
//   `prism.harmonic [p, d]`, then `play.commit`) solve 100 of 100 levels and keep 100 solutions that reconcile with 0
//   dropped; the final save fits and round-trips; save plus restore is measured and printed `PROBE
//   offline-completion 100/100 bytes=<n> ms=<m>` (never asserted). The largest honest save of research D8 (each
//   witness, then +1/−1 pairs on the first adjustable chamber to fill the even part of the slack, then the commit;
//   all 8 idea cards seen and the tutorial finished through the public progress API) is at most the shared 65,536
//   bytes, round-trips, and is printed `PROBE worst-case-save bytes=<n>`.
// - Watching pp-001, pp-041 (a harmonic turn) and pp-096 (8 chambers, 6 lanes, 8 layers): "Step p of n" at every step,
//   the kept solution ends solved, `r03-g08.watch-end` past the end, `r03-g08.watching` for every play action,
//   `level.open` and `hint.next`, `r03-g08.no-solution` without a kept solution; stop restores the digest and the save
//   exactly (SC-007).
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probes.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import PhasePrismCore
@testable import PhasePrismScene

@Suite struct PhasePrismExperienceCoreTests {
    typealias Core = PhasePrismExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The control ids in declaration order: `prism.phase`, `prism.harmonic`, then the shared 11-control tail
    /// (13 ids, research D6).
    static let controlIDs: [String] = ["prism.phase", "prism.harmonic", "play.undo", "play.redo", "play.restart",
                                       "play.commit", "level.open", "hint.next", "watch.start", "watch.step",
                                       "watch.stop", "settings.tutorial", "settings.clues"]

    /// The pinned state digest of each state (domain the experience id), from two agreeing host runs (every run
    /// prints `PROBE state-digest <name> <hex>`); `theStateDigestPinsAreWellFormed` fails on a "PIN" placeholder.
    static let pinnedStateDigests: [String: String] = [
        "fresh": "0fcf07f09db37727bf4bcd42d90bbecd1e12b552e46869fd4d0e2608d46a0e5a",
        "mid-pp-081": "20abe3071e5afc78e1d4c6af55acdd21fc7edb66cd57b16033fbdb0dfc5a8ef9",
        "pp-041-harmonic": "b3410733a7b3d300c9b750c564f143cf2cde3fa93051359414b927e57207c218",
        "pp-002-back-turn": "fff18c97eeb8f896f60d90703eba0caef1a7bc1f3f630d8c104f40620058cf91",
        "mid-pp-096": "d8dfe7536bf88309c9b631bef141af6434dd48d32042322c8fadde5a56675aa3",
        "out-of-moves": "438952115b08b9e30464c2c771c2dadae54b3a6bae1297bb4a9b74b2fa03f512",
        "failed-bead": "887db0d2fa043350b455830d9edcffcce50b61a53815b8402523d26c00d6fb56",
        "failed-trap": "e4647d0691fe8e3e3a7fca04589664ffc5ea058db74e07bfc0fd41eaffda2119",
        "solved": "69cd0be21991baab9846d221b5444a74028841ea7c768b180b6e6b92d2288775",
        "all-100": "16774417ad9320f25445ce2f3a3ef82eadc30047ec1a1463ccca55c5e174942b",
        "aided": "aab951429141ff5475589b671f790b705f57e63cef3465118b6d87bfeec8571a",
        "settings-changed": "0fcf07f09db37727bf4bcd42d90bbecd1e12b552e46869fd4d0e2608d46a0e5a",
    ]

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
    static func kept(_ save: PhasePrismSave, _ id: String) throws -> PrismKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw PrismStateError.missing("kept solution \(id)")
    }

    /// The state a fresh play of `level` reaches after `actions` (refused actions leave it unchanged).
    static func replayed(_ actions: [PhasePrismAction], on level: PhasePrismLevel) -> PrismPlayState {
        var play: PhasePrismPlay = PhasePrismPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    /// Milliseconds of `elapsed`.
    static func milliseconds(_ elapsed: Duration) -> Double {
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    /// Research D8's padding pair of `level`: the first adjustable chamber, ascending, turned +1 then −1 (a chamber
    /// dial wraps over 0 … 3, so every pair is accepted and returns to the setting it left). Nil when the level has no
    /// adjustable chamber (none in this catalog).
    static func paddingPair(_ level: PhasePrismLevel) -> (first: PrismMove, second: PrismMove)? {
        for (index, chamber) in level.chambers.enumerated() where chamber.adjustable {
            return (first: PrismMove(variable: .chamber(index), direction: 1),
                    second: PrismMove(variable: .chamber(index), direction: -1))
        }
        return nil
    }

    /// The byte bound of the kept list of research D8: every level solved with its whole budget, every turn at the
    /// longest action form (`{"harmonic":{"direction":-1,"packet":2,"tick":t}}`, two bytes longer than
    /// `{"phase":{"chamber":8,"direction":-1,"tick":t}}`), then the commit, in a sorted-key array of
    /// `{"actions","level","moves"}` objects.
    static func keptBound(_ catalog: PrismCurriculum) -> Int {
        var total: Int = 2
        for position in 0..<catalog.entries.count {
            let entry: PrismCurriculumEntry = catalog.entries[position]
            let budget: Int = entry.level.budget
            if position > 0 { total += 1 }
            total += "{\"actions\":[],\"level\":\"\(entry.level.id)\",\"moves\":\(budget)}".utf8.count
            for tick in 1...budget {
                let phase: String = "{\"phase\":{\"chamber\":8,\"direction\":-1,\"tick\":\(tick)}}"
                let harmonic: String = "{\"harmonic\":{\"direction\":-1,\"packet\":2,\"tick\":\(tick)}}"
                total += max(phase.utf8.count, harmonic.utf8.count) + 1
            }
            total += "{\"commit\":{\"tick\":\(budget + 1)}}".utf8.count
        }
        return total
    }

    // MARK: - Contract (T-012)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: PrismSaveStates.experienceID))
        // On the fresh pp-001 (one adjustable chamber at phase 1, its packet locked, budget 5): every action is
        // accepted; the commit at phase 1 is a failed check, which is an accepted action.
        let actions: [ScriptedAction] = [ScriptedAction("prism.phase", [0, -1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("prism.phase", [0, 1]),
                                         ScriptedAction("hint.next"), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [1]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("prism.phase", [0, 0]),
                                          ScriptedAction("prism.phase", [5, 1]),
                                          ScriptedAction("prism.harmonic", [0, 1]),
                                          ScriptedAction("prism.harmonic", [1, 1]),
                                          ScriptedAction("prism.phase", [0, 0.5]),
                                          ScriptedAction("prism.phase", [24, 1]),
                                          ScriptedAction("prism.harmonic", [3, 1]),
                                          ScriptedAction("prism.phase", [0, 2]),
                                          ScriptedAction("prism.phase", [0]),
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
        #expect(Core.digestDomain == "r03-g08.phase-prism.v2")
        #expect(Core.migrations.currentVersion == 2 && PhasePrismSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        #expect(Core.qualityTiers == 4)
        #expect(Core.displayName == "Phase Prism" && Core.firstLevelID == "pp-001")
        #expect(Core.levelNumbers == 1...100)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs, "the 13 controls in declaration order")
        #expect(Core.actionIDs == Self.controlIDs, "actionIDs are the 13 ids in declaration order")
        guard Core.controls.count == Self.controlIDs.count else { return }
        #expect(Core.controls[0].ranges == [0...23, -1...1], "prism.phase [chamber, direction]")
        #expect(Core.controls[1].ranges == [0...2, -1...1], "prism.harmonic [packet, direction]")
        #expect(Core.controls[6].ranges == [1...100] && Core.controls[8].ranges == [1...100])
        #expect(Core.controls[11].ranges == [0...1] && Core.controls[12].ranges == [0...2])
        let plain: [Int] = [2, 3, 4, 5, 7, 9, 10]
        for index in plain { #expect(Core.controls[index].ranges.isEmpty, "\(Self.controlIDs[index])") }
    }

    @Test func theQualityTierIsClampedAndOutsideTheDigest() async throws {
        var core: Core = try await Core.prepare(seed: 0)
        let digest: String = try Self.digest(core)
        let payload: Data = try core.snapshotPayload()
        let tiers: [Int] = [3, 7, -2, 1]
        let expected: [Int] = [3, 3, 0, 1]
        for index in 0..<tiers.count {
            core.setQualityTier(tiers[index])
            #expect(core.qualityTier == expected[index], "tier \(tiers[index])")
            #expect(try Self.digest(core) == digest && core.snapshotPayload() == payload)
        }
    }

    @Test func aFreshPrepareOpensLevelOneForEverySeed() async throws {
        let one: PhasePrismLevel = try PrismSaveStates.entry("pp-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "pp-001" && core.save.play == PhasePrismPlay(level: one).state)
            #expect(core.playState == core.save.play)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.watchText == nil)
            #expect(core.dropped == 0 && core.hintLevel == 0 && !core.aided)
            #expect(core.keptSolution(level: "pp-001") == nil)
        }
    }

    // MARK: - Save and restore (T-012)

    /// One case per state: two restores of a deep state are slow in a debug build, and the time allowance applies
    /// to each case.
    @Test(arguments: PrismSaveStates.names)
    func snapshotThenRestoreKeepsTheDigestForTheTwelveStates(_ name: String) async throws {
        #expect(try await PrismSaveStates.states().count == 12)
        let named: PrismNamedState = try await PrismSaveStates.state(name)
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
        #expect(once.playState.setting == core.playState.setting, "\(name) restores phases and harmonics")
        #expect(once.playState.fingerprint == core.playState.fingerprint, "\(name) restores the fingerprint")
        #expect(once.aided == core.aided, "\(name) restores the aided flag")
        #expect(once.hintLevel == 0, "\(name): the ladder level is not saved")
        #expect(once.watchPosition == nil && once.watchState == nil, "\(name) restores into play mode")
        #expect(try once.snapshotPayload() == payload, "\(name) snapshot of the restore")
        print("PROBE state-digest \(name) \(expected)")
        // Every pin is filled (a placeholder fails the pins test) and must match.
        let pinned: String = Self.pinnedStateDigests[name] ?? PrismSaveStates.unpinned
        if pinned != PrismSaveStates.unpinned { #expect(pinned == expected, "\(name) pinned state digest") }
    }

    @Test func theStateDigestPinsAreWellFormed() {
        var placeholders: [String] = []
        for name in PrismSaveStates.names {
            let pin: String = Self.pinnedStateDigests[name] ?? ""
            if pin == PrismSaveStates.unpinned {
                placeholders.append(name)
                Issue.record("\(name) is not pinned")
            } else {
                #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) pin is 64 hex digits")
            }
        }
        #expect(Self.pinnedStateDigests.count == PrismSaveStates.names.count, "one pin slot per state")
        // Every state is pinned after two agreeing host runs; a placeholder fails, so nothing is skipped.
        print("PROBE state-digest-pins placeholders=\(placeholders.count) \(placeholders.joined(separator: ","))")
    }

    @Test func theAidedFlagIsInTheDigest() async throws {
        // The aided state is pp-021 after three hints and the witness turns; the same save with `play.aided` false
        // differs only by the aided flag.
        let aided: Core = try await PrismSaveStates.state("aided").driver.core
        let edited: Any = try PhasePrismSaveTests.edited(
            try PhasePrismSaveTests.object(aided.save.encoded()), path: ["play", "aided"], op: "set",
            newValue: false)
        let plain: Core = try Core.restore(payload: try PhasePrismSaveTests.serialized(edited), seed: 0)
        #expect(aided.aided && !plain.aided)
        #expect(plain.save.play == aided.save.play && plain.save.progress == aided.save.progress)
        #expect(try Self.digest(aided) != Self.digest(plain), "the aided flag decides a future progress fact")
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: PrismNamedState = try await PrismSaveStates.state("mid-pp-081")
        let lastTick: Int = mid.driver.core.save.play.lastTick
        #expect(lastTick > 0)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        let before: String = try Self.digest(restored)
        let eightyOne: PrismCurriculumEntry = try PrismSaveStates.entry("pp-081")
        let next: PrismMove = eightyOne.moves[3]
        let control: (id: String, index: Int) = PrismSaveStates.control(next.variable)
        // The undo history starts empty after a restore (US1/AC3).
        var driver: PrismCoreDriver = PrismCoreDriver(core: restored, tick: lastTick)
        #expect(driver.act("play.undo").code == Self.rule("r03-g08.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g08.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        // An action whose tick is not above the stored last tick is stale (the play's rule).
        let staleTicks: [Int] = [lastTick, lastTick - 1]
        for tick in staleTicks {
            var stale: Core = restored
            let old: ExperienceAction = ExperienceAction(control: control.id,
                                                         values: [Double(control.index), Double(next.direction)],
                                                         step: tick)
            #expect(stale.apply(old).code == Self.rule("r03-g08.staleTick"), "tick \(tick)")
            #expect(try Self.digest(stale) == before)
        }
        // The step counter continues from the stored tick: the fourth witness turn is accepted, and then undo works.
        var going: PrismCoreDriver = PrismCoreDriver(core: restored, tick: lastTick)
        try going.send(next)
        #expect(going.core.save.play.moves == 4)
        try going.must("play.undo")
        #expect(try Self.digest(going.core) == before)
    }

    @Test func lockedDialsAndBadTurnsAreRefusedWithTheDigestUnchanged() async throws {
        // pp-001 at its start: one adjustable chamber 0, one packet locked at harmonic 1, no chamber 5.
        var fresh: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        let freshDigest: String = try Self.digest(fresh.core)
        let freshSave: PhasePrismSave = fresh.core.save
        #expect(fresh.act("prism.harmonic", [0, 1]).code == Self.rule("r03-g08.harmonicLocked"),
                "pp-001's packet 0")
        #expect(fresh.act("prism.harmonic", [0, -1]).code == Self.rule("r03-g08.harmonicLocked"))
        #expect(fresh.act("prism.phase", [0, 0]).code == Self.rule("r03-g08.badDirection"), "direction 0")
        #expect(fresh.act("prism.phase", [5, 1]).code == Self.rule("r03-g08.unknownControl"), "chamber 5 on pp-001")
        #expect(fresh.act("prism.harmonic", [1, 1]).code == Self.rule("r03-g08.unknownControl"), "packet 1")
        #expect(try Self.digest(fresh.core) == freshDigest && fresh.core.save == freshSave)
        // pp-041 at its start: chambers 0 and 3 fixed, packet 0 adjustable over [1, 3].
        let base: PrismCoreDriver = try await PrismSaveStates.state("pp-041-start").driver
        var driver: PrismCoreDriver = base
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("prism.phase", [0, 1]).code == Self.rule("r03-g08.fixedChamber"),
                "pp-041's fixed chamber 0")
        #expect(driver.act("prism.phase", [0, -1]).code == Self.rule("r03-g08.fixedChamber"))
        #expect(driver.act("prism.phase", [3, 1]).code == Self.rule("r03-g08.fixedChamber"))
        #expect(driver.act("prism.harmonic", [0, 0]).code == Self.rule("r03-g08.badDirection"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == base.core.save)
    }

    @Test func theBudgetAFailedCheckAndAnEndedLevelFollowThePlayRules() async throws {
        // Out of moves (pp-001, 5 of 5): a turn is refused, the commit is judged, restart is accepted.
        var out: PrismCoreDriver = try await PrismSaveStates.state("out-of-moves").driver
        let outDigest: String = try Self.digest(out.core)
        #expect(out.act("prism.phase", [0, 1]).code == Self.rule("r03-g08.budgetExhausted"))
        #expect(try Self.digest(out.core) == outDigest)
        try out.must("play.commit")
        if case .failedCommit = out.core.save.play.outcome {} else {
            Issue.record("the commit at phase 0 gave \(out.core.save.play.outcome.canonicalText)")
        }
        try out.must("play.restart")
        #expect(out.core.save.play.moves == 0 && out.core.save.play.outcome == .open)
        // A failed check stays open: the next accepted turn returns it to `open`.
        var dim: PrismCoreDriver = try await PrismSaveStates.state("failed-bead").driver
        try dim.must("prism.phase", [0, -1])
        #expect(dim.core.save.play.outcome == .open && dim.core.save.play.moves == 3)
        // A solved play refuses every play action, undo and restart included (`levelEnded`).
        var solved: PrismCoreDriver = try await PrismSaveStates.state("solved").driver
        let solvedDigest: String = try Self.digest(solved.core)
        let ended: String = Self.rule("r03-g08.levelEnded")
        #expect(solved.act("prism.phase", [0, 1]).code == ended)
        #expect(solved.act("play.commit").code == ended)
        #expect(solved.act("play.undo").code == ended)
        #expect(solved.act("play.restart").code == ended)
        #expect(try Self.digest(solved.core) == solvedDigest)
        // Opening a level and watching stay allowed on an ended play.
        try solved.must("watch.start", [21])
        try solved.must("watch.stop")
        try solved.must("level.open", [21])
        #expect(solved.core.save.play.outcome == .open && solved.core.save.play.moves == 0)
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-pp-081", "all-100", "settings-changed", "aided", "failed-trap"]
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
        // The settings-changed state has the fresh digest.
        let changed: Core = try await PrismSaveStates.state("settings-changed").driver.core
        #expect(try Self.digest(changed) == digest)
    }

    @Test func lockedAndNotWholeRequestsAreRefusedWithTheDigestUnchanged() async throws {
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: PhasePrismSave = driver.core.save
        // At a fresh start only pp-001 is open (R03-G08-07 progress fixture "fresh": open [1]).
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g08.locked"))
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g08.locked"))
        #expect(driver.act("level.open", [21]).code == Self.rule("r03-g08.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g08.not-whole"))
        #expect(driver.act("prism.phase", [0, 0.5]).code == Self.rule("r03-g08.not-whole"))
        #expect(driver.act("prism.phase", [0.5, 1]).code == Self.rule("r03-g08.not-whole"))
        #expect(driver.act("prism.harmonic", [0.5, 1]).code == Self.rule("r03-g08.not-whole"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        #expect(try await PrismSaveStates.state("fresh").driver.core.outcome == nil)
        #expect(try await PrismSaveStates.state("out-of-moves").driver.core.outcome == nil)
        #expect(try await PrismSaveStates.state("failed-bead").driver.core.outcome == nil)
        #expect(try await PrismSaveStates.state("failed-trap").driver.core.outcome == nil)
        #expect(try await PrismSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        let solved: Core = try await PrismSaveStates.state("pp-001-solved").driver.core
        var edited: Any = try PhasePrismSaveTests.object(solved.save.encoded())
        // A lone commit at the start does not light pp-001's bead.
        let commitOnly: [Any] = [["commit": ["tick": 1]]]
        edited = try PhasePrismSaveTests.edited(edited, path: ["kept", "0", "actions"], op: "set",
                                                newValue: commitOnly)
        edited = try PhasePrismSaveTests.edited(edited, path: ["kept", "0", "moves"], op: "set", newValue: 0)
        let payload: Data = try PhasePrismSaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(PhasePrismSaveTests.decoded(payload, catalog) == .failure(.badSolution("pp-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    // MARK: - Hints and the aided flag (T-012)

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: PrismCurriculumEntry = try PrismSaveStates.entry("pp-001")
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
        try next.playWitnessMoves(first)
        try next.must("play.commit")
        #expect(next.core.hintLevel == 0 && next.core.aided, "a turn resets the ladder level, never the flag")
        #expect(next.core.save.play.outcome == .solved)
        #expect(next.core.save.progress.solved == ["pp-001"])
        #expect(!next.core.save.progress.unaided.contains("pp-001"), "an aided solve is not recorded unaided")
        // On the ended play a hint is accepted and stays capped.
        for _ in 0..<4 { try next.must("hint.next") }
        #expect(next.core.hintLevel == 3)
        // Opening a level starts a new, unaided play.
        try next.must("level.open", [2])
        #expect(!next.core.aided && !next.core.save.aided && next.core.hintLevel == 0)
        // The same solve without hints is unaided.
        var plain: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        try plain.solve(first)
        #expect(plain.core.save.progress.unaided == ["pp-001"])
    }

    @Test func theAidedStateRestoredThenSolvedIsNotUnaided() async throws {
        let named: PrismNamedState = try await PrismSaveStates.state("aided")
        let restored: Core = try Self.roundTripped(named.driver.core)
        #expect(restored.aided && restored.hintLevel == 0)
        var next: PrismCoreDriver = PrismCoreDriver(core: restored, tick: named.driver.tick)
        try next.must("play.commit")
        #expect(next.core.save.play.outcome == .solved && next.core.save.progress.solved.contains("pp-021"))
        #expect(!next.core.save.progress.unaided.contains("pp-021"), "pp-021 solved after hints is not unaided")
    }

    @Test func aRestartKeepsTheAidedFlag() async throws {
        var driver: PrismCoreDriver = try await PrismSaveStates.state("aided").driver
        try driver.must("play.restart")
        #expect(driver.core.aided && driver.core.hintLevel == 0)
    }

    // MARK: - Offline completion (T-016)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let gameCatalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        #expect(catalog.entries.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let playStart: ContinuousClock.Instant = clock.now
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            #expect(driver.core.save.play.moves <= entry.level.budget, "\(entry.level.id) within its budget")
            solvedLevels += 1
        }
        let playMs: Double = Self.milliseconds(clock.now - playStart)
        let save: PhasePrismSave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(PrismLevelList(progress: save.progress).allSolved)
        for entry in catalog.entries {
            let solution: PrismKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.moves == entry.moves.count, "\(entry.level.id) kept moves")
            #expect(solution.actions == PrismSaveStates.witnessActions(entry), "\(entry.level.id) kept actions")
            #expect(solution.actions.count <= 13, "\(entry.level.id): honest traces hold at most 13 actions")
            #expect(PhasePrismGame.verifies(solution, level: entry.level), "\(entry.level.id) replays")
            #expect(driver.core.keptSolution(level: entry.level.id) == solution, "\(entry.level.id) lookup")
        }
        let reconciled: (kept: [PrismKeptSolution], dropped: Int) =
            PhasePrismGame.reconcile(save.kept, catalog: gameCatalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        #expect(payload.count <= PhasePrismSave.maxBytes, "the save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(PhasePrismSaveTests.decoded(payload, gameCatalog) == .success(save))
        // Timing is printed only, never asserted (CI runners are slower).
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))",
              "play-ms=\(String(format: "%.1f", playMs))")
    }

    /// Research D8: the largest honest save. Every level is solved with its witness, then as many padding pairs
    /// (`paddingPair`) as its slack allows (the whole budget where the slack is even, one move less where it is odd),
    /// then a commit. The save must fit the shared 65,536 bytes and keep its kept list within the bound computed from
    /// the catalog budgets, and so must the same save with all 8 idea cards seen and the tutorial finished.
    @Test func theLargestHonestSaveFits() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let gameCatalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        var budgets: Int = 0
        var witnessMoves: Int = 0
        var expectedActions: Int = 0
        for entry in catalog.entries {
            let level: PhasePrismLevel = entry.level
            let slack: Int = level.budget - entry.moves.count
            #expect(slack >= 0, "\(level.id) slack \(slack)")
            let pairs: Int = slack / 2
            let pair: (first: PrismMove, second: PrismMove) =
                try #require(Self.paddingPair(level), "\(level.id) has an adjustable chamber")
            try driver.must("level.open", [Double(entry.index + 1)])
            try driver.playWitnessMoves(entry)
            for _ in 0..<pairs {
                try driver.send(pair.first)
                try driver.send(pair.second)
            }
            try driver.must("play.commit")
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
            let moves: Int = entry.moves.count + 2 * pairs
            #expect(driver.core.save.play.moves == moves, "\(level.id) spends \(moves) moves")
            #expect(moves == level.budget - slack % 2, "\(level.id): the whole budget, one less for an odd slack")
            budgets += level.budget
            witnessMoves += entry.moves.count
            expectedActions += moves + 1
        }
        // The catalog (checked 2026-12-11): budgets sum to 681, witnesses to 401 turns (361 phase, 40 harmonic), 40
        // levels have an odd slack, so 641 kept turns and 100 commits.
        #expect(budgets == 681, "the budgets sum to 681 moves (research D8)")
        #expect(witnessMoves == 401, "the witnesses sum to 401 turns")
        let save: PhasePrismSave = driver.core.save
        var actions: Int = 0
        for entry in catalog.entries {
            let solution: PrismKeptSolution = try Self.kept(save, entry.level.id)
            let slack: Int = entry.level.budget - entry.moves.count
            #expect(solution.moves == entry.moves.count + 2 * (slack / 2), "\(entry.level.id) kept moves")
            #expect(solution.actions.count == solution.moves + 1, "\(entry.level.id) kept moves and a commit")
            #expect(solution.actions.count <= 13, "\(entry.level.id) within a budget of 12 and the commit")
            actions += solution.actions.count
        }
        #expect(actions == expectedActions && actions == 741, "641 kept turns and 100 commits (computed: 741)")
        #expect(save.kept.count == 100)
        #expect(PhasePrismGame.reconcile(save.kept, catalog: gameCatalog).dropped == 0)
        #expect(save.progress.unaided.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        let object: [String: Any] = try PhasePrismSaveTests.object(payload)
        let keptBytes: Int = try PhasePrismSaveTests.serialized(try #require(object["kept"])).count
        let bound: Int = Self.keptBound(catalog)
        #expect(keptBytes <= bound, "the kept list stays within the computed bound: \(keptBytes) of \(bound)")
        #expect(bound <= 65_536, "even the full-budget bound of the kept list fits: \(bound) bytes")
        #expect(payload.count <= PhasePrismSave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        // The core has no card action, so the 8 seen idea cards and the finished tutorial are added through the
        // public progress API; that save is the true worst case and must fit too.
        var progress: PrismProgress = save.progress
        for card in PrismLevelRules.cardIDs { progress = progress.markCardSeen(card) }
        progress = progress.setTutorialStep(PrismLevelRules.finishedStep)
        #expect(progress.cards == PrismLevelRules.cardIDs && progress.cards.count == 8, "all 8 cards seen")
        let full: PhasePrismSave = PhasePrismSave(level: save.level, play: save.play, aided: save.aided,
                                                  progress: progress, kept: save.kept, settings: save.settings)
        let fullBytes: Data = full.encoded()
        print("PROBE worst-case-save bytes=\(fullBytes.count) without-cards=\(payload.count)",
              "kept-bytes=\(keptBytes) kept-bound=\(bound) actions=\(actions) ms=\(String(format: "%.1f", ms))")
        #expect(fullBytes.count <= PhasePrismSave.maxBytes, "the worst case with cards fits: \(fullBytes.count)")
        #expect(fullBytes.count >= payload.count, "the seen cards add bytes or none")
        let decoded: PhasePrismSave = try PhasePrismSave.decode(fullBytes, catalog: gameCatalog)
        #expect(decoded == full && decoded.encoded() == fullBytes, "the worst case with cards round-trips")
    }

    // MARK: - Watching (T-020)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: PrismCoreDriver = try await PrismSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 96]
        for number in numbers {
            let id: String = PrismSaveStates.id(number)
            let level: PhasePrismLevel = try PrismSaveStates.entry(id).level
            var driver: PrismCoreDriver = all
            let solution: PrismKeptSolution = try Self.kept(driver.core.save, id)
            #expect(driver.core.keptSolution(level: id) == solution)
            #expect(PhasePrismGame.verifies(solution, level: level), "\(id): the kept solution ends solved")
            #expect(Self.replayed(solution.actions, on: level).outcome == .solved, "\(id): its replay solves")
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
            #expect(watched.play.state.outcome == .solved, "\(id): the last watching step is solved")
            let watching: String = Self.rule("r03-g08.watching")
            #expect(driver.act("watch.step").code == Self.rule("r03-g08.watch-end"), "\(id) past the end")
            #expect(driver.act("prism.phase", [0, 1]).code == watching, "\(id) phase turn")
            #expect(driver.act("prism.harmonic", [0, 1]).code == watching, "\(id) harmonic turn")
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

    @Test func theWatchedLevelsAreTheOnesTheSpecNames() throws {
        // pp-041's witness has a harmonic turn; pp-096 has 8 chambers on 6 lanes and 8 layers (SC-R03G0808-007).
        let fortyOne: PrismCurriculumEntry = try PrismSaveStates.entry("pp-041")
        var harmonicTurns: Int = 0
        for move in fortyOne.moves {
            if case .harmonic = move.variable { harmonicTurns += 1 }
        }
        #expect(harmonicTurns >= 1)
        let ninetySix: PhasePrismLevel = try PrismSaveStates.entry("pp-096").level
        #expect(ninetySix.chambers.count == 8 && ninetySix.lanes == 6 && ninetySix.layers == 8)
    }

    @Test func watchingWithoutAKeptSolutionIsRefused() async throws {
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g08.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g08.not-whole"))
        #expect(driver.act("watch.step").code == Self.rule("r03-g08.no-solution"))
        #expect(driver.act("watch.stop").code == Self.rule("r03-g08.no-solution"))
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
        // A solved level without a kept solution: pp-001-solved keeps pp-001 only, so pp-002 has none.
        var solved: PrismCoreDriver = try await PrismSaveStates.state("pp-001-solved").driver
        #expect(solved.act("watch.start", [2]).code == Self.rule("r03-g08.no-solution"))
    }
}
