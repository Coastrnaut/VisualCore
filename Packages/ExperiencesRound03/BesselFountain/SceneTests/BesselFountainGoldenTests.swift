// BesselFountainGoldenTests — feature R03-G07-09 T-R03G0709-006 (agent B) (FR-R03G0709-001, 003, 004, 008;
// SC-R03G0709-001, 002, 003; amendment A4; data-model.md §Golden frames; contracts/regression.md). Written before the
// code it proves. Mirrors Gradient Locksmith's golden tests, on the shared lifts (`PuzzleSaveAlteration`,
// `CoreDriver.witnessRun`, `GoldenFrameSet.problems`, `TierChecks.problems`); `BesselFountainGame` is a
// `PuzzleSessionGame` (A4), so they apply unchanged.
// - Golden set (FR-004, SC-003): `GoldenFrameSet.problems` of `FountainGolden.frames` is empty: 21 frames in the
//   fixed order bf-001, bf-021, bf-041, bf-061, bf-081 × tiers 0 … 3 (keys "bf-001-t0" … "bf-081-t3"), then the hero
//   frame (bf-100 at tier 0, key "hero"), unique keys, beat 0 (the shared `tick`), size 256, every level a catalog
//   level.
// - Save-byte alteration (FR-003): each of the 12 saved states of R03-G07-08 (`FountainSaveStates`) decodes strictly
//   as built; bit 0 flipped at the first byte, at the first key's opening quote and at the last byte (each breaking
//   the JSON) is refused by `BesselFountainSave.decode` as `damaged` (`r03-g07.save.damaged`;
//   `PuzzleSaveAlteration.flippedByteProblems`).
// - Kept-solution alteration (FR-003): in the "solved" save (bf-001 … bf-021 kept), bf-021's kept solution (the
//   witness [0, level, +1], [1, level, +1], [1, level, +1] on ticks 1 … 3, then the commit) with its last step
//   reversed (slot 1's level by −1, so the replay ends on [[1, 1], [3, 0]], off the stored target [[1, 1], [3, 2]])
//   is refused by the strict decode as `badSolution("bf-021")` (`r03-g07.save.badSolution`); the reconciling decode
//   drops exactly that one solution and keeps the level solved (`PuzzleSaveAlteration.keptProblems` with
//   `alteringLast`).
// - Witnesses through the experience core (FR-001, SC-001): each of the 100 witnesses, sent as the player would
//   (`level.open n`, one `fountain.step [slot, dial (0 mode, 1 level), direction]` per stored step, `play.commit`)
//   through the shared `CoreDriver.witnessRun`, raises the fountain with exactly its `stepCount` steps spent and ends
//   on its stored target setting (`PROBE core-witness solved=<n>/100`).
// - Quality tiers (FR-008): `qualityTiers` is 4 and equals the look table's tier count and the golden set's;
//   `TierChecks.problems` is empty for tiers 0 … 3 (clamping, reset, and the digest and save bytes equal at every
//   tier, fresh and mid-level bf-081).
// The saved states, the driver and the catalog helpers are those of `BesselFountainSaveTests.swift`.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import BesselFountainCore
@testable import BesselFountainScene

@Suite struct BesselFountainGoldenTests {
    typealias Core = BesselFountainExperienceCore

    /// The level numbers of the golden set, in order (one per band).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "bf-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// The level ids of the bundled catalog.
    static func catalogIDs() throws -> Set<String> {
        var ids: Set<String> = []
        for entry in try FountainSaveStates.catalog().entries { ids.insert(entry.level.id) }
        return ids
    }

    /// `action` with its step direction reversed (+1 becomes −1 and back); nil for any action that is not a step.
    static func reversedStep(_ action: BesselFountainAction) -> BesselFountainAction? {
        switch action {
        case .step(let slot, let dial, let direction, let control, let tick):
            return .step(slot: slot, dial: dial, direction: -direction, control: control, tick: tick)
        default:
            return nil
        }
    }

    /// The controls a witness sends for its stored steps: `fountain.step [slot, dial, direction]` each.
    static func witnessMoves(_ entry: FountainCurriculumEntry) -> [WitnessMove] {
        var result: [WitnessMove] = []
        for move in entry.steps {
            result.append(WitnessMove(control: "fountain.step",
                                      values: [Double(move.slot), FountainSaveStates.dialValue(move.dial),
                                               Double(move.direction)]))
        }
        return result
    }

    // MARK: Golden set (FR-004, SC-003)

    @Test func goldenSetHasTwentyOneFramesInOrder() throws {
        let frames: [GoldenFrame] = FountainGolden.frames
        let problems: [String] = GoldenFrameSet.problems(frames, levels: FountainGolden.levels,
                                                         tiers: FountainGolden.tiers,
                                                         heroLevel: FountainGolden.heroLevel, tick: 0,
                                                         size: Self.frameSize, catalogIDs: try Self.catalogIDs())
        #expect(problems.isEmpty, "\(problems)")
        var levels: [String] = []
        for number in Self.goldenLevels { levels.append(FountainSaveStates.id(number)) }
        #expect(FountainGolden.levels == levels)
        #expect(FountainGolden.tiers == Self.tierCount)
        #expect(FountainGolden.heroLevel == Self.heroLevel)
        #expect(FountainGolden.beat == 0 && FountainGolden.size == Self.frameSize)
        #expect(FountainGolden.heroKey == "hero" && GoldenFrameSet.heroKey == "hero")
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        if frames.count == 21 {
            #expect(frames[0].key == "bf-001-t0")
            #expect(frames[19].key == "bf-081-t3")
            #expect(frames[20].key == "hero" && frames[20].level == "bf-100" && frames[20].tier == 0)
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        let states: [FountainNamedState] = try await FountainSaveStates.states()
        #expect(states.count == FountainSaveStates.names.count)
        #expect(states.count == 12)
        #expect(FountainSaveRefusal.damaged.code == "r03-g07.save.damaged")
        for state in states {
            let data: Data = state.driver.core.save.encoded()
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(data, name: state.name,
                                                                              catalog: catalog,
                                                                              as: BesselFountainSave.self)
            #expect(problems.isEmpty, "\(problems)")
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithTheLastStepReversedIsRefused() async throws {
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        let state: FountainNamedState = try await FountainSaveStates.state("solved")
        let save: BesselFountainSave = state.driver.core.save
        let entry: FountainCurriculumEntry = try FountainSaveStates.entry("bf-021")
        #expect(save.kept.count == 21 && save.kept.last?.level == "bf-021", "the solved save keeps bf-001 … bf-021")
        #expect(FountainSaveRefusal.badSolution("bf-021").code == "r03-g07.save.badSolution")
        var altered: FountainKeptSolution? = nil
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: state.name, level: "bf-021", catalog: catalog,
            alter: { (solution: FountainKeptSolution) -> FountainKeptSolution? in
                let changed: FountainKeptSolution? = PuzzleSaveAlteration.alteringLast(solution,
                                                                                       using: Self.reversedStep)
                altered = changed
                return changed
            })
        #expect(problems.isEmpty, "\(problems)")
        let solution: FountainKeptSolution = try #require(altered)
        var expected: [BesselFountainAction] = FountainSaveStates.witnessActions(entry)
        let last: Int = entry.steps.count - 1
        if last >= 0, let reversed = Self.reversedStep(expected[last]) { expected[last] = reversed }
        #expect(solution.actions == expected, "\(solution.actions)")
        #expect(!BesselFountainGame.verifies(solution, level: entry.level), "the altered witness does not solve")
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessRaisesTheFountainThroughTheCoreWithItsStepsSpentExact() async throws {
        let catalog: FountainCurriculum = try FountainSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: FountainCoreDriver = FountainCoreDriver(core: try await Core.prepare(seed: 0))
        let report: WitnessRunReport = try driver.witnessRun(
            catalog.entries,
            id: { (entry: FountainCurriculumEntry) -> String in entry.level.id },
            number: { (entry: FountainCurriculumEntry) -> Int in entry.index + 1 },
            moves: Self.witnessMoves,
            check: { (entry: FountainCurriculumEntry, core: Core) -> [String] in
                let id: String = entry.level.id
                let play: BesselFountainState = core.save.play
                var problems: [String] = []
                if entry.steps.count != entry.stepCount { problems.append("\(id): stored steps") }
                if play.movesSpent != entry.stepCount {
                    problems.append("\(id): \(play.movesSpent) steps, stored \(entry.stepCount)")
                }
                if play.setting != entry.target {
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
        #expect(Core.qualityTiers == FountainLookTable.standard.tiers.count)
        #expect(Core.qualityTiers == FountainGolden.tiers)
    }

    @Test func tiersArePresentationOnly() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: FountainNamedState = try await FountainSaveStates.state("mid-bf-081")
        let cores: [(name: String, core: Core)] = [(name: "fresh", core: fresh),
                                                   (name: mid.name, core: mid.driver.core)]
        let problems: [String] = try TierChecks.problems(
            start: fresh, cores: cores,
            tier: { (core: Core) -> Int in core.qualityTier },
            digest: { (core: Core) throws -> String in try FountainSaveStates.digest(core) },
            save: { (core: Core) -> Data in core.save.encoded() })
        #expect(problems.isEmpty, "\(problems)")
    }
}
