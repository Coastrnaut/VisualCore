// ColorVaultsGoldenTests — feature R03-G16-09 T-R03G1609-015, 016, 022 (agent D) (FR-R03G1609-003, 004, 008;
// SC-R03G1609-002, 003; data-model.md §3, §4; contracts/regression.md §2). Written before the code it proves.
// - Save alterations (rows 8 and 9), through the shared `PuzzleSaveAlteration` on the state `solved` (cv-001 … cv-021
//   kept): bit 0 of the byte after the first quote is refused `r03-g16.save.damaged`, by the strict decode and by
//   `ColorVaultsExperienceCore.restore` of the same bytes (A5); cv-021's kept solution with its last turn reversed is
//   refused `r03-g16.save.badSolution`. The shared body flips three other bytes too; that repeats the save suite and
//   is accepted.
// - Golden set: `GoldenFrameSet.problems` is empty for the 21 solved frames; the frame `start` has its own values; the
//   22 keys are different and stand in the order of data-model.md §4.
// - Tiers: the core has as many tiers as there are looks, 4; the shared `TierChecks` finds no tier in digest or save
//   of the state `mid-cv-081`; the witness of cv-001 played at tiers 0 … 3 gives one digest and one save.
// The states are those of `ColorVaultsSaveStates`. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import ColorVaultsCore
@testable import ColorVaultsScene

@Suite struct ColorVaultsGoldenTests {
    typealias Core = ColorVaultsExperienceCore
    typealias States = ColorVaultsSaveStates

    /// The number of quality tiers.
    static let tierCount: Int = 4

    // MARK: Helpers

    /// `action` with its turn's direction reversed; nil for any other action.
    static func reversedTurn(_ action: ColorVaultsAction) -> ColorVaultsAction? {
        guard case .turn(let gate, let direction, let tick) = action else { return nil }
        return .turn(gate: gate, direction: -direction, tick: tick)
    }

    /// The refusal of `Core.restore` of `payload`, or nil when it restores; another error is rethrown.
    static func restoreRefusal(_ payload: Data) throws -> VaultSaveRefusal? {
        do {
            _ = try Core.restore(payload: payload, seed: 0)
            return nil
        } catch {
            guard let refusal = error as? VaultSaveRefusal else { throw error }
            return refusal
        }
    }

    // MARK: Save alterations (US1; FR-R03G1609-003)

    /// Row 8.
    @Test func aFlippedByteInsideTheFirstKeyIsRefusedAsDamaged() async throws {
        let state: ColorVaultsNamedState = try await States.state("solved")
        let data: Data = try state.driver.core.snapshotPayload()
        #expect(try Self.restoreRefusal(data) == nil, "the save restores as built")
        let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(
            data, name: state.name, catalog: try States.catalog(), as: ColorVaultsSave.self, insideFirstKey: true)
        #expect(problems == [])
        let quote: Int = try #require(RegressionFixtures.firstQuote(data))
        let damaged: Data = RegressionFixtures.flipped(data, at: quote + 1)
        try #require(damaged != data)
        let refusal: VaultSaveRefusal? = try Self.restoreRefusal(damaged)
        #expect(refusal == .damaged)
        #expect(refusal?.code == "r03-g16.save.damaged")
    }

    /// Row 9.
    @Test func aKeptSolutionWithItsLastTurnReversedIsRefused() async throws {
        let state: ColorVaultsNamedState = try await States.state("solved")
        let save: ColorVaultsSave = state.driver.core.save
        try #require(save.kept.count == 21 && save.kept.last?.level == "cv-021", "cv-001 … cv-021 are kept")
        var altered: VaultKeptSolution? = nil
        let problems: [String] = PuzzleSaveAlteration.keptProblems(
            save, saveName: state.name, level: "cv-021", catalog: try States.catalog(),
            alter: { (solution: VaultKeptSolution) -> VaultKeptSolution? in
                altered = PuzzleSaveAlteration.alteringLast(solution, using: Self.reversedTurn)
                return altered
            })
        #expect(problems == [])
        #expect(VaultSaveRefusal.badSolution("cv-021").code == "r03-g16.save.badSolution")
        let turns: [DialTurn] = try States.turns(gate: 1, -1, count: 4) + (try States.turns(gate: 1, 1, count: 1))
        #expect(altered == States.solution("cv-021", turns), "the fifth turn alone is reversed")
    }

    // MARK: The golden set (US2; FR-R03G1609-004)

    @Test func theFramesAreTheGoldenSetInOrder() throws {
        var ids: Set<String> = []
        for entry in try States.catalog().entries { ids.insert(entry.level.id) }
        let levels: [String] = ["cv-001", "cv-021", "cv-041", "cv-061", "cv-081"]
        let problems: [String] = GoldenFrameSet.problems(ColorVaultsGolden.solvedFrames, levels: levels,
                                                         tiers: Self.tierCount, heroLevel: "cv-100", tick: 0,
                                                         size: 256, catalogIDs: ids)
        #expect(problems == [])
        #expect(ColorVaultsGolden.levels == levels && ColorVaultsGolden.tiers == Self.tierCount)
        #expect(ColorVaultsGolden.heroKey == "hero" && ColorVaultsGolden.heroLevel == "cv-100")
        #expect(ColorVaultsGolden.beat == 0 && ColorVaultsGolden.size == 256)
        #expect(ColorVaultsGolden.startKey == "start" && ColorVaultsGolden.startLevel == "cv-081")
        #expect(ColorVaultsGolden.startSize == 1_024)
        let start: GoldenFrame = GoldenFrame(key: "start", level: "cv-081", tier: 0, tick: 0, size: 1_024)
        #expect(ColorVaultsGolden.startFrame == start)
        #expect(ColorVaultsGolden.frames == ColorVaultsGolden.solvedFrames + [start])
        var wanted: [String] = []
        for level in levels {
            for tier in 0..<Self.tierCount { wanted.append("\(level)-t\(tier)") }
        }
        wanted += ["hero", "start"]
        var keys: [String] = []
        for frame in ColorVaultsGolden.frames { keys.append(frame.key) }
        #expect(keys == wanted)
        #expect(keys.count == 22 && Set(keys).count == 22)
    }

    // MARK: Tiers (US3; FR-R03G1609-008)

    @Test func theCoreHasOneTierPerLook() {
        #expect(Core.qualityTiers == Self.tierCount)
        #expect(VaultLookTable.standard.looks.count == Self.tierCount)
        #expect(ColorVaultsGolden.tiers == Self.tierCount)
    }

    @Test func noTierIsInTheDigestOrTheSave() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: ColorVaultsNamedState = try await States.state("mid-cv-081")
        let cores: [(name: String, core: Core)] = [(name: mid.name, core: mid.driver.core)]
        let problems: [String] = try TierChecks.problems(
            start: fresh, cores: cores,
            tier: { (core: Core) -> Int in core.qualityTier },
            digest: { (core: Core) throws -> String in try ColorVaultsExperienceCoreTests.digest(core) },
            save: { (core: Core) throws -> Data in try core.snapshotPayload() })
        #expect(problems == [])
    }

    @Test func aWitnessPlayedAtEveryTierGivesOneDigestAndOneSave() async throws {
        var digests: [String] = []
        var saves: [Data] = []
        for tier in 0..<Self.tierCount {
            var core: Core = try await Core.prepare(seed: 0)
            core.setQualityTier(tier)
            var driver: States.Driver = States.Driver(core: core)
            try States.playWitness(1, count: nil, on: &driver)
            try driver.must("play.commit")
            #expect(driver.core.qualityTier == tier, "tier \(tier) is kept through the play")
            #expect(driver.core.save.play.outcome == .solved, "tier \(tier): cv-001 is solved")
            digests.append(try ColorVaultsExperienceCoreTests.digest(driver.core))
            saves.append(try driver.core.snapshotPayload())
        }
        for tier in 1..<Self.tierCount {
            #expect(digests[tier] == digests[0], "tier \(tier): digest")
            #expect(saves[tier] == saves[0], "tier \(tier): save")
        }
    }
}
