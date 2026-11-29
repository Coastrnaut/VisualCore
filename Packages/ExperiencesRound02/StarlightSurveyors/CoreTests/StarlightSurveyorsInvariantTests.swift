// StarlightSurveyorsInvariantTests — feature 541 (R02-G25-01) T-R02G2501-006 (agent D; FR-R02G2501-012: the source's
// invariants R2-G25-INV-01 … 05 and INV-07 … 10 on Starlight Surveyors), modelled on CrystalQuarryInvariantTests
// (feature 531). Each named test gives a direct boundary example and a seeded check of neighbouring inputs (seed 2,546:
// levels constructed from it, random traces, pauses inserted at random points, an action budget one either side, a
// lock one turn off its checkpoint pose, a bright star one unit either side of a lens rim, a level seed one step on, a
// record removed from a trace, a byte of a stored level changed or the form truncated).
// How each invariant maps onto this kernel (INV-06 content and INV-12 novelty belong to R02-G25-02; INV-11 is
// superseded by the free tier):
// - INV-01 Time: there is no clock; the alignment report of a pose and its locks is the same however often or late it
//   is computed; pauses between actions change no fingerprint and no report; the kernel sources hold no clock or
//   random source.
// - INV-02 Input budget: the turn or zoom that spends the last action is accepted, the next refused `budget`; lock,
//   unlock and commit are still accepted; stage before stale before action before budget; refusals change nothing.
// - INV-03 Goal: a commit wins exactly when every checkpoint is locked and, at every locked pose, every required star
//   is beyond the near depth, inside the viewport and inside its lens and no bright star glares through a lens in use;
//   a level whose start would win is refused.
// - INV-04 Repeatability: replaying the records reproduces every fingerprint and the outcome; a trace with a record
//   removed, or replayed on a level with another seed, is refused `malformed`.
// - INV-05 Undo: undo restores the exact previous fingerprint, from failed too; redo the later one; a won level is
//   final; nothing is undone while paused or when there is nothing to undo; a new action clears redo.
// - INV-07 Failure honesty: every failure has a code, names its checkpoint, star, lens and value truly and has words;
//   each failure is the first one by the judge's order; a failed commit is undoable; the report holds only the
//   player's own pose and locks (no hidden solution).
// - INV-08 Stability: every count, coordinate and measure of the report is bounded and exact (cameras recomputed,
//   N, (d·r)², residuals and errors as reduced fractions); poses stay in range, x and z wrap, y never does.
// - INV-09 Save: stored levels round-trip byte for byte; every truncation and every sampled one-byte edit is refused;
//   a newer schema is named; a stored record trace replays to the same play.
// - INV-10 Renderer purity: the report is a value computed from the pose, the locks and the level's rules only;
//   reading words or descriptions changes nothing; the id, seed, difficulty, budget and tutorial never change it.
// The levels are built here from contract names only (the camera law of contracts/api.md): a pose per checkpoint, a
// designated star w = round(R·c*, S) for a camera point c* well beyond the near depth, the camera recomputed by the
// kernel and a lens placed around its projection. Test data uses explicit types and plain loops (CI type-check rule);
// no clock; each test well under 10 s.
import Foundation
import Testing
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

/// The invariant tests of Starlight Surveyors' rule kernel (FR-R02G2501-012).
@Suite("Starlight Surveyors invariants")
struct StarlightSurveyorsInvariantTests {
    /// A gimbal axis.
    typealias Axis = StarlightSurveyorsAxis
    /// A turn or zoom direction.
    typealias Step = StarlightSurveyorsStep
    /// A pose.
    typealias Pose = StarlightSurveyorsPose
    /// A star.
    typealias Star = StarlightSurveyorsStar
    /// A lens.
    typealias Lens = StarlightSurveyorsLens
    /// A required star–lens pair.
    typealias Pair = StarlightSurveyorsPair
    /// An exact fraction.
    typealias Fraction = StarlightSurveyorsFraction
    /// A camera point.
    typealias Camera = StarlightSurveyorsCamera
    /// A viewport edge.
    typealias Edge = StarlightSurveyorsEdge
    /// A checkpoint report.
    typealias CheckpointReport = StarlightSurveyorsCheckpointReport
    /// An alignment report.
    typealias Report = StarlightSurveyorsReport
    /// A failure.
    typealias Failure = StarlightSurveyorsFailure
    /// The sky (projection and judge).
    typealias Sky = StarlightSurveyorsSky
    /// A level.
    typealias Level = StarlightSurveyorsLevel
    /// A play.
    typealias Play = StarlightSurveyorsPlay
    /// An action.
    typealias Action = StarlightSurveyorsAction
    /// A record.
    typealias Record = StarlightSurveyorsRecord
    /// A refusal.
    typealias Refusal = StarlightSurveyorsError

    /// A level built from the invariant seed with its known winning actions.
    struct Sample: Sendable {
        /// The level.
        let level: Level
        /// The known winning actions (turns, zooms and locks), the commit excluded.
        let actions: [Action]
        /// How many of ``actions`` spend an action of the budget.
        let spends: Int
    }

    /// The invariant (neighbouring-input) seed.
    static let seed: UInt64 = 2_546

    /// A fingerprint that is never the current one.
    static let staleFingerprint: String = String(repeating: "0", count: 64)

    /// The seven zoom settings in quarters.
    static let quarters: [Int] = [4, 5, 6, 8, 10, 12, 16]

    /// How many samples the invariant seed builds.
    static let sampleCount: Int = 12

    /// The samples of the invariant seed (computed once).
    static let samples: [Sample] = makeSamples(count: sampleCount, seed: seed)

    /// The hand level's known winning actions: four turns of gimbal x down (20° to 0°), then the lock.
    static let winning: [Action] = [.turn(.x, .down), .turn(.x, .down), .turn(.x, .down), .turn(.x, .down), .lock]

    // MARK: Helpers

    /// The square of `n`.
    static func sq(_ n: Int) -> Int { n * n }

    /// `n / d` rounded half away from zero (`d` > 0, any parity).
    static func nearest(_ n: Int, _ d: Int) -> Int {
        let magnitude: Int = (2 * abs(n) + d) / (2 * d)
        return n < 0 ? -magnitude : magnitude
    }

    /// An angle in steps reduced to 0 … 71.
    static func wrap(_ angle: Int) -> Int { ((angle % 72) + 72) % 72 }

    /// The hand level: a designated star straight ahead at (0, 0, 512) (star 1) and a second star at (`bright`, 0,
    /// 512), bright (star 2), or a plain star when `bright` is nil; one lens (0, 0) of radius 16; zooms 1× and 2×,
    /// starting at 1×; one checkpoint (star 1 through lens 1). At pose (0, 0, 0) the basis is 16384·I and c = w, so
    /// the known actions win; a bright star at x 32 lies exactly on the lens rim (N = (d·r)²) and glares.
    static func hand(startX: Int = 4, startY: Int = 0, turnable: [Axis] = [.x], near: Int = 16, bright: Int? = 40,
                     budget: Int = 6, seed: UInt64 = 1, tutorial: Bool = false) throws -> Level {
        var stars: [Star] = [Star(x: 0, y: 0, z: 512, kind: .designated)]
        if let bright {
            stars.append(Star(x: bright, y: 0, z: 512, kind: .bright))
        } else {
            stars.append(Star(x: 300, y: 300, z: 300, kind: .plain))
        }
        let lenses: [Lens] = [Lens(x: 0, y: 0, radius: 16)]
        let checkpoints: [[Pair]] = [[Pair(star: 0, lens: 0)]]
        return try Level(id: "invariant-hand", seed: seed, difficulty: 1, stars: stars, lenses: lenses, near: near,
                         zooms: [4, 8], zoom: 4, start: (x: startX, y: startY, z: 0), turnable: turnable,
                         checkpoints: checkpoints, budget: budget, tutorial: tutorial)
    }

    /// `level` with the given values replaced (refused `.level` only for a value out of range).
    static func rebuilt(_ level: Level, id: String? = nil, seed: UInt64? = nil, difficulty: Int? = nil,
                        budget: Int? = nil, tutorial: Bool? = nil) throws -> Level {
        try Level(id: id ?? level.id, seed: seed ?? level.seed, difficulty: difficulty ?? level.difficulty,
                  stars: level.stars, lenses: level.lenses, near: level.near, zooms: level.zooms, zoom: level.zoom,
                  start: (x: level.start.x, y: level.start.y, z: level.start.z), turnable: level.turnable,
                  checkpoints: level.checkpoints, budget: budget ?? level.budget, tutorial: tutorial ?? level.tutorial)
    }

    /// A play of `level` moved to `playing` (begin, and dismissTutorial when the level has one).
    static func playing(_ level: Level) throws -> Play {
        var play: Play = Play(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// The play of `level` after `actions` (each expected to be accepted).
    static func played(_ level: Level, _ actions: [Action]) throws -> Play {
        var play: Play = try playing(level)
        for action in actions { try play.apply(action, expecting: play.fingerprint) }
        return play
    }

    /// The refusal `body` throws, or nil when it is accepted (an error of another type is reported as malformed).
    static func refusal(_ body: () throws -> Void) -> Refusal? {
        do {
            try body()
            return nil
        } catch let refused as Refusal {
            return refused
        } catch {
            return .malformed("not a refusal: \(error)")
        }
    }

    /// Whether `refused` is a `.malformed` refusal (its reason text is the kernel's own).
    static func isMalformed(_ refused: Refusal?) -> Bool {
        if case .malformed? = refused { return true }
        return false
    }

    /// Whether `refused` is a `.level` refusal.
    static func isLevel(_ refused: Refusal?) -> Bool {
        if case .level? = refused { return true }
        return false
    }

    /// Whether `refused` is an `.action` refusal.
    static func isAction(_ refused: Refusal?) -> Bool {
        if case .action? = refused { return true }
        return false
    }

    /// Whether `action` spends one action of the budget (turn and zoom).
    static func spends(_ action: Action) -> Bool {
        switch action {
        case .turn, .zoom: return true
        case .lock, .unlock, .commit: return false
        }
    }

    /// The turns and zooms from `from` to `to` (x, then y, then z by the shorter way round, then zoom along `zooms`).
    static func path(from: Pose, to: Pose, zooms: [Int]) -> [Action] {
        var actions: [Action] = []
        let dx: Int = wrap(to.x - from.x)
        if dx <= 36 {
            for _ in 0..<dx { actions.append(.turn(.x, .up)) }
        } else {
            for _ in 0..<(72 - dx) { actions.append(.turn(.x, .down)) }
        }
        let dy: Int = to.y - from.y
        for _ in 0..<abs(dy) { actions.append(.turn(.y, dy > 0 ? .up : .down)) }
        let dz: Int = wrap(to.z - from.z)
        if dz <= 36 {
            for _ in 0..<dz { actions.append(.turn(.z, .up)) }
        } else {
            for _ in 0..<(72 - dz) { actions.append(.turn(.z, .down)) }
        }
        let a: Int = zooms.firstIndex(of: from.zoom) ?? 0
        let b: Int = zooms.firstIndex(of: to.zoom) ?? 0
        for _ in 0..<abs(b - a) { actions.append(.zoom(b > a ? .up : .down)) }
        return actions
    }

    /// A designated star whose camera point at `pose` is (about) `camera`: w = round(R·c*, S); nil when out of range.
    static func designatedStar(towards camera: [Int], at pose: Pose) -> Star? {
        let basis: [[Int]] = Sky.basis(pose)
        var w: [Int] = [0, 0, 0]
        for i in 0..<3 {
            var sum: Int = 0
            for j in 0..<3 { sum += basis[i][j] * camera[j] }
            w[i] = Sky.rounded(sum, by: Sky.scale)
        }
        for value in w where abs(value) > 1024 { return nil }
        if w[0] == 0 && w[1] == 0 && w[2] == 0 { return nil }
        return Star(x: w[0], y: w[1], z: w[2], kind: .designated)
    }

    /// A lens of `radius` centred on `star`'s projection at `pose` (the camera recomputed by the kernel); nil when the
    /// star is not well beyond `near`, the lens would leave the viewport or the star would not lie inside it.
    static func lens(around star: Star, at pose: Pose, near: Int, radius: Int) -> Lens? {
        let c: Camera = Sky.camera(star, basis: Sky.basis(pose))
        let d: Int = c.z
        let q: Int = pose.zoom
        if d <= near + 32 { return nil }
        let lx: Int = nearest(64 * q * c.x, d)
        let ly: Int = nearest(64 * q * c.y, d)
        if abs(lx) + radius > 256 || abs(ly) + radius > 256 { return nil }
        let n: Int = sq(64 * q * c.x - d * lx) + sq(64 * q * c.y - d * ly)
        if n > sq(d * radius) { return nil }
        return Lens(x: lx, y: ly, radius: radius)
    }

    /// One sample from `random`, or nil when the candidate is refused (the caller retries).
    static func makeSample(index: Int, _ random: inout SeededRandom) -> Sample? {
        let first: Int = random.int(0...4)
        let zooms: [Int] = Array(quarters[first...(first + 2)])
        let zoom: Int = zooms[random.int(0...2)]
        let start: Pose = Pose(x: random.int(0...71), y: random.int(-10...10), z: random.int(0...71), zoom: zoom)
        let near: Int = random.int(16...128)
        let count: Int = random.int(1...3)
        var stars: [Star] = []
        var lenses: [Lens] = []
        var checkpoints: [[Pair]] = []
        var actions: [Action] = []
        var previous: Pose = start
        for k in 0..<count {
            var dx: Int = random.int(-2...2)
            let dy: Int = random.int(-2...2)
            let dz: Int = random.int(-2...2)
            if k == 0 && dx == 0 && dy == 0 && dz == 0 { dx = 1 }
            let zoomIndex: Int = min(2, max(0, (zooms.firstIndex(of: previous.zoom) ?? 0) + random.int(-1...1)))
            let pose: Pose = Pose(x: wrap(previous.x + dx), y: min(17, max(-17, previous.y + dy)),
                                  z: wrap(previous.z + dz), zoom: zooms[zoomIndex])
            let depth: Int = random.int(400...900)
            let spread: Int = depth / 10
            let target: [Int] = [random.int(-spread...spread), random.int(-spread...spread), depth]
            guard let star = designatedStar(towards: target, at: pose) else { return nil }
            guard let lens = lens(around: star, at: pose, near: near, radius: random.int(8...24)) else { return nil }
            stars.append(star)
            lenses.append(lens)
            checkpoints.append([Pair(star: k, lens: k)])
            actions.append(contentsOf: path(from: previous, to: pose, zooms: zooms))
            actions.append(.lock)
            previous = pose
        }
        let plains: Int = random.int(1...2)
        for _ in 0..<plains {
            let star: Star = Star(x: random.int(-1024...1024), y: random.int(-1024...1024),
                                  z: random.int(-1024...1024), kind: .plain)
            if star.x == 0 && star.y == 0 && star.z == 0 { return nil }
            stars.append(star)
        }
        var spent: Int = 0
        for action in actions where spends(action) { spent += 1 }
        if spent < 1 || spent > 24 { return nil }
        let budget: Int = min(24, spent + random.int(0...2))
        let levelSeed: UInt64 = UInt64(random.int(1...999_999))
        let difficulty: Int = random.int(1...5)
        let tutorial: Bool = random.int(0...1) == 0
        let level: Level? = try? Level(id: "invariant-\(index)", seed: levelSeed, difficulty: difficulty,
                                       stars: stars, lenses: lenses, near: near, zooms: zooms, zoom: zoom,
                                       start: (x: start.x, y: start.y, z: start.z), turnable: Axis.allCases,
                                       checkpoints: checkpoints, budget: budget, tutorial: tutorial)
        guard let level else { return nil }
        return Sample(level: level, actions: actions, spends: spent)
    }

    /// `count` samples from `seed`, each with bounded retries (a refused candidate, for instance one whose start pose
    /// already wins, is skipped).
    static func makeSamples(count: Int, seed: UInt64) -> [Sample] {
        var random: SeededRandom = SeededRandom(seed: seed)
        var samples: [Sample] = []
        var attempts: Int = 0
        while samples.count < count && attempts < count * 64 {
            attempts += 1
            if let sample = makeSample(index: samples.count, &random) { samples.append(sample) }
        }
        return samples
    }

    /// A random planning action (it may be refused); never the commit.
    static func randomAction(_ random: inout SeededRandom) -> Action {
        let roll: Int = random.int(0...9)
        let step: Step = random.int(0...1) == 0 ? .down : .up
        if roll <= 5 { return .turn(Axis.allCases[random.int(0...2)], step) }
        if roll == 6 { return .zoom(step) }
        if roll <= 8 { return .lock }
        return .unlock
    }

    /// A seeded trace on `level`: `count` random planning actions, undos and redos (refusals ignored), then the commit
    /// when `commit`.
    static func randomTrace(_ level: Level, _ random: inout SeededRandom, count: Int, commit: Bool) throws -> Play {
        var play: Play = try playing(level)
        for _ in 0..<count {
            let roll: Int = random.int(0...9)
            if roll == 8 {
                try? play.undo()
            } else if roll == 9 {
                try? play.redo()
            } else {
                let action: Action = randomAction(&random)
                try? play.apply(action, expecting: play.fingerprint)
            }
        }
        if commit { try play.apply(.commit, expecting: play.fingerprint) }
        return play
    }

    /// The aperture or glare allowance r²/256² of lens `lens`.
    static func allowed(_ level: Level, lens: Int) -> Fraction {
        let r: Int = level.lenses[lens].radius
        return Fraction(r * r, 65_536)
    }

    /// The first failure by the judge's order, computed from the report's pair and glare entries: locked checkpoints in
    /// lock order, pairs in level order (depth, edge, aperture), then glare, then an unfinished checkpoint.
    static func expectedFailure(_ level: Level, _ report: Report, locks: Int) -> Failure? {
        for checkpoint in report.checkpoints {
            let k: Int = checkpoint.checkpoint
            for pair in checkpoint.pairs {
                if !pair.projected {
                    return .depth(checkpoint: k, star: pair.star, depth: pair.camera.z, near: level.near)
                }
                if !pair.insideViewport, let edge = pair.edge, let overshoot = pair.overshoot {
                    return .edge(checkpoint: k, star: pair.star, edge: edge, overshoot: overshoot)
                }
                if !pair.insideLens {
                    return .aperture(checkpoint: k, star: pair.star, lens: pair.lens, residual: pair.residual,
                                     allowed: allowed(level, lens: pair.lens))
                }
            }
            if let glare = checkpoint.glare.first {
                return .glare(checkpoint: k, star: glare.star, lens: glare.lens, residual: glare.residual,
                              allowed: allowed(level, lens: glare.lens))
            }
        }
        if locks < level.checkpoints.count {
            return .unfinished(checkpoint: locks, locked: locks, total: level.checkpoints.count)
        }
        return nil
    }

    /// The goal computed independently of the judge's failure: every checkpoint locked and, at every locked pose,
    /// every pair projected, inside the viewport and inside its lens with no glare.
    static func goalReached(_ level: Level, _ report: Report, locks: Int) -> Bool {
        if locks != level.checkpoints.count { return false }
        for checkpoint in report.checkpoints {
            for pair in checkpoint.pairs where !(pair.projected && pair.insideViewport && pair.insideLens) {
                return false
            }
            if !checkpoint.glare.isEmpty { return false }
        }
        return true
    }

    /// Asserts that every pair and glare entry of `checkpoint` is exactly the camera law of contracts/api.md applied
    /// to its pose: the camera recomputed, the projected flag, viewport, edge, overshoot, position, N, (d·r)²,
    /// residual, error and lens verdict; glare for every projected bright star inside a lens in use, by star then
    /// pair order.
    static func assertExact(_ level: Level, _ checkpoint: CheckpointReport,
                            sourceLocation: SourceLocation = #_sourceLocation) {
        let k: Int = checkpoint.checkpoint
        guard k >= 0 && k < level.checkpoints.count else {
            Issue.record("checkpoint \(k) out of range", sourceLocation: sourceLocation)
            return
        }
        let pairs: [Pair] = level.checkpoints[k]
        #expect(checkpoint.pairs.count == pairs.count, sourceLocation: sourceLocation)
        let basis: [[Int]] = Sky.basis(checkpoint.pose)
        let q: Int = checkpoint.pose.zoom
        for index in 0..<min(pairs.count, checkpoint.pairs.count) {
            let pair: StarlightSurveyorsPairReport = checkpoint.pairs[index]
            #expect(pair.checkpoint == k && pair.pair == index, sourceLocation: sourceLocation)
            #expect(pair.star == pairs[index].star && pair.lens == pairs[index].lens, sourceLocation: sourceLocation)
            let c: Camera = Sky.camera(level.stars[pairs[index].star], basis: basis)
            #expect(pair.camera == c, sourceLocation: sourceLocation)
            #expect(abs(c.x) <= 2048 && abs(c.y) <= 2048 && abs(c.z) <= 2048, sourceLocation: sourceLocation)
            let d: Int = c.z
            let lens: Lens = level.lenses[pairs[index].lens]
            #expect(pair.projected == (d > level.near), sourceLocation: sourceLocation)
            if d > level.near {
                let inside: Bool = q * abs(c.x) <= 4 * d && q * abs(c.y) <= 4 * d
                #expect(pair.insideViewport == inside, sourceLocation: sourceLocation)
                if inside {
                    #expect(pair.edge == nil && pair.overshoot == nil, sourceLocation: sourceLocation)
                } else if q * abs(c.x) > 4 * d {
                    #expect(pair.edge == (c.x > 0 ? Edge.right : Edge.left), sourceLocation: sourceLocation)
                    #expect(pair.overshoot == Fraction(q * abs(c.x) - 4 * d, 4 * d), sourceLocation: sourceLocation)
                } else {
                    #expect(pair.edge == (c.y > 0 ? Edge.top : Edge.bottom), sourceLocation: sourceLocation)
                    #expect(pair.overshoot == Fraction(q * abs(c.y) - 4 * d, 4 * d), sourceLocation: sourceLocation)
                }
                #expect(pair.u == Fraction(q * c.x, 4 * d), sourceLocation: sourceLocation)
                #expect(pair.v == Fraction(q * c.y, 4 * d), sourceLocation: sourceLocation)
                let n: Int = sq(64 * q * c.x - d * lens.x) + sq(64 * q * c.y - d * lens.y)
                let limit: Int = sq(d * lens.radius)
                let scale: Int = sq(256 * d)
                #expect(pair.n == n && pair.limit == limit, sourceLocation: sourceLocation)
                #expect(pair.residual == Fraction(n, scale), sourceLocation: sourceLocation)
                #expect(pair.error == Fraction(max(0, n - limit), scale), sourceLocation: sourceLocation)
                #expect(pair.insideLens == (n <= limit), sourceLocation: sourceLocation)
                #expect((pair.error == Fraction(0, 1)) == pair.insideLens, sourceLocation: sourceLocation)
            } else {
                #expect(pair.u == nil && pair.v == nil, sourceLocation: sourceLocation)
                #expect(pair.n == 0 && !pair.insideLens, sourceLocation: sourceLocation)
                #expect(pair.residual == Fraction(0, 1) && pair.error == Fraction(0, 1), sourceLocation: sourceLocation)
            }
        }
        var expectedGlare: [[Int]] = []
        for b in 0..<level.stars.count where level.stars[b].kind == .bright {
            let c: Camera = Sky.camera(level.stars[b], basis: basis)
            let d: Int = c.z
            if d <= level.near { continue }
            for pair in pairs {
                let lens: Lens = level.lenses[pair.lens]
                let n: Int = sq(64 * q * c.x - d * lens.x) + sq(64 * q * c.y - d * lens.y)
                let limit: Int = sq(d * lens.radius)
                if n <= limit { expectedGlare.append([b, pair.lens, n, limit, sq(256 * d)]) }
            }
        }
        #expect(checkpoint.glare.count == expectedGlare.count, sourceLocation: sourceLocation)
        for index in 0..<min(checkpoint.glare.count, expectedGlare.count) {
            let glare: StarlightSurveyorsGlare = checkpoint.glare[index]
            let wanted: [Int] = expectedGlare[index]
            #expect(glare.checkpoint == k && glare.star == wanted[0] && glare.lens == wanted[1],
                    sourceLocation: sourceLocation)
            #expect(glare.n == wanted[2] && glare.limit == wanted[3], sourceLocation: sourceLocation)
            #expect(glare.residual == Fraction(wanted[2], wanted[4]), sourceLocation: sourceLocation)
        }
    }

    /// Asserts that `play`'s report is bounded and exact: one entry per lock with the lock's pose, the preview at the
    /// current pose against the next checkpoint, every entry exact, the failure the first by the judge's order, the
    /// report equal to a fresh computation, poses in range and the action count inside the budget.
    static func assertBounded(_ play: Play, sourceLocation: SourceLocation = #_sourceLocation) {
        let level: Level = play.level
        let report: Report = play.report
        #expect(play.locks.count <= level.checkpoints.count, sourceLocation: sourceLocation)
        #expect(report.checkpoints.count == play.locks.count, sourceLocation: sourceLocation)
        for index in 0..<min(report.checkpoints.count, play.locks.count) {
            let checkpoint: CheckpointReport = report.checkpoints[index]
            #expect(checkpoint.checkpoint == index && checkpoint.locked, sourceLocation: sourceLocation)
            #expect(checkpoint.pose == play.locks[index], sourceLocation: sourceLocation)
            assertExact(level, checkpoint, sourceLocation: sourceLocation)
        }
        if play.locks.count < level.checkpoints.count {
            if let preview = report.preview {
                #expect(preview.checkpoint == play.locks.count && !preview.locked, sourceLocation: sourceLocation)
                #expect(preview.pose == play.pose, sourceLocation: sourceLocation)
                assertExact(level, preview, sourceLocation: sourceLocation)
            } else {
                Issue.record("no preview with a checkpoint left", sourceLocation: sourceLocation)
            }
        } else {
            #expect(report.preview == nil, sourceLocation: sourceLocation)
        }
        #expect(report.failure == expectedFailure(level, report, locks: play.locks.count),
                sourceLocation: sourceLocation)
        #expect(report.wins == (report.failure == nil), sourceLocation: sourceLocation)
        #expect(report == Sky.report(level, pose: play.pose, locks: play.locks), sourceLocation: sourceLocation)
        var poses: [Pose] = play.locks
        poses.append(play.pose)
        for pose in poses {
            #expect((0...71).contains(pose.x) && (-17...17).contains(pose.y) && (0...71).contains(pose.z),
                    sourceLocation: sourceLocation)
            #expect(level.zooms.contains(pose.zoom), sourceLocation: sourceLocation)
        }
        #expect((0...level.budget).contains(play.actionsSpent), sourceLocation: sourceLocation)
        #expect(play.actionsLeft == level.budget - play.actionsSpent, sourceLocation: sourceLocation)
    }

    /// Asserts that `failure` of `report` (a play with `locks` locks on `level`) is honest: its code is one of the
    /// four, it is the first failure by the judge's order, it names its checkpoint, star, lens and value as the report
    /// holds them, and its words name the star (or the checkpoint).
    static func assertHonest(_ failure: Failure, _ level: Level, _ report: Report, locks: Int,
                             sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(["viewport", "aperture", "glare", "unfinished"].contains(failure.code), sourceLocation: sourceLocation)
        #expect(failure == expectedFailure(level, report, locks: locks), sourceLocation: sourceLocation)
        let words: String = level.failureDescription(failure)
        #expect(!words.isEmpty, sourceLocation: sourceLocation)
        switch failure {
        case let .depth(checkpoint, star, depth, near):
            #expect(failure.code == "viewport" && near == level.near && depth <= near, sourceLocation: sourceLocation)
            #expect(words.contains("star \(star + 1)"), "\(words)", sourceLocation: sourceLocation)
            #expect(checkpoint < locks, sourceLocation: sourceLocation)
        case let .edge(checkpoint, star, _, overshoot):
            #expect(failure.code == "viewport" && overshoot > Fraction(0, 1), sourceLocation: sourceLocation)
            #expect(words.contains("star \(star + 1)"), "\(words)", sourceLocation: sourceLocation)
            #expect(checkpoint < locks, sourceLocation: sourceLocation)
        case let .aperture(checkpoint, star, lens, residual, limit):
            #expect(failure.code == "aperture" && residual > limit, sourceLocation: sourceLocation)
            #expect(limit == allowed(level, lens: lens), sourceLocation: sourceLocation)
            #expect(words.contains("star \(star + 1)"), "\(words)", sourceLocation: sourceLocation)
            #expect(checkpoint < locks, sourceLocation: sourceLocation)
        case let .glare(checkpoint, star, lens, residual, limit):
            #expect(failure.code == "glare" && residual <= limit, sourceLocation: sourceLocation)
            #expect(level.stars[star].kind == .bright, sourceLocation: sourceLocation)
            #expect(limit == allowed(level, lens: lens), sourceLocation: sourceLocation)
            #expect(words.contains("star \(star + 1)"), "\(words)", sourceLocation: sourceLocation)
            #expect(checkpoint < locks, sourceLocation: sourceLocation)
        case let .unfinished(checkpoint, locked, total):
            #expect(failure.code == "unfinished" && checkpoint == locks && locked == locks,
                    sourceLocation: sourceLocation)
            #expect(total == level.checkpoints.count, sourceLocation: sourceLocation)
            #expect(words.contains("checkpoint \(checkpoint + 1)"), "\(words)", sourceLocation: sourceLocation)
        }
    }

    // MARK: INV-01 Time

    /// There is no clock: the report of a pose and its locks is the same however often or late it is computed;
    /// pauses between actions change no fingerprint and no report; the kernel sources read no clock and no random
    /// source.
    @Test func testStarlightSurveyorsTimeBoundary() throws {
        let level: Level = try Self.hand()
        let origin: Pose = Pose(x: 0, y: 0, z: 0, zoom: 4)
        let expected: Report = Sky.report(level, pose: origin, locks: [origin])
        #expect(expected.wins)
        var play: Play = try Self.played(level, Self.winning)
        let fingerprint: String = play.fingerprint
        #expect(play.report == expected)
        // However often or late: a hundred recomputations, pauses and reads in between change nothing.
        for _ in 0..<100 {
            #expect(Sky.report(level, pose: origin, locks: [origin]) == expected)
            #expect(level.startReport == Sky.report(level, pose: level.start, locks: []))
            try play.handle(.pause)
            try play.handle(.resume)
            #expect(play.fingerprint == fingerprint)
            #expect(play.report == expected)
        }
        #expect(play.records.count == 1 + Self.winning.count + 200)
        try play.apply(.commit, expecting: play.fingerprint)
        #expect(play.stage == .won)
        // The kernel sources read no clock and no random source.
        let core: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core")
        let names: [String] = try FileManager.default.contentsOfDirectory(atPath: core.path).sorted()
        let forbidden: [String] = ["Da" + "te()", "Da" + "te.now", "CFAbsolute" + "Time", "Dispatch" + "Time",
                                   "Continuous" + "Clock", "Suspending" + "Clock", "CACurrent" + "MediaTime",
                                   "system" + "Uptime", "Time" + "Interval", "CADisplay" + "Link",
                                   "SystemRandom" + "NumberGenerator", ".rand" + "om("]
        var scanned: Int = 0
        for name in names where name.hasSuffix(".swift") {
            let text: String = try String(contentsOf: core.appendingPathComponent(name), encoding: .utf8)
            scanned += 1
            for token in forbidden {
                #expect(!text.contains(token), "\(name) holds \(token)")
            }
        }
        #expect(scanned >= 4)
        // Neighbouring inputs: a prefix of the known actions, played straight and with pauses at random points.
        #expect(Self.samples.count == Self.sampleCount, "seed 2_546 built too few samples")
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var compared: Int = 0
        for sample in Self.samples {
            let p: Int = random.int(0...sample.actions.count)
            var straight: Play = try Self.playing(sample.level)
            var paused: Play = try Self.playing(sample.level)
            var pauses: Int = 0
            for index in 0..<p {
                try straight.apply(sample.actions[index], expecting: straight.fingerprint)
                if random.int(0...1) == 0 {
                    try paused.handle(.pause)
                    try paused.handle(.resume)
                    pauses += 1
                }
                try paused.apply(sample.actions[index], expecting: paused.fingerprint)
            }
            #expect(paused.fingerprint == straight.fingerprint)
            #expect(paused.report == straight.report)
            #expect(paused.records.count == straight.records.count + 2 * pauses)
            #expect(straight.report == Sky.report(sample.level, pose: straight.pose, locks: straight.locks))
            let predicted: Bool = straight.report.wins
            try straight.apply(.commit, expecting: straight.fingerprint)
            try paused.apply(.commit, expecting: paused.fingerprint)
            #expect(paused.fingerprint == straight.fingerprint)
            #expect(paused.stage == straight.stage)
            #expect((straight.stage == .won) == predicted)
            if p == sample.actions.count { #expect(straight.stage == .won, "\(sample.level.id)") }
            compared += 1
        }
        #expect(compared == Self.samples.count)
    }

    // MARK: INV-02 Input budget

    /// The turn or zoom that spends the last action is accepted, the next refused `budget`; lock, unlock and commit
    /// are still accepted; stage, stale and action refusals come first; a refusal changes nothing.
    @Test func testStarlightSurveyorsInputbudgetBoundary() throws {
        let level: Level = try Self.hand(budget: 4)
        var play: Play = try Self.played(level, Array(Self.winning.dropLast()))
        #expect(play.actionsSpent == 4)
        #expect(play.actionsLeft == 0)
        let before: Play = play
        let turn: Refusal? = Self.refusal { try play.apply(.turn(.x, .up), expecting: play.fingerprint) }
        #expect(turn == .budget)
        let zoom: Refusal? = Self.refusal { try play.apply(.zoom(.up), expecting: play.fingerprint) }
        #expect(zoom == .budget)
        let axis: Refusal? = Self.refusal { try play.apply(.turn(.y, .up), expecting: play.fingerprint) }
        #expect(axis == .action("axis"))
        let low: Refusal? = Self.refusal { try play.apply(.zoom(.down), expecting: play.fingerprint) }
        #expect(low == .action("zoom"))
        let unlock: Refusal? = Self.refusal { try play.apply(.unlock, expecting: play.fingerprint) }
        #expect(unlock == .action("unlock"))
        let stale: Refusal? = Self.refusal { try play.apply(.turn(.y, .up), expecting: Self.staleFingerprint) }
        #expect(stale == .stale)
        var paused: Play = play
        try paused.handle(.pause)
        let stage: Refusal? = Self.refusal { try paused.apply(.turn(.y, .up), expecting: Self.staleFingerprint) }
        #expect(stage == .stage)
        #expect(play == before)
        // Lock and unlock spend nothing; a lock with every checkpoint locked is refused; the commit never checks the
        // budget.
        try play.apply(.lock, expecting: play.fingerprint)
        let again: Refusal? = Self.refusal { try play.apply(.lock, expecting: play.fingerprint) }
        #expect(again == .action("lock"))
        try play.apply(.unlock, expecting: play.fingerprint)
        try play.apply(.lock, expecting: play.fingerprint)
        #expect(play.actionsSpent == 4)
        try play.apply(.commit, expecting: play.fingerprint)
        #expect(play.stage == .won)
        #expect(play.actionsSpent == 4)
        // Gimbal y never passes ±17: the turn up at 17 is refused `range`, the turn down accepted.
        var high: Play = try Self.playing(try Self.hand(startY: 17, turnable: [.x, .y], budget: 24))
        let range: Refusal? = Self.refusal { try high.apply(.turn(.y, .up), expecting: high.fingerprint) }
        #expect(range == .action("range"))
        try high.apply(.turn(.y, .down), expecting: high.fingerprint)
        #expect(high.pose.y == 16)
        // Neighbouring inputs: budgets b − 1, b and b + 1 with turns up and down alternating; the k-th turn is
        // accepted exactly when k ≤ budget; the known actions under a budget one below their count stop at the last
        // spend.
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var checked: Int = 0
        for sample in Self.samples {
            let b: Int = random.int(2...23)
            for budget in [b - 1, b, b + 1] {
                let probe: Level = try Self.rebuilt(sample.level, budget: budget)
                var toggle: Play = try Self.playing(probe)
                for k in 1...(b + 1) {
                    let spent: Int = toggle.actionsSpent
                    let action: Action = .turn(.x, k % 2 == 0 ? .down : .up)
                    let refused: Refusal? = Self.refusal { try toggle.apply(action, expecting: toggle.fingerprint) }
                    if k <= budget {
                        #expect(refused == nil)
                        #expect(toggle.actionsSpent == spent + 1)
                    } else {
                        #expect(refused == .budget)
                        #expect(toggle.actionsSpent == spent)
                    }
                }
                let lock: Refusal? = Self.refusal { try toggle.apply(.lock, expecting: toggle.fingerprint) }
                let unlock: Refusal? = Self.refusal { try toggle.apply(.unlock, expecting: toggle.fingerprint) }
                let commit: Refusal? = Self.refusal { try toggle.apply(.commit, expecting: toggle.fingerprint) }
                #expect(lock == nil && unlock == nil && commit == nil)
            }
            let exact: Int = sample.spends
            for budget in [exact - 1, exact] where budget >= 1 {
                let probe: Level = try Self.rebuilt(sample.level, budget: budget)
                var known: Play = try Self.playing(probe)
                for action in sample.actions {
                    let full: Bool = known.actionsSpent == budget
                    let refused: Refusal? = Self.refusal { try known.apply(action, expecting: known.fingerprint) }
                    if Self.spends(action) && full {
                        #expect(refused == .budget)
                    } else {
                        #expect(refused == nil)
                    }
                }
                #expect(known.actionsSpent == budget)
                #expect(known.actionsLeft == 0)
                try known.apply(.commit, expecting: known.fingerprint)
                if budget == exact { #expect(known.stage == .won, "\(sample.level.id)") }
                #expect(known.stage == .won || known.stage == .failed)
            }
            checked += 1
        }
        #expect(checked == Self.samples.count)
    }

    // MARK: INV-03 Goal

    /// A commit wins only when every checkpoint is locked and, at every locked pose, every required star is projected
    /// inside the viewport and its lens with no glare; a level whose start would win is refused.
    @Test func testStarlightSurveyorsGoalBoundary() throws {
        let level: Level = try Self.hand()
        #expect(!level.startReport.wins)
        #expect(level.startReport.failure == .unfinished(checkpoint: 0, locked: 0, total: 1))
        let won: Play = try Self.played(level, Self.winning)
        #expect(won.report.wins)
        #expect(Self.goalReached(level, won.report, locks: won.locks.count))
        // One lock fewer: unfinished; one turn short of the checkpoint pose: the star misses the lens.
        let open: Play = try Self.played(level, Array(Self.winning.dropLast()))
        #expect(open.report.failure == .unfinished(checkpoint: 0, locked: 0, total: 1))
        #expect(!Self.goalReached(level, open.report, locks: open.locks.count))
        let short: Play = try Self.played(level, [.turn(.x, .down), .turn(.x, .down), .turn(.x, .down), .lock])
        #expect(short.report.failure?.code == "aperture")
        #expect(!Self.goalReached(level, short.report, locks: short.locks.count))
        // A bright star on the lens rim (N = (d·r)²) glares; one unit outside it does not.
        let rim: Play = try Self.played(try Self.hand(bright: 32), Self.winning)
        #expect(rim.report.failure?.code == "glare")
        #expect(!Self.goalReached(rim.level, rim.report, locks: 1))
        let outside: Play = try Self.played(try Self.hand(bright: 33), Self.winning)
        #expect(outside.report.wins)
        // Every losing play commits to failed, the known actions to won.
        for losing in [open, short, rim] {
            var play: Play = losing
            try play.apply(.commit, expecting: play.fingerprint)
            #expect(play.stage == .failed)
        }
        var winner: Play = won
        try winner.apply(.commit, expecting: winner.fingerprint)
        #expect(winner.stage == .won)
        // A level whose start would win (the start is the checkpoint pose) is refused.
        #expect(Self.isLevel(Self.refusal { _ = try Self.hand(startX: 0) }))
        // Neighbouring inputs: the known actions, with the last lock removed and with one extra turn before the last
        // lock; the judge agrees with the goal computed independently.
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var judged: Int = 0
        for sample in Self.samples {
            let fixed: Level = sample.level
            #expect(!fixed.startReport.wins)
            let known: Play = try Self.played(fixed, sample.actions)
            #expect(known.report.wins, "\(fixed.id)")
            #expect(Self.goalReached(fixed, known.report, locks: known.locks.count))
            let unlocked: Play = try Self.played(fixed, Array(sample.actions.dropLast()))
            let total: Int = fixed.checkpoints.count
            #expect(unlocked.report.failure == .unfinished(checkpoint: total - 1, locked: total - 1, total: total))
            if sample.spends < 24 {
                let wider: Level = try Self.rebuilt(fixed, budget: sample.spends + 1)
                var off: [Action] = Array(sample.actions.dropLast())
                let axis: Axis = Axis.allCases[random.int(0...2)]
                let step: Step = random.int(0...1) == 0 ? .down : .up
                let blocked: Bool = axis == .y && abs(known.pose.y + step.rawValue) > 17
                off.append(.turn(blocked ? .x : axis, step))
                off.append(.lock)
                let nudged: Play = try Self.played(wider, off)
                #expect(nudged.report.wins == Self.goalReached(wider, nudged.report, locks: nudged.locks.count))
                Self.assertBounded(nudged)
                judged += 1
            }
            for play in [known, unlocked] {
                #expect(play.report.wins == Self.goalReached(fixed, play.report, locks: play.locks.count))
                judged += 1
            }
        }
        #expect(judged >= 2 * Self.samples.count)
    }

    // MARK: INV-04 Repeatability

    /// Replaying the records reproduces every fingerprint and the outcome; a trace with a record removed or replayed on
    /// a level with another seed is refused `malformed`.
    @Test func testStarlightSurveyorsRepeatabilityBoundary() throws {
        let level: Level = try Self.hand()
        var play: Play = try Self.played(level, Self.winning)
        try play.apply(.commit, expecting: play.fingerprint)
        let replayed: Play = try Play.replay(level: level, records: play.records)
        #expect(replayed == play)
        #expect(try Play.replay(level: level, records: play.records) == replayed)
        #expect(replayed.stage == .won)
        let other: Level = try Self.hand(seed: 2)
        #expect(Self.isMalformed(Self.refusal { _ = try Play.replay(level: other, records: play.records) }))
        var missing: [Record] = play.records
        missing.remove(at: 1)
        #expect(Self.isMalformed(Self.refusal { _ = try Play.replay(level: level, records: missing) }))
        // Neighbouring inputs: seeded traces replay to the same play; a record removed at random, or another seed, is
        // refused.
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var replays: Int = 0
        for sample in Self.samples {
            for _ in 0..<3 {
                let count: Int = random.int(1...24)
                let commit: Bool = random.int(0...1) == 0
                let traced: Play = try Self.randomTrace(sample.level, &random, count: count, commit: commit)
                let again: Play = try Play.replay(level: sample.level, records: traced.records)
                #expect(again == traced)
                #expect(again.fingerprint == traced.fingerprint)
                #expect(again.stage == traced.stage)
                if traced.records.count >= 2 {
                    var cut: [Record] = traced.records
                    cut.remove(at: random.int(0...(cut.count - 2)))
                    let refused: Refusal? = Self.refusal { _ = try Play.replay(level: sample.level, records: cut) }
                    #expect(Self.isMalformed(refused))
                }
                let moved: Level = try Self.rebuilt(sample.level, seed: sample.level.seed + 1)
                let refused: Refusal? = Self.refusal { _ = try Play.replay(level: moved, records: traced.records) }
                #expect(Self.isMalformed(refused))
                replays += 1
            }
        }
        #expect(replays == 3 * Self.samples.count)
    }

    // MARK: INV-05 Undo

    /// Undo restores the exact previous fingerprint, from failed too; redo the later one; a won level is final; nothing
    /// is undone while paused or when there is nothing to undo; a new action clears redo.
    @Test func testStarlightSurveyorsUndoBoundary() throws {
        let level: Level = try Self.hand()
        var play: Play = try Self.playing(level)
        let f0: String = play.fingerprint
        let firstUndo: Refusal? = Self.refusal { try play.undo() }
        let firstRedo: Refusal? = Self.refusal { try play.redo() }
        #expect(Self.isAction(firstUndo) && Self.isAction(firstRedo))
        try play.apply(.turn(.x, .down), expecting: play.fingerprint)
        let f1: String = play.fingerprint
        try play.apply(.turn(.x, .down), expecting: play.fingerprint)
        let f2: String = play.fingerprint
        try play.undo()
        #expect(play.fingerprint == f1)
        #expect(play.actionsSpent == 1)
        try play.undo()
        #expect(play.fingerprint == f0)
        #expect(play.actionsSpent == 0)
        #expect(play.report == level.startReport)
        try play.redo()
        #expect(play.fingerprint == f1)
        try play.redo()
        #expect(play.fingerprint == f2)
        #expect(!play.canRedo)
        let lastRedo: Refusal? = Self.refusal { try play.redo() }
        #expect(Self.isAction(lastRedo))
        // A lock is undone and redone like any action; a new action clears redo.
        try play.apply(.lock, expecting: play.fingerprint)
        let f3: String = play.fingerprint
        try play.undo()
        #expect(play.fingerprint == f2 && play.locks.isEmpty)
        try play.redo()
        #expect(play.fingerprint == f3 && play.locks.count == 1)
        try play.undo()
        #expect(play.canRedo)
        try play.apply(.turn(.x, .down), expecting: play.fingerprint)
        #expect(!play.canRedo)
        // Nothing is undone or redone while paused.
        var paused: Play = play
        try paused.handle(.pause)
        let pausedUndo: Refusal? = Self.refusal { try paused.undo() }
        let pausedRedo: Refusal? = Self.refusal { try paused.redo() }
        #expect(pausedUndo == .stage && pausedRedo == .stage)
        // A won level is final.
        var won: Play = try Self.played(level, Self.winning)
        try won.apply(.commit, expecting: won.fingerprint)
        #expect(won.stage == .won)
        let finality: Refusal? = Self.refusal { try won.undo() }
        #expect(finality == .stage, "a won level is final")
        // From failed: undo returns to playing with the pose and locks before the commit; redo commits again to the
        // same failure.
        var failing: Play = try Self.played(level, [.turn(.x, .down), .turn(.x, .down), .turn(.x, .down), .lock])
        let precommit: String = failing.fingerprint
        let pose: Pose = failing.pose
        try failing.apply(.commit, expecting: failing.fingerprint)
        #expect(failing.stage == .failed)
        let failure: Failure? = failing.failure
        let failed: String = failing.fingerprint
        #expect(failure?.code == "aperture")
        try failing.undo()
        #expect(failing.stage == .playing)
        #expect(failing.fingerprint == precommit)
        #expect(failing.pose == pose && failing.locks.count == 1)
        try failing.redo()
        #expect(failing.stage == .failed)
        #expect(failing.failure == failure)
        #expect(failing.fingerprint == failed)
        // Neighbouring inputs: seeded accepted actions are undone one by one to the exact earlier fingerprints and
        // redone to the later ones.
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var undone: Int = 0
        for sample in Self.samples {
            var walk: Play = try Self.playing(sample.level)
            var history: [String] = [walk.fingerprint]
            var spent: [Int] = [0]
            let count: Int = random.int(4...16)
            for _ in 0..<count {
                let action: Action = Self.randomAction(&random)
                if Self.refusal({ try walk.apply(action, expecting: walk.fingerprint) }) == nil {
                    history.append(walk.fingerprint)
                    spent.append(walk.actionsSpent)
                }
            }
            var index: Int = history.count - 1
            while index > 0 {
                try walk.undo()
                index -= 1
                #expect(walk.fingerprint == history[index])
                #expect(walk.actionsSpent == spent[index])
                undone += 1
            }
            #expect(!walk.canUndo)
            #expect(walk.report == sample.level.startReport)
            for later in 1..<max(1, history.count) {
                try walk.redo()
                #expect(walk.fingerprint == history[later])
            }
            #expect(!walk.canRedo)
        }
        #expect(undone > 0)
    }

    // MARK: INV-07 Failure honesty

    /// Every failure has a code, names its checkpoint, star, lens and value as the report holds them and has words;
    /// it is the first by the judge's order; a failed commit is undoable; the report holds only the player's own
    /// pose and locks.
    @Test func testStarlightSurveyorsFailurehonestyBoundary() throws {
        let level: Level = try Self.hand()
        let threeTurns: [Action] = [.turn(.x, .down), .turn(.x, .down), .turn(.x, .down)]
        var cases: [Play] = []
        // Aperture: one turn short of the checkpoint pose.
        let aperture: Play = try Self.played(level, threeTurns + [.lock])
        if case let .aperture(checkpoint, star, lens, residual, limit)? = aperture.report.failure {
            #expect(checkpoint == 0 && star == 0 && lens == 0)
            #expect(residual == aperture.report.checkpoints[0].pairs[0].residual)
            #expect(limit == Fraction(1, 256))
        } else {
            Issue.record("expected an aperture failure, got \(String(describing: aperture.report.failure))")
        }
        cases.append(aperture)
        // Glare: a bright star exactly on the rim, residual (8192 / 131072)² = 1/256 of 1/256 allowed.
        let rimLevel: Level = try Self.hand(bright: 32)
        let glare: Play = try Self.played(rimLevel, Self.winning)
        #expect(glare.report.failure == .glare(checkpoint: 0, star: 1, lens: 0, residual: Fraction(1, 256),
                                               allowed: Fraction(1, 256)))
        cases.append(glare)
        // Unfinished: nothing locked.
        let unfinished: Play = try Self.played(level, Array(Self.winning.dropLast()))
        #expect(unfinished.report.failure == .unfinished(checkpoint: 0, locked: 0, total: 1))
        #expect(level.failureDescription(.unfinished(checkpoint: 0, locked: 0, total: 1)).contains("checkpoint 1"))
        cases.append(unfinished)
        // Depth and edge: gimbal y at 85° leaves the star at depth 512·cos 20°·cos 85° (about 42), not beyond a near
        // depth of 256 (depth) but beyond 16 and far past the side edge (edge).
        var up: [Action] = []
        for _ in 0..<17 { up.append(.turn(.y, .up)) }
        up.append(.lock)
        let deep: Play = try Self.played(try Self.hand(turnable: [.x, .y], near: 256, budget: 24), up)
        if case let .depth(checkpoint, star, depth, near)? = deep.report.failure {
            #expect(checkpoint == 0 && star == 0 && near == 256 && depth > 0 && depth <= 256)
        } else {
            Issue.record("expected a depth failure, got \(String(describing: deep.report.failure))")
        }
        cases.append(deep)
        let wide: Play = try Self.played(try Self.hand(turnable: [.x, .y], budget: 24), up)
        if case let .edge(checkpoint, star, _, overshoot)? = wide.report.failure {
            #expect(checkpoint == 0 && star == 0 && overshoot > Fraction(1, 1))
        } else {
            Issue.record("expected an edge failure, got \(String(describing: wide.report.failure))")
        }
        cases.append(wide)
        for item in cases {
            Self.assertBounded(item)
            guard let failure = item.report.failure else {
                Issue.record("a failing case wins")
                continue
            }
            Self.assertHonest(failure, item.level, item.report, locks: item.locks.count)
            var committed: Play = item
            try committed.apply(.commit, expecting: committed.fingerprint)
            #expect(committed.stage == .failed)
            #expect(committed.failure == failure)
            try committed.undo()
            #expect(committed.stage == .playing)
            #expect(committed.pose == item.pose && committed.locks == item.locks)
        }
        // Neighbouring inputs: seeded traces commit; every failure is honest and undoable; the report holds only the
        // player's pose and locks.
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var failures: Int = 0
        for sample in Self.samples {
            for _ in 0..<3 {
                let count: Int = random.int(1...20)
                let traced: Play = try Self.randomTrace(sample.level, &random, count: count, commit: false)
                Self.assertBounded(traced)
                var committed: Play = traced
                try committed.apply(.commit, expecting: committed.fingerprint)
                #expect((committed.stage == .won) == traced.report.wins)
                guard let failure = traced.report.failure else { continue }
                Self.assertHonest(failure, sample.level, traced.report, locks: traced.locks.count)
                #expect(committed.failure == failure)
                try committed.undo()
                #expect(committed.fingerprint == traced.fingerprint)
                failures += 1
            }
        }
        #expect(failures > 0)
    }

    // MARK: INV-08 Stability

    /// Every count, coordinate and measure of the report is bounded and exact after every action; poses stay in range:
    /// x and z wrap at 71 → 0 and 0 → 71, y stops at ±17.
    @Test func testStarlightSurveyorsStabilityBoundary() throws {
        var wrapping: Play = try Self.playing(try Self.hand(budget: 24))
        Self.assertBounded(wrapping)
        for _ in 0..<5 {
            try wrapping.apply(.turn(.x, .down), expecting: wrapping.fingerprint)
            Self.assertBounded(wrapping)
        }
        #expect(wrapping.pose.x == 71)
        try wrapping.apply(.turn(.x, .up), expecting: wrapping.fingerprint)
        #expect(wrapping.pose.x == 0)
        var spin: Play = try Self.playing(try Self.hand(turnable: [.x, .z], budget: 24))
        try spin.apply(.turn(.z, .down), expecting: spin.fingerprint)
        #expect(spin.pose.z == 71)
        try spin.apply(.turn(.z, .up), expecting: spin.fingerprint)
        #expect(spin.pose.z == 0)
        Self.assertBounded(spin)
        var high: Play = try Self.playing(try Self.hand(startY: 17, turnable: [.x, .y], budget: 24))
        Self.assertBounded(high)
        let range: Refusal? = Self.refusal { try high.apply(.turn(.y, .up), expecting: high.fingerprint) }
        #expect(range == .action("range"))
        #expect(high.pose.y == 17)
        var zoomed: Play = try Self.playing(try Self.hand())
        try zoomed.apply(.zoom(.up), expecting: zoomed.fingerprint)
        #expect(zoomed.pose.zoom == 8)
        let top: Refusal? = Self.refusal { try zoomed.apply(.zoom(.up), expecting: zoomed.fingerprint) }
        #expect(top == .action("zoom"))
        Self.assertBounded(zoomed)
        // Neighbouring inputs: every accepted action of seeded walks leaves a bounded, exact report.
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var steps: Int = 0
        for sample in Self.samples {
            var walk: Play = try Self.playing(sample.level)
            let count: Int = random.int(8...24)
            for _ in 0..<count {
                let action: Action = Self.randomAction(&random)
                if Self.refusal({ try walk.apply(action, expecting: walk.fingerprint) }) == nil {
                    Self.assertBounded(walk)
                    steps += 1
                }
            }
            var known: Play = try Self.playing(sample.level)
            for action in sample.actions {
                try known.apply(action, expecting: known.fingerprint)
                Self.assertBounded(known)
            }
        }
        #expect(steps > 0)
    }

    // MARK: INV-09 Save

    /// Stored levels round-trip byte for byte; every truncation and every sampled one-byte edit is refused; a newer
    /// schema is named; a stored record trace replays to the same play.
    @Test func testStarlightSurveyorsSaveBoundary() throws {
        let level: Level = try Self.hand()
        let stored: Data = level.encoded()
        let decoded: Level = try Level.decode(stored)
        #expect(decoded == level)
        #expect(decoded.encoded() == stored)
        let bytes: [UInt8] = Array(stored)
        for length in 0..<bytes.count {
            let cut: Data = Data(bytes[0..<length])
            #expect(Self.refusal { _ = try Level.decode(cut) } != nil, "a truncation to \(length) bytes decodes")
        }
        // Edits through the parsed form: a newer schema, an older one, a missing field, a refused value, a changed
        // value under the old fingerprint; re-serialised unchanged, it still decodes.
        let object: Any = try JSONSerialization.jsonObject(with: stored)
        guard let root = object as? [String: Any] else {
            Issue.record("the stored form is not a JSON object")
            return
        }
        func encode(_ dictionary: [String: Any]) throws -> Data {
            try JSONSerialization.data(withJSONObject: dictionary, options: [.sortedKeys])
        }
        #expect(try Level.decode(try encode(root)) == level)
        var newer: [String: Any] = root
        newer["schema"] = 2
        #expect(Self.refusal { _ = try Level.decode(try encode(newer)) } == .newerSchema(2))
        var older: [String: Any] = root
        older["schema"] = 0
        #expect(Self.isMalformed(Self.refusal { _ = try Level.decode(try encode(older)) }))
        var missing: [String: Any] = root
        missing.removeValue(forKey: "near")
        #expect(Self.isMalformed(Self.refusal { _ = try Level.decode(try encode(missing)) }))
        var refused: [String: Any] = root
        refused["budget"] = 0
        #expect(Self.isLevel(Self.refusal { _ = try Level.decode(try encode(refused)) }))
        var changed: [String: Any] = root
        changed["budget"] = level.budget + 1
        #expect(Self.isMalformed(Self.refusal { _ = try Level.decode(try encode(changed)) }))
        // A stored record trace replays to the same play.
        var play: Play = try Self.played(level, Self.winning)
        try play.apply(.commit, expecting: play.fingerprint)
        let trace: Data = try JSONEncoder().encode(play.records)
        let records: [Record] = try JSONDecoder().decode([Record].self, from: trace)
        #expect(records == play.records)
        #expect(try Play.replay(level: decoded, records: records) == play)
        // Neighbouring inputs: seeded levels round-trip; sampled one-byte edits of a letter or digit (to another of
        // its class) are refused.
        let digits: [UInt8] = Array("0123456789".utf8)
        let letters: [UInt8] = Array("abcdefghijklmnopqrstuvwxyz".utf8)
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var edits: Int = 0
        var levels: [Level] = [level]
        for sample in Self.samples { levels.append(sample.level) }
        for candidate in levels {
            let form: Data = candidate.encoded()
            #expect(try Level.decode(form) == candidate)
            #expect(try Level.decode(form).encoded() == form)
            let original: [UInt8] = Array(form)
            var positions: [Int] = []
            for index in 0..<original.count {
                if !digits.contains(original[index]) && !letters.contains(original[index]) { continue }
                positions.append(index)
            }
            if positions.isEmpty { continue }
            for _ in 0..<24 {
                let index: Int = positions[random.int(0...(positions.count - 1))]
                let pool: [UInt8] = digits.contains(original[index]) ? digits : letters
                let shift: Int = random.int(1...(pool.count - 1))
                let at: Int = pool.firstIndex(of: original[index]) ?? 0
                let replacement: UInt8 = pool[(at + shift) % pool.count]
                var edited: [UInt8] = original
                edited[index] = replacement
                let data: Data = Data(edited)
                #expect(Self.refusal { _ = try Level.decode(data) } != nil, "an edit at byte \(index) decodes")
                edits += 1
            }
        }
        #expect(edits > 0)
    }

    // MARK: INV-10 Renderer purity

    /// The report is a value computed from the pose, the locks and the level's rules only; reading words or
    /// descriptions changes nothing; the id, seed, difficulty, budget and tutorial never change it.
    @Test func testStarlightSurveyorsRendererpurityBoundary() throws {
        let level: Level = try Self.hand()
        var play: Play = try Self.played(level, Array(Self.winning.prefix(2)))
        let before: Play = play
        var words: [String] = []
        for star in 0..<level.stars.count {
            words.append(level.starDescription(star, pose: play.pose, locks: play.locks))
        }
        for lens in 0..<level.lenses.count {
            words.append(level.lensDescription(lens, pose: play.pose, locks: play.locks))
        }
        if let preview = play.report.preview {
            for pair in preview.pairs { words.append(level.pairDescription(pair)) }
        }
        if let failure = play.report.failure { words.append(level.failureDescription(failure)) }
        words.append(level.progressDescription(pose: play.pose, report: play.report, actionsLeft: play.actionsLeft))
        words.append(play.pose.words)
        for word in words { #expect(!word.isEmpty) }
        #expect(play == before)
        #expect(play.report == Sky.report(level, pose: play.pose, locks: play.locks))
        // The id, seed, difficulty, budget and tutorial change the level's fingerprint, never the report.
        let variants: [Level] = [try Self.rebuilt(level, id: "invariant-other"), try Self.rebuilt(level, seed: 99),
                                 try Self.rebuilt(level, difficulty: 5), try Self.rebuilt(level, budget: 24),
                                 try Self.rebuilt(level, tutorial: true)]
        for variant in variants {
            #expect(variant.fingerprint != level.fingerprint)
            #expect(variant.startReport == level.startReport)
            #expect(Sky.report(variant, pose: play.pose, locks: play.locks) == play.report)
        }
        try play.apply(.turn(.x, .down), expecting: play.fingerprint)
        #expect(play.report == Sky.report(level, pose: play.pose, locks: play.locks))
        // Neighbouring inputs: after every accepted action of seeded walks the report equals a fresh computation, on
        // the level and on its variants (seed one on, another difficulty, the tutorial flipped, another budget).
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var compared: Int = 0
        for sample in Self.samples {
            let fixed: Level = sample.level
            let others: [Level] = [try Self.rebuilt(fixed, seed: fixed.seed + 1),
                                   try Self.rebuilt(fixed, difficulty: fixed.difficulty % 5 + 1),
                                   try Self.rebuilt(fixed, budget: fixed.budget % 24 + 1),
                                   try Self.rebuilt(fixed, tutorial: !fixed.tutorial)]
            var walk: Play = try Self.playing(fixed)
            let count: Int = random.int(4...16)
            for _ in 0..<count {
                let action: Action = Self.randomAction(&random)
                if Self.refusal({ try walk.apply(action, expecting: walk.fingerprint) }) != nil { continue }
                let snapshot: Play = walk
                _ = fixed.progressDescription(pose: walk.pose, report: walk.report, actionsLeft: walk.actionsLeft)
                _ = fixed.starDescription(0, pose: walk.pose, locks: walk.locks)
                #expect(walk == snapshot)
                #expect(walk.report == Sky.report(fixed, pose: walk.pose, locks: walk.locks))
                for other in others {
                    #expect(Sky.report(other, pose: walk.pose, locks: walk.locks) == walk.report)
                }
                compared += 1
            }
        }
        #expect(compared > 0)
    }
}
