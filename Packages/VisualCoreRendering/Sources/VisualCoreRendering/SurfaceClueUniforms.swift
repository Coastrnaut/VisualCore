// SurfaceClueUniforms — feature R03-G04-07 T-R03G0407-005 (agent B) (research D2; data-model §SurfaceClueUniforms;
// contracts/guide.md §VisualCoreRendering). The writer of the four per-part clue uniforms that Harmonic Helix
// (R03-G01-07) and Ripple Clockwork (R03-G02-07) each held privately as `setClue`, lifted so Harmonic Archipelago and
// later lit games share one copy (owner ruling 2026-12-03: lift any helper a second game would copy). The writes,
// their order and their values are the games' own, so their frames stay bit-identical: `u_clueOn` (float),
// `u_clueShape` (int `ClueShape` raw value), `u_cluePattern` (int `CluePattern` raw value), `u_clueCell` (float),
// each through `ShaderProgram.setIfPresent`, so a program whose compiler removed a uniform (or never declared it) is
// skipped without a warning or a GL call. No GLSL, no state, no GL object.
import VisualCoreParameters

/// The per-part clue uniforms of a lit surface (`vc_clueSurface` in `vc/clue3d.glsl`) and their writer.
///
/// Every program of a part class is shared by all parts of that class, and a GL uniform keeps its value until it is
/// written again. `write` therefore writes all four uniforms on every call, the off values included, so no draw ever
/// inherits the previous draw's clue. Holds no state; deterministic.
public enum SurfaceClueUniforms {
    /// `float` 1 when the part draws its clue, 0 otherwise.
    public static let on: String = "u_clueOn"
    /// `int` `ClueShape` raw value (0…7) of the part's clue; read by the shader only while `u_clueOn` is 1.
    public static let shape: String = "u_clueShape"
    /// `int` `CluePattern` raw value (0…3) of the part's clue; read by the shader only while `u_clueOn` is 1.
    public static let pattern: String = "u_cluePattern"
    /// `float` clue cell size in world units (finite, > 0 while `u_clueOn` is 1; 0 otherwise).
    public static let cell: String = "u_clueCell"

    /// Writes the clue uniforms of one part draw into `program`, which the caller has bound with `use()`. With a
    /// `shape` and a finite `cell` > 0: `u_clueOn` 1, `u_clueShape` and `u_cluePattern` the raw values of `shape` and
    /// `pattern`, `u_clueCell` `Float(cell)`. Otherwise (no shape, or a cell that is zero, negative, NaN or infinite:
    /// fail closed, no clue): `u_clueOn` 0 and the other three 0. All four are written on every call in the order on,
    /// shape, pattern, cell, so no draw inherits a previous draw's clue from the shared program; a uniform the program
    /// lacks is skipped without a warning. Cost: O(1), at most four `glUniform*` calls. Deterministic.
    @MainActor
    public static func write(_ program: ShaderProgram, shape: ClueShape?, pattern: CluePattern, cell: Double) {
        let active: Bool = shape != nil && cell.isFinite && cell > 0
        program.setIfPresent(Self.on, Float(active ? 1 : 0))
        program.setIfPresent(Self.shape, int: active ? (shape?.rawValue ?? 0) : 0)
        program.setIfPresent(Self.pattern, int: active ? pattern.rawValue : 0)
        program.setIfPresent(Self.cell, Float(active ? cell : 0))
    }
}
