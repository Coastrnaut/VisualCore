// GuideComfort — feature R03-G02-07 T-R03G0207-006 (agent C) (FR-R03G0207-010, 012; research D2; contract
// specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §VisualCoreExperience). The
// game-independent comfort layer of the round-three puzzles, lifted from Harmonic Helix (R03-G01-07) with identical
// values, formulas and Codable shape: a game's guide settings (tutorial and clues), their resolution against the
// shell's and the system's accessibility flags, the camera transition, and the calm-visual celebration curve and
// refusal cue presentation.
//
// Resolution: `.on` → true, `.off` → false, `.system` → the system flag (clues: Differentiate Without Color or
// non-standard colour vision). Reduce Flashing and Reduce Motion are the shell's choices, passed in with the system
// flags; nothing here reads the device. Celebration: normal 1 + 0.6 · a smoothstep pulse (rise to 0.15 s, fall to
// 0.6 s); reduced 1 + 0.25 · min(t / 1 s, 1). Refusal cues: `shake` → shake 0.25 s, `lock` → wobble 0.25 s (both none
// under Reduce Motion); `flashBudget` → pulse (outlined counter 1.0 s under Reduce Flashing); `none` → none. Camera:
// glide 0.35 s, a cut under Reduce Motion. Pure Double arithmetic; no clock, no random source, no UIKit, no device
// read.
import VisualCoreSimulation

/// A game's own guide settings: the tutorial and the clues. Encoded with the keys `tutorial` and `clues`.
///
/// Cost: O(1). Deterministic.
public struct GuideSettings: Sendable, Equatable, Codable {
    /// Show tutorial instructions and idea cards (default true).
    public var tutorial: Bool
    /// Draw the colour-independent clues: on, off or follow the system (default `.system`).
    public var clues: AccessibilityChoice

    /// The defaults: tutorial on, clues following the system.
    public static let standard: GuideSettings = GuideSettings(tutorial: true, clues: .system)

    /// Settings of the given values. Cost: O(1). Deterministic.
    public init(tutorial: Bool = true, clues: AccessibilityChoice = .system) {
        self.tutorial = tutorial
        self.clues = clues
    }
}

/// The system accessibility flags, read by the caller and passed in (FR-R03G0207-012); nothing here reads them.
///
/// Cost: O(1). Deterministic.
public struct GuideSystemFlags: Sendable, Equatable {
    /// The system's Differentiate Without Color.
    public var differentiateWithoutColor: Bool
    /// The system's Reduce Motion.
    public var reduceMotion: Bool
    /// The app's resolved system Reduce Flashing (the system has no direct flag on every runtime; the caller decides).
    public var reduceFlashing: Bool
    /// True when the shell's colour vision setting is standard.
    public var colorVisionStandard: Bool

    /// Every flag off and standard colour vision.
    public static let standard: GuideSystemFlags = GuideSystemFlags()

    /// Flags of the given values (defaults: all off, standard colour vision). Cost: O(1). Deterministic.
    public init(differentiateWithoutColor: Bool = false, reduceMotion: Bool = false, reduceFlashing: Bool = false,
                colorVisionStandard: Bool = true) {
        self.differentiateWithoutColor = differentiateWithoutColor
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        self.colorVisionStandard = colorVisionStandard
    }
}

/// How the camera moves to a new view.
///
/// Cost: O(1). Deterministic.
public enum GuideCameraTransition: Sendable, Equatable {
    /// Jump to the new view at once (Reduce Motion).
    case cut
    /// Glide to the new view over this many seconds (finite, positive; 0.35 from ``GuideComfort``).
    case glide(Double)
}

/// The resolved comfort settings: the game's tutorial and clues, the shell's Reduce Flashing and Reduce Motion.
///
/// Cost: O(1). Deterministic: a pure function of its inputs.
public struct GuideComfort: Sendable, Equatable {
    /// The camera glide duration without Reduce Motion, seconds: 0.35.
    public static let glideSeconds: Double = 0.35

    /// Whether tutorial instructions and idea cards are shown.
    public let tutorial: Bool
    /// Whether the clues are drawn.
    public let clues: Bool
    /// Whether Reduce Flashing is on.
    public let reduceFlashing: Bool
    /// Whether Reduce Motion is on.
    public let reduceMotion: Bool

    /// Resolves `settings` and the shell's choices against `system`: `.on` → true, `.off` → false, `.system` → the
    /// system flag; clues on `.system` follow Differentiate Without Color or non-standard colour vision.
    ///
    /// Cost: O(1). Deterministic.
    public init(settings: GuideSettings, shellReduceFlashing: AccessibilityChoice,
                shellReduceMotion: AccessibilityChoice, system: GuideSystemFlags) {
        tutorial = settings.tutorial
        clues = Self.resolve(settings.clues,
                             system: system.differentiateWithoutColor || !system.colorVisionStandard)
        reduceFlashing = Self.resolve(shellReduceFlashing, system: system.reduceFlashing)
        reduceMotion = Self.resolve(shellReduceMotion, system: system.reduceMotion)
    }

    /// `choice` resolved against the system flag. Cost: O(1).
    static func resolve(_ choice: AccessibilityChoice, system: Bool) -> Bool {
        switch choice {
        case .on: true
        case .off: false
        case .system: system
        }
    }

    /// The camera transition for a view reset or a level opening: `.cut` under Reduce Motion, else `.glide(0.35)`.
    ///
    /// Cost: O(1). Deterministic.
    public var cameraTransition: GuideCameraTransition {
        reduceMotion ? .cut : .glide(Self.glideSeconds)
    }

    /// Whether continuous rule motion is drawn interpolated between ticks: false under Reduce Motion (each tick is
    /// drawn as a step; the motion itself still advances per tick, it is gameplay), else true.
    ///
    /// Cost: O(1). Deterministic.
    public var spinInterpolation: Bool {
        !reduceMotion
    }

    /// The beat a drawing uses for its pulses and rhythm (R03-G05-07): 0 under Reduce Motion, so every beat-driven
    /// animation holds still at the brightness of beat 0; `beat` unchanged otherwise.
    ///
    /// Range: any Int. Cost: O(1). Deterministic.
    public func heldBeat(_ beat: Int) -> Int {
        reduceMotion ? 0 : beat
    }

    /// The continuous-beat form of ``heldBeat(_:)-(Int)``: 0 under Reduce Motion or for a non-finite beat, `beat`
    /// unchanged otherwise.
    ///
    /// Range: any Double; NaN and ±∞ give 0. Cost: O(1). Deterministic.
    public func heldBeat(_ beat: Double) -> Double {
        guard beat.isFinite, !reduceMotion else { return 0 }
        return beat
    }

    /// The note a guide panel shows about clues the active renderer cannot draw (R03-G05-07): `text` when clues
    /// resolve to on and the unlit fallback is active, else nil.
    ///
    /// Range: `text` or nil. Cost: O(1). Deterministic.
    public func clueNotice(_ text: String, fallbackActive: Bool) -> String? {
        GuideSentences.clueNotice(text, cluesOn: clues, fallbackActive: fallbackActive)
    }
}

/// A game-independent refusal cue: what a refused move asks the presentation to show. A game maps its own rule
/// kernel's cue enum onto it.
///
/// Cost: O(1). Deterministic.
public enum GuideRefusalCue: Sendable, Equatable {
    /// The touched control shakes (a refused turn).
    case shake
    /// The touched control wobbles in place (a locked part).
    case lock
    /// The move counter flashes (the move budget is spent).
    case flashBudget
    /// No visual cue.
    case none
}

/// How a refusal cue is presented.
///
/// Cost: O(1). Deterministic.
public enum GuideCuePresentation: Sendable, Equatable {
    /// The control shakes for this many seconds (0.25 from ``GuideCelebration``).
    case shake(Double)
    /// The control wobbles for this many seconds (0.25 from ``GuideCelebration``).
    case wobble(Double)
    /// The move counter pulses.
    case pulse
    /// The move counter takes a bold outlined style for this many seconds (no luminance change; 1.0).
    case outlinedCounter(Double)
    /// No visual cue (the refusal is still shown and announced).
    case none
}

/// The solve celebration curve and the refusal cue presentation.
///
/// Cost: O(1) per call. Deterministic: pure Double arithmetic.
public enum GuideCelebration {
    /// The normal pulse's peak extra glow: 0.6 (factor 1.6).
    public static let pulseGain: Double = 0.6
    /// The normal pulse's rise time, seconds: 0.15.
    public static let riseSeconds: Double = 0.15
    /// The normal pulse's end, seconds: 0.6.
    public static let fallEndSeconds: Double = 0.6
    /// The reduced ramp's extra glow: 0.25 (factor 1.25).
    public static let reducedGain: Double = 0.25
    /// The reduced ramp's duration, seconds: 1.0.
    public static let reducedSeconds: Double = 1.0
    /// The shake duration, seconds: 0.25.
    public static let shakeSeconds: Double = 0.25
    /// The wobble duration, seconds: 0.25.
    public static let wobbleSeconds: Double = 0.25
    /// The outlined counter duration, seconds: 1.0.
    public static let outlineSeconds: Double = 1.0

    /// The glow factor `t` seconds after the solve. Normal: 1 + 0.6 · smoothstep(0, 0.15, t) up to 0.15 s, then
    /// 1 + 0.6 · (1 − smoothstep(0.15, 0.6, t)), and 1 from 0.6 s. Reduced: 1 + 0.25 · min(t / 1.0, 1), held.
    /// A negative or non-finite `t` gives 1.
    ///
    /// Range: 1 … 1.6 (normal), 1 … 1.25 (reduced). Cost: O(1). Deterministic.
    public static func glowFactor(t: Double, reduced: Bool) -> Double {
        guard t.isFinite, t >= 0 else { return 1 }
        if reduced { return 1 + reducedGain * min(t / reducedSeconds, 1) }
        if t < riseSeconds { return 1 + pulseGain * smoothstep(0, riseSeconds, t) }
        if t < fallEndSeconds { return 1 + pulseGain * (1 - smoothstep(riseSeconds, fallEndSeconds, t)) }
        return 1
    }

    /// The presentation of refusal cue `cue` under `comfort`: `shake` → `.shake(0.25)` and `lock` → `.wobble(0.25)`,
    /// each `.none` under Reduce Motion; `flashBudget` → `.pulse`, or `.outlinedCounter(1.0)` under Reduce
    /// Flashing; `none` → `.none`.
    ///
    /// Cost: O(1). Deterministic.
    public static func cue(_ cue: GuideRefusalCue, comfort: GuideComfort) -> GuideCuePresentation {
        switch cue {
        case .shake: comfort.reduceMotion ? .none : .shake(shakeSeconds)
        case .lock: comfort.reduceMotion ? .none : .wobble(wobbleSeconds)
        case .flashBudget: comfort.reduceFlashing ? .outlinedCounter(outlineSeconds) : .pulse
        case .none: .none
        }
    }

    /// The cubic smoothstep of `x` between `edge0` and `edge1` (edge0 < edge1), clamped to 0 … 1. Cost: O(1).
    static func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let u: Double = min(max((x - edge0) / (edge1 - edge0), 0), 1)
        return u * u * (3 - 2 * u)
    }
}
