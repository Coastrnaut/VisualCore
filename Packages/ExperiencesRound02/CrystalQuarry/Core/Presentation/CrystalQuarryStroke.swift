// CrystalQuarryStroke — feature 534 (R02-G24-04) T-R02G2404-003 (FR-R02G2404-001, 002; SC-R02G2404-001;
// clarification Q2; research R3–R5). The classifier of a cleavage stroke, in lattice terms only (the finger points read
// by `CrystalQuarryPicker.lattice(_:viewSize:snapshot:orbit:)`, so the result never depends on the orbit):
//   * the segment from the touch-down point to the current point is clipped to the slab rectangle −0.5 ≤ c ≤ W − 0.5,
//     −0.5 ≤ r ≤ H − 0.5 (a segment wholly outside, or non-finite input, gives no stroke: "start the stroke on the
//     slab");
//   * its angle θ = atan2(−Δr, Δc) (rows grow downward, so −Δr points up the face), folded into [0°, 180°), picks the
//     sector centred on horizontal 0°, rising 45°, vertical 90° or falling 135° (each 45° wide);
//   * within ``CrystalQuarryStroke/ambiguityBand`` (5°, edges included) of a sector boundary (22.5°, 67.5°, 112.5°,
//     157.5°) the direction is ambiguous (nil); a clipped segment of no length has no angle and is ambiguous too;
//   * with the clipped segment's midpoint (c, r), the plane is the level plane of that direction whose k − 0.5 is
//     nearest to r (horizontal), c (vertical), c + r (rising) or c − r (falling), ties to the lower k (the kernel's
//     plane k runs where that value, in cell-centre coordinates, equals k − 0.5); nil when the level has no plane of
//     that direction ("no <direction> plane in this level").
// The split cell is the cell picked at touch-down (research R5), carried as `start`. Presentation only: never changes
// the kernel.
import Foundation

/// A classified cleavage stroke (feature 534, clarification Q2; see the file header).
public struct CrystalQuarryStroke: Sendable, Equatable {
    /// The ambiguity band around each sector boundary, 5° in radians (edges included).
    public static let ambiguityBand: Double = 5.0 * Double.pi / 180

    /// The cell picked at touch-down: the cell the stroke splits.
    public let start: CrystalQuarryCell
    /// The cleavage direction of the stroke; nil when ambiguous (within the band of a sector boundary, or a clipped
    /// segment of no length).
    public let direction: CrystalQuarryCleavage?
    /// The level plane of ``direction`` nearest to the clipped segment's midpoint; nil when ambiguous or when the level
    /// has no plane of that direction.
    public let plane: CrystalQuarryPlane?
    /// The clipped segment's first end in fractional cell-centre coordinates (c, r).
    public let from: SIMD2<Double>
    /// The clipped segment's last end in fractional cell-centre coordinates (c, r).
    public let to: SIMD2<Double>

    /// A stroke of the given values (unchecked; ``classify(from:to:start:level:)`` builds the real ones).
    init(start: CrystalQuarryCell, direction: CrystalQuarryCleavage?, plane: CrystalQuarryPlane?,
         from: SIMD2<Double>, to: SIMD2<Double>) {
        self.start = start
        self.direction = direction
        self.plane = plane
        self.from = from
        self.to = to
    }

    /// Whether the stroke's direction is ambiguous (``direction`` is nil).
    public var isAmbiguous: Bool { direction == nil }

    /// The stroke of the segment `from` → `to` (fractional cell-centre coordinates (c, r), as read by
    /// `CrystalQuarryPicker.lattice(_:viewSize:snapshot:orbit:)`) started on `start` in `level`, by the rules of the
    /// file header; nil when an end is not finite, the lattice is empty, or the segment lies wholly off the slab.
    /// Deterministic.
    public static func classify(from: SIMD2<Double>, to: SIMD2<Double>, start: CrystalQuarryCell,
                                level: CrystalQuarryLevel) -> CrystalQuarryStroke? {
        guard level.width > 0, level.height > 0,
              let clipped = clip(from: from, to: to, width: level.width, height: level.height) else { return nil }
        let direction: CrystalQuarryCleavage? = Self.direction(clipped.to - clipped.from)
        var plane: CrystalQuarryPlane? = nil
        if let direction {
            let mid: SIMD2<Double> = (clipped.from + clipped.to) / 2
            plane = nearestPlane(direction, value: value(direction, at: mid), planes: level.planes)
        }
        return CrystalQuarryStroke(start: start, direction: direction, plane: plane, from: clipped.from,
                                   to: clipped.to)
    }

    /// The segment `from` → `to` clipped to the slab rectangle −0.5 ≤ c ≤ W − 0.5, −0.5 ≤ r ≤ H − 0.5 (Liang–Barsky;
    /// edges included); nil when an end is not finite or the segment lies wholly outside.
    static func clip(from: SIMD2<Double>, to: SIMD2<Double>, width: Int,
                     height: Int) -> (from: SIMD2<Double>, to: SIMD2<Double>)? {
        guard from.x.isFinite, from.y.isFinite, to.x.isFinite, to.y.isFinite else { return nil }
        let d: SIMD2<Double> = to - from
        let low: Double = -0.5
        let p: [Double] = [-d.x, d.x, -d.y, d.y]
        let q: [Double] = [from.x - low, Double(width) - 0.5 - from.x, from.y - low, Double(height) - 0.5 - from.y]
        var t0: Double = 0
        var t1: Double = 1
        for k in 0..<4 {
            if p[k] == 0 {
                if q[k] < 0 { return nil }
            } else {
                let t: Double = q[k] / p[k]
                if p[k] < 0 { t0 = max(t0, t) } else { t1 = min(t1, t) }
                if t0 > t1 { return nil }
            }
        }
        return (from + d * t0, from + d * t1)
    }

    /// The angle θ = atan2(−Δr, Δc) of the lattice step `delta` (Δc, Δr) folded into [0, π) radians; nil for a step of
    /// no length or a non-finite one.
    static func angle(_ delta: SIMD2<Double>) -> Double? {
        guard delta.x.isFinite, delta.y.isFinite, delta.x != 0 || delta.y != 0 else { return nil }
        var theta: Double = atan2(-delta.y, delta.x)
        if theta < 0 { theta += Double.pi }
        if theta >= Double.pi { theta -= Double.pi }
        return theta
    }

    /// The cleavage direction of the lattice step `delta` (Δc, Δr): the 45° sector of its folded angle centred on
    /// horizontal 0°, rising 45°, vertical 90° or falling 135°; nil within ``ambiguityBand`` of a boundary (22.5°,
    /// 67.5°, 112.5°, 157.5°) or for a step of no length.
    static func direction(_ delta: SIMD2<Double>) -> CrystalQuarryCleavage? {
        guard let theta = angle(delta) else { return nil }
        let eighth: Double = Double.pi / 8
        for k in 0..<4 where abs(theta - Double(2 * k + 1) * eighth) <= ambiguityBand { return nil }
        let sector: Int = Int(((theta + eighth) / (Double.pi / 4)).rounded(.down)) % 4
        switch sector {
        case 0: return .horizontal
        case 1: return .rising
        case 2: return .vertical
        default: return .falling
        }
    }

    /// The side value of `direction` at the fractional point `point` (c, r): r, c, c + r or c − r.
    static func value(_ direction: CrystalQuarryCleavage, at point: SIMD2<Double>) -> Double {
        switch direction {
        case .horizontal: return point.y
        case .vertical: return point.x
        case .rising: return point.x + point.y
        case .falling: return point.x - point.y
        }
    }

    /// The plane of `direction` among `planes` whose k − 0.5 is nearest to `value`, ties to the lower k; nil when
    /// `planes` holds none of that direction.
    static func nearestPlane(_ direction: CrystalQuarryCleavage, value: Double,
                             planes: [CrystalQuarryPlane]) -> CrystalQuarryPlane? {
        var best: CrystalQuarryPlane? = nil
        var bestDistance: Double = Double.infinity
        for plane in planes where plane.direction == direction {
            let distance: Double = abs(Double(plane.offset) - 0.5 - value)
            if let current = best {
                if distance < bestDistance || (distance == bestDistance && plane.offset < current.offset) {
                    best = plane
                    bestDistance = distance
                }
            } else {
                best = plane
                bestDistance = distance
            }
        }
        return best
    }
}
