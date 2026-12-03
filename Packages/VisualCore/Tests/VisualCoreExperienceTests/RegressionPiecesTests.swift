// RegressionPiecesTests — feature R03-G02-09 T-R03G0209-003 (agent A) (FR-R03G0209-003, 004, 012): the shared named
// regression failure (text and ordering) and the golden frame set (Harmonic Helix's inputs give Helix's 21 keys in
// Helix's order; an empty level list gives only the hero).
import Testing
import VisualCoreExperience

@Suite struct RegressionFailureTests {
    @Test func theTextNamesLevelAndPart() {
        #expect(RegressionFailure(level: "hh-037", part: "budget").text == "level hh-037 budget")
        #expect(RegressionFailure(level: "catalog", part: "digest").text == "level catalog digest")
        #expect(RegressionFailure(level: "rc-100", part: "witness").text == "level rc-100 witness")
    }

    @Test func failuresSortByLevelThenPart() {
        let unsorted: [RegressionFailure] = [
            RegressionFailure(level: "rc-002", part: "budget"),
            RegressionFailure(level: "hh-010", part: "witness"),
            RegressionFailure(level: "rc-001", part: "witness"),
            RegressionFailure(level: "catalog", part: "digest"),
            RegressionFailure(level: "hh-010", part: "fewest"),
            RegressionFailure(level: "rc-001", part: "budget"),
            RegressionFailure(level: "hh-010", part: "target"),
            RegressionFailure(level: "hh-010", part: "budget")
        ]
        var sorted: [RegressionFailure] = unsorted
        sorted.sort()
        var texts: [String] = []
        for failure in sorted { texts.append(failure.text) }
        let expected: [String] = [
            "level catalog digest",
            "level hh-010 budget", "level hh-010 fewest", "level hh-010 target", "level hh-010 witness",
            "level rc-001 budget", "level rc-001 witness",
            "level rc-002 budget"
        ]
        #expect(texts == expected)
    }

    @Test func catalogSortsBeforeEveryLevelId() {
        let catalog: RegressionFailure = RegressionFailure(level: "catalog", part: "digest")
        #expect(catalog < RegressionFailure(level: "hh-001", part: "budget"))
        #expect(catalog < RegressionFailure(level: "rc-001", part: "budget"))
        #expect(!(RegressionFailure(level: "hh-001", part: "budget") < catalog))
    }

    @Test func equalityAndStrictOrderOnEqualValues() {
        let one: RegressionFailure = RegressionFailure(level: "rc-005", part: "fewest")
        let same: RegressionFailure = RegressionFailure(level: "rc-005", part: "fewest")
        #expect(one == same)
        #expect(!(one < same))
        #expect(one != RegressionFailure(level: "rc-005", part: "target"))
        #expect(one.level == "rc-005")
        #expect(one.part == "fewest")
    }
}

@Suite struct GoldenFrameSetTests {
    static let helixLevels: [String] = ["hh-001", "hh-021", "hh-041", "hh-061", "hh-081"]

    @Test func helixInputsGiveHelixKeysInOrder() {
        let frames: [GoldenFrame] = GoldenFrameSet.frames(levels: Self.helixLevels, tiers: 4, heroLevel: "hh-100",
                                                          tick: 0, size: 256)
        var expectedKeys: [String] = []
        for level in Self.helixLevels {
            for tier in 0..<4 { expectedKeys.append(level + "-t" + String(tier)) }
        }
        expectedKeys.append("hero")
        var keys: [String] = []
        for frame in frames { keys.append(frame.key) }
        #expect(frames.count == 21)
        #expect(keys == expectedKeys)
        #expect(keys.first == "hh-001-t0")
        #expect(keys[19] == "hh-081-t3")
        #expect(keys.last == "hero")
    }

    @Test func helixFramesCarryLevelTierTickAndSize() {
        let frames: [GoldenFrame] = GoldenFrameSet.frames(levels: Self.helixLevels, tiers: 4, heroLevel: "hh-100",
                                                          tick: 0, size: 256)
        #expect(frames.count == 21)
        for index in 0..<20 {
            let frame: GoldenFrame = frames[index]
            #expect(frame.level == Self.helixLevels[index / 4])
            #expect(frame.tier == index % 4)
            #expect(frame.tick == 0)
            #expect(frame.size == 256)
        }
        #expect(frames[9] == GoldenFrame(key: "hh-041-t1", level: "hh-041", tier: 1, tick: 0, size: 256))
        #expect(frames[20] == GoldenFrame(key: "hero", level: "hh-100", tier: 0, tick: 0, size: 256))
    }

    @Test func tickAndSizeArePassedThrough() {
        let frames: [GoldenFrame] = GoldenFrameSet.frames(levels: ["rc-001"], tiers: 2, heroLevel: "rc-100",
                                                          tick: 7, size: 64)
        let expected: [GoldenFrame] = [
            GoldenFrame(key: "rc-001-t0", level: "rc-001", tier: 0, tick: 7, size: 64),
            GoldenFrame(key: "rc-001-t1", level: "rc-001", tier: 1, tick: 7, size: 64),
            GoldenFrame(key: "hero", level: "rc-100", tier: 0, tick: 7, size: 64)
        ]
        #expect(frames == expected)
    }

    @Test func anEmptyLevelListGivesOnlyTheHero() {
        let frames: [GoldenFrame] = GoldenFrameSet.frames(levels: [], tiers: 4, heroLevel: "hh-100", tick: 0,
                                                          size: 256)
        #expect(frames == [GoldenFrame(key: "hero", level: "hh-100", tier: 0, tick: 0, size: 256)])
    }

    @Test func keysJoinLevelAndTier() {
        #expect(GoldenFrameSet.heroKey == "hero")
        #expect(GoldenFrameSet.key(level: "hh-041", tier: 2) == "hh-041-t2")
        #expect(GoldenFrameSet.key(level: "rc-001", tier: 0) == "rc-001-t0")
        #expect(GoldenFrameSet.key(level: "rc-081", tier: 3) == "rc-081-t3")
    }
}
