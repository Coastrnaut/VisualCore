// HueGlyphClue — feature R03-G03-07 T-R03G0307-004 (FR-R03G0307-008; research D1; contracts/guide.md
// §VisualCoreParameters). The colour-free glyph of a hue step drawn as a shared clue of `ClueReference`: glyph shape
// 0 circle, 1 triangle, 2 square, 3 diamond maps to the `ClueShape` of the same name, and marks 1, 2, 3 map to the
// patterns solid, stripes, dots. The 12 steps give 12 distinct (shape, pattern) pairs, none crosshatched, so the root
// clue (the same shape, crosshatched) never equals a voice clue. A wheel position is rounded to its step by
// floor(s + 0.5) reduced mod 12. The CPU twin of `vc/hueclue.glsl` in VisualCoreRendering. Pure and deterministic:
// nothing throws, and a wheel position that is not finite has no step and gives coverage 0.
import VisualCoreMath

/// The shared clue (shape × pattern) of a hue glyph; the CPU twin of `vc/hueclue.glsl`.
public struct HueGlyphClue: Sendable, Equatable {
    /// The clue shape: glyph shape 0 → circle, 1 → triangle, 2 → square, 3 → diamond.
    /// Range: those four `ClueShape` cases. Cost: O(1). Deterministic.
    public let shape: ClueShape

    /// The clue pattern: marks 1 → solid, 2 → stripes, 3 → dots; crosshatch only for a `root` clue.
    /// Range: solid, stripes, dots, crosshatch. Cost: O(1). Deterministic.
    public let pattern: CluePattern

    /// Creates the clue from its parts; used by `root(_:)`. Cost: O(1). Deterministic.
    init(shape: ClueShape, pattern: CluePattern) {
        self.shape = shape
        self.pattern = pattern
    }

    /// The clue of `glyph`: shape 0 … 3 → circle, triangle, square, diamond; marks 1 … 3 → solid, stripes, dots.
    /// Total over `HueGlyph`. The `default` branches (→ diamond, → dots) are unreachable for a valid glyph, since
    /// `HueGlyph` has an internal initializer and its decoder refuses values outside those ranges.
    /// Range: 4 shapes × 3 patterns, never crosshatch. Cost: O(1). Deterministic.
    public init(glyph: HueGlyph) {
        let shape: ClueShape
        switch glyph.shape {
        case 0: shape = .circle
        case 1: shape = .triangle
        case 2: shape = .square
        default: shape = .diamond
        }
        let pattern: CluePattern
        switch glyph.marks {
        case 1: pattern = .solid
        case 2: pattern = .stripes
        default: pattern = .dots
        }
        self.init(shape: shape, pattern: pattern)
    }

    /// The clue of `step`: `init(glyph: step.glyph)`. Injective over the 12 steps.
    /// Range: 12 distinct (shape, pattern) pairs, never crosshatch. Cost: O(1). Deterministic.
    public init(step: HueStep) {
        self.init(glyph: step.glyph)
    }

    /// The root clue of `glyph`: the shape of `init(glyph:)` with the crosshatch pattern, so it never equals the
    /// clue of any step. Range: 4 shapes × crosshatch. Cost: O(1). Deterministic.
    public static func root(_ glyph: HueGlyph) -> HueGlyphClue {
        HueGlyphClue(shape: HueGlyphClue(glyph: glyph).shape, pattern: .crosshatch)
    }

    /// The hue step nearest the wheel position `s` (in steps): floor(s + 0.5) reduced mod 12, so 11.6 → 0 and
    /// −0.6 → 11. The reduction is done in `Double`, so any finite `s` is accepted without integer overflow.
    /// Range: a step 0 … 11, or nil when `s` is not finite. Cost: O(1). Deterministic.
    public static func step(wheelStep s: Double) -> HueStep? {
        guard s.isFinite else { return nil }
        var m = (s + 0.5).rounded(.down).truncatingRemainder(dividingBy: Double(HueStep.count))
        if m < 0 { m += Double(HueStep.count) }
        return HueStep(Int(m))
    }

    /// The antialiased coverage of the clue of `step(wheelStep:)` at `position` on the face of `normal`:
    /// `SurfaceClue.coverage` with that clue's shape and pattern. `cell` is the clue cell size and `antialias` the
    /// soft-edge half width in cell units, as in `SurfaceClue.coverage`.
    /// Range: 0 … 1; 0 when `wheelStep` is not finite, or when `cell` or the position is invalid for `SurfaceClue`.
    /// Cost: O(1). Deterministic.
    public static func coverage(position: SIMD3<Double>, normal: SIMD3<Double>, cell: Double, wheelStep: Double,
                                antialias: Double) -> Double {
        guard let step = step(wheelStep: wheelStep) else { return 0 }
        let clue = HueGlyphClue(step: step)
        return SurfaceClue.coverage(position: position, normal: normal, cell: cell, shape: clue.shape,
                                    pattern: clue.pattern, antialias: antialias)
    }
}
