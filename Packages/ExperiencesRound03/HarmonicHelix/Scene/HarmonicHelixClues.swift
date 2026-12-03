// HarmonicHelixClues — feature R03-G01-07 T-R03G0107-004 (agent A) (FR-R03G0107-008 … 010, 012; SC-R03G0107-005,
// 006; US4, US5; clarifications 1, 3, 4; research D2, D3, D8; data-model.md §HelixClueSet, §HelixComfort,
// §HelixCelebration; contract specs/r03-g01-07-onboarding-progression-and-accessib/contracts/guide.md). The
// colour-independent clues of Harmonic Helix, the game's guide settings, their resolution against the shell's and the
// system's accessibility flags, and the calm-visual curves and cues.
//
// Clues (clarification 1): spiral 1 circles solid, spiral 2 triangles striped, spiral 3 diamonds dotted, drawn with the
// shared `SurfaceClue` (VisualCoreParameters) on each spiral's tube and its rings as a darkening of 0.45 × coverage,
// antialias 0.08 cell units; the cell is 2 × the spiral tube radius. The unlit fallback draws spiral s and its rings at
// relative luminance 0.12, 0.30 and 0.55 instead (research D3). Resolution (clarification 3): `.on` → true, `.off` →
// false, `.system` → the system flag (clues: Differentiate Without Color or non-standard colour vision). Reduce
// Flashing and Reduce Motion are the shell's choices, passed in with the system flags; nothing here reads the device.
// Celebration (research D8): normal 1 + 0.6 · a smoothstep pulse (rise to 0.15 s, fall to 0.6 s); reduced
// 1 + 0.25 · min(t / 1 s, 1). Refusal cues: `shakeDial` → shake 0.25 s (none under Reduce Motion); `flashBudget` →
// pulse (outlined counter 1.0 s under Reduce Flashing); `none` → none. Camera: glide 0.35 s, a cut under Reduce Motion;
// the rule spin is drawn interpolated, or per tick under Reduce Motion. Pure Double arithmetic; no clock, no random
// source, no device read.
import Foundation
import HarmonicHelixCore
import VisualCoreExperience
import VisualCoreParameters

/// The colour-independent clue of one spiral: a shared clue shape and pattern and the spoken shape name.
///
/// Cost: O(1). Deterministic.
public struct HelixClue: Sendable, Equatable {
    /// The shape drawn in each cell.
    public let shape: ClueShape
    /// The fill pattern of the shape.
    public let pattern: CluePattern
    /// The spoken plural shape name used in accessibility labels ("circles", "triangles", "diamonds").
    public let name: String

    /// A clue of the given values (unchecked; ``HelixClueSet/clue(spiral:)`` gives the game's). Cost: O(1).
    public init(shape: ClueShape, pattern: CluePattern, name: String) {
        self.shape = shape
        self.pattern = pattern
        self.name = name
    }
}

/// The fixed clue of each spiral index and the constants of their drawing (clarification 1, research D2, D3).
///
/// Cost: O(1) per call. Deterministic.
public enum HelixClueSet {
    /// The darkening of covered pixels: c · (1 − 0.45 · coverage).
    public static let darkening: Double = 0.45
    /// The clue antialias width in cell units: 0.08.
    public static let antialias: Double = 0.08
    /// The clues of spirals 0, 1 and 2: circle solid, triangle stripes, diamond dots (pairwise different).
    static let clues: [HelixClue] = [
        HelixClue(shape: .circle, pattern: .solid, name: "circles"),
        HelixClue(shape: .triangle, pattern: .stripes, name: "triangles"),
        HelixClue(shape: .diamond, pattern: .dots, name: "diamonds"),
    ]
    /// The fallback relative luminances of spirals 0, 1 and 2 (research D3).
    static let luminances: [Double] = [0.12, 0.30, 0.55]

    /// The clue of spiral `spiral` (0 … 2), or nil for any other index.
    public static func clue(spiral: Int) -> HelixClue? {
        spiral >= 0 && spiral < clues.count ? clues[spiral] : nil
    }

    /// The clue cell size of `level` in world units: 2 × the drawn spiral tube radius
    /// (`HarmonicHelixSceneCompiler.spiralRadius`, 0.12), so 0.24. The tube radius is the same for every level, so
    /// the cell is fixed per level (clarification 1); the level parameter keeps the contract's per-level form.
    ///
    /// Cost: O(1). Deterministic.
    public static func cell(for level: HarmonicHelixLevel) -> Double {
        2 * HarmonicHelixSceneCompiler.spiralRadius
    }

    /// The relative luminance the unlit fallback scales spiral `spiral` and its rings to when clues are on: 0.12,
    /// 0.30, 0.55 for spirals 0, 1, 2 (dark, middle, light). An index below 0 is taken as 0 and above 2 as 2 (a level
    /// has at most 3 spirals). Cost: O(1).
    public static func fallbackLuminance(spiral: Int) -> Double {
        luminances[min(max(spiral, 0), luminances.count - 1)]
    }
}

/// The game's own guide settings (spec §Input schema): the tutorial and the clues (the shared ``GuideSettings``, same
/// Codable keys `tutorial` and `clues`). Stored by R03-G01-08.
public typealias HelixGuideSettings = GuideSettings

/// The system accessibility flags, read by the caller and passed in (FR-R03G0107-012; the shared ``GuideSystemFlags``).
public typealias HelixSystemFlags = GuideSystemFlags

/// How the camera moves to a new view (research D8; the shared ``GuideCameraTransition``).
public typealias HelixCameraTransition = GuideCameraTransition

/// The resolved comfort settings: the game's tutorial and clues, the shell's Reduce Flashing and Reduce Motion (the
/// shared ``GuideComfort``).
public typealias HelixComfort = GuideComfort

/// How a refusal cue is presented (research D8; the shared ``GuideCuePresentation``, whose `wobble` Helix never
/// produces).
public typealias HelixCuePresentation = GuideCuePresentation

/// The solve celebration curve and the refusal cue presentation (research D8, clarification 4), forwarding to the
/// shared ``GuideCelebration`` with identical values.
///
/// Cost: O(1) per call. Deterministic: pure Double arithmetic.
public enum HelixCelebration {
    /// The normal pulse's peak extra glow: 0.6 (factor 1.6).
    public static let pulseGain: Double = GuideCelebration.pulseGain
    /// The normal pulse's rise time, seconds: 0.15.
    public static let riseSeconds: Double = GuideCelebration.riseSeconds
    /// The normal pulse's end, seconds: 0.6.
    public static let fallEndSeconds: Double = GuideCelebration.fallEndSeconds
    /// The reduced ramp's extra glow: 0.25 (factor 1.25).
    public static let reducedGain: Double = GuideCelebration.reducedGain
    /// The reduced ramp's duration, seconds: 1.0.
    public static let reducedSeconds: Double = GuideCelebration.reducedSeconds
    /// The shake duration, seconds: 0.25.
    public static let shakeSeconds: Double = GuideCelebration.shakeSeconds
    /// The outlined counter duration, seconds: 1.0.
    public static let outlineSeconds: Double = GuideCelebration.outlineSeconds

    /// The glow factor `t` seconds after the solve. Normal: 1 + 0.6 · smoothstep(0, 0.15, t) up to 0.15 s, then
    /// 1 + 0.6 · (1 − smoothstep(0.15, 0.6, t)), and 1 from 0.6 s. Reduced: 1 + 0.25 · min(t / 1.0, 1), held.
    /// A negative or non-finite `t` gives 1. Forwards to `GuideCelebration.glowFactor(t:reduced:)`.
    ///
    /// Range: 1 … 1.6 (normal), 1 … 1.25 (reduced). Cost: O(1). Deterministic.
    public static func glowFactor(t: Double, reduced: Bool) -> Double {
        GuideCelebration.glowFactor(t: t, reduced: reduced)
    }

    /// The presentation of refusal cue `cue` under `comfort`: `shakeDial` → `.shake(0.25)`, or `.none` under Reduce
    /// Motion; `flashBudget` → `.pulse`, or `.outlinedCounter(1.0)` under Reduce Flashing; `none` → `.none`. Maps the
    /// cue onto `GuideRefusalCue` and forwards to `GuideCelebration.cue(_:comfort:)`.
    ///
    /// Cost: O(1). Deterministic.
    public static func cue(_ cue: RejectCue, comfort: HelixComfort) -> HelixCuePresentation {
        let shared: GuideRefusalCue
        switch cue {
        case .shakeDial: shared = .shake
        case .flashBudget: shared = .flashBudget
        case .none: shared = .none
        }
        return GuideCelebration.cue(shared, comfort: comfort)
    }
}
