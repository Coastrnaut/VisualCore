// PrismSymphonyClues — feature R03-G03-07 T-R03G0307-015 and T-R03G0307-019 (agent F) (FR-R03G0307-008, 010;
// SC-R03G0307-005, 006; US4, US5; spec clarifications 1, 2, 5; research D5, D9; contract
// specs/r03-g03-07-onboarding-progression-and-accessib/contracts/guide.md §Prism Symphony Scene). The
// colour-independent clues of Prism Symphony and the game's mapping onto the shared comfort layer (`GuideComfort`,
// VisualCoreExperience).
//
// Clues (clarification 1, research D5): a voice segment carries the shared `HueGlyphClue(step:)` of its hue (the
// glyph's shape; solid, stripes or dots by its marks), derived per fragment from the carried step (uv.x · 12, see
// `PrismHueColoring`), so two segments carry equal clues exactly when they carry equal hues (the glyph is injective
// over the 12 steps). A ring with a fixed root carries `HueGlyphClue.root` of the root's glyph (the same shape,
// crosshatched, a pattern no voice uses); a ring without a fixed root, the prisms, the links and the backdrop carry
// none. The cell is 2 × the voice tube radius (`PrismSymphonySceneCompiler.voiceRadius` = 0.06, so 0.12 world
// units), the darkening c · (1 − 0.45 · coverage) of the linear colour and the antialias 0.08 cell units, the values
// of Ripple Clockwork and Harmonic Helix. The per-voice segment steps are the field's own hue rows
// (`PrismSymphonyField.hues`), not a second derivation of the hue rule.
//
// Comfort (US5, clarification 2, research D9): `shakePrism` → shared `shake`, `lockPrism` → `lock`, `flashBudget` →
// `flashBudget`, `none` → `none`, presented by `GuideCelebration.cue`; under Reduce Motion the drawn beat is held at
// 0 (the wave and rhythm stand still at the brightness of beat 0). The unlit fallback cannot draw hue marks, so with
// clues on it shows a fixed one-line notice (clarification 5).
//
// Nothing here reads time, randomness, GPU state or UIKit.
import PrismSymphonyCore
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters

/// The fixed clues of Prism Symphony's voices and rings and the constants of their drawing (clarification 1,
/// research D5).
///
/// Cost: O(1) per call except ``segments(level:settings:)`` (O(prisms + path lengths)). Deterministic: pure
/// functions of their inputs.
public enum PrismClueSet {
    /// The darkening of covered pixels: c · (1 − 0.45 · coverage) on the linear colour, before clamp and encode.
    ///
    /// Range: the constant 0.45. Cost: O(1). Deterministic.
    public static let darkening: Double = 0.45

    /// The clue antialias width in cell units: 0.08.
    ///
    /// Range: the constant 0.08. Cost: O(1). Deterministic.
    public static let antialias: Double = 0.08

    /// The clue cell in world units: 2 × the voice tube radius (`PrismSymphonySceneCompiler.voiceRadius` = 0.06), so
    /// 0.12; one cell spans the tube's diameter.
    ///
    /// Range: the constant 0.12. Cost: O(1). Deterministic.
    public static let cell: Double = 2 * PrismSymphonySceneCompiler.voiceRadius

    /// The clue of a voice segment that carries hue `step`: `HueGlyphClue(step:)`.
    ///
    /// Range: 12 distinct (shape, pattern) pairs over the 12 steps, never crosshatched. Cost: O(1). Deterministic.
    public static func voice(step: HueStep) -> HueGlyphClue {
        HueGlyphClue(step: step)
    }

    /// The clue of a chord ring with fixed root `root`: `HueGlyphClue.root(root.glyph)` (the root glyph's shape,
    /// crosshatched), or nil for a ring without a fixed root.
    ///
    /// Range: 4 shapes × crosshatch, or nil; never equal to a voice clue. Cost: O(1). Deterministic.
    public static func ring(root: HueStep?) -> HueGlyphClue? {
        guard let root else { return nil }
        return HueGlyphClue.root(root.glyph)
    }

    /// The clue of the ring of junction `junction` of `level`: ``ring(root:)`` of its fixed root (0 … 11), or nil
    /// for a junction without one or an index outside the level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func ring(junction: Int, level: PrismSymphonyLevel) -> HueGlyphClue? {
        guard junction >= 0, junction < level.junctions.count, let raw = level.junctions[junction].root else {
            return nil
        }
        return ring(root: HueStep(wrapping: raw))
    }

    /// The hue steps each voice of `level` carries at `settings`, per voice in level order (A, B, C): the source's
    /// step, then the step after each prism of the voice's path, the last one reaching the end (path length + 1
    /// values). These are `PrismSymphonyField.hues(level, settings)`, the same rows `PrismHueColoring` paints, so the
    /// clue of segment k of voice v is ``voice(step:)`` of `segments[v][k]`.
    ///
    /// Range: any level and setting (a missing index counts as the prism's start, as in the field). Cost:
    /// O(prisms + path lengths). Deterministic and exact (integers only).
    public static func segments(level: PrismSymphonyLevel, settings: PrismSettings) -> [[HueStep]] {
        PrismSymphonyField.hues(level, settings)
    }
}

/// Prism Symphony's mapping onto the shared comfort layer (US5, clarification 2, research D9).
///
/// Cost: O(1) per call. Deterministic.
public enum PrismComfortMapping {
    /// The line shown when clues are on but the unlit fallback draws the frame (it cannot draw hue marks):
    /// "Hue marks need the full renderer." (clarification 5).
    ///
    /// Range: the constant line. Cost: O(1). Deterministic.
    public static let fallbackNotice: String = "Hue marks need the full renderer."

    /// The shared refusal cue of rule-kernel cue `cue`: `shakePrism` → `.shake`, `lockPrism` → `.lock`,
    /// `flashBudget` → `.flashBudget`, `none` → `.none`. Cost: O(1). Deterministic.
    static func refusalCue(_ cue: RejectCue) -> GuideRefusalCue {
        switch cue {
        case .shakePrism: .shake
        case .lockPrism: .lock
        case .flashBudget: .flashBudget
        case .none: .none
        }
    }

    /// The presentation of rule-kernel cue `cue` under `comfort`: `GuideCelebration.cue` of the shared cue, so
    /// `shakePrism` → `.shake(0.25)` and `lockPrism` → `.wobble(0.25)` (each `.none` under Reduce Motion),
    /// `flashBudget` → `.pulse` (`.outlinedCounter(1.0)` under Reduce Flashing), `none` → `.none`.
    ///
    /// Range: every `RejectCue`. Cost: O(1). Deterministic.
    public static func cue(_ cue: RejectCue, comfort: GuideComfort) -> GuideCuePresentation {
        GuideCelebration.cue(refusalCue(cue), comfort: comfort)
    }

    /// The beat the drawing uses (`u_beat`): 0 under Reduce Motion, so the travelling wave and the rhythm hold still
    /// at the brightness of beat 0; `beat` unchanged otherwise. A non-finite beat gives 0.
    ///
    /// Range: any finite Double passes through; 0 under Reduce Motion or for NaN and ±∞. Cost: O(1). Deterministic.
    public static func beat(_ beat: Double, comfort: GuideComfort) -> Double {
        guard beat.isFinite, !comfort.reduceMotion else { return 0 }
        return beat
    }

    /// The note the guide panel shows: ``fallbackNotice`` when clues resolve to on and the unlit fallback is active,
    /// else nil.
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(comfort: GuideComfort, fallbackActive: Bool) -> String? {
        comfort.clues && fallbackActive ? fallbackNotice : nil
    }
}
