// StarlightSurveyorsSkyTests — feature 541 (R02-G25-01) T-R02G2501-003 (agent A) (FR-R02G2501-002, 003, 004, 005,
// 014; SC-R02G2501-003, 004). The law of one projection and the law of one commit against an independent
// reimplementation written from the specification's clarifications (Q1 … Q3) and data-model.md only: its own copy of
// the 19 literal sines of research R3 (extended to the 72 angles by symmetry), the nine closed-form entries of
// P = Rz·Ry·Rx at scale S³ (S = 16384) rounded once by S², camera coordinates c = Rᵀ·w rounded once by S, its own
// half-away-from-zero rounding helper (written on `quotientAndRemainder`, unlike the kernel's), the viewport and lens
// tests as cross-multiplied rational comparisons, unreduced reference fractions compared with the kernel's by 128-bit
// cross multiplication, and the judge (locked checkpoints in lock order, pairs in level order: depth, the x edge before
// the y edge, aperture; then glare, bright stars ascending against the checkpoint's lenses in pair order; then
// unfinished; otherwise won). Platform trigonometry appears only in the table test: every literal within 0.5 of
// 16384·sin and |sin² + cos² − 16384²| ≤ 23,171 for all 72 angles. Pose (0, 0, 0) gives exactly 16384·I and c = w;
// rounding is half away from zero on both signs. 500 seeded runs (levels with seed 2_541, lock sequences and
// perturbations with seed 2_546) compare every basis entry, camera coordinate, projected flag, position, N, residual,
// error, glare, verdict and outcome. Hand cases one unit of the compared integer either side of the near depth
// (d = near vs near + 1), the viewport edge (q·|c| = 4d vs 4d + 1, x and y), a lens rim (N = (d·r)² vs (d·r)² + 1), a
// bright star either side of a lens in use, a bright star inside a lens the checkpoint does not use, a star behind the
// observatory, the x edge before the y edge, and x and z wrapping at 71 → 0 and 0 → 71. The level builders here are
// private to this file (the contract names no fixture helper). Explicit types, plain loops; each test well under 10 s.
import Foundation
import Testing
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

// MARK: - Independent reference

/// An unreduced fraction of the reference (denominator > 0).
private struct RefRatio {
    /// The numerator.
    var num: Int
    /// The denominator, always positive.
    var den: Int
}

/// One projected (or not projected) required star of the reference.
private struct RefPair {
    /// The camera coordinates (right, up, forward).
    var camera: (x: Int, y: Int, z: Int)
    /// d > near.
    var projected: Bool
    /// q·|c_x| ≤ 4d and q·|c_y| ≤ 4d (meaningful when projected).
    var insideViewport: Bool
    /// "right", "left", "top" or "bottom" when projected and outside the viewport.
    var edge: String?
    /// (q·|c| − 4d)/(4d) for the named edge.
    var overshoot: RefRatio?
    /// q·c_x/(4d) when projected.
    var u: RefRatio?
    /// q·c_y/(4d) when projected.
    var v: RefRatio?
    /// N (0 when not projected).
    var n: Int
    /// (d·r)².
    var limit: Int
    /// N/(256·d)² (0 when not projected).
    var residual: RefRatio
    /// max(0, N − (d·r)²)/(256·d)² (0 when not projected).
    var error: RefRatio
    /// N ≤ (d·r)² and projected.
    var insideLens: Bool
}

/// One glaring bright star of the reference.
private struct RefGlare {
    /// The bright star.
    var star: Int
    /// The lens it shines through.
    var lens: Int
    /// N.
    var n: Int
    /// (d·r)².
    var limit: Int
    /// N/(256·d)².
    var residual: RefRatio
}

/// The reference's first failure (fractions unreduced).
private enum RefFailure {
    /// A required star not beyond the near depth.
    case depth(checkpoint: Int, star: Int, depth: Int, near: Int)
    /// A required star outside the viewport.
    case edge(checkpoint: Int, star: Int, edge: String, overshoot: RefRatio)
    /// A required star outside its lens.
    case aperture(checkpoint: Int, star: Int, lens: Int, residual: RefRatio, allowed: RefRatio)
    /// A bright star through a lens in use.
    case glare(checkpoint: Int, star: Int, lens: Int, residual: RefRatio, allowed: RefRatio)
    /// Fewer locks than checkpoints.
    case unfinished(checkpoint: Int, locked: Int, total: Int)
}

/// The independent reference of the sky (spec clarifications Q1 … Q3, data-model.md).
private enum SkyReference {
    /// The scale S.
    static let s: Int = 16_384
    /// The reference's own copy of round(16384·sin(5°·i)), i = 0 … 18.
    static let quarterTable: [Int] = [0, 1428, 2845, 4240, 5604, 6924, 8192, 9397, 10531, 11585, 12551, 13421, 14189,
                                      14849, 15396, 15826, 16135, 16322, 16384]

    /// Half away from zero: n/d rounded, for any d > 0, written on truncating quotient and remainder.
    static func roundHalfAway(_ n: Int, _ d: Int) -> Int {
        let parts: (quotient: Int, remainder: Int) = n.quotientAndRemainder(dividingBy: d)
        let twice: Int = parts.remainder < 0 ? -2 * parts.remainder : 2 * parts.remainder
        if twice >= d { return n < 0 ? parts.quotient - 1 : parts.quotient + 1 }
        return parts.quotient
    }

    /// The scaled sine of a whole step (5°), any integer.
    static func sinStep(_ step: Int) -> Int {
        var a: Int = step % 72
        if a < 0 { a += 72 }
        if a <= 18 { return quarterTable[a] }
        if a <= 36 { return quarterTable[36 - a] }
        if a <= 54 { return -quarterTable[a - 36] }
        return -quarterTable[72 - a]
    }

    /// The scaled cosine of a whole step.
    static func cosStep(_ step: Int) -> Int { sinStep(step + 18) }

    /// R = round(Rz·Ry·Rx, S²) from the nine closed-form entries at scale S³.
    static func basis(x: Int, y: Int, z: Int) -> [[Int]] {
        let sx: Int = sinStep(x)
        let cx: Int = cosStep(x)
        let sy: Int = sinStep(y)
        let cy: Int = cosStep(y)
        let sz: Int = sinStep(z)
        let cz: Int = cosStep(z)
        let p00: Int = cz * cy * s
        let p01: Int = cz * sy * sx - sz * cx * s
        let p02: Int = cz * sy * cx + sz * sx * s
        let p10: Int = sz * cy * s
        let p11: Int = sz * sy * sx + cz * cx * s
        let p12: Int = sz * sy * cx - cz * sx * s
        let p20: Int = -sy * s * s
        let p21: Int = cy * sx * s
        let p22: Int = cy * cx * s
        let exact: [[Int]] = [[p00, p01, p02], [p10, p11, p12], [p20, p21, p22]]
        var out: [[Int]] = []
        for row in exact {
            var line: [Int] = []
            for entry in row { line.append(roundHalfAway(entry, s * s)) }
            out.append(line)
        }
        return out
    }

    /// R for a pose.
    static func basis(_ pose: StarlightSurveyorsPose) -> [[Int]] { basis(x: pose.x, y: pose.y, z: pose.z) }

    /// c = round(Rᵀ·w, S).
    static func camera(_ w: (x: Int, y: Int, z: Int), _ r: [[Int]]) -> (x: Int, y: Int, z: Int) {
        let wv: [Int] = [w.x, w.y, w.z]
        var c: [Int] = [0, 0, 0]
        for j in 0..<3 {
            var sum: Int = 0
            for i in 0..<3 { sum += r[i][j] * wv[i] }
            c[j] = roundHalfAway(sum, s)
        }
        return (c[0], c[1], c[2])
    }

    /// w = round(R·c, S) (the direction whose camera coordinates are close to c).
    static func world(_ c: (x: Int, y: Int, z: Int), _ r: [[Int]]) -> (x: Int, y: Int, z: Int) {
        let cv: [Int] = [c.x, c.y, c.z]
        var w: [Int] = [0, 0, 0]
        for i in 0..<3 {
            var sum: Int = 0
            for j in 0..<3 { sum += r[i][j] * cv[j] }
            w[i] = roundHalfAway(sum, s)
        }
        return (w[0], w[1], w[2])
    }

    /// Whether a/b ≤ 1 for b > 0, decided as a ≤ b (the cross-multiplied form of |u| ≤ 1).
    static func atMostOne(_ a: Int, over b: Int) -> Bool { a * 1 <= 1 * b }

    /// One star at one pose against one lens.
    static func pair(_ w: (x: Int, y: Int, z: Int), basis r: [[Int]], zoom q: Int, near: Int,
                     lens: (x: Int, y: Int, radius: Int)) -> RefPair {
        let c: (x: Int, y: Int, z: Int) = camera(w, r)
        let d: Int = c.z
        let limit: Int = (d * lens.radius) * (d * lens.radius)
        let zero: RefRatio = RefRatio(num: 0, den: 1)
        var out: RefPair = RefPair(camera: c, projected: false, insideViewport: false, edge: nil, overshoot: nil,
                                   u: nil, v: nil, n: 0, limit: limit, residual: zero, error: zero, insideLens: false)
        guard d > near else { return out }
        out.projected = true
        let ax: Int = q * (c.x < 0 ? -c.x : c.x)
        let ay: Int = q * (c.y < 0 ? -c.y : c.y)
        let half: Int = 4 * d
        out.u = RefRatio(num: q * c.x, den: half)
        out.v = RefRatio(num: q * c.y, den: half)
        let xInside: Bool = atMostOne(ax, over: half)
        let yInside: Bool = atMostOne(ay, over: half)
        out.insideViewport = xInside && yInside
        if !xInside {
            out.edge = c.x > 0 ? "right" : "left"
            out.overshoot = RefRatio(num: ax - half, den: half)
        } else if !yInside {
            out.edge = c.y > 0 ? "top" : "bottom"
            out.overshoot = RefRatio(num: ay - half, den: half)
        }
        // (u − Lx/256)·256·d = 256·q·c_x/4 − d·Lx; 256 is a multiple of 4, so the division is exact.
        let ex: Int = (256 * q * c.x) / 4 - d * lens.x
        let ey: Int = (256 * q * c.y) / 4 - d * lens.y
        let n: Int = ex * ex + ey * ey
        let scale: Int = (256 * d) * (256 * d)
        out.n = n
        out.residual = RefRatio(num: n, den: scale)
        out.error = RefRatio(num: n > limit ? n - limit : 0, den: scale)
        out.insideLens = n <= limit
        return out
    }

    /// The vector of a star.
    static func vector(_ star: StarlightSurveyorsStar) -> (x: Int, y: Int, z: Int) { (star.x, star.y, star.z) }

    /// The triple of a lens.
    static func triple(_ lens: StarlightSurveyorsLens) -> (x: Int, y: Int, radius: Int) {
        (lens.x, lens.y, lens.radius)
    }

    /// Every pair of checkpoint `k` at `pose`, in level order.
    static func pairs(_ level: StarlightSurveyorsLevel, checkpoint k: Int,
                      pose: StarlightSurveyorsPose) -> [RefPair] {
        let r: [[Int]] = basis(pose)
        var out: [RefPair] = []
        for p in level.checkpoints[k] {
            out.append(pair(vector(level.stars[p.star]), basis: r, zoom: pose.zoom, near: level.near,
                            lens: triple(level.lenses[p.lens])))
        }
        return out
    }

    /// Every bright star projected inside a lens of checkpoint `k`'s pairs, by star then pair order.
    static func glare(_ level: StarlightSurveyorsLevel, checkpoint k: Int,
                      pose: StarlightSurveyorsPose) -> [RefGlare] {
        let r: [[Int]] = basis(pose)
        var out: [RefGlare] = []
        for b in 0..<level.stars.count where level.stars[b].kind == .bright {
            for p in level.checkpoints[k] {
                let seen: RefPair = pair(vector(level.stars[b]), basis: r, zoom: pose.zoom, near: level.near,
                                         lens: triple(level.lenses[p.lens]))
                if seen.projected && seen.insideLens {
                    out.append(RefGlare(star: b, lens: p.lens, n: seen.n, limit: seen.limit, residual: seen.residual))
                }
            }
        }
        return out
    }

    /// The first failure the commit names for `locks`, or nil when it wins.
    static func failure(_ level: StarlightSurveyorsLevel, locks: [StarlightSurveyorsPose]) -> RefFailure? {
        for k in 0..<locks.count {
            let judged: [RefPair] = pairs(level, checkpoint: k, pose: locks[k])
            for (index, p) in level.checkpoints[k].enumerated() {
                let seen: RefPair = judged[index]
                let radius: Int = level.lenses[p.lens].radius
                let allowed: RefRatio = RefRatio(num: radius * radius, den: 256 * 256)
                if !seen.projected {
                    return .depth(checkpoint: k, star: p.star, depth: seen.camera.z, near: level.near)
                }
                if let edge = seen.edge, let over = seen.overshoot {
                    return .edge(checkpoint: k, star: p.star, edge: edge, overshoot: over)
                }
                if !seen.insideLens {
                    return .aperture(checkpoint: k, star: p.star, lens: p.lens, residual: seen.residual,
                                     allowed: allowed)
                }
            }
            let glaring: [RefGlare] = glare(level, checkpoint: k, pose: locks[k])
            if let first = glaring.first {
                let radius: Int = level.lenses[first.lens].radius
                return .glare(checkpoint: k, star: first.star, lens: first.lens, residual: first.residual,
                              allowed: RefRatio(num: radius * radius, den: 256 * 256))
            }
        }
        if locks.count < level.checkpoints.count {
            return .unfinished(checkpoint: locks.count, locked: locks.count, total: level.checkpoints.count)
        }
        return nil
    }
}

// MARK: - Comparison helpers

/// The reference's own greatest common divisor of non-negative numbers.
private func refGCD(_ a: Int, _ b: Int) -> Int {
    var x: Int = a
    var y: Int = b
    while y != 0 {
        let t: Int = x % y
        x = y
        y = t
    }
    return x
}

/// a.num/a.den = b.num/b.den by 128-bit cross multiplication (both denominators positive).
private func sameRatio(_ a: RefRatio, _ b: RefRatio) -> Bool {
    guard a.den > 0 && b.den > 0 else { return false }
    let left: (high: Int, low: UInt) = a.num.multipliedFullWidth(by: b.den)
    let right: (high: Int, low: UInt) = b.num.multipliedFullWidth(by: a.den)
    return left.high == right.high && left.low == right.low
}

/// The kernel fraction as a reference ratio.
private func ratio(_ f: StarlightSurveyorsFraction) -> RefRatio { RefRatio(num: f.numerator, den: f.denominator) }

/// Whether the kernel fraction is reduced with a positive denominator (0 is 0/1).
private func isReduced(_ f: StarlightSurveyorsFraction) -> Bool {
    guard f.denominator > 0 else { return false }
    if f.numerator == 0 { return f.denominator == 1 }
    return refGCD(f.numerator < 0 ? -f.numerator : f.numerator, f.denominator) == 1
}

/// Whether the kernel fraction equals n/d (cross multiplied) and is reduced.
private func equals(_ f: StarlightSurveyorsFraction?, _ n: Int, _ d: Int) -> Bool {
    guard let f else { return false }
    return isReduced(f) && sameRatio(ratio(f), RefRatio(num: n, den: d))
}

/// Text of a reference ratio.
private func text(_ r: RefRatio?) -> String {
    guard let r else { return "nil" }
    return "\(r.num)/\(r.den)"
}

/// Text of a kernel fraction.
private func text(_ f: StarlightSurveyorsFraction?) -> String {
    guard let f else { return "nil" }
    return "\(f.numerator)/\(f.denominator)"
}

/// Whether an optional kernel fraction matches an optional reference ratio (both nil, or equal and reduced).
private func matches(_ f: StarlightSurveyorsFraction?, _ r: RefRatio?) -> Bool {
    if f == nil && r == nil { return true }
    guard let f, let r else { return false }
    return isReduced(f) && sameRatio(ratio(f), r)
}

/// Whether the kernel's failure is the reference's.
private func matches(_ kernel: StarlightSurveyorsFailure?, _ ref: RefFailure?) -> Bool {
    switch (kernel, ref) {
    case (nil, nil):
        return true
    case let (.depth(k1, s1, d1, n1)?, .depth(k2, s2, d2, n2)?):
        return k1 == k2 && s1 == s2 && d1 == d2 && n1 == n2
    case let (.edge(k1, s1, e1, o1)?, .edge(k2, s2, e2, o2)?):
        return k1 == k2 && s1 == s2 && e1.rawValue == e2 && matches(o1, o2)
    case let (.aperture(k1, s1, l1, r1, a1)?, .aperture(k2, s2, l2, r2, a2)?):
        return k1 == k2 && s1 == s2 && l1 == l2 && matches(r1, r2) && matches(a1, a2)
    case let (.glare(k1, s1, l1, r1, a1)?, .glare(k2, s2, l2, r2, a2)?):
        return k1 == k2 && s1 == s2 && l1 == l2 && matches(r1, r2) && matches(a1, a2)
    case let (.unfinished(k1, l1, t1)?, .unfinished(k2, l2, t2)?):
        return k1 == k2 && l1 == l2 && t1 == t2
    default:
        return false
    }
}

/// The differences between a kernel pair report and the reference's pair.
private func pairDifferences(_ label: String, _ k: StarlightSurveyorsPairReport, _ r: RefPair) -> [String] {
    var out: [String] = []
    if k.camera.x != r.camera.x || k.camera.y != r.camera.y || k.camera.z != r.camera.z {
        out.append("\(label) camera (\(k.camera.x), \(k.camera.y), \(k.camera.z)) vs \(r.camera)")
    }
    if k.projected != r.projected { out.append("\(label) projected \(k.projected) vs \(r.projected)") }
    let fractions: [StarlightSurveyorsFraction] = [k.residual, k.error]
    for f in fractions where !isReduced(f) { out.append("\(label) fraction \(text(f)) not reduced") }
    if r.projected {
        if k.insideViewport != r.insideViewport { out.append("\(label) inside viewport \(k.insideViewport)") }
        if k.edge?.rawValue != r.edge {
            out.append("\(label) edge \(String(describing: k.edge)) vs \(r.edge ?? "nil")")
        }
        if !matches(k.overshoot, r.overshoot) {
            out.append("\(label) overshoot \(text(k.overshoot)) vs \(text(r.overshoot))")
        }
        if !matches(k.u, r.u) { out.append("\(label) u \(text(k.u)) vs \(text(r.u))") }
        if !matches(k.v, r.v) { out.append("\(label) v \(text(k.v)) vs \(text(r.v))") }
        if k.n != r.n { out.append("\(label) N \(k.n) vs \(r.n)") }
        if k.limit != r.limit { out.append("\(label) limit \(k.limit) vs \(r.limit)") }
        if !matches(k.residual, r.residual) {
            out.append("\(label) residual \(text(k.residual)) vs \(text(r.residual))")
        }
        if !matches(k.error, r.error) { out.append("\(label) error \(text(k.error)) vs \(text(r.error))") }
        if k.insideLens != r.insideLens { out.append("\(label) inside lens \(k.insideLens) vs \(r.insideLens)") }
    } else {
        if k.u != nil || k.v != nil { out.append("\(label) position given while not projected") }
        if k.n != 0 || k.residual.numerator != 0 || k.error.numerator != 0 || k.insideLens {
            out.append("\(label) N \(k.n), residual, error or inside lens set while not projected")
        }
    }
    return out
}

/// The differences between a kernel checkpoint report and the reference at `pose`.
private func checkpointDifferences(_ level: StarlightSurveyorsLevel, _ kernel: StarlightSurveyorsCheckpointReport,
                                   checkpoint k: Int, pose: StarlightSurveyorsPose, locked: Bool) -> [String] {
    var out: [String] = []
    let label: String = "checkpoint \(k)"
    if kernel.checkpoint != k { out.append("\(label) index \(kernel.checkpoint)") }
    if kernel.pose != pose { out.append("\(label) pose \(kernel.pose) vs \(pose)") }
    if kernel.locked != locked { out.append("\(label) locked \(kernel.locked) vs \(locked)") }
    let refPairs: [RefPair] = SkyReference.pairs(level, checkpoint: k, pose: pose)
    if kernel.pairs.count != refPairs.count {
        out.append("\(label) pair count \(kernel.pairs.count) vs \(refPairs.count)")
    } else {
        for index in 0..<refPairs.count {
            let pr: StarlightSurveyorsPairReport = kernel.pairs[index]
            let named: StarlightSurveyorsPair = level.checkpoints[k][index]
            if pr.checkpoint != k || pr.pair != index || pr.star != named.star || pr.lens != named.lens {
                out.append("\(label) pair \(index) names \(pr.checkpoint)/\(pr.pair)/\(pr.star)/\(pr.lens)")
            }
            out += pairDifferences("\(label) pair \(index)", pr, refPairs[index])
        }
    }
    let refGlare: [RefGlare] = SkyReference.glare(level, checkpoint: k, pose: pose)
    if kernel.glare.count != refGlare.count {
        out.append("\(label) glare count \(kernel.glare.count) vs \(refGlare.count)")
    } else {
        for index in 0..<refGlare.count {
            let g: StarlightSurveyorsGlare = kernel.glare[index]
            let r: RefGlare = refGlare[index]
            if g.checkpoint != k || g.star != r.star || g.lens != r.lens || g.n != r.n || g.limit != r.limit
                || !matches(g.residual, r.residual) {
                out.append("\(label) glare \(index): \(g.star)/\(g.lens)/\(g.n) vs \(r.star)/\(r.lens)/\(r.n)")
            }
        }
    }
    return out
}

/// Every difference between the kernel and the reference for one level, current pose and lock sequence: the basis and
/// every star's camera coordinates at every pose, every checkpoint report, the preview, the failure and the outcome.
private func differences(_ level: StarlightSurveyorsLevel, pose: StarlightSurveyorsPose,
                         locks: [StarlightSurveyorsPose]) -> [String] {
    var out: [String] = []
    let poses: [StarlightSurveyorsPose] = locks + [pose]
    for p in poses {
        let kernelBasis: [[Int]] = StarlightSurveyorsSky.basis(p)
        let refBasis: [[Int]] = SkyReference.basis(p)
        if kernelBasis != refBasis { out.append("basis at \(p): \(kernelBasis) vs \(refBasis)") }
        for (index, star) in level.stars.enumerated() {
            let kc: StarlightSurveyorsCamera = StarlightSurveyorsSky.camera(star, basis: kernelBasis)
            let rc: (x: Int, y: Int, z: Int) = SkyReference.camera(SkyReference.vector(star), refBasis)
            if kc.x != rc.x || kc.y != rc.y || kc.z != rc.z {
                out.append("star \(index) camera at \(p): (\(kc.x), \(kc.y), \(kc.z)) vs \(rc)")
            }
        }
    }
    let report: StarlightSurveyorsReport = StarlightSurveyorsSky.report(level, pose: pose, locks: locks)
    if report.checkpoints.count != locks.count {
        out.append("checkpoint reports \(report.checkpoints.count) vs \(locks.count)")
    } else {
        for k in 0..<locks.count {
            out += checkpointDifferences(level, report.checkpoints[k], checkpoint: k, pose: locks[k], locked: true)
        }
    }
    if locks.count < level.checkpoints.count {
        if let preview = report.preview {
            out += checkpointDifferences(level, preview, checkpoint: locks.count, pose: pose, locked: false)
        } else {
            out.append("preview missing")
        }
        let single: StarlightSurveyorsCheckpointReport = StarlightSurveyorsSky.checkpointReport(
            level, checkpoint: locks.count, pose: pose, locked: false)
        out += checkpointDifferences(level, single, checkpoint: locks.count, pose: pose, locked: false)
    } else if report.preview != nil {
        out.append("preview given with every checkpoint locked")
    }
    let refFailure: RefFailure? = SkyReference.failure(level, locks: locks)
    if !matches(report.failure, refFailure) {
        out.append("failure \(String(describing: report.failure)) vs \(String(describing: refFailure))")
    }
    if report.wins != (refFailure == nil) { out.append("wins \(report.wins)") }
    if StarlightSurveyorsSky.report(level, pose: pose, locks: locks) != report { out.append("not repeatable") }
    return out
}

// MARK: - Seeded level builder (private to this file)

/// A level under construction with the poses it was built to win at.
private struct LevelPlan {
    /// Stars in level order.
    var stars: [StarlightSurveyorsStar]
    /// Lenses in level order.
    var lenses: [StarlightSurveyorsLens]
    /// The near depth.
    var near: Int
    /// The zoom list.
    var zooms: [Int]
    /// The starting zoom.
    var zoom: Int
    /// The starting angles.
    var start: (x: Int, y: Int, z: Int)
    /// The turnable axes.
    var turnable: [StarlightSurveyorsAxis]
    /// The checkpoints.
    var checkpoints: [[StarlightSurveyorsPair]]
    /// The budget.
    var budget: Int
    /// The pose each checkpoint was built for.
    var poses: [StarlightSurveyorsPose]

    /// The level, or nil when the initializer refuses it.
    func level(_ id: String) -> StarlightSurveyorsLevel? {
        try? StarlightSurveyorsLevel(id: id, seed: 2_541, difficulty: 1, stars: stars, lenses: lenses, near: near,
                                     zooms: zooms, zoom: zoom, start: start, turnable: turnable,
                                     checkpoints: checkpoints, budget: budget, tutorial: false)
    }
}

/// Builds seeded levels: one designated star and one lens per pair, each star placed at a chosen camera point of its
/// checkpoint's pose (w = round(R·c*, S)), the lens centred on the reference projection; plain stars anywhere; bright
/// stars mostly kept only where they glare through no lens in use.
private enum PlanBuilder {
    /// The seven zoom quarters.
    static let quarters: [Int] = [4, 5, 6, 8, 10, 12, 16]

    /// A random pose with a zoom from `zooms`.
    static func pose(_ zooms: [Int], _ random: inout SeededRandom) -> StarlightSurveyorsPose {
        StarlightSurveyorsPose(x: random.int(0...71), y: random.int(-17...17), z: random.int(0...71),
                               zoom: zooms[random.int(0...(zooms.count - 1))])
    }

    /// A random non-zero direction.
    static func direction(_ random: inout SeededRandom) -> (x: Int, y: Int, z: Int) {
        while true {
            let w: (x: Int, y: Int, z: Int) = (random.int(-900...900), random.int(-900...900), random.int(-900...900))
            if w.x != 0 || w.y != 0 || w.z != 0 { return w }
        }
    }

    /// Whether a bright star at `w` glares through any lens in use at its checkpoint's pose.
    static func glares(_ w: (x: Int, y: Int, z: Int), _ plan: LevelPlan) -> Bool {
        for (k, pairs) in plan.checkpoints.enumerated() {
            let r: [[Int]] = SkyReference.basis(plan.poses[k])
            for p in pairs {
                let seen: RefPair = SkyReference.pair(w, basis: r, zoom: plan.poses[k].zoom, near: plan.near,
                                                      lens: SkyReference.triple(plan.lenses[p.lens]))
                if seen.projected && seen.insideLens { return true }
            }
        }
        return false
    }

    /// One seeded plan, or nil when a bounded placement failed.
    static func plan(_ random: inout SeededRandom) -> LevelPlan? {
        let near: Int = random.int(1...96)
        var zooms: [Int] = []
        for q in quarters where random.int(0...1) == 1 { zooms.append(q) }
        if zooms.isEmpty { zooms = [quarters[random.int(0...6)]] }
        var turnable: [StarlightSurveyorsAxis] = []
        for axis in StarlightSurveyorsAxis.allCases where random.int(0...2) > 0 { turnable.append(axis) }
        if turnable.isEmpty { turnable = [.y] }
        let checkpointCount: Int = random.int(1...3)
        var designated: [StarlightSurveyorsStar] = []
        var lenses: [StarlightSurveyorsLens] = []
        var checkpoints: [[StarlightSurveyorsPair]] = []
        var poses: [StarlightSurveyorsPose] = []
        for _ in 0..<checkpointCount {
            let p: StarlightSurveyorsPose = pose(zooms, &random)
            let r: [[Int]] = SkyReference.basis(p)
            var pairs: [StarlightSurveyorsPair] = []
            for _ in 0..<random.int(1...2) {
                var placed: Bool = false
                for _ in 0..<20 where !placed {
                    let d: Int = random.int((near + 30)...700)
                    let reach: Int = (2 * d) / p.zoom
                    let target: (x: Int, y: Int, z: Int) = (random.int(-reach...reach), random.int(-reach...reach), d)
                    let w: (x: Int, y: Int, z: Int) = SkyReference.world(target, r)
                    if abs(w.x) > 1024 || abs(w.y) > 1024 || abs(w.z) > 1024 { continue }
                    let c: (x: Int, y: Int, z: Int) = SkyReference.camera(w, r)
                    if c.z <= near { continue }
                    let radius: Int = random.int(12...48)
                    let span: Int = 256 - radius
                    let lx: Int = max(-span, min(span, SkyReference.roundHalfAway(64 * p.zoom * c.x, c.z)))
                    let ly: Int = max(-span, min(span, SkyReference.roundHalfAway(64 * p.zoom * c.y, c.z)))
                    let lens: StarlightSurveyorsLens = StarlightSurveyorsLens(x: lx, y: ly, radius: radius)
                    if lenses.contains(lens) { continue }
                    pairs.append(StarlightSurveyorsPair(star: designated.count, lens: lenses.count))
                    designated.append(StarlightSurveyorsStar(x: w.x, y: w.y, z: w.z, kind: .designated))
                    lenses.append(lens)
                    placed = true
                }
                if !placed { return nil }
            }
            checkpoints.append(pairs)
            poses.append(p)
        }
        let zoom: Int = zooms[random.int(0...(zooms.count - 1))]
        let start: StarlightSurveyorsPose = pose([zoom], &random)
        var plan: LevelPlan = LevelPlan(stars: designated, lenses: lenses, near: near, zooms: zooms, zoom: zoom,
                                        start: (start.x, start.y, start.z), turnable: turnable,
                                        checkpoints: checkpoints, budget: random.int(8...19), poses: poses)
        var extras: [StarlightSurveyorsStar] = []
        for _ in 0..<random.int(0...3) {
            let w: (x: Int, y: Int, z: Int) = direction(&random)
            extras.append(StarlightSurveyorsStar(x: w.x, y: w.y, z: w.z, kind: .plain))
        }
        for _ in 0..<random.int(0...3) {
            let w: (x: Int, y: Int, z: Int) = direction(&random)
            if random.int(0...3) == 0 || !glares(w, plan) {
                extras.append(StarlightSurveyorsStar(x: w.x, y: w.y, z: w.z, kind: .bright))
            }
        }
        if plan.stars.count + extras.count < 2 {
            let w: (x: Int, y: Int, z: Int) = direction(&random)
            extras.append(StarlightSurveyorsStar(x: w.x, y: w.y, z: w.z, kind: .plain))
        }
        // Interleave the extras with the designated stars and renumber the pairs.
        var order: [StarlightSurveyorsStar] = plan.stars + extras
        var place: [Int] = []
        for index in 0..<order.count { place.append(index) }
        var i: Int = order.count - 1
        while i > 0 {
            let j: Int = random.int(0...i)
            order.swapAt(i, j)
            place.swapAt(i, j)
            i -= 1
        }
        var newIndex: [Int] = Array(repeating: 0, count: order.count)
        for (position, old) in place.enumerated() { newIndex[old] = position }
        var renumbered: [[StarlightSurveyorsPair]] = []
        for pairs in plan.checkpoints {
            var row: [StarlightSurveyorsPair] = []
            for p in pairs { row.append(StarlightSurveyorsPair(star: newIndex[p.star], lens: p.lens)) }
            renumbered.append(row)
        }
        plan.stars = order
        plan.checkpoints = renumbered
        return plan
    }

    /// `pose` moved one to three steps on one axis (x and z wrap, y clamped) or one zoom setting.
    static func perturbed(_ pose: StarlightSurveyorsPose, _ zooms: [Int],
                          _ random: inout SeededRandom) -> StarlightSurveyorsPose {
        let delta: Int = random.int(1...3) * (random.int(0...1) == 0 ? -1 : 1)
        switch random.int(0...3) {
        case 0:
            return StarlightSurveyorsPose(x: ((pose.x + delta) % 72 + 72) % 72, y: pose.y, z: pose.z, zoom: pose.zoom)
        case 1:
            return StarlightSurveyorsPose(x: pose.x, y: max(-17, min(17, pose.y + delta)), z: pose.z, zoom: pose.zoom)
        case 2:
            return StarlightSurveyorsPose(x: pose.x, y: pose.y, z: ((pose.z + delta) % 72 + 72) % 72, zoom: pose.zoom)
        default:
            let zoom: Int = zooms[random.int(0...(zooms.count - 1))]
            return StarlightSurveyorsPose(x: pose.x, y: pose.y, z: pose.z, zoom: zoom)
        }
    }
}

// MARK: - Tests

@Suite("StarlightSurveyorsSky")
struct StarlightSurveyorsSkyTests {
    /// The fixture seed.
    static let fixtureSeed: UInt64 = 2_541
    /// The neighbouring-input seed (lock sequences and perturbations).
    static let neighbourSeed: UInt64 = 2_546
    /// The scale S.
    static let scale: Int = 16_384

    // MARK: Table, basis, rounding

    /// The 19 literals equal the reference's copy and lie within 0.5 of 16384·sin(5°·i) (the only use of platform
    /// trigonometry), and |sin² + cos² − 16384²| ≤ 23,171 for all 72 angles; symmetry and wrapping are exact.
    @Test("table within half a unit of platform sine; sin² + cos² bound for all 72 angles")
    func tableAgainstPlatformTrigonometry() {
        #expect(StarlightSurveyorsSky.scale == Self.scale)
        #expect(StarlightSurveyorsSky.sineTable == SkyReference.quarterTable)
        #expect(StarlightSurveyorsSky.sineTable.count == 19)
        for i in 0...18 {
            let exact: Double = Double(Self.scale) * Foundation.sin(Double(5 * i) * Double.pi / 180)
            let entry: Int = StarlightSurveyorsSky.sineTable[i]
            #expect(Swift.abs(Double(entry) - exact) <= 0.5, "entry \(i): \(entry) vs \(exact)")
        }
        var worst: Int = 0
        for a in 0..<72 {
            let s: Int = StarlightSurveyorsSky.sine(a)
            let c: Int = StarlightSurveyorsSky.cosine(a)
            let gap: Int = Swift.abs(s * s + c * c - Self.scale * Self.scale)
            worst = Swift.max(worst, gap)
            #expect(gap <= 23_171, "angle \(a): |sin² + cos² − S²| = \(gap)")
        }
        #expect(worst <= 23_171)
        #expect(StarlightSurveyorsSky.sine(0) == 0)
        #expect(StarlightSurveyorsSky.cosine(0) == Self.scale)
        for a in -144...144 {
            #expect(StarlightSurveyorsSky.sine(a) == SkyReference.sinStep(a), "sine \(a)")
            #expect(StarlightSurveyorsSky.cosine(a) == StarlightSurveyorsSky.sine(a + 18), "cosine \(a)")
            #expect(StarlightSurveyorsSky.sine(-a) == -StarlightSurveyorsSky.sine(a), "odd \(a)")
            #expect(StarlightSurveyorsSky.sine(a + 72) == StarlightSurveyorsSky.sine(a), "period \(a)")
        }
        #expect(StarlightSurveyorsSky.sine(71) == -StarlightSurveyorsSky.sine(1))
        #expect(StarlightSurveyorsSky.sine(-1) == StarlightSurveyorsSky.sine(71))
        #expect(StarlightSurveyorsSky.sine(72) == StarlightSurveyorsSky.sine(0))
    }

    /// Pose (0, 0, 0) gives exactly 16384·I at every zoom and c = w for 500 seeded directions.
    @Test("pose (0, 0, 0) gives 16384·I and c = w")
    func identityPose() {
        let identity: [[Int]] = [[Self.scale, 0, 0], [0, Self.scale, 0], [0, 0, Self.scale]]
        for q in PlanBuilder.quarters {
            #expect(StarlightSurveyorsSky.basis(StarlightSurveyorsPose(x: 0, y: 0, z: 0, zoom: q)) == identity)
        }
        var random: SeededRandom = SeededRandom(seed: Self.fixtureSeed)
        for _ in 0..<500 {
            let star: StarlightSurveyorsStar = StarlightSurveyorsStar(
                x: random.int(-1024...1024), y: random.int(-1024...1024), z: random.int(-1024...1024), kind: .plain)
            let c: StarlightSurveyorsCamera = StarlightSurveyorsSky.camera(star, basis: identity)
            #expect(c.x == star.x && c.y == star.y && c.z == star.z, "c = w for (\(star.x), \(star.y), \(star.z))")
        }
    }

    /// The basis equals the reference's closed-form entries rounded once, over every x and y and six z angles, with
    /// every entry inside ±16384.
    @Test("basis equals the closed-form Rz·Ry·Rx rounded once")
    func basisEqualsClosedForm() {
        let zs: [Int] = [0, 1, 17, 35, 53, 71]
        var mismatches: [String] = []
        var largest: Int = 0
        for z in zs {
            for y in -17...17 {
                for x in 0...71 {
                    let pose: StarlightSurveyorsPose = StarlightSurveyorsPose(x: x, y: y, z: z, zoom: 4)
                    let kernel: [[Int]] = StarlightSurveyorsSky.basis(pose)
                    let ref: [[Int]] = SkyReference.basis(x: x, y: y, z: z)
                    if kernel != ref && mismatches.count < 5 { mismatches.append("(\(x), \(y), \(z)): \(kernel)") }
                    for row in ref {
                        for entry in row { largest = Swift.max(largest, Swift.abs(entry)) }
                    }
                }
            }
        }
        #expect(mismatches == [])
        #expect(largest <= Self.scale)
    }

    /// Rounding is half away from zero on both signs, at the S and S² divisors and on 2,000 seeded values.
    @Test("rounding half away from zero on both signs")
    func roundingHalfAwayFromZero() {
        let s2: Int = Self.scale * Self.scale
        let cases: [(n: Int, d: Int, expected: Int)] = [
            (0, 2, 0), (1, 2, 1), (-1, 2, -1), (3, 2, 2), (-3, 2, -2), (5, 4, 1), (-5, 4, -1), (6, 4, 2), (-6, 4, -2),
            (7, 4, 2), (-7, 4, -2), (8191, 16_384, 0), (8192, 16_384, 1), (-8192, 16_384, -1), (-8191, 16_384, 0),
            (24_576, 16_384, 2), (-24_576, 16_384, -2), (s2 / 2, s2, 1), (-(s2 / 2), s2, -1), (s2 / 2 - 1, s2, 0),
            (-(s2 / 2 - 1), s2, 0), (3 * s2 / 2, s2, 2), (-(3 * s2 / 2), s2, -2)
        ]
        for c in cases {
            #expect(StarlightSurveyorsSky.rounded(c.n, by: c.d) == c.expected, "round(\(c.n), \(c.d))")
            #expect(SkyReference.roundHalfAway(c.n, c.d) == c.expected, "reference round(\(c.n), \(c.d))")
        }
        var random: SeededRandom = SeededRandom(seed: Self.fixtureSeed)
        let divisors: [Int] = [2, 4, 16_384, s2]
        for _ in 0..<2_000 {
            let d: Int = divisors[random.int(0...3)]
            let n: Int = random.int(-(1 << 44)...(1 << 44))
            #expect(StarlightSurveyorsSky.rounded(n, by: d) == SkyReference.roundHalfAway(n, d), "round(\(n), \(d))")
            #expect(StarlightSurveyorsSky.rounded(-n, by: d) == -StarlightSurveyorsSky.rounded(n, by: d), "mirror \(n)")
        }
    }

    // MARK: 500 seeded runs

    /// 500 seeded runs: constructed winning lock sequences (mode 0), partial locks (1), one lock perturbed (2), random
    /// locks (3) and lenses shrunk with the near depth raised (4); every basis entry, camera coordinate, pair report,
    /// glare, preview, failure and outcome equals the reference.
    @Test("500 seeded runs equal the independent reference")
    func fiveHundredSeededRunsEqualTheReference() {
        var levels: SeededRandom = SeededRandom(seed: Self.fixtureSeed)
        var moves: SeededRandom = SeededRandom(seed: Self.neighbourSeed)
        var runs: Int = 0
        var attempts: Int = 0
        var mismatches: [String] = []
        var codes: [String: Int] = [:]
        while runs < 500 && attempts < 20_000 {
            attempts += 1
            guard var plan = PlanBuilder.plan(&levels) else { continue }
            let mode: Int = runs % 5
            if mode == 4 {
                var lenses: [StarlightSurveyorsLens] = []
                for lens in plan.lenses {
                    // A quarter of the radius frees at least 8 units, so a shift of up to 8 stays in the viewport.
                    let radius: Int = Swift.max(4, lens.radius / 4)
                    lenses.append(StarlightSurveyorsLens(x: lens.x + moves.int(-8...8), y: lens.y + moves.int(-8...8),
                                                         radius: radius))
                }
                plan.lenses = lenses
                plan.near = Swift.min(256, plan.near + moves.int(0...200))
            }
            guard let level = plan.level("sky-\(runs)") else { continue }
            var locks: [StarlightSurveyorsPose] = plan.poses
            var pose: StarlightSurveyorsPose = plan.poses[plan.poses.count - 1]
            if mode == 1 {
                locks = Array(plan.poses.prefix(moves.int(0...(plan.poses.count - 1))))
                pose = PlanBuilder.pose(level.zooms, &moves)
            } else if mode == 2 {
                let k: Int = moves.int(0...(locks.count - 1))
                locks[k] = PlanBuilder.perturbed(locks[k], level.zooms, &moves)
                pose = PlanBuilder.pose(level.zooms, &moves)
            } else if mode == 3 {
                locks = []
                for _ in 0..<moves.int(0...level.checkpoints.count) {
                    locks.append(PlanBuilder.pose(level.zooms, &moves))
                }
                pose = PlanBuilder.pose(level.zooms, &moves)
            }
            let diffs: [String] = differences(level, pose: pose, locks: locks)
            if !diffs.isEmpty && mismatches.count < 5 {
                mismatches.append("run \(runs) (mode \(mode)): " + diffs.prefix(4).joined(separator: "; "))
            }
            let report: StarlightSurveyorsReport = StarlightSurveyorsSky.report(level, pose: pose, locks: locks)
            codes[report.failure?.code ?? "won", default: 0] += 1
            runs += 1
        }
        #expect(runs == 500, "500 runs were drawn in \(attempts) attempts")
        #expect(mismatches == [], "kernel and reference disagree")
        #expect(codes["won", default: 0] > 0, "the runs include wins: \(codes)")
        #expect(codes["viewport", default: 0] > 0, "the runs include viewport failures: \(codes)")
        #expect(codes["aperture", default: 0] > 0, "the runs include aperture failures: \(codes)")
        #expect(codes["unfinished", default: 0] > 0, "the runs include unfinished commits: \(codes)")
    }

    // MARK: Hand cases

    /// The hand level: star 1 (index 0) the designated star under test, judged at checkpoint 1 against lens 1 (index
    /// 0); star 2 (index 1) designated at (0, 1, −500), behind the observatory at the start, required at checkpoint 2
    /// through lens 2 (0, 0, 16), which it threads at pose (36, 0, 0) (x turned 180°: c = (0, −1, 500)); extra stars
    /// follow from index 2. Start (0, 0, 0) at zoom 4, gimbals x and z, budget 24; the start never wins (star 2 is
    /// behind it).
    static func hand(_ star: (x: Int, y: Int, z: Int), lens: StarlightSurveyorsLens, near: Int = 16,
                     extras: [StarlightSurveyorsStar] = []) throws -> StarlightSurveyorsLevel {
        let tested: StarlightSurveyorsStar = StarlightSurveyorsStar(x: star.x, y: star.y, z: star.z, kind: .designated)
        let stars: [StarlightSurveyorsStar] = [tested, StarlightSurveyorsStar(x: 0, y: 1, z: -500, kind: .designated)]
            + extras
        let lenses: [StarlightSurveyorsLens] = [lens, StarlightSurveyorsLens(x: 0, y: 0, radius: 16)]
        let checkpoints: [[StarlightSurveyorsPair]] = [[StarlightSurveyorsPair(star: 0, lens: 0)],
                                                       [StarlightSurveyorsPair(star: 1, lens: 1)]]
        return try StarlightSurveyorsLevel(id: "hand", seed: 2_541, difficulty: 1, stars: stars, lenses: lenses,
                                           near: near, zooms: PlanBuilder.quarters, zoom: 4, start: (0, 0, 0),
                                           turnable: [.x, .z], checkpoints: checkpoints, budget: 24, tutorial: false)
    }

    /// The pose of checkpoint 1 at zoom `q`.
    static func first(_ q: Int) -> StarlightSurveyorsPose { StarlightSurveyorsPose(x: 0, y: 0, z: 0, zoom: q) }
    /// The pose that threads star 2 through lens 2.
    static let second: StarlightSurveyorsPose = StarlightSurveyorsPose(x: 36, y: 0, z: 0, zoom: 4)

    /// The commit's verdict with both checkpoints locked, checkpoint 1 at zoom `q`.
    static func verdict(_ level: StarlightSurveyorsLevel, _ q: Int) -> StarlightSurveyorsReport {
        StarlightSurveyorsSky.report(level, pose: second, locks: [first(q), second])
    }

    /// d = near is not projected (viewport, depth against near); d = near + 1 is projected and wins.
    @Test("near depth: d = near vs near + 1")
    func nearDepth() throws {
        let lens: StarlightSurveyorsLens = StarlightSurveyorsLens(x: 0, y: 0, radius: 32)
        let at: StarlightSurveyorsLevel = try Self.hand((0, 0, 100), lens: lens, near: 100)
        let atReport: StarlightSurveyorsReport = Self.verdict(at, 4)
        #expect(atReport.failure == .depth(checkpoint: 0, star: 0, depth: 100, near: 100))
        #expect(atReport.failure?.code == "viewport")
        #expect(!atReport.wins)
        let pair: StarlightSurveyorsPairReport? = atReport.checkpoints.first?.pairs.first
        #expect(pair?.projected == false)
        #expect(pair?.camera.z == 100)
        let beyond: StarlightSurveyorsLevel = try Self.hand((0, 0, 101), lens: lens, near: 100)
        let beyondReport: StarlightSurveyorsReport = Self.verdict(beyond, 4)
        #expect(beyondReport.failure == nil)
        #expect(beyondReport.wins)
        let projected: StarlightSurveyorsPairReport? = beyondReport.checkpoints.first?.pairs.first
        #expect(projected?.projected == true)
        #expect(equals(projected?.u, 0, 1) && equals(projected?.v, 0, 1))
        #expect(differences(at, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
        #expect(differences(beyond, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
    }

    /// q·|c_x| = 4d is inside (on the right edge, through a lens touching it, N = (d·r)²); 4d + 1 fails right with
    /// overshoot 1/404; the same on the y axis (top).
    @Test("viewport edge: q·|c| = 4d vs 4d + 1 on x and y; lens rim N = (d·r)²")
    func viewportEdge() throws {
        let right: StarlightSurveyorsLens = StarlightSurveyorsLens(x: 224, y: 0, radius: 32)
        let onEdge: StarlightSurveyorsLevel = try Self.hand((80, 0, 100), lens: right)
        let onReport: StarlightSurveyorsReport = Self.verdict(onEdge, 5)
        #expect(onReport.wins)
        let pair: StarlightSurveyorsPairReport? = onReport.checkpoints.first?.pairs.first
        #expect(pair?.insideViewport == true && pair?.edge == nil && pair?.overshoot == nil)
        #expect(equals(pair?.u, 1, 1))
        #expect(pair?.n == 3_200 * 3_200 && pair?.limit == 3_200 * 3_200 && pair?.insideLens == true)
        #expect(equals(pair?.error, 0, 1))
        let over: StarlightSurveyorsLevel = try Self.hand((81, 0, 101), lens: right)
        let overReport: StarlightSurveyorsReport = Self.verdict(over, 5)
        #expect(overReport.failure == .edge(checkpoint: 0, star: 0, edge: .right,
                                            overshoot: StarlightSurveyorsFraction(1, 404)))
        #expect(overReport.failure?.code == "viewport")
        let overPair: StarlightSurveyorsPairReport? = overReport.checkpoints.first?.pairs.first
        #expect(overPair?.insideViewport == false && overPair?.edge == .right)
        #expect(equals(overPair?.overshoot, 1, 404))
        let top: StarlightSurveyorsLens = StarlightSurveyorsLens(x: 0, y: 224, radius: 32)
        let onTop: StarlightSurveyorsLevel = try Self.hand((0, 80, 100), lens: top)
        #expect(Self.verdict(onTop, 5).wins)
        let overTop: StarlightSurveyorsLevel = try Self.hand((0, 81, 101), lens: top)
        #expect(Self.verdict(overTop, 5).failure == .edge(checkpoint: 0, star: 0, edge: .top,
                                                          overshoot: StarlightSurveyorsFraction(1, 404)))
        let bottom: StarlightSurveyorsLevel = try Self.hand((0, -101, 100), lens: top)
        #expect(Self.verdict(bottom, 4).failure == .edge(checkpoint: 0, star: 0, edge: .bottom,
                                                         overshoot: StarlightSurveyorsFraction(1, 100)))
        for level in [onEdge, over, onTop, overTop] {
            #expect(differences(level, pose: Self.second, locks: [Self.first(5), Self.second]) == [])
        }
    }

    /// A star past both edges names the x edge (left, (480 − 400)/400 = 1/5), never the y edge.
    @Test("the x edge before the y edge")
    func xEdgeBeforeYEdge() throws {
        let level: StarlightSurveyorsLevel = try Self.hand((-120, 130, 100),
                                                           lens: StarlightSurveyorsLens(x: 0, y: 0, radius: 32))
        let report: StarlightSurveyorsReport = Self.verdict(level, 4)
        #expect(report.failure == .edge(checkpoint: 0, star: 0, edge: .left,
                                        overshoot: StarlightSurveyorsFraction(1, 5)))
        #expect(report.checkpoints.first?.pairs.first?.edge == .left)
        #expect(differences(level, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
    }

    /// Lens (224, −1, 32) at zoom 4: c = (192, −1, 256) gives N = (d·r)² exactly (inside, wins); c = (255, −1, 255)
    /// gives N = (d·r)² + 1 (aperture: residual (8160² + 1)/65280² against 1/64, error 1/65280²).
    @Test("lens rim: N = (d·r)² vs (d·r)² + 1")
    func lensRim() throws {
        let lens: StarlightSurveyorsLens = StarlightSurveyorsLens(x: 224, y: -1, radius: 32)
        let rim: StarlightSurveyorsLevel = try Self.hand((192, -1, 256), lens: lens)
        let rimReport: StarlightSurveyorsReport = Self.verdict(rim, 4)
        #expect(rimReport.wins)
        let rimPair: StarlightSurveyorsPairReport? = rimReport.checkpoints.first?.pairs.first
        #expect(rimPair?.n == 8_192 * 8_192 && rimPair?.limit == 8_192 * 8_192 && rimPair?.insideLens == true)
        #expect(equals(rimPair?.residual, 1, 64))
        let outside: StarlightSurveyorsLevel = try Self.hand((255, -1, 255), lens: lens)
        let outReport: StarlightSurveyorsReport = Self.verdict(outside, 4)
        let n: Int = 8_160 * 8_160 + 1
        let scale: Int = 65_280 * 65_280
        #expect(outReport.failure == .aperture(checkpoint: 0, star: 0, lens: 0,
                                               residual: StarlightSurveyorsFraction(n, scale),
                                               allowed: StarlightSurveyorsFraction(1, 64)))
        #expect(outReport.failure?.code == "aperture")
        let outPair: StarlightSurveyorsPairReport? = outReport.checkpoints.first?.pairs.first
        #expect(outPair?.insideViewport == true)
        #expect(outPair?.n == n && outPair?.limit == n - 1 && outPair?.insideLens == false)
        #expect(equals(outPair?.error, 1, scale))
        #expect(differences(rim, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
        #expect(differences(outside, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
    }

    /// Star 1 at the centre of lens 1 (224, −1, 32); a bright star on the rim of lens 1 (N = (d·r)²) glares (residual
    /// 1/64 against 1/64); one unit outside (N = (d·r)² + 1) it does not, and the level wins.
    @Test("a bright star either side of a lens in use")
    func brightStarEitherSideOfALensInUse() throws {
        let lens: StarlightSurveyorsLens = StarlightSurveyorsLens(x: 224, y: -1, radius: 32)
        let inside: StarlightSurveyorsLevel = try Self.hand(
            (224, -1, 256), lens: lens, extras: [StarlightSurveyorsStar(x: 192, y: -1, z: 256, kind: .bright)])
        let inReport: StarlightSurveyorsReport = Self.verdict(inside, 4)
        #expect(inReport.failure == .glare(checkpoint: 0, star: 2, lens: 0, residual: StarlightSurveyorsFraction(1, 64),
                                           allowed: StarlightSurveyorsFraction(1, 64)))
        #expect(inReport.failure?.code == "glare")
        let glare: StarlightSurveyorsGlare? = inReport.checkpoints.first?.glare.first
        #expect(glare?.star == 2 && glare?.lens == 0 && glare?.n == 8_192 * 8_192 && glare?.limit == 8_192 * 8_192)
        let outside: StarlightSurveyorsLevel = try Self.hand(
            (224, -1, 256), lens: lens, extras: [StarlightSurveyorsStar(x: 255, y: -1, z: 255, kind: .bright)])
        let outReport: StarlightSurveyorsReport = Self.verdict(outside, 4)
        #expect(outReport.wins)
        #expect(outReport.checkpoints.first?.glare.isEmpty == true)
        #expect(differences(inside, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
        #expect(differences(outside, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
    }

    /// A bright star at the centre of lens 2, which only checkpoint 2 uses, does not glare at checkpoint 1; at
    /// checkpoint 2's pose it is behind the observatory, so the level wins.
    @Test("a bright star inside a lens the checkpoint does not use")
    func brightStarInsideAnUnusedLens() throws {
        let level: StarlightSurveyorsLevel = try Self.hand(
            (224, -1, 256), lens: StarlightSurveyorsLens(x: 224, y: -1, radius: 32),
            extras: [StarlightSurveyorsStar(x: 0, y: 0, z: 300, kind: .bright)])
        let report: StarlightSurveyorsReport = Self.verdict(level, 4)
        #expect(report.wins)
        #expect(report.checkpoints.first?.glare.isEmpty == true)
        let unused: StarlightSurveyorsPair = StarlightSurveyorsPair(star: 2, lens: 1)
        #expect(!level.checkpoints[0].contains(unused))
        #expect(differences(level, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
    }

    /// A required star behind the observatory (d = −200) fails viewport with its depth; it is not projected, has no
    /// position and zero N, residual and error. With only checkpoint 1 locked and star 1 threading its lens, the
    /// commit is unfinished (checkpoint 2, 1 of 2 locked).
    @Test("a star behind the observatory; unfinished after one lock")
    func starBehindTheObservatory() throws {
        let lens: StarlightSurveyorsLens = StarlightSurveyorsLens(x: 0, y: 0, radius: 32)
        let behind: StarlightSurveyorsLevel = try Self.hand((3, 0, -200), lens: lens)
        let report: StarlightSurveyorsReport = Self.verdict(behind, 4)
        #expect(report.failure == .depth(checkpoint: 0, star: 0, depth: -200, near: 16))
        let pair: StarlightSurveyorsPairReport? = report.checkpoints.first?.pairs.first
        #expect(pair?.projected == false && pair?.u == nil && pair?.v == nil)
        #expect(pair?.n == 0 && pair?.insideLens == false)
        #expect(equals(pair?.residual, 0, 1) && equals(pair?.error, 0, 1))
        let ahead: StarlightSurveyorsLevel = try Self.hand((0, 0, 200), lens: lens)
        let partial: StarlightSurveyorsReport = StarlightSurveyorsSky.report(ahead, pose: Self.first(4),
                                                                             locks: [Self.first(4)])
        #expect(partial.failure == .unfinished(checkpoint: 1, locked: 1, total: 2))
        #expect(partial.preview?.checkpoint == 1 && partial.preview?.locked == false)
        #expect(Self.verdict(ahead, 4).preview == nil)
        #expect(differences(behind, pose: Self.second, locks: [Self.first(4), Self.second]) == [])
        #expect(differences(ahead, pose: Self.first(4), locks: [Self.first(4)]) == [])
        #expect(differences(ahead, pose: Self.first(4), locks: []) == [])
    }

    /// Turning x or z wraps 0 → 71 and 71 → 0 (one action each); the basis at 71 is the basis at −1 by the table's
    /// symmetry.
    @Test("x and z wrap at 71 → 0 and 0 → 71")
    func gimbalsWrap() throws {
        let level: StarlightSurveyorsLevel = try Self.hand((0, 0, 200),
                                                           lens: StarlightSurveyorsLens(x: 0, y: 0, radius: 32))
        var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: level)
        try play.handle(.begin)
        #expect(play.stage == .playing)
        let steps: [(axis: StarlightSurveyorsAxis, step: StarlightSurveyorsStep, x: Int, z: Int)] = [
            (.x, .down, 71, 0), (.x, .up, 0, 0), (.z, .down, 0, 71), (.z, .up, 0, 0), (.x, .down, 71, 0),
            (.z, .down, 71, 71), (.x, .up, 0, 71), (.z, .up, 0, 0)
        ]
        for (index, s) in steps.enumerated() {
            let previous: String = play.fingerprint
            try play.apply(.turn(s.axis, s.step), expecting: previous)
            #expect(play.pose.x == s.x && play.pose.z == s.z && play.pose.y == 0, "step \(index): \(play.pose)")
            #expect(play.actionsSpent == index + 1)
        }
        let wrapped: [[Int]] = StarlightSurveyorsSky.basis(StarlightSurveyorsPose(x: 71, y: 0, z: 71, zoom: 4))
        #expect(wrapped == SkyReference.basis(x: -1, y: 0, z: -1))
    }
}
