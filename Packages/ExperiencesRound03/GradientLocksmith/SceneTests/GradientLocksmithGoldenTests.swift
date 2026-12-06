// GradientLocksmithGoldenTests — feature R03-G06-09 T-R03G0609-009 (agent B) (FR-R03G0609-001, 003, 004, 008;
// SC-R03G0609-001, 002, 003; amendment A4; data-model.md §Golden frames; contracts/regression.md). Written before the
// code it proves. Mirrors Color Alchemy Spires' golden tests, on the shared lifts (`PuzzleSaveAlteration`,
// `CoreDriver.witnessRun`, `GoldenFrameSet.problems`, `TierChecks.problems`); `GradientLocksmithGame` is a
// `PuzzleSessionGame` (A4), so they apply unchanged.
// - Golden set (FR-004, SC-003): `GoldenFrameSet.problems` of `LockGolden.frames` is empty: 21 frames in the fixed
//   order gl-001, gl-021, gl-041, gl-061, gl-081 × tiers 0 … 3 (keys "gl-001-t0" … "gl-081-t3"), then the hero frame
//   (gl-100 at tier 0, key "hero"), unique keys, beat 0 (the shared `tick`), size 256, every level a catalog level.
// - Save-byte alteration (FR-003): each of the 12 saved states of R03-G06-08 (`LockSaveStates`) decodes strictly as
//   built; bit 0 flipped at the first byte, at the first key's opening quote and at the last byte (each breaking the
//   JSON) is refused by `GradientLocksmithSave.decode` as `damaged` (`r03-g06.save.damaged`;
//   `PuzzleSaveAlteration.flippedByteProblems`).
// - Kept-solution alteration (FR-003): in the "solved" save (gl-001 … gl-021 kept), gl-021's kept solution (the
//   witness [1, +1], [1, +1], [2, −1] on ticks 1 … 3, then the commit) with its last turn reversed (wheel 2 by +1, so
//   the replay ends on offsets [0, 3, 3], off the stored target [0, 3, 1]) is refused by the strict decode as
//   `badSolution("gl-021")` (`r03-g06.save.badSolution`); the reconciling decode drops exactly that one solution and
//   keeps the level solved (`PuzzleSaveAlteration.keptProblems` with `alteringLast`).
// - Witnesses through the experience core (FR-001, SC-001): each of the 100 witnesses, sent as the player would
//   (`level.open n`, one `lock.turn [wheel, direction]` per stored turn, `play.commit`) through the shared
//   `CoreDriver.witnessRun`, solves its level with exactly its `turnCount` turns spent and ends on its stored target
//   offsets (`PROBE core-witness solved=<n>/100`).
// - Quality tiers (FR-008): `qualityTiers` is 4 and equals the look table's tier count and the golden set's;
//   `TierChecks.problems` is empty for tiers 0 … 3 (clamping, reset, and the digest and save bytes equal at every
//   tier, fresh and mid-level gl-081).
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import GradientLocksmithCore
@testable import GradientLocksmithScene

@Suite struct GradientLocksmithGoldenTests {
    typealias Core = GradientLocksmithExperienceCore

    /// The level numbers of the golden set, in order (one per band).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "gl-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// The level ids of the bundled catalog.
    static func catalogIDs() throws -> Set<String> {
        var ids: Set<String> = []
        for entry in try LockSaveStates.catalog().entries { ids.insert(entry.level.id) }
        return ids
    }

    /// `action` with its turn direction reversed (+1 becomes −1 and back); nil for any action that is not a turn.
    static func reversedTurn(_ action: GradientLocksmithAction) -> GradientLocksmithAction? {
        switch action {
        case .turn(let wheel, let direction, let control, let tick):
            return .turn(wheel: wheel, direction: -direction, control: control, tick: tick)
        default:
            return nil
        }
    }

    /// The controls a witness sends for its stored turns: `lock.turn [wheel, direction]` each.
    static func witnessMoves(_ entry: LockCurriculumEntry) -> [WitnessMove] {
        var result: [WitnessMove] = []
        for move in entry.turns {
            result.append(WitnessMove(control: "lock.turn", values: [Double(move.wheel), Double(move.direction)]))
        }
        return result
    }

    // MARK: Golden set (FR-004, SC-003)

    @Test func goldenSetHasTwentyOneFramesInOrder() throws {
        let frames: [GoldenFrame] = LockGolden.frames
        let problems: [String] = GoldenFrameSet.problems(frames, levels: LockGolden.levels, tiers: LockGolden.tiers,
                                                         heroLevel: LockGolden.heroLevel, tick: 0,
                                                         size: Self.frameSize, catalogIDs: try Self.catalogIDs())
        #expect(problems.isEmpty, "\(problems)")
        var levels: [String] = []
        for number in Self.goldenLevels { levels.append(LockSaveStates.id(number)) }
        #expect(LockGolden.levels == levels)
        #expect(LockGolden.tiers == Self.tierCount)
        #expect(LockGolden.heroLevel == Self.heroLevel)
        #expect(LockGolden.beat == 0 && LockGolden.size == Self.frameSize)
        #expect(LockGolden.heroKey == "hero" && GoldenFrameSet.heroKey == "hero")
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        if frames.count == 21 {
            #expect(frames[0].key == "gl-001-t0")
            #expect(frames[19].key == "gl-081-t3")
            #expect(frames[20].key == "hero" && frames[20].level == "gl-100" && frames[20].tier == 0)
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        let states: [LockNamedState] = try await LockSaveStates.states()
        #expect(states.count == LockSaveStates.names.count)
        #expect(LockSaveRefusal.damaged.code == "r03-g06.save.damaged")
        for state in states {
            let data: Data = state.driver.core.save.encoded()
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(data, name: state.name,
                                                                              catalog: catalog,
                                                                              as: GradientLocksmithSave.self)
            #expect(problems.isEmpty, "\(problems)")
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithTheLastTurnReversedIsRefused() async throws {
        let catalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        let state: LockNamedState = try await LockSaveStates.state("solved")
        let save: GradientLocksmithSave = state.driver.core.save
        let entry: LockCurriculumEntry = try LockSaveStates.entry("gl-021")
        #expect(save.kept.count == 21 && save.kept.last?.level == "gl-021", "the solved save keeps gl-001 … gl-021")
        #expect(LockSaveRefusal.badSolution("gl-021").code == "r03-g06.save.badSolution")
        var altered: LockKeptSolution? = nil
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: state.name, level: "gl-021", catalog: catalog,
            alter: { (solution: LockKeptSolution) -> LockKeptSolution? in
                let changed: LockKeptSolution? = PuzzleSaveAlteration.alteringLast(solution,
                                                                                   using: Self.reversedTurn)
                altered = changed
                return changed
            })
        #expect(problems.isEmpty, "\(problems)")
        let solution: LockKeptSolution = try #require(altered)
        var expected: [GradientLocksmithAction] = LockSaveStates.witnessActions(entry)
        let last: Int = entry.turns.count - 1
        if last >= 0, let reversed = Self.reversedTurn(expected[last]) { expected[last] = reversed }
        #expect(solution.actions == expected, "\(solution.actions)")
        #expect(!GradientLocksmithGame.verifies(solution, level: entry.level), "the altered witness does not solve")
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessOpensThroughTheCoreWithItsTurnsSpentExact() async throws {
        let catalog: LockCurriculum = try LockSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: LockCoreDriver = LockCoreDriver(core: try await Core.prepare(seed: 0))
        let report: WitnessRunReport = try driver.witnessRun(
            catalog.entries,
            id: { (entry: LockCurriculumEntry) -> String in entry.level.id },
            number: { (entry: LockCurriculumEntry) -> Int in entry.index + 1 },
            moves: Self.witnessMoves,
            check: { (entry: LockCurriculumEntry, core: Core) -> [String] in
                let id: String = entry.level.id
                let play: GradientLocksmithState = core.save.play
                var problems: [String] = []
                if entry.turns.count != entry.turnCount { problems.append("\(id): stored turns") }
                if play.movesSpent != entry.turnCount {
                    problems.append("\(id): \(play.movesSpent) turns, stored \(entry.turnCount)")
                }
                if play.offsets != entry.target {
                    problems.append("\(id) ended off its target (\(play.status.canonicalText))")
                }
                return problems
            })
        print(report.probe)
        #expect(report.problems.isEmpty, "\(report.problems)")
        #expect(report.count == 100)
        #expect(report.solved == 100)
    }

    // MARK: Quality tiers (FR-008)

    @Test func coreDeclaresFourTiers() {
        #expect(Core.qualityTiers == Self.tierCount)
        #expect(Core.qualityTiers == LockLookTable.standard.tiers.count)
        #expect(Core.qualityTiers == LockGolden.tiers)
    }

    @Test func tiersArePresentationOnly() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: LockNamedState = try await LockSaveStates.state("mid-gl-081")
        let cores: [(name: String, core: Core)] = [(name: "fresh", core: fresh),
                                                   (name: mid.name, core: mid.driver.core)]
        let problems: [String] = try TierChecks.problems(
            start: fresh, cores: cores,
            tier: { (core: Core) -> Int in core.qualityTier },
            digest: { (core: Core) throws -> String in try LockSaveStates.digest(core) },
            save: { (core: Core) -> Data in core.save.encoded() })
        #expect(problems.isEmpty, "\(problems)")
    }
}
