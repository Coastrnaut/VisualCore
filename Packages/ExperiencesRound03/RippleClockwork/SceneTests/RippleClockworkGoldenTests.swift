// RippleClockworkGoldenTests — feature R03-G02-09 T-R03G0209-011 (agent G) (FR-R03G0209-001, 003, 004, 008;
// SC-R03G0209-001 … 003; clarification 1; data-model.md §GoldenFrame; contracts/regression.md). Written before the
// code it proves; the Ripple twin of Harmonic Helix's golden tests.
// - Save-byte alteration: each of the 12 saved states of R03-G02-08 (`ClockSaveStates`) decodes strictly as built;
//   one flipped byte (bit 0 of the first byte, of the first key's opening quote and of the last byte, each breaking
//   the JSON) is refused by `RippleClockworkSave.decode` as `damaged` ("r03-g02.save.damaged").
// - Kept-solution alteration: in the "kept-five" save, rc-001's kept solution with its last turn or set of the
//   contrast dial moved by the contrast's delta (a turn whose amount would become 0 becomes a whole turn, a no-op
//   that still costs its move) ends on the contrast setting, which does not solve: the strict decode refuses it as
//   `badSolution("rc-001")` ("r03-g02.save.badSolution"); the reconciling decode drops exactly that one solution.
// - Quality tiers (FR-008): `qualityTiers` is 4 and equals the look table's tier count; a fresh core is at tier 0;
//   `setQualityTier(-1)` gives 0 and `(9)` gives 3; the digest and the save bytes are equal at every tier (fresh and
//   mid-level rc-081); `reset()` keeps the tier.
// - Golden set (FR-004, SC-003): 21 frames in the fixed order rc-001, rc-021, rc-041, rc-061, rc-081 × tiers 0 … 3
//   (keys "rc-001-t0" … "rc-081-t3"), then the hero frame (rc-100 at tier 0, key `GoldenFrameSet.heroKey` "hero"),
//   unique keys, tick 0, size 256, every level a catalog level.
// - Witnesses through the experience core (FR-001, SC-001): each of the 100 witnesses, sent as the player would
//   (`level.open`, one `dial.turn` per dial move or `selector.shift` per selector move, `play.commit`), solves its
//   level with exactly its recorded moves and ends on its target (`PROBE core-witness solved=<n>/100`). One run in
//   catalog order: a level opens only after the one before it is solved, so bands cannot start cold.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
@testable import RippleClockworkCore
@testable import RippleClockworkScene

@Suite struct RippleClockworkGoldenTests {
    typealias Core = RippleClockworkExperienceCore

    /// The level numbers of the golden set, in order (clarification 1).
    static let goldenLevels: [Int] = [1, 21, 41, 61, 81]
    /// The quality tier count of the game.
    static let tierCount: Int = 4
    /// The hero frame's level.
    static let heroLevel: String = "rc-100"
    /// The edge of every golden frame in pixels.
    static let frameSize: Int = 256

    // MARK: Helpers

    /// The strict decode's refusal of `data`, or nil when it decodes.
    static func refusal(_ data: Data, catalog: ClockCurriculum) -> ClockSaveRefusal? {
        do throws(ClockSaveRefusal) {
            _ = try RippleClockworkSave.decode(data, catalog: catalog)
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

    /// `action` with its step (set) or amount (turn) moved by `delta` on dial `dial` (a set wraps within `steps`; a
    /// turn whose amount would become 0 becomes a whole turn of `steps`, a no-op that keeps its move); nil for any
    /// other action or another dial.
    static func moved(_ action: RippleClockworkAction, dial: Int, delta: Int, steps: Int) -> RippleClockworkAction? {
        switch action {
        case .set(let index, let step, let tick) where index == dial:
            return .set(dial: index, step: ((step + delta) % steps + steps) % steps, tick: tick)
        case .turn(let index, let by, let tick) where index == dial:
            let amount: Int = by + delta
            return .turn(dial: index, by: amount == 0 ? steps : amount, tick: tick)
        default:
            return nil
        }
    }

    // MARK: Save-byte alteration (FR-003)

    @Test func flippedSaveByteIsRefusedAsDamaged() async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        let states: [ClockNamedState] = try await ClockSaveStates.states()
        #expect(states.count == ClockSaveStates.names.count)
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
                let refused: ClockSaveRefusal? = Self.refusal(damaged, catalog: catalog)
                #expect(refused == .damaged, "\(state.name) byte \(position): \(String(describing: refused))")
                #expect(refused?.code == "r03-g02.save.damaged", "\(state.name) byte \(position): code")
            }
        }
    }

    // MARK: Kept-solution alteration (FR-003)

    @Test func keptSolutionWithChangedTurnIsRefused() async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        let state: ClockNamedState = try await ClockSaveStates.state("kept-five")
        let save: RippleClockworkSave = state.driver.core.save
        let entry: ClockCurriculumEntry = try ClockSaveStates.entry("rc-001")
        let contrast: ClockContrast = try #require(entry.contrast, "rc-001 has a contrast move")
        let dial: Int = contrast.move.control
        try #require(dial < entry.level.dials.count, "rc-001's contrast move is on a dial")
        let steps: Int = entry.level.dials[dial].steps
        var kept: [ClockKeptSolution] = []
        var changed: Bool = false
        for solution in save.kept {
            guard solution.level == "rc-001" else {
                kept.append(solution)
                continue
            }
            var actions: [RippleClockworkAction] = solution.actions
            var index: Int = actions.count - 1
            while index >= 0 && !changed {
                if let replacement = Self.moved(actions[index], dial: dial, delta: contrast.move.delta,
                                                steps: steps) {
                    actions[index] = replacement
                    changed = true
                }
                index -= 1
            }
            kept.append(ClockKeptSolution(level: solution.level, actions: actions, moves: solution.moves))
        }
        #expect(changed, "rc-001's kept solution has a turn or set on dial \(dial)")
        #expect(Self.refusal(save.encoded(), catalog: catalog) == nil, "the kept-five save decodes as built")
        let altered: RippleClockworkSave = RippleClockworkSave(level: save.level, play: save.play, aided: save.aided,
                                                               progress: save.progress, kept: kept,
                                                               settings: save.settings)
        let data: Data = altered.encoded()
        let refused: ClockSaveRefusal? = Self.refusal(data, catalog: catalog)
        #expect(refused == .badSolution("rc-001"), "\(String(describing: refused))")
        #expect(refused?.code == "r03-g02.save.badSolution")
        let reconciled: (save: RippleClockworkSave, dropped: Int) =
            try RippleClockworkSave.decodeReconciling(data, catalog: catalog)
        #expect(reconciled.dropped == 1)
        #expect(reconciled.save.kept.count == save.kept.count - 1)
        var survivors: [String] = []
        for solution in reconciled.save.kept { survivors.append(solution.level) }
        #expect(survivors == ["rc-002", "rc-003", "rc-004", "rc-005"], "only rc-001's solution is dropped")
    }

    // MARK: Quality tiers (FR-008)

    @Test func coreDeclaresFourTiers() {
        #expect(Core.qualityTiers == Self.tierCount)
        #expect(Core.qualityTiers == ClockLookTable.standard.tiers.count)
        #expect(ClockGolden.tiers == Core.qualityTiers)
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
        let mid: ClockNamedState = try await ClockSaveStates.state("mid-rc-081")
        let cores: [Core] = [fresh, mid.driver.core]
        for base in cores {
            let digest: String = try ClockSaveStates.digest(base)
            let bytes: Data = base.save.encoded()
            for tier in 0..<Core.qualityTiers {
                var core: Core = base
                core.setQualityTier(tier)
                #expect(core.qualityTier == tier)
                #expect(try ClockSaveStates.digest(core) == digest, "\(base.save.level) tier \(tier): digest")
                #expect(core.save.encoded() == bytes, "\(base.save.level) tier \(tier): save")
            }
        }
    }

    // MARK: Golden set (FR-004, SC-003)

    @Test func goldenSetHasTwentyOneFramesInOrder() {
        let frames: [GoldenFrame] = ClockGolden.frames
        #expect(frames.count == Self.goldenLevels.count * Self.tierCount + 1)
        #expect(frames.count == 21)
        #expect(ClockGolden.heroLevel == Self.heroLevel)
        #expect(ClockGolden.tick == 0 && ClockGolden.size == Self.frameSize && ClockGolden.tiers == Self.tierCount)
        var expectedKeys: [String] = []
        var expectedLevels: [String] = []
        var expectedTiers: [Int] = []
        for number in Self.goldenLevels {
            let level: String = ClockSaveStates.id(number)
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
        #expect(expectedKeys.first == "rc-001-t0")
        #expect(expectedKeys[19] == "rc-081-t3")
        #expect(ClockGolden.levels == ["rc-001", "rc-021", "rc-041", "rc-061", "rc-081"])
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
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        var ids: Set<String> = []
        for entry in catalog.entries { ids.insert(entry.level.id) }
        for frame in ClockGolden.frames {
            #expect(ids.contains(frame.level), "\(frame.key): \(frame.level) is a catalog level")
        }
    }

    // MARK: Witnesses through the experience core (FR-001, SC-001)

    @Test func everyWitnessSolvesThroughTheCoreInExactlyItsMoves() async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        #expect(catalog.entries.count == 100)
        var driver: ClockCoreDriver = ClockCoreDriver(core: try await Core.prepare(seed: 0))
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            try driver.must("level.open", [Double(entry.index + 1)])
            let dials: Int = entry.level.dials.count
            var refused: String? = nil
            for move in entry.moves where refused == nil {
                let result: ActionResult
                if move.control < dials {
                    result = driver.act("dial.turn", [Double(move.control), Double(move.delta)])
                } else {
                    result = driver.act("selector.shift", [Double(move.control - dials), Double(move.delta)])
                }
                if result != .accepted { refused = result.code }
            }
            #expect(refused == nil, "\(id): a witness move was refused (\(refused ?? ""))")
            try driver.must("play.commit")
            let play: RippleClockworkState = driver.core.save.play
            #expect(driver.core.outcome?.code == Core.solvedCode, "\(id) ended \(play.status)")
            #expect(play.status == .solved, "\(id): status \(play.status)")
            #expect(play.movesSpent == entry.moveCount, "\(id): \(play.movesSpent) moves, recorded \(entry.moveCount)")
            #expect(play.movesSpent == entry.moves.count, "\(id): one move per witness entry")
            #expect(play.settings == entry.target, "\(id) ended off its target")
            if play.status == .solved && play.movesSpent == entry.moves.count { solved += 1 }
        }
        print("PROBE core-witness solved=\(solved)/100")
        #expect(solved == 100)
    }
}
