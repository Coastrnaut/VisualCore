// HarmonicHelixGoldenTests — feature R03-G01-09 T-R03G0109-006 (agent B) (FR-R03G0109-003, 004, 008;
// SC-R03G0109-002, 003; counterexample 3; clarifications 1, 4; data-model.md §HelixGoldenFrame;
// contracts/regression.md). Written before the code it proves.
// - Save-byte alteration: each of the 12 saved states of R03-G01-08 (`HelixSaveStates`) decodes strictly as built;
//   one flipped byte (bit 0 of the first byte, of the first key's opening quote and of the last byte, each breaking the
//   JSON) is refused by `HelixSave.decode` as `damaged`.
// - Kept-solution alteration: in the "kept-five" save, hh-001's kept solution with its last turn or set on the
//   contrast dial moved by the contrast's delta is refused by the strict decode as `badSolution("hh-001")` (the play
//   then ends on the catalog's contrast setting, which does not solve, or the changed turn is refused); the
//   reconciling decode drops exactly that one solution.
// - Quality tiers (FR-008, counterexample 3): `qualityTiers` is 4 and equals the look table's tier count; a fresh core
//   is at tier 0; `setQualityTier(-1)` gives 0 and `(9)` gives 3; the digest and the save bytes are equal at every
//   tier (fresh and mid-level hh-023); `reset()` keeps the tier.
// - Golden set (FR-004, SC-003): 21 frames in the fixed order hh-001, hh-021, hh-041, hh-061, hh-081 × tiers
//   0 … 3 (keys "hh-001-t0" … "hh-081-t3"), then the hero frame (hh-100 at tier 0, key `HelixGolden.heroKey`
//   "hero"), unique keys, spin 0, size 256, every level a catalog level.
// - Witnesses through the experience core (T-R03G0109-022; FR-001, SC-001): each of the 100 witnesses, sent as the
//   player would (`level.open`, one `dial.turn` per witness turn, `play.commit`), solves its level with exactly its
//   recorded moves and ends on its target (`PROBE core-witness solved=<n>/100`).
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
@testable import HarmonicHelixCore
@testable import HarmonicHelixScene

@Suite struct HarmonicHelixGoldenTests {
    typealias Core = HarmonicHelixExperienceCore

    /// The level numbers of the golden set, in order (clarification 1).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "hh-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// The strict decode's refusal of `data`, or nil when it decodes.
    static func refusal(_ data: Data, catalog: HelixCurriculum) -> HelixSaveRefusal? {
        do throws(HelixSaveRefusal) {
            _ = try HelixSave.decode(data, catalog: catalog)
            return nil
        } catch {
            return error
        }
    }

    /// `data` with bit 0 of the byte at `index` flipped.
    static func flipped(_ data: Data, at index: Int) -> Data {
        var bytes: [UInt8] = Array(data)
        bytes[index] ^= 0x01
        return Data(bytes)
    }

    /// The index of the first `"` in `data` (the first key's opening quote), or nil.
    static func firstQuote(_ data: Data) -> Int? {
        let bytes: [UInt8] = Array(data)
        for index in 0..<bytes.count where bytes[index] == 0x22 { return index }
        return nil
    }

    /// `action` with its step (set) or amount (turn) moved by `delta` (a set wraps within `steps`); nil for any other
    /// action or another dial.
    static func moved(_ action: HarmonicHelixAction, dial: Int, delta: Int, steps: Int) -> HarmonicHelixAction? {
        switch action {
        case .set(let index, let step, let tick) where index == dial:
            return .set(dial: index, step: ((step + delta) % steps + steps) % steps, tick: tick)
        case .turn(let index, let by, let tick) where index == dial:
            return .turn(dial: index, by: by + delta, tick: tick)
        default:
            return nil
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        let states: [HelixNamedState] = try await HelixSaveStates.states()
        #expect(states.count == HelixSaveStates.names.count)
        for state in states {
            let data: Data = state.driver.core.save.encoded()
            #expect(data.count > 2, "\(state.name): a save")
            #expect(Self.refusal(data, catalog: catalog) == nil, "\(state.name): decodes as built")
            guard let quote = Self.firstQuote(data) else {
                Issue.record("\(state.name): no key in the save")
                continue
            }
            let positions: [Int] = [0, quote, data.count - 1]
            for position in positions {
                let damaged: Data = Self.flipped(data, at: position)
                #expect(damaged != data)
                let refused: HelixSaveRefusal? = Self.refusal(damaged, catalog: catalog)
                #expect(refused == .damaged, "\(state.name) byte \(position): \(String(describing: refused))")
            }
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithChangedTurnIsRefused() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        let state: HelixNamedState = try await HelixSaveStates.state("kept-five")
        let save: HelixSave = state.driver.core.save
        let entry: HelixCurriculumEntry = try HelixSaveStates.entry("hh-001")
        guard let contrast = entry.contrast else {
            Issue.record("hh-001 has no contrast turn")
            return
        }
        let dial: Int = contrast.move.dial
        let steps: Int = entry.level.dials[dial].steps
        var kept: [HelixKeptSolution] = []
        var changed: Bool = false
        for solution in save.kept {
            guard solution.level == "hh-001" else {
                kept.append(solution)
                continue
            }
            var actions: [HarmonicHelixAction] = solution.actions
            var index: Int = actions.count - 1
            while index >= 0 && !changed {
                if let replacement = Self.moved(actions[index], dial: dial, delta: contrast.move.delta,
                                                steps: steps) {
                    actions[index] = replacement
                    changed = true
                }
                index -= 1
            }
            kept.append(HelixKeptSolution(level: solution.level, actions: actions, moves: solution.moves))
        }
        #expect(changed, "hh-001's kept solution has a turn or set on dial \(dial)")
        #expect(Self.refusal(save.encoded(), catalog: catalog) == nil, "the kept-five save decodes as built")
        let altered: HelixSave = HelixSave(level: save.level, play: save.play, progress: save.progress, kept: kept,
                                           settings: save.settings)
        let data: Data = altered.encoded()
        let refused: HelixSaveRefusal? = Self.refusal(data, catalog: catalog)
        #expect(refused == .badSolution("hh-001"), "\(String(describing: refused))")
        let reconciled: (save: HelixSave, dropped: Int) = try HelixSave.decodeReconciling(data, catalog: catalog)
        #expect(reconciled.dropped == 1)
        #expect(reconciled.save.kept.count == save.kept.count - 1)
    }

    // MARK: Quality tiers (FR-008, counterexample 3)

    @Test func coreDeclaresFourTiers() {
        #expect(Core.qualityTiers == Self.tierCount)
        #expect(Core.qualityTiers == HelixLookTable.standard.tiers.count)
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
        let mid: HelixNamedState = try await HelixSaveStates.state("mid-hh-023")
        let cores: [Core] = [fresh, mid.driver.core]
        for base in cores {
            let digest: String = try HelixSaveStates.digest(base)
            let bytes: Data = base.save.encoded()
            for tier in 0..<Core.qualityTiers {
                var core: Core = base
                core.setQualityTier(tier)
                #expect(core.qualityTier == tier)
                #expect(try HelixSaveStates.digest(core) == digest, "\(base.levelID) tier \(tier): digest")
                #expect(core.save.encoded() == bytes, "\(base.levelID) tier \(tier): save")
            }
        }
    }

    // MARK: Golden set (FR-004, SC-003)

    @Test func goldenSetHasTwentyOneFramesInOrder() {
        let frames: [HelixGoldenFrame] = HelixGolden.frames
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        var expectedKeys: [String] = []
        var expectedLevels: [String] = []
        var expectedTiers: [Int] = []
        for number in Self.goldenLevels {
            let level: String = HelixSaveStates.id(number)
            for tier in 0..<Self.tierCount {
                expectedKeys.append(level + "-t" + String(tier))
                expectedLevels.append(level)
                expectedTiers.append(tier)
            }
        }
        expectedKeys.append(HelixGolden.heroKey)
        expectedLevels.append(Self.heroLevel)
        expectedTiers.append(0)
        #expect(HelixGolden.heroKey == "hero")
        #expect(expectedKeys.first == "hh-001-t0")
        #expect(expectedKeys[19] == "hh-081-t3")
        var keys: [String] = []
        var levels: [String] = []
        var tiers: [Int] = []
        for frame in frames {
            keys.append(frame.key)
            levels.append(frame.level)
            tiers.append(frame.tier)
            #expect(frame.spin == 0, "\(frame.key): spin")
            #expect(frame.size == Self.frameSize, "\(frame.key): size")
            #expect((0..<Self.tierCount).contains(frame.tier), "\(frame.key): tier")
        }
        #expect(keys == expectedKeys)
        #expect(levels == expectedLevels)
        #expect(tiers == expectedTiers)
        #expect(Set(keys).count == keys.count, "unique keys")
        #expect(frames.last?.key == HelixGolden.heroKey, "the hero frame is last")
    }

    @Test func goldenLevelsAreCatalogLevels() throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        var ids: Set<String> = []
        for entry in catalog.entries { ids.insert(entry.level.id) }
        for frame in HelixGolden.frames {
            #expect(ids.contains(frame.level), "\(frame.key): \(frame.level) is a catalog level")
        }
    }

    // MARK: - T-R03G0109-022: witnesses through the experience core

    @Test func everyWitnessSolvesThroughTheCoreInExactlyItsMoves() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        var driver: HelixCoreDriver = HelixCoreDriver(core: try await Core.prepare(seed: 0))
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            try driver.must("level.open", [Double(entry.index + 1)])
            var refused: String? = nil
            for turn in entry.turns where refused == nil {
                let result: ActionResult = driver.act("dial.turn", [Double(turn.dial), Double(turn.delta)])
                if result != .accepted { refused = result.code }
            }
            #expect(refused == nil, "\(id): a witness turn was refused (\(refused ?? ""))")
            try driver.must("play.commit")
            let play: HarmonicHelixState = driver.core.save.play
            #expect(driver.core.outcome?.code == "level-solved", "\(id) ended \(play.status)")
            #expect(play.movesSpent == entry.moves, "\(id): \(play.movesSpent) moves, recorded \(entry.moves)")
            #expect(play.steps == entry.target, "\(id) ended off its target")
            if driver.core.outcome?.code == "level-solved" && play.movesSpent == entry.moves { solved += 1 }
        }
        print("PROBE core-witness solved=\(solved)/100")
        #expect(solved == 100)
    }
}
