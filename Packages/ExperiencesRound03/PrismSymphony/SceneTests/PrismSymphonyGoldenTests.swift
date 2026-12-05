// PrismSymphonyGoldenTests — feature R03-G03-09 T-R03G0309-012 (agent G) (FR-R03G0309-001, 003, 004, 008;
// SC-R03G0309-001 … 003; clarification 1; amendments A2, A3; data-model.md §GoldenFrame). Written before the code it
// proves; the Prism twin of Ripple Clockwork's golden tests, over the shared `RegressionFixtures`.
// - Golden set (FR-004, SC-003): 21 frames in the fixed order ps-001, ps-021, ps-041, ps-061, ps-081 × tiers 0 … 3
//   (keys "ps-001-t0" … "ps-081-t3"), then the hero frame (ps-100 at tier 0, key `GoldenFrameSet.heroKey` "hero"),
//   unique keys, tick (beat) 0, size 256, every level a catalog level.
// - Save-byte alteration (FR-003): each of the 12 saved states of R03-G03-08 (`PrismSaveStates`) decodes strictly as
//   built; one flipped byte (`RegressionFixtures.flipped`: bit 0 of the first byte, of the first key's opening quote
//   found by `RegressionFixtures.firstQuote`, of the byte inside that key's string and of the last byte) is refused by
//   `PrismSymphonySave.decode` as `damaged` ("r03-g03.save.damaged").
// - Kept-solution alteration (FR-003): in the "mid-ps-023" save (ps-001 … ps-022 kept), ps-001's kept solution with
//   its last set moved to another index whose settings do not solve is refused by the strict decode as
//   `badSolution("ps-001")` ("r03-g03.save.badSolution"); the reconciling decode drops exactly that one solution.
// - Witnesses through the experience core (FR-001, SC-001; A2, A3): each of the 100 catalog witnesses, sent as the
//   player would (`level.open` entry index + 1, one `prism.set` per prism whose target differs from its start, in prism
//   order, then `play.commit`), solves its level with `playState.movesSpent == fewestSets`, ends on its target and
//   gives the `level-solved` outcome (`PROBE core-witness solved=<n>/100`). One run in catalog order: a level opens
//   only after the one before it is solved.
// - Quality tiers (FR-008): `qualityTiers` is 4 and equals the look table's tier count; a fresh core is at tier 0;
//   `setQualityTier(-1)` gives 0 and `(9)` gives 3; the digest and the save bytes are equal at tiers 0 … 3 (fresh and
//   mid-level ps-023); `reset()` keeps the tier.
// Explicit types, plain loops; no clock, no random source.
//
// R03-G04-09 T-R03G0409-008 (agent E) (research D9, lifts L4, L5): the golden-set shape is checked by the shared
// `GoldenFrameSet.problems` (the pinned count and keys stay plain expectations), and the tier clamp and the per-tier
// digest and save equality by the shared `TierChecks`.
//
// R03-G05-09 T-R03G0509-008 (agent K) (research D9, lift M3): the strict decode's refusal is the shared
// `PuzzleSaveAlteration.refusal`, the flipped-byte alteration `PuzzleSaveAlteration.flippedByteProblems` (with the
// byte inside the first key, `insideFirstKey: true`), the kept-solution alteration
// `PuzzleSaveAlteration.keptProblems` (the game's `altered(_:entry:)` recipe kept) and the witness run the shared
// `CoreDriver.witnessRun` (one `prism.set` per prism whose target differs from its start); the PROBE line is
// unchanged.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import PrismSymphonyCore
@testable import PrismSymphonyScene

@Suite struct PrismSymphonyGoldenTests {
    typealias Core = PrismSymphonyExperienceCore

    /// The level numbers of the golden set, in order (clarification 1).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "ps-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// The strict decode's refusal of `data`, or nil when it decodes.
    static func refusal(_ data: Data, catalog: PrismCurriculum) -> PrismSaveRefusal? {
        PuzzleSaveAlteration.refusal(data, catalog: catalog, as: PrismSymphonySave.self)
    }

    /// `solution` with its last set moved to another allowed index of the same prism whose final settings (the
    /// target with that prism changed) do not solve `entry`'s level; nil when no such set or index exists.
    static func altered(_ solution: PrismKeptSolution, entry: PrismCurriculumEntry) -> PrismKeptSolution? {
        var actions: [PrismSymphonyAction] = solution.actions
        var position: Int = actions.count - 1
        while position >= 0 {
            if case .set(let prism, let index, let tick) = actions[position] {
                let allowed: Int = entry.level.prisms[prism].allowed.count
                for candidate in 0..<allowed where candidate != index {
                    var indices: [Int] = entry.target.indices
                    indices[prism] = candidate
                    let judged: PrismJudgement = PrismSymphonyField.judge(entry.level, PrismSettings(indices: indices))
                    if !judged.isSolved {
                        actions[position] = .set(prism: prism, index: candidate, tick: tick)
                        return PrismKeptSolution(level: solution.level, actions: actions, moves: solution.moves)
                    }
                }
                return nil
            }
            position -= 1
        }
        return nil
    }

    // MARK: Golden set (FR-004, SC-003)

    /// The level ids of the golden set, in order.
    static var goldenLevelIDs: [String] {
        var ids: [String] = []
        for number in Self.goldenLevels { ids.append(PrismSaveStates.id(number)) }
        return ids
    }

    @Test func goldenSetHasTwentyOneFramesInOrder() {
        let frames: [GoldenFrame] = PrismGolden.frames
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        #expect(PrismGolden.heroLevel == Self.heroLevel)
        #expect(PrismGolden.beat == 0 && PrismGolden.size == Self.frameSize && PrismGolden.tiers == Self.tierCount)
        #expect(GoldenFrameSet.heroKey == "hero")
        #expect(frames.first?.key == "ps-001-t0")
        #expect(frames.count > 19 && frames[19].key == "ps-081-t3")
        #expect(PrismGolden.levels == ["ps-001", "ps-021", "ps-041", "ps-061", "ps-081"])
        #expect(Self.goldenLevelIDs == PrismGolden.levels)
        // The catalog part is proved by `goldenLevelsAreCatalogLevels`; here every drawn level counts as known.
        let known: Set<String> = Set(Self.goldenLevelIDs + [Self.heroLevel])
        let problems: [String] = GoldenFrameSet.problems(frames, levels: Self.goldenLevelIDs, tiers: Self.tierCount,
                                                         heroLevel: Self.heroLevel, tick: 0, size: Self.frameSize,
                                                         catalogIDs: known)
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test func goldenLevelsAreCatalogLevels() throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        var ids: Set<String> = []
        for entry in catalog.entries { ids.insert(entry.level.id) }
        let problems: [String] = GoldenFrameSet.problems(PrismGolden.frames, levels: Self.goldenLevelIDs,
                                                         tiers: Self.tierCount, heroLevel: Self.heroLevel, tick: 0,
                                                         size: Self.frameSize, catalogIDs: ids)
        #expect(problems.isEmpty, "\(problems)")
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let states: [PrismNamedState] = try await PrismSaveStates.states()
        #expect(states.count == PrismSaveStates.names.count)
        for state in states {
            // The first byte, the first key's opening quote, the first byte inside that key's string, the last byte.
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(
                state.driver.core.save.encoded(), name: state.name, catalog: catalog, as: PrismSymphonySave.self,
                insideFirstKey: true)
            for problem in problems {
                Issue.record(Comment(rawValue: problem))
            }
        }
        #expect(PrismSaveRefusal.damaged.code == "r03-g03.save.damaged")
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithChangedSetIsRefused() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let state: PrismNamedState = try await PrismSaveStates.state("mid-ps-023")
        let save: PrismSymphonySave = state.driver.core.save
        let entry: PrismCurriculumEntry = try PrismSaveStates.entry("ps-001")
        #expect(save.kept.count >= 2, "mid-ps-023 keeps ps-001 and more")
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: "mid-ps-023", level: "ps-001", catalog: catalog,
            alter: { (solution: PrismKeptSolution) -> PrismKeptSolution? in Self.altered(solution, entry: entry) })
        for problem in problems {
            Issue.record(Comment(rawValue: problem))
        }
        #expect(PrismSaveRefusal.badSolution("ps-001").code == "r03-g03.save.badSolution")
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessSolvesThroughTheCoreInExactlyItsFewestSets() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        let report: WitnessRunReport = try driver.witnessRun(
            catalog.entries, id: { (entry: PrismCurriculumEntry) -> String in entry.level.id },
            number: { (entry: PrismCurriculumEntry) -> Int in entry.index + 1 },
            moves: { (entry: PrismCurriculumEntry) -> [WitnessMove] in Self.witnessMoves(entry) },
            solvedOutcome: Core.solvedCode,
            check: { (entry: PrismCurriculumEntry, core: Core) -> [String] in Self.witnessProblems(entry, core: core) })
        print(report.probe)
        #expect(report.solved == 100)
        for problem in report.problems {
            Issue.record(Comment(rawValue: problem))
        }
    }

    /// The witness of `entry` as the player sends it: one `prism.set` per prism whose target differs from its start,
    /// in prism order.
    static func witnessMoves(_ entry: PrismCurriculumEntry) -> [WitnessMove] {
        let start: [Int] = entry.level.startSettings.indices
        let target: [Int] = entry.target.indices
        var moves: [WitnessMove] = []
        for prism in 0..<target.count where target[prism] != start[prism] {
            moves.append(WitnessMove(control: "prism.set", values: [Double(prism), Double(target[prism])]))
        }
        return moves
    }

    /// The game's checks of one witness after its commit: the id follows the index (A2), the witness holds exactly
    /// the fewest sets, and the play is solved in them on its target.
    static func witnessProblems(_ entry: PrismCurriculumEntry, core: Core) -> [String] {
        var problems: [String] = []
        let id: String = entry.level.id
        if id != PrismSaveStates.id(entry.index + 1) { problems.append("\(id): index \(entry.index) (A2)") }
        let sets: Int = witnessMoves(entry).count
        if sets != entry.fewestSets {
            problems.append("\(id): \(sets) differing prisms, fewest sets \(entry.fewestSets)")
        }
        let play: PrismSymphonyState = core.playState
        if play.status != .solved { problems.append("\(id): status \(play.status)") }
        if play.movesSpent != entry.fewestSets {
            problems.append("\(id): \(play.movesSpent) sets spent, fewest \(entry.fewestSets)")
        }
        if play.settings != entry.target { problems.append("\(id) ended off its target") }
        return problems
    }

    // MARK: Quality tiers (FR-008)

    @Test func coreDeclaresFourTiers() {
        #expect(Core.qualityTiers == Self.tierCount)
        #expect(Core.qualityTiers == PrismLookTable.standard.tiers.count)
        #expect(PrismGolden.tiers == Core.qualityTiers)
    }

    @Test func tierIsClamped() async throws {
        let core: Core = try await Core.prepare(seed: 0)
        #expect(Core.qualityTiers - 1 == 3)
        let problems: [String] = TierChecks.clampProblems(core, tier: { (core: Core) -> Int in core.qualityTier })
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test func digestAndSaveAreEqualAtEveryTier() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: PrismNamedState = try await PrismSaveStates.state("mid-ps-023")
        var cores: [(name: String, core: Core)] = []
        for base in [fresh, mid.driver.core] { cores.append((name: base.save.level, core: base)) }
        let problems: [String] = try TierChecks.equalityProblems(
            cores: cores, tier: { (core: Core) -> Int in core.qualityTier },
            digest: { (core: Core) throws -> String in try PrismSaveStates.digest(core) },
            save: { (core: Core) -> Data in core.save.encoded() })
        #expect(problems.isEmpty, "\(problems)")
    }
}
