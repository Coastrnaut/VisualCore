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
        do throws(PrismSaveRefusal) {
            _ = try PrismSymphonySave.decode(data, catalog: catalog)
            return nil
        } catch {
            return error
        }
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

    @Test func goldenSetHasTwentyOneFramesInOrder() {
        let frames: [GoldenFrame] = PrismGolden.frames
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        #expect(PrismGolden.heroLevel == Self.heroLevel)
        #expect(PrismGolden.beat == 0 && PrismGolden.size == Self.frameSize && PrismGolden.tiers == Self.tierCount)
        var expectedKeys: [String] = []
        var expectedLevels: [String] = []
        var expectedTiers: [Int] = []
        for number in Self.goldenLevels {
            let level: String = PrismSaveStates.id(number)
            for tier in 0..<Self.tierCount {
                expectedKeys.append(level + "-t" + String(tier))
                expectedLevels.append(level)
                expectedTiers.append(tier)
            }
        }
        expectedKeys.append(GoldenFrameSet.heroKey)
        expectedLevels.append(Self.heroLevel)
        expectedTiers.append(0)
        #expect(GoldenFrameSet.heroKey == "hero")
        #expect(expectedKeys.first == "ps-001-t0")
        #expect(expectedKeys[19] == "ps-081-t3")
        #expect(PrismGolden.levels == ["ps-001", "ps-021", "ps-041", "ps-061", "ps-081"])
        var keys: [String] = []
        var levels: [String] = []
        var tiers: [Int] = []
        for frame in frames {
            keys.append(frame.key)
            levels.append(frame.level)
            tiers.append(frame.tier)
            #expect(frame.tick == 0, "\(frame.key): tick")
            #expect(frame.size == Self.frameSize, "\(frame.key): size")
            #expect((0..<Self.tierCount).contains(frame.tier), "\(frame.key): tier")
        }
        #expect(keys == expectedKeys)
        #expect(levels == expectedLevels)
        #expect(tiers == expectedTiers)
        #expect(Set(keys).count == keys.count, "unique keys")
        #expect(frames.last?.key == GoldenFrameSet.heroKey, "the hero frame is last")
    }

    @Test func goldenLevelsAreCatalogLevels() throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        var ids: Set<String> = []
        for entry in catalog.entries { ids.insert(entry.level.id) }
        for frame in PrismGolden.frames {
            #expect(ids.contains(frame.level), "\(frame.key): \(frame.level) is a catalog level")
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let states: [PrismNamedState] = try await PrismSaveStates.states()
        #expect(states.count == PrismSaveStates.names.count)
        for state in states {
            let data: Data = state.driver.core.save.encoded()
            #expect(data.count > 2, "\(state.name): a save")
            #expect(Self.refusal(data, catalog: catalog) == nil, "\(state.name): decodes as built")
            guard let quote = RegressionFixtures.firstQuote(data), quote + 1 < data.count else {
                Issue.record("\(state.name): no key in the save")
                continue
            }
            // The first byte, the first key's opening quote, the first byte inside that key's string, the last byte.
            let positions: [Int] = [0, quote, quote + 1, data.count - 1]
            for position in positions {
                let damaged: Data = RegressionFixtures.flipped(data, at: position)
                #expect(damaged != data)
                let refused: PrismSaveRefusal? = Self.refusal(damaged, catalog: catalog)
                #expect(refused == .damaged, "\(state.name) byte \(position): \(String(describing: refused))")
                #expect(refused?.code == "r03-g03.save.damaged", "\(state.name) byte \(position): code")
            }
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithChangedSetIsRefused() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let state: PrismNamedState = try await PrismSaveStates.state("mid-ps-023")
        let save: PrismSymphonySave = state.driver.core.save
        let entry: PrismCurriculumEntry = try PrismSaveStates.entry("ps-001")
        #expect(save.kept.count >= 2, "mid-ps-023 keeps ps-001 and more")
        var kept: [PrismKeptSolution] = []
        var changed: Bool = false
        for solution in save.kept {
            guard solution.level == "ps-001" else {
                kept.append(solution)
                continue
            }
            if let replacement = Self.altered(solution, entry: entry) {
                kept.append(replacement)
                changed = true
            } else {
                kept.append(solution)
            }
        }
        #expect(changed, "ps-001's kept solution has a set that can be moved off a solve")
        #expect(Self.refusal(save.encoded(), catalog: catalog) == nil, "the mid-ps-023 save decodes as built")
        let altered: PrismSymphonySave = PrismSymphonySave(level: save.level, play: save.play, aided: save.aided,
                                                           progress: save.progress, kept: kept,
                                                           settings: save.settings)
        let data: Data = altered.encoded()
        let refused: PrismSaveRefusal? = Self.refusal(data, catalog: catalog)
        #expect(refused == .badSolution("ps-001"), "\(String(describing: refused))")
        #expect(refused?.code == "r03-g03.save.badSolution")
        let reconciled: (save: PrismSymphonySave, dropped: Int) =
            try PrismSymphonySave.decodeReconciling(data, catalog: catalog)
        #expect(reconciled.dropped == 1)
        #expect(reconciled.save.kept.count == save.kept.count - 1)
        var expected: [String] = []
        for solution in save.kept where solution.level != "ps-001" { expected.append(solution.level) }
        var survivors: [String] = []
        for solution in reconciled.save.kept { survivors.append(solution.level) }
        #expect(survivors == expected, "only ps-001's solution is dropped")
        #expect(reconciled.save.progress.solved.contains("ps-001"), "the level stays solved")
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessSolvesThroughTheCoreInExactlyItsFewestSets() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await Core.prepare(seed: 0))
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            #expect(id == PrismSaveStates.id(entry.index + 1), "\(id): index \(entry.index) (A2)")
            try driver.must("level.open", [Double(entry.index + 1)])
            let start: [Int] = entry.level.startSettings.indices
            let target: [Int] = entry.target.indices
            var refused: String? = nil
            var sets: Int = 0
            for prism in 0..<target.count where refused == nil && target[prism] != start[prism] {
                let result: ActionResult = driver.act("prism.set", [Double(prism), Double(target[prism])])
                if result != .accepted { refused = result.code }
                sets += 1
            }
            #expect(refused == nil, "\(id): a witness set was refused (\(refused ?? ""))")
            #expect(sets == entry.fewestSets, "\(id): \(sets) differing prisms, fewest sets \(entry.fewestSets)")
            try driver.must("play.commit")
            let play: PrismSymphonyState = driver.core.playState
            #expect(driver.core.outcome?.code == Core.solvedCode, "\(id) ended \(play.status)")
            #expect(play.status == .solved, "\(id): status \(play.status)")
            #expect(play.movesSpent == entry.fewestSets,
                    "\(id): \(play.movesSpent) sets spent, fewest \(entry.fewestSets)")
            #expect(play.settings == entry.target, "\(id) ended off its target")
            if play.status == .solved && play.movesSpent == entry.fewestSets { solved += 1 }
        }
        print("PROBE core-witness solved=\(solved)/100")
        #expect(solved == 100)
    }

    // MARK: Quality tiers (FR-008)

    @Test func coreDeclaresFourTiers() {
        #expect(Core.qualityTiers == Self.tierCount)
        #expect(Core.qualityTiers == PrismLookTable.standard.tiers.count)
        #expect(PrismGolden.tiers == Core.qualityTiers)
    }

    @Test func tierIsClamped() async throws {
        var core: Core = try await Core.prepare(seed: 0)
        #expect(core.qualityTier == 0)
        core.setQualityTier(-1)
        #expect(core.qualityTier == 0)
        core.setQualityTier(9)
        #expect(core.qualityTier == 3)
        core.setQualityTier(2)
        #expect(core.qualityTier == 2)
        core.reset()
        #expect(core.qualityTier == 2, "reset keeps the tier")
    }

    @Test func digestAndSaveAreEqualAtEveryTier() async throws {
        let fresh: Core = try await Core.prepare(seed: 0)
        let mid: PrismNamedState = try await PrismSaveStates.state("mid-ps-023")
        let cores: [Core] = [fresh, mid.driver.core]
        for base in cores {
            let digest: String = try PrismSaveStates.digest(base)
            let bytes: Data = base.save.encoded()
            for tier in 0..<Core.qualityTiers {
                var core: Core = base
                core.setQualityTier(tier)
                #expect(core.qualityTier == tier)
                #expect(try PrismSaveStates.digest(core) == digest, "\(base.save.level) tier \(tier): digest")
                #expect(core.save.encoded() == bytes, "\(base.save.level) tier \(tier): save")
            }
        }
    }
}
