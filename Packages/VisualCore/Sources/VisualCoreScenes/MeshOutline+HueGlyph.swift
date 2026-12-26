// MeshOutline+HueGlyph — feature R03-G17-04 T-R03G1704-004 (research D0; contract
// specs/r03-g17-04-procedural-geometry-scene-compiler/contracts/scene.md §1; owner ruling 2026-12-03: reusable logic
// lives in VisualCore). The closed outline of a colour-free hue glyph, lifted from Color Vaults' beacon outline (which
// adopts it bit for bit) for every scene that draws a `HueGlyph` as a flat badge.
//
// Feature R03-G19-04 T-R03G1904-004 (research D0; contract
// specs/r03-g19-04-procedural-geometry-scene-compiler/contracts/scene.md §1): `glyphShape(_:circumradius:)`, the same
// outline keyed by a shape index alone, which `hueGlyph` forwards to bit for bit.
//
// Every function is pure and deterministic (IEEE 754 arithmetic, no fused multiply-add assumed).

import Foundation
import VisualCoreMath

extension MeshOutline {
    /// The closed counter-clockwise outline of a colour-free hue glyph: shape 0 a 12-gon from π / 2 (a circle),
    /// 1 a triangle from π / 2, 2 a square from π / 4, 3 a diamond from π / 2, every vertex at `circumradius`.
    /// Exactly `polar(radii: Array(repeating: circumradius, count: n), samples: 1, from: a)`, computed through
    /// ``glyphShape(_:circumradius:)``.
    ///
    /// The marks of `glyph` are not drawn here; a caller places them itself. A shape outside 0 … 2 is drawn as the
    /// diamond (a `HueGlyph` reached through `HueStep.glyph` always has shape 0 … 3).
    ///
    /// Range: `circumradius` finite and > 0. Points 12, 3, 4 or 4 for shapes 0 … 3. Cost: O(12). Deterministic: equal
    /// inputs give bit-equal points.
    /// - Throws: `.invalidInput` (from `polar`) when `circumradius` is not finite and positive.
    public static func hueGlyph(_ glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2] {
        try glyphShape(glyph.shape, circumradius: circumradius)
    }

    /// The closed counter-clockwise outline of colour-free glyph shape `shape`: 0 a 12-gon from π / 2 (a circle),
    /// 1 a triangle from π / 2, 2 a square from π / 4, any other value a diamond from π / 2, every vertex at
    /// `circumradius`. Exactly `polar(radii: Array(repeating: circumradius, count: n), samples: 1, from: a)`; the
    /// outline of ``hueGlyph(_:circumradius:)`` for a glyph of that shape, for scenes that tag objects by shape alone.
    ///
    /// Range: any `shape`; `circumradius` finite and > 0. Points 12, 3, 4 or 4 (shape 0, 1, 2, any other). Cost:
    /// O(12). Deterministic: equal inputs give bit-equal points (IEEE 754 arithmetic, no state).
    /// - Throws: `.invalidInput` (from `polar`) when `circumradius` is not finite and positive (0, negative, NaN or
    ///   infinite); no outline is returned.
    public static func glyphShape(_ shape: Int, circumradius: Double) throws(MeshError) -> [Vec2] {
        switch shape {
        case 0:
            return try polar(radii: Array(repeating: circumradius, count: 12), samples: 1, from: Double.pi / 2)
        case 1:
            return try polar(radii: Array(repeating: circumradius, count: 3), samples: 1, from: Double.pi / 2)
        case 2:
            return try polar(radii: Array(repeating: circumradius, count: 4), samples: 1, from: Double.pi / 4)
        default:
            return try polar(radii: Array(repeating: circumradius, count: 4), samples: 1, from: Double.pi / 2)
        }
    }
}
