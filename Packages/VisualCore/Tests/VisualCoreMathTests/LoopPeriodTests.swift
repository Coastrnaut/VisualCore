// LoopPeriodTests.swift — feature R03-G02-04 (owner ruling 2026-12-03): the minimal period of a closed sample loop.
import Testing
@testable import VisualCoreMath

@Test func loopPeriodFindsTheSmallestRepeat() {
    #expect(LoopPeriod.minimal([Int]()) == 0)
    #expect(LoopPeriod.minimal([7]) == 1)
    #expect(LoopPeriod.minimal([1, 2, 3, 4]) == 4)
    #expect(LoopPeriod.minimal([1, 2, 1, 2]) == 2)
    #expect(LoopPeriod.minimal([5, 5, 5, 5, 5, 5, 5, 5]) == 1)
    #expect(LoopPeriod.minimal([1, 2, 3, 1, 2, 3]) == 3)
    // A repeat that does not divide the count is not a period.
    #expect(LoopPeriod.minimal([1, 2, 1, 2, 1]) == 5)
}

@Test func loopPeriodOfAHarmonicLoopRunTwice() {
    // 512 samples of a loop that closes after 256 (every frequency even).
    var samples: [Int] = []
    for t in 0..<512 { samples.append((t * 6) % 512 + (t * 2) % 512 * 1_000) }
    #expect(LoopPeriod.minimal(samples) == 256)
}
