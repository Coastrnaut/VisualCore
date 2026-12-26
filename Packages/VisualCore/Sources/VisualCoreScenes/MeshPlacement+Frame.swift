// MeshPlacement+Frame.swift — feature R04-F04 T-R04F04-008 (lift L1; FR-R04F04-001, FR-R04F04-002, FR-R04F04-010;
// contract specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l1-frame-placement.md). A mesh turned, scaled
// and moved by a right-handed orthonormal frame, or stood along a direction. One internal loop does the work;
// `Mesh.framed` checks its input and calls it, `Mesh.aligned` builds the frame. The arithmetic order is fixed, so the
// digests equal the independent model of the feature. Pure and deterministic: no clock, no randomness, no GPU.

import VisualCoreMath

extension Mesh {
    /// The largest accepted error of a frame: |a · a − 1| for each axis a and |a · b| for each pair of axes.
    ///
    /// 1e-9, about a million times the rounding error of a frame of ``orthonormalFrame(_:)``. Exact constant; O(1).
    static let frameTolerance: Double = 1e-9

    /// This mesh with every position p at `origin` + `x`·(`scale`·p.x) + `y`·(`scale`·p.y) + `z`·(`scale`·p.z) and
    /// every normal n turned to `x`·n.x + `y`·n.y + `z`·n.z; texture coordinates and indices are unchanged.
    ///
    /// The frame moves the mesh's own axes onto `x`, `y` and `z`: it rotates and scales uniformly, so the winding, the
    /// unit normals and closedness are kept. The identity frame (origin 0, the coordinate axes) with scale 1 gives an
    /// equal mesh with the same digest (a −0 component may become +0). An empty mesh stays empty.
    ///
    /// - Parameters:
    ///   - origin: where the mesh's origin goes; finite.
    ///   - x: the image of the mesh's +x axis; unit length within 1e-9 of its square.
    ///   - y: the image of the mesh's +y axis; as `x`, and perpendicular to it within a dot product of 1e-9.
    ///   - z: the image of the mesh's +z axis; as `x`, perpendicular to both, on the side of `x` × `y`.
    ///   - scale: the uniform scale; finite and positive.
    /// - Throws: `MeshError.invalidInput`, with no mesh, in this order: a non-finite `origin`; a non-finite axis; a
    ///   `scale` that is not finite and positive; an axis a with |a · a − 1| > 1e-9; a pair of axes with
    ///   |a · b| > 1e-9; a frame that is not right-handed, (x × y) · z ≤ 0 (a mirror would turn the mesh inside out).
    /// - Exactness: IEEE 754 binary64, evaluated from left to right as written; equal inputs give bit-equal meshes.
    ///   Normals stay unit within about 1e-9. The result is not scanned: finite inputs near the end of the `Double`
    ///   range can give a position that is not finite, which `Mesh.validate` reports.
    /// - Complexity: O(vertices) time and one copy of the mesh. The counts are the input's, so no budget is taken.
    public func framed(origin: Vec3, x: Vec3, y: Vec3, z: Vec3, scale: Double = 1) throws(MeshError) -> Mesh {
        guard origin.isFinite else { throw .invalidInput("frame origin must be finite") }
        guard x.isFinite, y.isFinite, z.isFinite else { throw .invalidInput("frame axes must be finite") }
        guard scale.isFinite, scale > 0 else { throw .invalidInput("frame scale must be finite and positive") }
        let tolerance: Double = Mesh.frameTolerance
        for axis in [x, y, z] {
            let error: Double = abs(axis.dot(axis) - 1)
            guard error <= tolerance else { throw .invalidInput("frame axes must have unit length") }
        }
        let products: [Double] = [x.dot(y), y.dot(z), z.dot(x)]
        for product in products {
            guard abs(product) <= tolerance else { throw .invalidInput("frame axes must be perpendicular") }
        }
        guard x.cross(y).dot(z) > 0 else { throw .invalidInput("frame must be right-handed") }
        return mapped(origin: origin, x: x, y: y, z: z, scale: scale)
    }

    /// This mesh with its +y axis turned along `direction`, scaled by `scale` and its origin moved to `origin`.
    ///
    /// Uses d = `direction.normalized`, (e1, e2) = ``orthonormalFrame(_:)`` of d, and
    /// ``framed(origin:x:y:z:scale:)`` with the frame (e1, d, e2). The turn about `direction` itself is the one that
    /// frame fixes; use ``framed(origin:x:y:z:scale:)`` to choose it. A solid of revolution (about +y) shows no
    /// difference.
    ///
    /// - Parameters:
    ///   - direction: finite, of length 1e-150 … 1e150; it need not be unit.
    ///   - origin: where the mesh's origin goes; finite.
    ///   - scale: the uniform scale; finite and positive.
    /// - Throws: `MeshError.invalidInput`, with no mesh: first for a zero or non-finite `direction`, then as
    ///   ``framed(origin:x:y:z:scale:)``, whose unit-length check also refuses a direction whose squared length leaves
    ///   the `Double` range (outside the range above).
    /// - Exactness: as ``framed(origin:x:y:z:scale:)``; the axes are unit and perpendicular within a few roundings.
    /// - Complexity: O(vertices) time and one copy of the mesh; no budget is taken.
    public func aligned(along direction: Vec3, at origin: Vec3, scale: Double = 1) throws(MeshError) -> Mesh {
        guard direction.isFinite, direction != Vec3(0, 0, 0) else {
            throw .invalidInput("mesh direction must be finite and not zero")
        }
        let d: Vec3 = direction.normalized
        let frame: (e1: Vec3, e2: Vec3) = Mesh.orthonormalFrame(d)
        return try framed(origin: origin, x: frame.e1, y: d, z: frame.e2, scale: scale)
    }

    /// The loop of ``framed(origin:x:y:z:scale:)`` without its checks.
    ///
    /// `Mesh.capsule(from:to:radius:segments:minimumLength:budget:)` calls it directly, because the axis of a capsule
    /// about 1e-160 long is not unit within 1e-9 and that capsule must still be built. Range: any values; what is not
    /// a right-handed orthonormal frame gives a sheared or mirrored mesh. Positions and normals are mapped in two
    /// loops, so differing counts never trap. Exactness: the evaluation order below is fixed; with `scale` 1 the
    /// products `scale` · p are exact. Cost: O(vertices).
    func mapped(origin: Vec3, x: Vec3, y: Vec3, z: Vec3, scale: Double) -> Mesh {
        var mesh: Mesh = self
        for i in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[i]
            mesh.positions[i] = origin + x * (scale * p.x) + y * (scale * p.y) + z * (scale * p.z)
        }
        for i in 0..<mesh.normals.count {
            let n: Vec3 = mesh.normals[i]
            mesh.normals[i] = x * n.x + y * n.y + z * n.z
        }
        return mesh
    }
}
