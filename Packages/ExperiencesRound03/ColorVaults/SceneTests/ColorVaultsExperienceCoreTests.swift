// ColorVaultsExperienceCoreTests — feature R03-G16-08 tasks (agent A): T-R03G1608-016, T-R03G1608-017, T-R03G1608-022
// and T-R03G1608-026 (FR-R03G1608-001, 004 … 009, 012; SC-R03G1608-001, 004, 007; US1, US3, US4;
// contracts/persistence.md, contracts/lifts.md §L2, data-model.md). Written from the contract, before the code it
// proves. Mirrors Polar Waveglass's R03-G09-08 experience core tests.
// - Restore (US1): each of the 14 states of data-model.md (built by playing in ColorVaultsSaveTests.swift) is restored
//   twice to the same digest, save and play state (printed `PROBE state-digest <name> <hex>`, compared with
//   `pinnedStateDigests` once pinned; a "PIN" placeholder fails the pins test). The 14 states have 13 digests: "fresh"
//   and "back-at-start" differ only in the last tick, which the digest leaves out. An undo after a restore is refused
//   and a restart accepted; a fresh save takes its first action at tick 0; the solved, spent and failed-check saves
//   follow the play's rules; the aided flag survives; a pending sweep is not in the save.
// - Contract: `ExperienceConformance.run` on seeds 1 … 3; the 14 controls with their ranges, the domain, schema 2, 4
//   tiers; reset equals a fresh prepare and keeps the tier; the settings change the save, never the digest; every
//   refusal code outside the save and the watching mode leaves digest and save unchanged.
// - Guide records (lift L2): the card of the open level and the tutorial step survive a restore; a request with nothing
//   to record is accepted and changes nothing.
// - Offline completion (US4): the 100 stored witnesses through the shared `CoreDriver.witnessRun`; prints
//   `PROBE completion solved=<n> kept=<n> replayed=<n>`.
// - Watching and bad solutions (US3): "Step p of n" on cv-001, cv-041 and cv-096; the refusals while watching; a second
//   start; a save while watching; a kept solution that no longer solves is dropped by the core and refused by the
//   engine; a level restored part-way and solved keeps no solution until it is played from its start.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import ColorVaultsCore
@testable import ColorVaultsScene

@Suite struct ColorVaultsExperienceCoreTests {
    typealias Core = ColorVaultsExperienceCore
    typealias Driver = CoreDriver<ColorVaultsExperienceCore>
    typealias Session = PuzzleSession<ColorVaultsGame>
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// A control and its values.
    struct Request: Sendable {
        let control: String
        let values: [Double]

        init(_ control: String, _ values: [Double] = []) {
            self.control = control
            self.values = values
        }
    }

    /// Why a test could not find what it needs.
    enum CoreTestError: Error, Sendable {
        case missing(String)
    }

    /// The experience id, the outer domain of a state digest (the engine's convention).
    static let experienceID: String = "r03-g16.color-vaults"
    /// The placeholder of a digest that is not pinned yet.
    static let unpinned: String = "PIN"

    /// The control ids in declaration order: `vault.turn`, the shared 11-control tail, the two guide records (14 ids).
    static let controlIDs: [String] = ["vault.turn", "play.undo", "play.redo", "play.restart", "play.commit",
                                       "level.open", "hint.next", "watch.start", "watch.step", "watch.stop",
                                       "settings.tutorial", "settings.clues", "guide.card", "guide.step"]

    /// The play's own controls, each with values that cv-001 … cv-100 can take apart from the play's state.
    static let playRequests: [Request] = [Request("vault.turn", [1, 1]), Request("play.undo"), Request("play.redo"),
                                          Request("play.restart"), Request("play.commit")]

    /// The pinned state digest of each state, from two agreeing host runs (every run prints
    /// `PROBE state-digest <name> <hex>`); `theStateDigestPinsAreWellFormed` fails on a "PIN" placeholder.
    static let pinnedStateDigests: [String: String] = [
        "fresh": "06f29747a1a66a105686d30c71fffdbf0acd39ce5d0a4db5f523154f0a335156",
        "back-at-start": "06f29747a1a66a105686d30c71fffdbf0acd39ce5d0a4db5f523154f0a335156",
        "wrapped-shift": "0b2f32ad4fe7824eb2dbfce70753ac33ca215e1794160e0fd1c1926b9ca6e542",
        "mid-cv-081": "1b1685d6cfd2b156291c24a779abfd852f484fef745bc5696fb16c470bdcf734",
        "largest-cv-096": "b1aa354727c5f8f2f3990c73b84a3b940ca1e857c261e99fbf52432ea5e54a80",
        "out-of-moves": "a7913cd63295439e54bb035eb8b1e382a5501cfdc77ecc1fb8a1cbeca98927c8",
        "failed-hue": "3214b73f7c406ff3cb0b03d357b34dbeb37d64a3faef159453f409eb2a3e7670",
        "failed-leak": "6bcf7dd1562480cfd11e08d26df2e51a29700b7a6303bfe6ba35c7ead5b46c04",
        "failed-hue-and-leak": "5be2fe700b4a303239b85ef7e36e74d0e4e9e4319f920f9a28826991b1031bfb",
        "failed-hue-and-clash": "ed549bf9de4c51cb9de9f3785076b192b0b47d93c926a187d5cc585f73b3b1db",
        "solved": "48ac14faf62cfa514db78eeed7af18402a7eeeeac91f0c96fa9aacf916dd19d0",
        "all-100": "cfee8968f3d8e4be208848bc160da24bf37adafedb6375ed7880fdd461483a7d",
        "aided": "d96ca923dac4aa6f42624ff727c5e0ee5cf161b33a6f72c9b391c5fe310f0725",
        "guide-facts": "40a7ab2f661fa70c33b372ca07ab3c148e02f8e3557ce27228a8dc1b488e34f6",
    ]

    // MARK: - Helpers

    /// The state digest of `core` as the engine computes it.
    static func digest(_ core: Core) throws -> String {
        try Driver.digest(core, domain: experienceID)
    }

    /// The driver of the state `name`.
    static func driver(_ name: String) async throws -> Driver {
        try await ColorVaultsSaveStates.state(name).driver
    }

    /// A driver of a fresh preparation.
    static func fresh() async throws -> Driver {
        Driver(core: try await Core.prepare(seed: 0))
    }

    /// `driver` with its core restored from its own snapshot payload; the tick goes on from the same value.
    static func restored(_ driver: Driver) throws -> Driver {
        Driver(core: try Core.restore(payload: try driver.core.snapshotPayload(), seed: 0), tick: driver.tick)
    }

    /// The rule code of a refusal: "action.rule.r03-g16." and `reason`.
    static func rule(_ reason: String) -> String {
        "action.rule.r03-g16." + reason
    }

    /// The catalog entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> VaultCurriculumEntry {
        let entries: [VaultCurriculumEntry] = try ColorVaultsSaveStates.catalog().entries
        guard number >= 1, number <= entries.count else { throw CoreTestError.missing("level \(number)") }
        return entries[number - 1]
    }

    /// The controls of the witness of `entry`, without the commit: `vault.turn` [gate, direction] per stored turn.
    static func witnessMoves(_ entry: VaultCurriculumEntry) -> [WitnessMove] {
        var moves: [WitnessMove] = []
        for turn in entry.turns {
            moves.append(WitnessMove(control: "vault.turn", values: [Double(turn.control), Double(turn.direction)]))
        }
        return moves
    }

    /// The kept solution of the witness of `entry`: its turns at ticks 1 … n and the commit at n + 1.
    static func witnessSolution(_ entry: VaultCurriculumEntry) -> VaultKeptSolution {
        var actions: [ColorVaultsAction] = []
        for turn in entry.turns {
            actions.append(.turn(gate: "g\(turn.control)", direction: turn.direction, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        return VaultKeptSolution(level: entry.level.id, actions: actions, moves: entry.turns.count)
    }

    /// Sends the witness turns of `entry` from the turn `first` on, then the commit.
    static func finish(_ driver: inout Driver, _ entry: VaultCurriculumEntry, from first: Int = 0) throws {
        for move in witnessMoves(entry).dropFirst(first) { try driver.must(move.control, move.values) }
        try driver.must("play.commit")
    }

    /// Sends `request`, which must be refused with `code` and leave the digest and the save unchanged.
    static func refuses(_ driver: inout Driver, _ request: Request, _ code: String, _ note: String) throws {
        let digest: String = try Self.digest(driver.core)
        let payload: Data = try driver.core.snapshotPayload()
        let found: String = driver.act(request.control, request.values).code
        #expect(found == code, "\(note): \(request.control) \(request.values)")
        #expect(try Self.digest(driver.core) == digest, "\(note): \(request.control) keeps the digest")
        #expect(try driver.core.snapshotPayload() == payload, "\(note): \(request.control) keeps the save")
    }

    /// Sends `request`, which must be accepted and leave the digest and the save unchanged.
    static func changesNothing(_ driver: inout Driver, _ request: Request, _ note: String) throws {
        let digest: String = try Self.digest(driver.core)
        let payload: Data = try driver.core.snapshotPayload()
        try driver.must(request.control, request.values)
        #expect(try Self.digest(driver.core) == digest, "\(note): the digest stays")
        #expect(try driver.core.snapshotPayload() == payload, "\(note): the save stays")
    }

    /// A core on the solved cv-001 whose one kept solution turns g1 four times: it ends at shift 4, one past the
    /// answer, so its commit does not solve. Built with the public session initializer, which checks nothing.
    static func coreWithABadSolution() async throws -> Core {
        var driver: Driver = try await fresh()
        try finish(&driver, try entry(1))
        var actions: [ColorVaultsAction] = []
        for tick in 1...4 { actions.append(.turn(gate: "g1", direction: 1, tick: tick)) }
        actions.append(.commit(tick: 5))
        let bad: VaultKeptSolution = VaultKeptSolution(level: "cv-001", actions: actions, moves: 4)
        let good: Session = driver.core.session
        let session: Session = Session(catalog: good.catalog, levelID: good.levelID, play: good.play, aided: good.aided,
                                       progress: good.progress, kept: [bad], settings: good.settings, dropped: 0)
        return Core(session: session)
    }

    // MARK: - The 14 states (T-016)

    @Test func theStatesRestoreToTheSameDigest() async throws {
        var digests: [String: String] = [:]
        #expect(ColorVaultsSaveStates.names.count == 14)
        for name in ColorVaultsSaveStates.names {
            let core: Core = try await Self.driver(name).core
            let payload: Data = try core.snapshotPayload()
            #expect(payload == core.save.encoded(), "\(name): the snapshot is the save")
            let once: Core = try Core.restore(payload: payload, seed: 0)
            let twice: Core = try Core.restore(payload: payload, seed: 7)
            let expected: String = try Self.digest(core)
            #expect(try Self.digest(once) == expected, "\(name): a restore keeps the digest")
            #expect(try Self.digest(twice) == expected, "\(name): a second restore gives the same digest")
            #expect(once.save == core.save && once.dropped == 0, "\(name): the save is restored")
            #expect(once.playState == core.playState, "\(name): shifts, moves, tick and outcome are restored")
            #expect(once.playState.lastTick == core.playState.lastTick, "\(name): the last tick is restored")
            #expect(once.aided == core.aided && once.hintLevel == 0, "\(name): the flag is saved, the ladder is not")
            #expect(once.watchState == nil, "\(name): a restore is in play mode")
            #expect(try once.snapshotPayload() == payload, "\(name): the snapshot of the restore")
            digests[name] = expected
            print("PROBE state-digest \(name) \(expected)")
            // A filled pin must match; a placeholder fails `theStateDigestPinsAreWellFormed` instead.
            let pinned: String = Self.pinnedStateDigests[name] ?? Self.unpinned
            if pinned != Self.unpinned { #expect(pinned == expected, "\(name): the pinned state digest") }
        }
        // The digest leaves out the last tick, the only difference between the first two states.
        #expect(digests["fresh"] == digests["back-at-start"])
        #expect(Set(digests.values).count == 13, "14 states, 13 different digests")
    }

    @Test func theStateDigestPinsAreWellFormed() {
        #expect(Self.pinnedStateDigests.count == ColorVaultsSaveStates.names.count, "one pin per state")
        for name in ColorVaultsSaveStates.names {
            let pin: String = Self.pinnedStateDigests[name] ?? ""
            #expect(pin != Self.unpinned, "\(name) is not pinned")
            #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name): the pin is 64 hex digits")
        }
    }

    // MARK: - Contract (T-016)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: Self.experienceID))
        // On the fresh cv-001 (gate 1, answer 3 turns up, budget 7): every action is accepted; the commit at the start
        // is a failed check, which is an accepted action.
        let actions: [ScriptedAction] = [ScriptedAction("vault.turn", [1, 1]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("vault.turn", [1, -1]),
                                         ScriptedAction("hint.next"), ScriptedAction("guide.card"),
                                         ScriptedAction("guide.step", [2]), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [1]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("vault.turn", [1, 0]),
                                          ScriptedAction("vault.turn", [2, 1]), ScriptedAction("vault.turn", [0, 1]),
                                          ScriptedAction("vault.turn", [12, 1]), ScriptedAction("vault.turn", [1, 2]),
                                          ScriptedAction("vault.turn", [1, 0.5]), ScriptedAction("vault.turn", [1]),
                                          ScriptedAction("guide.step", [5]), ScriptedAction("guide.step", [1.5]),
                                          ScriptedAction("guide.card", [1]), ScriptedAction("settings.clues", [1.5]),
                                          ScriptedAction("bogus")]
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
        #expect(Core.digestDomain == "r03-g16.color-vaults.v2")
        #expect(Core.schemaVersion == 2 && ColorVaultsSave.schema == 2 && Core.migrations.currentVersion == 2)
        #expect(Core.qualityTiers == 4)
        #expect(Core.recordsGuide, "Color Vaults stores its guide facts")
        #expect(Core.displayName == "Color Vaults" && Core.firstLevelID == "cv-001")
        #expect(Core.levelNumbers == 1...100 && Core.gateRange == 1...11 && Core.directionRange == -1...1)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs, "the 14 controls in declaration order")
        #expect(Core.actionIDs == Self.controlIDs, "actionIDs are the 14 ids in declaration order")
        let ranges: [String: [ClosedRange<Double>]] = ["vault.turn": [1...11, -1...1], "level.open": [1...100],
                                                       "watch.start": [1...100], "settings.tutorial": [0...1],
                                                       "settings.clues": [0...2], "guide.step": [0...4]]
        for control in Core.controls {
            #expect(control.ranges == ranges[control.id] ?? [], "\(control.id): its values")
        }
    }

    @Test func resetEqualsAFreshPrepareAndKeepsTheTier() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        #expect(fresh.qualityTier == 0)
        let names: [String] = ["mid-cv-081", "all-100", "aided", "guide-facts", "failed-hue-and-clash"]
        for name in names {
            var driver: Driver = try await Self.driver(name)
            driver.core.setQualityTier(2)
            #expect(try Self.digest(driver.core) != Self.digest(fresh), "\(name) is not the fresh state")
            if name == "all-100" { try driver.must("watch.start", [41]) }
            driver.core.reset()
            #expect(try Self.digest(driver.core) == Self.digest(fresh), "\(name): the digest after a reset")
            #expect(driver.core.save == fresh.save, "\(name): the save after a reset")
            #expect(driver.core.hintLevel == 0 && driver.core.watchState == nil && driver.core.dropped == 0)
            #expect(driver.core.qualityTier == 2, "\(name): the tier is no game state")
        }
        // The tier is clamped to 0 … 3 and in neither the digest nor the save.
        var core: Core = fresh
        let tiers: [Int] = [3, 7, -2, 1]
        let expected: [Int] = [3, 3, 0, 1]
        for index in 0..<tiers.count {
            core.setQualityTier(tiers[index])
            #expect(core.qualityTier == expected[index], "tier \(tiers[index])")
            #expect(try Self.digest(core) == Self.digest(fresh) && core.save == fresh.save)
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: Driver = try await Self.fresh()
        let digest: String = try Self.digest(driver.core)
        let payload: Data = try driver.core.snapshotPayload()
        #expect(driver.core.save.settings == GuideSettings.standard)
        try driver.must("settings.tutorial", [0])
        #expect(!driver.core.save.settings.tutorial)
        #expect(try driver.core.snapshotPayload() != payload)
        #expect(try Self.digest(driver.core) == digest)
        let values: [Double] = [1, 2, 0]
        let expected: [Choice] = [.on, .off, .system]
        for index in 0..<values.count {
            try driver.must("settings.clues", [values[index]])
            #expect(driver.core.save.settings.clues == expected[index], "clues \(values[index])")
            #expect(try Self.restored(driver).core.save.settings == driver.core.save.settings, "the settings are saved")
            #expect(try Self.digest(driver.core) == digest, "clues \(values[index]): the digest stays")
        }
        try driver.must("settings.tutorial", [1])
        #expect(try driver.core.snapshotPayload() == payload)
    }

    // MARK: - After a restore (T-016)

    @Test func undoAfterARestoreIsRefusedAndARestartAccepted() async throws {
        let mid: Driver = try await Self.driver("mid-cv-081")
        let start: VaultSetting = try Self.entry(81).level.startSetting
        #expect(mid.core.play.canUndo, "the play before the save has an undo")
        let lastTick: Int = try #require(mid.core.playState.lastTick)
        let base: Driver = try Self.restored(mid)
        let digest: String = try Self.digest(base.core)
        var driver: Driver = base
        try Self.refuses(&driver, Request("play.undo"), Self.rule("nothingToUndo"), "after a restore")
        try Self.refuses(&driver, Request("play.redo"), Self.rule("nothingToRedo"), "after a restore")
        // The tick goes on from the stored one: at or below it an action is stale.
        for tick in [lastTick, lastTick - 1] {
            var stale: Core = base.core
            let old: ExperienceAction = ExperienceAction(control: "play.restart", values: [], step: tick)
            #expect(stale.apply(old).code == Self.rule("staleTick"), "tick \(tick)")
            #expect(try Self.digest(stale) == digest)
        }
        // A restart is accepted and is itself an undoable step.
        try driver.must("play.restart")
        #expect(driver.core.playState.setting == start && driver.core.playState.moves == 0)
        #expect(driver.core.playState.outcome == .open)
        try driver.must("play.undo")
        #expect(try Self.digest(driver.core) == digest, "the undo of the restart is the restored play")
    }

    @Test func aFreshSaveRestoredAcceptsItsFirstActionAtTickZero() async throws {
        let core: Core = try await Core.prepare(seed: 0)
        #expect(core.playState.lastTick == nil)
        var before: Driver = Driver(core: core, tick: -1)
        var after: Driver = try Self.restored(before)
        #expect(after.core.playState.lastTick == nil, "no action yet is saved as null")
        try before.must("vault.turn", [1, 1])
        try after.must("vault.turn", [1, 1])
        #expect(after.tick == 0 && after.core.playState.lastTick == 0)
        #expect(after.core.save == before.core.save)
        #expect(try Self.digest(after.core) == Self.digest(before.core))
        // The save of that first action, 1 move at tick 0, is accepted too.
        #expect(try Self.restored(after).core.save == after.core.save)
    }

    @Test func restoredEndedSpentAndFailedSavesFollowThePlayRules() async throws {
        // Solved cv-021: every play action is refused; watching and opening a level work.
        var solved: Driver = try Self.restored(try await Self.driver("solved"))
        #expect(solved.core.outcome?.code == "level-solved")
        for request in Self.playRequests {
            try Self.refuses(&solved, request, Self.rule("levelEnded"), "restored solved")
        }
        try solved.must("watch.start", [21])
        try solved.must("watch.stop")
        try solved.must("level.open", [21])
        #expect(solved.core.playState.outcome == .open && solved.core.playState.moves == 0)
        #expect(solved.core.playState.lastTick == nil && solved.core.outcome == nil)
        // Out of moves on cv-001 at shift 5: a turn is refused, a commit is judged, a restart is accepted.
        var spent: Driver = try Self.restored(try await Self.driver("out-of-moves"))
        #expect(spent.core.outcome == nil)
        try Self.refuses(&spent, Request("vault.turn", [1, 1]), Self.rule("budgetExhausted"), "restored spent")
        try spent.must("play.commit")
        #expect(spent.core.playState.outcome.canonicalText == "failedCommit:unmatched:1::")
        #expect(spent.core.playState.moves == 7)
        try spent.must("play.restart")
        #expect(spent.core.playState.moves == 0 && spent.core.playState.outcome == .open)
        // A failed check on cv-001 at shift 4 stays open: the same judgement again, then one turn back solves it.
        var failed: Driver = try Self.restored(try await Self.driver("failed-hue"))
        #expect(failed.core.outcome == nil)
        let judged: ColorVaultsPlay.Outcome = failed.core.playState.outcome
        #expect(judged.canonicalText == "failedCommit:unmatched:1::")
        try failed.must("play.commit")
        #expect(failed.core.playState.outcome == judged && failed.core.playState.moves == 4)
        try failed.must("vault.turn", [1, -1])
        #expect(failed.core.playState.outcome == .open && failed.core.playState.moves == 5)
        try failed.must("play.commit")
        #expect(failed.core.outcome?.code == "level-solved")
    }

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: VaultCurriculumEntry = try Self.entry(1)
        let hinted: Driver = try await Self.driver("aided")
        #expect(hinted.core.aided && hinted.core.hintLevel == 3)
        var driver: Driver = try Self.restored(hinted)
        #expect(driver.core.aided && driver.core.hintLevel == 0, "the flag is saved, the ladder level is not")
        try Self.finish(&driver, first)
        #expect(driver.core.progress.solved == ["cv-001"])
        #expect(driver.core.progress.unaided.isEmpty, "an aided solve is not marked unaided")
        try driver.must("level.open", [2])
        #expect(!driver.core.aided, "opening a level starts an unaided play")
        // The flag is the only difference to the same solve without hints.
        var plain: Driver = try await Self.fresh()
        try Self.finish(&plain, first)
        #expect(plain.core.progress.solved == ["cv-001"] && plain.core.progress.unaided == ["cv-001"])
    }

    // MARK: - Refusals (T-016)

    @Test func invalidRequestsAreRefusedWithTheDigestUnchanged() async throws {
        // The fresh cv-001: one gate, level 2 locked, nothing kept, nothing to undo.
        var fresh: Driver = try await Self.fresh()
        let onFresh: [(request: Request, code: String)] = [
            (Request("level.open", [2]), Self.rule("locked")),
            (Request("level.open", [21]), Self.rule("locked")),
            (Request("level.open", [1.5]), Self.rule("not-whole")),
            (Request("vault.turn", [1, 0.5]), Self.rule("not-whole")),
            (Request("guide.step", [2.5]), Self.rule("not-whole")),
            (Request("watch.start", [1]), Self.rule("no-solution")),
            (Request("vault.turn", [2, 1]), Self.rule("unknownGate")),
            (Request("vault.turn", [11, -1]), Self.rule("unknownGate")),
            (Request("vault.turn", [1, 0]), Self.rule("badDirection")),
            (Request("play.undo"), Self.rule("nothingToUndo")),
            (Request("play.redo"), Self.rule("nothingToRedo")),
            (Request("vault.spin", [1, 1]), "action.unknown-control"),
            (Request("vault.turn", [1]), "action.wrong-value-count"),
            (Request("guide.card", [21]), "action.wrong-value-count"),
            (Request("vault.turn", [Double.nan, 1]), "action.non-finite"),
            (Request("level.open", [Double.infinity]), "action.non-finite"),
            (Request("vault.turn", [0, 1]), "action.out-of-range"),
            (Request("vault.turn", [12, 1]), "action.out-of-range"),
            (Request("vault.turn", [1, 2]), "action.out-of-range"),
            (Request("level.open", [101]), "action.out-of-range"),
            (Request("guide.step", [5]), "action.out-of-range"),
            (Request("guide.step", [-1]), "action.out-of-range"),
        ]
        for item in onFresh { try Self.refuses(&fresh, item.request, item.code, "fresh cv-001") }
        // cv-021 at its start: gates 2, 3 and 4 are pinned, gate 5 does not exist.
        var pinned: Driver = try await Self.driver("guide-facts")
        for gate in 2...4 {
            try Self.refuses(&pinned, Request("vault.turn", [Double(gate), 1]), Self.rule("pinnedGate"), "cv-021")
        }
        try Self.refuses(&pinned, Request("vault.turn", [5, 1]), Self.rule("unknownGate"), "cv-021")
        // Every move spent, and a solved level.
        var spent: Driver = try await Self.driver("out-of-moves")
        try Self.refuses(&spent, Request("vault.turn", [1, -1]), Self.rule("budgetExhausted"), "cv-001 spent")
        var solved: Driver = try await Self.driver("solved")
        for request in Self.playRequests {
            try Self.refuses(&solved, request, Self.rule("levelEnded"), "cv-021 solved")
        }
        // An action at the tick of the last accepted one.
        var stale: Core = try await Self.driver("back-at-start").core
        let tick: Int = try #require(stale.playState.lastTick)
        let before: Data = try stale.snapshotPayload()
        let old: ExperienceAction = ExperienceAction(control: "vault.turn", values: [1, 1], step: tick)
        #expect(stale.apply(old).code == Self.rule("staleTick"))
        #expect(try stale.snapshotPayload() == before)
    }

    @Test func aPendingTurnIsNotInTheSave() async throws {
        // cv-001 after one turn; the rig of the interaction tests holds the same play and sweeps its gate by one more
        // step, the finger still down.
        var driver: Driver = try await Self.fresh()
        try driver.must("vault.turn", [1, 1])
        let payload: Data = try driver.core.snapshotPayload()
        var rig: ColorVaultsInteractionTests.Rig =
            try ColorVaultsInteractionTests.Rig(try Self.entry(1).level, setup: ["g1 +1 1"])
        #expect(rig.play == driver.core.play, "the sweep starts on the core's play")
        let from: Vec2 = try rig.gatePoint(1)
        let path: [Vec2] = try ColorVaultsInteractionTests.ringPath(rig, 1, from: from, direction: 1, points: 30)
        try rig.drag(from, path, release: false)
        #expect(rig.interaction.pending == VaultPendingTurn(gate: 1, count: 1))
        #expect(rig.interaction.previewSetting(driver.core.play) == VaultSetting(shifts: [0, 2]), "the preview")
        #expect(rig.sent.isEmpty, "a pending turn is no action")
        // The save holds the setting before the sweep.
        #expect(try driver.core.snapshotPayload() == payload)
        let restored: Core = try Self.restored(driver).core
        #expect(restored.playState.setting == VaultSetting(shifts: [0, 1]) && restored.playState.moves == 1)
        // A controller made for the restored play shows no preview and no selection.
        let next: ColorVaultsInteraction = ColorVaultsInteraction(level: restored.play.level, snapshot: rig.snapshot)
        #expect(next.pending == nil && next.selection == nil && next.previewSetting(restored.play) == nil)
    }

    // MARK: - Guide records (T-017)

    @Test func aRecordedCardAndStepSurviveARestore() async throws {
        let named: Driver = try await Self.driver("guide-facts")
        let restored: Core = try Self.restored(named).core
        for core in [named.core, restored] {
            #expect(core.levelID == "cv-021")
            #expect(core.progress.cards == ["cv-021"], "the card of the open level is seen")
            #expect(core.progress.tutorialStep == 3)
            #expect(!core.settings.tutorial && core.settings.clues == .on, "tutorial off, marks on")
        }
        #expect(try Self.digest(restored) == Self.digest(named.core))
        // Both records are progress, so each changes the digest; neither touches the play, the ladder or the flag.
        var driver: Driver = try await Self.driver("solved")
        try driver.must("hint.next")
        let play: VaultPlayState = driver.core.playState
        let before: String = try Self.digest(driver.core)
        try driver.must("guide.card")
        let carded: String = try Self.digest(driver.core)
        try driver.must("guide.step", [4])
        #expect(driver.core.progress.cards == ["cv-021"] && driver.core.progress.tutorialStep == 4)
        #expect(before != carded)
        #expect(try Self.digest(driver.core) != carded)
        #expect(driver.core.playState == play && driver.core.hintLevel == 1 && !driver.core.aided)
        #expect(try Self.restored(driver).core.progress == driver.core.progress)
    }

    @Test func guideRecordsWithNothingToRecordChangeNothing() async throws {
        // cv-021 is a card level and solved, so cv-022, the next card level, is open.
        var driver: Driver = try await Self.driver("solved")
        try driver.must("guide.card")
        try driver.must("guide.step", [2])
        try Self.changesNothing(&driver, Request("guide.card"), "a card twice")
        for step in [0, 1, 2] {
            try Self.changesNothing(&driver, Request("guide.step", [Double(step)]), "step \(step) after 2")
        }
        #expect(driver.core.progress.tutorialStep == 2)
        try driver.must("level.open", [1])
        try Self.changesNothing(&driver, Request("guide.card"), "cv-001 has no card")
        try driver.must("level.open", [22])
        try driver.must("settings.tutorial", [0])
        try Self.changesNothing(&driver, Request("guide.card"), "the tutorial is off")
        #expect(driver.core.progress.cards == ["cv-021"])
        // The step does not depend on the setting; the card is recorded once the tutorial is on again.
        try driver.must("guide.step", [3])
        #expect(driver.core.progress.tutorialStep == 3)
        try driver.must("settings.tutorial", [1])
        try driver.must("guide.card")
        #expect(driver.core.progress.cards == ["cv-021", "cv-022"])
    }

    // MARK: - Offline completion (T-022)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: ColorVaultsCurriculum = try ColorVaultsSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: Driver = try await Self.fresh()
        let report: WitnessRunReport = try driver.witnessRun(
            catalog.entries,
            id: { (entry: VaultCurriculumEntry) -> String in entry.level.id },
            number: { (entry: VaultCurriculumEntry) -> Int in entry.index + 1 },
            moves: { (entry: VaultCurriculumEntry) -> [WitnessMove] in Self.witnessMoves(entry) },
            check: { (entry: VaultCurriculumEntry, core: Core) -> [String] in
                let moves: Int = core.playState.moves
                if moves == entry.moveCount && moves <= entry.level.budget { return [] }
                return ["\(entry.level.id): \(moves) moves of \(entry.level.budget)"]
            })
        for problem in report.problems { Issue.record("\(problem)") }
        let core: Core = driver.core
        var replayed: Int = 0
        for entry in catalog.entries {
            let solution: VaultKeptSolution = try #require(core.keptSolution(level: entry.level.id))
            #expect(solution == Self.witnessSolution(entry), "\(entry.level.id): the kept solution is the witness")
            if ColorVaultsGame.verifies(solution, level: entry.level) { replayed += 1 }
        }
        #expect(report.solved == 100 && core.progress.solved.count == 100)
        #expect(core.kept.count == 100 && replayed == 100)
        #expect(VaultLevelList(progress: core.progress).allSolved)
        #expect(VaultLevelList.completeHeader == "Every vault is open")
        let restored: Core = try Self.restored(driver).core
        #expect(restored.save == core.save && restored.dropped == 0, "the finished game is saved whole")
        print("PROBE completion solved=\(core.progress.solved.count) kept=\(core.kept.count) replayed=\(replayed)")
    }

    // MARK: - Watching (T-026)

    @Test func watchingStepsToTheSolveAndStopRestoresThePlay() async throws {
        let all: Driver = try await Self.driver("all-100")
        let numbers: [Int] = [1, 41, 96]
        let counts: [Int] = [4, 10, 15]
        for index in 0..<numbers.count {
            let entry: VaultCurriculumEntry = try Self.entry(numbers[index])
            let id: String = entry.level.id
            let count: Int = counts[index]
            var driver: Driver = all
            let digest: String = try Self.digest(driver.core)
            let payload: Data = try driver.core.snapshotPayload()
            try driver.must("watch.start", [Double(numbers[index])])
            #expect(driver.core.watchText == "Step 0 of \(count)", "\(id): the start")
            #expect(driver.core.shown.watching && driver.core.shown.state.setting == entry.level.startSetting)
            for step in 1...count {
                try driver.must("watch.step")
                #expect(driver.core.watchText == "Step \(step) of \(count)", "\(id): the position")
                #expect(try Self.digest(driver.core) == digest, "\(id): step \(step) keeps the digest")
            }
            #expect(driver.core.shown.state.outcome == .solved, "\(id): the last step is solved")
            #expect(driver.core.shown.state.setting == entry.target, "\(id): the last step is the answer")
            try driver.must("watch.stop")
            #expect(driver.core.watchState == nil && driver.core.watchText == nil && !driver.core.shown.watching)
            #expect(driver.core.play == all.core.play, "\(id): stop gives back the play, its undo list included")
            #expect(try Self.digest(driver.core) == digest && driver.core.snapshotPayload() == payload)
        }
    }

    @Test func watchingRefusesPlayLevelHintAndGuideRequests() async throws {
        // The open play is cv-096 half-way, so nothing but the watching refuses these requests.
        var driver: Driver = try await Self.driver("largest-cv-096")
        let play: ColorVaultsPlay = driver.core.play
        let digest: String = try Self.digest(driver.core)
        try driver.must("watch.start", [1])
        try driver.must("watch.step")
        var requests: [Request] = Self.playRequests
        requests.append(Request("level.open", [1]))
        requests.append(Request("hint.next"))
        requests.append(Request("guide.card"))
        requests.append(Request("guide.step", [4]))
        for request in requests {
            try Self.refuses(&driver, request, Self.rule("watching"), "while watching")
            #expect(driver.core.watchText == "Step 1 of 4", "\(request.control) leaves the position")
        }
        #expect(driver.core.hintLevel == 0 && driver.core.progress.tutorialStep == 0)
        // The two settings stay usable and the watching goes on.
        try driver.must("settings.tutorial", [0])
        try driver.must("settings.clues", [2])
        #expect(!driver.core.settings.tutorial && driver.core.settings.clues == .off)
        #expect(driver.core.watchText == "Step 1 of 4")
        for _ in 2...4 { try driver.must("watch.step") }
        try Self.refuses(&driver, Request("watch.step"), Self.rule("watch-end"), "past the end")
        #expect(driver.core.watchText == "Step 4 of 4")
        try driver.must("watch.stop")
        #expect(driver.core.play == play)
        #expect(try Self.digest(driver.core) == digest)
        // Not watching, and a level without a kept solution.
        try Self.refuses(&driver, Request("watch.step"), Self.rule("no-solution"), "not watching")
        try Self.refuses(&driver, Request("watch.stop"), Self.rule("no-solution"), "not watching")
        try Self.refuses(&driver, Request("watch.start", [96]), Self.rule("no-solution"), "cv-096 is not solved")
    }

    @Test func aSecondStartReplacesTheWatchedSolution() async throws {
        let all: Driver = try await Self.driver("all-100")
        var driver: Driver = all
        try driver.must("watch.start", [41])
        for _ in 0..<3 { try driver.must("watch.step") }
        #expect(driver.core.watchState?.level == "cv-041" && driver.core.watchText == "Step 3 of 10")
        try driver.must("watch.start", [1])
        #expect(driver.core.watchState?.level == "cv-001" && driver.core.watchText == "Step 0 of 4")
        try driver.must("watch.step")
        // The same level again starts over.
        try driver.must("watch.start", [1])
        #expect(driver.core.watchText == "Step 0 of 4")
        try driver.must("watch.stop")
        #expect(driver.core.watchState == nil && driver.core.play == all.core.play, "one stop ends the watching")
        #expect(try Self.digest(driver.core) == Self.digest(all.core))
        // A refused start leaves the watching as it is: here only cv-001 is kept.
        var one: Driver = try await Self.driver("wrapped-shift")
        try one.must("watch.start", [1])
        try one.must("watch.step")
        try Self.refuses(&one, Request("watch.start", [2]), Self.rule("no-solution"), "cv-002 is not solved")
        #expect(one.core.watchState?.level == "cv-001" && one.core.watchText == "Step 1 of 4")
    }

    @Test func aSaveWhileWatchingHoldsThePlayLeft() async throws {
        var driver: Driver = try await Self.driver("mid-cv-081")
        let digest: String = try Self.digest(driver.core)
        let payload: Data = try driver.core.snapshotPayload()
        try driver.must("watch.start", [41])
        for _ in 0..<2 { try driver.must("watch.step") }
        #expect(try driver.core.snapshotPayload() == payload, "the save is the play left")
        let restored: Core = try Self.restored(driver).core
        #expect(restored.levelID == "cv-081" && restored.playState.moves == 3)
        #expect(restored.watchState == nil && restored.watchText == nil, "the watching is not saved")
        #expect(try Self.digest(restored) == digest)
    }

    // MARK: - Bad and missing solutions (T-026)

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let bad: Core = try await Self.coreWithABadSolution()
        #expect(bad.kept.count == 1)
        let payload: Data = try bad.snapshotPayload()
        // The strict decode refuses it by name; the restore drops and counts it, and the level stays solved.
        let catalog: ColorVaultsCurriculum = try ColorVaultsSaveStates.catalog()
        #expect(throws: VaultSaveRefusal.badSolution("cv-001")) {
            _ = try ColorVaultsSave.decode(payload, catalog: catalog)
        }
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.kept.isEmpty)
        #expect(restored.progress == bad.progress && restored.progress.solved == ["cv-001"])
        #expect(restored.playState == bad.playState)
        #expect(try Self.digest(restored) != Self.digest(bad), "the digest covers the kept solutions")
        // The next restore has nothing left to drop.
        #expect(try Core.restore(payload: try restored.snapshotPayload(), seed: 0).dropped == 0)
    }

    @Test func theEngineRefusesASnapshotWhoseSolutionWasDropped() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: Self.experienceID))
        var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: id)
        try await engine.prepare(seed: 0)
        let before: StateDigest = try engine.digest()
        #expect(try before.hex == Self.digest(try await Core.prepare(seed: 0)), "the digest helper is the engine's")
        let bad: Core = try await Self.coreWithABadSolution()
        do {
            try engine.restore(try Self.snapshot(bad, id: id))
            Issue.record("the engine restored a save whose solution was dropped")
        } catch {
            #expect((error as? ExperienceError)?.code == "snapshot.state-mismatch")
        }
        #expect(try engine.digest() == before, "a refused restore changes nothing")
        // The same way of building a snapshot restores when every kept solution replays.
        let good: Core = try await Self.driver("solved").core
        try engine.restore(try Self.snapshot(good, id: id))
        #expect(try engine.digest().hex == Self.digest(good))
    }

    /// FR-R03G1608-008, last sentence: a refused save reaches the app as `snapshot.corrupt` with the typed reason in
    /// its text, a save of a newer build as `snapshot.newer-schema`; both leave the state as it was.
    @Test func theEngineNamesARefusedAndANewerSave() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: Self.experienceID))
        var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: id)
        try await engine.prepare(seed: 0)
        let before: StateDigest = try engine.digest()
        let failed: Core = try await Self.driver("failed-leak").core
        let honest: ExperienceSnapshot = try Self.snapshot(failed, id: id)
        // The failed play claims to be solved: well-formed text that its setting does not give.
        let object: Any = try ColorVaultsSaveStates.object(try failed.snapshotPayload())
        let claimed: Any = try ColorVaultsSaveStates.edited(object, path: ["play", "outcome"], op: "set",
                                                            newValue: "solved")
        let lying: ExperienceSnapshot = try ExperienceSnapshot(
            experience: id, schemaVersion: Core.schemaVersion, seed: 0, stepIndex: 0, digest: honest.digest,
            payload: StrictJSON.canonical(claimed))
        let newer: ExperienceSnapshot = try ExperienceSnapshot(
            experience: id, schemaVersion: Core.schemaVersion + 1, seed: 0, stepIndex: 0, digest: honest.digest,
            payload: try failed.snapshotPayload())
        let cases: [(snapshot: ExperienceSnapshot, code: String, text: String)] = [
            (lying, "snapshot.corrupt", "statusMismatch"), (newer, "snapshot.newer-schema", "")]
        for one in cases {
            do {
                try engine.restore(one.snapshot)
                Issue.record("\(one.code): the engine restored the save")
            } catch {
                #expect(error.code == one.code, "\(error)")
                var reason: String = ""
                if case .snapshot(.corrupt(let text)) = error { reason = text }
                #expect(one.text.isEmpty || reason.contains(one.text), "\(one.code): \(reason)")
            }
            #expect(try engine.digest() == before, "\(one.code) changes nothing")
        }
        try engine.restore(honest)
        #expect(try engine.digest() == honest.digest, "the honest save of the same play restores")
    }

    /// The snapshot the engine would write for `core`: its payload and its digest at the current schema.
    static func snapshot(_ core: Core, id: ExperienceID) throws -> ExperienceSnapshot {
        let digest: StateDigest = try #require(StateDigest(hex: try Self.digest(core)))
        return try ExperienceSnapshot(experience: id, schemaVersion: Core.schemaVersion, seed: 0, stepIndex: 0,
                                      digest: digest, payload: try core.snapshotPayload())
    }

    @Test func aPartRestoredSolveIsRecordedWithoutASolution() async throws {
        let entry: VaultCurriculumEntry = try Self.entry(81)
        let witness: VaultKeptSolution = Self.witnessSolution(entry)
        let base: Driver = try Self.restored(try await Self.driver("mid-cv-081"))
        // Solved at once: the three turns before the save are unknown, so the solve counts but nothing is kept.
        var once: Driver = base
        try Self.finish(&once, entry, from: 3)
        #expect(once.core.outcome?.code == "level-solved" && once.core.playState.moves == entry.moveCount)
        #expect(once.core.progress.solved.contains("cv-081"))
        #expect(once.core.keptSolution(level: "cv-081") == nil && once.core.kept.count == 80)
        // Opened again after it, the next solve is kept.
        try once.must("level.open", [81])
        try Self.finish(&once, entry)
        #expect(once.core.keptSolution(level: "cv-081") == witness && once.core.kept.count == 81)
        // Restarted before its solve, the first solve is kept.
        var again: Driver = base
        try again.must("play.restart")
        try Self.finish(&again, entry)
        #expect(again.core.outcome?.code == "level-solved")
        #expect(again.core.keptSolution(level: "cv-081") == witness)
    }
}
