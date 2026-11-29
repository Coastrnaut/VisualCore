// StarlightSurveyorsFixtures — feature 541 (R02-G25-01) T-R02G2501-002 (SC-R02G2501-001 … 004; research R18). Seeded
// constructed Starlight Surveyors levels with known pose sequences, from `SeededRandom(seed: 2_541)`. A fixture draws
// 1 … 4 of the seven zoom settings and a starting one, 1 … 3 turnable gimbals, a start pose (y inside ±12) and a near
// depth 1 … 64; for each of 1 … 3 checkpoints a random walk of 1 … 4 legal turns and zooms (within the budget's reach
// of the start) ending in a lock. For each of the checkpoint's 1 … 2 pairs it chooses a lens (new, or one the
// checkpoint does not use yet), a point inside it, a camera point c* with that projection and depth well beyond near,
// and the designated star w = round(R·c*, S) of the locked pose's basis R; the actual c is recomputed by the kernel.
// Plain stars (0 … 3) are drawn freely; bright stars (0 … 2) are kept only where they glare through no lens in use at
// any locked pose; stars on one ray are not kept (a designated collision drops the candidate). The stars are shuffled
// (pairs remapped), the budget is the walk's actions + 0 … 2, and the real level is built with the "start wins" rule;
// the known sequence is replayed and judged. A candidate that fails is skipped within a bounded loop, so the generator
// stays deterministic. Explicit types, plain loops.
import Foundation
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

/// A seeded level with its known winning pose sequence.
struct StarlightSurveyorsFixture: Sendable {
    /// One step of a known sequence: a turn, a zoom (one action each) or a lock (free).
    enum Step: Sendable, Hashable {
        case turn(StarlightSurveyorsAxis, StarlightSurveyorsStep)
        case zoom(StarlightSurveyorsStep)
        case lock
    }

    /// The level.
    let level: StarlightSurveyorsLevel
    /// The winning locked poses, one per checkpoint, in lock order.
    let locks: [StarlightSurveyorsPose]
    /// The known sequence from the start: turns, zooms and one lock per checkpoint; the commit follows.
    let steps: [Step]

    /// The fixture seed of the feature.
    static let seed: UInt64 = 2_541

    /// The number of actions (turns and zooms) of the known sequence.
    var winningActions: Int {
        var count: Int = 0
        for step in steps where step != .lock { count += 1 }
        return count
    }

    /// The pose at the commit: the last locked pose.
    var finalPose: StarlightSurveyorsPose { locks.last ?? level.start }

    /// `count` fixtures from `seed`, in order (fewer only if the bounded number of draws runs out).
    static func all(count: Int, seed: UInt64 = seed) -> [StarlightSurveyorsFixture] {
        var random = SeededRandom(seed: seed)
        var fixtures: [StarlightSurveyorsFixture] = []
        var draws: Int = 0
        while fixtures.count < count && draws < count * 40 {
            draws += 1
            if let fixture = make(&random, index: fixtures.count) { fixtures.append(fixture) }
        }
        return fixtures
    }

    /// Replays `steps` from the start of `level` under the play's rules (turnable gimbal, y inside ±17, a listed
    /// neighbouring zoom, a checkpoint left to lock, the budget): the final pose, the locks and the actions spent, or
    /// nil at the first illegal step.
    static func walk(_ level: StarlightSurveyorsLevel, _ steps: [Step])
        -> (pose: StarlightSurveyorsPose, locks: [StarlightSurveyorsPose], actions: Int)? {
        var pose: StarlightSurveyorsPose = level.start
        var locks: [StarlightSurveyorsPose] = []
        var actions: Int = 0
        for step in steps {
            switch step {
            case let .turn(axis, direction):
                guard level.turnable.contains(axis), let next = pose.turned(axis, direction) else { return nil }
                guard actions < level.budget else { return nil }
                pose = next
                actions += 1
            case let .zoom(direction):
                guard let index = level.zooms.firstIndex(of: pose.zoom) else { return nil }
                let next: Int = index + direction.rawValue
                guard next >= 0 && next < level.zooms.count, actions < level.budget else { return nil }
                pose = pose.zoomed(level.zooms[next])
                actions += 1
            case .lock:
                guard locks.count < level.checkpoints.count else { return nil }
                locks.append(pose)
            }
        }
        return (pose, locks, actions)
    }

    /// The legal turns and zooms from `pose` (turnable gimbals, y inside ±17, listed neighbouring zooms).
    static func legalSteps(_ pose: StarlightSurveyorsPose, turnable: [StarlightSurveyorsAxis],
                           zooms: [Int]) -> [Step] {
        var steps: [Step] = []
        for axis in turnable {
            for direction in StarlightSurveyorsStep.allCases where pose.turned(axis, direction) != nil {
                steps.append(.turn(axis, direction))
            }
        }
        if let index = zooms.firstIndex(of: pose.zoom) {
            if index > 0 { steps.append(.zoom(.down)) }
            if index + 1 < zooms.count { steps.append(.zoom(.up)) }
        }
        return steps
    }

    /// One fixture, or nil when the draw does not qualify.
    static func make(_ random: inout SeededRandom, index: Int) -> StarlightSurveyorsFixture? {
        typealias Pose = StarlightSurveyorsPose
        typealias Star = StarlightSurveyorsStar
        typealias Lens = StarlightSurveyorsLens
        typealias Pair = StarlightSurveyorsPair
        let sky = StarlightSurveyorsSky.self

        // Zooms, gimbals, start and near.
        var zooms: [Int] = []
        for setting in StarlightSurveyorsLevel.zoomSettings where random.int(0...2) == 0 && zooms.count < 4 {
            zooms.append(setting)
        }
        if zooms.isEmpty { zooms.append(StarlightSurveyorsLevel.zoomSettings[random.int(0...6)]) }
        let zoom: Int = zooms[random.int(0...(zooms.count - 1))]
        var turnable: [StarlightSurveyorsAxis] = []
        for axis in StarlightSurveyorsAxis.allCases where random.int(0...1) == 0 { turnable.append(axis) }
        if turnable.isEmpty { turnable.append(StarlightSurveyorsAxis.allCases[random.int(0...2)]) }
        let start = Pose(x: random.int(0...71), y: random.int(-12...12), z: random.int(0...71), zoom: zoom)
        let near: Int = random.int(1...64)

        // The known walk: per checkpoint 1 … 4 legal turns and zooms, then a lock.
        let checkpointCount: Int = random.int(1...3)
        var steps: [Step] = []
        var locks: [Pose] = []
        var pose: Pose = start
        for _ in 0..<checkpointCount {
            let length: Int = random.int(1...4)
            for _ in 0..<length {
                let legal: [Step] = legalSteps(pose, turnable: turnable, zooms: zooms)
                guard !legal.isEmpty else { break }
                let step: Step = legal[random.int(0...(legal.count - 1))]
                switch step {
                case let .turn(axis, direction):
                    if let next = pose.turned(axis, direction) { pose = next }
                case let .zoom(direction):
                    if let at = zooms.firstIndex(of: pose.zoom) { pose = pose.zoomed(zooms[at + direction.rawValue]) }
                case .lock:
                    break
                }
                steps.append(step)
            }
            steps.append(.lock)
            locks.append(pose)
        }

        // Designated stars and lenses, one star per pair, aimed through a lens at its checkpoint's locked pose.
        var stars: [Star] = []
        var lenses: [Lens] = []
        var checkpoints: [[Pair]] = []
        for k in 0..<checkpointCount {
            let lockPose: Pose = locks[k]
            let r: [[Int]] = sky.basis(lockPose)
            let q: Int = lockPose.zoom
            var pairs: [Pair] = []
            var used: Set<Int> = []
            let pairCount: Int = random.int(1...2)
            for _ in 0..<pairCount {
                // The lens: reuse one this checkpoint does not use yet, or a new distinct one.
                var lensIndex: Int = -1
                if !lenses.isEmpty && random.int(0...2) == 0 {
                    let pick: Int = random.int(0...(lenses.count - 1))
                    if !used.contains(pick) { lensIndex = pick }
                }
                if lensIndex < 0 {
                    let radius: Int = random.int(16...64)
                    let reach: Int = 256 - radius
                    let lens = Lens(x: random.int(-reach...reach), y: random.int(-reach...reach), radius: radius)
                    guard !lenses.contains(lens), lenses.count < 8 else { return nil }
                    lenses.append(lens)
                    lensIndex = lenses.count - 1
                }
                let lens: Lens = lenses[lensIndex]
                // A point inside the lens, a camera point projecting there, and its world direction.
                let spread: Int = lens.radius / 4
                let px: Int = lens.x + random.int(-spread...spread)
                let py: Int = lens.y + random.int(-spread...spread)
                var star: Star?
                var tries: Int = 0
                while star == nil && tries < 8 {
                    tries += 1
                    let depth: Int = random.int(max(near + 64, 256)...700)
                    let target: [Int] = [px * depth / (64 * q), py * depth / (64 * q), depth]
                    var w: [Int] = [0, 0, 0]
                    for i in 0..<3 {
                        var sum: Int = 0
                        for j in 0..<3 { sum += r[i][j] * target[j] }
                        w[i] = sky.rounded(sum, by: sky.scale)
                    }
                    let inRange: Bool = StarlightSurveyorsLevel.coordinates.contains(w[0])
                        && StarlightSurveyorsLevel.coordinates.contains(w[1])
                        && StarlightSurveyorsLevel.coordinates.contains(w[2])
                    if inRange && (w[0] != 0 || w[1] != 0 || w[2] != 0) {
                        star = Star(x: w[0], y: w[1], z: w[2], kind: .designated)
                    }
                }
                guard let designated = star else { return nil }
                for other in stars where StarlightSurveyorsLevel.onOneRay(other, designated) { return nil }
                stars.append(designated)
                used.insert(lensIndex)
                pairs.append(Pair(star: stars.count - 1, lens: lensIndex))
            }
            checkpoints.append(pairs)
        }

        // Plain stars anywhere; bright stars only where they glare through no lens in use at any locked pose.
        var bases: [[[Int]]] = []
        for lockPose in locks { bases.append(sky.basis(lockPose)) }
        let plainCount: Int = random.int(0...3)
        let brightCount: Int = random.int(0...2)
        for extra in 0..<(plainCount + brightCount) {
            let kind: Star.Kind = extra < plainCount ? .plain : .bright
            let candidate = Star(x: random.int(-1024...1024), y: random.int(-1024...1024), z: random.int(-1024...1024),
                                 kind: kind)
            if candidate.x == 0 && candidate.y == 0 && candidate.z == 0 { continue }
            var onRay: Bool = false
            for other in stars where StarlightSurveyorsLevel.onOneRay(other, candidate) { onRay = true }
            if onRay { continue }
            if kind == .bright {
                var glares: Bool = false
                for k in 0..<checkpointCount {
                    let c: StarlightSurveyorsCamera = sky.camera(candidate, basis: bases[k])
                    guard c.z > near else { continue }
                    for pair in checkpoints[k] {
                        let measured: (n: Int, limit: Int) = sky.measure(c, lens: lenses[pair.lens],
                                                                         zoom: locks[k].zoom)
                        if measured.n <= measured.limit { glares = true }
                    }
                }
                if glares { continue }
            }
            stars.append(candidate)
        }

        // Shuffle the stars and remap the pairs.
        var order: [Int] = Array(0..<stars.count)
        var position: Int = order.count - 1
        while position > 0 {
            let swap: Int = random.int(0...position)
            order.swapAt(position, swap)
            position -= 1
        }
        var shuffled: [Star] = []
        var newIndex: [Int] = Array(repeating: 0, count: stars.count)
        for slot in 0..<order.count {
            shuffled.append(stars[order[slot]])
            newIndex[order[slot]] = slot
        }
        var remapped: [[Pair]] = []
        for pairs in checkpoints {
            var line: [Pair] = []
            for pair in pairs { line.append(Pair(star: newIndex[pair.star], lens: pair.lens)) }
            remapped.append(line)
        }

        // The real level, its known sequence replayed and judged.
        var actions: Int = 0
        for step in steps where step != .lock { actions += 1 }
        let budget: Int = min(24, actions + random.int(0...2))
        guard let level = try? StarlightSurveyorsLevel(
            id: "fixture-\(index)", seed: UInt64(index), difficulty: 1 + index % 5, stars: shuffled, lenses: lenses,
            near: near, zooms: zooms, zoom: zoom, start: (x: start.x, y: start.y, z: start.z), turnable: turnable,
            checkpoints: remapped, budget: budget, tutorial: index % 4 == 0) else { return nil }
        guard let replayed = walk(level, steps), replayed.locks == locks else { return nil }
        guard sky.report(level, pose: replayed.pose, locks: replayed.locks).wins else { return nil }
        return StarlightSurveyorsFixture(level: level, locks: locks, steps: steps)
    }
}
