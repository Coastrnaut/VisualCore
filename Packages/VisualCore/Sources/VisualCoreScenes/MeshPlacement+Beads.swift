// MeshPlacement+Beads.swift — feature R03-G21-04 T-R03G2104-006 (clarify Q1; contract
// specs/r03-g21-04-procedural-geometry-scene-compiler/contracts/beads.md). A stack or trail of small marks merged into
// one mesh: spheres, bevelled cubes and flat badges in any mix. Pendulum Timeglass's echo stacks (R03-G19-04) were the
// first caller's private loop; Phase Garden's pollen trails and Time-Lock Labyrinth's paths use the same call.

import Foundation
import VisualCoreMath

/// The shape of one bead of ``Mesh/beads(at:shapes:)``: beads are told apart by shape, never by colour.
///
/// Range: per case below; out-of-range values are refused by the builder the case names. Cost: O(outline) to copy.
/// Deterministic.
public enum BeadShape: Sendable, Equatable {
    /// A closed sphere, `Mesh.sphere(centre:radius:segments:)`: `radius` finite and positive, `segments` ≥ 2.
    case sphere(radius: Double, segments: Int)
    /// A closed bevelled cube, `Mesh.bevelledBox(size:radius:segments:)` of (edge, edge, edge) moved to the centre:
    /// `edge` finite and positive, `bevel` clamped to 0 … edge ÷ 2 and `segments` to 1 … 16 by the box.
    case cube(edge: Double, bevel: Double, segments: Int)
    /// A closed flat prism, `Mesh.flatPrism(outline:depth:centre:)`: a simple counter-clockwise outline and a finite
    /// positive `depth`.
    case badge(outline: [Vec2], depth: Double)
}

extension Mesh {
    /// The beads `shapes[i]` at `centres[i]`, merged in index order into one mesh.
    ///
    /// Bit-equal to building each shape with the builder its case names and merging them with `Mesh.merged`; in
    /// particular to one ``dialMark(at:adjustable:radius:cubeSize:cubeBevel:sphereSegments:bevelSegments:)`` per bead
    /// (a sphere where adjustable, a cube where fixed), so the scene compilers that adopt it keep their digests.
    ///
    /// Range: at least one centre, as many shapes as centres, finite centres. Cost: O(Σ bead vertices).
    /// Deterministic: equal inputs give bit-equal meshes.
    /// - Throws: `.invalidInput`, before anything is built, for no centre, then unequal counts, then a centre that is
    ///   not finite; otherwise the builders' and `Mesh.merged`'s `MeshError`, unchanged.
    public static func beads(at centres: [Vec3], shapes: [BeadShape]) throws(MeshError) -> Mesh {
        guard !centres.isEmpty else { throw .invalidInput("beads need at least 1 centre") }
        guard centres.count == shapes.count else { throw .invalidInput("beads need one shape per centre") }
        for centre in centres where !centre.isFinite {
            throw .invalidInput("bead centres must be finite")
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(centres.count)
        for (index, centre) in centres.enumerated() {
            switch shapes[index] {
            case .sphere(let radius, let segments):
                meshes.append(try Mesh.sphere(centre: centre, radius: radius, segments: segments))
            case .cube(let edge, let bevel, let segments):
                let cube: Mesh = try Mesh.bevelledBox(size: Vec3(edge, edge, edge), radius: bevel, segments: segments)
                meshes.append(cube.translated(by: centre))
            case .badge(let outline, let depth):
                meshes.append(try Mesh.flatPrism(outline: outline, depth: depth, centre: centre))
            }
        }
        return try Mesh.merged(meshes)
    }
}
