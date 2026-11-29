// StarlightSurveyorsLevel — feature 541 (R02-G25-01) T-R02G2501-002 (FR-R02G2501-001, 009, 011, 013, 014;
// clarifications Q1, Q2, Q5; research R7, R12, R13, R16, R17). An immutable, checked Starlight Surveyors level: the
// stars (whole-number directions from the observatory, each plain, designated or bright), the round lenses fixed on the
// normalized viewport, the near depth, the zoom settings and the starting zoom, the starting gimbal angles and the
// gimbals the player may turn, the ordered checkpoints of required star–lens pairs, the action budget and the tutorial
// flag.
//
// Ranges: difficulty 1 … 5, stars (2 … 24; 1 … 8 designated, 0 … 4 bright; level order), lenses (1 … 8, level order),
// near 1 … 256, zooms (1 … 7, ascending, distinct, from the seven quarters), zoom (starting, listed), start (x, y, z in
// range), turnable (1 … 3 distinct axes, ascending), checkpoints (1 … 6, each 1 … 4 pairs), budget 1 … 24. Stars: x, y,
// z (−1024 … 1024 each, not all zero). Lenses: Lx, Ly −256 … 256, r 4 … 128, |Lx| + r ≤ 256 and |Ly| + r ≤ 256
// (wholly inside the viewport); lenses distinct. A level is refused `r02-g25.level` (payload naming the rule) on every
// rule of research R12: a value out of range, a zero vector, two stars on one ray (cross product zero, positive dot;
// repeats included), equal lenses, a lens leaving the viewport, a pair naming a missing or non-designated star or a
// missing lens, a lens with two pairs on one checkpoint, an unrequired designated star, a bad zoom list or starting
// zoom, repeated axes, or a start pose that wins with every checkpoint locked there. The initializer sorts `turnable`
// ascending; stars, lenses and checkpoints keep their level order (their numbers).
//
// Stored form: JSON schema 1 with sorted keys `budget`, `checkpoints`, `difficulty`, `fingerprint`, `id`, `lenses`,
// `near`, `schema`, `seed`, `start`, `stars`, `turnable`, `tutorial`, `zoom`, `zooms`; stars as [x, y, z, kind], lenses
// as [Lx, Ly, r], checkpoints as lists of [star, lens], start as [x, y, z]. The fingerprint is
// `StableHash.sha256Hex` of the same JSON without whitespace and without the fingerprint key. Decode order: broken
// JSON → `malformed`; schema > 1 → `newer-schema`; schema below 1, a missing field or a tuple of the wrong length →
// `malformed`; a value the initializer refuses → `level`; a fingerprint mismatch → `malformed`. Stars, lenses,
// gimbals, checkpoints, angles, zoom, positions, depths, residuals, failures and progress are named in words
// (FR-R02G2501-013), numbered from 1.
// Modelled on `CrystalQuarryLevel` (feature 531).

import Foundation
import VisualCoreMath

/// A star: a whole-number direction w from the observatory and its kind.
public struct StarlightSurveyorsStar: Sendable, Hashable, Codable {
    /// The world x component, −1024 … 1024.
    public let x: Int
    /// The world y component, −1024 … 1024.
    public let y: Int
    /// The world z component, −1024 … 1024.
    public let z: Int
    /// The kind: plain, designated or bright.
    public let kind: Kind

    /// The star of direction (x, y, z) and `kind`.
    public init(x: Int, y: Int, z: Int, kind: Kind) {
        self.x = x
        self.y = y
        self.z = z
        self.kind = kind
    }

    /// A star's kind: plain 0 (never judged), designated 1 (required by pairs), bright 2 (must not glare).
    public enum Kind: Int, Sendable, Codable, CaseIterable {
        case plain, designated, bright

        /// The kind in words: "star", "designated star", "bright star".
        public var words: String {
            switch self {
            case .plain: "star"
            case .designated: "designated star"
            case .bright: "bright star"
            }
        }

        /// The kind as an adjective: "plain", "designated", "bright".
        var adjective: String {
            switch self {
            case .plain: "plain"
            case .designated: "designated"
            case .bright: "bright"
            }
        }
    }
}

/// A round lens fixed on the viewport: centre (x, y)/256 and radius r/256 of the viewport half-width.
public struct StarlightSurveyorsLens: Sendable, Hashable, Codable {
    /// The centre's horizontal offset Lx in 256ths, −256 … 256.
    public let x: Int
    /// The centre's vertical offset Ly in 256ths, −256 … 256.
    public let y: Int
    /// The radius r in 256ths, 4 … 128.
    public let radius: Int

    /// The lens of centre (x, y) and `radius`, in 256ths.
    public init(x: Int, y: Int, radius: Int) {
        self.x = x
        self.y = y
        self.radius = radius
    }
}

/// A required pair: the designated star `star` must reach the lens `lens` at its checkpoint (0-based indices).
public struct StarlightSurveyorsPair: Sendable, Hashable, Codable {
    /// The star index.
    public let star: Int
    /// The lens index.
    public let lens: Int

    /// The pair of `star` and `lens`.
    public init(star: Int, lens: Int) {
        self.star = star
        self.lens = lens
    }
}

/// A checked Starlight Surveyors level.
public struct StarlightSurveyorsLevel: Sendable, Equatable {
    /// The stored-form schema.
    public static let schema: Int = 1
    /// The difficulty range.
    public static let difficulties: ClosedRange<Int> = 1...5
    /// The star count range.
    public static let starCounts: ClosedRange<Int> = 2...24
    /// The designated star count range.
    public static let designatedCounts: ClosedRange<Int> = 1...8
    /// The bright star count range.
    public static let brightCounts: ClosedRange<Int> = 0...4
    /// The range of each star direction component.
    public static let coordinates: ClosedRange<Int> = -1024...1024
    /// The lens count range.
    public static let lensCounts: ClosedRange<Int> = 1...8
    /// The range of a lens centre component, in 256ths.
    public static let lensCentres: ClosedRange<Int> = -256...256
    /// The range of a lens radius, in 256ths.
    public static let lensRadii: ClosedRange<Int> = 4...128
    /// The near depth range.
    public static let nears: ClosedRange<Int> = 1...256
    /// The seven zoom settings in quarters (factors 1× … 4×), ascending.
    public static let zoomSettings: [Int] = [4, 5, 6, 8, 10, 12, 16]
    /// The range of the number of listed zoom settings.
    public static let zoomCounts: ClosedRange<Int> = 1...7
    /// The range of the number of turnable gimbals.
    public static let turnableCounts: ClosedRange<Int> = 1...3
    /// The checkpoint count range.
    public static let checkpointCounts: ClosedRange<Int> = 1...6
    /// The range of pairs per checkpoint.
    public static let pairCounts: ClosedRange<Int> = 1...4
    /// The action budget range.
    public static let budgets: ClosedRange<Int> = 1...24

    /// The level's slug.
    public let id: String
    /// The level's seed.
    public let seed: UInt64
    /// The difficulty, 1 … 5.
    public let difficulty: Int
    /// The stars, 2 … 24, in level order (their numbers).
    public let stars: [StarlightSurveyorsStar]
    /// The lenses, 1 … 8, in level order (their numbers).
    public let lenses: [StarlightSurveyorsLens]
    /// The near depth, 1 … 256: a star is projected only beyond it.
    public let near: Int
    /// The listed zoom settings, ascending and distinct.
    public let zooms: [Int]
    /// The starting zoom, one of `zooms`.
    public let zoom: Int
    /// The starting pose; its zoom equals `zoom`.
    public let start: StarlightSurveyorsPose
    /// The gimbals the player may turn, 1 … 3, ascending.
    public let turnable: [StarlightSurveyorsAxis]
    /// The checkpoints, 1 … 6, each 1 … 4 pairs in level order.
    public let checkpoints: [[StarlightSurveyorsPair]]
    /// The action budget, 1 … 24.
    public let budget: Int
    /// Whether a tutorial precedes play.
    public let tutorial: Bool
    /// The SHA-256 hex of the canonical JSON content.
    public let fingerprint: String

    /// A level of the given values, checked; `turnable` is sorted ascending and `start` takes the zoom `zoom`.
    ///
    /// - Throws: `.level(name)` naming the first value outside its range or rule.
    public init(id: String, seed: UInt64, difficulty: Int, stars: [StarlightSurveyorsStar],
                lenses: [StarlightSurveyorsLens], near: Int, zooms: [Int], zoom: Int, start: (x: Int, y: Int, z: Int),
                turnable: [StarlightSurveyorsAxis], checkpoints: [[StarlightSurveyorsPair]], budget: Int,
                tutorial: Bool) throws(StarlightSurveyorsError) {
        try self.init(id: id, seed: seed, difficulty: difficulty, stars: stars, lenses: lenses, near: near,
                      zooms: zooms, zoom: zoom, start: start, turnable: turnable, checkpoints: checkpoints,
                      budget: budget, tutorial: tutorial, refusingStartWin: true)
    }

    /// A level of the given values, checked; the "start wins" rule only when `refusingStartWin` (a probe that only
    /// reads reports passes false).
    init(id: String, seed: UInt64, difficulty: Int, stars: [StarlightSurveyorsStar], lenses: [StarlightSurveyorsLens],
         near: Int, zooms: [Int], zoom: Int, start: (x: Int, y: Int, z: Int), turnable: [StarlightSurveyorsAxis],
         checkpoints: [[StarlightSurveyorsPair]], budget: Int, tutorial: Bool,
         refusingStartWin: Bool) throws(StarlightSurveyorsError) {
        guard Self.isSlug(id) else { throw .level("id") }
        guard Self.difficulties.contains(difficulty) else { throw .level("difficulty") }
        guard Self.budgets.contains(budget) else { throw .level("budget") }
        guard Self.nears.contains(near) else { throw .level("near") }
        // Stars.
        guard Self.starCounts.contains(stars.count) else { throw .level("star count") }
        var designated: Int = 0
        var bright: Int = 0
        for star in stars {
            guard Self.coordinates.contains(star.x), Self.coordinates.contains(star.y),
                  Self.coordinates.contains(star.z) else { throw .level("star") }
            guard star.x != 0 || star.y != 0 || star.z != 0 else { throw .level("star zero") }
            if star.kind == .designated { designated += 1 }
            if star.kind == .bright { bright += 1 }
        }
        guard Self.designatedCounts.contains(designated) else { throw .level("designated count") }
        guard Self.brightCounts.contains(bright) else { throw .level("bright count") }
        for a in 0..<stars.count {
            for b in (a + 1)..<stars.count where Self.onOneRay(stars[a], stars[b]) { throw .level("star ray") }
        }
        // Lenses.
        guard Self.lensCounts.contains(lenses.count) else { throw .level("lens count") }
        for lens in lenses {
            guard Self.lensCentres.contains(lens.x), Self.lensCentres.contains(lens.y),
                  Self.lensRadii.contains(lens.radius) else { throw .level("lens") }
            guard abs(lens.x) + lens.radius <= 256, abs(lens.y) + lens.radius <= 256 else {
                throw .level("lens viewport")
            }
        }
        guard Set(lenses).count == lenses.count else { throw .level("lens repeated") }
        // Zooms and the start.
        guard Self.zoomCounts.contains(zooms.count) else { throw .level("zoom count") }
        for index in 0..<zooms.count {
            guard Self.zoomSettings.contains(zooms[index]) else { throw .level("zooms") }
            guard index == 0 || zooms[index - 1] < zooms[index] else { throw .level("zooms") }
        }
        guard zooms.contains(zoom) else { throw .level("zoom") }
        guard StarlightSurveyorsPose.angles.contains(start.x), StarlightSurveyorsPose.tilts.contains(start.y),
              StarlightSurveyorsPose.angles.contains(start.z) else { throw .level("start") }
        // Turnable gimbals.
        guard Self.turnableCounts.contains(turnable.count) else { throw .level("turnable count") }
        guard Set(turnable).count == turnable.count else { throw .level("turnable") }
        let sortedTurnable: [StarlightSurveyorsAxis] = turnable.sorted()
        // Checkpoints and pairs.
        guard Self.checkpointCounts.contains(checkpoints.count) else { throw .level("checkpoint count") }
        var required: Set<Int> = []
        for pairs in checkpoints {
            guard Self.pairCounts.contains(pairs.count) else { throw .level("pair count") }
            var lensesHere: Set<Int> = []
            for pair in pairs {
                guard (0..<stars.count).contains(pair.star) else { throw .level("pair star") }
                guard stars[pair.star].kind == .designated else { throw .level("pair designated") }
                guard (0..<lenses.count).contains(pair.lens) else { throw .level("pair lens") }
                guard !lensesHere.contains(pair.lens) else { throw .level("pair lens repeated") }
                lensesHere.insert(pair.lens)
                required.insert(pair.star)
            }
        }
        for index in 0..<stars.count where stars[index].kind == .designated && !required.contains(index) {
            throw .level("designated unused")
        }
        let startPose = StarlightSurveyorsPose(x: start.x, y: start.y, z: start.z, zoom: zoom)
        let content = Content(level: (id: id, seed: seed, difficulty: difficulty, stars: stars, lenses: lenses,
                                      near: near, zooms: zooms, zoom: zoom, start: startPose,
                                      turnable: sortedTurnable, checkpoints: checkpoints, budget: budget,
                                      tutorial: tutorial))
        guard let data = try? Self.encoder.encode(content) else { throw .malformed("encode") }
        self.id = id
        self.seed = seed
        self.difficulty = difficulty
        self.stars = stars
        self.lenses = lenses
        self.near = near
        self.zooms = zooms
        self.zoom = zoom
        self.start = startPose
        self.turnable = sortedTurnable
        self.checkpoints = checkpoints
        self.budget = budget
        self.tutorial = tutorial
        self.fingerprint = StableHash.sha256Hex(Array(data))
        if refusingStartWin {
            var locks: [StarlightSurveyorsPose] = []
            for _ in 0..<checkpoints.count { locks.append(startPose) }
            guard !StarlightSurveyorsSky.report(self, pose: startPose, locks: locks).wins else {
                throw .level("start wins")
            }
        }
    }

    /// The alignment report of the start pose with no locks.
    public var startReport: StarlightSurveyorsReport {
        StarlightSurveyorsSky.report(self, pose: start, locks: [])
    }

    // MARK: Words (FR-R02G2501-013, 014)

    /// A star in words at `pose` with the locked poses `locks`: its kind, depth and position, the lenses it must reach
    /// at which checkpoints, and for the next checkpoint to lock its residual (or its glare): "star 3: designated,
    /// depth 412, upper-right quarter (5/16, 1/8); lens 2 at checkpoints 1 and 3; residual 9/65536 of 1/64 allowed".
    public func starDescription(_ star: Int, pose: StarlightSurveyorsPose,
                                locks: [StarlightSurveyorsPose]) -> String {
        guard (0..<stars.count).contains(star) else { return "star \(star + 1): not in this level" }
        let value: StarlightSurveyorsStar = stars[star]
        let c: StarlightSurveyorsCamera = StarlightSurveyorsSky.camera(value,
                                                                      basis: StarlightSurveyorsSky.basis(pose))
        var head: String = "star \(star + 1): \(value.kind.adjective), depth \(starlightSurveyorsNumber(c.z))"
        if c.z > near {
            head += ", " + Self.placeWords(c, zoom: pose.zoom)
        } else {
            head += ", not beyond near depth \(near)"
        }
        var parts: [String] = [head]
        var lensOrder: [Int] = []
        var lensCheckpoints: [[Int]] = []
        for k in 0..<checkpoints.count {
            for pair in checkpoints[k] where pair.star == star {
                if let slot = lensOrder.firstIndex(of: pair.lens) {
                    lensCheckpoints[slot].append(k)
                } else {
                    lensOrder.append(pair.lens)
                    lensCheckpoints.append([k])
                }
            }
        }
        for slot in 0..<lensOrder.count {
            parts.append("lens \(lensOrder[slot] + 1) at " + Self.checkpointWords(lensCheckpoints[slot]))
        }
        let next: Int = locks.count
        if next < checkpoints.count {
            let preview: StarlightSurveyorsCheckpointReport = StarlightSurveyorsSky.checkpointReport(
                self, checkpoint: next, pose: pose, locked: false)
            for pair in preview.pairs where pair.star == star && pair.projected {
                let allowed: StarlightSurveyorsFraction = Self.allowed(lenses[pair.lens])
                var words: String = "residual \(pair.residual.words) of \(allowed.words) allowed"
                if !pair.insideLens { words += ", error \(pair.error.words)" }
                parts.append(words)
            }
            for glare in preview.glare where glare.star == star {
                parts.append("glares through lens \(glare.lens + 1)")
            }
        }
        return parts.joined(separator: "; ")
    }

    /// A lens in words with the stars it must hold at which checkpoints, and any bright star glaring through it at
    /// `pose` for the next checkpoint to lock: "lens 2: centre (1/4, −1/8), radius 1/8; star 3 at checkpoints 1 and 3".
    public func lensDescription(_ lens: Int, pose: StarlightSurveyorsPose,
                                locks: [StarlightSurveyorsPose]) -> String {
        guard (0..<lenses.count).contains(lens) else { return "lens \(lens + 1): not in this level" }
        let value: StarlightSurveyorsLens = lenses[lens]
        let centre: String = "(\(StarlightSurveyorsFraction(value.x, 256).words), "
            + "\(StarlightSurveyorsFraction(value.y, 256).words))"
        var parts: [String] = ["lens \(lens + 1): centre \(centre), radius "
            + StarlightSurveyorsFraction(value.radius, 256).words]
        var starOrder: [Int] = []
        var starCheckpoints: [[Int]] = []
        for k in 0..<checkpoints.count {
            for pair in checkpoints[k] where pair.lens == lens {
                if let slot = starOrder.firstIndex(of: pair.star) {
                    starCheckpoints[slot].append(k)
                } else {
                    starOrder.append(pair.star)
                    starCheckpoints.append([k])
                }
            }
        }
        if starOrder.isEmpty { parts.append("no star") }
        for slot in 0..<starOrder.count {
            parts.append("star \(starOrder[slot] + 1) at " + Self.checkpointWords(starCheckpoints[slot]))
        }
        let next: Int = locks.count
        if next < checkpoints.count {
            let preview: StarlightSurveyorsCheckpointReport = StarlightSurveyorsSky.checkpointReport(
                self, checkpoint: next, pose: pose, locked: false)
            for glare in preview.glare where glare.lens == lens {
                parts.append("bright star \(glare.star + 1) glares through it")
            }
        }
        return parts.joined(separator: "; ")
    }

    /// A measured pair in words: "checkpoint 2: star 3 projects 1/4 beyond the right edge", "checkpoint 1: star 5
    /// depth 12, not beyond near depth 16", "checkpoint 1: star 2 inside lens 1, residual 1/4096 of 1/64 allowed" or
    /// "checkpoint 1: star 2 outside lens 1, residual 5/16 of 1/64 allowed, error 19/64".
    public func pairDescription(_ report: StarlightSurveyorsPairReport) -> String {
        let head: String = "checkpoint \(report.checkpoint + 1): star \(report.star + 1)"
        if !report.projected {
            return "\(head) depth \(starlightSurveyorsNumber(report.camera.z)), not beyond near depth \(near)"
        }
        if let edge = report.edge, let overshoot = report.overshoot {
            return "\(head) projects \(overshoot.words) beyond the \(edge.rawValue) edge"
        }
        let allowed: StarlightSurveyorsFraction = (0..<lenses.count).contains(report.lens)
            ? Self.allowed(lenses[report.lens]) : StarlightSurveyorsFraction.zero
        let residual: String = "residual \(report.residual.words) of \(allowed.words) allowed"
        if report.insideLens { return "\(head) inside lens \(report.lens + 1), \(residual)" }
        return "\(head) outside lens \(report.lens + 1), \(residual), error \(report.error.words)"
    }

    /// A failure in words: "checkpoint 1: star 5 depth 12, not beyond near depth 16", "checkpoint 2: star 3 projects
    /// 1/4 beyond the right edge", "checkpoint 2: star 3 outside lens 2, residual 5/16 of 1/64 allowed", "checkpoint 1:
    /// bright star 4 glares through lens 1, residual 1/5000 within 1/64", "checkpoint 3 not locked: 2 of 3 locked".
    public func failureDescription(_ failure: StarlightSurveyorsFailure) -> String {
        switch failure {
        case let .depth(checkpoint, star, depth, near):
            return "checkpoint \(checkpoint + 1): star \(star + 1) depth \(starlightSurveyorsNumber(depth)), "
                + "not beyond near depth \(near)"
        case let .edge(checkpoint, star, edge, overshoot):
            return "checkpoint \(checkpoint + 1): star \(star + 1) projects \(overshoot.words) beyond the "
                + "\(edge.rawValue) edge"
        case let .aperture(checkpoint, star, lens, residual, allowed):
            return "checkpoint \(checkpoint + 1): star \(star + 1) outside lens \(lens + 1), residual "
                + "\(residual.words) of \(allowed.words) allowed"
        case let .glare(checkpoint, star, lens, residual, allowed):
            return "checkpoint \(checkpoint + 1): bright star \(star + 1) glares through lens \(lens + 1), residual "
                + "\(residual.words) within \(allowed.words)"
        case let .unfinished(checkpoint, locked, total):
            return "checkpoint \(checkpoint + 1) not locked: \(locked) of \(total) locked"
        }
    }

    /// The progress in words: the turnable gimbals' angles and the zoom, the checkpoints locked and the actions left:
    /// "gimbal x at 30°, gimbal y at −15°, zoom 2.5×; checkpoints locked 1 of 3; actions left 4 of 11".
    public func progressDescription(pose: StarlightSurveyorsPose, report: StarlightSurveyorsReport,
                                    actionsLeft: Int) -> String {
        var gimbals: [String] = []
        for axis in turnable {
            gimbals.append("\(axis.words) at \(StarlightSurveyorsPose.degrees(pose.angle(axis)))")
        }
        gimbals.append("zoom \(StarlightSurveyorsPose.zoomWords(pose.zoom))")
        let parts: [String] = [
            gimbals.joined(separator: ", "),
            "checkpoints locked \(report.checkpoints.count) of \(checkpoints.count)",
            "actions left \(starlightSurveyorsNumber(actionsLeft)) of \(budget)",
        ]
        return parts.joined(separator: "; ")
    }

    /// The allowed residual r²/256² of `lens`.
    static func allowed(_ lens: StarlightSurveyorsLens) -> StarlightSurveyorsFraction {
        StarlightSurveyorsFraction(lens.radius * lens.radius, 65_536)
    }

    /// Checkpoint indices in words, numbered from 1: "checkpoint 2", "checkpoints 1 and 3", "checkpoints 1, 2 and 4".
    static func checkpointWords(_ indices: [Int]) -> String {
        var numbers: [String] = []
        for index in indices { numbers.append("\(index + 1)") }
        return (numbers.count == 1 ? "checkpoint " : "checkpoints ") + list(numbers)
    }

    /// The viewport place of projected camera coordinates `c` at zoom `q` with the exact position (u, v):
    /// "upper-right quarter (5/16, 1/8)", "on the vertical centre line (0, 1/4)", "at the centre (0, 0)" or
    /// "outside the viewport (5/4, 0)".
    static func placeWords(_ c: StarlightSurveyorsCamera, zoom q: Int) -> String {
        let d: Int = c.z
        let u = StarlightSurveyorsFraction(q * c.x, 4 * d)
        let v = StarlightSurveyorsFraction(q * c.y, 4 * d)
        let position: String = "(\(u.words), \(v.words))"
        if q * abs(c.x) > 4 * d || q * abs(c.y) > 4 * d { return "outside the viewport \(position)" }
        if u.numerator == 0 && v.numerator == 0 { return "at the centre \(position)" }
        if u.numerator == 0 { return "on the vertical centre line \(position)" }
        if v.numerator == 0 { return "on the horizontal centre line \(position)" }
        let vertical: String = v.numerator > 0 ? "upper" : "lower"
        let horizontal: String = u.numerator > 0 ? "right" : "left"
        return "\(vertical)-\(horizontal) quarter \(position)"
    }

    /// Words joined as "a", "a and b" or "a, b and c".
    static func list(_ words: [String]) -> String {
        guard words.count > 1 else { return words.first ?? "" }
        return words.dropLast().joined(separator: ", ") + " and " + (words.last ?? "")
    }

    /// Whether two star directions lie on one ray: cross product zero and dot product positive.
    static func onOneRay(_ a: StarlightSurveyorsStar, _ b: StarlightSurveyorsStar) -> Bool {
        let cx: Int = a.y * b.z - a.z * b.y
        let cy: Int = a.z * b.x - a.x * b.z
        let cz: Int = a.x * b.y - a.y * b.x
        let dot: Int = a.x * b.x + a.y * b.y + a.z * b.z
        return cx == 0 && cy == 0 && cz == 0 && dot > 0
    }

    // MARK: Stored form (FR-R02G2501-009)

    /// The stored form: JSON with sorted keys holding the schema, every field and the fingerprint.
    public func encoded() -> Data {
        do {
            return try Self.encoder.encode(Stored(content: Content(level: self), fingerprint: fingerprint))
        } catch {
            preconditionFailure("a Starlight Surveyors level of checked values always encodes: \(error)")
        }
    }

    /// Decodes a stored level, re-checking every rule and the fingerprint, in this order: broken JSON, a newer schema,
    /// a schema below 1, a missing field or a tuple of the wrong length, a value the initializer refuses, a fingerprint
    /// that does not match.
    ///
    /// - Throws: `.malformed("unreadable")`, `.newerSchema(s)`, `.malformed("schema <s>")`, `.malformed("shape")`,
    ///   `.level(reason)` or `.malformed("fingerprint")`.
    public static func decode(_ data: Data) throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel {
        struct Probe: Decodable { let schema: Int }
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .malformed("unreadable") }
        guard probe.schema <= schema else { throw .newerSchema(probe.schema) }
        guard probe.schema >= 1 else { throw .malformed("schema \(probe.schema)") }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .malformed("unreadable") }
        let level: StarlightSurveyorsLevel = try stored.content.level()
        guard level.fingerprint == stored.fingerprint else { throw .malformed("fingerprint") }
        return level
    }

    /// JSON with sorted keys and no whitespace.
    static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return e
    }

    /// Whether `id` is a lowercase slug of 1 … 64 characters: a … z, 0 … 9 and single inner hyphens.
    static func isSlug(_ id: String) -> Bool {
        let scalars: [Unicode.Scalar] = Array(id.unicodeScalars)
        guard !scalars.isEmpty, scalars.count <= 64, scalars.first != "-", scalars.last != "-" else { return false }
        var previousHyphen: Bool = false
        for s in scalars {
            let hyphen: Bool = s == "-"
            guard hyphen || ("a"..."z").contains(s) || ("0"..."9").contains(s) else { return false }
            if hyphen && previousHyphen { return false }
            previousHyphen = hyphen
        }
        return true
    }

    /// The fingerprinted content: every stored field but the fingerprint, the schema included, small tuples as arrays.
    struct Content: Codable, Equatable {
        let budget: Int
        let checkpoints: [[[Int]]]
        let difficulty: Int
        let id: String
        let lenses: [[Int]]
        let near: Int
        let schema: Int
        let seed: UInt64
        let start: [Int]
        let stars: [[Int]]
        let turnable: [Int]
        let tutorial: Bool
        let zoom: Int
        let zooms: [Int]

        /// The level of this content, re-checked: a tuple of the wrong length is `.malformed("shape")`, an unknown star
        /// kind or axis is `.level`.
        func level() throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel {
            guard start.count == 3 else { throw .malformed("shape") }
            for star in stars where star.count != 4 { throw .malformed("shape") }
            for lens in lenses where lens.count != 3 { throw .malformed("shape") }
            for pairs in checkpoints {
                for pair in pairs where pair.count != 2 { throw .malformed("shape") }
            }
            var levelStars: [StarlightSurveyorsStar] = []
            for star in stars {
                guard let kind = StarlightSurveyorsStar.Kind(rawValue: star[3]) else { throw .level("star kind") }
                levelStars.append(StarlightSurveyorsStar(x: star[0], y: star[1], z: star[2], kind: kind))
            }
            var levelLenses: [StarlightSurveyorsLens] = []
            for lens in lenses { levelLenses.append(StarlightSurveyorsLens(x: lens[0], y: lens[1], radius: lens[2])) }
            var levelCheckpoints: [[StarlightSurveyorsPair]] = []
            for pairs in checkpoints {
                var line: [StarlightSurveyorsPair] = []
                for pair in pairs { line.append(StarlightSurveyorsPair(star: pair[0], lens: pair[1])) }
                levelCheckpoints.append(line)
            }
            var axes: [StarlightSurveyorsAxis] = []
            for raw in turnable {
                guard let axis = StarlightSurveyorsAxis(rawValue: raw) else { throw .level("turnable") }
                axes.append(axis)
            }
            return try StarlightSurveyorsLevel(id: id, seed: seed, difficulty: difficulty, stars: levelStars,
                                               lenses: levelLenses, near: near, zooms: zooms, zoom: zoom,
                                               start: (x: start[0], y: start[1], z: start[2]), turnable: axes,
                                               checkpoints: levelCheckpoints, budget: budget, tutorial: tutorial)
        }
    }

    /// The stored form: the content flattened with its fingerprint.
    struct Stored: Codable {
        let content: Content
        let fingerprint: String

        init(content: Content, fingerprint: String) {
            self.content = content
            self.fingerprint = fingerprint
        }

        private enum Keys: String, CodingKey { case fingerprint }

        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: Keys.self)
            fingerprint = try c.decode(String.self, forKey: .fingerprint)
            content = try Content(from: decoder)
        }

        func encode(to encoder: any Encoder) throws {
            try content.encode(to: encoder)
            var c = encoder.container(keyedBy: Keys.self)
            try c.encode(fingerprint, forKey: .fingerprint)
        }
    }
}

extension StarlightSurveyorsLevel.Content {
    /// The content of checked level values.
    init(level: (id: String, seed: UInt64, difficulty: Int, stars: [StarlightSurveyorsStar],
                 lenses: [StarlightSurveyorsLens], near: Int, zooms: [Int], zoom: Int, start: StarlightSurveyorsPose,
                 turnable: [StarlightSurveyorsAxis], checkpoints: [[StarlightSurveyorsPair]], budget: Int,
                 tutorial: Bool)) {
        var stars: [[Int]] = []
        for star in level.stars { stars.append([star.x, star.y, star.z, star.kind.rawValue]) }
        var lenses: [[Int]] = []
        for lens in level.lenses { lenses.append([lens.x, lens.y, lens.radius]) }
        var checkpoints: [[[Int]]] = []
        for pairs in level.checkpoints {
            var line: [[Int]] = []
            for pair in pairs { line.append([pair.star, pair.lens]) }
            checkpoints.append(line)
        }
        var turnable: [Int] = []
        for axis in level.turnable { turnable.append(axis.rawValue) }
        self.init(budget: level.budget, checkpoints: checkpoints, difficulty: level.difficulty, id: level.id,
                  lenses: lenses, near: level.near, schema: StarlightSurveyorsLevel.schema, seed: level.seed,
                  start: [level.start.x, level.start.y, level.start.z], stars: stars, turnable: turnable,
                  tutorial: level.tutorial, zoom: level.zoom, zooms: level.zooms)
    }

    /// The content of a checked level.
    init(level: StarlightSurveyorsLevel) {
        self.init(level: (id: level.id, seed: level.seed, difficulty: level.difficulty, stars: level.stars,
                          lenses: level.lenses, near: level.near, zooms: level.zooms, zoom: level.zoom,
                          start: level.start, turnable: level.turnable, checkpoints: level.checkpoints,
                          budget: level.budget, tutorial: level.tutorial))
    }
}

extension StarlightSurveyorsLevel: Codable {
    /// Decodes a level through ``decode(_:)``'s rules.
    public init(from decoder: any Decoder) throws {
        let stored = try Stored(from: decoder)
        guard stored.content.schema <= Self.schema else {
            let code: String = StarlightSurveyorsError.newerSchema(stored.content.schema).reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
        guard stored.content.schema >= 1 else {
            let code: String = StarlightSurveyorsError.malformed("schema").reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
        do {
            self = try stored.content.level()
        } catch {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: error.reasonCode))
        }
        guard fingerprint == stored.fingerprint else {
            let code: String = StarlightSurveyorsError.malformed("fingerprint").reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
    }

    /// Encodes the stored form.
    public func encode(to encoder: any Encoder) throws {
        try Stored(content: Content(level: self), fingerprint: fingerprint).encode(to: encoder)
    }
}
