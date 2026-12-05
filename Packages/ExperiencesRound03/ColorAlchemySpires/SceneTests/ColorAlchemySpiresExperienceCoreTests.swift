// ColorAlchemySpiresExperienceCoreTests — feature R03-G05-08 tasks (agent H): T-R03G0508-014, T-R03G0508-018 and
// T-R03G0508-022 (FR-R03G0508-001 … 008, 011, 012; SC-R03G0508-001, 004, 006, 007; US1, US3, US4; clarifications 6,
// 7; research D6, D7, D9, D10; contracts/persistence.md). Written before the code it proves. Mirrors Harmonic
// Archipelago's R03-G04-08 experience core tests.
// - `ExperienceConformance.run` passes every check on seeds 1 … 3; the 13 controls of research D6 in order with their
//   ranges, `actionIDs`, the digest domain, the schema, the quality tiers and the migration chain.
// - The 12 saved states of US1 (built in ColorAlchemySpiresSaveTests.swift from the fixture's recipes): the snapshot is
//   the save's bytes, snapshot → restore gives the same digest and save, and restoring twice gives the same digest
//   (printed `PROBE state-digest <name> <hex>` and compared with the fixture's `stateDigest`, pinned by the lead after
//   two agreeing host runs); reset equals a fresh prepare; undo right after a restore is refused
//   `r03-g05.nothingToUndo` and an action below the stored tick `r03-g05.staleTick`, changing nothing; the settings
//   change the save but never the digest (FR-004); `level.open` of a locked level gives `r03-g05.locked` and 2.5
//   `r03-g05.not-whole`, digest unchanged (FR-008); a place on a fixed spire gives `r03-g05.fixedSpire`, on a rock
//   `r03-g05.rock`, of a kind with none left `r03-g05.trayEmpty`, past the budget `r03-g05.budgetExhausted`, and on a
//   solved play `r03-g05.levelEnded`; the outcome is `level-solved` / `level-failed`; a restore drops a kept solution
//   that no longer solves (counted), counterexample 3 included.
// - Hints (clarification 6): `hint.next` three times makes the play aided; the aided flag survives snapshot → restore
//   (the ladder level does not), so the solve that follows is not recorded unaided; `hint.next` at level 3 and on an
//   ended play is accepted and stays capped.
// - Offline completion (SC-004, SC-006, research D9): the 100 catalog witnesses played through the core (`level.open`,
//   each witness move as `spire.place [cell, kind]` or, for kind −1, `spire.lift [cell]`, then `play.commit`) solve
//   100 of 100 levels and keep 100 solutions that reconcile with 0 dropped; the final save is at most 65,536 bytes
//   and round-trips; save plus restore is measured and printed `PROBE offline-completion 100/100 bytes=<n> ms=<m>`
//   (never asserted). The largest honest save of research D10 (each witness plus as many place-then-lift pairs on a
//   free plinth as its slack allows, all 8 idea cards seen and the tutorial finished through the public progress API)
//   fits, keeps its kept list within the bound computed from the catalog budgets at the longest action form, and is
//   printed `PROBE worst-case-save bytes=<n>`.
// - Watching cas-001, cas-041 and cas-081: "Step p of n" at every step, the kept solution ends solved,
//   `r03-g05.watch-end` past the end, `r03-g05.watching` for every play action, `level.open` and `hint.next`,
//   `r03-g05.no-solution` without a kept solution; stop restores the digest and the save exactly (SC-007).
// Explicit types, plain loops; the only clock is the ContinuousClock of the printed timing probes.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

@Suite struct ColorAlchemySpiresExperienceCoreTests {
    typealias Core = ColorAlchemySpiresExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The control ids in declaration order (research D6: 13 ids).
    static let controlIDs: [String] = ["spire.place", "spire.lift", "play.undo", "play.redo", "play.restart",
                                       "play.commit", "level.open", "hint.next", "watch.start", "watch.step",
                                       "watch.stop", "settings.tutorial", "settings.clues"]

    /// The digest of `core` (the engine's convention).
    static func digest(_ core: Core) throws -> String {
        try SpireSaveStates.digest(core)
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
    static func kept(_ save: ColorAlchemySpiresSave, _ id: String) throws -> SpireKeptSolution {
        for solution in save.kept where solution.level == id { return solution }
        throw SpireStateError.missing("kept solution \(id)")
    }

    /// The state a fresh play of `level` reaches after `actions` (refused actions leave it unchanged).
    static func replayed(_ actions: [ColorAlchemySpiresAction],
                         on level: ColorAlchemySpiresLevel) -> ColorAlchemySpiresState {
        var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    /// Milliseconds of `elapsed`.
    static func milliseconds(_ elapsed: Duration) -> Double {
        let parts: (seconds: Int64, attoseconds: Int64) = elapsed.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    /// A plinth with room and a tray kind with a disc left in `state` of `level`, or nil (research D10's free plinth).
    static func freeSlot(_ level: ColorAlchemySpiresLevel,
                         _ state: ColorAlchemySpiresState) -> (cell: Int, kind: Int)? {
        for cell in 0..<level.cells.count where level.cells[cell].kind == .plinth {
            guard cell < state.stacks.cells.count, state.stacks.cells[cell].count < level.heights else { continue }
            for kind in 0..<level.tray.count where kind < state.trayLeft.count && state.trayLeft[kind] > 0 {
                return (cell: cell, kind: kind)
            }
        }
        return nil
    }

    /// The byte bound of the kept list of research D10: every level solved with its whole budget, every move at the
    /// longest action form `{"place":{"cell":15,"kind":5,"tick":t}}` (two-digit cell, one-digit kind), then the
    /// commit, in a sorted-key array of `{"actions","level","moves"}` objects.
    static func keptBound(_ catalog: SpireCurriculum) -> Int {
        var total: Int = 2
        for position in 0..<catalog.entries.count {
            let entry: SpireCurriculumEntry = catalog.entries[position]
            let budget: Int = entry.level.budget
            if position > 0 { total += 1 }
            total += "{\"actions\":[],\"level\":\"\(entry.level.id)\",\"moves\":\(budget)}".utf8.count
            for tick in 1...budget {
                total += "{\"place\":{\"cell\":15,\"kind\":5,\"tick\":\(tick)}}".utf8.count + 1
            }
            total += "{\"commit\":{\"tick\":\(budget + 1)}}".utf8.count
        }
        return total
    }

    // MARK: - Contract (T-014)

    @Test func conformanceOnSeedsOneToThree() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: SpireSaveStates.experienceID))
        // On the fresh cas-001 (2 × 3, height 1, 2 kinds; cells 0, 2, 3 and 5 hold one disc, 1 and 4 are empty):
        // every action is accepted; the commit at the start stacks is blocked, which is an accepted action.
        let actions: [ScriptedAction] = [ScriptedAction("spire.place", [4, 0]), ScriptedAction("play.undo"),
                                         ScriptedAction("play.redo"), ScriptedAction("spire.lift", [4]),
                                         ScriptedAction("hint.next"), ScriptedAction("settings.tutorial", [0]),
                                         ScriptedAction("settings.clues", [2]), ScriptedAction("play.commit"),
                                         ScriptedAction("play.restart"), ScriptedAction("play.undo")]
        // Refused on the prepared state.
        let rejected: [ScriptedAction] = [ScriptedAction("play.undo"), ScriptedAction("play.redo"),
                                          ScriptedAction("level.open", [2]), ScriptedAction("level.open", [2.5]),
                                          ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"),
                                          ScriptedAction("watch.stop"), ScriptedAction("spire.place", [0, 0]),
                                          ScriptedAction("spire.place", [1, 2]), ScriptedAction("spire.place", [6, 0]),
                                          ScriptedAction("spire.lift", [1]), ScriptedAction("spire.place", [1, 0.5]),
                                          ScriptedAction("settings.clues", [1.5]), ScriptedAction("spire.lift"),
                                          ScriptedAction("spire.place", [40, 0]), ScriptedAction("bogus")]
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
        #expect(Core.digestDomain == "r03-g05.color-alchemy-spires.v2")
        #expect(Core.migrations.currentVersion == 2 && ColorAlchemySpiresSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        #expect(Core.qualityTiers == 4)
        #expect(Core.levelNumbers == 1...100 && Core.cellRange == 0...35 && Core.kindRange == 0...5)
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Self.controlIDs)
        #expect(Core.actionIDs == Self.controlIDs, "actionIDs are the 13 ids in declaration order")
        guard Core.controls.count == Self.controlIDs.count else { return }
        #expect(Core.controls[0].ranges == [0...35, 0...5])
        #expect(Core.controls[1].ranges == [0...35])
        #expect(Core.controls[6].ranges == [1...100] && Core.controls[8].ranges == [1...100])
        #expect(Core.controls[11].ranges == [0...1] && Core.controls[12].ranges == [0...2])
        let plain: [Int] = [2, 3, 4, 5, 7, 9, 10]
        for index in plain { #expect(Core.controls[index].ranges.isEmpty, "\(Self.controlIDs[index])") }
    }

    @Test func aFreshPrepareOpensLevelOneForEverySeed() async throws {
        let one: ColorAlchemySpiresLevel = try SpireSaveStates.entry("cas-001").level
        let seeds: [UInt64] = [0, 1, 99]
        let first: Core = try await Core.prepare(seed: 0)
        for seed in seeds {
            let core: Core = try await Core.prepare(seed: seed)
            #expect(core.save.level == "cas-001" && core.save.play == ColorAlchemySpiresPlay(level: one).state)
            #expect(core.playState == core.save.play)
            #expect(core.save == first.save)
            #expect(try Self.digest(core) == Self.digest(first))
            #expect(core.outcome == nil && core.watchPosition == nil && core.watchText == nil)
            #expect(core.dropped == 0 && core.hintLevel == 0 && !core.aided)
            #expect(core.keptSolution(level: "cas-001") == nil)
        }
    }

    // MARK: - Save and restore (T-014)

    /// One case per state: two restores of a deep state are slow in a debug build, and the time allowance applies
    /// to each case.
    @Test(arguments: SpireSaveStates.names)
    func snapshotThenRestoreKeepsTheDigestForTheTwelveStates(_ name: String) async throws {
        #expect(try await SpireSaveStates.states().count == 12)
        let named: SpireNamedState = try await SpireSaveStates.state(name)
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
        #expect(once.playState.stacks == core.playState.stacks, "\(name) restores the stacks in order")
        #expect(once.playState.fingerprint == core.playState.fingerprint, "\(name) restores the fingerprint")
        #expect(once.aided == core.aided, "\(name) restores the aided flag")
        #expect(once.hintLevel == 0, "\(name): the ladder level is not saved")
        #expect(once.watchPosition == nil && once.watchState == nil, "\(name) restores into play mode")
        #expect(try once.snapshotPayload() == payload, "\(name) snapshot of the restore")
        print("PROBE state-digest \(name) \(expected)")
        #expect(named.spec.stateDigest == expected, "\(name) pinned state digest")
    }

    @Test func theAidedFlagIsInTheDigest() async throws {
        let fresh: Core = try await SpireSaveStates.state("fresh").driver.core
        let aided: Core = try await SpireSaveStates.state("aided").driver.core
        #expect(aided.aided && !fresh.aided)
        #expect(try Self.digest(aided) != Self.digest(fresh), "the aided flag decides a future progress fact")
    }

    @Test func undoAndAStaleTickAfterARestoreChangeNothing() async throws {
        let mid: SpireNamedState = try await SpireSaveStates.state("mid-cas-081")
        let lastTick: Int = mid.driver.core.save.play.lastTick
        #expect(lastTick > 0)
        let restored: Core = try Self.roundTripped(mid.driver.core)
        let before: String = try Self.digest(restored)
        // The third witness move of cas-081 placed a disc on cell 6, so cell 6 can be lifted.
        let eightyOne: SpireCurriculumEntry = try SpireSaveStates.entry("cas-081")
        guard case .place(let cell, _) = eightyOne.moves[2] else {
            Issue.record("cas-081's third witness move is a place")
            return
        }
        var driver: SpireCoreDriver = SpireCoreDriver(core: restored, tick: lastTick - 1)
        #expect(driver.act("play.undo").code == Self.rule("r03-g05.nothingToUndo"))
        #expect(driver.act("play.redo").code == Self.rule("r03-g05.nothingToRedo"))
        #expect(try Self.digest(driver.core) == before && driver.core.save == restored.save)
        var stale: Core = restored
        let old: ExperienceAction = ExperienceAction(control: "spire.lift", values: [Double(cell)],
                                                     step: lastTick - 1)
        #expect(stale.apply(old).code == Self.rule("r03-g05.staleTick"))
        #expect(try Self.digest(stale) == before)
        // The step counter continues from the stored tick: a normal action is accepted, and then undo works.
        var next: SpireCoreDriver = SpireCoreDriver(core: restored, tick: lastTick)
        try next.must("spire.lift", [Double(cell)])
        #expect(next.core.save.play.movesSpent == 4)
        try next.must("play.undo")
        #expect(try Self.digest(next.core) == before)
    }

    @Test func fixedSpiresRocksAndAnEmptyTrayKindAreRefusedWithTheDigestUnchanged() async throws {
        // cas-041 at its start: fixed spire 1, rock 8, empty plinth 3, every disc of kind 1 already on a plinth.
        let base: SpireCoreDriver = try await SpireSaveStates.state("cas-041-start").driver
        var driver: SpireCoreDriver = base
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("spire.place", [1, 0]).code == Self.rule("r03-g05.fixedSpire"), "a place on a fixed spire")
        #expect(driver.act("spire.lift", [1]).code == Self.rule("r03-g05.fixedSpire"), "a lift from a fixed spire")
        #expect(driver.act("spire.place", [8, 0]).code == Self.rule("r03-g05.rock"), "a place on a rock")
        #expect(driver.act("spire.place", [3, 1]).code == Self.rule("r03-g05.trayEmpty"), "a kind with none left")
        #expect(driver.act("spire.place", [3, 3]).code == Self.rule("r03-g05.unknownKind"), "a kind past the tray")
        #expect(driver.act("spire.place", [12, 0]).code == Self.rule("r03-g05.unknownControl"), "past the board")
        #expect(try Self.digest(driver.core) == digest && driver.core.save == base.core.save)
    }

    @Test func theBudgetAndAnEndedLevelRefuseMoves() async throws {
        // cas-001 has a budget of 5: five moves on cell 4, then a sixth is refused.
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
        for move in 0..<5 {
            if move % 2 == 0 { try driver.must("spire.place", [4, 0]) } else { try driver.must("spire.lift", [4]) }
        }
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("spire.lift", [4]).code == Self.rule("r03-g05.budgetExhausted"))
        #expect(try Self.digest(driver.core) == digest)
        // A solved play accepts no place, lift or commit; undo stays allowed.
        var solved: SpireCoreDriver = try await SpireSaveStates.state("solved").driver
        let solvedDigest: String = try Self.digest(solved.core)
        #expect(solved.act("spire.place", [4, 0]).code == Self.rule("r03-g05.levelEnded"))
        #expect(solved.act("spire.lift", [0]).code == Self.rule("r03-g05.levelEnded"))
        #expect(solved.act("play.commit").code == Self.rule("r03-g05.levelEnded"))
        #expect(try Self.digest(solved.core) == solvedDigest)
        try solved.must("play.undo")
        #expect(solved.core.save.play.status == .playing)
    }

    @Test func resetEqualsAFreshPrepare() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let names: [String] = ["mid-cas-081", "all-100", "settings-changed", "aided", "blocked-conflict"]
        for name in names {
            var core: Core = try await SpireSaveStates.state(name).driver.core
            core.reset()
            #expect(try Self.digest(core) == Self.digest(fresh), "\(name) reset digest")
            #expect(core.save == fresh.save && core.watchPosition == nil && core.dropped == 0, "\(name) reset")
            #expect(core.hintLevel == 0 && !core.aided, "\(name) reset clears the ladder")
        }
    }

    @Test func theSettingsChangeTheSaveButNeverTheDigest() async throws {
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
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
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        let save: ColorAlchemySpiresSave = driver.core.save
        #expect(driver.act("level.open", [5]).code == Self.rule("r03-g05.locked"))
        #expect(driver.act("level.open", [2]).code == Self.rule("r03-g05.locked"))
        #expect(driver.act("level.open", [2.5]).code == Self.rule("r03-g05.not-whole"))
        #expect(driver.act("spire.place", [1, 0.5]).code == Self.rule("r03-g05.not-whole"))
        #expect(driver.act("spire.lift", [0.5]).code == Self.rule("r03-g05.not-whole"))
        // cas-001 is 2 × 3 with 2 kinds: cell 6 is past the board, kind 2 past the tray.
        #expect(driver.act("spire.place", [6, 0]).code == Self.rule("r03-g05.unknownControl"))
        #expect(driver.act("spire.place", [1, 2]).code == Self.rule("r03-g05.unknownKind"))
        // Height 1: cell 0 is full; cell 1 is empty.
        #expect(driver.act("spire.place", [0, 0]).code == Self.rule("r03-g05.stackFull"))
        #expect(driver.act("spire.lift", [1]).code == Self.rule("r03-g05.stackEmpty"))
        #expect(try Self.digest(driver.core) == digest && driver.core.save == save)
    }

    @Test func theOutcomeFollowsThePlay() async throws {
        #expect(try await SpireSaveStates.state("fresh").driver.core.outcome == nil)
        #expect(try await SpireSaveStates.state("blocked-hue").driver.core.outcome == nil)
        #expect(try await SpireSaveStates.state("blocked-conflict").driver.core.outcome == nil)
        #expect(try await SpireSaveStates.state("solved").driver.core.outcome?.code == "level-solved")
        #expect(try await SpireSaveStates.state("out-of-moves").driver.core.outcome?.code == "level-failed")
    }

    @Test func aRestoreDropsAKeptSolutionThatNoLongerSolves() async throws {
        let catalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        let solved: Core = try await SpireSaveStates.state("solved").driver.core
        var edited: Any = try ColorAlchemySpiresSaveTests.object(solved.save.encoded())
        // A lone commit at the start does not solve cas-001.
        let commitOnly: [Any] = [["commit": ["tick": 1]]]
        edited = try ColorAlchemySpiresSaveTests.edited(edited, path: ["kept", "0", "actions"], op: "set",
                                                        newValue: commitOnly)
        edited = try ColorAlchemySpiresSaveTests.edited(edited, path: ["kept", "0", "moves"], op: "set", newValue: 0)
        let payload: Data = try ColorAlchemySpiresSaveTests.serialized(edited)
        // The strict decode refuses it; the restore drops it, counts it and keeps the level solved (FR-006).
        #expect(ColorAlchemySpiresSaveTests.decoded(payload, catalog) == .failure(.badSolution("cas-001")))
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1 && restored.save.kept.isEmpty)
        #expect(restored.save.progress == solved.save.progress && restored.save.play == solved.save.play)
        #expect(throws: (any Error).self) { _ = try Core.restore(payload: Data("not a save".utf8), seed: 0) }
    }

    @Test func counterexampleThreeIsDroppedOnRestore() async throws {
        // Counterexample 3: cas-006's kept solution written as cas-005's; the level stays solved, 1 dropped.
        let mid: Core = try await SpireSaveStates.state("mid-cas-081").driver.core
        #expect(mid.keptSolution(level: "cas-005") != nil, "cas-005 is kept before the edit")
        let six: SpireKeptSolution = try Self.kept(mid.save, "cas-006")
        let level: ColorAlchemySpiresLevel = try SpireSaveStates.entry("cas-005").level
        let swapped: SpireKeptSolution = SpireKeptSolution(level: "cas-005", actions: six.actions, moves: six.moves)
        #expect(!ColorAlchemySpiresGame.verifies(swapped, level: level), "cas-006's witness does not solve cas-005")
        var position: Int? = nil
        for index in 0..<mid.save.kept.count where mid.save.kept[index].level == "cas-005" { position = index }
        let slot: Int = try #require(position)
        let original: Any = try ColorAlchemySpiresSaveTests.object(mid.save.encoded())
        let keptList: [Any] = try #require((original as? [String: Any])?["kept"] as? [Any])
        #expect(slot + 1 < keptList.count)
        let sixEntry: [String: Any] = try #require(keptList[slot + 1] as? [String: Any])
        #expect((sixEntry["level"] as? String) == "cas-006", "the kept list is sorted, cas-006 follows cas-005")
        let actions: Any = try #require(sixEntry["actions"])
        var edited: Any = try ColorAlchemySpiresSaveTests.edited(original, path: ["kept", String(slot), "actions"],
                                                                 op: "set", newValue: actions)
        edited = try ColorAlchemySpiresSaveTests.edited(edited, path: ["kept", String(slot), "moves"], op: "set",
                                                        newValue: six.moves)
        let payload: Data = try ColorAlchemySpiresSaveTests.serialized(edited)
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.dropped == 1, "counterexample 3 dropped, counted once")
        #expect(restored.keptSolution(level: "cas-005") == nil && restored.keptSolution(level: "cas-006") == six)
        #expect(restored.save.progress.solved.contains("cas-005"), "the level stays solved")
        #expect(restored.save.kept.count == mid.save.kept.count - 1)
    }

    // MARK: - Hints and the aided flag (T-014, clarification 6)

    @Test func aHintedPlayStaysAidedThroughARestore() async throws {
        let first: SpireCurriculumEntry = try SpireSaveStates.entry("cas-001")
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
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
        var next: SpireCoreDriver = SpireCoreDriver(core: restored, tick: driver.tick)
        try next.playWitnessMoves(first)
        try next.must("play.commit")
        #expect(next.core.hintLevel == 0 && next.core.aided, "a move resets the ladder level, never the flag")
        #expect(next.core.save.play.status == .solved)
        #expect(next.core.save.progress.solved == ["cas-001"])
        #expect(!next.core.save.progress.unaided.contains("cas-001"), "an aided solve is not recorded unaided")
        // On the ended play a hint is accepted and stays capped.
        for _ in 0..<4 { try next.must("hint.next") }
        #expect(next.core.hintLevel == 3)
        // Opening a level starts a new, unaided play.
        try next.must("level.open", [2])
        #expect(!next.core.aided && !next.core.save.aided && next.core.hintLevel == 0)
        // The same solve without hints is unaided.
        var plain: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
        try plain.solve(first)
        #expect(plain.core.save.progress.unaided == ["cas-001"])
    }

    @Test func aRestartKeepsTheAidedFlag() async throws {
        var driver: SpireCoreDriver = try await SpireSaveStates.state("aided").driver
        try driver.must("spire.place", [4, 0])
        try driver.must("play.restart")
        #expect(driver.core.aided && driver.core.hintLevel == 0)
    }

    // MARK: - Offline completion (T-018)

    @Test func theHundredWitnessesCompleteTheGameOffline() async throws {
        let catalog: SpireCurriculum = try SpireSaveStates.catalog()
        let gameCatalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        #expect(catalog.entries.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let playStart: ContinuousClock.Instant = clock.now
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
        var solvedLevels: Int = 0
        for entry in catalog.entries {
            try driver.solve(entry)
            #expect(driver.core.outcome?.code == "level-solved", "\(entry.level.id)")
            solvedLevels += 1
        }
        let playMs: Double = Self.milliseconds(clock.now - playStart)
        let save: ColorAlchemySpiresSave = driver.core.save
        #expect(solvedLevels == 100 && save.progress.solved.count == 100 && save.kept.count == 100)
        #expect(SpireLevelList(progress: save.progress).allSolved)
        for entry in catalog.entries {
            let solution: SpireKeptSolution = try Self.kept(save, entry.level.id)
            #expect(solution.moves == entry.moveCount, "\(entry.level.id) kept moves")
            #expect(solution.actions == SpireSaveStates.witnessActions(entry), "\(entry.level.id) kept actions")
            #expect(solution.actions.count <= 14, "\(entry.level.id): honest traces hold at most 14 actions")
            #expect(ColorAlchemySpiresGame.verifies(solution, level: entry.level), "\(entry.level.id) replays")
            #expect(driver.core.keptSolution(level: entry.level.id) == solution, "\(entry.level.id) lookup")
        }
        let reconciled: (kept: [SpireKeptSolution], dropped: Int) =
            ColorAlchemySpiresGame.reconcile(save.kept, catalog: gameCatalog)
        #expect(reconciled.dropped == 0 && reconciled.kept == save.kept)
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        #expect(payload.count <= ColorAlchemySpiresSave.maxBytes, "the save fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        #expect(ColorAlchemySpiresSaveTests.decoded(payload, gameCatalog) == .success(save))
        print("PROBE offline-completion \(solvedLevels)/100 bytes=\(payload.count) ms=\(String(format: "%.1f", ms))",
              "play-ms=\(String(format: "%.1f", playMs))")
    }

    /// FR-R03G0508-011, SC-R03G0508-006, research D10: the largest honest save. Every level is solved with its witness
    /// plus as many place-then-lift pairs on a free plinth (the first plinth with room and a tray kind with a disc
    /// left, at the start or after the fewest witness moves that free one) as its slack allows: the whole budget
    /// where the slack is even, one move less where it is odd. The save must fit 64 KiB, its kept list must stay
    /// within the bound computed from the catalog budgets, and so must the same save with all 8 idea cards seen and
    /// the tutorial finished.
    @Test func theLargestHonestSaveFits() async throws {
        let catalog: SpireCurriculum = try SpireSaveStates.catalog()
        let gameCatalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
        var budgets: Int = 0
        var expectedActions: Int = 0
        for entry in catalog.entries {
            let level: ColorAlchemySpiresLevel = entry.level
            let slack: Int = level.budget - entry.moveCount
            #expect((2...4).contains(slack), "\(level.id) slack \(slack) (research §0)")
            let pairs: Int = slack / 2
            try driver.must("level.open", [Double(entry.index + 1)])
            var paired: Bool = false
            for position in 0...entry.moves.count {
                if !paired, let slot = Self.freeSlot(level, driver.core.playState) {
                    for _ in 0..<pairs {
                        try driver.must("spire.place", [Double(slot.cell), Double(slot.kind)])
                        try driver.must("spire.lift", [Double(slot.cell)])
                    }
                    paired = true
                }
                if position < entry.moves.count { try driver.send(entry.moves[position]) }
            }
            #expect(paired, "\(level.id) has a free plinth")
            try driver.must("play.commit")
            #expect(driver.core.outcome?.code == "level-solved", "\(level.id)")
            let moves: Int = entry.moveCount + 2 * pairs
            #expect(driver.core.save.play.movesSpent == moves, "\(level.id) spends \(moves) moves")
            #expect(moves == level.budget - slack % 2, "\(level.id): the whole budget, one less for an odd slack")
            budgets += level.budget
            expectedActions += moves + 1
        }
        #expect(budgets == 648, "the budgets sum to 648 moves (research §0, D10)")
        let save: ColorAlchemySpiresSave = driver.core.save
        var actions: Int = 0
        for entry in catalog.entries {
            let solution: SpireKeptSolution = try Self.kept(save, entry.level.id)
            let slack: Int = entry.level.budget - entry.moveCount
            #expect(solution.moves == entry.moveCount + 2 * (slack / 2), "\(entry.level.id) kept moves")
            #expect(solution.actions.count == solution.moves + 1, "\(entry.level.id) kept moves and a commit")
            actions += solution.actions.count
        }
        #expect(actions == expectedActions && actions == 708, "608 kept moves and 100 commits (computed: 708)")
        #expect(save.kept.count == 100)
        #expect(ColorAlchemySpiresGame.reconcile(save.kept, catalog: gameCatalog).dropped == 0)
        #expect(save.progress.unaided.count == 100)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let payload: Data = try driver.core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        let ms: Double = Self.milliseconds(clock.now - start)
        let object: [String: Any] = try ColorAlchemySpiresSaveTests.object(payload)
        let keptBytes: Int = try ColorAlchemySpiresSaveTests.serialized(try #require(object["kept"])).count
        let bound: Int = Self.keptBound(catalog)
        print("PROBE worst-case-save bytes=\(payload.count) kept-bytes=\(keptBytes) kept-bound=\(bound)",
              "actions=\(actions) ms=\(String(format: "%.1f", ms))")
        #expect(keptBytes <= bound, "the kept list stays within the computed bound: \(keptBytes) of \(bound)")
        #expect(payload.count <= ColorAlchemySpiresSave.maxBytes, "the honest worst case fits: \(payload.count) bytes")
        #expect(restored.save == save && restored.dropped == 0)
        #expect(try Self.digest(restored) == Self.digest(driver.core))
        // The core has no card action, so the 8 seen idea cards and the finished tutorial are added through the
        // public progress API; that save is the true worst case and must fit too.
        var progress: SpireProgress = save.progress
        for card in SpireLevelRules.cardIDs { progress = progress.markCardSeen(card) }
        progress = progress.setTutorialStep(SpireLevelRules.finishedStep)
        #expect(progress.cards == SpireLevelRules.cardIDs && progress.cards.count == 8, "all 8 cards seen")
        let full: ColorAlchemySpiresSave = ColorAlchemySpiresSave(level: save.level, play: save.play, aided: save.aided,
                                                                  progress: progress, kept: save.kept,
                                                                  settings: save.settings)
        let fullBytes: Data = full.encoded()
        print("PROBE worst-case-save-cards bytes=\(fullBytes.count) cards=\(progress.cards.count)")
        #expect(fullBytes.count <= ColorAlchemySpiresSave.maxBytes,
                "the worst case with cards fits: \(fullBytes.count)")
        #expect(fullBytes.count > payload.count, "the seen cards add bytes")
        let decoded: ColorAlchemySpiresSave = try ColorAlchemySpiresSave.decode(fullBytes, catalog: gameCatalog)
        #expect(decoded == full && decoded.encoded() == fullBytes, "the worst case with cards round-trips")
    }

    // MARK: - Watching (T-022)

    @Test func watchingKeptSolutionsStepsToTheSolveAndStopRestores() async throws {
        let all: SpireCoreDriver = try await SpireSaveStates.state("all-100").driver
        let numbers: [Int] = [1, 41, 81]
        for number in numbers {
            let id: String = SpireSaveStates.id(number)
            let level: ColorAlchemySpiresLevel = try SpireSaveStates.entry(id).level
            var driver: SpireCoreDriver = all
            let solution: SpireKeptSolution = try Self.kept(driver.core.save, id)
            #expect(driver.core.keptSolution(level: id) == solution)
            #expect(ColorAlchemySpiresGame.verifies(solution, level: level), "\(id): the kept solution ends solved")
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
            let watched: SpireWatching = try #require(driver.core.watchState)
            #expect(watched.play.state.status == .solved, "\(id): the last watching step is solved")
            let watching: String = Self.rule("r03-g05.watching")
            #expect(driver.act("watch.step").code == Self.rule("r03-g05.watch-end"), "\(id) past the end")
            #expect(driver.act("spire.place", [0, 0]).code == watching, "\(id) place")
            #expect(driver.act("spire.lift", [0]).code == watching, "\(id) lift")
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
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
        let digest: String = try Self.digest(driver.core)
        #expect(driver.act("watch.start", [1]).code == Self.rule("r03-g05.no-solution"))
        #expect(driver.act("watch.start", [1.5]).code == Self.rule("r03-g05.not-whole"))
        #expect(driver.act("watch.step").code == Self.rule("r03-g05.no-solution"))
        #expect(driver.act("watch.stop").code == Self.rule("r03-g05.no-solution"))
        #expect(driver.core.watchPosition == nil)
        #expect(try Self.digest(driver.core) == digest)
        // A solved level without a kept solution: the solved state keeps cas-001 only, so cas-002 has none.
        var solved: SpireCoreDriver = try await SpireSaveStates.state("solved").driver
        #expect(solved.act("watch.start", [2]).code == Self.rule("r03-g05.no-solution"))
    }
}
