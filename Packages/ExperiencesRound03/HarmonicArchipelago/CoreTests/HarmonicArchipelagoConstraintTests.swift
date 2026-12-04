// HarmonicArchipelagoConstraintTests — feature R03-G04-02 T-R03G0402-006 (FR-R03G0402-002, 007; research D3;
// contract specs/r03-g04-02-deterministic-solver-proof-and-repl/contracts/harmonic-archipelago-solver.md). The bridge
// and clearance evaluators against the judge: on every setting of every fixture with at most 4,096 settings and of
// eight small levels built here, a setting is solved exactly when every `bridgeHolds` and every `clearanceHolds`
// (i < j) holds, and a failing judgement's reason names a constraint that does not hold. At clearance 0 every
// clearance constraint holds; the shared-island exemption decides the shared and coincident levels; ha-07-drift fails
// at tick 4 at its start and its bridge evaluator is false there.
//
// Size: 60 fixture settings and 56 small-level settings, each one judgement plus at most 3 bridge and 3 pair
// evaluations of at most 7 ticks. Fixtures: `ArchipelagoFixtures` (unchanged) and `ArchipelagoConstraintFixtures`
// below. Explicit types, plain loops, fixed values; no random source.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicArchipelagoCore

/// The small levels of the constraint tests, built from the shared fixture builders.
enum ArchipelagoConstraintFixtures {
    typealias Level = HarmonicArchipelagoLevel
    typealias F = ArchipelagoFixtures

    /// ha-05-cross with clearance 0: the two bridges meet at steps 1 and 3, but nothing is close at clearance 0, so
    /// every setting solves (4 settings).
    static func openCross() throws(HarmonicArchipelagoError) -> Level {
        let cross: Level = try F.cross()
        return try Level(id: "hc-open-cross", islands: cross.islands, bridges: cross.bridges, clearance: 0,
                         budget: 10)
    }

    /// The span with a fixed mode 1 (amplitude 500, phase 0) on its bridge and the stone raised to its crest
    /// (4,000, 0, 2,500), radius 100, with the side capsule (8 settings).
    static func fixedCrest() throws(HarmonicArchipelagoError) -> Level {
        try F.base(id: "hc-fixed-crest", bridges: [F.bridge(0, 1, fixed: [F.mode(1, 500, 0)])],
                   stones: [F.stone(0, 0, F.point(4_000, 0, 2_500), radius: 100)])
    }

    /// ha-07-drift with a second bridge 0 → 2 to `north` sharing the driver island, clearance 300, drift 512: bridge 0
    /// is the ha-07-drift bridge, so the start fails at tick 4 on its stone (8 settings).
    static func driftPair() throws(HarmonicArchipelagoError) -> Level {
        try Level(id: "hc-drift-pair",
                  islands: [F.driver(F.west, amplitude: 10_000), F.quiet(F.east), F.quiet(F.north)],
                  bridges: [F.bridge(0, 1), F.bridge(0, 2)],
                  stones: [F.stone(0, 0, F.point(4_000, 0, 11_000), radius: 150)], clearance: 300, drift: 512,
                  budget: 14)
    }

    /// ha-05-cross with a sphere of radius 50 at (1,000, 0, 1,000) on bridge 0: at the flat steps 1 and 3 the bridge
    /// touches it and the two bridges meet (4 settings).
    static func crossVolume() throws(HarmonicArchipelagoError) -> Level {
        let cross: Level = try F.cross()
        return try Level(id: "hc-cross-volume", islands: cross.islands, bridges: cross.bridges,
                         volumes: [F.volume(F.point(1_000, 0, 1_000), F.point(1_000, 0, 1_000), radius: 50)],
                         clearance: 300, budget: 10)
    }

    /// Three bridges and three pairs: the driver at `west` drives 0 → 1 (crest stone) and 0 → 2; bridge 1 → 3 joins
    /// two quiet islands with the fixed mode 2 (amplitude 1,000, phase 0). Pairs (0, 1) share island 0 and (0, 2)
    /// share island 1; (1, 2) share none. A sphere of radius 50 at (0, 1,000, 1,000) touches bridge 1 at the flat
    /// steps; clearance 300 (8 settings).
    static func threeBridges() throws(HarmonicArchipelagoError) -> Level {
        try Level(id: "hc-three-bridges",
                  islands: [F.driver(F.west), F.quiet(F.east), F.quiet(F.north), F.quiet(F.point(8_000, 8_000, 1_000))],
                  bridges: [F.bridge(0, 1), F.bridge(0, 2), F.bridge(1, 3, fixed: [F.mode(2, 1_000, 0)])],
                  stones: [F.crestStone],
                  volumes: [F.volume(F.point(0, 1_000, 1_000), F.point(0, 1_000, 1_000), radius: 50)],
                  clearance: 300, budget: 12)
    }

    /// The eight small levels: the shared island (both directions), the coincident pair, clearance 0, a fixed-mode
    /// bridge, a drift that breaks at tick 4, a contact with a crossing, and three bridges.
    static func levels() throws -> [Level] {
        var levels: [Level] = []
        levels.append(try F.sharedBare())
        levels.append(try F.shared(id: "ha-06-shared-reversed", reversed: true))
        levels.append(try F.coincident())
        levels.append(try openCross())
        levels.append(try fixedCrest())
        levels.append(try driftPair())
        levels.append(try crossVolume())
        levels.append(try threeBridges())
        return levels
    }
}

@Suite struct HarmonicArchipelagoConstraintTests {
    typealias Level = HarmonicArchipelagoLevel
    typealias Field = HarmonicArchipelagoField
    typealias F = ArchipelagoFixtures
    typealias C = ArchipelagoConstraintFixtures

    /// Every setting of `level` in odometer order (islands in level order, mode index then phase step, the last
    /// fastest), `settingsCount` of them; empty above 4,096.
    static func everySetting(_ level: Level) -> [ArchipelagoSettings] {
        guard let total = Field.settingsCount(level) else { return [] }
        let count: Int = level.islands.count
        var modes: [Int] = Array(repeating: 0, count: count)
        var steps: [Int] = Array(repeating: 0, count: count)
        var result: [ArchipelagoSettings] = []
        for _ in 0..<total {
            result.append(ArchipelagoSettings(modes: modes, steps: steps))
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
        return result
    }

    /// The fixtures with at most 4,096 settings, then the small levels.
    static func levels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where Field.settingsCount(level) != nil { result.append(level) }
        result += try C.levels()
        return result
    }

    /// `bridgeHolds` of every bridge of `level` at `settings`, in level order.
    static func bridgeVerdicts(_ level: Level, settings: ArchipelagoSettings) -> [Bool] {
        var verdicts: [Bool] = []
        for bridge in 0..<level.bridges.count {
            verdicts.append(Field.bridgeHolds(level, bridge: bridge, settings: settings))
        }
        return verdicts
    }

    /// `clearanceHolds` of every pair i < j of `level` at `settings`, indexed [i][j] (false below the diagonal).
    static func clearanceVerdicts(_ level: Level, settings: ArchipelagoSettings) -> [[Bool]] {
        let count: Int = level.bridges.count
        var verdicts: [[Bool]] = Array(repeating: Array(repeating: false, count: count), count: count)
        for i in 0..<count {
            for j in (i + 1)..<count {
                verdicts[i][j] = Field.clearanceHolds(level, first: i, second: j, settings: settings)
            }
        }
        return verdicts
    }

    // MARK: The invariant

    @Test func solvedExactlyWhenEveryConstraintHolds() throws {
        let levels: [Level] = try Self.levels()
        #expect(levels.count == 16, "8 fixtures with at most 4,096 settings and 8 small levels")
        var solved: Int = 0
        var unsolved: Int = 0
        var visited: Int = 0
        for level in levels {
            let settingsList: [ArchipelagoSettings] = Self.everySetting(level)
            #expect(settingsList.count == Field.settingsCount(level), "\(level.id) enumerates every setting")
            for settings in settingsList {
                visited += 1
                let label: String = "\(level.id) \(settings.modes) \(settings.steps)"
                let judged: ArchipelagoJudgement = Field.judge(level, settings: settings)
                let bridges: [Bool] = Self.bridgeVerdicts(level, settings: settings)
                let pairs: [[Bool]] = Self.clearanceVerdicts(level, settings: settings)
                var every: Bool = true
                for verdict in bridges where !verdict { every = false }
                for i in 0..<level.bridges.count {
                    for j in (i + 1)..<level.bridges.count where !pairs[i][j] { every = false }
                }
                #expect(judged.isSolved == every, "\(label): solved iff every constraint holds")
                switch judged.reason {
                case .missedStone(let bridge, _)?:
                    #expect(!bridges[bridge], "\(label): a missed stone breaks bridge \(bridge)")
                case .touchedVolume(let bridge, _)?:
                    #expect(!bridges[bridge], "\(label): a contact breaks bridge \(bridge)")
                case .crossing(let first, let second)?:
                    #expect(first < second, "\(label): a crossing names an ordered pair")
                    #expect(!pairs[first][second], "\(label): a crossing breaks pair \(first), \(second)")
                case nil:
                    #expect(judged.isSolved, "\(label): no reason only when solved")
                }
                if judged.isSolved { solved += 1 } else { unsolved += 1 }
            }
        }
        #expect(visited == 116, "60 fixture settings and 56 small-level settings")
        #expect(solved > 0 && unsolved > 0, "both verdicts occur")
    }

    // MARK: Clearance

    @Test func clearanceZeroHoldsEveryPair() throws {
        var checked: Int = 0
        for level in try Self.levels() where level.clearance == 0 {
            for settings in Self.everySetting(level) {
                let pairs: [[Bool]] = Self.clearanceVerdicts(level, settings: settings)
                for i in 0..<level.bridges.count {
                    for j in (i + 1)..<level.bridges.count {
                        #expect(pairs[i][j], "\(level.id) \(settings.steps): clearance 0 holds pair \(i), \(j)")
                        checked += 1
                    }
                }
            }
        }
        #expect(checked == 4, "the open cross has one pair at 4 settings")
        let open: Level = try C.openCross()
        let meeting: ArchipelagoSettings = F.settings([0, 0, 0, 0], [1, 0, 0, 0])
        #expect(Field.judge(open, settings: meeting).isSolved, "meeting bridges solve at clearance 0")
        let cross: Level = try F.cross()
        #expect(!Field.clearanceHolds(cross, first: 0, second: 1, settings: meeting), "at 300 they are close")
        #expect(Field.judge(cross, settings: meeting).reason == .crossing(first: 0, second: 1))
        #expect(Field.clearanceHolds(cross, first: 0, second: 1, settings: F.settings([0, 0, 0, 0], [0, 0, 0, 0])))
    }

    @Test func theSharedIslandExemptionDecidesThePair() throws {
        let shared: Level = try F.sharedBare()
        let coincident: Level = try F.coincident()
        for settings in Self.everySetting(shared) {
            #expect(Field.clearanceHolds(shared, first: 0, second: 1, settings: settings), "exempt at island 0")
        }
        for settings in Self.everySetting(coincident) {
            #expect(!Field.clearanceHolds(coincident, first: 0, second: 1, settings: settings), "nothing exempt")
            #expect(Field.judge(coincident, settings: settings).reason == .crossing(first: 0, second: 1))
        }
        let reversed: Level = try F.shared(id: "ha-06-shared-reversed", reversed: true)
        let start: ArchipelagoSettings = F.settings([0, 0, 0], [0, 0, 0])
        #expect(Field.clearanceHolds(reversed, first: 0, second: 1, settings: start), "exempt either way round")
    }

    // MARK: Bridges

    @Test func theDriftBreaksTheBridgeAtTickFour() throws {
        let drift: Level = try F.drift()
        let judged: ArchipelagoJudgement = Field.judge(drift, settings: drift.startSettings)
        #expect(judged.failingTick == 4 && judged.heldTicks == 4, "ha-07-drift fails first at tick 4")
        #expect(judged.reason == .missedStone(bridge: 0, stone: 0))
        #expect(!Field.bridgeHolds(drift, bridge: 0, settings: drift.startSettings), "its bridge evaluator is false")
        let still: Level = try F.drift(id: "ha-07-still", drift: 0)
        #expect(Field.bridgeHolds(still, bridge: 0, settings: still.startSettings), "without drift the bridge holds")
        let pair: Level = try C.driftPair()
        let paired: ArchipelagoJudgement = Field.judge(pair, settings: pair.startSettings)
        #expect(paired.failingTick == 4 && paired.reason == .missedStone(bridge: 0, stone: 0))
        #expect(!Field.bridgeHolds(pair, bridge: 0, settings: pair.startSettings))
        #expect(Field.bridgeHolds(pair, bridge: 1, settings: pair.startSettings), "a bridge without stones holds")
    }

    @Test func aContactBreaksOnlyItsBridge() throws {
        let level: Level = try C.crossVolume()
        let flat: ArchipelagoSettings = F.settings([0, 0, 0, 0], [1, 0, 0, 0])
        #expect(Field.judge(level, settings: flat).reason == .touchedVolume(bridge: 0, volume: 0))
        #expect(!Field.bridgeHolds(level, bridge: 0, settings: flat), "bridge 0 touches the sphere")
        #expect(Field.bridgeHolds(level, bridge: 1, settings: flat), "bridge 1 is clear of it")
        #expect(!Field.clearanceHolds(level, first: 0, second: 1, settings: flat), "and the pair still meets")
    }

    @Test func theEvaluatorsAreRepeatable() throws {
        let level: Level = try C.threeBridges()
        for settings in Self.everySetting(level) {
            #expect(Self.bridgeVerdicts(level, settings: settings) == Self.bridgeVerdicts(level, settings: settings))
            #expect(Self.clearanceVerdicts(level, settings: settings)
                == Self.clearanceVerdicts(level, settings: settings))
        }
    }
}
