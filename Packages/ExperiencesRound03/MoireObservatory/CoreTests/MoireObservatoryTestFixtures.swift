// MoireObservatoryTestFixtures — feature R03-G22-01 T-R03G2201-003 (agent A). The fixed levels shared by every test
// file of `MoireObservatoryCoreTests` (level, sky, play, puzzle and counterexample tests), the pin check, a small
// deterministic linear congruential sequence (seed 1) and an independent plain evaluation of the rules: a literal
// normal table, its own non-negative residue `((v % p) + p) % p`, its own lit lists, stars, strays and judgement text
// (with the rule variant the clarifications rejected: strays judged before forbidden points), its own enumeration of
// every setting and its own breadth-first search with its own move generation in contract order, written without
// `RingTurns` or the kernel's helpers, so the tests compare two separate evaluations.
//
// Public names (binding for agents B, C and D, brief of R03-G22-01):
// - Levels (each `static func <name>() throws(MoireObservatoryError) -> MoireObservatoryLevel`):
//   `MoireObservatoryFixtures.fxSmall()`, `cxParity()`, `cxForbidden()`, `cxStrays()`, `pair()`, `trio()`, `quad()`,
//   `locked()`, `wide()`, `tight()`; `all()` (all ten, in the order of data-model.md §Fixed levels);
//   `variant(_:targets:forbidden:allowance:start:)` (a re-validated copy, nil if invalid).
// - `LCG` (`init(seed:)`, `next(_ bound:)`); `IndependentSky` (`normals`, `lit`, `stars`, `judgement`, `allSettings`,
//   `reachable`, `shortestCount`, `setting`); `checkPin(_:_:_:sourceLocation:)`.
//
// The ten fixed levels (data-model.md §Fixed levels; layers as (period, rotation, offset); every one valid under
// data-model.md, no start solved — checked with the independent Python model, 2026-12-23):
// - r03-g22-fx-small, the certified fixture (768 settings, one solving: `2/1,0/1,2/1` solved:2; start missing:5.2);
// - r03-g22-cx-parity, counterexample 1 (16 settings, all missing:2.2; certifiedImpossible);
// - r03-g22-cx-forbidden, counterexample 2 (8 forbidden:0.1, 8 missing:2.3; certifiedImpossible);
// - r03-g22-cx-strays, counterexample 3 (8 strays, 8 missing:3.1; start strays:1; certifiedImpossible);
// - r03-g22-pair, r03-g22-trio, r03-g22-quad, r03-g22-locked, r03-g22-wide (491,520 settings, no digest) and
//   r03-g22-tight (every judgement kind, budget 1).
//
// Note on `variant`: a copy whose stored start solves is refused (`startSolved`), so it returns nil. The three
// counterexample variants of tasks.md (cx-parity with target 1.2 and allowance 8, cx-forbidden without its forbidden
// point and allowance 8, cx-strays with allowance 1) solve at their stored starts (model: solved:3, solved:7,
// solved:1); pass `start:` with an unsolved setting, or judge with the overrides of
// ``IndependentSky/judgement(_:_:strayFirst:targets:forbidden:allowance:)``.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

/// Compares `actual` with the pinned value; a pin "RECORD" prints the value and records an Issue instead.
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
    if pinned == "RECORD" {
        print("MoireObservatoryCoreTests pin \(label): \(actual)")
        Issue.record("pin \(label) not pinned yet: \(actual)", sourceLocation: sourceLocation)
    } else {
        #expect(actual == pinned, "pinned \(label)", sourceLocation: sourceLocation)
    }
}

enum MoireObservatoryFixtures {
    typealias Level = MoireObservatoryLevel
    typealias E = MoireObservatoryError

    // MARK: The certified fixture and the counterexamples

    /// r03-g22-fx-small (the certified fixture): sky 8 × 7, layers (2,2,1) (3,7,0) (4,5,3) with l0 locked, targets
    /// 5.2 and 2.5, forbidden 6.5, allowance 2, budget 6. The start `2/1,7/0,5/3` reads missing:5.2 (stars 3.0, 7.2,
    /// 3.6); the only solving setting is `2/1,0/1,2/1` (solved:2, 4 edits by 24 shortest sequences).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g22-fx-small", width: 8, height: 7, periods: [2, 3, 4], rotations: [2, 7, 5],
                  offsets: [1, 0, 3], locked: [0], targetX: [5, 2], targetY: [2, 5], forbiddenX: [6],
                  forbiddenY: [5], allowance: 2, budget: 6)
    }

    /// r03-g22-cx-parity (counterexample 1): sky 4 × 4, layers (2,2,1) (2,3,1) with l0 locked, target 2.2, allowance
    /// 1, budget 3; `certifiedImpossible`. Every setting reads missing:2.2 (l0 never lights an even-sum point).
    static func cxParity() throws(E) -> Level {
        try Level(id: "r03-g22-cx-parity", width: 4, height: 4, periods: [2, 2], rotations: [2, 3], offsets: [1, 1],
                  locked: [0], targetX: [2], targetY: [2], allowance: 1, budget: 3, certifiedImpossible: true)
    }

    /// r03-g22-cx-forbidden (counterexample 2): sky 4 × 4, layers (2,2,1) (2,6,1) with l0 locked, target 2.3,
    /// forbidden 0.1, allowance 0, budget 3; `certifiedImpossible`. 8 settings read forbidden:0.1, 8 missing:2.3.
    static func cxForbidden() throws(E) -> Level {
        try Level(id: "r03-g22-cx-forbidden", width: 4, height: 4, periods: [2, 2], rotations: [2, 6],
                  offsets: [1, 1], locked: [0], targetX: [2], targetY: [3], forbiddenX: [0], forbiddenY: [1],
                  allowance: 0, budget: 3, certifiedImpossible: true)
    }

    /// r03-g22-cx-strays (counterexample 3): sky 4 × 3, layers (2,6,0) (2,5,1) with l0 locked, target 3.1, allowance
    /// 0, budget 3; `certifiedImpossible`. 8 settings read strays (the start strays:1), 8 missing:3.1.
    static func cxStrays() throws(E) -> Level {
        try Level(id: "r03-g22-cx-strays", width: 4, height: 3, periods: [2, 2], rotations: [6, 5], offsets: [0, 1],
                  locked: [0], targetX: [3], targetY: [1], allowance: 0, budget: 3, certifiedImpossible: true)
    }

    // MARK: Further levels

    /// r03-g22-pair: sky 6 × 5, layers (3,3,2) (4,2,2) with l0 locked, targets 4.0 and 2.4, forbidden 4.4, allowance
    /// 1, budget 4. 32 settings, 2 solving (`3/2,1/0` and `3/2,7/0`, solved:1); the start reads missing:4.0.
    static func pair() throws(E) -> Level {
        try Level(id: "r03-g22-pair", width: 6, height: 5, periods: [3, 4], rotations: [3, 2], offsets: [2, 2],
                  locked: [0], targetX: [4, 2], targetY: [0, 4], forbiddenX: [4], forbiddenY: [4], allowance: 1,
                  budget: 4)
    }

    /// r03-g22-trio: sky 9 × 8, layers (2,2,0) (3,4,0) (5,7,3) with l0 locked, targets 8.2, 0.4 and 3.7, forbidden
    /// 6.5 and 3.6, allowance 2, budget 8. 960 settings, 3 solving (solved:0, 4 edits); the start reads missing:8.2.
    static func trio() throws(E) -> Level {
        try Level(id: "r03-g22-trio", width: 9, height: 8, periods: [2, 3, 5], rotations: [2, 4, 7],
                  offsets: [0, 0, 3], locked: [0], targetX: [8, 0, 3], targetY: [2, 4, 7], forbiddenX: [6, 3],
                  forbiddenY: [5, 6], allowance: 2, budget: 8)
    }

    /// r03-g22-quad: sky 10 × 9, layers (2,5,0) (3,6,2) (2,0,0) (4,1,2) with l0 and l2 locked, targets 4.0, 4.2 and
    /// 4.6, forbidden 9.0, 2.1 and 2.3, allowance 2, budget 8. 768 settings, 2 solving (solved:2, 3 edits); the start
    /// reads missing:4.0.
    static func quad() throws(E) -> Level {
        try Level(id: "r03-g22-quad", width: 10, height: 9, periods: [2, 3, 2, 4], rotations: [5, 6, 0, 1],
                  offsets: [0, 2, 0, 2], locked: [0, 2], targetX: [4, 4, 4], targetY: [0, 2, 6],
                  forbiddenX: [9, 2, 2], forbiddenY: [0, 1, 3], allowance: 2, budget: 8)
    }

    /// r03-g22-locked: sky 7 × 7, layers (3,4,2) (2,5,0) (5,7,1) with l0 and l1 locked, targets 4.1 and 4.4,
    /// forbidden 3.4, allowance 1, budget 3. 40 settings, 1 solving (`4/2,5/0,0/1`, solved:0, 1 edit); the start reads
    /// missing:4.1 with 11 moves.
    static func locked() throws(E) -> Level {
        try Level(id: "r03-g22-locked", width: 7, height: 7, periods: [3, 2, 5], rotations: [4, 5, 7],
                  offsets: [2, 0, 1], locked: [0, 1], targetX: [4, 4], targetY: [1, 4], forbiddenX: [3],
                  forbiddenY: [4], allowance: 1, budget: 3)
    }

    /// r03-g22-wide: sky 12 × 12, layers (2,6,0) (3,3,1) (4,7,0) (5,4,0), none locked, targets 3.1, 2.3, 1.5 and 0.7,
    /// forbidden 2.2, 10.7, 11.7 and 2.9, allowance 3, budget 40. 491,520 settings (no judgement digest); the start
    /// reads missing:3.1 with 38 moves.
    static func wide() throws(E) -> Level {
        try Level(id: "r03-g22-wide", width: 12, height: 12, periods: [2, 3, 4, 5], rotations: [6, 3, 7, 4],
                  offsets: [0, 1, 0, 0], locked: [], targetX: [3, 2, 1, 0], targetY: [1, 3, 5, 7],
                  forbiddenX: [2, 10, 11, 2], forbiddenY: [2, 7, 7, 9], allowance: 3, budget: 40)
    }

    /// r03-g22-tight: sky 3 × 4, layers (2,1,0) (4,2,2) with l0 locked, target 1.0, forbidden 0.0 and 2.0, allowance
    /// 0, budget 1. 32 settings (24 missing, 1 forbidden, 5 strays, 2 solved); `1/0,2/3` solved:0, the start `1/0,2/2`
    /// missing:1.0, `1/0,4/0` forbidden:0.0, `1/0,1/2` strays:2.
    static func tight() throws(E) -> Level {
        try Level(id: "r03-g22-tight", width: 3, height: 4, periods: [2, 4], rotations: [1, 2], offsets: [0, 2],
                  locked: [0], targetX: [1], targetY: [0], forbiddenX: [0, 2], forbiddenY: [0, 0], allowance: 0,
                  budget: 1)
    }

    /// The ten fixed levels, in the order of data-model.md §Fixed levels.
    static func all() throws(E) -> [Level] {
        try [fxSmall(), cxParity(), cxForbidden(), cxStrays(), pair(), trio(), quad(), locked(), wide(), tight()]
    }

    /// A re-validated copy of `level` with the given targets, forbidden points, allowance or start setting replaced
    /// (every other field, `certifiedImpossible` included, as stored); nil when the copy is refused (for example
    /// `startSolved`: see the file header).
    static func variant(_ level: Level, targets: [MoirePoint]? = nil, forbidden: [MoirePoint]? = nil,
                        allowance: Int? = nil, start: MoireSetting? = nil) -> Level? {
        let newTargets: [MoirePoint] = targets ?? level.targets
        let newForbidden: [MoirePoint] = forbidden ?? level.forbidden
        var targetX: [Int] = []
        var targetY: [Int] = []
        for point in newTargets {
            targetX.append(point.x)
            targetY.append(point.y)
        }
        var forbiddenX: [Int] = []
        var forbiddenY: [Int] = []
        for point in newForbidden {
            forbiddenX.append(point.x)
            forbiddenY.append(point.y)
        }
        let rotations: [Int] = start?.rotations ?? level.rotations
        let offsets: [Int] = start?.offsets ?? level.offsets
        return try? Level(id: level.id, width: level.width, height: level.height, periods: level.periods,
                          rotations: rotations, offsets: offsets, locked: level.locked, targetX: targetX,
                          targetY: targetY, forbiddenX: forbiddenX, forbiddenY: forbiddenY,
                          allowance: allowance ?? level.allowance, budget: level.budget,
                          certifiedImpossible: level.certifiedImpossible)
    }
}

struct LCG {
    /// The current state.
    var state: UInt64

    /// A sequence starting at `seed` (the tests use seed 1).
    init(seed: UInt64) {
        self.state = seed
    }

    /// The next value in 0 ..< `bound` (bound ≥ 1), from the high 32 bits of the next state.
    mutating func next(_ bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 32) % UInt64(max(bound, 1)))
    }
}

enum IndependentSky {
    /// The literal normal ring, rotation 0 … 7.
    static let normals: [(Int, Int)] = [(1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (-1, 2), (-1, 1), (-2, 1)]

    /// The plain non-negative residue of `value` modulo `period` (period ≥ 1).
    static func residue(_ value: Int, _ period: Int) -> Int {
        ((value % period) + period) % period
    }

    /// The points layer `layer` lights, row-major (scanning rows y, then columns x): those with a·x + b·y + offset ≡ 0
    /// (mod period). [] for a layer outside the level, a missing dial or a rotation outside 0 … 7.
    static func lit(_ level: MoireObservatoryLevel, _ setting: MoireSetting, layer: Int) -> [MoirePoint] {
        if layer < 0 || layer >= level.periods.count { return [] }
        if layer >= setting.rotations.count || layer >= setting.offsets.count { return [] }
        let rotation: Int = setting.rotations[layer]
        if rotation < 0 || rotation > 7 { return [] }
        let a: Int = normals[rotation].0
        let b: Int = normals[rotation].1
        let period: Int = level.periods[layer]
        let offset: Int = setting.offsets[layer]
        var result: [MoirePoint] = []
        for y in 0..<level.height {
            for x in 0..<level.width where residue(a * x + b * y + offset, period) == 0 {
                result.append(MoirePoint(x: x, y: y))
            }
        }
        return result
    }

    /// The points lit by every layer of the level, row-major.
    static func stars(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> [MoirePoint] {
        var lists: [[MoirePoint]] = []
        for layer in 0..<level.periods.count { lists.append(lit(level, setting, layer: layer)) }
        var result: [MoirePoint] = []
        for y in 0..<level.height {
            for x in 0..<level.width {
                let point: MoirePoint = MoirePoint(x: x, y: y)
                var count: Int = 0
                for list in lists where list.contains(point) { count += 1 }
                if count == lists.count { result.append(point) }
            }
        }
        return result
    }

    /// The physical judgement text of `setting` ("solved:k", "missing:x.y", "forbidden:x.y" or "strays:k"; never
    /// "impossible"). `strayFirst` judges too many strays before a lit forbidden point (the rejected variant);
    /// `targets`, `forbidden` and `allowance` replace the level's values when given (unvalidated variants).
    static func judgement(_ level: MoireObservatoryLevel, _ setting: MoireSetting, strayFirst: Bool = false,
                          targets: [MoirePoint]? = nil, forbidden: [MoirePoint]? = nil,
                          allowance: Int? = nil) -> String {
        var targetList: [MoirePoint] = []
        if let given = targets {
            targetList = given
        } else {
            for index in 0..<level.targetX.count {
                targetList.append(MoirePoint(x: level.targetX[index], y: level.targetY[index]))
            }
        }
        var forbiddenList: [MoirePoint] = []
        if let given = forbidden {
            forbiddenList = given
        } else {
            for index in 0..<level.forbiddenX.count {
                forbiddenList.append(MoirePoint(x: level.forbiddenX[index], y: level.forbiddenY[index]))
            }
        }
        let limit: Int = allowance ?? level.allowance
        let shown: [MoirePoint] = stars(level, setting)
        for target in targetList where !shown.contains(target) { return "missing:\(target.x).\(target.y)" }
        var strays: Int = 0
        for point in shown where !targetList.contains(point) { strays += 1 }
        if strayFirst && strays > limit { return "strays:\(strays)" }
        for point in forbiddenList where shown.contains(point) { return "forbidden:\(point.x).\(point.y)" }
        if strays > limit { return "strays:\(strays)" }
        return "solved:\(strays)"
    }

    /// Every setting of the level: locked layers as stored, every free layer (ascending) through rotations 0 … 7 and
    /// offsets 0 … p − 1 in lexicographic product order (the first free layer's rotation most significant, the last
    /// free layer's offset fastest).
    static func allSettings(_ level: MoireObservatoryLevel) -> [MoireSetting] {
        var free: [Int] = []
        for layer in 0..<level.periods.count {
            var isLocked: Bool = false
            for entry in level.locked where entry == layer { isLocked = true }
            if !isLocked { free.append(layer) }
        }
        var result: [MoireSetting] = [MoireSetting(rotations: level.rotations, offsets: level.offsets)]
        for layer in free {
            var next: [MoireSetting] = []
            for setting in result {
                for rotation in 0..<8 {
                    for offset in 0..<level.periods[layer] {
                        var rotations: [Int] = setting.rotations
                        var offsets: [Int] = setting.offsets
                        rotations[layer] = rotation
                        offsets[layer] = offset
                        next.append(MoireSetting(rotations: rotations, offsets: offsets))
                    }
                }
            }
            result = next
        }
        return result
    }

    /// The plain successors of `setting` in contract order: every free layer ascending, rotations 0 … 7 then offsets
    /// 0 … p − 1, the current value skipped.
    static func successors(_ level: MoireObservatoryLevel, _ setting: MoireSetting) -> [MoireSetting] {
        var result: [MoireSetting] = []
        for layer in 0..<level.periods.count {
            var isLocked: Bool = false
            for entry in level.locked where entry == layer { isLocked = true }
            if isLocked { continue }
            for rotation in 0..<8 where rotation != setting.rotations[layer] {
                var rotations: [Int] = setting.rotations
                rotations[layer] = rotation
                result.append(MoireSetting(rotations: rotations, offsets: setting.offsets))
            }
            for offset in 0..<level.periods[layer] where offset != setting.offsets[layer] {
                var offsets: [Int] = setting.offsets
                offsets[layer] = offset
                result.append(MoireSetting(rotations: setting.rotations, offsets: offsets))
            }
        }
        return result
    }

    /// The edit distance of every setting reachable from the stored start (plain breadth-first search with
    /// ``successors(_:_:)``). Meant for levels of a few thousand settings.
    static func reachable(_ level: MoireObservatoryLevel) -> [MoireSetting: Int] {
        let start: MoireSetting = MoireSetting(rotations: level.rotations, offsets: level.offsets)
        var distance: [MoireSetting: Int] = [start: 0]
        var queue: [MoireSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: MoireSetting = queue[head]
            head += 1
            let here: Int = distance[current] ?? 0
            for next in successors(level, current) where distance[next] == nil {
                distance[next] = here + 1
                queue.append(next)
            }
        }
        return distance
    }

    /// The number of shortest edit sequences from the stored start to `target` (0 when it is unreachable).
    static func shortestCount(_ level: MoireObservatoryLevel, to target: MoireSetting) -> Int {
        let start: MoireSetting = MoireSetting(rotations: level.rotations, offsets: level.offsets)
        var distance: [MoireSetting: Int] = [start: 0]
        var ways: [MoireSetting: Int] = [start: 1]
        var queue: [MoireSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: MoireSetting = queue[head]
            head += 1
            let here: Int = distance[current] ?? 0
            let count: Int = ways[current] ?? 0
            for next in successors(level, current) {
                if distance[next] == nil {
                    distance[next] = here + 1
                    ways[next] = 0
                    queue.append(next)
                }
                if distance[next] == here + 1 { ways[next] = (ways[next] ?? 0) + count }
            }
        }
        return ways[target] ?? 0
    }

    /// The setting of a line "r/o,r/o,…" (for example "2/1,0/1,2/1"); an unreadable number reads as −1.
    static func setting(_ line: String) -> MoireSetting {
        var rotations: [Int] = []
        var offsets: [Int] = []
        for pair in line.split(separator: ",", omittingEmptySubsequences: false) {
            let parts: [Substring] = pair.split(separator: "/", omittingEmptySubsequences: false)
            rotations.append(parts.count > 0 ? Int(parts[0]) ?? -1 : -1)
            offsets.append(parts.count > 1 ? Int(parts[1]) ?? -1 : -1)
        }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }
}
