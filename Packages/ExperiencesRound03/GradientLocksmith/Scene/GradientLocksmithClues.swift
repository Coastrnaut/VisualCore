// GradientLocksmithClues — feature R03-G06-07 T-R03G0607-016 and T-R03G0607-020 (agent D) (FR-R03G0607-008, 010,
// 011; US4, US5; spec clarifications 1, 3; research D4, D8; plan A1, A2; contracts/guide.md
// §GradientLocksmithScene). The colour-independent clues of Gradient Locksmith and the game's mapping onto the shared
// comfort layer (`GuideComfort`, VisualCoreExperience).
//
// Clues (clarifications 1 and 3, research D4): a glass block carries the shared `HueGlyphClue(step:)` of the hue its
// wheel shows at its spoke; a peg (the head ring of a held peg and the whole unheld dim peg) the clue of its pin's
// demanded hue, which the packed pin value carries as |p| − 1 in both states (`LockPinUniforms.packed`: held → shown
// + 1, which equals the demand, unheld → −(demand + 1)). A pin holds exactly when the outer block at its spoke shows
// the demanded hue, so peg and block carry the same glyph exactly then (the glyph is injective over the 12 steps).
// The stem of a held peg, handles, teeth, belts and the hub carry none. The cell is 0.16 world units on blocks and
// 0.14 on pegs (a peg head would show a fragment of the block cell), the antialias 0.08 cell units and the darkening
// c · (1 − 0.45 · coverage) of the linear colour; the shader derives the clue per fragment from the hue it already
// shades, so clue and colour come from one value.
//
// Comfort (US5, research D8): `shakeWheel` → shared `shake`, `lockWheel` → `lock`, `flashBudget` → `flashBudget`,
// `showDriver` and `none` → `none` (the driver is a steady selection highlight, not a flash), presented by
// `GuideCelebration.cue`; under Reduce Motion the drawn beat is held at 0 (`GuideComfort.heldBeat`), so the belt pulse
// stands still at the brightness of beat 0. The unlit fallback cannot draw hue marks, so with clues on it shows a
// fixed one-line notice. `AccessibilityChoice` exists in VisualCoreExperience and VisualCoreSimulation; this file
// does not name it (plan A2).
//
// Nothing here reads time, randomness, GPU state or UIKit.
import GradientLocksmithCore
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters
import VisualCoreSimulation

/// The fixed clues of Gradient Locksmith's glass blocks and pegs and the constants of their drawing (clarifications 1
/// and 3, research D4).
///
/// Cost: O(1) per call. Deterministic: pure functions of their inputs.
public enum LockClueSet {
    /// The clue cell of a glass block in world units: 0.16.
    ///
    /// Range: the constant 0.16. Cost: O(1). Deterministic.
    public static let blockCell: Double = 0.16

    /// The clue cell of a peg (held ring or unheld dim peg) in world units: 0.14.
    ///
    /// Range: the constant 0.14. Cost: O(1). Deterministic.
    public static let pegCell: Double = 0.14

    /// The clue antialias width in cell units: 0.08.
    ///
    /// Range: the constant 0.08. Cost: O(1). Deterministic.
    public static let antialias: Double = 0.08

    /// The darkening of covered pixels: c · (1 − 0.45 · coverage) on the linear colour, before the fit and encode.
    ///
    /// Range: the constant 0.45. Cost: O(1). Deterministic.
    public static let darkening: Double = 0.45

    /// The clue of a block or peg that carries hue `hue`: `HueGlyphClue(step:)` of the step for 0 … 11, nil for any
    /// other value (a wheel part's hues and a pin's demand are always 0 … 11).
    ///
    /// Range: 12 distinct (shape, pattern) pairs over 0 … 11, never crosshatched; nil outside. Cost: O(1).
    /// Deterministic.
    public static func clue(hue: Int) -> HueGlyphClue? {
        guard let step = HueStep(hue) else { return nil }
        return HueGlyphClue(step: step)
    }

    /// Whether parts of class `partClass` carry a hue clue: true for glass blocks, held peg rings and unheld dim
    /// pegs; false for silver, gold, stem, belt, hubOpen and hubClosed.
    ///
    /// Range: every `LockPartClass`. Cost: O(1). Deterministic.
    public static func carriesClue(_ partClass: LockPartClass) -> Bool {
        switch partClass {
        case .glass, .ring, .dim: true
        case .silver, .gold, .stem, .belt, .hubOpen, .hubClosed: false
        }
    }

    /// The clue cell of class `partClass`: ``blockCell`` (0.16) for glass, ``pegCell`` (0.14) for ring and dim, nil
    /// for every class without a clue.
    ///
    /// Range: 0.16, 0.14 or nil. Cost: O(1). Deterministic.
    public static func cell(for partClass: LockPartClass) -> Double? {
        switch partClass {
        case .glass: return blockCell
        case .ring, .dim: return pegCell
        case .silver, .gold, .stem, .belt, .hubOpen, .hubClosed: return nil
        }
    }
}

/// Gradient Locksmith's mapping onto the shared comfort layer (US5, research D8).
///
/// Cost: O(1) per call. Deterministic.
public enum LockComfortMapping {
    /// The line shown when clues are on but the unlit fallback draws the frame (it cannot draw hue marks):
    /// "Hue marks need the full renderer.".
    ///
    /// Range: the constant line. Cost: O(1). Deterministic.
    public static let fallbackNotice: String = GuideSentences.marksNeedRenderer("Hue")

    /// The shared refusal cue of rule-kernel cue `cue`: `shakeWheel` → `.shake`, `lockWheel` → `.lock`,
    /// `showDriver` → `.none` (a steady selection highlight, R03-G06-06), `flashBudget` → `.flashBudget`, `none` →
    /// `.none` (research D8).
    ///
    /// Range: every `LockCue`. Cost: O(1). Deterministic.
    public static func refusalCue(_ cue: LockCue) -> GuideRefusalCue {
        switch cue {
        case .shakeWheel: .shake
        case .lockWheel: .lock
        case .showDriver: .none
        case .flashBudget: .flashBudget
        case .none: .none
        }
    }

    /// The presentation of rule-kernel cue `cue` under `comfort`: `GuideCelebration.cue` of the shared cue, so
    /// `shakeWheel` → `.shake(0.25)` and `lockWheel` → `.wobble(0.25)` (each `.none` under Reduce Motion),
    /// `flashBudget` → `.pulse` (`.outlinedCounter(1.0)` under Reduce Flashing), `showDriver` and `none` → `.none`.
    ///
    /// Range: every `LockCue`. Cost: O(1). Deterministic.
    public static func cue(_ cue: LockCue, comfort: GuideComfort) -> GuideCuePresentation {
        GuideCelebration.cue(refusalCue(cue), comfort: comfort)
    }

    /// The beat the drawing uses (`u_beat`): 0 under Reduce Motion, so the belt pulse and the rhythm hold still at the
    /// brightness of beat 0; `beat` unchanged otherwise.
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
