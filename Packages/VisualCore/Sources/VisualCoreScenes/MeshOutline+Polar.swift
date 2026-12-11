// MeshOutline+Polar — feature R03-G09-04 T-R03G0904-004 (research D0, D1; owner ruling 2026-12-03: reusable logic
// lives in VisualCore). The polar outline: one radius per equally spaced spoke angle plus a turn, with optional
// samples between spokes whose radius moves linearly in angle. Lifted from Harmonic Archipelago's crown star (which
// adopts it with one sample per spoke, bit for bit) and first needed with several samples by Polar Waveglass's rim.
//
// Every function is pure and deterministic (IEEE 754 arithmetic, no fused multiply-add assumed).

import Foundation
import VisualCoreMath

extension MeshOutline {
    /// The closed polar outline through `radii`: spoke j of m = `radii.count` at angle 2π j ÷ m + `from` (radians,
    /// counter-clockwise from +x) and radius `radii[j]`, with `samples` − 1 extra points on each segment between
    /// spoke j and spoke (j + 1) mod m.
    ///
    /// With n = `samples`, point (j, k) for j = 0 … m − 1 and k = 0 … n − 1 (emitted in that order, k fastest):
    /// - k = 0 (a spoke): angle `2 * Double.pi * Double(j) / Double(m) + from`, radius `radii[j]` exactly. This is
    ///   the expression of Harmonic Archipelago's crown term for term, so `samples` 1 reproduces it bit for bit.
    /// - k > 0: with t = Double(k) ÷ Double(n), angle 2π · (Double(j) + t) ÷ Double(m) + `from` and radius
    ///   (1 − t) · radii[j] + t · radii[(j + 1) mod m].
    ///
    /// The point is (radius · cos angle, radius · sin angle). The m · n angles strictly increase over one turn, so the
    /// outline is counter-clockwise (positive area); with every radius positive it is star-shaped about the origin
    /// and never self-intersects, which `Mesh.extrusion` accepts.
    ///
    /// Range: m ≥ 3; every radius finite and > 0; `samples` ≥ 1; `from` finite. Points m · `samples`.
    /// Cost: O(m · samples). Deterministic: equal inputs give bit-equal points.
    /// - Throws: `.invalidInput` naming the radius count, a radius, the sample count or the start angle when it is
    ///   out of range.
    public static func polar(radii: [Double], samples: Int, from: Double = 0) throws(MeshError) -> [Vec2] {
        let m: Int = radii.count
        guard m >= 3 else { throw .invalidInput("a polar outline needs at least 3 radii") }
        guard radii.allSatisfy({ $0.isFinite && $0 > 0 }) else {
            throw .invalidInput("polar radii must be finite and positive")
        }
        guard samples >= 1 else { throw .invalidInput("a polar outline needs at least 1 sample per spoke") }
        guard from.isFinite else { throw .invalidInput("the polar start angle must be finite") }
        var points: [Vec2] = []
        points.reserveCapacity(m * samples)
        for j in 0..<m {
            for k in 0..<samples {
                let angle: Double
                let radius: Double
                if k == 0 {
                    angle = 2 * Double.pi * Double(j) / Double(m) + from
                    radius = radii[j]
                } else {
                    let t: Double = Double(k) / Double(samples)
                    angle = 2 * Double.pi * (Double(j) + t) / Double(m) + from
                    radius = (1 - t) * radii[j] + t * radii[(j + 1) % m]
                }
                points.append(Vec2(radius * cos(angle), radius * sin(angle)))
            }
        }
        return points
    }
}
