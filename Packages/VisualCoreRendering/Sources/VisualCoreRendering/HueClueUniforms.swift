// HueClueUniforms — feature R03-G05-07 T-R03G0507-003 (agent A) (research D2; contracts/guide.md
// §VisualCoreRendering). The writer of the six hue clue uniforms that Prism Symphony (R03-G03-07) held privately as
// `PrismSymphonyShaders.setClue`, lifted so Color Alchemy Spires and later hue games share one copy (owner ruling
// 2026-12-03: lift any helper a second game would copy). The writes, their order and their values are Prism's own,
// so its frames stay bit-identical: `u_clues` (float switch), `u_clueCell`, `u_clueAA`, `u_clueDark` (floats),
// `u_clueShape` and `u_cluePattern` (int raw values of the root clue, −1 for none), each through
// `ShaderProgram.setIfPresent`, so a program whose compiler removed a uniform (or never declared it) is skipped
// without a warning or a GL call. One change from Prism's body: the switch fails closed on a cell that is not finite
// and positive. No GLSL, no state, no GL object.
import VisualCoreParameters

/// The hue clue uniforms of a lit part (`vc_hueClueSurface` in `vc/hueclue.glsl`, `vc_clueSurface` for a root clue)
/// and their writer.
///
/// Every program of a part class is shared by all parts of that class, and a GL uniform keeps its value until it is
/// written again. `write` therefore writes all six uniforms on every call, the off values included, so no draw ever
/// inherits the previous draw's clue. Holds no state; deterministic.
public enum HueClueUniforms {
    /// `float` switch: 1 when the part draws its hue clue, 0 otherwise. Range: 0 or 1.
    public static let on: String = "u_clues"
    /// `float` clue cell size in world units. Range: finite and > 0 while `u_clues` is 1; written as given otherwise.
    public static let cell: String = "u_clueCell"
    /// `float` clue antialias (soft-edge) half width in cell units. Range: as given by the caller (e.g. 0.08).
    public static let antialias: String = "u_clueAA"
    /// `float` clue darkening; the shaded colour is multiplied by 1 − darkening · coverage. Range: as given (0 … 1).
    public static let darkening: String = "u_clueDark"
    /// `int` `ClueShape` raw value (0…7) of the root clue, −1 for none.
    public static let rootShape: String = "u_clueShape"
    /// `int` `CluePattern` raw value (0…3) of the root clue, −1 for none.
    public static let rootPattern: String = "u_cluePattern"

    /// Writes the hue clue uniforms of one part draw into `program`, which the caller has bound with `use()`:
    /// `u_clues` 1 when `on` and `cell` is finite and > 0, else 0 (fail closed: a zero, negative, NaN or infinite
    /// cell draws no clue); `u_clueCell`, `u_clueAA` and `u_clueDark` `Float` of `cell`, `antialias` and `darkening`
    /// as given; `u_clueShape` and `u_cluePattern` the raw values of `root`'s shape and pattern, or −1 each for nil
    /// (a voice derives its clue per fragment and passes nil). All six are written on every call in the order on,
    /// cell, antialias, darkening, shape, pattern, so no draw inherits a previous draw's clue from the shared program;
    /// a uniform the program lacks is skipped without a warning. Cost: O(1), at most six `glUniform*` calls.
    /// Deterministic.
    @MainActor
    public static func write(_ program: ShaderProgram, on: Bool, cell: Double, antialias: Double, darkening: Double,
                             root: HueGlyphClue?) {
        let active: Bool = on && cell.isFinite && cell > 0
        program.setIfPresent(Self.on, active ? 1.0 : 0.0)
        program.setIfPresent(Self.cell, cell)
        program.setIfPresent(Self.antialias, antialias)
        program.setIfPresent(Self.darkening, darkening)
        program.setIfPresent(Self.rootShape, int: root.map { $0.shape.rawValue } ?? -1)
        program.setIfPresent(Self.rootPattern, int: root.map { $0.pattern.rawValue } ?? -1)
    }
}
