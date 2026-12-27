// PuzzleMemoryCoreTests — feature R03-G16-09 T-R03G1609-005 (agent A) (FR-R03G1609-012; research D9; contract
// specs/r03-g16-09-unit-integration-simulator-and-shad/contracts/regression.md §7). Written before the code it proves.
// `PuzzleMemoryCore.open` over the test-only tally puzzle (`TallyPuzzle.swift`):
// - the right level at tier 2 of `TieredTallyCore` records nothing and gives a fresh core at tier 2;
// - another expected level records exactly "cycle <n>: opened <id>", and the core is still returned at its tier;
// - a `qualityTier` closure that reads another tier records exactly "cycle <n>: tier <t>"; a `TallyCore`, whose one
//   tier cannot be set, is reported the same way, and both faults come in order.
// `TieredTallyCore` is the tally game with four tiers and a stored tier (amended at analyze, A6): on `TallyCore` alone
// an `open` that forgets `setQualityTier` would pass at tier 0. The records are compared as whole lists.
// Explicit types; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

/// The tally game as a core with four quality tiers and a stored, clamped tier.
struct TieredTallyCore: PuzzleExperienceCore {
    typealias Game = TallyGame

    var session: PuzzleSession<TallyGame>
    /// The quality tier, 0 … 3.
    private(set) var qualityTier: Int = 0

    init(session: PuzzleSession<TallyGame>) {
        self.session = session
    }

    static var qualityTiers: Int { 4 }
    static var digestDomain: String { "tt-h09.tiered-tally.v1" }
    static var gameControls: [ExperienceControl] { TallyCore.gameControls }
    static var displayName: String { "Tiered tally" }
    static var firstLevelID: String { "tl-001" }

    static func playAction(_ control: String, _ values: [Int], tick: Int) -> TallyAction? {
        TallyCore.playAction(control, values, tick: tick)
    }

    mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }
}

@Suite @MainActor struct PuzzleMemoryCoreTests {
    /// The texts one `open` recorded, in order.
    final class Records {
        var texts: [String] = []
    }

    /// The tier `core` holds.
    static func stored(_ core: TieredTallyCore) -> Int {
        core.qualityTier
    }

    @Test func theWantedLevelAtItsTierRecordsNothing() async throws {
        let records: Records = Records()
        let core: TieredTallyCore = try await PuzzleMemoryCore.open(
            cycle: 3, tier: 2, seed: 0, levelID: "tl-001", qualityTier: Self.stored,
            record: { (text: String) -> Void in records.texts.append(text) })
        #expect(records.texts == [])
        #expect(core.qualityTier == 2, "the tier was set")
        #expect(core.levelID == "tl-001")
        let fresh: TieredTallyCore = try await TieredTallyCore.prepare(seed: 0)
        #expect(core.save == fresh.save, "the core is a freshly prepared one")
    }

    @Test func anotherLevelIsRecordedWithTheCycle() async throws {
        let records: Records = Records()
        let core: TieredTallyCore = try await PuzzleMemoryCore.open(
            cycle: 7, tier: 1, seed: 0, levelID: "tl-002", qualityTier: Self.stored,
            record: { (text: String) -> Void in records.texts.append(text) })
        #expect(records.texts == ["cycle 7: opened tl-001"])
        #expect(core.levelID == "tl-001" && core.qualityTier == 1, "the opened core is returned")
    }

    @Test func anotherTierIsRecordedWithTheCycle() async throws {
        let records: Records = Records()
        let core: TieredTallyCore = try await PuzzleMemoryCore.open(
            cycle: 12, tier: 3, seed: 0, levelID: "tl-001",
            qualityTier: { (core: TieredTallyCore) -> Int in core.qualityTier - 3 },
            record: { (text: String) -> Void in records.texts.append(text) })
        #expect(records.texts == ["cycle 12: tier 0"])
        #expect(core.qualityTier == 3)

        let single: Records = Records()
        let one: TallyCore = try await PuzzleMemoryCore.open(
            cycle: 2, tier: 1, seed: 0, levelID: "tl-003",
            qualityTier: { (core: TallyCore) -> Int in core.qualityTier },
            record: { (text: String) -> Void in single.texts.append(text) })
        #expect(single.texts == ["cycle 2: opened tl-001", "cycle 2: tier 0"], "level first, then tier")
        #expect(one.qualityTier == 0)
    }
}
