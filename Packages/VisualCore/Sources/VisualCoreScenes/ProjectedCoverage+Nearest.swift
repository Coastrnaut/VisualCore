// ProjectedCoverage+Nearest.swift — feature R03-G24-04 T-R03G2404-007 (contracts/lift.md L6; CLAUDE.md rule 13). Which
// mesh, and which of its triangles, a viewer sees at every pixel: the common part of the private rasters in the lit
// still tests of Pendulum Timeglass, Time-Lock Labyrinth, Phase Garden and Aurora Geode, which keep their own copies.
// Same projection (a vertex counts when its clip w is above 1e-9), same skipped triangles (a vertex behind the eye, or
// a doubled area of at most 1e-12), both windings, the pixel centre inside or on an edge, depth linear on the screen,
// start depth 1 and "less" wins. Test support (rule R5): compiled only with `DEBUG` or `VISUALCORE_AUTOMATION`.
#if DEBUG || VISUALCORE_AUTOMATION
import VisualCoreMath

extension ProjectedCoverage {
    /// Per pixel (row by row from the top) the index of the mesh and of its triangle that is nearest at the pixel's
    /// centre, −1 where nothing is; the first mesh, then the first triangle, wins a tie.
    ///
    /// Both lists hold size · size values, pixel (x, y) at y · size + x. A point whose computed depth is 1 or more, at
    /// or beyond the far plane, is dropped (a face exactly on that plane has depth 1 within rounding, so some of its
    /// pixels may stay); there is no near clip, but a triangle with a vertex behind the eye is skipped whole. No mesh
    /// gives −1 everywhere. Where everything lies before the far plane, the pixels found are those of
    /// ``mask(_:viewProjection:size:)``, except that an edge exactly through a pixel centre may round differently.
    ///
    /// Precondition: `size` in ``sizeRange``; an index outside a mesh's positions traps. Deterministic. Cost:
    /// O(size² + vertices + covered bounding boxes).
    public static func nearest(_ meshes: [Mesh], viewProjection: Mat4,
                               size: Int) -> (meshes: [Int], triangles: [Int]) {
        precondition(sizeRange.contains(size), "ProjectedCoverage size \(size) outside 1…4096")
        let count: Int = size * size
        var depths: [Double] = [Double](repeating: 1, count: count)
        var nearestMesh: [Int] = [Int](repeating: -1, count: count)
        var nearestTriangle: [Int] = [Int](repeating: -1, count: count)
        for index in 0..<meshes.count {
            visitInside(meshes[index], viewProjection: viewProjection, size: size) {
                (pixel: Int, triangle: Int, depth: Double) -> Void in
                guard depth < depths[pixel] else { return }
                depths[pixel] = depth
                nearestMesh[pixel] = index
                nearestTriangle[pixel] = triangle
            }
        }
        return (meshes: nearestMesh, triangles: nearestTriangle)
    }

    /// Calls `visit` for every pixel centre inside a triangle of `mesh`, triangles in order, the pixels of one triangle
    /// row by row from the top, with the triangle's index and its depth (clip z ÷ w) there.
    ///
    /// Range: `size` ≥ 1 (the caller checks it); triangles past the last full triple of indices are ignored.
    /// Deterministic. Cost: O(vertices + covered bounding boxes).
    static func visitInside(_ mesh: Mesh, viewProjection: Mat4, size: Int,
                            visit: (_ pixel: Int, _ triangle: Int, _ depth: Double) -> Void) {
        let scale: Double = Double(size)
        // Screen x, screen y from the top, depth, and 1 ÷ w (0 behind the eye).
        var points: [Vec4] = []
        points.reserveCapacity(mesh.positions.count)
        for position in mesh.positions {
            let clip: Vec4 = viewProjection * Vec4(position, 1)
            let w: Double = clip.w > 1e-9 ? 1 / clip.w : 0
            let x: Double = (clip.x * w * 0.5 + 0.5) * scale
            let y: Double = (0.5 - clip.y * w * 0.5) * scale
            points.append(Vec4(x, y, clip.z * w, w))
        }
        for triangle in 0..<mesh.triangleCount {
            let a: Vec4 = points[Int(mesh.indices[triangle * 3])]
            let b: Vec4 = points[Int(mesh.indices[triangle * 3 + 1])]
            let c: Vec4 = points[Int(mesh.indices[triangle * 3 + 2])]
            guard a.w > 0, b.w > 0, c.w > 0 else { continue }
            let area: Double = edge(a.x, a.y, b.x, b.y, c.x, c.y)
            guard abs(area) > 1e-12 else { continue }
            // Clamped to the picture before the conversion, so a far-off corner never leaves the range of `Int`.
            let minX: Double = max(0, min(a.x, min(b.x, c.x)).rounded(.down))
            let maxX: Double = min(scale - 1, max(a.x, max(b.x, c.x)).rounded(.up))
            let minY: Double = max(0, min(a.y, min(b.y, c.y)).rounded(.down))
            let maxY: Double = min(scale - 1, max(a.y, max(b.y, c.y)).rounded(.up))
            guard minX <= maxX, minY <= maxY else { continue }
            for y in Int(minY)...Int(maxY) {
                let py: Double = Double(y) + 0.5
                for x in Int(minX)...Int(maxX) {
                    let px: Double = Double(x) + 0.5
                    let u: Double = ((b.x - px) * (c.y - py) - (b.y - py) * (c.x - px)) / area
                    let v: Double = ((c.x - px) * (a.y - py) - (c.y - py) * (a.x - px)) / area
                    let s: Double = 1 - u - v
                    guard u >= 0, v >= 0, s >= 0 else { continue }
                    let depth: Double = u * a.z + v * b.z + s * c.z
                    visit(y * size + x, triangle, depth)
                }
            }
        }
    }
}
#endif
