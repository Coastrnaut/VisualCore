// ColorAlchemySpiresClues — feature R03-G05-07 T-R03G0507-012 and T-R03G0507-016 (agent D) (FR-R03G0507-008, 010,
// 011; US4, US5; spec clarifications 1, 2; research D4, D8; plan A5; contract
// specs/r03-g05-07-onboarding-progression-and-accessib/contracts/guide.md §ColorAlchemySpiresScene). The
// colour-independent clues of Color Alchemy Spires and the game's mapping onto the shared comfort layer
// (`GuideComfort`, VisualCoreExperience).
//
// Clues (clarification 1, research D4): beam fragments only. A beam tube segment carries the shared
// `HueGlyphClue(step:)` of the hue it carries (the scene part's `hues`, the source then the field's trace), an emitter
// sphere the clue of its source hue and a receiver sphere the clue of its target hue; the shader derives the clue per
// fragment from the hue it already shades, so clue and colour come from one value. Two beam parts carry equal clues
// exactly when they carry the same hue (the glyph is injective over the 12 steps). Stone bases, glass discs (told by
// their side count), gold tips and rocks carry none. The cell is 2 × the beam tube radius
// (`ColorAlchemySpiresSceneCompiler.beamRadius` = 0.045, so 0.09 world units), the darkening c · (1 − 0.45 ·
// coverage) of the linear colour and the antialias 0.08 cell units, the values of Prism Symphony.
//
// Comfort (US5, clarification 2, research D8): `shakeSpire` → shared `shake`, `lockSpire` → `lock`, `flashTray` and
// `flashBudget` → `flashBudget` (the caller draws a `flashTray` presentation on the tray slot), `none` → `none`,
// presented by `GuideCelebration.cue`; under Reduce Motion the drawn beat is held at 0 (the beam pulse stands still at
// the brightness of beat 0, as `ColorAlchemySpiresLitDrawing.setReduceMotion(true)` draws). The unlit fallback cannot
// draw hue marks, so with clues on it shows a fixed one-line notice.
//
// Nothing here reads time, randomness, GPU state or UIKit.
import ColorAlchemySpiresCore
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters
import VisualCoreSimulation

/// The fixed clues of Color Alchemy Spires' beam parts and the constants of their drawing (clarification 1,
/// research D4).
///
/// Cost: O(1) per call. Deterministic: pure functions of their inputs.
public enum SpireClueSet {
    /// The darkening of covered pixels: c · (1 − 0.45 · coverage) on the linear colour, before the fit and encode.
    ///
    /// Range: the constant 0.45. Cost: O(1). Deterministic.
    public static let darkening: Double = 0.45

    /// The clue antialias width in cell units: 0.08.
    ///
    /// Range: the constant 0.08. Cost: O(1). Deterministic.
    public static let antialias: Double = 0.08

    /// The clue cell in world units: 2 × the beam tube radius (`ColorAlchemySpiresSceneCompiler.beamRadius` = 0.045),
    /// so 0.09; one cell spans the tube's diameter.
    ///
    /// Range: the constant 0.09. Cost: O(1). Deterministic.
    public static let cell: Double = 2 * ColorAlchemySpiresSceneCompiler.beamRadius

    /// The clue of a beam part that carries hue `hue`: `HueGlyphClue(step:)` of the step for 0 … 11, nil for any
    /// other value (a scene part's hues are always 0 … 11).
    ///
    /// Range: 12 distinct (shape, pattern) pairs over 0 … 11, never crosshatched; nil outside. Cost: O(1).
    /// Deterministic.
    public static func clue(hue: Int) -> HueGlyphClue? {
        guard let step = HueStep(hue) else { return nil }
        return HueGlyphClue(step: step)
    }

    /// Whether parts of class `partClass` carry a hue clue: true for beam tubes, emitters and receivers; false for
    /// stone, glass, tip and rock.
    ///
    /// Range: every `SpirePartClass`. Cost: O(1). Deterministic.
    public static func carriesClue(_ partClass: SpirePartClass) -> Bool {
        switch partClass {
        case .beam, .emitter, .receiver: true
        case .stone, .glass, .tip, .rock: false
        }
    }
}

/// Color Alchemy Spires' mapping onto the shared comfort layer (US5, clarification 2, research D8).
///
/// Cost: O(1) per call. Deterministic.
public enum SpireComfortMapping {
    /// The line shown when clues are on but the unlit fallback draws the frame (it cannot draw hue marks):
    /// "Hue marks need the full renderer.".
    ///
    /// Range: the constant line. Cost: O(1). Deterministic.
    public static let fallbackNotice: String = GuideSentences.marksNeedRenderer("Hue")

    /// The shared refusal cue of rule-kernel cue `cue`: `shakeSpire` → `.shake`, `lockSpire` → `.lock`, `flashTray`
    /// → `.flashBudget`, `flashBudget` → `.flashBudget`, `none` → `.none` (clarification 2; internal, plan A5).
    /// Cost: O(1). Deterministic.
    static func refusalCue(_ cue: SpireCue) -> GuideRefusalCue {
        switch cue {
        case .shakeSpire: .shake
        case .lockSpire: .lock
        case .flashTray: .flashBudget
        case .flashBudget: .flashBudget
        case .none: .none
        }
    }

    /// The presentation of rule-kernel cue `cue` under `comfort`: `GuideCelebration.cue` of the shared cue, so
    /// `shakeSpire` → `.shake(0.25)` and `lockSpire` → `.wobble(0.25)` (each `.none` under Reduce Motion),
    /// `flashTray` and `flashBudget` → `.pulse` (`.outlinedCounter(1.0)` under Reduce Flashing; the caller draws a
    /// `flashTray` presentation on the tray slot), `none` → `.none`.
    ///
    /// Range: every `SpireCue`. Cost: O(1). Deterministic.
    public static func cue(_ cue: SpireCue, comfort: GuideComfort) -> GuideCuePresentation {
        GuideCelebration.cue(refusalCue(cue), comfort: comfort)
    }

    /// The beat the drawing uses (`u_beat`): 0 under Reduce Motion, so the beam pulse and the rhythm hold still at
    /// the brightness of beat 0 (as `ColorAlchemySpiresLitDrawing.setReduceMotion(true)` draws); `beat` unchanged
    /// otherwise.
    ///
    /// Range: any Int passes through; 0 under Reduce Motion. Cost: O(1). Deterministic.
    public static func beat(_ beat: Int, comfort: GuideComfort) -> Int {
        comfort.heldBeat(beat)
    }

    /// The note the guide panel shows: ``fallbackNotice`` when clues are on and the unlit fallback is active, else
    /// nil.
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(cluesOn: Bool, fallbackActive: Bool) -> String? {
        GuideSentences.clueNotice(fallbackNotice, cluesOn: cluesOn, fallbackActive: fallbackActive)
    }

    /// ``notice(cluesOn:fallbackActive:)`` with clues resolved by `comfort`.
    ///
    /// Range: the fixed line or nil. Cost: O(1). Deterministic.
    public static func notice(comfort: GuideComfort, fallbackActive: Bool) -> String? {
        comfort.clueNotice(fallbackNotice, fallbackActive: fallbackActive)
    }
}
