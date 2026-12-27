// MoireLineRule — feature R03-G22-05 T-R03G2205-020 (agent A) (FR-R03G2205-003, 009, 012; contract
// specs/r03-g22-05-glsl-lighting-and-post-processing-v/contracts/look.md §The line rule). How a line thinner than a
// pixel is drawn so that it neither flickers nor vanishes: it keeps a least width in pixels, it is dimmed by the share
// it was widened, and its edge is one pixel soft. The rule needs the size of a pixel across the line; it comes from the
// derivative of the projection and not from a screen derivative, so the vertex stage and the CPU compute the same.
//
// Plain numbers and the shared camera only, no type of the game: another look with thin lines can take the file as it
// is. The GLSL twin is `mo_unitsPerPixel` with the width, fade and edge lines of `mo_vertex` and of the grating.
import Foundation
import VisualCoreMath

/// Width, fade and edge of a thin line on a screen: the CPU twin of the `mo_` line functions of the shaders.
///
/// Range: finite inputs and `unitsPerPixel` > 0; otherwise the width is `world`, the fade 1 and the edge 1 inside the
/// line. Cost: O(1). Deterministic.
public struct MoireLineRule: Sendable, Equatable {
    /// The least width of a drawn line in pixels, > 0 (1.25 in the standard look).
    public let pixels: Double
    /// The largest width in world units to which a line is widened, > 0 (0.30 in the standard look).
    public let limit: Double
    /// The least fade of a widened line, 0 … 1 (0.6 in the standard look).
    public let fadeFloor: Double

    /// The least |det J| of the projection's derivative, 1e-9: a plane seen edge-on.
    static let leastDeterminant: Double = 1e-9

    /// The rule of the three values, unchecked (the look checks them). Cost: O(1). Deterministic.
    public init(pixels: Double, limit: Double, fadeFloor: Double) {
        self.pixels = pixels
        self.limit = limit
        self.fadeFloor = fadeFloor
    }

    /// The drawn width: max(`world`, min(`limit`, `pixels` · `unitsPerPixel`)).
    ///
    /// Range: at least `world`; `world` itself unless `unitsPerPixel` > 0. Cost: O(1). Deterministic.
    public func width(world: Double, unitsPerPixel: Double) -> Double {
        guard unitsPerPixel > 0 else { return world }
        return max(world, min(limit, pixels * unitsPerPixel))
    }

    /// The opacity factor of a widened line: clamp(`world` ÷ (`pixels` · `unitsPerPixel`), `fadeFloor`, 1).
    ///
    /// Range: `fadeFloor` … 1; 1 unless `unitsPerPixel` > 0. Cost: O(1). Deterministic.
    public func fade(world: Double, unitsPerPixel: Double) -> Double {
        guard unitsPerPixel > 0 else { return 1 }
        return min(max(world / (pixels * unitsPerPixel), fadeFloor), 1)
    }

    /// The coverage of a line of `width` at `distance` from its middle: clamp(0.5 + (`width` ÷ 2 − `distance`) ÷
    /// `unitsPerPixel`, 0, 1).
    ///
    /// Range: 0 … 1, 0.5 on the edge; a hard edge (1 inside, 0 outside) unless `unitsPerPixel` > 0. Cost: O(1).
    /// Deterministic.
    public static func edge(width: Double, distance: Double, unitsPerPixel: Double) -> Double {
        guard unitsPerPixel > 0 else { return distance <= width / 2 ? 1 : 0 }
        return min(max(0.5 + (width / 2 - distance) / unitsPerPixel, 0), 1)
    }

    /// The world units that one pixel spans across the unit direction (`nx`, `ny`) of the plane z = `position`.z, from
    /// the derivative of the projection. `focal` is the view's height ÷ 2 ÷ tan(fov ÷ 2) in pixels, `aspect` its width
    /// ÷ height.
    ///
    /// With J the derivative of the pixel position by (x, y): |(nx · J11 − ny · J10, ny · J00 − nx · J01)| ÷ |det J|,
    /// |det J| held above 1e-9 for a plane seen edge-on. Range: > 0 for a position in front of the eye; an aspect that
    /// is not finite or not positive counts as 1. Cost: O(1), one view and one projection matrix. Deterministic.
    public static func unitsPerPixel(camera: OrbitCamera, focal: Double, aspect: Double, position: Vec3,
                                     nx: Double, ny: Double) -> Double {
        let shape: Double = aspect.isFinite && aspect > 0 ? aspect : 1
        let halfHeight: Double = focal * tan(camera.fovY / 2)
        return unitsPerPixel(clip: camera.viewProjection(aspect: shape), halfWidth: halfHeight * shape,
                             halfHeight: halfHeight, position: position, nx: nx, ny: ny)
    }

    /// The same from a ready clip matrix and the half sizes of the view in pixels, term by term as `mo_unitsPerPixel`.
    /// Range, determinism: as above. Cost: O(1) without a trigonometric call.
    static func unitsPerPixel(clip: Mat4, halfWidth: Double, halfHeight: Double, position: Vec3, nx: Double,
                              ny: Double) -> Double {
        let c: Vec4 = clip * Vec4(position, 1)
        let qx: Double = c.x / c.w
        let qy: Double = c.y / c.w
        let j00: Double = (clip.c0.x - qx * clip.c0.w) / c.w * halfWidth
        let j10: Double = (clip.c0.y - qy * clip.c0.w) / c.w * halfHeight
        let j01: Double = (clip.c1.x - qx * clip.c1.w) / c.w * halfWidth
        let j11: Double = (clip.c1.y - qy * clip.c1.w) / c.w * halfHeight
        let determinant: Double = j00 * j11 - j01 * j10
        let u: Double = nx * j11 - ny * j10
        let v: Double = ny * j00 - nx * j01
        return (u * u + v * v).squareRoot() / max(abs(determinant), leastDeterminant)
    }
}
