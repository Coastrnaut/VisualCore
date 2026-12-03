// FrameTimeGovernorTests — feature R03-G02-05 T-R03G0205-002 (FR-R03G0205-008; SC-R03G0205-006; data-model.md
// §FrameTimeGovernor). Six synthetic traces from budget 1/60 s with 4 levels, the level-count extremes and the
// refusals. Frame numbers count every step call from 1. A slow frame is 0.02 s (> 1/60), a fast frame 0.005 s
// (< 0.7/60 ≈ 0.01167) and a normal frame 0.014 s (in between). Because a change resets the runs and the frame count
// together and downAfter (30) ≥ cooldown (30), the first possible change is a step down at frame 30 and the first
// possible step up at frame 120.
import Testing
@testable import VisualCoreDiagnostics

private let slow: Double = 0.02
private let fast: Double = 0.005
private let normal: Double = 0.014

/// One level change of a trace: the 1-based frame number and the level after it.
private struct Change: Equatable {
    let frame: Int
    let level: Int
}

/// Feeds `deltas` to `governor` and returns every level change with its frame number.
private func changes(_ governor: inout FrameTimeGovernor, _ deltas: [Double]) -> [Change] {
    var out: [Change] = []
    var previous: Int = governor.level
    for (index, delta) in deltas.enumerated() {
        let level: Int = governor.step(delta: delta)
        #expect(level == governor.level)
        #expect(level >= 0 && level < governor.levelCount)
        if level != previous { out.append(Change(frame: index + 1, level: level)) }
        previous = level
    }
    return out
}

/// The error thrown by `body` as a `FrameTimeGovernorError`, or nil when it throws nothing or another type.
private func refusal(_ body: () throws -> Void) -> FrameTimeGovernorError? {
    do {
        try body()
        return nil
    } catch {
        return error as? FrameTimeGovernorError
    }
}

@Test func constantsMatchDataModel() {
    #expect(FrameTimeGovernor.downAfter == 30)
    #expect(FrameTimeGovernor.upAfter == 120)
    #expect(FrameTimeGovernor.cooldown == 30)
    #expect(FrameTimeGovernor.fastFraction == 0.7)
}

@Test func defaultsAndInitialCounters() throws {
    let governor: FrameTimeGovernor = try FrameTimeGovernor(level: 0)
    #expect(governor.levelCount == 4)
    #expect(governor.budget == 1.0 / 60.0)
    #expect(governor.level == 0)
    #expect(governor.slowRun == 0 && governor.fastRun == 0 && governor.sinceChange == 0)
}

/// Trace 1 (slow): 35 × 0.02 s from level 0 → one step down at frame 30; frames 31…35 rebuild a slow run of 5.
@Test func slowTraceStepsDownOnceAtFrame30() throws {
    var governor: FrameTimeGovernor = try FrameTimeGovernor(level: 0)
    var before: FrameTimeGovernor = governor
    for _ in 0..<29 { before.step(delta: slow) }
    #expect(before.level == 0 && before.slowRun == 29 && before.sinceChange == 29)
    let found: [Change] = changes(&governor, [Double](repeating: slow, count: 35))
    #expect(found == [Change(frame: 30, level: 1)])
    #expect(governor.slowRun == 5 && governor.fastRun == 0 && governor.sinceChange == 5)
}

/// Trace 2 (fast): 150 × 0.005 s from level 2 → one step up at frame 120; frames 121…150 rebuild a fast run of 30.
@Test func fastTraceStepsUpOnceAtFrame120() throws {
    var governor: FrameTimeGovernor = try FrameTimeGovernor(level: 2)
    let found: [Change] = changes(&governor, [Double](repeating: fast, count: 150))
    #expect(found == [Change(frame: 120, level: 1)])
    #expect(governor.fastRun == 30 && governor.slowRun == 0 && governor.sinceChange == 30)
}

/// Trace 3 (recovery): 40 slow then 130 fast from level 0 → down at frame 30; the fast run starts at frame 41 and
/// reaches 120 at frame 160 (sinceChange 130 ≥ 30) → up at frame 160.
@Test func recoveryTraceStepsDownThenUp() throws {
    var governor: FrameTimeGovernor = try FrameTimeGovernor(level: 0)
    let trace: [Double] = [Double](repeating: slow, count: 40) + [Double](repeating: fast, count: 130)
    let found: [Change] = changes(&governor, trace)
    #expect(found == [Change(frame: 30, level: 1), Change(frame: 160, level: 0)])
    #expect(governor.level == 0 && governor.fastRun == 10 && governor.sinceChange == 10)
}

/// Trace 4 (alternating): 0.02 / 0.005 for 300 frames → no run exceeds 1, no change.
@Test func alternatingTraceNeverChanges() throws {
    for start in 0..<4 {
        var governor: FrameTimeGovernor = try FrameTimeGovernor(level: start)
        var trace: [Double] = []
        for frame in 0..<300 { trace.append(frame % 2 == 0 ? slow : fast) }
        #expect(changes(&governor, trace) == [])
        #expect(governor.level == start)
        #expect(governor.slowRun <= 1 && governor.fastRun <= 1 && governor.sinceChange == 300)
    }
}

/// Trace 5 (spikes): normal frames with NaN, ±infinity, −1 and one 1 s frame among them → no change; the ignored
/// deltas leave every counter as it was and the 1 s frame is a slow run of one that the next frame ends.
@Test func spikeTraceNeverChanges() throws {
    var governor: FrameTimeGovernor = try FrameTimeGovernor(level: 1)
    var trace: [Double] = [Double](repeating: normal, count: 200)
    trace[10] = .nan
    trace[20] = -1
    trace[30] = .infinity
    trace[40] = -.infinity
    trace[100] = 1
    #expect(changes(&governor, trace) == [])
    #expect(governor.level == 1)
    #expect(governor.sinceChange == 196 && governor.slowRun == 0 && governor.fastRun == 0)

    var ignored: FrameTimeGovernor = try FrameTimeGovernor(level: 2)
    let start: FrameTimeGovernor = ignored
    for delta in [Double.nan, -1, -0.000_001, .infinity, -.infinity] {
        #expect(ignored.step(delta: delta) == 2)
    }
    #expect(ignored == start)

    var spike: FrameTimeGovernor = try FrameTimeGovernor(level: 0)
    spike.step(delta: 1)
    #expect(spike.slowRun == 1 && spike.sinceChange == 1)
    spike.step(delta: normal)
    #expect(spike.slowRun == 0 && spike.fastRun == 0 && spike.sinceChange == 2)
}

/// Trace 6 (bounds): 1,000 slow frames from level 0 step down at 30, 60, 90 and then hold level 3; 1,000 fast frames
/// from level 3 step up at 120, 240, 360 and then hold level 0.
@Test func boundsTraceStaysWithinLevels() throws {
    var down: FrameTimeGovernor = try FrameTimeGovernor(level: 0)
    let downChanges: [Change] = changes(&down, [Double](repeating: slow, count: 1000))
    #expect(downChanges == [Change(frame: 30, level: 1), Change(frame: 60, level: 2), Change(frame: 90, level: 3)])
    #expect(down.level == 3)

    var up: FrameTimeGovernor = try FrameTimeGovernor(level: 3)
    let upChanges: [Change] = changes(&up, [Double](repeating: fast, count: 1000))
    #expect(upChanges == [Change(frame: 120, level: 2), Change(frame: 240, level: 1), Change(frame: 360, level: 0)])
    #expect(up.level == 0)
}

/// Boundary intervals: exactly the budget is not slow, exactly 0.7 × budget is not fast; zero is fast.
@Test func boundaryIntervalsAreNormal() throws {
    var governor: FrameTimeGovernor = try FrameTimeGovernor(level: 1, budget: 0.02)
    governor.step(delta: 0.02)
    #expect(governor.slowRun == 0 && governor.fastRun == 0)
    governor.step(delta: FrameTimeGovernor.fastFraction * 0.02)
    #expect(governor.slowRun == 0 && governor.fastRun == 0)
    governor.step(delta: 0)
    #expect(governor.fastRun == 1 && governor.sinceChange == 3)
}

@Test func singleLevelNeverMoves() throws {
    var governor: FrameTimeGovernor = try FrameTimeGovernor(level: 0, levelCount: 1)
    #expect(changes(&governor, [Double](repeating: slow, count: 1000)) == [])
    #expect(changes(&governor, [Double](repeating: fast, count: 1000)) == [])
    #expect(governor.level == 0)
}

@Test func eightLevelsReachTheLast() throws {
    var governor: FrameTimeGovernor = try FrameTimeGovernor(level: 0, levelCount: 8)
    let found: [Change] = changes(&governor, [Double](repeating: slow, count: 1000))
    var expected: [Change] = []
    for level in 1...7 { expected.append(Change(frame: 30 * level, level: level)) }
    #expect(found == expected)
    #expect(governor.level == 7)
}

@Test func refusalsNameTheInput() {
    #expect(refusal { _ = try FrameTimeGovernor(level: 0, levelCount: 0) } == .levelCount(0))
    #expect(refusal { _ = try FrameTimeGovernor(level: 0, levelCount: 9) } == .levelCount(9))
    #expect(refusal { _ = try FrameTimeGovernor(level: 4, levelCount: 4) } == .level(4))
    #expect(refusal { _ = try FrameTimeGovernor(level: -1) } == .level(-1))
    #expect(refusal { _ = try FrameTimeGovernor(level: 0, budget: 0) } == .budget(0))
    #expect(refusal { _ = try FrameTimeGovernor(level: 0, budget: -0.01) } == .budget(-0.01))
    #expect(refusal { _ = try FrameTimeGovernor(level: 0, budget: .infinity) } == .budget(.infinity))
    // NaN is never equal to itself, so the case is matched and the value checked for NaN.
    let nanRefusal: FrameTimeGovernorError? = refusal { _ = try FrameTimeGovernor(level: 0, budget: .nan) }
    var isNaNBudget: Bool = false
    if case .budget(let value)? = nanRefusal { isNaNBudget = value.isNaN }
    #expect(isNaNBudget)
    // Order: the level count is checked before the level, the level before the budget.
    #expect(refusal { _ = try FrameTimeGovernor(level: 9, levelCount: 0, budget: 0) } == .levelCount(0))
    #expect(refusal { _ = try FrameTimeGovernor(level: 9, levelCount: 4, budget: 0) } == .level(9))
    #expect(refusal { _ = try FrameTimeGovernor(level: 7, levelCount: 8) } == nil)
}
