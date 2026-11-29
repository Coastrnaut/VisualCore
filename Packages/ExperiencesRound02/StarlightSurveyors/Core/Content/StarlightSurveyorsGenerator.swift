// StarlightSurveyorsGenerator — feature 542 (R02-G25-02) T-R02G2502-003 (FR-R02G2502-001, 007, 009; clarifications
// Q1, Q2; research R2, R4). Builds each catalog level from its manifest entry, winning plan first: candidate c of entry
// n draws from `SeededRandom(seed: SeedDerivation.derive(plannedSeed, index: c))`, in this order: the turnable gimbals
// (the band's count, distinct, ascending); the zoom list (the band's count of consecutive settings of the seven, the
// first one drawn); the start (x and z in 0 … 71, y in −10 … 10, the zoom one of the list); the plan of the band's
// length p, action by action, uniformly among the kinds (each turnable gimbal, then the zoom) with a legal move at the
// current pose, a kind's direction drawn at its first use among its legal directions (−1 before +1) and kept, a kind
// whose kept direction is no longer legal dropping out, no legal kind failing the draw, the emphasis fixing the first
// action (`rotate observatory` a turn of the lowest turnable gimbal, `move sightline` of the highest, `inspect
// parallax` a zoom); the checkpoint positions (the last after action p, the others distinct in 1 … p − 1, ascending);
// per checkpoint and pair in order a new lens and a designated star by feature 541's construction (research R18): a
// centre with max(|Lx|, |Ly|) ≥ 64 and |Lx| + r ≤ 252, |Ly| + r ≤ 252, a depth d* in 384 … 512, the camera point c*
// aimed at it, w = round(R·c*, S) at the checkpoint pose, c recomputed by the kernel and the centre moved to
// (round(256·u), round(256·v)); the bright stars, each aimed at the centre of a lens of a drawn checkpoint at a pose
// one turn or zoom off that checkpoint's pose and kept only when it glares at no locked pose of the plan (at most
// `drawTries` draws); the plain stars (components in −1024 … 1024, not all zero). `align aperture` gives the last
// checkpoint's lenses the band's radius minus 4; `commit alignment` gives the level one checkpoint more. A candidate is
// skipped (`Skip`) when a draw fails, the kernel's initializer refuses it, its sky or fingerprint equals the previous
// level's (checked right after the initializer, as it costs nothing), the generating plan does not win through the
// play, or the solver's minimal plan is shorter than p or not found within p and its work bound; at most
// `candidateBound` candidates, then `generation(n)`. The plan never turns back, so it is a shortest path between its
// poses and wins its own commit by construction. Integers only; no clock. Modelled on `CrystalQuarryGenerator`
// (feature 532).
import VisualCoreSimulation

/// A generated catalog level with its certificate.
public struct StarlightSurveyorsGeneratedLevel: Sendable, Equatable {
    /// The manifest entry.
    public let entry: StarlightSurveyorsManifestEntry
    /// The level.
    public let level: StarlightSurveyorsLevel
    /// The solver's minimal plan and proof.
    public let solution: StarlightSurveyorsSolution
    /// The difficulty metrics.
    public let difficulty: StarlightSurveyorsDifficulty
    /// The candidates skipped before this one (its candidate index).
    public let skipped: Int

    /// A generated level of these values.
    public init(entry: StarlightSurveyorsManifestEntry, level: StarlightSurveyorsLevel,
                solution: StarlightSurveyorsSolution, difficulty: StarlightSurveyorsDifficulty, skipped: Int) {
        self.entry = entry
        self.level = level
        self.solution = solution
        self.difficulty = difficulty
        self.skipped = skipped
    }
}

/// The band profiles of clarification Q2.
public struct StarlightSurveyorsBandProfile: Sendable, Hashable {
    /// The turnable gimbals.
    public let turnable: Int
    /// The zoom settings (consecutive).
    public let zooms: Int
    /// The checkpoints (one more with `commit alignment`).
    public let checkpoints: Int
    /// The pairs per checkpoint.
    public let pairs: Int
    /// The plan length p in turns and zooms.
    public let plan: Int
    /// The bright stars.
    public let bright: Int
    /// The plain stars.
    public let plain: Int
    /// The lens radius (minus 4 on the last checkpoint with `align aperture`).
    public let radius: Int
    /// The near depth.
    public let near: Int

    /// A profile of these values.
    public init(turnable: Int, zooms: Int, checkpoints: Int, pairs: Int, plan: Int, bright: Int, plain: Int,
                radius: Int, near: Int) {
        self.turnable = turnable
        self.zooms = zooms
        self.checkpoints = checkpoints
        self.pairs = pairs
        self.plan = plan
        self.bright = bright
        self.plain = plain
        self.radius = radius
        self.near = near
    }

    /// The profile of `band` (1 … 5; others read as band 5).
    public static func band(_ band: Int) -> StarlightSurveyorsBandProfile {
        switch band {
        case 1:
            StarlightSurveyorsBandProfile(turnable: 2, zooms: 2, checkpoints: 1, pairs: 1, plan: 3, bright: 1,
                                          plain: 4, radius: 16, near: 16)
        case 2:
            StarlightSurveyorsBandProfile(turnable: 2, zooms: 3, checkpoints: 2, pairs: 1, plan: 4, bright: 1,
                                          plain: 5, radius: 14, near: 32)
        case 3:
            StarlightSurveyorsBandProfile(turnable: 3, zooms: 3, checkpoints: 2, pairs: 2, plan: 5, bright: 2,
                                          plain: 6, radius: 12, near: 48)
        case 4:
            StarlightSurveyorsBandProfile(turnable: 3, zooms: 4, checkpoints: 3, pairs: 2, plan: 6, bright: 2,
                                          plain: 7, radius: 10, near: 64)
        default:
            StarlightSurveyorsBandProfile(turnable: 3, zooms: 5, checkpoints: 3, pairs: 2, plan: 7, bright: 3,
                                          plain: 8, radius: 8, near: 64)
        }
    }
}

/// The seeded generator of catalog levels.
public enum StarlightSurveyorsGenerator {
    /// The candidates tried per entry before `generation(n)`.
    public static let candidateBound: Int = 1_024
    /// The tries per drawn value (gimbal, checkpoint position, lens, bright or plain star) before the draw fails.
    static let drawTries: Int = 64

    /// Why a candidate was skipped.
    enum Skip: String, Error, CaseIterable {
        /// A draw found no gimbal, legal plan action, checkpoint position, lens, bright or plain star.
        case draw
        /// The kernel's initializer refused the level.
        case refused
        /// The generating plan does not win through the play.
        case plan
        /// The solver's minimal plan has fewer than p turns and zooms.
        case shorter
        /// The solver found no plan of p turns and zooms within its work bound.
        case solver
        /// The stars, lenses, zoom list and turnable gimbals, or the fingerprint, equal the previous level's.
        case sameSky
    }

    /// The level of `entry`, certified, or `generation(number)`.
    public static func generate(_ entry: StarlightSurveyorsManifestEntry, previous: StarlightSurveyorsLevel?)
        throws(StarlightSurveyorsError) -> StarlightSurveyorsGeneratedLevel {
        try generate(entry, previous: previous, profile: nil)
    }

    /// The level of `entry` built with `profile` in place of the band's (nil: the band's), or `generation(number)`.
    static func generate(_ entry: StarlightSurveyorsManifestEntry, previous: StarlightSurveyorsLevel?,
                         profile: StarlightSurveyorsBandProfile?) throws(StarlightSurveyorsError)
        -> StarlightSurveyorsGeneratedLevel {
        for index in 0..<candidateBound {
            if case .success(let generated) = attempt(entry, index: index, previous: previous, profile: profile) {
                return generated
            }
        }
        throw .generation(entry.number)
    }

    /// The level id of manifest number `number`: "starlight-surveyors-NNN".
    static func id(_ number: Int) -> String {
        var digits: String = String(number)
        while digits.count < 3 { digits = "0" + digits }
        return "starlight-surveyors-" + digits
    }

    /// Whether two levels share their sky: stars, lenses, zoom list and turnable gimbals (FR-R02G2502-007).
    static func sameSky(_ a: StarlightSurveyorsLevel, _ b: StarlightSurveyorsLevel) -> Bool {
        a.stars == b.stars && a.lenses == b.lenses && a.zooms == b.zooms && a.turnable == b.turnable
    }

    /// A plan kind: a turnable gimbal, or the zoom (nil).
    struct Kind: Equatable {
        /// The gimbal, or nil for the zoom.
        let axis: StarlightSurveyorsAxis?
    }

    /// The pose after moving `kind` by `step` from `pose` within the zoom list `zooms`, or nil when illegal (y beyond
    /// ±17, past either end of the list). x and z wrap.
    static func moved(_ pose: StarlightSurveyorsPose, kind: Kind, step: StarlightSurveyorsStep,
                      zooms: [Int]) -> StarlightSurveyorsPose? {
        if let axis = kind.axis { return pose.turned(axis, step) }
        guard let index = zooms.firstIndex(of: pose.zoom) else { return nil }
        let next: Int = index + step.rawValue
        guard next >= 0 && next < zooms.count else { return nil }
        return pose.zoomed(zooms[next])
    }

    /// The puzzle move of `kind` and `step`.
    static func move(_ kind: Kind, _ step: StarlightSurveyorsStep) -> StarlightSurveyorsMove {
        if let axis = kind.axis { return .turn(axis, step) }
        return .zoom(step)
    }

    /// The world direction w = round(R·c, S) of camera point `c` under `basis`, or nil when a component leaves
    /// −1024 … 1024 or all are zero.
    static func world(_ c: [Int], basis: [[Int]]) -> [Int]? {
        var w: [Int] = [0, 0, 0]
        for i in 0..<3 {
            var sum: Int = 0
            for j in 0..<3 { sum += basis[i][j] * c[j] }
            w[i] = StarlightSurveyorsSky.rounded(sum, by: StarlightSurveyorsSky.scale)
        }
        for value in w where !StarlightSurveyorsLevel.coordinates.contains(value) { return nil }
        if w[0] == 0 && w[1] == 0 && w[2] == 0 { return nil }
        return w
    }

    /// The camera point at depth `depth` projecting onto the viewport point (`x`, `y`) (256ths) at zoom `q`:
    /// (round(x·d/(64q)), round(y·d/(64q)), d).
    static func aimed(x: Int, y: Int, depth: Int, zoom q: Int) -> [Int] {
        [StarlightSurveyorsSky.rounded(2 * x * depth, by: 128 * q),
         StarlightSurveyorsSky.rounded(2 * y * depth, by: 128 * q), depth]
    }

    /// Candidate `index` of `entry`: the certified level, or why it was skipped. `profile` replaces the band's
    /// profile (tests of the skip rules and of `generation(n)`).
    static func attempt(_ entry: StarlightSurveyorsManifestEntry, index: Int, previous: StarlightSurveyorsLevel?,
                        profile given: StarlightSurveyorsBandProfile? = nil)
        -> Result<StarlightSurveyorsGeneratedLevel, Skip> {
        let profile: StarlightSurveyorsBandProfile = given ?? StarlightSurveyorsBandProfile.band(entry.band)
        let seed: UInt64 = SeedDerivation.derive(entry.plannedSeed, index: UInt64(index))
        var random = SeededRandom(seed: seed)
        let settings: [Int] = StarlightSurveyorsLevel.zoomSettings
        guard profile.turnable >= 1 && profile.turnable <= 3, profile.zooms >= 1 && profile.zooms <= settings.count,
              profile.plan >= 1 else { return .failure(.draw) }
        // The turnable gimbals, distinct, ascending.
        var turnable: [StarlightSurveyorsAxis] = []
        if profile.turnable == 3 {
            turnable = [.x, .y, .z]
        } else {
            var tries: Int = 0
            while turnable.count < profile.turnable && tries < drawTries {
                tries += 1
                let axis: StarlightSurveyorsAxis = StarlightSurveyorsAxis(rawValue: random.int(0...2)) ?? .x
                if !turnable.contains(axis) { turnable.append(axis) }
            }
            guard turnable.count == profile.turnable else { return .failure(.draw) }
            turnable.sort()
        }
        // The zoom list: consecutive settings, the first drawn.
        let first: Int = random.int(0...(settings.count - profile.zooms))
        let zooms: [Int] = Array(settings[first..<(first + profile.zooms)])
        // The start.
        let startX: Int = random.int(StarlightSurveyorsPose.angles)
        let startY: Int = random.int(-10...10)
        let startZ: Int = random.int(StarlightSurveyorsPose.angles)
        let zoom: Int = zooms[random.int(0...(zooms.count - 1))]
        let start = StarlightSurveyorsPose(x: startX, y: startY, z: startZ, zoom: zoom)
        // The plan: p turns and zooms that never turn back, the emphasis fixing the first action.
        var kinds: [Kind] = []
        for axis in turnable { kinds.append(Kind(axis: axis)) }
        kinds.append(Kind(axis: nil))
        var kept: [StarlightSurveyorsStep?] = Array(repeating: nil, count: kinds.count)
        var pose: StarlightSurveyorsPose = start
        var planMoves: [StarlightSurveyorsMove] = []
        var planPoses: [StarlightSurveyorsPose] = [start]
        for step in 0..<profile.plan {
            var legal: [Int] = []
            for k in 0..<kinds.count {
                if let direction = kept[k] {
                    if moved(pose, kind: kinds[k], step: direction, zooms: zooms) != nil { legal.append(k) }
                } else if moved(pose, kind: kinds[k], step: .down, zooms: zooms) != nil
                            || moved(pose, kind: kinds[k], step: .up, zooms: zooms) != nil {
                    legal.append(k)
                }
            }
            var chosen: Int = -1
            if step == 0 {
                switch entry.emphasis {
                case "rotate observatory": chosen = 0
                case "move sightline": chosen = turnable.count - 1
                case "inspect parallax": chosen = kinds.count - 1
                default: break
                }
                if chosen >= 0 && !legal.contains(chosen) { return .failure(.draw) }
            }
            if chosen < 0 {
                guard !legal.isEmpty else { return .failure(.draw) }
                chosen = legal[random.int(0...(legal.count - 1))]
            }
            if kept[chosen] == nil {
                var directions: [StarlightSurveyorsStep] = []
                for direction in [StarlightSurveyorsStep.down, .up]
                    where moved(pose, kind: kinds[chosen], step: direction, zooms: zooms) != nil {
                    directions.append(direction)
                }
                guard !directions.isEmpty else { return .failure(.draw) }
                kept[chosen] = directions[random.int(0...(directions.count - 1))]
            }
            guard let direction = kept[chosen],
                  let next = moved(pose, kind: kinds[chosen], step: direction, zooms: zooms) else {
                return .failure(.draw)
            }
            pose = next
            planMoves.append(move(kinds[chosen], direction))
            planPoses.append(pose)
        }
        // The checkpoint positions: the last after action p, the others distinct in 1 … p − 1, ascending.
        let checkpointCount: Int = profile.checkpoints + (entry.emphasis == "commit alignment" ? 1 : 0)
        guard checkpointCount >= 1 && checkpointCount <= profile.plan else { return .failure(.draw) }
        var positions: [Int] = []
        var positionTries: Int = 0
        while positions.count < checkpointCount - 1 && positionTries < drawTries {
            positionTries += 1
            let position: Int = random.int(1...(profile.plan - 1))
            if !positions.contains(position) { positions.append(position) }
        }
        guard positions.count == checkpointCount - 1 else { return .failure(.draw) }
        positions.sort()
        positions.append(profile.plan)
        var locks: [StarlightSurveyorsPose] = []
        for position in positions { locks.append(planPoses[position]) }
        // Per checkpoint and pair: a new lens and a designated star aimed through it at the checkpoint's pose.
        var stars: [StarlightSurveyorsStar] = []
        var lenses: [StarlightSurveyorsLens] = []
        var checkpoints: [[StarlightSurveyorsPair]] = []
        var bases: [[[Int]]] = []
        for lock in locks { bases.append(StarlightSurveyorsSky.basis(lock)) }
        for k in 0..<checkpointCount {
            let radius: Int = k == checkpointCount - 1 && entry.emphasis == "align aperture"
                ? profile.radius - 4 : profile.radius
            let q: Int = locks[k].zoom
            var pairs: [StarlightSurveyorsPair] = []
            for _ in 0..<profile.pairs {
                var placed: (star: StarlightSurveyorsStar, lens: StarlightSurveyorsLens)?
                let reach: Int = 252 - radius
                guard reach >= 64 else { return .failure(.draw) }
                var tries: Int = 0
                while placed == nil && tries < drawTries {
                    tries += 1
                    let lx: Int = random.int(-reach...reach)
                    let ly: Int = random.int(-reach...reach)
                    guard max(abs(lx), abs(ly)) >= 64 else { continue }
                    let depth: Int = random.int(384...512)
                    guard let w = world(aimed(x: lx, y: ly, depth: depth, zoom: q), basis: bases[k]) else { continue }
                    let star = StarlightSurveyorsStar(x: w[0], y: w[1], z: w[2], kind: .designated)
                    let c: StarlightSurveyorsCamera = StarlightSurveyorsSky.camera(star, basis: bases[k])
                    guard c.z > profile.near else { continue }
                    let cx: Int = StarlightSurveyorsSky.rounded(128 * q * c.x, by: 2 * c.z)
                    let cy: Int = StarlightSurveyorsSky.rounded(128 * q * c.y, by: 2 * c.z)
                    guard abs(cx) + radius <= 256 && abs(cy) + radius <= 256 else { continue }
                    placed = (star, StarlightSurveyorsLens(x: cx, y: cy, radius: radius))
                }
                guard let placed else { return .failure(.draw) }
                stars.append(placed.star)
                lenses.append(placed.lens)
                pairs.append(StarlightSurveyorsPair(star: stars.count - 1, lens: lenses.count - 1))
            }
            checkpoints.append(pairs)
        }
        // The bright stars: aimed into a lens one turn or zoom off a checkpoint's pose, glaring at no locked pose.
        for _ in 0..<profile.bright {
            var bright: StarlightSurveyorsStar?
            var tries: Int = 0
            while bright == nil && tries < drawTries {
                tries += 1
                let k: Int = random.int(0...(checkpointCount - 1))
                var neighbours: [StarlightSurveyorsPose] = []
                for kind in kinds {
                    for direction in [StarlightSurveyorsStep.down, .up] {
                        if let neighbour = moved(locks[k], kind: kind, step: direction, zooms: zooms) {
                            neighbours.append(neighbour)
                        }
                    }
                }
                guard !neighbours.isEmpty else { continue }
                let off: StarlightSurveyorsPose = neighbours[random.int(0...(neighbours.count - 1))]
                let pair: StarlightSurveyorsPair = checkpoints[k][random.int(0...(checkpoints[k].count - 1))]
                let lens: StarlightSurveyorsLens = lenses[pair.lens]
                let depth: Int = random.int(384...512)
                let basis: [[Int]] = StarlightSurveyorsSky.basis(off)
                guard let w = world(aimed(x: lens.x, y: lens.y, depth: depth, zoom: off.zoom), basis: basis) else {
                    continue
                }
                let star = StarlightSurveyorsStar(x: w[0], y: w[1], z: w[2], kind: .bright)
                var clear: Bool = true
                for other in stars where StarlightSurveyorsLevel.onOneRay(other, star) { clear = false }
                for m in 0..<checkpointCount where clear {
                    let c: StarlightSurveyorsCamera = StarlightSurveyorsSky.camera(star, basis: bases[m])
                    guard c.z > profile.near else { continue }
                    for used in checkpoints[m] {
                        let measured: (n: Int, limit: Int) =
                            StarlightSurveyorsSky.measure(c, lens: lenses[used.lens], zoom: locks[m].zoom)
                        if measured.n <= measured.limit { clear = false }
                    }
                }
                if clear { bright = star }
            }
            guard let bright else { return .failure(.draw) }
            stars.append(bright)
        }
        // The plain stars.
        let span: ClosedRange<Int> = StarlightSurveyorsLevel.coordinates
        for _ in 0..<profile.plain {
            var drawn: StarlightSurveyorsStar?
            var tries: Int = 0
            while drawn == nil && tries < drawTries {
                tries += 1
                let x: Int = random.int(span)
                let y: Int = random.int(span)
                let z: Int = random.int(span)
                if x != 0 || y != 0 || z != 0 { drawn = StarlightSurveyorsStar(x: x, y: y, z: z, kind: .plain) }
            }
            guard let drawn else { return .failure(.draw) }
            stars.append(drawn)
        }
        // The kernel's initializer.
        let level: StarlightSurveyorsLevel
        do {
            level = try StarlightSurveyorsLevel(id: id(entry.number), seed: seed, difficulty: entry.band,
                                                stars: stars, lenses: lenses, near: profile.near, zooms: zooms,
                                                zoom: zoom, start: (x: startX, y: startY, z: startZ),
                                                turnable: turnable, checkpoints: checkpoints, budget: entry.budget,
                                                tutorial: entry.number <= 3)
        } catch {
            return .failure(.refused)
        }
        if let previous, sameSky(previous, level) || previous.fingerprint == level.fingerprint {
            return .failure(.sameSky)
        }
        // The generating plan, a lock after each checkpoint position, must win through the play.
        var moves: [StarlightSurveyorsMove] = []
        var next: Int = 0
        for action in 0..<planMoves.count {
            moves.append(planMoves[action])
            while next < positions.count && positions[next] == action + 1 {
                moves.append(.lock)
                next += 1
            }
        }
        guard StarlightSurveyorsSolver.replay(level, StarlightSurveyorsSolver.actions(moves)) != nil else {
            return .failure(.plan)
        }
        // The solver's minimal plan must have exactly p turns and zooms.
        guard let solution = StarlightSurveyorsSolver.solve(level, maxDepth: profile.plan) else {
            return .failure(.solver)
        }
        guard solution.length == profile.plan else { return .failure(.shorter) }
        return .success(StarlightSurveyorsGeneratedLevel(entry: entry, level: level, solution: solution,
                                                         difficulty: StarlightSurveyorsDifficulty(level: level,
                                                                                                  solution: solution),
                                                         skipped: index))
    }
}
