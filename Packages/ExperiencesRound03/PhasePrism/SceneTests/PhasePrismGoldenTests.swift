// PhasePrismGoldenTests — feature R03-G08-09 T-R03G0809-017 (agent C) (FR-R03G0809-001, 003, 004, 008;
// SC-R03G0809-001, 002, 003; research D2, D3, D4; data-model.md §Golden frames; contracts/regression.md). Written
// before the code it proves. Mirrors Bessel Fountain's R03-G07-09 golden tests, on the shared lifts
// (`PuzzleSaveAlteration`, `CoreDriver.witnessRun`, `GoldenFrameSet.problems`, `TierChecks.problems`);
// `PhasePrismGame` is a `PuzzleSessionGame`, so they apply unchanged.
// - Golden set (FR-004, SC-003): `GoldenFrameSet.problems` of `PrismGolden.frames` is empty: 21 frames in the fixed
//   order pp-001, pp-021, pp-041, pp-061, pp-081 × tiers 0 … 3 (keys "pp-001-t0" … "pp-081-t3"), then the hero frame
//   (pp-100 at tier 0, key "hero"), unique keys, beat 0 (the shared `tick`), size 256, every level a catalog level.
// - Save-byte alteration (FR-003): each of the 12 saved states of R03-G08-08 (`PrismSaveStates`, built from
//   `Fixtures/save-fixtures.json`) decodes strictly as built; bit 0 flipped at the first byte, at the first key's
//   opening quote and at the last byte (each breaking the JSON) is refused by `PhasePrismSave.decode` as `damaged`
//   (`r03-g08.save.damaged`; `PuzzleSaveAlteration.flippedByteProblems`); the experience core's restore of each
//   flipped save is refused too, and the state's digest is unchanged by the refused restore.
// - Kept-solution alteration (FR-003): in the "solved" save (pp-001 … pp-021 kept), pp-021's kept solution (the
//   witness chamber 0 +1, chamber 0 +1, chamber 1 +1 on ticks 1 … 3, then the commit at 4) with its last turn
//   reversed (chamber 1 by −1, so the replay ends on phases [2, 0], off the stored target [2, 2]) is refused by the
//   strict decode as `badSolution("pp-021")` (`r03-g08.save.badSolution`); the reconciling decode drops exactly that
//   one solution and keeps the level solved (`PuzzleSaveAlteration.keptProblems` with `alteringLast`).
// - Witnesses through the experience core (FR-001, SC-001): each of the 100 witnesses, sent as the player would
//   (`level.open n`, one `prism.phase [chamber, direction]` or `prism.harmonic [packet, direction]` per stored move,
//   `play.commit`) through the shared `CoreDriver.witnessRun`, solves the level with exactly its `moveCount` moves
//   spent and ends on its stored target setting (`PROBE core-witness solved=<n>/100`).
// - Quality tiers (FR-008): `qualityTiers` is 4 and equals the look table's tier count and the golden set's;
//   `TierChecks.problems` is empty for tiers 0 … 3 (clamping, reset keeps the tier, and the digest and save bytes
//   equal at every tier, fresh and mid-level pp-081).
// The saved states, the driver and the catalog helpers are those of `PhasePrismSaveTests.swift`.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import PhasePrismCore
@testable import PhasePrismScene

@Suite struct PhasePrismGoldenTests {
    typealias Core = PhasePrismExperienceCore

    /// The level numbers of the golden set, in order (one per band).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "pp-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// The level ids of the bundled catalog.
    static func catalogIDs() throws -> Set<String> {
        var ids: Set<String> = []
        for entry in try PrismSaveStates.catalog().entries { ids.insert(entry.level.id) }
        return ids
    }

    /// `action` with its turn direction reversed (+1 becomes −1 and back); nil for any action that is not a turn.
    static func reversedTurn(_ action: PhasePrismAction) -> PhasePrismAction? {
        switch action {
        case .phase(let chamber, let direction, let tick):
            return .phase(chamber: chamber, direction: -direction, tick: tick)
        case .harmonic(let packet, let direction, let tick):
            return .harmonic(packet: packet, direction: -direction, tick: tick)
        default:
            return nil
        }
    }

    /// The controls a witness sends for its stored moves: `prism.phase [chamber, direction]` for a chamber turn,
    /// `prism.harmonic [packet, direction]` for a harmonic turn.
    static func witnessMoves(_ entry: PrismCurriculumEntry) -> [WitnessMove] {
        var result: [WitnessMove] = []
        for move in entry.moves {
            let control: (id: String, index: Int) = PrismSaveStates.control(move.variable)
            result.append(WitnessMove(control: control.id,
                                      values: [Double(control.index), Double(move.direction)]))
        }
        return result
    }

    // MARK: Golden set (FR-004, SC-003)

    @Test func goldenSetHasTwentyOneFramesInOrder() throws {
        let frames: [GoldenFrame] = PrismGolden.frames
        let problems: [String] = GoldenFrameSet.problems(frames, levels: PrismGolden.levels,
                                                         tiers: PrismGolden.tiers,
                                                         heroLevel: PrismGolden.heroLevel, tick: 0,
                                                         size: Self.frameSize, catalogIDs: try Self.catalogIDs())
        #expect(problems.isEmpty, "\(problems)")
        var levels: [String] = []
        for number in Self.goldenLevels { levels.append(PrismSaveStates.id(number)) }
        #expect(PrismGolden.levels == levels)
        #expect(PrismGolden.tiers == Self.tierCount)
        #expect(PrismGolden.heroLevel == Self.heroLevel)
        #expect(PrismGolden.beat == 0 && PrismGolden.size == Self.frameSize)
        #expect(PrismGolden.heroKey == "hero" && GoldenFrameSet.heroKey == "hero")
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        if frames.count == 21 {
            #expect(frames[0].key == "pp-001-t0")
            #expect(frames[19].key == "pp-081-t3")
            #expect(frames[20].key == "hero" && frames[20].level == "pp-100" && frames[20].tier == 0)
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        let states: [PrismNamedState] = try await PrismSaveStates.states()
        #expect(states.count == PrismSaveStates.names.count)
        #expect(states.count == 12)
        #expect(PrismSaveRefusal.damaged.code == "r03-g08.save.damaged")
        for state in states {
            let data: Data = state.driver.core.save.encoded()
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(data, name: state.name,
                                                                              catalog: catalog,
                                                                              as: PhasePrismSave.self)
            #expect(problems.isEmpty, "\(problems)")
        }
    }

    @Test func theRefusedRestoreOfAFlippedSaveLeavesTheDigestUnchanged() async throws {
        let states: [PrismNamedState] = try await PrismSaveStates.states()
        #expect(states.count == 12)
        for state in states {
            let core: Core = state.driver.core
            let before: String = try PrismSaveStates.digest(core)
            let data: Data = try core.snapshotPayload()
            guard let quote = RegressionFixtures.firstQuote(data) else {
                Issue.record("\(state.name): no key in the save")
                continue
            }
            let positions: [Int] = PuzzleSaveAlteration.flipPositions(quote: quote, count: data.count,
                                                                      insideFirstKey: false)
            for position in positions {
                let damaged: Data = RegressionFixtures.flipped(data, at: position)
                var refused: Bool = false
                do {
                    _ = try Core.restore(payload: damaged, seed: 0)
                } catch {
                    refused = true
                    let refusal: PrismSaveRefusal? = error as? PrismSaveRefusal
                    #expect(refusal == .damaged, "\(state.name) byte \(position): \(error)")
                    #expect(refusal?.code == "r03-g08.save.damaged", "\(state.name) byte \(position): code")
                }
                #expect(refused, "\(state.name) byte \(position): the restore was refused")
            }
            #expect(try PrismSaveStates.digest(core) == before, "\(state.name): the digest is unchanged")
            #expect(try core.snapshotPayload() == data, "\(state.name): the save is unchanged")
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithTheLastTurnReversedIsRefused() async throws {
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        let state: PrismNamedState = try await PrismSaveStates.state("solved")
        let save: PhasePrismSave = state.driver.core.save
        let entry: PrismCurriculumEntry = try PrismSaveStates.entry("pp-021")
        #expect(save.kept.count == 21 && save.kept.last?.level == "pp-021", "the solved save keeps pp-001 … pp-021")
        #expect(PrismSaveRefusal.badSolution("pp-021").code == "r03-g08.save.badSolution")
        let before: String = try PrismSaveStates.digest(state.driver.core)
        var altered: PrismKeptSolution? = nil
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: state.name, level: "pp-021", catalog: catalog,
            alter: { (solution: PrismKeptSolution) -> PrismKeptSolution? in
                let changed: PrismKeptSolution? = PuzzleSaveAlteration.alteringLast(solution,
                                                                                   using: Self.reversedTurn)
                altered = changed
                return changed
            })
        #expect(problems.isEmpty, "\(problems)")
        let solution: PrismKeptSolution = try #require(altered)
        var expected: [PhasePrismAction] = PrismSaveStates.witnessActions(entry)
        let last: Int = entry.moves.count - 1
        if last >= 0, let reversed = Self.reversedTurn(expected[last]) { expected[last] = reversed }
        #expect(solution.actions == expected, "\(solution.actions)")
        #expect(!PhasePrismGame.verifies(solution, level: entry.level), "the altered witness does not solve")
        #expect(try PrismSaveStates.digest(state.driver.core) == before, "the solved state's digest is unchanged")
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessSolvesItsLevelThroughTheCoreWithItsMovesSpentExact() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        let report: WitnessRunReport = try driver.witnessRun(
            catalog.entries,
            id: { (entry: PrismCurriculumEntry) -> String in entry.level.id },
            number: { (entry: PrismCurriculumEntry) -> Int in entry.index + 1 },
            moves: Self.witnessMoves,
            check: { (entry: PrismCurriculumEntry, core: Core) -> [String] in
                let id: String = entry.level.id
                let play: PrismPlayState = core.save.play
                var problems: [String] = []
                if entry.moves.count != entry.moveCount { problems.append("\(id): stored moves") }
                if play.moves != entry.moveCount {
                    problems.append("\(id): \(play.moves) moves, stored \(entry.moveCount)")
                }
                if play.setting != entry.target {
                    problems.append("\(id) ended off its target (\(play.outcome.canonicalText))")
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
        #expect(Core.qualityTiers == PrismLookTable.standard.looks.count)
        #expect(Core.qualityTiers == PrismGolden.tiers)
    }

    @Test func tiersArePresentationOnly() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: PrismNamedState = try await PrismSaveStates.state("mid-pp-081")
        let cores: [(name: String, core: Core)] = [(name: "fresh", core: fresh),
                                                   (name: mid.name, core: mid.driver.core)]
        let problems: [String] = try TierChecks.problems(
            start: fresh, cores: cores,
            tier: { (core: Core) -> Int in core.qualityTier },
            digest: { (core: Core) throws -> String in try PrismSaveStates.digest(core) },
            save: { (core: Core) -> Data in core.save.encoded() })
        #expect(problems.isEmpty, "\(problems)")
    }
}
