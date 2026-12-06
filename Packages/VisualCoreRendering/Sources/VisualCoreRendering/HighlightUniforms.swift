// HighlightUniforms — feature R03-G06-06 T-R03G0606-008 (agent C) (research D6, D8 lift L8; contracts/interaction.md
// §VisualCoreRendering). The writer of the two selection highlight uniforms that Color Alchemy Spires held privately
// (`ColorAlchemySpiresShaders.highlightUniform`, `highlightCodeUniform`, `wholePartCode` and its `setHighlight`
// writes) and that Prism Symphony and Ripple Clockwork wrote with their own strength clamp, lifted so Gradient
// Locksmith and later games share one copy (owner ruling 2026-12-03: lift any helper a second game would copy). The
// names and values are Spires' own: `u_highlight` (float strength 0 … 1) and `u_highlightCode` (float, −1 for the
// whole part, else the element code the highlight covers), each through `ShaderProgram.setIfPresent`, so a program
// whose compiler removed a uniform (or never declared it) is skipped without a warning or a GL call. The GLSL reader
// is `vc_highlightCovered` in `vc/highlight.glsl`. No GLSL, no state, no GL object.
//
// R03-G07-06 T-R03G0706-006 (agent B) (research D6, D8 lift L8; specs/r03-g07-06-touch-and-spatial-interaction/
// contracts/interaction.md): the code-range writer `set(_:strength:codes:)` and its third uniform
// `u_highlightCodeHigh` (float, the last covered code), read by `vc_highlightCoveredRange`, for Bessel Fountain's dial
// highlights. The single-code `set(_:strength:code:)` is unchanged and does not write `u_highlightCodeHigh`.
import VisualCoreScenes

/// The selection highlight uniforms of a part draw (`vc_highlightCovered` in `vc/highlight.glsl`) and their writer.
///
/// Every program of a part class is shared by all parts of that class, and a GL uniform keeps its value until it is
/// written again. `set` therefore writes both uniforms on every call, the off values included, so no draw ever
/// inherits the previous draw's highlight. Holds no state; deterministic.
public enum HighlightUniforms {
    /// `float` highlight strength of the drawn part. Range: 0 … 1 (0 draws no highlight).
    public static let strength: String = "u_highlight"
    /// `float` the element code the highlight covers: ``wholePart`` (−1) for the whole part, otherwise the vertex
    /// code c of the covered element (the shader compares floor(code + 0.5) with the fragment's code).
    public static let code: String = "u_highlightCode"
    /// The ``code`` value of a whole-part highlight and of every unhighlighted draw: −1.
    public static let wholePart: Int = -1

    /// Writes the highlight uniforms of one part draw into `program`, which the caller has bound with `use()`:
    /// `u_highlight` `Float` of `SelectionHighlight.strength(strength)` (0 for a non-finite or non-positive
    /// strength, otherwise min(strength, 1)) and `u_highlightCode` `Float` of `code`. Both are written on every call
    /// in the order strength, code, so no draw inherits a previous draw's highlight from the shared program; a
    /// uniform the program lacks is skipped without a warning.
    ///
    /// - Parameters:
    ///   - program: The bound program of the part draw.
    ///   - strength: The highlight strength (a gain); any value, clamped as above.
    ///   - code: ``wholePart`` (the default) for the whole part, or the covered element's code.
    ///
    /// Cost: O(1), at most two `glUniform1f` calls. Deterministic.
    @MainActor
    public static func set(_ program: ShaderProgram, strength: Double, code: Int = wholePart) {
        program.setIfPresent(Self.strength, SelectionHighlight<Int>.strength(strength))
        program.setIfPresent(Self.code, Double(code))
    }

    // MARK: Code range (R03-G07-06 lift L8)

    /// `float` the last element code a code-range highlight covers (`vc_highlightCoveredRange`); ``code`` holds the
    /// first. Range: any code; a value below the first covers nothing (unless the first is below 0: the whole part).
    public static let codeHigh: String = "u_highlightCodeHigh"

    /// Writes the highlight uniforms of one part draw that covers a code range into `program`, which the caller has
    /// bound with `use()`: `u_highlight` `Float` of `SelectionHighlight.strength(strength)` (as
    /// ``set(_:strength:code:)``), `u_highlightCode` `Float` of `codes.lowerBound` and `u_highlightCodeHigh` `Float`
    /// of `codes.upperBound`. All three are written on every call in the order strength, code, code high, so no draw
    /// inherits a previous draw's highlight; a uniform the program lacks is skipped without a warning. A lower bound
    /// of ``wholePart`` (−1) highlights the whole part.
    ///
    /// - Parameters:
    ///   - program: The bound program of the part draw.
    ///   - strength: The highlight strength (a gain); any value, clamped as above.
    ///   - codes: The covered element codes, first … last.
    ///
    /// Range: any strength and range. Cost: O(1), at most three `glUniform1f` calls. Deterministic.
    @MainActor
    public static func set(_ program: ShaderProgram, strength: Double, codes: ClosedRange<Int>) {
        program.setIfPresent(Self.strength, SelectionHighlight<Int>.strength(strength))
        program.setIfPresent(Self.code, Double(codes.lowerBound))
        program.setIfPresent(Self.codeHigh, Double(codes.upperBound))
    }
}
