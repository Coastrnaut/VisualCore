// MeshPlacement+DialMark.swift — feature R03-G10-04 T-R03G1004-004 (research D0, copy check 2; owner ruling
// 2026-12-03: reusable logic lives in VisualCore). The shape-not-colour dial mark lifted from Polar Waveglass's
// `mark(at:adjustable:detail:)` (R03-G09-04): a sphere when the dial may change, a bevelled cube when it is fixed.
// Standing Wave Garden's mode marks use it with their own sizes.

import Foundation
import VisualCoreMath

extension Mesh {
    /// A dial mark at `centre`: a closed sphere of `radius` (`sphereSegments`) when `adjustable`, else a closed
    /// bevelled cube of edge `cubeSize` and bevel `cubeBevel` (`bevelSegments`) moved to `centre`.
    ///
    /// The adjustable mark is exactly `Mesh.sphere(centre:radius:segments:)`; the fixed one is exactly
    /// `Mesh.bevelledBox(size: (cubeSize, cubeSize, cubeSize), radius: cubeBevel, segments:)` then
    /// ``translated(by:)``, the same calls in the same order as the scene compilers it replaces, so their meshes and
    /// digests are unchanged. The shape, not a colour, tells the two apart.
    ///
    /// Range: finite `centre`; adjustable: `radius` finite and positive, `sphereSegments` ≥ 2; fixed: `cubeSize`
    /// finite and positive, `cubeBevel` clamped to 0 … cubeSize ÷ 2 and `bevelSegments` to 1 … 16 by the box. The
    /// unused size of the other shape is ignored. Cost: O(sphereSegments²) or O(bevelSegments²). Deterministic:
    /// equal inputs give bit-equal meshes. - Throws: `.invalidInput` for a non-finite `centre`; otherwise the
    /// builders' `MeshError` (`.invalidInput`, `.budget`).
    public static func dialMark(at centre: Vec3, adjustable: Bool, radius: Double, cubeSize: Double,
                                cubeBevel: Double, sphereSegments: Int,
                                bevelSegments: Int) throws(MeshError) -> Mesh {
        guard centre.isFinite else { throw .invalidInput("dial mark centre must be finite") }
        if adjustable {
            return try Mesh.sphere(centre: centre, radius: radius, segments: sphereSegments)
        }
        let cube: Mesh = try Mesh.bevelledBox(size: Vec3(cubeSize, cubeSize, cubeSize), radius: cubeBevel,
                                              segments: bevelSegments)
        return cube.translated(by: centre)
    }
}
