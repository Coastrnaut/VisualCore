// HarmonicArchipelagoSolverTests — feature R03-G04-02 T-R03G0402-008 (agent C) (FR-R03G0402-001 … 006, 008, 012;
// SC-R03G0402-001 … 003, 007; clarifications 1 … 5 and the second pass; research D2, D4, D7;
// contracts/harmonic-archipelago-solver.md). The solver against an in-test brute force that judges every setting with
// the public `HarmonicArchipelagoField.judge` only (odometer order over all islands, per island its mode index then its
// phase step, the last digit fastest; tune distance Σ min(d, n − d) over both controls of every island, ties by the
// changed controls, then by the first setting met, which is the lexicographically least): every R03-G04-01 fixture
// with at most 4,096 settings (eight of the ten) and the 22 small levels of `ArchipelagoSolverFixtures` give the same
// result kind, target, tunes, tune count, fewest moves, solving count and contrast, and the certificate lists exactly
// the brute force's solving settings. The early-deciding search equals plain enumeration (the internal
// `checkAtFullDepth` variant) on all of them, including ha-s05, whose only solution sets the deciding island last
// (counterexample 2), and ha-s06, whose bridge between two fixed islands sits between adjustable ones (depth 0); plain
// enumeration's work is exactly the node count 1 + d₀ + d₀d₁ + …. Decision depths are hand-worked on three levels.
// Budget: `undecided(work: budget)` below the need, the full result with an ample budget. ha-10-impossible (the span
// with the flag set) is judged like any level and gives the span's witness; the truly impossible certified level
// ha-s20 gives `unsolvable` with a certificate; a start that solves gives `trivial` with 0 tunes. Eleven refusals carry
// "r3-g04.solver".
//
// The small levels (`ArchipelagoSolverFixtures`; budget 10, drift 0, at most 64 settings each). Anchors at z = 200,000;
// W (−40,000, 0), E (40,000, 0), S (0, −40,000), N (0, 40,000) and the corners SW, SE, NE, NW at (±40,000, ±40,000);
// every bridge has 8 segments, so its samples are 10,000 apart (14,142 on a diagonal) and sample 4 lies over the
// midpoint of its anchors. An island of amplitude A, mode n and phase step s (phase 0) raises sample k of its bridges,
// counted from its own end, by A · sin(π n k / 8) · cos(2π s / steps); at the midpoint that is A · σ(n) · γ(s) with
// σ(1, 2, 3) = 1, 0, −1 and, for 4 steps, γ(0, 1, 2, 3) = 1, 0, −1, 0 (8 steps: 1, 0.707, 0, −0.707, −1, …). The quiet
// island (amplitude 2, the fixed mode 2) adds at most 2 units anywhere and 0 at the midpoint; a fixed island of mode 1
// and amplitude 6,000 adds 6,000 at the midpoint. With amplitudes in multiples of U = 6,000 every midpoint lift is a
// multiple of U, two different lifts differ by at least U, and the segments at the midpoint rise at most
// 0.707 · 24,000 per 10,000, so a stone or sphere of radius 1,000 over the midpoint at lift h is met exactly when the
// lift is h (any other lift keeps it at least 0.5 · U = 3,000 away); other segments are at least 10,000 away. Two
// bridges W–E and S–N cross in plan at their midpoints: with clearance 1,000 they are close exactly when their lifts
// are equal (else at least U / 2.6 apart). Two bridges from one corner island meet only inside the 2 exempt segments
// at that island (elsewhere at least 20,000 apart), so they never cross unless the exemption is lost.
// - s01 unique: one driver (modes [1, 2], 4 steps, start (1, 2)), stone at lift U → only (0, 0); tunes mode +1 (ring
//   of 2) and phase +1, +1 (exact half).
// - s02 multi: modes [1, 2, 3], start (1, 1), stone at U → (0, 0) and (2, 2), both distance 2; ties to (0, 0).
// - s03 unsolvable: one corner driver, two bridges wanting lifts U and −U.
// - s04 trivial: s01 from (0, 0).
// - s05 decides last: W driver (phase only, start 1) with stone at U on W–E; S quiet, N driver (phase only, start 0)
//   on S–N; a sphere at lift 0 at the crossing; clearance 1,000 → only steps (0, 2). With N at its start the pair
//   fails, so a premature check would cut the only solution.
// - s06 fixed between: SW driver (stone at U), SE and NE quiet (stone at 0, always met; depth 0), NW mode-only [1, 3]
//   (stone at −U) → only (0, 0, idx 1). s07 fixed fails: the same with the fixed bridge's stone at U → unsolvable at
//   the root, one dead end.
// - s08 shared island: one SW driver on two bridges both wanting U → (0, 0) and (2, 2).
// - s09 volume: a sphere at U; 10 of 12 settings solve. s19 volumes: spheres at ±U with an E island of mode 2 that
//   never lifts the midpoint; 24 of 32 solve.
// - s10 stones in order: stones at sample 2 (lift U, order 0) and sample 6 (lift −U, order 1), met only by mode 2 at
//   step 0 (entries 1 then 5); s11 the same stones with the orders swapped → unsolvable.
// - s12 crossing: W mode-only [1, 2, 3], S fixed mode 1 (lift U) → the pair fails only at idx 0; two solutions, the
//   distance tie broken by the values.
// - s13 shared clearance: SW driver on SW–SE (stone at U) and SW–NW (stone at −U), NW mode-only [2, 3] of 12,000;
//   clearance 1,000 with the shared-island exemption → two solutions.
// - s14 wrap back: 8 steps from step 3 to step 0 → three −1 tunes.
// - s15 tie: two phase-only islands on one bridge, stone at lift 0 → six solutions at distance 2, the two of one
//   changed control win, (0, 2) first.
// - s16 chain: SW driver, SE fixed mode 1, NE driver [1, 3]; stones at 0 and 2U → two solutions.
// - s17 four islands: W driver, S phase-only driver, a fixed E–N bridge (depth 0), clearance 1,000 → 18 solutions.
// - s18 fixed mode: the bridge's own fixed mode 1 of amplitude U lifts the midpoint by U; stone at 0 → idx 2.
// - s20 certified: a stone at 2U no setting reaches, with `certifiedImpossible`.
// - s21 mode pair: two mode-only islands of U and 3U, stone at −2U → only (0, 2).
// - s22 open: no stone, no volume, every setting solves → trivial, noContrast.
// Explicit types, plain loops over data, no wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicArchipelagoCore

/// The small fixed levels of the solver and replay tests (see the file header of `HarmonicArchipelagoSolverTests`).
enum ArchipelagoSolverFixtures {
    typealias Level = HarmonicArchipelagoLevel

    /// The height of every anchor.
    static let baseZ: Int = 200_000
    /// The lift unit U and the default amplitude: 6,000.
    static let unit: Int = 6_000
    /// The stone and sphere radius: 1,000.
    static let radius: Int = 1_000
    /// The clearance of the levels with clearance pairs: 1,000.
    static let clearance: Int = 1_000
    /// The half span: 40,000.
    static let half: Int = 40_000

    /// The point (x, y) at `lift` above the anchor height.
    static func at(_ x: Int, _ y: Int, _ lift: Int = 0) -> GridPoint {
        GridPoint(x: x, y: y, z: baseZ + lift)
    }

    // The anchors W, E, S, N and the corners SW, SE, NE, NW, all at the anchor height.
    static let west: GridPoint = at(-half, 0)
    static let east: GridPoint = at(half, 0)
    static let south: GridPoint = at(0, -half)
    static let north: GridPoint = at(0, half)
    static let southWest: GridPoint = at(-half, -half)
    static let southEast: GridPoint = at(half, -half)
    static let northEast: GridPoint = at(half, half)
    static let northWest: GridPoint = at(-half, half)

    /// An adjustable island at `anchor` (phase offset 0).
    static func adjustable(_ anchor: GridPoint, amplitude: Int = unit, modes: [Int], steps: Int, startMode: Int = 0,
                           startStep: Int = 0) -> ArchipelagoIsland {
        ArchipelagoIsland(anchor: anchor, amplitude: amplitude, modes: modes, startMode: startMode, steps: steps,
                          startStep: startStep, phase: 0)
    }

    /// A fixed island at `anchor`: the one mode `mode`, one step, phase 0.
    static func fixed(_ anchor: GridPoint, amplitude: Int = unit, mode: Int) -> ArchipelagoIsland {
        ArchipelagoIsland(anchor: anchor, amplitude: amplitude, modes: [mode], startMode: 0, steps: 1, startStep: 0,
                          phase: 0)
    }

    /// The quiet island at `anchor`: amplitude 2, the fixed mode 2 (0 at the midpoint, at most 2 anywhere).
    static func quiet(_ anchor: GridPoint) -> ArchipelagoIsland {
        fixed(anchor, amplitude: 2, mode: 2)
    }

    /// A bridge of 8 segments.
    static func bridge(_ from: Int, _ to: Int, fixed: [StandingMode] = []) -> ArchipelagoBridge {
        ArchipelagoBridge(from: from, to: to, segments: 8, fixed: fixed)
    }

    /// A stone of radius 1,000 on `bridge` with `order` at `centre`.
    static func stone(_ bridge: Int, order: Int, _ centre: GridPoint) -> ArchipelagoStone {
        ArchipelagoStone(bridge: bridge, order: order, centre: centre, radius: radius)
    }

    /// The only stone (order 0) of radius 1,000 on `bridge` at `centre`.
    static func stone(_ bridge: Int, _ centre: GridPoint) -> ArchipelagoStone {
        stone(bridge, order: 0, centre)
    }

    /// A sphere volume of radius 1,000 at `centre`.
    static func sphere(_ centre: GridPoint) -> ArchipelagoVolume {
        ArchipelagoVolume(a: centre, b: centre, radius: radius)
    }

    /// A level of budget 10 and drift 0 from its parts.
    static func make(_ id: String, _ islands: [ArchipelagoIsland], _ bridges: [ArchipelagoBridge],
                     stones: [ArchipelagoStone] = [], volumes: [ArchipelagoVolume] = [], clearance: Int = 0,
                     impossible: Bool = false) throws -> Level {
        try Level(id: id, islands: islands, bridges: bridges, stones: stones, volumes: volumes, clearance: clearance,
                  drift: 0, budget: 10, certifiedImpossible: impossible)
    }

    /// The ids of the small levels, in order.
    static let ids: [String] = [
        "ha-s01-unique", "ha-s02-multi", "ha-s03-unsolvable", "ha-s04-trivial", "ha-s05-decides-last",
        "ha-s06-fixed-between", "ha-s07-fixed-fails", "ha-s08-shared-island", "ha-s09-volume",
        "ha-s10-stones-in-order", "ha-s11-stones-reversed", "ha-s12-crossing", "ha-s13-shared-clearance",
        "ha-s14-wrap-back", "ha-s15-tie", "ha-s16-chain", "ha-s17-four-islands", "ha-s18-fixed-mode",
        "ha-s19-volumes", "ha-s20-certified", "ha-s21-mode-pair", "ha-s22-open",
    ]

    /// The 22 small levels, in ``ids`` order.
    static func smallLevels() throws -> [Level] {
        var levels: [Level] = []
        for id in ids { levels.append(try small(id)) }
        return levels
    }

    /// The small level `id` (see the file header of `HarmonicArchipelagoSolverTests`).
    static func small(_ id: String) throws -> Level {
        let u: Int = unit
        switch id {
        case "ha-s01-unique":
            return try make(id, [adjustable(west, modes: [1, 2], steps: 4, startMode: 1, startStep: 2), quiet(east)],
                            [bridge(0, 1)], stones: [stone(0, at(0, 0, u))])
        case "ha-s02-multi":
            return try make(id, [adjustable(west, modes: [1, 2, 3], steps: 4, startMode: 1, startStep: 1),
                                 quiet(east)],
                            [bridge(0, 1)], stones: [stone(0, at(0, 0, u))])
        case "ha-s03-unsolvable":
            return try make(id, [adjustable(southWest, modes: [1, 2, 3], steps: 4), quiet(southEast),
                                 quiet(northWest)],
                            [bridge(0, 1), bridge(0, 2)],
                            stones: [stone(0, at(0, -half, u)), stone(1, at(-half, 0, -u))])
        case "ha-s04-trivial":
            return try make(id, [adjustable(west, modes: [1, 2], steps: 4), quiet(east)], [bridge(0, 1)],
                            stones: [stone(0, at(0, 0, u))])
        case "ha-s05-decides-last":
            return try make(id, [adjustable(west, modes: [1], steps: 4, startStep: 1), quiet(east), quiet(south),
                                 adjustable(north, modes: [1], steps: 4, startStep: 0)],
                            [bridge(0, 1), bridge(2, 3)], stones: [stone(0, at(0, 0, u))],
                            volumes: [sphere(at(0, 0, 0))], clearance: clearance)
        case "ha-s06-fixed-between", "ha-s07-fixed-fails":
            let fixedLift: Int = id == "ha-s06-fixed-between" ? 0 : u
            return try make(id, [adjustable(southWest, modes: [1, 2], steps: 4, startMode: 1, startStep: 1),
                                 quiet(southEast), quiet(northEast),
                                 adjustable(northWest, modes: [1, 3], steps: 1, startMode: 1)],
                            [bridge(0, 1), bridge(1, 2), bridge(2, 3)],
                            stones: [stone(0, at(0, -half, u)), stone(1, at(half, 0, fixedLift)),
                                     stone(2, at(0, half, -u))])
        case "ha-s08-shared-island":
            return try make(id, [adjustable(southWest, modes: [1, 2, 3], steps: 4, startStep: 1), quiet(southEast),
                                 quiet(northWest)],
                            [bridge(0, 1), bridge(0, 2)],
                            stones: [stone(0, at(0, -half, u)), stone(1, at(-half, 0, u))])
        case "ha-s09-volume":
            return try make(id, [adjustable(west, modes: [1, 2, 3], steps: 4), quiet(east)], [bridge(0, 1)],
                            volumes: [sphere(at(0, 0, u))])
        case "ha-s10-stones-in-order":
            return try make(id, [adjustable(west, modes: [1, 2], steps: 4), quiet(east)], [bridge(0, 1)],
                            stones: [stone(0, order: 0, at(-20_000, 0, u)), stone(0, order: 1, at(20_000, 0, -u))])
        case "ha-s11-stones-reversed":
            return try make(id, [adjustable(west, modes: [1, 2], steps: 4), quiet(east)], [bridge(0, 1)],
                            stones: [stone(0, order: 0, at(20_000, 0, -u)), stone(0, order: 1, at(-20_000, 0, u))])
        case "ha-s12-crossing":
            return try make(id, [adjustable(west, modes: [1, 2, 3], steps: 1), quiet(east), fixed(south, mode: 1),
                                 quiet(north)],
                            [bridge(0, 1), bridge(2, 3)], clearance: clearance)
        case "ha-s13-shared-clearance":
            return try make(id, [adjustable(southWest, modes: [1, 2, 3], steps: 4, startMode: 1, startStep: 1),
                                 quiet(southEast), adjustable(northWest, amplitude: 2 * u, modes: [2, 3], steps: 1)],
                            [bridge(0, 1), bridge(0, 2)],
                            stones: [stone(0, at(0, -half, u)), stone(1, at(-half, 0, -u))], clearance: clearance)
        case "ha-s14-wrap-back":
            return try make(id, [adjustable(west, modes: [1], steps: 8, startStep: 3), quiet(east)], [bridge(0, 1)],
                            stones: [stone(0, at(0, 0, u))])
        case "ha-s15-tie":
            return try make(id, [adjustable(west, modes: [1], steps: 4), adjustable(east, modes: [1], steps: 4)],
                            [bridge(0, 1)], stones: [stone(0, at(0, 0, 0))])
        case "ha-s16-chain":
            return try make(id, [adjustable(southWest, modes: [1, 2], steps: 4, startMode: 1),
                                 fixed(southEast, mode: 1),
                                 adjustable(northEast, modes: [1, 3], steps: 4, startStep: 1)],
                            [bridge(0, 1), bridge(1, 2)],
                            stones: [stone(0, at(0, -half, 0)), stone(1, at(half, 0, 2 * u))])
        case "ha-s17-four-islands":
            return try make(id, [adjustable(west, modes: [1, 2], steps: 4), quiet(east),
                                 adjustable(south, modes: [1], steps: 4), quiet(north)],
                            [bridge(0, 1), bridge(2, 3), bridge(1, 3)], clearance: clearance)
        case "ha-s18-fixed-mode":
            return try make(id, [adjustable(west, modes: [1, 2, 3], steps: 1), quiet(east)],
                            [bridge(0, 1, fixed: [ArchipelagoFixtures.mode(1, u, 0)])],
                            stones: [stone(0, at(0, 0, 0))])
        case "ha-s19-volumes":
            return try make(id, [adjustable(west, modes: [1, 2], steps: 4), adjustable(east, modes: [2], steps: 4)],
                            [bridge(0, 1)], volumes: [sphere(at(0, 0, u)), sphere(at(0, 0, -u))])
        case "ha-s20-certified":
            return try make(id, [adjustable(west, modes: [1, 2], steps: 4), quiet(east)], [bridge(0, 1)],
                            stones: [stone(0, at(0, 0, 2 * u))], impossible: true)
        case "ha-s21-mode-pair":
            return try make(id, [adjustable(west, modes: [1, 2, 3], steps: 1),
                                 adjustable(east, amplitude: 3 * u, modes: [1, 2, 3], steps: 1)],
                            [bridge(0, 1)], stones: [stone(0, at(0, 0, -2 * u))])
        case "ha-s22-open":
            return try make(id, [adjustable(west, modes: [1, 2], steps: 4), quiet(east)], [bridge(0, 1)])
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }
}

@Suite struct HarmonicArchipelagoSolverTests {
    typealias Level = HarmonicArchipelagoLevel
    typealias Solver = HarmonicArchipelagoSolver
    typealias Field = HarmonicArchipelagoField
    typealias Move = HarmonicArchipelagoPuzzle.Move
    typealias Small = ArchipelagoSolverFixtures

    // MARK: Levels

    /// The R03-G04-01 fixtures with at most 4,096 settings (``HarmonicArchipelagoField/settingsCount(_:)`` not nil).
    static func fixtureLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try ArchipelagoFixtures.fixtures() where Field.settingsCount(level) != nil {
            result.append(level)
        }
        return result
    }

    /// The fixtures, then the small levels.
    static func allLevels() throws -> [Level] {
        try fixtureLevels() + Small.smallLevels()
    }

    // MARK: Brute force (judge only)

    /// What the brute force found.
    struct Brute {
        /// The chosen solving setting, or nil when none solves.
        let target: ArchipelagoSettings?
        /// Its tune distance.
        let distance: Int
        /// The fewest changed controls over the solving settings.
        let fewest: Int
        /// Every solving setting, in odometer order.
        let solving: [ArchipelagoSettings]
    }

    /// d = (b − a) mod n with a non-negative remainder, written independently of `RingTurns`.
    static func forward(_ a: Int, _ b: Int, _ n: Int) -> Int {
        ((b - a) % n + n) % n
    }

    /// The tune distance: Σ over every island of min(d, n − d) for its mode list and its phase ring (0 when fixed).
    static func distance(_ level: Level, from a: ArchipelagoSettings, to b: ArchipelagoSettings) -> Int {
        var total: Int = 0
        for i in 0..<level.islands.count {
            let modes: Int = level.islands[i].modes.count
            let steps: Int = level.islands[i].steps
            let dm: Int = forward(a.modes[i], b.modes[i], modes)
            let ds: Int = forward(a.steps[i], b.steps[i], steps)
            total += min(dm, modes - dm) + min(ds, steps - ds)
        }
        return total
    }

    /// The number of controls (mode indices and phase steps) that differ.
    static func changed(_ a: ArchipelagoSettings, _ b: ArchipelagoSettings) -> Int {
        var count: Int = 0
        for i in 0..<a.modes.count where a.modes[i] != b.modes[i] { count += 1 }
        for i in 0..<a.steps.count where a.steps[i] != b.steps[i] { count += 1 }
        return count
    }

    /// The number of settings: the product over islands of modes · steps.
    static func settingsCount(_ level: Level) -> Int {
        var total: Int = 1
        for island in level.islands { total *= island.modes.count * island.steps }
        return total
    }

    /// Every setting judged with `HarmonicArchipelagoField.judge` only, in odometer order (islands in order, per island
    /// the mode index then the phase step, the last digit fastest), from `start`. The first setting met wins a tie of
    /// (distance, changed), so the target is the lexicographically least.
    static func brute(_ level: Level, start: ArchipelagoSettings) -> Brute {
        let count: Int = level.islands.count
        var modes: [Int] = Array(repeating: 0, count: count)
        var steps: [Int] = Array(repeating: 0, count: count)
        var solving: [ArchipelagoSettings] = []
        var target: ArchipelagoSettings? = nil
        var bestDistance: Int = 0
        var bestChanged: Int = 0
        var fewest: Int = 0
        for _ in 0..<settingsCount(level) {
            let settings: ArchipelagoSettings = ArchipelagoSettings(modes: modes, steps: steps)
            if Field.judge(level, settings: settings).isSolved {
                let d: Int = distance(level, from: start, to: settings)
                let c: Int = changed(start, settings)
                fewest = target == nil ? c : min(fewest, c)
                if target == nil || d < bestDistance || (d == bestDistance && c < bestChanged) {
                    target = settings
                    bestDistance = d
                    bestChanged = c
                }
                solving.append(settings)
            }
            var island: Int = count - 1
            while island >= 0 {
                steps[island] += 1
                if steps[island] < level.islands[island].steps { break }
                steps[island] = 0
                modes[island] += 1
                if modes[island] < level.islands[island].modes.count { break }
                modes[island] = 0
                island -= 1
            }
        }
        return Brute(target: target, distance: bestDistance, fewest: fewest, solving: solving)
    }

    /// The single turns of one control from `a` to `b` on a ring of `n`: d of +1 when d ≤ n − d, else n − d of −1.
    static func turns(island: Int, phase: Bool, _ a: Int, _ b: Int, _ n: Int) -> [Move] {
        let d: Int = forward(a, b, n)
        var result: [Move] = []
        if d == 0 { return result }
        if d <= n - d {
            for _ in 0..<d { result.append(Move(island: island, phase: phase, by: 1)) }
        } else {
            for _ in 0..<(n - d) { result.append(Move(island: island, phase: phase, by: -1)) }
        }
        return result
    }

    /// The expected tunes: islands in order, its mode control (more than one mode), then its phase control.
    static func expectedTunes(_ level: Level, from a: ArchipelagoSettings, to b: ArchipelagoSettings) -> [Move] {
        var result: [Move] = []
        for i in 0..<level.islands.count {
            let island: ArchipelagoIsland = level.islands[i]
            if island.modes.count > 1 {
                result += turns(island: i, phase: false, a.modes[i], b.modes[i], island.modes.count)
            }
            if island.steps > 1 { result += turns(island: i, phase: true, a.steps[i], b.steps[i], island.steps) }
        }
        return result
    }

    /// The expected contrast, recomputed: islands in order, mode −1, +1 (more than one mode), phase −1, +1 (more
    /// than one step); the first whose judgement does not solve, with the judge's reason.
    static func expectedContrast(_ level: Level, target: ArchipelagoSettings) -> ArchipelagoContrast? {
        for i in 0..<level.islands.count {
            let island: ArchipelagoIsland = level.islands[i]
            for phase in [false, true] {
                let n: Int = phase ? island.steps : island.modes.count
                if n < 2 { continue }
                for by in [-1, 1] {
                    var modes: [Int] = target.modes
                    var steps: [Int] = target.steps
                    if phase {
                        steps[i] = forward(0, steps[i] + by, n)
                    } else {
                        modes[i] = forward(0, modes[i] + by, n)
                    }
                    let judgement: ArchipelagoJudgement = Field.judge(level,
                                                                      settings: ArchipelagoSettings(modes: modes,
                                                                                                    steps: steps))
                    if judgement.isSolved { continue }
                    guard let reason = judgement.reason else {
                        Issue.record("\(level.id): a judgement that neither solves nor gives a reason")
                        continue
                    }
                    return ArchipelagoContrast(move: Move(island: i, phase: phase, by: by), reason: reason)
                }
            }
        }
        return nil
    }

    /// The variable values of `settings` (the certificate's setting): per island its mode index (more than one mode),
    /// then its phase step (more than one step).
    static func variables(_ level: Level, _ settings: ArchipelagoSettings) -> [Int] {
        var result: [Int] = []
        for i in 0..<level.islands.count {
            if level.islands[i].modes.count > 1 { result.append(settings.modes[i]) }
            if level.islands[i].steps > 1 { result.append(settings.steps[i]) }
        }
        return result
    }

    /// The domain sizes of the variables.
    static func domainSizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for island in level.islands {
            if island.modes.count > 1 { result.append(island.modes.count) }
            if island.steps > 1 { result.append(island.steps) }
        }
        return result
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: ArchipelagoSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: ArchipelagoSolverResult) -> ArchipelagoWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: ArchipelagoSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: ArchipelagoSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts of a result both search modes must agree on (not work, not the certificate).
    struct Summary: Equatable {
        let kind: String
        let target: ArchipelagoSettings?
        let tunes: [Move]
        let fewestMoves: Int
        let solving: Int
        let contrast: ArchipelagoContrast?
    }

    /// The summary of `result`.
    static func summary(_ result: ArchipelagoSolverResult) -> Summary {
        guard let w = witness(result) else {
            return Summary(kind: kind(result), target: nil, tunes: [], fewestMoves: -1, solving: 0, contrast: nil)
        }
        return Summary(kind: kind(result), target: w.target, tunes: w.tunes, fewestMoves: w.fewestMoves,
                       solving: w.solvingSettings, contrast: w.contrast)
    }

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: ArchipelagoSettings?, budget: Int) -> ArchipelagoSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// Settings of the given mode indices and phase steps.
    static func settings(_ modes: [Int], _ steps: [Int]) -> ArchipelagoSettings {
        ArchipelagoSettings(modes: modes, steps: steps)
    }

    /// A mode tune of `island` by `by`.
    static func mode(_ island: Int, _ by: Int) -> Move {
        Move(island: island, phase: false, by: by)
    }

    /// A phase tune of `island` by `by`.
    static func phase(_ island: Int, _ by: Int) -> Move {
        Move(island: island, phase: true, by: by)
    }

    // MARK: Witness against the brute force

    @Test func levelCountsCoverTheTask() throws {
        let fixtures: [Level] = try Self.fixtureLevels()
        let small: [Level] = try Small.smallLevels()
        #expect(fixtures.count == 8)
        #expect(small.count == 22)
        var seen: Set<String> = []
        for level in small {
            #expect(Self.settingsCount(level) <= 64, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
        }
        var islandCounts: Set<Int> = []
        for level in small { islandCounts.insert(level.islands.count) }
        let expectedCounts: Set<Int> = [2, 3, 4]
        #expect(islandCounts == expectedCounts)
    }

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try Self.allLevels() {
            let start: ArchipelagoSettings = HarmonicArchipelagoPlay.start(of: level)
            let brute: Brute = Self.brute(level, start: start)
            let result: ArchipelagoSolverResult = try Solver.solve(level)
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                continue
            }
            let expectedKind: String = brute.distance == 0 ? "trivial" : "solved"
            #expect(Self.kind(result) == expectedKind, "\(level.id)")
            guard let w = Self.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target == target, "\(level.id)")
            #expect(w.tuneCount == brute.distance, "\(level.id)")
            #expect(w.tunes == Self.expectedTunes(level, from: start, to: target), "\(level.id)")
            #expect(w.fewestMoves == brute.fewest, "\(level.id)")
            #expect(w.solvingSettings == brute.solving.count, "\(level.id)")
            #expect(w.isUnique == (brute.solving.count == 1), "\(level.id)")
            #expect(w.contrast == Self.expectedContrast(level, target: target), "\(level.id)")
            #expect(w.work >= 1 && w.work <= Solver.defaultBudget, "\(level.id)")
            let puzzle: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: level)
            var state: ArchipelagoSettings = start
            for tune in w.tunes {
                guard let next = puzzle.apply(tune, to: state) else {
                    Issue.record("\(level.id): tune refused")
                    break
                }
                state = next
            }
            #expect(state == w.target, "\(level.id)")
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try Self.allLevels() {
            let result: ArchipelagoSolverResult = try Solver.solve(level)
            guard let certificate = Self.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            #expect(certificate.domainSizes == Self.domainSizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            var expected: [[Int]] = []
            for setting in Self.brute(level, start: HarmonicArchipelagoPlay.start(of: level)).solving {
                expected.append(Self.variables(level, setting))
            }
            #expect(certificate.solutions == expected, "\(level.id)")
        }
    }

    @Test func otherStartsMatchBruteForce() throws {
        for level in try Small.smallLevels() {
            let count: Int = level.islands.count
            let zeros: ArchipelagoSettings = Self.settings(Array(repeating: 0, count: count),
                                                           Array(repeating: 0, count: count))
            let brute: Brute = Self.brute(level, start: zeros)
            let result: ArchipelagoSolverResult = try Solver.solve(level, start: zeros)
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                continue
            }
            let w: ArchipelagoWitness? = Self.witness(result)
            #expect(w?.target == target, "\(level.id)")
            #expect(w?.tuneCount == brute.distance, "\(level.id)")
            #expect(w?.fewestMoves == brute.fewest, "\(level.id)")
            let fromTarget: ArchipelagoSolverResult = try Solver.solve(level, start: target)
            #expect(Self.kind(fromTarget) == "trivial", "\(level.id)")
            #expect(Self.witness(fromTarget)?.target == target, "\(level.id)")
            #expect(Self.witness(fromTarget)?.tunes.isEmpty == true, "\(level.id)")
            #expect(Self.witness(fromTarget)?.fewestMoves == 0, "\(level.id)")
            #expect(Self.witness(fromTarget)?.solvingSettings == brute.solving.count, "\(level.id)")
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try Small.smallLevels() {
            let first: ArchipelagoSolverResult = try Solver.solve(level)
            let second: ArchipelagoSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Early deciding

    @Test func earlyDecidingEqualsPlainEnumeration() throws {
        for level in try Self.allLevels() {
            let early: ArchipelagoSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                                  checkAtFullDepth: false)
            let plain: ArchipelagoSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                                  checkAtFullDepth: true)
            #expect(Self.summary(early) == Self.summary(plain), "\(level.id)")
            #expect(early == (try Solver.solve(level)), "\(level.id)")
            var nodes: Int = 1
            var layer: Int = 1
            for size in Self.domainSizes(level) {
                layer *= size
                nodes += layer
            }
            #expect(Self.work(plain) == nodes, "\(level.id)")
            #expect(Self.work(early) <= nodes, "\(level.id)")
            let plainSolutions: [[Int]]? = Self.certificate(plain)?.solutions
            let earlySolutions: [[Int]]? = Self.certificate(early)?.solutions
            #expect(plainSolutions == earlySolutions, "\(level.id)")
        }
    }

    @Test func onlySolutionSetsTheDecidingIslandLast() throws {
        let level: Level = try Small.small("ha-s05-decides-last")
        let sizes: [Int] = [4, 4]
        #expect(Self.domainSizes(level) == sizes)
        let depths: [Int] = [1, 2, 2]
        #expect(Solver.decisionDepths(level) == depths)
        // At depth 1 (island 0 at step 0, island 3 still at its start step 0) the pair fails: a premature check
        // would cut the branch of the only solution.
        let premature: ArchipelagoSettings = Self.settings([0, 0, 0, 0], [0, 0, 0, 0])
        #expect(!Field.clearanceHolds(level, first: 0, second: 1, settings: premature))
        let target: ArchipelagoSettings = Self.settings([0, 0, 0, 0], [0, 0, 0, 2])
        #expect(Field.clearanceHolds(level, first: 0, second: 1, settings: target))
        let w: ArchipelagoWitness? = Self.witness(try Solver.solve(level))
        #expect(w?.target == target)
        #expect(w?.isUnique == true)
        let tunes: [Move] = [Self.phase(0, -1), Self.phase(3, 1), Self.phase(3, 1)]
        #expect(w?.tunes == tunes)
    }

    @Test func decisionDepthsHandWorked() throws {
        // ha-s05: variables island 0 phase, island 3 phase. Bridge 0 (0, 1) → 1; bridge 1 (2, 3) → 2; pair (0, 1)
        // reads islands 0 … 3 → 2.
        // ha-s06: variables island 0 mode, island 0 phase, island 3 mode. Bridge 0 (0, 1) → 2; bridge 1 (1, 2)
        // between fixed islands → 0; bridge 2 (2, 3) → 3. Clearance 0: no pairs.
        // ha-s17: variables island 0 mode, island 0 phase, island 2 phase. Bridge 0 (0, 1) → 2; bridge 1 (2, 3) → 3;
        // bridge 2 (1, 3) fixed → 0; pair (0, 1) → 3; pair (0, 2) reads 0, 1, 3 → 2; pair (1, 2) reads 2, 3, 1 → 3.
        let ids: [String] = ["ha-s05-decides-last", "ha-s06-fixed-between", "ha-s17-four-islands"]
        let expected: [[Int]] = [[1, 2, 2], [2, 0, 3], [2, 3, 0, 3, 2, 3]]
        for index in 0..<ids.count {
            let level: Level = try Small.small(ids[index])
            #expect(Solver.decisionDepths(level) == expected[index], "\(ids[index])")
            #expect(Solver.constraintCount(level) == expected[index].count, "\(ids[index])")
        }
    }

    @Test func fixedBridgeBetweenAdjustableIslandsIsDecidedAtTheRoot() throws {
        let holding: Level = try Small.small("ha-s06-fixed-between")
        #expect(Self.kind(try Solver.solve(holding)) == "solved")
        let failing: Level = try Small.small("ha-s07-fixed-fails")
        let sizes: [Int] = [2, 4, 2]
        let expected: ProductRefutation = ProductRefutation(domainSizes: sizes,
                                                            entries: [.deadEnd(prefix: [], constraint: 1)])
        #expect(try Solver.solve(failing) == .unsolvable(work: 1, certificate: expected))
        #expect(Self.kind(try Solver.solve(failing, start: nil, budget: 1_000, checkAtFullDepth: true))
            == "unsolvable")
    }

    // MARK: Named outcomes

    /// A hand-worked solved outcome of a small level.
    struct Outcome {
        let id: String
        let target: ArchipelagoSettings
        let solving: Int
        let fewest: Int
        let tunes: [Move]
    }

    /// The hand-worked outcomes (see the file header for each level's reasoning).
    static func outcomes() -> [Outcome] {
        var result: [Outcome] = []
        result.append(Outcome(id: "ha-s01-unique", target: settings([0, 0], [0, 0]), solving: 1, fewest: 2,
                              tunes: [mode(0, 1), phase(0, 1), phase(0, 1)]))
        result.append(Outcome(id: "ha-s02-multi", target: settings([0, 0], [0, 0]), solving: 2, fewest: 2,
                              tunes: [mode(0, -1), phase(0, -1)]))
        result.append(Outcome(id: "ha-s05-decides-last", target: settings([0, 0, 0, 0], [0, 0, 0, 2]), solving: 1,
                              fewest: 2, tunes: [phase(0, -1), phase(3, 1), phase(3, 1)]))
        result.append(Outcome(id: "ha-s06-fixed-between", target: settings([0, 0, 0, 1], [0, 0, 0, 0]), solving: 1,
                              fewest: 2, tunes: [mode(0, 1), phase(0, -1)]))
        result.append(Outcome(id: "ha-s08-shared-island", target: settings([0, 0, 0], [0, 0, 0]), solving: 2,
                              fewest: 1, tunes: [phase(0, -1)]))
        result.append(Outcome(id: "ha-s09-volume", target: settings([0, 0], [1, 0]), solving: 10, fewest: 1,
                              tunes: [phase(0, 1)]))
        result.append(Outcome(id: "ha-s10-stones-in-order", target: settings([1, 0], [0, 0]), solving: 1, fewest: 1,
                              tunes: [mode(0, 1)]))
        result.append(Outcome(id: "ha-s12-crossing", target: settings([1, 0, 0, 0], [0, 0, 0, 0]), solving: 2,
                              fewest: 1, tunes: [mode(0, 1)]))
        result.append(Outcome(id: "ha-s13-shared-clearance", target: settings([0, 0, 1], [0, 0, 0]), solving: 2,
                              fewest: 3, tunes: [mode(0, -1), phase(0, -1), mode(2, 1)]))
        result.append(Outcome(id: "ha-s14-wrap-back", target: settings([0, 0], [0, 0]), solving: 1, fewest: 1,
                              tunes: [phase(0, -1), phase(0, -1), phase(0, -1)]))
        result.append(Outcome(id: "ha-s15-tie", target: settings([0, 0], [0, 2]), solving: 6, fewest: 1,
                              tunes: [phase(1, 1), phase(1, 1)]))
        result.append(Outcome(id: "ha-s16-chain", target: settings([0, 0, 0], [2, 0, 0]), solving: 2, fewest: 3,
                              tunes: [mode(0, 1), phase(0, 1), phase(0, 1), phase(2, -1)]))
        result.append(Outcome(id: "ha-s17-four-islands", target: settings([0, 0, 0, 0], [0, 0, 1, 0]), solving: 18,
                              fewest: 1, tunes: [phase(2, 1)]))
        result.append(Outcome(id: "ha-s18-fixed-mode", target: settings([2, 0], [0, 0]), solving: 1, fewest: 1,
                              tunes: [mode(0, -1)]))
        result.append(Outcome(id: "ha-s19-volumes", target: settings([0, 0], [1, 0]), solving: 24, fewest: 1,
                              tunes: [phase(0, 1)]))
        result.append(Outcome(id: "ha-s21-mode-pair", target: settings([0, 2], [0, 0]), solving: 1, fewest: 1,
                              tunes: [mode(1, -1)]))
        return result
    }

    @Test func namedLevelsHaveTheirOutcomes() throws {
        for outcome in Self.outcomes() {
            let result: ArchipelagoSolverResult = try Solver.solve(try Small.small(outcome.id))
            #expect(Self.kind(result) == "solved", "\(outcome.id)")
            let w: ArchipelagoWitness? = Self.witness(result)
            #expect(w?.target == outcome.target, "\(outcome.id)")
            #expect(w?.solvingSettings == outcome.solving, "\(outcome.id)")
            #expect(w?.isUnique == (outcome.solving == 1), "\(outcome.id)")
            #expect(w?.fewestMoves == outcome.fewest, "\(outcome.id)")
            #expect(w?.tunes == outcome.tunes, "\(outcome.id)")
            #expect(w?.tuneCount == outcome.tunes.count, "\(outcome.id)")
        }
    }

    @Test func trivialAndUnsolvableLevels() throws {
        let trivial: ArchipelagoSolverResult = try Solver.solve(try Small.small("ha-s04-trivial"))
        #expect(Self.kind(trivial) == "trivial")
        #expect(Self.witness(trivial)?.target == Self.settings([0, 0], [0, 0]))
        #expect(Self.witness(trivial)?.tunes.isEmpty == true)
        #expect(Self.witness(trivial)?.tuneCount == 0)
        #expect(Self.witness(trivial)?.fewestMoves == 0)
        #expect(Self.witness(trivial)?.isUnique == true)
        let open: ArchipelagoSolverResult = try Solver.solve(try Small.small("ha-s22-open"))
        #expect(Self.kind(open) == "trivial")
        #expect(Self.witness(open)?.solvingSettings == 8)
        #expect(Self.witness(open)?.contrast == nil)
        // A start that solves gives trivial with 0 tunes, whatever the level's own start.
        let unique: Level = try Small.small("ha-s01-unique")
        let solving: ArchipelagoSettings = Self.settings([0, 0], [0, 0])
        let fromSolving: ArchipelagoSolverResult = try Solver.solve(unique, start: solving)
        #expect(Self.kind(fromSolving) == "trivial")
        #expect(Self.witness(fromSolving)?.target == solving)
        #expect(Self.witness(fromSolving)?.tuneCount == 0)
        #expect(Self.witness(fromSolving)?.fewestMoves == 0)
        for id in ["ha-s03-unsolvable", "ha-s07-fixed-fails", "ha-s11-stones-reversed", "ha-s20-certified"] {
            let result: ArchipelagoSolverResult = try Solver.solve(try Small.small(id))
            #expect(Self.kind(result) == "unsolvable", "\(id)")
            #expect(Self.certificate(result)?.solutions.isEmpty == true, "\(id)")
        }
    }

    @Test func certifiedImpossibleLevelsAreJudgedLikeAnyLevel() throws {
        let certified: Level = try Small.small("ha-s20-certified")
        #expect(certified.certifiedImpossible)
        let result: ArchipelagoSolverResult = try Solver.solve(certified)
        #expect(Self.kind(result) == "unsolvable")
        let certificate: ProductRefutation? = Self.certificate(result)
        #expect(certificate != nil)
        #expect(certificate?.solutions.isEmpty == true)
        #expect(certificate?.domainSizes == [2, 4])
        // ha-10-impossible (R03-G04-01) sets the flag on the solvable span to test the play's failed(.impossible)
        // status; the solver does not read the flag, so it finds the span's only solution (mode index 0, step 0), a
        // level defect for curricula, which this test reports as such.
        let flagged: Level = try ArchipelagoFixtures.impossible()
        #expect(flagged.certifiedImpossible)
        let defect: ArchipelagoSolverResult = try Solver.solve(flagged)
        #expect(Self.kind(defect) == "solved")
        #expect(Self.witness(defect)?.target == Self.settings([0, 0], [0, 0]))
        #expect(Self.witness(defect)?.isUnique == true)
        #expect(defect == (try Solver.solve(try ArchipelagoFixtures.span())))
    }

    // MARK: Budget and refusals

    @Test func budgetIsHonoured() throws {
        let level: Level = try Small.small("ha-s17-four-islands")
        #expect(try Solver.solve(level, budget: 1) == .undecided(work: 1))
        #expect(try Solver.solve(level, budget: 2) == .undecided(work: 2))
        let ample: ArchipelagoSolverResult = try Solver.solve(level, budget: 10_000)
        #expect(ample == (try Solver.solve(level)))
        #expect(Self.kind(ample) == "solved")
        let needed: Int = Self.work(ample)
        #expect(try Solver.solve(level, budget: needed) == ample)
        #expect(try Solver.solve(level, budget: needed - 1) == .undecided(work: needed - 1))
        #expect(try Solver.solve(level, budget: Solver.maxBudget) == ample)
        let unsolvable: Level = try Small.small("ha-s03-unsolvable")
        let full: ArchipelagoSolverResult = try Solver.solve(unsolvable)
        #expect(Self.kind(full) == "unsolvable")
        let spent: Int = Self.work(full)
        #expect(try Solver.solve(unsolvable, budget: spent - 1) == .undecided(work: spent - 1))
    }

    @Test func refusalsCarryTheReasonCode() throws {
        let level: Level = try Small.small("ha-s01-unique")
        let starts: [ArchipelagoSettings?] = [
            nil, nil, nil,
            Self.settings([0], [0, 0]),
            Self.settings([0, 0], [0, 0, 0]),
            Self.settings([2, 0], [0, 0]),
            Self.settings([0, 0], [-1, 0]),
            Self.settings([0, 0], [4, 0]),
            Self.settings([0, 1], [0, 0]),
            Self.settings([0, 0], [0, 1]),
            Self.settings([5, 1], [0, 0]),
        ]
        let budgets: [Int] = [0, -1, Solver.maxBudget + 1, 100, 100, 100, 100, 100, 100, 100, 100]
        let errors: [ArchipelagoSolverError] = [
            .budget(0), .budget(-1), .budget(100_000_001), .start("count"), .start("count"), .start("island 0"),
            .start("island 0"), .start("island 0"), .start("island 1"), .start("island 1"), .start("island 0"),
        ]
        for index in 0..<errors.count {
            let error: ArchipelagoSolverError? = Self.refusal(level, start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g04.solver", "refusal \(index)")
        }
        // The budget is checked before the start; the largest budget and an in-range start are accepted.
        #expect(Self.refusal(level, start: Self.settings([], []), budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: Self.settings([1, 0], [3, 0]), budget: 1) == nil)
        #expect(Self.refusal(level, start: nil, budget: Solver.maxBudget) == nil)
    }
}
