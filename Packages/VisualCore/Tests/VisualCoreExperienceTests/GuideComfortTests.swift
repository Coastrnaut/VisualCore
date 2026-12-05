// GuideComfortTests — feature R03-G02-07 T-R03G0207-005 (agent B) (FR-R03G0207-010 … 012; SC-R03G0207-006;
// research D2 and research D8 of R03-G01-07; data-model §Shared (VisualCoreExperience); contract
// specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §VisualCoreExperience). The shared comfort of
// VisualCoreExperience:
// - resolution: every guide settings choice × shell Reduce Flashing × shell Reduce Motion × the four system flags
//   (`.on` → true, `.off` → false, `.system` → the flag; clues on `.system` follow Differentiate Without Color or
//   non-standard colour vision), with `cameraTransition` (`.cut` under Reduce Motion, else `.glide(0.35)`) and
//   `spinInterpolation` (false under Reduce Motion);
// - the cue table: `shake` → `.shake(0.25)` or `.none` under Reduce Motion, `lock` → `.wobble(0.25)` or `.none` under
//   Reduce Motion, `flashBudget` → `.pulse` or `.outlinedCounter(1.0)` under Reduce Flashing, `none` → `.none`, for
//   each of the four comfort flag combinations;
// - the celebration curves: 1.6 at 0.15 s, 1 at 0.6 s and after; reduced 1.25 at 1 s and held at 2 s; 1 for a
//   negative or non-finite t;
// - the reduced curve sampled at 60 Hz for 2 s (121 frames) never changes faster than 0.3 per second, so
//   `FlashLimiterModel(limitPerSecond: 0.3)` never clips it (|displayed − measured| ≤ 1e-9), and the limiter trace
//   itself (the lead added VisualCoreEffectsGraph to the test target, 2026-12-03).
// Assumption: `GuideSystemFlags` has the labelled initialiser of Helix's `HelixSystemFlags` (data-model order, defaults
// all off and standard colour vision); the `GuideCelebration` constants are public as in `HelixCelebration`.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreEffectsGraph
import VisualCoreExperience

@Suite struct GuideComfortTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The frame interval of the flash trace: 60 Hz.
    static let frame: Double = 1.0 / 60.0
    /// The Reduce Flashing limit, luminance per second.
    static let limitPerSecond: Double = 0.3

    // MARK: Helpers

    /// The resolution of a choice against a system flag: on → true, off → false, system → the flag.
    static func resolve(_ choice: Choice, _ flag: Bool) -> Bool {
        switch choice {
        case .on: return true
        case .off: return false
        case .system: return flag
        }
    }

    /// The flash-limiter proxy of a glow factor (research D8 of R03-G01-07): (factor − 1) / 0.6 · 0.25.
    static func measured(_ factor: Double) -> Double {
        (factor - 1) / 0.6 * 0.25
    }

    /// A comfort with Reduce Motion and Reduce Flashing forced by the shell (system flags opposite, to show they are
    /// overridden).
    static func comfort(reduceMotion: Bool, reduceFlashing: Bool) -> GuideComfort {
        GuideComfort(settings: GuideSettings.standard,
                     shellReduceFlashing: reduceFlashing ? .on : .off,
                     shellReduceMotion: reduceMotion ? .on : .off,
                     system: GuideSystemFlags(differentiateWithoutColor: false, reduceMotion: !reduceMotion,
                                              reduceFlashing: !reduceFlashing, colorVisionStandard: true))
    }

    // MARK: Settings

    @Test func settingsDefaultsAndRoundTrip() throws {
        #expect(GuideSettings.standard.tutorial == true)
        #expect(GuideSettings.standard.clues == .system)
        #expect(GuideSettings() == GuideSettings.standard)
        #expect(GuideSystemFlags.standard == GuideSystemFlags())
        #expect(!GuideSystemFlags.standard.differentiateWithoutColor)
        #expect(!GuideSystemFlags.standard.reduceMotion)
        #expect(!GuideSystemFlags.standard.reduceFlashing)
        #expect(GuideSystemFlags.standard.colorVisionStandard)
        let choices: [Choice] = [.system, .on, .off]
        for tutorial in [false, true] {
            for clues in choices {
                let settings: GuideSettings = GuideSettings(tutorial: tutorial, clues: clues)
                let data: Data = try JSONEncoder().encode(settings)
                let back: GuideSettings = try JSONDecoder().decode(GuideSettings.self, from: data)
                #expect(back == settings, "tutorial \(tutorial) clues \(clues)")
            }
        }
        var changed: GuideSettings = GuideSettings.standard
        changed.tutorial = false
        changed.clues = .on
        #expect(changed != GuideSettings.standard)
    }

    // MARK: Resolution (every choice × flag)

    @Test func comfortResolvesEveryChoiceAndFlag() {
        #expect(GuideComfort.glideSeconds == 0.35)
        let bools: [Bool] = [false, true]
        let choices: [Choice] = Choice.allCases
        #expect(choices.count == 3)
        var cases: Int = 0
        for tutorial in bools {
            for clues in choices {
                let settings: GuideSettings = GuideSettings(tutorial: tutorial, clues: clues)
                for flashing in choices {
                    for motion in choices {
                        for flagBits in 0..<16 {
                            let system: GuideSystemFlags = GuideSystemFlags(
                                differentiateWithoutColor: flagBits & 1 != 0, reduceMotion: flagBits & 2 != 0,
                                reduceFlashing: flagBits & 4 != 0, colorVisionStandard: flagBits & 8 != 0)
                            let comfort: GuideComfort = GuideComfort(settings: settings, shellReduceFlashing: flashing,
                                                                     shellReduceMotion: motion, system: system)
                            Self.check(comfort, settings: settings, flashing: flashing, motion: motion,
                                       system: system)
                            cases += 1
                        }
                    }
                }
            }
        }
        #expect(cases == 2 * 3 * 3 * 3 * 16)
    }

    /// Checks one comfort resolution against the rule written here.
    static func check(_ comfort: GuideComfort, settings: GuideSettings, flashing: Choice, motion: Choice,
                      system: GuideSystemFlags) {
        let clues: Bool = resolve(settings.clues, system.differentiateWithoutColor || !system.colorVisionStandard)
        let reduceFlashing: Bool = resolve(flashing, system.reduceFlashing)
        let reduceMotion: Bool = resolve(motion, system.reduceMotion)
        let label: String = "clues \(settings.clues) flashing \(flashing) motion \(motion) \(system)"
        #expect(comfort.tutorial == settings.tutorial, "\(label)")
        #expect(comfort.clues == clues, "\(label)")
        #expect(comfort.reduceFlashing == reduceFlashing, "\(label)")
        #expect(comfort.reduceMotion == reduceMotion, "\(label)")
        let camera: GuideCameraTransition = reduceMotion ? .cut : .glide(0.35)
        #expect(comfort.cameraTransition == camera, "\(label)")
        #expect(comfort.spinInterpolation == !reduceMotion, "\(label)")
    }

    @Test func cameraAndSpinFollowReduceMotionOnly() {
        for reduceFlashing in [false, true] {
            let calm: GuideComfort = Self.comfort(reduceMotion: true, reduceFlashing: reduceFlashing)
            #expect(calm.reduceMotion)
            #expect(calm.cameraTransition == .cut)
            #expect(!calm.spinInterpolation)
            let lively: GuideComfort = Self.comfort(reduceMotion: false, reduceFlashing: reduceFlashing)
            #expect(!lively.reduceMotion)
            #expect(lively.cameraTransition == .glide(0.35))
            #expect(lively.cameraTransition != .glide(0.25))
            #expect(lively.spinInterpolation)
        }
        // The shell's choice overrides the system flag both ways.
        #expect(Self.comfort(reduceMotion: true, reduceFlashing: false).reduceFlashing == false)
        #expect(Self.comfort(reduceMotion: false, reduceFlashing: true).reduceFlashing == true)
    }

    /// R03-G05-07: the held beat and the clue fallback notice the hue and bridge games share.
    @Test func heldBeatAndClueNotice() {
        let calm: GuideComfort = Self.comfort(reduceMotion: true, reduceFlashing: false)
        let lively: GuideComfort = Self.comfort(reduceMotion: false, reduceFlashing: false)
        for beat in [-3, 0, 1, 7, 1_000] {
            #expect(calm.heldBeat(beat) == 0)
            #expect(lively.heldBeat(beat) == beat)
        }
        for beat in [-2.5, 0.0, 0.75, 31.0] {
            #expect(calm.heldBeat(beat) == 0)
            #expect(lively.heldBeat(beat) == beat)
        }
        for beat in [Double.nan, Double.infinity, -Double.infinity] {
            #expect(lively.heldBeat(beat) == 0)
        }
        let text: String = "Marks need the full renderer."
        for clues in [AccessibilityChoice.on, .off] {
            var settings: GuideSettings = GuideSettings.standard
            settings.clues = clues
            let comfort: GuideComfort = GuideComfort(settings: settings, shellReduceFlashing: .off,
                                                     shellReduceMotion: .off,
                                                     system: GuideSystemFlags(differentiateWithoutColor: false,
                                                                              reduceMotion: false,
                                                                              reduceFlashing: false,
                                                                              colorVisionStandard: true))
            for fallback in [false, true] {
                let expected: String? = clues == .on && fallback ? text : nil
                #expect(comfort.clueNotice(text, fallbackActive: fallback) == expected)
            }
        }
    }

    // MARK: Cue table

    @Test func cueTableForEveryComfortCombination() {
        #expect(GuideCelebration.shakeSeconds == 0.25)
        #expect(GuideCelebration.wobbleSeconds == 0.25)
        #expect(GuideCelebration.outlineSeconds == 1.0)
        for reduceMotion in [false, true] {
            for reduceFlashing in [false, true] {
                let comfort: GuideComfort = Self.comfort(reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
                #expect(comfort.reduceMotion == reduceMotion && comfort.reduceFlashing == reduceFlashing)
                let label: String = "motion \(reduceMotion) flashing \(reduceFlashing)"
                let shake: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .shake(0.25)
                let lock: GuideCuePresentation = reduceMotion ? GuideCuePresentation.none : .wobble(0.25)
                let budget: GuideCuePresentation = reduceFlashing ? .outlinedCounter(1.0) : .pulse
                #expect(GuideCelebration.cue(.shake, comfort: comfort) == shake, "shake \(label)")
                #expect(GuideCelebration.cue(.lock, comfort: comfort) == lock, "lock \(label)")
                #expect(GuideCelebration.cue(.flashBudget, comfort: comfort) == budget, "flashBudget \(label)")
                #expect(GuideCelebration.cue(GuideRefusalCue.none, comfort: comfort) == GuideCuePresentation.none,
                        "none \(label)")
            }
        }
        // The wobble and the shake are distinct presentations of equal length.
        #expect(GuideCuePresentation.wobble(0.25) != GuideCuePresentation.shake(0.25))
    }

    // MARK: Celebration curves (research D8 of R03-G01-07)

    @Test func celebrationCurves() {
        #expect(GuideCelebration.pulseGain == 0.6)
        #expect(GuideCelebration.riseSeconds == 0.15)
        #expect(GuideCelebration.fallEndSeconds == 0.6)
        #expect(GuideCelebration.reducedGain == 0.25)
        #expect(GuideCelebration.reducedSeconds == 1.0)
        let normal: [(Double, Double)] = [(0, 1), (0.15, 1.6), (0.6, 1), (0.75, 1), (1, 1), (2, 1), (30, 1)]
        for (t, expected) in normal {
            #expect(abs(GuideCelebration.glowFactor(t: t, reduced: false) - expected) <= 1e-12, "normal at \(t)")
        }
        let reduced: [(Double, Double)] = [(0, 1), (0.25, 1.0625), (0.5, 1.125), (1, 1.25), (1.5, 1.25), (2, 1.25),
                                           (30, 1.25)]
        for (t, expected) in reduced {
            #expect(abs(GuideCelebration.glowFactor(t: t, reduced: true) - expected) <= 1e-12, "reduced at \(t)")
        }
        // Normal: rises to the 0.15 s peak, then falls; stays within 1 … 1.6.
        var previous: Double = GuideCelebration.glowFactor(t: 0, reduced: false)
        for index in 1...60 {
            let t: Double = Double(index) * 0.01
            let factor: Double = GuideCelebration.glowFactor(t: t, reduced: false)
            #expect(factor >= 1 - 1e-12 && factor <= 1.6 + 1e-12, "normal at \(t)")
            if t <= 0.15 + 1e-9 {
                #expect(factor >= previous - 1e-12, "rising at \(t)")
            } else {
                #expect(factor <= previous + 1e-12, "falling at \(t)")
            }
            previous = factor
        }
        // Negative or non-finite t gives 1 on both curves.
        let invalid: [Double] = [-1, -0.5, -.infinity, .infinity, .nan]
        for t in invalid {
            #expect(GuideCelebration.glowFactor(t: t, reduced: true) == 1, "reduced at \(t)")
            #expect(GuideCelebration.glowFactor(t: t, reduced: false) == 1, "normal at \(t)")
        }
    }

    // MARK: Flash budget of the reduced curve (SC-R03G0207-006)

    /// The reduced curve at 60 Hz for 2 s (121 frames): no frame-to-frame change of the measured proxy exceeds what
    /// `FlashLimiterModel(limitPerSecond: 0.3)` allows in one frame (0.3 · 1/60), so the limiter passes every frame
    /// through unchanged. Pure arithmetic; the limiter itself is driven in the marked block below.
    @Test func reducedCurveStaysWithinTheFlashBudget() {
        let allowed: Double = Self.limitPerSecond * Self.frame
        var previous: Double = Self.measured(GuideCelebration.glowFactor(t: 0, reduced: true))
        var maxStep: Double = 0
        var frames: Int = 1
        for index in 1...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: true))
            let step: Double = abs(measured - previous)
            maxStep = max(maxStep, step)
            #expect(step <= allowed + 1e-12, "frame \(index) changes by \(step), allowed \(allowed)")
            #expect(measured >= 0 && measured <= 1, "frame \(index) proxy in 0 … 1")
            previous = measured
            frames += 1
        }
        #expect(frames == 121)
        print("PROBE flash-budget reduced frames=\(frames) maxStep=\(maxStep) allowed=\(allowed)")
        // The normal pulse rises faster than the budget, so this check can fail.
        var normalMax: Double = 0
        var normalPrevious: Double = Self.measured(GuideCelebration.glowFactor(t: 0, reduced: false))
        for index in 1...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: false))
            normalMax = max(normalMax, abs(measured - normalPrevious))
            normalPrevious = measured
        }
        #expect(normalMax > allowed, "the normal pulse exceeds the per-frame budget")
    }

    // The limiter trace (T-R03G0207-005, SC-R03G0207-006), as in HarmonicHelixCluesTests.
    @Test func reducedCelebrationIsNeverClippedByTheFlashLimiter() {
        var limiter: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var maxDifference: Double = 0
        var frames: Int = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: true))
            let step: (displayed: Double, gain: Double, bias: Double) = limiter.step(measured: measured,
                                                                                      dt: Self.frame)
            maxDifference = max(maxDifference, abs(step.displayed - measured))
            #expect(abs(step.displayed - measured) <= 1e-9, "frame \(index) clipped")
            frames += 1
        }
        #expect(frames == 121)
        print("PROBE flash-trace reduced frames=\(frames) maxDifference=\(maxDifference)")
        // The normal pulse rises faster than 0.3 per second, so the same limiter clips it: the check can fail.
        var normal: FlashLimiterModel = FlashLimiterModel(limitPerSecond: 0.3)
        var clipped: Double = 0
        for index in 0...120 {
            let t: Double = Double(index) * Self.frame
            let measured: Double = Self.measured(GuideCelebration.glowFactor(t: t, reduced: false))
            let step: (displayed: Double, gain: Double, bias: Double) = normal.step(measured: measured,
                                                                                     dt: Self.frame)
            clipped = max(clipped, abs(step.displayed - measured))
        }
        print("PROBE flash-trace normal frames=121 maxDifference=\(clipped)")
        #expect(clipped > 1e-3, "the normal pulse would be clipped")
    }
}
