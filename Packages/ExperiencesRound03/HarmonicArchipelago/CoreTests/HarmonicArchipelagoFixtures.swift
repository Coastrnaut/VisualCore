// HarmonicArchipelagoFixtures — feature R03-G04-01 T-R03G0401-007, 009 (shared by the Level, Field, Play and Puzzle
// tests). Fixed Harmonic Archipelago levels written in Swift, with the builders they use. No random source.
//
// The worked levels share two islands: the "driver" (amplitude A, modes [1, 2], 4 phase steps, phase 0) and the
// "quiet" island (amplitude 2, the fixed mode 1, the fixed phase 16,384). The quiet island's two kernel terms have
// phases θ_t and 65,536 − θ_t that differ by exactly half a turn when θ_t = 16,384 (drift 0), so the kernel gives
// them exactly opposite sines and the island adds exactly 0 to every sample. A bridge from a driver at (0, 0, 1,000)
// to a quiet island at (8,000, 0, 1,000) with 8 segments therefore has the samples x = 1,000 k, y = 0 and
// z = 1,000 + round(A · sin(π n k / 8) · cos θ) for the driver's mode n and phase θ = step · 16,384: for A = 1,000,
// mode 1 and step 0 the heights are 1,000, 1,383, 1,707, 1,924, 2,000, 1,924, 1,707, 1,383, 1,000 (A · sin(π k / 8)
// is 382.68, 707.11, 923.88, 1,000 …, none near a half); step 2 mirrors them below 1,000; steps 1 and 3 are flat
// (cos θ = 0, again exactly opposite kernel terms); mode 2 at step 0 gives 1,000, 1,707, 2,000, 1,707, 1,000, 293,
// 0, 293, 1,000.
//
// Ten fixed levels (``fixtures()``): span, order, pair, graze, cross, shared, drift, wide, maximal and impossible.
// The span level starts at mode index 1 and step 2, and only the setting (mode index 0, step 0) of its 8 solves it,
// so its shortest solution is 3 moves (one mode tune and two phase tunes). Explicit types, plain loops, fixed values.
import Foundation
import VisualCoreMath
@testable import HarmonicArchipelagoCore

/// The fixed levels and builders of the Harmonic Archipelago Core tests.
enum ArchipelagoFixtures {
    typealias Level = HarmonicArchipelagoLevel
    typealias E = HarmonicArchipelagoError

    // MARK: Builders

    /// The grid point (x, y, z).
    static func point(_ x: Int, _ y: Int, _ z: Int) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// The standing mode n with `amplitude` and `phase`; traps on values outside the `StandingMode` ranges.
    static func mode(_ n: Int, _ amplitude: Int, _ phase: Int) -> StandingMode {
        guard let result = StandingMode(mode: n, amplitude: amplitude, phase: phase) else {
            preconditionFailure("fixture mode \(n), \(amplitude), \(phase) is outside the ranges")
        }
        return result
    }

    /// An island with every field given.
    static func island(_ anchor: GridPoint, amplitude: Int, modes: [Int], startMode: Int = 0, steps: Int,
                       startStep: Int = 0, phase: Int = 0) -> ArchipelagoIsland {
        ArchipelagoIsland(anchor: anchor, amplitude: amplitude, modes: modes, startMode: startMode, steps: steps,
                          startStep: startStep, phase: phase)
    }

    /// The driver island at `anchor`: amplitude `amplitude`, modes `modes`, `steps` phase steps, phase 0.
    static func driver(_ anchor: GridPoint, amplitude: Int = 1_000, modes: [Int] = [1, 2], steps: Int = 4,
                       startMode: Int = 0, startStep: Int = 0) -> ArchipelagoIsland {
        island(anchor, amplitude: amplitude, modes: modes, startMode: startMode, steps: steps, startStep: startStep)
    }

    /// The quiet island at `anchor`: amplitude 2, the fixed mode 1 and the fixed phase 16,384 (adds 0 at drift 0).
    static func quiet(_ anchor: GridPoint) -> ArchipelagoIsland {
        island(anchor, amplitude: 2, modes: [1], steps: 1, phase: 16_384)
    }

    /// The bridge from `from` to `to` with `segments` segments and the fixed modes `fixed`.
    static func bridge(_ from: Int, _ to: Int, segments: Int = 8, fixed: [StandingMode] = []) -> ArchipelagoBridge {
        ArchipelagoBridge(from: from, to: to, segments: segments, fixed: fixed)
    }

    /// The stone `order` of `bridge` at `centre` with `radius`.
    static func stone(_ bridge: Int, _ order: Int, _ centre: GridPoint, radius: Int) -> ArchipelagoStone {
        ArchipelagoStone(bridge: bridge, order: order, centre: centre, radius: radius)
    }

    /// The volume around `a`–`b` with `radius`.
    static func volume(_ a: GridPoint, _ b: GridPoint, radius: Int) -> ArchipelagoVolume {
        ArchipelagoVolume(a: a, b: b, radius: radius)
    }

    /// The settings with mode indices `modes` and phase steps `steps`.
    static func settings(_ modes: [Int], _ steps: [Int]) -> ArchipelagoSettings {
        ArchipelagoSettings(modes: modes, steps: steps)
    }

    // MARK: The span family (one bridge, 8 segments)

    /// The first anchor, (0, 0, 1,000).
    static let west: GridPoint = point(0, 0, 1_000)
    /// The second anchor, (8,000, 0, 1,000).
    static let east: GridPoint = point(8_000, 0, 1_000)
    /// The span islands: the driver at `west` (amplitude 1,000, start mode index 1, start step 2), the quiet island
    /// at `east`.
    static let spanIslands: [ArchipelagoIsland] = [driver(west, startMode: 1, startStep: 2), quiet(east)]
    /// The span bridge 0 → 1, 8 segments.
    static let spanBridges: [ArchipelagoBridge] = [bridge(0, 1)]
    /// The span stone: order 0 at the mode-1 crest (4,000, 0, 2,000), radius 100.
    static let crestStone: ArchipelagoStone = stone(0, 0, point(4_000, 0, 2_000), radius: 100)
    /// A storm capsule 3,000 units to the side of the span, radius 500 (never touched).
    static let sideCapsule: ArchipelagoVolume = volume(point(0, 3_000, 0), point(8_000, 3_000, 0), radius: 500)

    /// The span level with any part replaced (defaults: the span islands, bridge, crest stone and side capsule,
    /// clearance 0, drift 0, budget 14).
    static func base(id: String = "ha-base", islands: [ArchipelagoIsland] = spanIslands,
                     bridges: [ArchipelagoBridge] = spanBridges, stones: [ArchipelagoStone] = [crestStone],
                     volumes: [ArchipelagoVolume] = [sideCapsule], clearance: Int = 0, drift: Int = 0,
                     budget: Int = 14, impossible: Bool = false) throws(HarmonicArchipelagoError) -> Level {
        try Level(id: id, islands: islands, bridges: bridges, stones: stones, volumes: volumes, clearance: clearance,
                  drift: drift, budget: budget, certifiedImpossible: impossible)
    }

    /// ha-01-span: solved only at mode index 0, step 0 (entry segment 3); step 1 is flat and misses the stone.
    static func span() throws(HarmonicArchipelagoError) -> Level {
        try base(id: "ha-01-span")
    }

    /// ha-02-order: order 0 at sample 6 (6,000, 0, 1,707) and order 1 at sample 2 (2,000, 0, 1,707), radius 100;
    /// at mode index 0, step 0 the entries are 5 then 1, out of order.
    static func order() throws(HarmonicArchipelagoError) -> Level {
        try base(id: "ha-02-order", stones: [stone(0, 0, point(6_000, 0, 1_707), radius: 100),
                                             stone(0, 1, point(2_000, 0, 1_707), radius: 100)], volumes: [])
    }

    /// ha-03-pair: two stones of radius 50 on segment 2 (from (2,000, 0, 1,707) to (3,000, 0, 1,924)) at x = 2,400
    /// and 2,600; at mode index 0, step 0 both enter at segment 2.
    static func pair() throws(HarmonicArchipelagoError) -> Level {
        try base(id: "ha-03-pair", stones: [stone(0, 0, point(2_400, 0, 1_794), radius: 50),
                                            stone(0, 1, point(2_600, 0, 1_837), radius: 50)], volumes: [])
    }

    /// The grazing sphere: centre (0, 0, 700), radius 300, exactly 300 below the west anchor; segment 0 rises away
    /// from it at mode index 0, step 0, so its distance is exactly the radius (an uncertain verdict).
    static let grazingSphere: ArchipelagoVolume = volume(point(0, 0, 700), point(0, 0, 700), radius: 300)

    /// ha-04-graze: the span with the grazing sphere; at mode index 0, step 0 the stone passes but segment 0 grazes.
    static func graze() throws(HarmonicArchipelagoError) -> Level {
        try base(id: "ha-04-graze", volumes: [grazingSphere])
    }

    /// ha-05-cross: the driver (modes [1], 4 steps) at `west`, quiet islands at `east`, (4,000, −4,000, 1,000) and
    /// (4,000, 4,000, 1,000); bridge 0 → 1 and bridge 2 → 3 (flat at z = 1,000) cross in plan at (4,000, 0);
    /// clearance 300. Steps 0 and 2 keep 1,000 units apart; steps 1 and 3 meet at (4,000, 0, 1,000) (segments 3, 3).
    static func cross() throws(HarmonicArchipelagoError) -> Level {
        try Level(id: "ha-05-cross",
                  islands: [driver(west, modes: [1]), quiet(east), quiet(point(4_000, -4_000, 1_000)),
                            quiet(point(4_000, 4_000, 1_000))],
                  bridges: [bridge(0, 1), bridge(2, 3)], clearance: 300, budget: 10)
    }

    /// The far anchor of the shared level, (0, 8,000, 1,000).
    static let north: GridPoint = point(0, 8_000, 1_000)

    /// ha-06-shared: the driver at `west` drives bridge 0 → 1 (to `east`) and bridge 0 → 2 (to `north`); a crest
    /// stone on each; clearance 300 with the 2 segments at the shared island 0 exempt. Mode index 0, step 0 solves;
    /// mode index 1 retunes both bridges and misses both stones.
    static func shared(id: String = "ha-06-shared", reversed: Bool = false) throws(HarmonicArchipelagoError) -> Level {
        let second: ArchipelagoBridge = reversed ? bridge(2, 0) : bridge(0, 2)
        return try Level(id: id, islands: [driver(west), quiet(east), quiet(north)],
                         bridges: [bridge(0, 1), second],
                         stones: [crestStone, stone(1, 0, point(0, 4_000, 2_000), radius: 100)],
                         clearance: 300, budget: 12)
    }

    /// The shared geometry without the shared island: island 3 is a quiet island at the driver's anchor, bridge 1 runs
    /// 3 → 2, no stones. Nothing is exempt, so the two bridges meet at (0, 0, 1,000) (segments 0, 0).
    static func coincident() throws(HarmonicArchipelagoError) -> Level {
        try Level(id: "ha-coincident", islands: [driver(west), quiet(east), quiet(north), quiet(west)],
                  bridges: [bridge(0, 1), bridge(3, 2)], clearance: 300, budget: 12)
    }

    /// The shared geometry with the shared island and no stones (solved at mode index 0, step 0).
    static func sharedBare() throws(HarmonicArchipelagoError) -> Level {
        try Level(id: "ha-shared-bare", islands: [driver(west), quiet(east), quiet(north)],
                  bridges: [bridge(0, 1), bridge(0, 2)], clearance: 300, budget: 12)
    }

    /// ha-07-drift: a driver of amplitude 10,000 and a stone at (4,000, 0, 11,000), radius 150, drift 512 (or
    /// `drift`). At mode index 0, step 0 the crest is 11,000 − 10,000 · (1 − cos(t π / 64)) up to a unit, about
    /// 0, 12, 48 and 109 below the stone at ticks 0 … 3 and 193 at tick 4, so the stone is missed first at tick 4.
    static func drift(id: String = "ha-07-drift", drift: Int = 512) throws(HarmonicArchipelagoError) -> Level {
        try Level(id: id, islands: [driver(west, amplitude: 10_000), quiet(east)], bridges: [bridge(0, 1)],
                  stones: [stone(0, 0, point(4_000, 0, 11_000), radius: 150)], drift: drift, budget: 14)
    }

    // MARK: Wider levels

    /// The wide islands: three adjustable islands (modes [1, 3, 5] over 8 steps, [2, 4] over 16, all 8 modes over 4)
    /// and two fixed ones, with assorted amplitudes and phases.
    static let wideIslands: [ArchipelagoIsland] = [
        island(point(-4_000, 0, 2_000), amplitude: 1_200, modes: [1, 3, 5], startMode: 2, steps: 8, startStep: 3,
               phase: 1_000),
        island(point(6_000, 2_000, 3_000), amplitude: 800, modes: [2, 4], steps: 16, startStep: 5, phase: 30_000),
        island(point(0, -6_000, 1_500), amplitude: 400, modes: [3], steps: 1, phase: 12_345),
        island(point(5_000, -5_000, 2_500), amplitude: 600, modes: [1, 2, 3, 4, 5, 6, 7, 8], startMode: 7, steps: 4),
        island(point(-3_000, 5_000, 1_000), amplitude: 2, modes: [8], steps: 1, phase: 65_535),
    ]

    /// The wide bridges: 0 → 1 (16 segments, fixed mode 3), 2 → 3 (32 segments, fixed modes 1 and 6), 1 → 3
    /// (8 segments) and 4 → 0 (32 segments); `reversed` stores each the other way round, with the even fixed mode's
    /// phase moved by half a turn (the odd ones unchanged), which mirrors it in real arithmetic (the kernel's terms
    /// then differ by rounding only).
    static func wideBridges(reversed: Bool = false) -> [ArchipelagoBridge] {
        if reversed {
            return [bridge(1, 0, segments: 16, fixed: [mode(3, 500, 2_000)]),
                    bridge(3, 2, segments: 32, fixed: [mode(1, 300, 0), mode(6, 100, 7_232)]),
                    bridge(3, 1), bridge(0, 4, segments: 32)]
        }
        return [bridge(0, 1, segments: 16, fixed: [mode(3, 500, 2_000)]),
                bridge(2, 3, segments: 32, fixed: [mode(1, 300, 0), mode(6, 100, 40_000)]),
                bridge(1, 3), bridge(4, 0, segments: 32)]
    }

    /// ha-08-wide: 5 islands, 4 bridges of 16, 32, 8 and 32 segments, two stones, a capsule and a sphere, clearance
    /// 250, drift 77, budget 30; 24,576 settings (no judgement digest).
    static func wide(reversed: Bool = false) throws(HarmonicArchipelagoError) -> Level {
        try Level(id: reversed ? "ha-08-wide-reversed" : "ha-08-wide", islands: wideIslands,
                  bridges: wideBridges(reversed: reversed),
                  stones: [stone(2, 0, point(5_500, -1_500, 2_750), radius: 400),
                           stone(0, 0, point(1_000, 1_000, 2_500), radius: 300)],
                  volumes: [volume(point(-2_000, -2_000, 0), point(2_000, -2_000, 0), radius: 200),
                            volume(point(9_000, 9_000, 9_000), point(9_000, 9_000, 9_000), radius: 10)],
                  clearance: 250, drift: 77, budget: 30)
    }

    /// ha-09-maximal: every count at its limit: 8 islands at the corners of the anchor box (amplitude 32,768, all 8
    /// modes, 16 steps), a ring of 8 bridges of 32 segments with 2 fixed modes each, 24 stones (6 on each of bridges
    /// 0 … 3), 16 volumes, clearance 100,000, drift 512, budget 50.
    static func maximal() throws(HarmonicArchipelagoError) -> Level {
        var islands: [ArchipelagoIsland] = []
        for i in 0..<8 {
            let x: Int = i % 2 == 0 ? -200_000 : 200_000
            let y: Int = (i / 2) % 2 == 0 ? -200_000 : 200_000
            let z: Int = i < 4 ? 0 : 400_000
            islands.append(island(point(x, y, z), amplitude: 32_768, modes: [1, 2, 3, 4, 5, 6, 7, 8], startMode: i,
                                  steps: 16, startStep: 15 - i, phase: 65_535 - i))
        }
        var bridges: [ArchipelagoBridge] = []
        for b in 0..<8 {
            bridges.append(bridge(b, (b + 1) % 8, segments: 32, fixed: [mode(8, 32_768, 65_535), mode(1, 2, 0)]))
        }
        var stones: [ArchipelagoStone] = []
        for b in 0..<4 {
            for order in 0..<6 { stones.append(stone(b, order, point(1_000 * order, 0, 200_000), radius: 100_000)) }
        }
        var volumes: [ArchipelagoVolume] = []
        for v in 0..<16 {
            volumes.append(volume(point(-1_000_000 + v * 1_000, 1_000_000, -1_000_000),
                                  point(1_000_000, -1_000_000 + v, 1_000_000), radius: 100_000))
        }
        return try Level(id: "ha-09-maximal", islands: islands, bridges: bridges, stones: stones, volumes: volumes,
                         clearance: 100_000, drift: 512, budget: 50)
    }

    /// ha-10-impossible: the span marked `certifiedImpossible` (a negative fixture).
    static func impossible() throws(HarmonicArchipelagoError) -> Level {
        try base(id: "ha-10-impossible", impossible: true)
    }

    /// A level of exactly 4,096 settings (128 · 32) whose stone is never reached, so every judgement stops at tick 0;
    /// with `over` the second island has 3 modes (6,144 settings, no digest).
    static func digestEdge(over: Bool = false) throws(HarmonicArchipelagoError) -> Level {
        let first: ArchipelagoIsland = island(west, amplitude: 2, modes: [1, 2, 3, 4, 5, 6, 7, 8], steps: 16)
        let second: ArchipelagoIsland = island(east, amplitude: 2, modes: over ? [1, 2, 3] : [1, 2], steps: 16)
        return try Level(id: over ? "ha-digest-over" : "ha-digest-limit", islands: [first, second],
                         bridges: [bridge(0, 1)], stones: [stone(0, 0, point(4_000, 0, 50_000), radius: 1)],
                         budget: 50)
    }

    /// The ten fixed levels: span, order, pair, graze, cross, shared, drift, wide, maximal, impossible.
    static func fixtures() throws -> [Level] {
        var levels: [Level] = []
        levels.append(try span())
        levels.append(try order())
        levels.append(try pair())
        levels.append(try graze())
        levels.append(try cross())
        levels.append(try shared())
        levels.append(try drift())
        levels.append(try wide())
        levels.append(try maximal())
        levels.append(try impossible())
        return levels
    }
}
