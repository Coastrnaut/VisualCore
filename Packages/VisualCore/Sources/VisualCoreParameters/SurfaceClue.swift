// SurfaceClue — feature R03-F08 T-R03F08-008 (FR-R03F08-009; spec clarification Q3; contracts/controls-api.md).
// The CPU twin of `vc/clue3d.glsl` in VisualCoreRendering: the 2D clues of `ClueReference` placed on a 3D surface,
// triplanar by the dominant normal axis. The dominant axis is the largest |n| component, ties broken in the order x,
// y, z; the object-space position is projected onto the two other axes (x dominant → (z, y), y dominant → (x, z),
// z dominant → (x, y)) and wrapped into the clue cell −1…1 (y up) by p = 2 · fract(q / cell) − 1. Nothing throws: a
// cell size that is not finite and > 0, or a position whose q / cell is not finite, gives the cell (0, 0) and
// coverage 0.
import Foundation

/// The 2D clues of `ClueReference` on 3D surfaces, triplanar by the dominant normal axis; the CPU twin of
/// `vc_clueSurfaceCell` and `vc_clueSurface` in `vc/clue3d.glsl`.
public enum SurfaceClue {
    /// The axis whose plane a surface clue is drawn on.
    enum Axis: Int, CaseIterable, Sendable {
        /// The x axis dominates; the projected axes are (z, y).
        case x = 0
        /// The y axis dominates; the projected axes are (x, z).
        case y = 1
        /// The z axis dominates; the projected axes are (x, y).
        case z = 2
    }

    /// The dominant axis of `normal`: the largest |component|, ties broken in the order x, y, z. A zero normal gives
    /// x; a NaN component compares as in GLSL (`>=` is false), so the choice falls through to y or z.
    static func dominantAxis(normal: SIMD3<Double>) -> Axis {
        let a = SIMD3(abs(normal.x), abs(normal.y), abs(normal.z))
        if a.x >= a.y && a.x >= a.z { return .x }
        if a.y >= a.z { return .y }
        return .z
    }

    /// The projected point q of `position` for `axis`: x → (z, y), y → (x, z), z → (x, y).
    static func project(position: SIMD3<Double>, axis: Axis) -> SIMD2<Double> {
        switch axis {
        case .x: return SIMD2(position.z, position.y)
        case .y: return SIMD2(position.x, position.z)
        case .z: return SIMD2(position.x, position.y)
        }
    }

    /// p = 2 · fract(q / cell) − 1, or nil when `cell` is not finite and > 0 or q / cell is not finite.
    static func wrapped(position: SIMD3<Double>, normal: SIMD3<Double>, cell: Double) -> SIMD2<Double>? {
        guard cell > 0, cell.isFinite else { return nil }
        let f = project(position: position, axis: dominantAxis(normal: normal)) / cell
        guard f.x.isFinite, f.y.isFinite else { return nil }
        return 2 * (f - f.rounded(.down)) - 1
    }

    /// The clue-cell coordinate p = 2 · fract(q / cell) − 1 of `position` (object space) on the face whose dominant
    /// axis is that of `normal`; each component lies in −1…1. A `cell` that is not finite and > 0, or a position
    /// whose q / cell is not finite, gives (0, 0).
    public static func cell(position: SIMD3<Double>, normal: SIMD3<Double>, cell: Double) -> SIMD2<Double> {
        wrapped(position: position, normal: normal, cell: cell) ?? .zero
    }

    /// The antialiased coverage 0…1 of `shape` × `pattern` at `position` on the face of `normal`:
    /// `ClueReference.coverage` at `cell(position:normal:cell:)`. `antialias` is the soft-edge half width in cell
    /// units. A `cell` that is not finite and > 0, or a position whose q / cell is not finite, gives 0.
    public static func coverage(position: SIMD3<Double>, normal: SIMD3<Double>, cell: Double, shape: ClueShape,
                                pattern: CluePattern, antialias: Double) -> Double {
        guard let p = wrapped(position: position, normal: normal, cell: cell) else { return 0 }
        return ClueReference.coverage(shape: shape, pattern: pattern, at: p, antialias: antialias)
    }
}
