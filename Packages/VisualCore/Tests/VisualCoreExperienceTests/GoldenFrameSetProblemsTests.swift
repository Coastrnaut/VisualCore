// GoldenFrameSetProblemsTests — feature R03-G04-09 T-R03G0409-003 (agent A) (research D9, lift L4): the shared
// golden-set shape check `GoldenFrameSet.problems(_:levels:tiers:heroLevel:tick:size:catalogIDs:)` that replaces
// Prism Symphony's, Ripple Clockwork's and Harmonic Helix's inline golden-set tests (P 82-131, R 186-235, H 177-223).
// A correct 21-frame set (five levels at four tiers, then the hero) with every level in the catalog gives no problem;
// each defect those tests caught is named: a wrong count (a missing or an extra frame), a wrong key or order, a
// repeated key, the hero not last, a wrong level, tier, tick or size, and a level outside the catalog. Explicit types,
// plain loops; no clock, no random source.
import Testing
import VisualCoreExperience

@Suite struct GoldenFrameSetProblemsTests {
    /// The golden levels of a Ripple-shaped set.
    private static let levels: [String] = ["rc-001", "rc-021", "rc-041", "rc-061", "rc-081"]
    /// The hero level.
    private static let hero: String = "rc-100"
    /// The frame size in pixels.
    private static let size: Int = 512

    /// The catalog ids rc-001 … rc-100.
    private static func catalog() -> Set<String> {
        var ids: Set<String> = []
        for number in 1...100 {
            let digits: String = String(number)
            let padded: String = String(repeating: "0", count: 3 - digits.count) + digits
            ids.insert("rc-" + padded)
        }
        return ids
    }

    /// The correct set.
    private static func correct() -> [GoldenFrame] {
        GoldenFrameSet.frames(levels: levels, tiers: 4, heroLevel: hero, tick: 0, size: size)
    }

    /// The problems of `frames` against the Ripple-shaped values and `catalogIDs` (the full catalog by default).
    private static func problems(_ frames: [GoldenFrame], catalogIDs: Set<String> = catalog()) -> [String] {
        GoldenFrameSet.problems(frames, levels: levels, tiers: 4, heroLevel: hero, tick: 0, size: size,
                                catalogIDs: catalogIDs)
    }

    /// `frame` with the given fields replaced.
    private static func changed(_ frame: GoldenFrame, key: String? = nil, level: String? = nil, tier: Int? = nil,
                                tick: Int? = nil, size: Int? = nil) -> GoldenFrame {
        GoldenFrame(key: key ?? frame.key, level: level ?? frame.level, tier: tier ?? frame.tier,
                    tick: tick ?? frame.tick, size: size ?? frame.size)
    }

    @Test func aCorrectSetHasNoProblem() {
        let frames: [GoldenFrame] = Self.correct()
        #expect(frames.count == 21)
        #expect(Self.problems(frames).isEmpty)
        // The Helix shape (hh ids, the spin as the tick) and an empty level list (only the hero) pass as well.
        let helix: [GoldenFrame] = GoldenFrameSet.frames(levels: ["hh-001", "hh-041"], tiers: 4, heroLevel: "hh-100",
                                                         tick: 0, size: 256)
        #expect(GoldenFrameSet.problems(helix, levels: ["hh-001", "hh-041"], tiers: 4, heroLevel: "hh-100", tick: 0,
                                        size: 256, catalogIDs: ["hh-001", "hh-041", "hh-100"]).isEmpty)
        let heroOnly: [GoldenFrame] = GoldenFrameSet.frames(levels: [], tiers: 4, heroLevel: "rc-100", tick: 0,
                                                            size: 512)
        #expect(GoldenFrameSet.problems(heroOnly, levels: [], tiers: 4, heroLevel: "rc-100", tick: 0, size: 512,
                                        catalogIDs: ["rc-100"]).isEmpty)
    }

    @Test func aMissingHeroIsCountedAndNamed() {
        var frames: [GoldenFrame] = Self.correct()
        frames.removeLast()
        #expect(Self.problems(frames) == ["count 20, expected 21", "frame 20: missing hero", "hero: not last"])
        #expect(Self.problems([]).first == "count 0, expected 21")
        #expect(Self.problems([]).contains("hero: not last"))
    }

    @Test func anExtraFrameIsNamed() {
        var frames: [GoldenFrame] = Self.correct()
        frames.append(GoldenFrame(key: "rc-090-t0", level: "rc-090", tier: 0, tick: 0, size: Self.size))
        #expect(Self.problems(frames) == ["count 22, expected 21", "frame 21 rc-090-t0: extra", "hero: not last"])
    }

    @Test func aWrongOrderNamesEachKeyAndTier() {
        var frames: [GoldenFrame] = Self.correct()
        frames.swapAt(0, 1)
        #expect(Self.problems(frames) == [
            "frame 0: key rc-001-t1, expected rc-001-t0",
            "frame 0 rc-001-t1: tier 1, expected 0",
            "frame 1: key rc-001-t0, expected rc-001-t1",
            "frame 1 rc-001-t0: tier 0, expected 1"
        ])
    }

    @Test func aRepeatedKeyIsNamed() {
        var frames: [GoldenFrame] = Self.correct()
        frames[1] = Self.changed(frames[1], key: "rc-001-t0")
        #expect(Self.problems(frames) == ["frame 1: key rc-001-t0, expected rc-001-t1", "key rc-001-t0: repeated"])
    }

    @Test func aHeroNotLastIsNamed() {
        var frames: [GoldenFrame] = Self.correct()
        let heroFrame: GoldenFrame = frames.removeLast()
        frames.insert(heroFrame, at: 0)
        let found: [String] = Self.problems(frames)
        #expect(found.contains("hero: not last"))
        #expect(found.contains("frame 0: key hero, expected rc-001-t0"))
        #expect(found.contains("frame 20: key rc-081-t3, expected hero"))
        #expect(!found.contains { (line: String) -> Bool in line.hasPrefix("count") })
    }

    @Test func aWrongLevelTierTickOrSizeIsNamed() {
        var frames: [GoldenFrame] = Self.correct()
        frames[4] = Self.changed(frames[4], level: "rc-022")
        frames[3] = Self.changed(frames[3], tier: 4)
        frames[7] = Self.changed(frames[7], tick: 1)
        frames[20] = Self.changed(frames[20], size: 256)
        #expect(Self.problems(frames) == [
            "frame 3 rc-001-t3: tier 4, expected 3",
            "frame 4 rc-021-t0: level rc-022, expected rc-021",
            "frame 7 rc-021-t3: tick 1, expected 0",
            "frame 20 hero: size 256, expected 512"
        ])
        var both: [GoldenFrame] = Self.correct()
        both[0] = Self.changed(both[0], tick: 2, size: 128)
        #expect(Self.problems(both) == [
            "frame 0 rc-001-t0: tick 2, expected 0", "frame 0 rc-001-t0: size 128, expected 512"
        ])
    }

    @Test func aLevelOutsideTheCatalogIsNamed() {
        var catalog: Set<String> = Self.catalog()
        catalog.remove("rc-041")
        catalog.remove("rc-100")
        #expect(Self.problems(Self.correct(), catalogIDs: catalog) == [
            "level rc-041: not in the catalog", "level rc-100: not in the catalog"
        ])
        // A drawn level outside the catalog is named once, after the frame line, in frame order.
        var frames: [GoldenFrame] = Self.correct()
        frames[0] = Self.changed(frames[0], level: "rc-200")
        frames[1] = Self.changed(frames[1], level: "rc-200")
        #expect(Self.problems(frames) == [
            "frame 0 rc-001-t0: level rc-200, expected rc-001",
            "frame 1 rc-001-t1: level rc-200, expected rc-001",
            "level rc-200: not in the catalog"
        ])
    }

    @Test func problemsAreDeterministic() {
        var frames: [GoldenFrame] = Self.correct()
        frames.swapAt(2, 9)
        frames.removeLast()
        let first: [String] = Self.problems(frames)
        let second: [String] = Self.problems(frames)
        #expect(first == second)
        #expect(!first.isEmpty)
    }
}
