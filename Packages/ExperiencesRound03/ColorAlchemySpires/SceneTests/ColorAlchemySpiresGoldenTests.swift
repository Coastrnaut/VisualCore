// ColorAlchemySpiresGoldenTests — feature R03-G05-09 T-R03G0509-014 (agent B) (FR-R03G0509-001, 003, 004, 008;
// SC-R03G0509-001, 002, 003; clarification 1; research D2, D3, D7, D9 M3; data-model.md §Golden frames;
// contracts/regression.md). Written before the code it proves. Mirrors Harmonic Archipelago's golden tests, on the
// shared lifts (`PuzzleSaveAlteration`, `CoreDriver.witnessRun`, `GoldenFrameSet.problems`, `TierChecks.problems`).
// - Golden set (FR-004, SC-003): `GoldenFrameSet.problems` of `SpireGolden.frames` is empty: 21 frames in the fixed
//   order cas-001, cas-021, cas-041, cas-061, cas-081 × tiers 0 … 3 (keys "cas-001-t0" … "cas-081-t3"), then the
//   hero frame (cas-100 at tier 0, key "hero"), unique keys, beat 0 (the shared `tick`), size 256, every level a
//   catalog level.
// - Save-byte alteration (FR-003): each of the 12 saved states of R03-G05-08 (`SpireSaveStates`) decodes strictly as
//   built; bit 0 flipped at the first byte, at the first key's opening quote and at the last byte (each breaking the
//   JSON) is refused by `ColorAlchemySpiresSave.decode` as `damaged` (`r03-g05.save.damaged`;
//   `PuzzleSaveAlteration.flippedByteProblems`).
// - Kept-solution alteration (FR-003): in the "solved" save, cas-001's kept solution (the witness place 1 kind 0,
//   then the commit) with its last place turned to the other tray kind (kind 0 becomes 1, so the replay ends on
//   [[1],[1],[1],[0],[],[0]], off the level's only solving stacking) is refused by the strict decode as
//   `badSolution("cas-001")` (`r03-g05.save.badSolution`); the reconciling decode drops exactly that one solution and
//   keeps the level solved (`PuzzleSaveAlteration.keptProblems` with `alteringLast`).
// - Witnesses through the experience core (FR-001, SC-001): each of the 100 witnesses, sent as the player would
//   (`level.open n`, one `spire.place [cell, kind]` or `spire.lift [cell]` per stored move, `play.commit`) through the
//   shared `CoreDriver.witnessRun`, solves its level with exactly its `moveCount` moves spent and ends on its stored
//   target stacks (`PROBE core-witness solved=<n>/100`).
// - Quality tiers (FR-008): `qualityTiers` is 4 and equals the look table's tier count and the golden set's;
//   `TierChecks.problems` is empty for tiers 0 … 3 (clamping, reset, and the digest and save bytes equal at every
//   tier, fresh and mid-level cas-081).
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

@Suite struct ColorAlchemySpiresGoldenTests {
    typealias Core = ColorAlchemySpiresExperienceCore

    /// The level numbers of the golden set, in order (clarification 1).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "cas-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// The level ids of the bundled catalog.
    static func catalogIDs() throws -> Set<String> {
        var ids: Set<String> = []
        for entry in try SpireSaveStates.catalog().entries { ids.insert(entry.level.id) }
        return ids
    }

    /// `action` with its placed kind swapped between the two tray kinds (0 becomes 1, any other kind 0); nil for any
    /// action that is not a place.
    static func otherKind(_ action: ColorAlchemySpiresAction) -> ColorAlchemySpiresAction? {
        switch action {
        case .place(let cell, let kind, let tick): return .place(cell: cell, kind: kind == 0 ? 1 : 0, tick: tick)
        default: return nil
        }
    }

    /// The controls a witness sends for its stored moves: `spire.place [cell, kind]` or `spire.lift [cell]`.
    static func witnessMoves(_ entry: SpireCurriculumEntry) -> [WitnessMove] {
        var result: [WitnessMove] = []
        for move in entry.moves {
            switch move {
            case .place(let cell, let kind):
                result.append(WitnessMove(control: "spire.place", values: [Double(cell), Double(kind)]))
            case .lift(let cell):
                result.append(WitnessMove(control: "spire.lift", values: [Double(cell)]))
            }
        }
        return result
    }

    // MARK: Golden set (FR-004, SC-003)

    @Test func goldenSetHasTwentyOneFramesInOrder() throws {
        let frames: [GoldenFrame] = SpireGolden.frames
        let problems: [String] = GoldenFrameSet.problems(frames, levels: SpireGolden.levels, tiers: SpireGolden.tiers,
                                                         heroLevel: SpireGolden.heroLevel, tick: 0,
                                                         size: Self.frameSize, catalogIDs: try Self.catalogIDs())
        #expect(problems.isEmpty, "\(problems)")
        var levels: [String] = []
        for number in Self.goldenLevels { levels.append(SpireSaveStates.id(number)) }
        #expect(SpireGolden.levels == levels)
        #expect(SpireGolden.tiers == Self.tierCount)
        #expect(SpireGolden.heroLevel == Self.heroLevel)
        #expect(SpireGolden.beat == 0 && SpireGolden.size == Self.frameSize)
        #expect(SpireGolden.heroKey == "hero" && GoldenFrameSet.heroKey == "hero")
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        if frames.count == 21 {
            #expect(frames[0].key == "cas-001-t0")
            #expect(frames[19].key == "cas-081-t3")
            #expect(frames[20].key == "hero" && frames[20].level == "cas-100" && frames[20].tier == 0)
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        let states: [SpireNamedState] = try await SpireSaveStates.states()
        #expect(states.count == SpireSaveStates.names.count)
        #expect(SpireSaveRefusal.damaged.code == "r03-g05.save.damaged")
        for state in states {
            let data: Data = state.driver.core.save.encoded()
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(data, name: state.name,
                                                                              catalog: catalog,
                                                                              as: ColorAlchemySpiresSave.self)
            #expect(problems.isEmpty, "\(problems)")
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithTheOtherKindIsRefused() async throws {
        let catalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        let state: SpireNamedState = try await SpireSaveStates.state("solved")
        let save: ColorAlchemySpiresSave = state.driver.core.save
        let first: SpireCurriculumEntry = try SpireSaveStates.entry("cas-001")
        #expect(save.kept.count == 1 && save.kept.first?.level == "cas-001", "the solved save keeps cas-001 alone")
        #expect(first.solvingStackings == 1, "cas-001 has one solving stacking")
        #expect(SpireSaveRefusal.badSolution("cas-001").code == "r03-g05.save.badSolution")
        var altered: SpireKeptSolution? = nil
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: state.name, level: "cas-001", catalog: catalog,
            alter: { (solution: SpireKeptSolution) -> SpireKeptSolution? in
                let changed: SpireKeptSolution? = PuzzleSaveAlteration.alteringLast(solution, using: Self.otherKind)
                altered = changed
                return changed
            })
        #expect(problems.isEmpty, "\(problems)")
        let solution: SpireKeptSolution = try #require(altered)
        let expected: [ColorAlchemySpiresAction] = [.place(cell: 1, kind: 1, tick: 1), .commit(tick: 2)]
        #expect(solution.actions == expected, "\(solution.actions)")
        #expect(!ColorAlchemySpiresGame.verifies(solution, level: first.level), "the altered witness does not solve")
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessSolvesThroughTheCoreWithItsMovesSpentExact() async throws {
        let catalog: SpireCurriculum = try SpireSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await Core.prepare(seed: 0))
        let report: WitnessRunReport = try driver.witnessRun(
            catalog.entries,
            id: { (entry: SpireCurriculumEntry) -> String in entry.level.id },
            number: { (entry: SpireCurriculumEntry) -> Int in entry.index + 1 },
            moves: Self.witnessMoves,
            check: { (entry: SpireCurriculumEntry, core: Core) -> [String] in
                let id: String = entry.level.id
                let play: ColorAlchemySpiresState = core.save.play
                var problems: [String] = []
                if entry.moves.count != entry.moveCount { problems.append("\(id): stored moves") }
                if play.movesSpent != entry.moveCount {
                    problems.append("\(id): \(play.movesSpent) moves, stored \(entry.moveCount)")
                }
                if play.stacks != entry.target {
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
        #expect(Core.qualityTiers == SpireLookTable.standard.tiers.count)
        #expect(Core.qualityTiers == SpireGolden.tiers)
    }

    @Test func tiersArePresentationOnly() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: SpireNamedState = try await SpireSaveStates.state("mid-cas-081")
        let cores: [(name: String, core: Core)] = [(name: "fresh", core: fresh),
                                                   (name: mid.name, core: mid.driver.core)]
        let problems: [String] = try TierChecks.problems(
            start: fresh, cores: cores,
            tier: { (core: Core) -> Int in core.qualityTier },
            digest: { (core: Core) throws -> String in try SpireSaveStates.digest(core) },
            save: { (core: Core) -> Data in core.save.encoded() })
        #expect(problems.isEmpty, "\(problems)")
    }
}
