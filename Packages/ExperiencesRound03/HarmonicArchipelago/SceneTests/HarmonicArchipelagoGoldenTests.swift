// HarmonicArchipelagoGoldenTests — feature R03-G04-09 T-R03G0409-014 (agent I) (FR-R03G0409-001, 003, 004, 008;
// SC-R03G0409-001, 002, 003; clarification 1; data-model.md §Golden frames; contracts/regression.md). Written before
// the code it proves. Mirrors Harmonic Helix's golden tests on the shared regression pieces.
// - Golden set (FR-004, SC-003): `GoldenFrameSet.problems` of `ArchipelagoGolden.frames` is empty: 21 frames in
//   the fixed order ha-001, ha-021, ha-041, ha-061, ha-081 × tiers 0 … 3 (keys "ha-001-t0" … "ha-081-t3"), then the
//   hero frame (ha-100 at tier 0, key "hero"), unique keys, beat 0 (the shared `tick`), size 256, every level a
//   catalog level.
// - Save-byte alteration (FR-003): each of the 12 saved states of R03-G04-08 (`ArchipelagoSaveStates`) decodes
//   strictly as built; one flipped byte (bit 0 of the first byte, of the first key's opening quote and of the last
//   byte, each breaking the JSON; `RegressionFixtures.flipped`) is refused by `HarmonicArchipelagoSave.decode` as
//   `damaged` (`r03-g04.save.damaged`).
// - Kept-solution alteration (FR-003): in the "solved" save, ha-001's kept solution with its last tune reversed (+1
//   becomes −1, so the replay ends off the unique target) is refused by the strict decode as `badSolution("ha-001")`
//   (`r03-g04.save.badSolution`); the reconciling decode drops exactly that one solution and keeps the level solved.
// - Witnesses through the experience core (FR-001, SC-001): each of the 100 witnesses, sent as the player would
//   (`level.open`, one `island.tuneMode` / `island.tunePhase` per stored tune, `play.commit`) through the shared
//   `CoreDriver`, solves its level with exactly its `tuneCount` tunes spent and ends on its stored target
//   (`PROBE core-witness solved=<n>/100`).
// - Quality tiers (FR-008): `qualityTiers` is 4 and equals the look table's tier count and the golden set's;
//   `TierChecks.problems` is empty for tiers 0 … 3 (clamping, reset, and the digest and save bytes equal at every
//   tier, fresh and mid-level ha-023).
// Explicit types, plain loops; no clock, no random source.
// R03-G05-09 T-R03G0509-007 (agent J): on the shared lift M3 (`PuzzleSaveAlteration` and `CoreDriver.witnessRun` of
// VisualCoreTestSupport): the strict decode (`PuzzleSaveAlteration.refusal`) is theirs, the flipped-byte alteration
// `flippedByteProblems` (positions 0, the first key's quote and the last byte), the kept-solution alteration
// `keptProblems` with `alteringLast(_:using:)` of the reversed tune, and the witness run `witnessRun` (one
// `island.tuneMode` / `island.tunePhase` per stored tune); each returned problem is recorded here, the line
// `PROBE core-witness solved=<n>/100` is the report's `probe`, printed where it was.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreTestSupport
@testable import HarmonicArchipelagoCore
@testable import HarmonicArchipelagoScene

@Suite struct HarmonicArchipelagoGoldenTests {
    typealias Core = HarmonicArchipelagoExperienceCore

    /// The level numbers of the golden set, in order (clarification 1).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "ha-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// `action` with its tune direction reversed (`by` negated); nil for any action that is not a tune.
    static func reversed(_ action: HarmonicArchipelagoAction) -> HarmonicArchipelagoAction? {
        switch action {
        case .tuneMode(let island, let by, let tick): return .tuneMode(island: island, by: -by, tick: tick)
        case .tunePhase(let island, let by, let tick): return .tunePhase(island: island, by: -by, tick: tick)
        default: return nil
        }
    }

    /// The level ids of the bundled catalog.
    static func catalogIDs() throws -> Set<String> {
        var ids: Set<String> = []
        for entry in try ArchipelagoSaveStates.catalog().entries { ids.insert(entry.level.id) }
        return ids
    }

    // MARK: Golden set (FR-004, SC-003)

    @Test func goldenSetHasTwentyOneFramesInOrder() throws {
        let frames: [GoldenFrame] = ArchipelagoGolden.frames
        let problems: [String] = GoldenFrameSet.problems(frames, levels: ArchipelagoGolden.levels,
                                                         tiers: ArchipelagoGolden.tiers,
                                                         heroLevel: ArchipelagoGolden.heroLevel,
                                                         tick: 0, size: Self.frameSize,
                                                         catalogIDs: try Self.catalogIDs())
        #expect(problems.isEmpty, "\(problems)")
        var levels: [String] = []
        for number in Self.goldenLevels { levels.append(ArchipelagoSaveStates.id(number)) }
        #expect(ArchipelagoGolden.levels == levels)
        #expect(ArchipelagoGolden.tiers == Self.tierCount)
        #expect(ArchipelagoGolden.heroLevel == Self.heroLevel)
        #expect(ArchipelagoGolden.beat == 0 && ArchipelagoGolden.size == Self.frameSize)
        #expect(ArchipelagoGolden.heroKey == "hero" && GoldenFrameSet.heroKey == "hero")
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        if frames.count == 21 {
            #expect(frames[0].key == "ha-001-t0")
            #expect(frames[19].key == "ha-081-t3")
            #expect(frames[20].key == "hero" && frames[20].level == "ha-100" && frames[20].tier == 0)
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        let states: [ArchipelagoNamedState] = try await ArchipelagoSaveStates.states()
        #expect(states.count == ArchipelagoSaveStates.names.count)
        for state in states {
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(
                state.driver.core.save.encoded(), name: state.name, catalog: catalog, as: HarmonicArchipelagoSave.self)
            for problem in problems {
                Issue.record(Comment(rawValue: problem))
            }
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithReversedTuneIsRefused() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        let state: ArchipelagoNamedState = try await ArchipelagoSaveStates.state("solved")
        let save: HarmonicArchipelagoSave = state.driver.core.save
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: "solved", level: "ha-001", catalog: catalog,
            alter: { (solution: ArchipelagoKeptSolution) -> ArchipelagoKeptSolution? in
                PuzzleSaveAlteration.alteringLast(solution, using: Self.reversed)
            })
        for problem in problems {
            Issue.record(Comment(rawValue: problem))
        }
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessSolvesThroughTheCoreWithItsTunesSpentExact() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: ArchipelagoCoreDriver = ArchipelagoCoreDriver(core: try await Core.prepare(seed: 0))
        let report: WitnessRunReport = try driver.witnessRun(
            catalog.entries,
            id: { (entry: ArchipelagoCurriculumEntry) -> String in entry.level.id },
            number: { (entry: ArchipelagoCurriculumEntry) -> Int in entry.index + 1 },
            moves: { (entry: ArchipelagoCurriculumEntry) -> [WitnessMove] in
                var moves: [WitnessMove] = []
                for tune in entry.tunes {
                    moves.append(WitnessMove(control: tune.phase ? "island.tunePhase" : "island.tuneMode",
                                             values: [Double(tune.island), Double(tune.by)]))
                }
                return moves
            },
            check: { (entry: ArchipelagoCurriculumEntry, core: Core) -> [String] in
                let id: String = entry.level.id
                let play: HarmonicArchipelagoState = core.save.play
                var problems: [String] = []
                if entry.tunes.count != entry.tuneCount { problems.append("\(id): stored tunes") }
                if play.movesSpent != entry.tuneCount {
                    problems.append("\(id): \(play.movesSpent) tunes, stored \(entry.tuneCount)")
                }
                if play.settings != entry.target { problems.append("\(id) ended off its target") }
                return problems
            })
        print(report.probe)
        #expect(report.solved == 100)
        for problem in report.problems {
            Issue.record(Comment(rawValue: problem))
        }
    }

    // MARK: Quality tiers (FR-008)

    @Test func coreDeclaresFourTiers() {
        #expect(Core.qualityTiers == Self.tierCount)
        #expect(Core.qualityTiers == ArchipelagoLookTable.standard.tiers.count)
        #expect(Core.qualityTiers == ArchipelagoGolden.tiers)
    }

    @Test func tiersArePresentationOnly() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: ArchipelagoNamedState = try await ArchipelagoSaveStates.state("mid-ha-023")
        let cores: [(name: String, core: Core)] = [(name: "fresh", core: fresh),
                                                   (name: mid.name, core: mid.driver.core)]
        let problems: [String] = try TierChecks.problems(
            start: fresh, cores: cores,
            tier: { (core: Core) -> Int in core.qualityTier },
            digest: { (core: Core) throws -> String in try ArchipelagoSaveStates.digest(core) },
            save: { (core: Core) -> Data in core.save.encoded() })
        #expect(problems.isEmpty, "\(problems)")
    }
}
