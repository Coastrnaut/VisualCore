// HarmonicArchipelagoProbeTests — feature R03-G04-03 T-R03G0403-002 (lead) (research D6; plan §Pre-mortem). Measures
// one solve of a hand-built band-5-shaped level before the band shapes are tuned: 6 islands on the 4u lattice
// (u = 16,384), 4 tuned islands of 3 modes and 4 phase steps (20,736 settings), a tree of 5 bridges,
// 2 stones per bridge centred on the target's walkway, 2 storm volumes, clearance u/8 and drift 16, once with 16 and
// once with 8 segments per bridge. The test asserts only a verdict within the 1,000,000 work budget and prints
// `PROBE band5-solve-seconds-<segments> <s>` and `PROBE band5-work-<segments> <n>`; the time is evidence for the
// band-5 segment choice, never an assertion (CI runners are slower). Explicit types, plain loops, fixed values; no
// random source.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoProbeTests {
    /// The curriculum unit u (research D2).
    static let unit: Int = 16_384

    /// The probe level's islands with the start settings at 0 (tuned islands 0, 1, 2 and 4).
    static func islands() -> [ArchipelagoIsland] {
        let u: Int = unit
        let cells: [(Int, Int, Int)] = [(0, 0, 3), (1, 0, 4), (2, 0, 2), (0, 1, 5), (1, 1, 3), (2, 1, 6)]
        let tuned: [Bool] = [true, true, true, false, true, false]
        var result: [ArchipelagoIsland] = []
        for index in 0..<cells.count {
            let (a, b, c): (Int, Int, Int) = cells[index]
            let anchor: GridPoint = GridPoint(x: 4 * u * a, y: 4 * u * b, z: u * c)
            if tuned[index] {
                result.append(ArchipelagoIsland(anchor: anchor, amplitude: u - 2_048 * index, modes: [1, 2, 3],
                                                startMode: 0, steps: 4, startStep: 0, phase: 8_192 * index + 3_000))
            } else {
                result.append(ArchipelagoIsland(anchor: anchor, amplitude: u / 2, modes: [index % 3 + 1],
                                                startMode: 0, steps: 1, startStep: 0, phase: 11_000 * index))
            }
        }
        return result
    }

    /// The tree of bridges 0–1, 1–2, 0–3, 1–4, 2–5 of `segments` segments; bridge 1 carries one fixed mode.
    static func bridges(segments: Int) -> [ArchipelagoBridge] {
        let pairs: [(Int, Int)] = [(0, 1), (1, 2), (0, 3), (1, 4), (2, 5)]
        var result: [ArchipelagoBridge] = []
        for index in 0..<pairs.count {
            var fixed: [StandingMode] = []
            if index == 1, let overtone = StandingMode(mode: 4, amplitude: unit / 4, phase: 5_000) {
                fixed.append(overtone)
            }
            result.append(ArchipelagoBridge(from: pairs[index].0, to: pairs[index].1, segments: segments, fixed: fixed))
        }
        return result
    }

    /// The hidden target: mode index 1 and step 1 on island 0, 2 and 3 on island 1, 0 and 2 on island 2, 2 and 1 on
    /// island 4; fixed islands 0.
    static let target: ArchipelagoSettings = ArchipelagoSettings(modes: [1, 2, 0, 0, 2, 0], steps: [1, 3, 2, 0, 1, 0])

    /// The probe level: stones at samples M/4 + 1 and 3M/4 − 1 of every bridge, centred on the rounded mean of the
    /// target's 7 tick positions with radius u/8 plus the largest deviation; volumes far below the archipelago.
    static func level(segments: Int) throws -> HarmonicArchipelagoLevel {
        let u: Int = unit
        let bare: HarmonicArchipelagoLevel = try HarmonicArchipelagoLevel(
            id: "ha-probe", islands: islands(), bridges: bridges(segments: segments), stones: [], volumes: [],
            clearance: u / 8, drift: 16, budget: 50)
        var stones: [ArchipelagoStone] = []
        for bridge in 0..<bare.bridges.count {
            var paths: [[GridPoint]] = []
            for tick in 0..<HarmonicArchipelagoLevel.hold {
                paths.append(HarmonicArchipelagoField.samples(bare, bridge: bridge, settings: target, tick: tick))
            }
            let samples: [Int] = [segments / 4 + 1, 3 * segments / 4 - 1]
            for order in 0..<samples.count {
                let k: Int = samples[order]
                var sx: Int = 0
                var sy: Int = 0
                var sz: Int = 0
                for path in paths {
                    sx += path[k].x
                    sy += path[k].y
                    sz += path[k].z
                }
                let n: Int = paths.count
                let centre: GridPoint = GridPoint(x: (sx + n / 2) / n, y: (sy + n / 2) / n, z: (sz + n / 2) / n)
                var deviation: Double = 0
                for path in paths {
                    let dx: Double = Double(path[k].x - centre.x)
                    let dy: Double = Double(path[k].y - centre.y)
                    let dz: Double = Double(path[k].z - centre.z)
                    deviation = max(deviation, (dx * dx + dy * dy + dz * dz).squareRoot())
                }
                stones.append(ArchipelagoStone(bridge: bridge, order: order, centre: centre,
                                               radius: u / 8 + Int(deviation.rounded(.up))))
            }
        }
        let volumes: [ArchipelagoVolume] = [
            ArchipelagoVolume(a: GridPoint(x: 0, y: -4 * u, z: 0), b: GridPoint(x: 0, y: -4 * u, z: 0),
                              radius: u / 8),
            ArchipelagoVolume(a: GridPoint(x: 8 * u, y: 8 * u, z: 0), b: GridPoint(x: 8 * u, y: 8 * u, z: 0),
                              radius: u / 8),
        ]
        return try HarmonicArchipelagoLevel(id: "ha-probe", islands: islands(), bridges: bridges(segments: segments),
                                            stones: stones, volumes: volumes, clearance: u / 8, drift: 16,
                                            budget: 50)
    }

    @Test(arguments: [16, 8]) func bandFiveSolveFitsTheWorkBudget(segments: Int) throws {
        let level: HarmonicArchipelagoLevel = try Self.level(segments: segments)
        var settings: Int = 1
        for island in level.islands { settings *= island.modes.count * island.steps }
        #expect(settings == 20_736)
        #expect(HarmonicArchipelagoField.settingsCount(level) == nil)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: ArchipelagoSolverResult = try HarmonicArchipelagoSolver.solve(level, budget: 1_000_000)
        let elapsed: Duration = clock.now - started
        let seconds: Double = Double(elapsed.components.seconds)
            + Double(elapsed.components.attoseconds) / 1e18
        var work: Int = 0
        var verdict: String = ""
        switch result {
        case .solved(let witness):
            work = witness.work
            verdict = "solved \(witness.solvingSettings)"
        case .trivial(let witness):
            work = witness.work
            verdict = "trivial \(witness.solvingSettings)"
        case .unsolvable(let spent, _):
            work = spent
            verdict = "unsolvable"
        case .undecided(let spent):
            work = spent
            verdict = "undecided"
        }
        print("PROBE band5-solve-seconds-\(segments) \(seconds)")
        print("PROBE band5-work-\(segments) \(work)")
        print("PROBE band5-verdict-\(segments) \(verdict)")
        #expect(verdict != "undecided")
    }
}
