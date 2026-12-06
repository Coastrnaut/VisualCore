// MeshSelection — feature R03-G06-05 T-R03G0605-033/034 (convergence round 1; CLAUDE.md rule 13). Two mesh helpers that
// Color Alchemy Spires and Gradient Locksmith each held privately:
//   - `subMesh(triangles:)`: the same vertices with only the listed triangles kept (the lit still tests' class masks);
//   - `screenQuad`: the backdrop quad in normalised device coordinates, the shared unit plane
//     (`Mesh.plane(subdivisions: 1)`, four corners, two triangles) scaled to −1 … 1 at z 0.
// Pure and deterministic.
import VisualCoreMath

extension Mesh {
    /// This mesh with only the triangles at `triangles` (indices into the triangle list, in the given order) kept;
    /// every vertex attribute is unchanged.
    ///
    /// Precondition: every index is in 0 ..< indices.count ÷ 3. Cost: O(triangles). Deterministic.
    public func subMesh(triangles: [Int]) -> Mesh {
        var copy: Mesh = self
        var kept: [UInt32] = []
        kept.reserveCapacity(triangles.count * 3)
        for t in triangles {
            kept.append(indices[t * 3])
            kept.append(indices[t * 3 + 1])
            kept.append(indices[t * 3 + 2])
        }
        copy.indices = kept
        return copy
    }

    /// The backdrop quad in normalised device coordinates: `Mesh.plane(subdivisions: 1)` with x and y doubled and z
    /// 0, so its corners are (±1, ±1, 0). Cost: O(1) after the first use. Deterministic.
    public static let screenQuad: Mesh = {
        var mesh: Mesh = Mesh.plane(subdivisions: 1)
        mesh.positions = mesh.positions.map { Vec3($0.x * 2, $0.y * 2, 0) }
        return mesh
    }()
}

extension ProjectedCoverage {
    /// The mean linear colour of an RGBA8 image of this mask's size over the set cells (each channel decoded through
    /// `decode`, a 256-entry table such as the sRGB decode table of the still tests), and the count of set cells; the
    /// mean is zero when no cell is set.
    ///
    /// Precondition: `rgba.count` ≥ 4 · size²; `decode.count` = 256. Cost: O(size²). Deterministic: cells in order.
    public func meanColour(rgba: [UInt8], decode: [Double]) -> (mean: SIMD3<Double>, pixels: Int) {
        var sum: SIMD3<Double> = .zero
        var pixels: Int = 0
        for p in 0..<cells.count where cells[p] {
            let o: Int = p * 4
            sum += SIMD3<Double>(decode[Int(rgba[o])], decode[Int(rgba[o + 1])], decode[Int(rgba[o + 2])])
            pixels += 1
        }
        return (pixels > 0 ? sum / Double(pixels) : .zero, pixels)
    }
}
