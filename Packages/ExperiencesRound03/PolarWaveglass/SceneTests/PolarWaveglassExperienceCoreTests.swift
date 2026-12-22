// PolarWaveglassExperienceCoreTests — feature R03-G09-08 tasks (agent F): T-R03G0908-012, T-R03G0908-016 and
// T-R03G0908-020 (FR-R03G0908-001 … 009, 011, 012; SC-R03G0908-001, 004, 006, 007; US1, US3, US4; research D6, D7,
// D8, D10; contracts/persistence.md). Written before the code it proves. Mirrors Phase Prism's R03-G08-08 experience
// core tests.
// - `ExperienceConformance.run` passes every check on seeds 1 … 3; the 14 controls (`polar.petals`,
//   `polar.amplitude`, `polar.twist`, each `[lens 0…3, direction −1…1]`, and the shared 11-control tail) in order with
//   their ranges, `actionIDs`, the digest domain, the schema, the quality tiers and the migration chain.
// - The 14 saved states of US1 (built in PolarWaveglassSaveTests.swift from the fixture's recipes): the snapshot is the
//   save's bytes, snapshot → restore gives the same digest and save, and restoring twice gives the same digest
//   (printed `PROBE state-digest <name> <hex>` and compared with `pinnedStateDigests`, pinned after two agreeing host
//   runs; a "PIN" placeholder fails the pins test); reset equals a fresh prepare; undo right after a restore is
//   refused `r03-g09.nothingToUndo` and an action at or below the stored tick `r03-g09.staleTick`, changing nothing;
//   a fresh save restored accepts its first action at tick 0 (US1/AC4); the settings change the save but never the
//   digest (FR-004); `level.open` of a locked level gives `r03-g09.locked` and 2.5 `r03-g09.not-whole`, digest
//   unchanged (FR-008); `polar.amplitude` of pw-001's lens 0 gives `r03-g09.fixedDial`, direction 0
//   `r03-g09.badDirection`, lens 3 on pw-001 `r03-g09.unknownControl`, a seventh step on pw-001
//   `r03-g09.budgetExhausted`; an ended level refuses every play action `r03-g09.levelEnded` (restored too); a
//   restored out-of-moves save refuses a step, judges a commit and accepts restart; the outcome is `level-solved` for
//   a solve and nil while open; a restore drops a kept solution that no longer solves (counted).
// - Hints: `hint.next` three times makes the play aided; the aided flag survives snapshot → restore (the ladder level
//   does not), so the solve that follows is not recorded unaided; `hint.next` at level 3 is accepted and capped.
// - Offline completion (SC-004, SC-006, research D8, D10): the 100 catalog witnesses played through the core
//   (`level.open`, each witness move `["lens<i>.<dial>", d]` as `polar.<dial> [i, d]`, then `play.commit`) solve 100
//   of 100 levels and keep 100 solutions that reconcile with 0 dropped; the final save fits and round-trips; save plus
//   restore is measured and printed `PROBE offline-completion 100/100 bytes=<n> ms=<m>` (never asserted). The largest
//   honest save of research D8 (each witness, then +1/−1 pairs on the level's first adjustable dial to fill the even
//   part of the slack, an odd remainder once round a dial with a list of 3 when the level has one, then the commit;
//   all 8 idea cards seen and the tutorial finished through the public progress API) is at most the shared 65,536
//   bytes, round-trips, and is printed `PROBE worst-case-save bytes=<n> kept-bound=<b>`.
// - Watching pw-001, pw-041 (petal and amplitude steps) and pw-090 (4 lenses, 6 gates, 6 shards): "Step p of n" at
//   every step, the kept solution ends solved, `r03-g09.watch-end` past the end, `r03-g09.watching` for every play
//   action, `level.open` and `hint.next`, `r03-g09.no-solution` without a kept solution; stop restores the digest and
//   the save exactly (SC-007).
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probes.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import PolarWaveglassCore
@testable import PolarWaveglassScene

@Suite struct PolarWaveglassExperienceCoreTests {
    typealias Core = PolarWaveglassExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice
    typealias Move = PolarWaveglassPuzzle.Move

    /// The control ids in declaration order: `polar.petals`, `polar.amplitude`, `polar.twist`, then the shared
    /// 11-control tail (14 ids, research D6).
    static let controlIDs: [String] = ["polar.petals", "polar.amplitude", "polar.twist", "play.undo", "play.redo",
                                       "play.restart", "play.commit", "level.open", "hint.next", "watch.start",
                                       "watch.step", "watch.stop", "settings.tutorial", "settings.clues"]

    /// The pinned state digest of each state (domain the experience id), from two agreeing host runs (every run
    /// prints `PROBE state-digest <name> <hex>`); `theStateDigestPinsAreWellFormed` fails on a "PIN" placeholder.
    static let pinnedStateDigests: [String: String] = [
        "fresh": "fb3826b35a84eab4fd9c9913079c8cd317b543e4f7e01bdca7cf826c9c9c444f",
        "mid-pw-081": "e5c1e700056227312b05e5b49fe11687ff7bfd1c0adf1bc710fceff38e041af7",
        "pw-021-petal": "63bc245bcf680cfa25800c35b1fec42e64bfafc4b8a41f67ab8c299683129123",
        "pw-002-amplitude": "31fcaee6fc0a4372aabd7e3518b7d8ea684695c0b5d4d6dee2660933ff148084",
        "mid-pw-090": "f55b3c7a5e0e8f5131cb14e766c9cba4757f16ad24af83c4ffdb35e0361ddf92",
        "out-of-moves": "c31596c5c78a2d9f9cf53037bc299e699adaf0fe2de727d804c142ad3e181bf0",
        "failed-gate": "d855cf5a9a5bdeb922599db929442b73c82e2bd790b40154dcfb79369c3008db",
        "failed-crest": "14c6dab81d5ec5e8d330b8174a941a1361577dc9e0d2d3a90ef6d04be6752f7b",
        "failed-shard": "08756c4cb16dac774740bff2b905e943039e3537e4c13c9611abbcb60210b67d",
        "failed-stray": "4fe953c10886b861a116e7a108b917ec1f2c91225150ed13c19592f4b03692dd",
        "solved": "122ebf7923cfbadb35f8f7e2455bd728ee748d6d8112b52beea427eca50ce88b",
        "all-100": "df7e9092ce22d8c38a5588571355a166b7f25ba1f89b49ee106e5495da31025a",
        "aided": "c73ff48031a8df6ab6ae1b35221a09ffa569d1304cc625b1f701fca139e8408d",
        "settings-changed": "fb3826b35a84eab4fd9c9913079c8cd317b543e4f7e01bdca7cf826c9c9c444f",
    ]

    /// The digest of `core` (the engine's convention).
    static func digest(_ core: Core) throws -> String {
        try PolarSaveStates.digest(core)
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
    static func kept(_ save: PolarWaveglassSave, _ id: String) throws -> PolarKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw PolarStateError.missing("kept solution \(id)")
    }

    /// The state a fresh play of `level` reaches after `actions` (refused actions leave it unchanged).
    static func replayed(_ actions: [PolarWaveglassAction], on level: PolarWaveglassLevel) -> PolarPlayState {
        var play: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    /// Milliseconds of `elapsed`.
    static func milliseconds(_ elapsed: Duration) -> Double {
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    /// Research D8's padding pair of `level`: its first adjustable dial (control order) stepped +1 then −1 (every
    /// dial wraps on its ring, so every pair is accepted and returns to the setting it left). Nil when the level has
    /// no adjustable dial (none in this catalog).
    static func paddingPair(_ level: PolarWaveglassLevel) -> (first: Move, second: Move)? {
        guard let variable = PolarWaveglassRim.variables(level).first else { return nil }
        return (first: Move(variable: variable, direction: 1), second: Move(variable: variable, direction: -1))
    }

    /// Research D8's odd ring of `level`: its first adjustable dial whose allowed list has 3 values (3 steps +1 go
    /// once round it and return to the setting they left). Nil when the level has none.
    static func oddRing(_ level: PolarWaveglassLevel) -> PolarVariable? {
        for variable in PolarWaveglassRim.variables(level) {
            if PolarWaveglassRim.domain(level, variable).count == 3 { return variable }
        }
        return nil
    }

    /// The byte bound of the kept list of research D8: every level solved with its whole budget, every step written
    /// with the level's longest adjustable control id and direction −1 (`{"step":{"control":"lens3.amplitude",
    /// "direction":-1,"tick":t}}` at most), then the commit, in a sorted-key array of `{"actions","level","moves"}`
    /// objects.
    static func keptBound(_ catalog: PolarCurriculum) -> Int {
        var total: Int = 2
        for position in 0..<catalog.entries.count {
            let entry: PolarCurriculumEntry = catalog.entries[position]
            let budget: Int = entry.level.budget
            var longest: String = ""
            for variable in PolarWaveglassRim.variables(entry.level) where variable.controlID.count > longest.count {
                longest = variable.controlID
            }
            if position > 0 { total += 1 }
            total += "{\"actions\":[],\"level\":\"\(entry.level.id)\",\"moves\":\(budget)}".utf8.count
            for tick in 1...budget {
                total += "{\"step\":{\"control\":\"\(longest)\",\"direction\":-1,\"tick\":\(tick)}}".utf8.count + 1
            }
            total += "{\"commit\":{\"tick\":\(budget + 1)}}".utf8.count
        }
        return total
    }

    // MARK: - Contract (T-012)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: PolarSaveStates.experienceID))
        // On the fresh pw-001 (one lens: petals and amplitude fixed, twist 2 adjustable, budget 6): every action is
        // accepted; the commit at twist 2 is a failed check, which is an accepted action.
        let actions: [ScriptedAction] = [ScriptedAction("polar.twist", [0, -1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("polar.twist", [0, 1]),
                                         ScriptedAction("hint.next"), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [1]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("polar.twist", [0, 0]),
                                          ScriptedAction("polar.twist", [3, 1]),
                                          ScriptedAction("polar.amplitude", [0, 1]),
                                          ScriptedAction("polar.petals", [0, 1]),
                                          ScriptedAction("polar.twist", [0, 0.5]),
                                          ScriptedAction("polar.twist", [4, 1]),
                                          ScriptedAction("polar.petals", [1, 1]),
                                          ScriptedAction("polar.twist", [0, 2]),
                                          ScriptedAction("polar.twist", [0]),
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
        #expect(Core.digestDomain == "r03-g09.polar-waveglass.v2")
        #expect(Core.migrations.currentVersion == 2 && PolarWaveglassSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        #expect(Core.qualityTiers == 4)
        #expect(Core.displayName == "Polar Waveglass" && Core.firstLevelID == "pw-001")
        #expect(Core.levelNumbers == 1...100)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs, "the 14 controls in declaration order")
        #expect(Core.actionIDs == Self.controlIDs, "actionIDs are the 14 ids in declaration order")
        guard Core.controls.count == Self.controlIDs.count else { return }
        for index in 0..<3 {
            #expect(Core.controls[index].ranges == [0...3, -1...1], "\(Self.controlIDs[index]) [lens, direction]")
        }
        #expect(Core.controls[7].ranges == [1...100] && Core.controls[9].ranges == [1...100])
        #expect(Core.controls[12].ranges == [0...1] && Core.controls[13].ranges == [0...2])
        let plain: [Int] = [3, 4, 5, 6, 8, 10, 11]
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
        let one: PolarWaveglassLevel = try PolarSaveStates.entry("pw-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "pw-001" && core.save.play == PolarWaveglassPlay(level: one).state)
            #expect(core.playState == core.save.play && core.playState.lastTick == nil)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.watchText == nil)
            #expect(core.dropped == 0 && core.hintLevel == 0 && !core.aided)
            #expect(core.keptSolution(level: "pw-001") == nil)
        }
    }

    // MARK: - Save and restore (T-012)

    /// One case per state: two restores of a deep state are slow in a debug build, and the time allowance applies
    /// to each case.
    @Test(arguments: PolarSaveStates.names)
    func snapshotThenRestoreKeepsTheDigestForTheFourteenStates(_ name: String) async throws {
        #expect(try await PolarSaveStates.states().count == 14)
        let named: PolarNamedState = try await PolarSaveStates.state(name)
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
        #expect(once.playState.setting == core.playState.setting, "\(name) restores petals, amplitudes and twists")
        #expect(once.playState.lastTick == core.playState.lastTick, "\(name) restores the last tick")
        #expect(once.playState.fingerprint == core.playState.fingerprint, "\(name) restores the fingerprint")
        #expect(once.aided == core.aided, "\(name) restores the aided flag")
        #expect(once.hintLevel == 0, "\(name): the ladder level is not saved")
        #expect(once.watchPosition == nil && once.watchState == nil, "\(name) restores into play mode")
        #expect(try once.snapshotPayload() == payload, "\(name) snapshot of the restore")
        print("PROBE state-digest \(name) \(expected)")
        // A filled pin must match; a placeholder fails `theStateDigestPinsAreWellFormed` instead.
        let pinned: String = Self.pinnedStateDigests[name] ?? PolarSaveStates.unpinned
        if pinned != PolarSaveStates.unpinned { #expect(pinned == expected, "\(name) pinned state digest") }
    }

    @Test func theStateDigestPinsAreWellFormed() {
        var placeholders: [String] = []
        for name in PolarSaveStates.names {
            let pin: String = Self.pinnedStateDigests[name] ?? ""
            if pin == PolarSaveStates.unpinned {
                placeholders.append(name)
                Issue.record("\(name) is not pinned")
            } else {
                #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) pin is 64 hex digits")
            }
        }
        #expect(Self.pinnedStateDigests.count == PolarSaveStates.names.count, "one pin slot per state")
        // Every state is pinned after two agreeing host runs; a placeholder fails, so nothing is skipped.
        print("PROBE state-digest-pins placeholders=\(placeholders.count) \(placeholders.joined(separator: ","))")
    }

    @Test func theAidedFlagIsInTheDigest() async throws {
        // The aided state is pw-021 after three hints and the witness steps; the same save with `play.aided` false
        // differs only by the aided flag.
        let aided: Core = try await PolarSaveStates.state("aided").driver.core
        let edited: Any = try PolarWaveglassSaveTests.edited(
            try PolarWaveglassSaveTests.object(aided.save.encoded()), path: ["play", "aided"], op: "set",
            newValue: false)
        let plain: Core = try Core.restore(payload: try PolarWaveglassSaveTests.serialized(edited), seed: 0)
        #expect(aided.aided && !plain.aided)
        #expect(plain.save.play == aided.save.play && plain.save.progress == aided.save.progress)
        #expect(try Self.digest(aided) != Self.digest(plain), "the aided flag decides a future progress fact")
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: PolarNamedState = try await PolarSaveStates.state("mid-pw-081")
        let lastTick: Int = try #require(mid.driver.core.save.play.lastTick)
        #expect(lastTick > 0)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        #expect(restored.playState.lastTick == lastTick)
        let before: String = try Self.digest(restored)
        let eightyOne: PolarCurriculumEntry = try PolarSaveStates.entry("pw-081")
        let next: Move = eightyOne.moves[3]
        let control: String = PolarSaveStates.control(next.variable)
        // The undo history starts empty after a restore (US1/AC3).
        var driver: PolarCoreDriver = PolarCoreDriver(core: restored, tick: lastTick)
        #expect(driver.act("play.undo").code == Self.rule("r03-g09.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g09.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        // An action whose tick is not above the stored last tick is stale (the play's rule).
        let staleTicks: [Int] = [lastTick, lastTick - 1]
        for tick in staleTicks {
            var stale: Core = restored
            let old: ExperienceAction = ExperienceAction(control: control,
                                                         values: [Double(next.variable.lens), Double(next.direction)],
                                                         step: tick)
            #expect(stale.apply(old).code == Self.rule("r03-g09.staleTick"), "tick \(tick)")
            #expect(try Self.digest(stale) == before)
        }
        // The step counter continues from the stored tick: the fourth witness step is accepted, and then undo works.
        var going: PolarCoreDriver = PolarCoreDriver(core: restored, tick: lastTick)
        try going.send(next)
        #expect(going.core.save.play.moves == 4)
        try going.must("play.undo")
        #expect(try Self.digest(going.core) == before)
    }

    @Test func aFreshSaveRestoredAcceptsItsFirstActionAtTickZero() async throws {
        // US1/AC4: no action yet is saved as lastTick null, so the first action after a restore may carry tick 0,
        // as it could before saving.
        let fresh: Core = try await PolarSaveStates.state("fresh").driver.core
        #expect(fresh.save.play.lastTick == nil)
        let restored: Core = try Self.roundTripped(fresh)
        #expect(restored.playState.lastTick == nil)
        var before: PolarCoreDriver = PolarCoreDriver(core: fresh, tick: -1)
        var after: PolarCoreDriver = PolarCoreDriver(core: restored, tick: -1)
        try before.must("polar.twist", [0, -1])
        try after.must("polar.twist", [0, -1])
        #expect(after.tick == 0 && after.core.playState.lastTick == 0)
        #expect(after.core.save == before.core.save)
        #expect(try Self.digest(after.core) == Self.digest(before.core))
    }

    @Test func fixedDialsAndBadStepsAreRefusedWithTheDigestUnchanged() async throws {
        // pw-001 at its start: one lens, petals and amplitude fixed, twist adjustable, no lens 1 … 3, budget 6.
        var fresh: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
        let freshDigest: String = try Self.digest(fresh.core)
        let freshSave: PolarWaveglassSave = fresh.core.save
        #expect(fresh.act("polar.amplitude", [0, 1]).code == Self.rule("r03-g09.fixedDial"), "pw-001's amplitude")
        #expect(fresh.act("polar.amplitude", [0, -1]).code == Self.rule("r03-g09.fixedDial"))
        #expect(fresh.act("polar.petals", [0, 1]).code == Self.rule("r03-g09.fixedDial"), "pw-001's petals")
        #expect(fresh.act("polar.twist", [0, 0]).code == Self.rule("r03-g09.badDirection"), "direction 0")
        #expect(fresh.act("polar.twist", [3, 1]).code == Self.rule("r03-g09.unknownControl"), "lens 3 on pw-001")
        #expect(fresh.act("polar.petals", [1, 1]).code == Self.rule("r03-g09.unknownControl"), "lens 1 on pw-001")
        #expect(try Self.digest(fresh.core) == freshDigest && fresh.core.save == freshSave)
        // Six steps spend the budget; a seventh is refused.
        for _ in 0..<6 { try fresh.must("polar.twist", [0, -1]) }
        let spent: String = try Self.digest(fresh.core)
        #expect(fresh.core.save.play.moves == 6)
        #expect(fresh.act("polar.twist", [0, -1]).code == Self.rule("r03-g09.budgetExhausted"), "a seventh step")
        #expect(try Self.digest(fresh.core) == spent)
        // pw-041 at its start: lens 1's twist is fixed, lens 0's petals are fixed.
        let base: PolarCoreDriver = try await PolarSaveStates.state("pw-041-start").driver
        var driver: PolarCoreDriver = base
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("polar.twist", [1, 1]).code == Self.rule("r03-g09.fixedDial"), "pw-041's lens 1 twist")
        #expect(driver.act("polar.petals", [0, -1]).code == Self.rule("r03-g09.fixedDial"))
        #expect(driver.act("polar.amplitude", [1, 0]).code == Self.rule("r03-g09.badDirection"))
        #expect(driver.act("polar.twist", [2, 1]).code == Self.rule("r03-g09.unknownControl"), "lens 2 on pw-041")
        #expect(try Self.digest(driver.core) == digest && driver.core.save == base.core.save)
    }

    @Test func theBudgetAFailedCheckAndAnEndedLevelFollowThePlayRules() async throws {
        // Out of moves (pw-001, 6 of 6): a step is refused, the commit is judged, restart is accepted.
        var out: PolarCoreDriver = try await PolarSaveStates.state("out-of-moves").driver
        let outDigest: String = try Self.digest(out.core)
        #expect(out.act("polar.twist", [0, 1]).code == Self.rule("r03-g09.budgetExhausted"))
        #expect(try Self.digest(out.core) == outDigest)
        try out.must("play.commit")
        if case .failedCommit = out.core.save.play.outcome {} else {
            Issue.record("the commit at twist 20 gave \(out.core.save.play.outcome.canonicalText)")
        }
        try out.must("play.restart")
        #expect(out.core.save.play.moves == 0 && out.core.save.play.outcome == .open)
        // A failed check stays open: a repeated commit gives the same judgement; the next accepted step returns it
        // to `open`.
        var gate: PolarCoreDriver = try await PolarSaveStates.state("failed-gate").driver
        let judged: PolarWaveglassPlay.Outcome = gate.core.save.play.outcome
        try gate.must("play.commit")
        #expect(gate.core.save.play.outcome == judged && gate.core.save.play.moves == 1)
        try gate.must("polar.twist", [0, -1])
        #expect(gate.core.save.play.outcome == .open && gate.core.save.play.moves == 2)
        // A solved play refuses every play action, undo and restart included (`levelEnded`).
        var solved: PolarCoreDriver = try await PolarSaveStates.state("solved").driver
        let solvedDigest: String = try Self.digest(solved.core)
        let ended: String = Self.rule("r03-g09.levelEnded")
        #expect(solved.act("polar.twist", [0, 1]).code == ended)
        #expect(solved.act("polar.petals", [0, 1]).code == ended)
        #expect(solved.act("play.commit").code == ended)
        #expect(solved.act("play.undo").code == ended)
        #expect(solved.act("play.redo").code == ended)
        #expect(solved.act("play.restart").code == ended)
        #expect(try Self.digest(solved.core) == solvedDigest)
        // Opening a level and watching stay allowed on an ended play.
        try solved.must("watch.start", [21])
        try solved.must("watch.stop")
        try solved.must("level.open", [21])
        #expect(solved.core.save.play.outcome == .open && solved.core.save.play.moves == 0)
        #expect(solved.core.save.play.lastTick == nil, "a level opened again starts with no tick")
    }

    @Test func restoredEndedAndSpentSavesFollowThePlayRules() async throws {
        // A restored solved save refuses every play action `levelEnded` (spec Edge Cases).
        let solvedState: PolarNamedState = try await PolarSaveStates.state("solved")
        var solved: PolarCoreDriver = PolarCoreDriver(core: try Self.roundTripped(solvedState.driver.core),
                                                      tick: solvedState.driver.tick)
        let solvedDigest: String = try Self.digest(solved.core)
        let ended: String = Self.rule("r03-g09.levelEnded")
        let playControls: [(id: String, values: [Double])] = [("polar.petals", [0, 1]), ("polar.amplitude", [0, 1]),
                                                              ("polar.twist", [0, 1]), ("play.undo", []),
                                                              ("play.redo", []), ("play.restart", []),
                                                              ("play.commit", [])]
        for control in playControls {
            #expect(solved.act(control.id, control.values).code == ended, "restored solved: \(control.id)")
        }
        #expect(try Self.digest(solved.core) == solvedDigest)
        // A restored out-of-moves save refuses a step, judges a commit and accepts restart; undo is empty.
        let outState: PolarNamedState = try await PolarSaveStates.state("out-of-moves")
        var out: PolarCoreDriver = PolarCoreDriver(core: try Self.roundTripped(outState.driver.core),
                                                   tick: outState.driver.tick)
        let outDigest: String = try Self.digest(out.core)
        #expect(out.act("polar.twist", [0, -1]).code == Self.rule("r03-g09.budgetExhausted"))
        #expect(out.act("play.undo").code == Self.rule("r03-g09.nothingToUndo"))
        #expect(try Self.digest(out.core) == outDigest)
        try out.must("play.commit")
        if case .failedCommit = out.core.save.play.outcome {} else {
            Issue.record("the restored spent commit gave \(out.core.save.play.outcome.canonicalText)")
        }
        try out.must("play.restart")
        #expect(out.core.save.play.moves == 0 && out.core.save.play.outcome == .open)
        // A restored failed check keeps its judgement and stays open.
        let gateState: PolarNamedState = try await PolarSaveStates.state("failed-gate")
        var gate: PolarCoreDriver = PolarCoreDriver(core: try Self.roundTripped(gateState.driver.core),
                                                    tick: gateState.driver.tick)
        #expect(gate.core.save.play.outcome == .failedCommit(.gateMissed(gate: 0)))
        try gate.must("play.commit")
        #expect(gate.core.save.play.outcome == .failedCommit(.gateMissed(gate: 0)))
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-pw-081", "all-100", "settings-changed", "aided", "failed-stray"]
        for name in names {
            var core: Core = try await PolarSaveStates.state(name).driver.core
            core.reset()
            #expect(try Self.digest(core) == Self.digest(fresh), "\(name) reset digest")
            #expect(core.save == fresh.save && core.watchPosition == nil && core.dropped == 0, "\(name) reset")
            #expect(core.hintLevel == 0 && !core.aided, "\(name) reset clears the ladder")
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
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
        let changed: Core = try await PolarSaveStates.state("settings-changed").driver.core
        #expect(try Self.digest(changed) == digest)
    }

    @Test func lockedAndNotWholeRequestsAreRefusedWithTheDigestUnchanged() async throws {
        var driver: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: PolarWaveglassSave = driver.core.save
        // At a fresh start only pw-001 is open (R03-G09-07 progress fixture "fresh": open [1]).
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g09.locked"))
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g09.locked"))
        #expect(driver.act("level.open", [21]).code == Self.rule("r03-g09.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g09.not-whole"))
        #expect(driver.act("polar.twist", [0, 0.5]).code == Self.rule("r03-g09.not-whole"))
        #expect(driver.act("polar.twist", [0.5, 1]).code == Self.rule("r03-g09.not-whole"))
        #expect(driver.act("polar.petals", [0.5, 1]).code == Self.rule("r03-g09.not-whole"))
        #expect(driver.act("polar.amplitude", [0.5, -1]).code == Self.rule("r03-g09.not-whole"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        let open: [String] = ["fresh", "out-of-moves", "failed-gate", "failed-crest", "failed-shard", "failed-stray"]
        for name in open {
            #expect(try await PolarSaveStates.state(name).driver.core.outcome == nil, "\(name) is open")
        }
        #expect(try await PolarSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        let solved: Core = try await PolarSaveStates.state("pw-001-solved").driver.core
        var edited: Any = try PolarWaveglassSaveTests.object(solved.save.encoded())
        // A lone commit at the start (twist 2) does not put the crest in pw-001's gate.
        let commitOnly: [Any] = [PolarWaveglassSaveTests.commitObject(tick: 1)]
        edited = try PolarWaveglassSaveTests.edited(edited, path: ["kept", "0", "actions"], op: "set",
                                                    newValue: commitOnly)
        edited = try PolarWaveglassSaveTests.edited(edited, path: ["kept", "0", "moves"], op: "set", newValue: 0)
        let payload: Data = try PolarWaveglassSaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(PolarWaveglassSaveTests.decoded(payload, catalog) == .failure(.badSolution("pw-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    // MARK: - Hints and the aided flag (T-012)

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: PolarCurriculumEntry = try PolarSaveStates.entry("pw-001")
        var driver: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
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
        var next: PolarCoreDriver = PolarCoreDriver(core: restored, tick: driver.tick)
        try next.playWitnessMoves(first)
        try next.must("play.commit")
        #expect(next.core.hintLevel == 0 && next.core.aided, "a step resets the ladder level, never the flag")
        #expect(next.core.save.play.outcome == .solved)
        #expect(next.core.save.progress.solved == ["pw-001"])
        #expect(!next.core.save.progress.unaided.contains("pw-001"), "an aided solve is not recorded unaided")
        // On the ended play a hint is accepted and stays capped.
        for _ in 0..<4 { try next.must("hint.next") }
        #expect(next.core.hintLevel == 3)
        // Opening a level starts a new, unaided play.
        try next.must("level.open", [2])
        #expect(!next.core.aided && !next.core.save.aided && next.core.hintLevel == 0)
        // The same solve without hints is unaided.
        var plain: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
        try plain.solve(first)
        #expect(plain.core.save.progress.unaided == ["pw-001"])
    }

    @Test func theAidedStateRestoredThenSolvedIsNotUnaided() async throws {
        let named: PolarNamedState = try await PolarSaveStates.state("aided")
        let restored: Core = try Self.roundTripped(named.driver.core)
        #expect(restored.aided && restored.hintLevel == 0)
        var next: PolarCoreDriver = PolarCoreDriver(core: restored, tick: named.driver.tick)
        try next.must("play.commit")
        #expect(next.core.save.play.outcome == .solved && next.core.save.progress.solved.contains("pw-021"))
        #expect(!next.core.save.progress.unaided.contains("pw-021"), "pw-021 solved after hints is not unaided")
    }

    @Test func aRestartKeepsTheAidedFlag() async throws {
        var driver: PolarCoreDriver = try await PolarSaveStates.state("aided").driver
        try driver.must("play.restart")
        #expect(driver.core.aided && driver.core.hintLevel == 0)
    }

    // MARK: - Offline completion (T-016)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: PolarCurriculum = try PolarSaveStates.catalog()
        let gameCatalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        #expect(catalog.entries.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let playStart: ContinuousClock.Instant = clock.now
        var driver: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            #expect(driver.core.save.play.moves <= entry.level.budget, "\(entry.level.id) within its budget")
            solvedLevels += 1
        }
        let playMs: Double = Self.milliseconds(clock.now - playStart)
        let save: PolarWaveglassSave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(PolarLevelList(progress: save.progress).allSolved)
        for entry in catalog.entries {
            let solution: PolarKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.moves == entry.moves.count, "\(entry.level.id) kept moves")
            #expect(solution.actions == PolarSaveStates.witnessActions(entry), "\(entry.level.id) kept actions")
            #expect(solution.actions.count <= 15, "\(entry.level.id): honest traces hold at most 15 actions")
            #expect(PolarWaveglassGame.verifies(solution, level: entry.level), "\(entry.level.id) replays")
            #expect(driver.core.keptSolution(level: entry.level.id) == solution, "\(entry.level.id) lookup")
        }
        let reconciled: (kept: [PolarKeptSolution], dropped: Int) =
            PolarWaveglassGame.reconcile(save.kept, catalog: gameCatalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        #expect(payload.count <= PolarWaveglassSave.maxBytes, "the save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(PolarWaveglassSaveTests.decoded(payload, gameCatalog) == .success(save))
        // Timing is printed only, never asserted (CI runners are slower).
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))",
              "play-ms=\(String(format: "%.1f", playMs))")
    }

    /// Research D8: the largest honest save. Every level is solved with its witness, then as many padding pairs
    /// (`paddingPair`) as the even part of its slack allows, an odd remainder once round its odd ring (`oddRing`,
    /// 3 steps) when it has one, then a commit: the whole budget, one move less on a level with an odd slack and no
    /// odd ring. The save must fit the shared 65,536 bytes and keep its kept list within the bound computed from the
    /// catalog budgets, and so must the same save with all 8 idea cards seen and the tutorial finished.
    @Test func theLargestHonestSaveFits() async throws {
        let catalog: PolarCurriculum = try PolarSaveStates.catalog()
        let gameCatalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        var driver: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
        var budgets: Int = 0
        var witnessMoves: Int = 0
        var expectedActions: Int = 0
        var oddSlack: Int = 0
        var oddRounds: Int = 0
        for entry in catalog.entries {
            let level: PolarWaveglassLevel = entry.level
            let slack: Int = level.budget - entry.moves.count
            #expect(slack >= 0, "\(level.id) slack \(slack)")
            let ring: PolarVariable? = Self.oddRing(level)
            var round: Bool = false
            if slack % 2 == 1 {
                oddSlack += 1
                if ring != nil && slack >= 3 { round = true }
            }
            let pairs: Int = round ? (slack - 3) / 2 : slack / 2
            let pair: (first: Move, second: Move) =
                try #require(Self.paddingPair(level), "\(level.id) has an adjustable dial")
            try driver.must("level.open", [Double(entry.index + 1)])
            try driver.playWitnessMoves(entry)
            for _ in 0..<pairs {
                try driver.send(pair.first)
                try driver.send(pair.second)
            }
            if round, let variable = ring {
                oddRounds += 1
                for _ in 0..<3 { try driver.send(Move(variable: variable, direction: 1)) }
            }
            try driver.must("play.commit")
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
            let moves: Int = entry.moves.count + 2 * pairs + (round ? 3 : 0)
            #expect(driver.core.save.play.moves == moves, "\(level.id) spends \(moves) moves")
            let expectedMoves: Int = round ? level.budget : level.budget - slack % 2
            #expect(moves == expectedMoves, "\(level.id): the whole budget, one less for an odd slack without a ring")
            budgets += level.budget
            witnessMoves += entry.moves.count
            expectedActions += moves + 1
        }
        // The catalog (checked 2026-12-22): budgets sum to 745, witnesses to 465 steps; 40 levels have an odd slack
        // (3), 20 of them with an odd ring, so 725 kept steps and 100 commits.
        #expect(budgets == 745, "the budgets sum to 745 moves (spec Clarifications)")
        #expect(witnessMoves == 465, "the witnesses sum to 465 steps")
        #expect(oddSlack == 40 && oddRounds == 20, "odd slacks \(oddSlack), rounds \(oddRounds)")
        let save: PolarWaveglassSave = driver.core.save
        var actions: Int = 0
        for entry in catalog.entries {
            let solution: PolarKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.actions.count == solution.moves + 1, "\(entry.level.id) kept moves and a commit")
            #expect(solution.moves <= entry.level.budget, "\(entry.level.id) kept within its budget")
            #expect(solution.actions.count <= 15, "\(entry.level.id) within a budget of 14 and the commit")
            actions += solution.actions.count
        }
        #expect(actions == expectedActions && actions == 825, "725 kept steps and 100 commits (computed: 825)")
        #expect(save.kept.count == 100)
        #expect(PolarWaveglassGame.reconcile(save.kept, catalog: gameCatalog).dropped == 0)
        #expect(save.progress.unaided.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        let object: [String: Any] = try PolarWaveglassSaveTests.object(payload)
        let keptBytes: Int = try PolarWaveglassSaveTests.serialized(try #require(object["kept"])).count
        let bound: Int = Self.keptBound(catalog)
        #expect(keptBytes <= bound, "the kept list stays within the computed bound: \(keptBytes) of \(bound)")
        #expect(bound <= 65_536, "even the full-budget bound of the kept list fits: \(bound) bytes")
        #expect(payload.count <= PolarWaveglassSave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        // The core has no card action, so the 8 seen idea cards and the finished tutorial are added through the
        // public progress API; that save is the true worst case and must fit too.
        var progress: PolarProgress = save.progress
        for card in PolarLevelRules.cardIDs { progress = progress.markCardSeen(card) }
        progress = progress.setTutorialStep(PolarLevelRules.finishedStep)
        #expect(progress.cards == PolarLevelRules.cardIDs && progress.cards.count == 8, "all 8 cards seen")
        let full: PolarWaveglassSave = PolarWaveglassSave(level: save.level, play: save.play, aided: save.aided,
                                                          progress: progress, kept: save.kept, settings: save.settings)
        let fullBytes: Data = full.encoded()
        print("PROBE worst-case-save bytes=\(fullBytes.count) kept-bound=\(bound)")
        print("PROBE worst-case-detail without-cards=\(payload.count) kept-bytes=\(keptBytes) actions=\(actions)",
              "ms=\(String(format: "%.1f", ms))")
        #expect(fullBytes.count <= PolarWaveglassSave.maxBytes, "the worst case with cards fits: \(fullBytes.count)")
        #expect(fullBytes.count >= payload.count, "the seen cards add bytes or none")
        let decoded: PolarWaveglassSave = try PolarWaveglassSave.decode(fullBytes, catalog: gameCatalog)
        #expect(decoded == full && decoded.encoded() == fullBytes, "the worst case with cards round-trips")
    }

    // MARK: - Watching (T-020)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: PolarCoreDriver = try await PolarSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 90]
        for number in numbers {
            let id: String = PolarSaveStates.id(number)
            let level: PolarWaveglassLevel = try PolarSaveStates.entry(id).level
            var driver: PolarCoreDriver = all
            let solution: PolarKeptSolution = try Self.kept(driver.core.save, id)
            #expect(driver.core.keptSolution(level: id) == solution)
            #expect(PolarWaveglassGame.verifies(solution, level: level), "\(id): the kept solution ends solved")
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
            let watched: PolarWatching = try #require(driver.core.watchState)
            #expect(watched.play.state.outcome == .solved, "\(id): the last watching step is solved")
            let watching: String = Self.rule("r03-g09.watching")
            #expect(driver.act("watch.step").code == Self.rule("r03-g09.watch-end"), "\(id) past the end")
            #expect(driver.act("polar.petals", [0, 1]).code == watching, "\(id) petal step")
            #expect(driver.act("polar.amplitude", [0, 1]).code == watching, "\(id) amplitude step")
            #expect(driver.act("polar.twist", [0, 1]).code == watching, "\(id) twist step")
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
        // pw-041's witness has two twist steps, a petal step and an amplitude step; pw-090 has 4 lenses, 6 gates and
        // 6 shards (SC-R03G0908-007).
        let fortyOne: PolarCurriculumEntry = try PolarSaveStates.entry("pw-041")
        var dials: [PolarDial] = []
        for move in fortyOne.moves { dials.append(move.variable.dial) }
        #expect(dials == [.twist, .twist, .petals, .amplitude])
        let ninety: PolarWaveglassLevel = try PolarSaveStates.entry("pw-090").level
        #expect(ninety.lenses.count == 4 && ninety.gates.count == 6 && ninety.shards.count == 6)
    }

    @Test func watchingWithoutAKeptSolutionIsRefused() async throws {
        var driver: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g09.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g09.not-whole"))
        #expect(driver.act("watch.step").code == Self.rule("r03-g09.no-solution"))
        #expect(driver.act("watch.stop").code == Self.rule("r03-g09.no-solution"))
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
        // A solved level without a kept solution: pw-001-solved keeps pw-001 only, so pw-002 has none.
        var solved: PolarCoreDriver = try await PolarSaveStates.state("pw-001-solved").driver
        #expect(solved.act("watch.start", [2]).code == Self.rule("r03-g09.no-solution"))
    }
}
