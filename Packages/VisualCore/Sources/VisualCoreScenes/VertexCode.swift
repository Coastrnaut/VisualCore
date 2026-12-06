// VertexCode — feature R03-G06-05 T-R03G0605-004 (agent A) (research D1; contracts/look.md). The per-vertex part
// code shared by the round-three looks that shade parts of one merged mesh differently, lifted from Color Alchemy
// Spires (SpireDiscCodes.code(uvx:), its Double(code) ÷ 8 writes and SpireBeamShading's cap-fan fix) so the next
// game does not copy it. A `Mesh` has no colour or code stream, so the code travels in uv.x: a coded copy holds
// uv.x = code ÷ scale for consecutive runs of vertices, and a fragment decodes it with round(uv.x · scale) clamped to
// 0 … scale − 1. A power-of-two scale keeps code ÷ scale exact in Float. `cappedTube` re-marks the two cap fans of a
// capped `Mesh.tube` (whose fans carry disc texture coordinates) so that uv.y reads as the arc fraction 0 and 1 at
// the two ends. The GPU twin is vc_vertexCode of vc/code.glsl (VisualCoreRendering), equal at every code of scales
// 8, 16 and 64 and at ±0.49 ÷ scale around each. Foundation and VisualCoreMath only; no new dependency.
import Foundation
import VisualCoreMath

/// Why a vertex coding was refused.
public enum VertexCodeError: Error, Sendable, Equatable {
    /// The first refused input: "scale" (outside 2 … 256), "count" (a run below 1 vertex), "code" (outside
    /// 0 … scale − 1), "total" (run counts that do not add up to the vertex count), "uvs" (a uv count other than the
    /// vertex count) or "tube" (a capped tube that does not fit the mesh).
    case runs(reason: String)
}

/// One run of consecutive vertices that share a code.
///
/// Range: `count` ≥ 1 and `code` 0 … scale − 1 are checked by ``VertexCode/coded(_:runs:scale:)``, not here.
/// Cost: O(1). Deterministic: a plain value.
public struct VertexCodeRun: Sendable, Equatable {
    /// The number of consecutive vertices of the run (at least 1 to be accepted).
    public let count: Int
    /// The code written to every vertex of the run (0 … scale − 1 to be accepted).
    public let code: Int

    /// A run of `count` vertices with code `code` (unchecked; see the type's range).
    ///
    /// Cost: O(1). Deterministic.
    public init(count: Int, code: Int) {
        self.count = count
        self.code = code
    }
}

/// The per-vertex part code carried in uv.x (see the file header): encode, decode and the capped-tube arc fix.
///
/// Range: scales 2 … ``maxScale``. Cost: O(vertices) for the mesh functions, O(1) otherwise.
/// Deterministic: pure functions of their arguments; no time, randomness or global state.
public enum VertexCode {
    /// `mesh` with every vertex's uv.x set to 0 (code 0) and uv.y kept: the drawing of a part whose coding was
    /// refused (R03-G06-05 T-R03G0605-042). Cost: O(vertices). Deterministic.
    public static func uncoded(_ mesh: Mesh) -> Mesh {
        var copy: Mesh = mesh
        copy.uvs = mesh.uvs.map { Vec2(0, $0.y) }
        return copy
    }

    /// The largest scale: 256 codes (a byte).
    public static let maxScale: Int = 256
    /// The smallest scale: 2 codes.
    static let minScale: Int = 2

    /// A copy of `mesh` whose uv.x is `code ÷ scale` for consecutive runs of vertices; positions, normals, indices
    /// and uv.y are kept bit-equal.
    ///
    /// The checks run in this order, the first failure naming itself in `.runs(reason:)`: "scale" for a scale
    /// outside 2 … 256; "count" for a run of fewer than 1 vertex; "code" for a code outside 0 … scale − 1; "total"
    /// when the run counts do not add up to `mesh.positions.count`; "uvs" when `mesh.uvs.count` differs from it.
    ///
    /// - Parameters:
    ///   - mesh: Any mesh.
    ///   - runs: The runs in vertex order (the first run starts at vertex 0).
    ///   - scale: The number of codes, 2 … 256; a power of two keeps the written value exact in Float.
    /// - Throws: `VertexCodeError.runs(reason:)` as above.
    /// - Complexity: O(vertices + runs). Deterministic.
    public static func coded(_ mesh: Mesh, runs: [VertexCodeRun], scale: Int) throws(VertexCodeError) -> Mesh {
        guard scale >= minScale, scale <= maxScale else { throw .runs(reason: "scale") }
        for run in runs where run.count < 1 {
            throw .runs(reason: "count")
        }
        for run in runs where run.code < 0 || run.code >= scale {
            throw .runs(reason: "code")
        }
        var total: Int = 0
        for run in runs {
            let (sum, overflow) = total.addingReportingOverflow(run.count)
            guard !overflow else { throw .runs(reason: "total") }
            total = sum
        }
        guard total == mesh.positions.count else { throw .runs(reason: "total") }
        guard mesh.uvs.count == mesh.positions.count else { throw .runs(reason: "uvs") }
        var result: Mesh = mesh
        var index: Int = 0
        for run in runs {
            let value: Double = Self.value(code: run.code, scale: scale)
            for vertex in index..<(index + run.count) {
                result.uvs[vertex].x = value
            }
            index += run.count
        }
        return result
    }

    /// The uv.x written for `code` at `scale`: code ÷ scale.
    ///
    /// Range: `code` 0 … scale − 1 gives 0 … (scale − 1) ÷ scale; other codes are divided as given. A `scale`
    /// outside 2 … 256 is clamped into it. Cost: O(1). Deterministic.
    public static func value(code: Int, scale: Int) -> Double {
        Double(code) / Double(clampedScale(scale))
    }

    /// The code of a vertex from its uv.x: round(uvx · scale) (half away from zero) clamped to 0 … scale − 1; a
    /// non-finite uv.x gives 0. At scale 8 this is Color Alchemy Spires' rule.
    ///
    /// Range: any `uvx`; below 0 gives 0, above (scale − 1) ÷ scale gives scale − 1. A `scale` outside 2 … 256 is
    /// clamped into it. Inverse of ``value(code:scale:)`` for every code 0 … scale − 1, and stable within
    /// ±0.49 ÷ scale of each value. Cost: O(1). Deterministic.
    public static func code(uvx: Double, scale: Int) -> Int {
        guard uvx.isFinite else { return 0 }
        let n: Int = clampedScale(scale)
        let scaled: Double = (uvx * Double(n)).rounded()
        if scaled <= 0 { return 0 }
        if scaled >= Double(n - 1) { return n - 1 }
        return Int(scaled)
    }

    /// The arc fix of one capped `Mesh.tube` inside `mesh`: the first cap fan's uv.y becomes 0 and the second's 1,
    /// so uv.y reads as the arc fraction along the tube at its two ends; rings, every uv.x, positions, normals and
    /// indices are kept.
    ///
    /// The tube's vertices start at `start`: `points` rings of `sides + 1` vertices, then two fans of `sides + 1`
    /// vertices each (centre then rim), as `Mesh.tube(path:radius:sides:caps: true, closed: false)` lays them out.
    ///
    /// - Parameters:
    ///   - mesh: A mesh holding the tube (alone or merged with other parts).
    ///   - start: The index of the tube's first vertex, ≥ 0.
    ///   - points: The tube's distinct path points, ≥ 2.
    ///   - sides: The tube's sides after `Mesh.tube`'s clamp, 3 … 256.
    /// - Throws: `.runs(reason: "tube")` for a start below 0, fewer than 2 points, sides outside 3 … 256, a uv
    ///   count other than the vertex count, or (points + 2) · (sides + 1) vertices from `start` past the end.
    /// - Complexity: O(sides + vertices) (the copy). Deterministic.
    public static func cappedTube(_ mesh: Mesh, start: Int, points: Int,
                                  sides: Int) throws(VertexCodeError) -> Mesh {
        guard start >= 0, points >= 2, sides >= 3, sides <= maxScale,
              mesh.uvs.count == mesh.positions.count else { throw .runs(reason: "tube") }
        let width: Int = sides + 1
        let (rings, ringOverflow) = points.multipliedReportingOverflow(by: width)
        let (tube, tubeOverflow) = (points + 2).multipliedReportingOverflow(by: width)
        let (end, endOverflow) = start.addingReportingOverflow(tube)
        guard !ringOverflow, !tubeOverflow, !endOverflow, end <= mesh.positions.count else {
            throw .runs(reason: "tube")
        }
        var result: Mesh = mesh
        let first: Int = start + rings
        for vertex in first..<(first + width) {
            result.uvs[vertex].y = 0
        }
        for vertex in (first + width)..<end {
            result.uvs[vertex].y = 1
        }
        return result
    }

    /// `scale` clamped into 2 … ``maxScale``. Cost: O(1). Deterministic.
    static func clampedScale(_ scale: Int) -> Int {
        min(max(scale, minScale), maxScale)
    }
}
