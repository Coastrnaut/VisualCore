// PolarWaveglassGoldenTests — feature R03-G09-09 T-R03G0909-020 (agent C) (FR-R03G0909-001, 003, 004, 008;
// SC-R03G0909-001, 002, 003; research D2, D3, D4; data-model.md §Golden frames; contracts/regression.md). Written
// before the code it proves. Mirrors Phase Prism's R03-G08-09 golden tests, on the shared lifts
// (`PuzzleSaveAlteration`, `CoreDriver.witnessRun`, `GoldenFrameSet.problems`, `TierChecks.problems`);
// `PolarWaveglassGame` is a `PuzzleSessionGame`, so they apply unchanged.
// - Golden set (FR-004, SC-003): `GoldenFrameSet.problems` of `PolarGolden.frames` is empty: 21 frames in the fixed
//   order pw-001, pw-021, pw-041, pw-061, pw-081 × tiers 0 … 3 (keys "pw-001-t0" … "pw-081-t3"), then the hero frame
//   (pw-100 at tier 0, key "hero"), unique keys, beat 0 (the shared `tick`), size 256, every level a catalog level.
// - Save-byte alteration (FR-003): each of the 14 saved states of R03-G09-08 (`PolarSaveStates`, built from
//   `Fixtures/save-fixtures.json`) decodes strictly as built; bit 0 flipped at the first byte, at the first key's
//   opening quote and at the last byte (each breaking the JSON) is refused by `PolarWaveglassSave.decode` as
//   `damaged` (`r03-g09.save.damaged`; `PuzzleSaveAlteration.flippedByteProblems`); the experience core's restore of
//   each flipped save is refused too, and the state's digest and save bytes are unchanged by the refused restore.
// - Kept-solution alteration (FR-003): in the "solved" save (pw-001 … pw-021 kept), pw-021's kept solution (the
//   witness lens 0 petals −1, lens 0 twist +1, lens 0 twist +1 on ticks 1 … 3, then the commit at 4) with its last
//   step reversed (lens 0 twist −1, so the replay ends on twist 22, off the stored target twist 0) is refused by the
//   strict decode as `badSolution("pw-021")` (`r03-g09.save.badSolution`); the reconciling decode drops exactly that
//   one solution and keeps the level solved (`PuzzleSaveAlteration.keptProblems` with `alteringLast`).
// - Witnesses through the experience core (FR-001, SC-001): each of the 100 witnesses, sent as the player would
//   (`level.open n`, one `polar.<dial> [lens, direction]` per stored move "lens<i>.<dial>", research D6, then
//   `play.commit`) through the shared `CoreDriver.witnessRun`, solves the level with exactly its `moveCount` moves
//   spent and ends on its stored target setting (`PROBE core-witness solved=<n>/100`).
// - Quality tiers (FR-008): `qualityTiers` is 4 and equals the look table's tier count and the golden set's;
//   `TierChecks.problems` is empty for tiers 0 … 3 (clamping, reset keeps the tier, and the digest and save bytes
//   equal at every tier, fresh and mid-level pw-081).
// The saved states, the driver and the catalog helpers are those of `PolarWaveglassSaveTests.swift`.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import PolarWaveglassCore
@testable import PolarWaveglassScene

@Suite struct PolarWaveglassGoldenTests {
    typealias Core = PolarWaveglassExperienceCore

    /// The level numbers of the golden set, in order (one per band).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "pw-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// The level ids of the bundled catalog.
    static func catalogIDs() throws -> Set<String> {
        var ids: Set<String> = []
        for entry in try PolarSaveStates.catalog().entries { ids.insert(entry.level.id) }
        return ids
    }

    /// `action` with its step direction reversed (+1 becomes −1 and back); nil for any action that is not a step.
    static func reversedStep(_ action: PolarWaveglassAction) -> PolarWaveglassAction? {
        switch action {
        case .step(let control, let direction, let tick):
            return .step(control: control, direction: -direction, tick: tick)
        default:
            return nil
        }
    }

    /// The controls a witness sends for its stored moves: `polar.<dial> [lens, direction]` for each stored move
    /// "lens<i>.<dial>" (research D6, as `CoreDriver.send(_:)` of the save tests).
    static func witnessMoves(_ entry: PolarCurriculumEntry) -> [WitnessMove] {
        var result: [WitnessMove] = []
        for move in entry.moves {
            result.append(WitnessMove(control: PolarSaveStates.control(move.variable),
                                      values: [Double(move.variable.lens), Double(move.direction)]))
        }
        return result
    }

    // MARK: Golden set (FR-004, SC-003)

    @Test func goldenSetHasTwentyOneFramesInOrder() throws {
        let frames: [GoldenFrame] = PolarGolden.frames
        let problems: [String] = GoldenFrameSet.problems(frames, levels: PolarGolden.levels,
                                                         tiers: PolarGolden.tiers,
                                                         heroLevel: PolarGolden.heroLevel, tick: 0,
                                                         size: Self.frameSize, catalogIDs: try Self.catalogIDs())
        #expect(problems.isEmpty, "\(problems)")
        var levels: [String] = []
        for number in Self.goldenLevels { levels.append(PolarSaveStates.id(number)) }
        #expect(PolarGolden.levels == levels)
        #expect(PolarGolden.tiers == Self.tierCount)
        #expect(PolarGolden.heroLevel == Self.heroLevel)
        #expect(PolarGolden.beat == 0 && PolarGolden.size == Self.frameSize)
        #expect(PolarGolden.heroKey == "hero" && GoldenFrameSet.heroKey == "hero")
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        if frames.count == 21 {
            var keys: [String] = []
            for level in levels {
                for tier in 0..<Self.tierCount { keys.append("\(level)-t\(tier)") }
            }
            keys.append("hero")
            var actual: [String] = []
            for frame in frames { actual.append(frame.key) }
            #expect(actual == keys, "\(actual)")
            #expect(frames[0].key == "pw-001-t0")
            #expect(frames[19].key == "pw-081-t3")
            #expect(frames[20].key == "hero" && frames[20].level == "pw-100" && frames[20].tier == 0)
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        let states: [PolarNamedState] = try await PolarSaveStates.states()
        #expect(states.count == PolarSaveStates.names.count)
        #expect(states.count == 14)
        #expect(PolarSaveRefusal.damaged.code == "r03-g09.save.damaged")
        for state in states {
            let data: Data = state.driver.core.save.encoded()
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(data, name: state.name,
                                                                              catalog: catalog,
                                                                              as: PolarWaveglassSave.self)
            #expect(problems.isEmpty, "\(problems)")
        }
    }

    @Test func theRefusedRestoreOfAFlippedSaveLeavesTheDigestUnchanged() async throws {
        let states: [PolarNamedState] = try await PolarSaveStates.states()
        #expect(states.count == 14)
        for state in states {
            let core: Core = state.driver.core
            let before: String = try PolarSaveStates.digest(core)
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
                    let refusal: PolarSaveRefusal? = error as? PolarSaveRefusal
                    #expect(refusal == .damaged, "\(state.name) byte \(position): \(error)")
                    #expect(refusal?.code == "r03-g09.save.damaged", "\(state.name) byte \(position): code")
                }
                #expect(refused, "\(state.name) byte \(position): the restore was refused")
            }
            #expect(try PolarSaveStates.digest(core) == before, "\(state.name): the digest is unchanged")
            #expect(try core.snapshotPayload() == data, "\(state.name): the save is unchanged")
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithTheLastStepReversedIsRefused() async throws {
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        let state: PolarNamedState = try await PolarSaveStates.state("solved")
        let save: PolarWaveglassSave = state.driver.core.save
        let entry: PolarCurriculumEntry = try PolarSaveStates.entry("pw-021")
        #expect(save.kept.count == 21 && save.kept.last?.level == "pw-021", "the solved save keeps pw-001 … pw-021")
        #expect(PolarSaveRefusal.badSolution("pw-021").code == "r03-g09.save.badSolution")
        let before: String = try PolarSaveStates.digest(state.driver.core)
        var altered: PolarKeptSolution? = nil
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: state.name, level: "pw-021", catalog: catalog,
            alter: { (solution: PolarKeptSolution) -> PolarKeptSolution? in
                let changed: PolarKeptSolution? = PuzzleSaveAlteration.alteringLast(solution,
                                                                                   using: Self.reversedStep)
                altered = changed
                return changed
            })
        #expect(problems.isEmpty, "\(problems)")
        let solution: PolarKeptSolution = try #require(altered)
        var expected: [PolarWaveglassAction] = PolarSaveStates.witnessActions(entry)
        let last: Int = entry.moves.count - 1
        if last >= 0, let reversed = Self.reversedStep(expected[last]) { expected[last] = reversed }
        #expect(solution.actions == expected, "\(solution.actions)")
        var reversedMoves: [PolarWaveglassPuzzle.Move] = entry.moves
        if last >= 0 {
            let move: PolarWaveglassPuzzle.Move = reversedMoves[last]
            reversedMoves[last] = PolarWaveglassPuzzle.Move(variable: move.variable, direction: -move.direction)
        }
        let ending: PolarSetting = try PolarSaveStates.setting(after: reversedMoves, on: entry.level)
        #expect(ending != entry.target, "the altered witness ends off the target (\(ending))")
        #expect(!PolarWaveglassGame.verifies(solution, level: entry.level), "the altered witness does not solve")
        #expect(try PolarSaveStates.digest(state.driver.core) == before, "the solved state's digest is unchanged")
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessSolvesItsLevelThroughTheCoreWithItsMovesSpentExact() async throws {
        let catalog: PolarCurriculum = try PolarSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: PolarCoreDriver = PolarCoreDriver(core: try await Core.prepare(seed: 0))
        let report: WitnessRunReport = try driver.witnessRun(
            catalog.entries,
            id: { (entry: PolarCurriculumEntry) -> String in entry.level.id },
            number: { (entry: PolarCurriculumEntry) -> Int in entry.index + 1 },
            moves: Self.witnessMoves,
            check: { (entry: PolarCurriculumEntry, core: Core) -> [String] in
                let id: String = entry.level.id
                let play: PolarPlayState = core.save.play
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
        #expect(Core.qualityTiers == WaveglassLookTable.standard.looks.count)
        #expect(Core.qualityTiers == PolarGolden.tiers)
    }

    @Test func tiersArePresentationOnly() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: PolarNamedState = try await PolarSaveStates.state("mid-pw-081")
        let cores: [(name: String, core: Core)] = [(name: "fresh", core: fresh),
                                                   (name: mid.name, core: mid.driver.core)]
        let problems: [String] = try TierChecks.problems(
            start: fresh, cores: cores,
            tier: { (core: Core) -> Int in core.qualityTier },
            digest: { (core: Core) throws -> String in try PolarSaveStates.digest(core) },
            save: { (core: Core) -> Data in core.save.encoded() })
        #expect(problems.isEmpty, "\(problems)")
    }
}
