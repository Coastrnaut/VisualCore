// HighlightUniforms — feature R03-G06-06 T-R03G0606-008 (agent C) (research D6, D8 lift L8; contracts/interaction.md
// §VisualCoreRendering). The writer of the two selection highlight uniforms that Color Alchemy Spires held privately
// (`ColorAlchemySpiresShaders.highlightUniform`, `highlightCodeUniform`, `wholePartCode` and its `setHighlight`
// writes) and that Prism Symphony and Ripple Clockwork wrote with their own strength clamp, lifted so Gradient
// Locksmith and later games share one copy (owner ruling 2026-12-03: lift any helper a second game would copy). The
// names and values are Spires' own: `u_highlight` (float strength 0 … 1) and `u_highlightCode` (float, −1 for the
// whole part, else the element code the highlight covers), each through `ShaderProgram.setIfPresent`, so a program
// whose compiler removed a uniform (or never declared it) is skipped without a warning or a GL call. The GLSL reader
// is `vc_highlightCovered` in `vc/highlight.glsl`. No GLSL, no state, no GL object.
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
}
