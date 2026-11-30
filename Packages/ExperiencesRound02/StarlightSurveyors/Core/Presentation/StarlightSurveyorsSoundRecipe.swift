// StarlightSurveyorsSoundRecipe — feature 546 (R02-G25-06) T-R02G2506-004 (FR-R02G2506-006, 007; clarification Q4;
// research R9, R10). The optional sound of Starlight Surveyors: the audition played after an accepted turn, zoom, lock,
// unlock, undo or redo, and the ambient loop, both pure, so equal inputs sound equal.
//
// The audition (data-model.md: "q = ⌊4 · i / n⌋ (4 with every checkpoint locked); tone 220 Hz × 2^(3 · q / 12); with
// the tone × 3/2 when the next checkpoint passes at the pose (`StarlightSurveyorsSolver.passes`; the report winning
// when every checkpoint is locked), with a partial 3 Hz above the tone when not"). i counts the next checkpoint's
// required stars inside their lenses as the progress tail counts them (the preview's pairs projected, inside the
// viewport and inside their lens) and n its pairs; q climbs four minor thirds from A3 (220 Hz) to A4 (440 Hz). A pose
// that passes (glare included) sounds its tone and a clean fifth; one that does not sounds its tone and a partial 3 Hz
// above it, each at gain 0.04, so it beats three times a second — never silence. It lasts 0.6 s with a linear decay.
//
// The ambient loop (data-model.md: "root 110 Hz × (1, 9/8, 5/4, 4/3) by the actions-left share; one partial per quarter
// of the checkpoints locked (⌊4c / K⌋ ≤ 4, at root × 5/4, 3/2, 2, 5/2, amplitude 0.6); a share partial at root × 3 with
// 0.6 × i / n when a checkpoint is next and i > 0; the octave (merged) and two swells per loop when won, halved
// amplitudes and gain when failed; ≤ 6 partials, gain ≤ 0.3 (0.2 base), 4 … 16 s, a whole number of cycles per
// partial") is an `AmbientLoopRecipe` of the shared player. The root step is decided in integers (4·left > 3·budget,
// 2·left > budget, 4·left > budget, as features 516, 526 and 536). Every stage but `won` and `failed` sounds as
// playing. The residuals, the glare (other than through "passes" in the audition) and the zoom do not enter.
//
// Partials at the same exact frequency are merged, their amplitudes summed and capped at 1: the won octave coincides
// with the third quarter's partial (root × 2). While a checkpoint is next at most 1 + 3 + 1 partials sound, with every
// checkpoint locked 1 + 4 (a won play merges its octave), so never more than the player's 6. The loop length is the
// longest of 16 … 4 s at which every partial has a whole number of cycles (each frequency an exact fraction of hertz,
// decided in integers): 16 s for root steps 0 … 2 and 15 s for the 4/3 root. Integers decide the step, the quarters and
// the length; the Doubles are the amplitudes and gain only. No clock, no random source. Modelled on
// `CrystalQuarrySoundRecipe` (feature 536).
import Foundation
import VisualCoreAudioDSP

/// One sine partial of an audition: a frequency in hertz and a gain.
public struct StarlightSurveyorsPartial: Sendable, Equatable {
    /// The frequency, in hertz.
    public let frequency: Double
    /// The gain, 0 … 1.
    public let gain: Double

    /// A partial at `frequency` hertz with `gain`.
    public init(frequency: Double, gain: Double) {
        self.frequency = frequency
        self.gain = gain
    }
}

/// The audition of the play after an accepted step: the tone of the quarters of the next checkpoint's required stars
/// inside their lenses, with a fifth when the next checkpoint passes at the pose or with a partial 3 Hz above when not,
/// decaying linearly to silence over ``duration`` (presentation only).
public struct StarlightSurveyorsAudition: Sendable, Equatable {
    /// The audition's length, in seconds, with a linear decay to silence.
    public static let duration = 0.6
    /// The tone of quarter 0, in hertz (A3).
    public static let baseHertz = 220.0
    /// The gain of each partial.
    public static let toneGain = 0.04
    /// The ratio of the second partial of a passing pose to its tone: the fifth.
    public static let fifthRatio = 1.5
    /// The upward offset of the second partial of a pose that does not pass, in hertz (the beat rate).
    public static let beatHertz = 3.0
    /// The semitones per quarter (a minor third).
    public static let semitonesPerQuarter = 3
    /// The highest quarter (every required star inside, or every checkpoint locked).
    public static let maxQuarter = 4

    /// The partials, in order: the tone, then its fifth or its beating partner.
    public let partials: [StarlightSurveyorsPartial]

    /// An audition of `partials`.
    public init(partials: [StarlightSurveyorsPartial]) {
        self.partials = partials
    }

    /// The quarters of `inside` stars out of `total`: ⌊4 · inside / total⌋ clamped to 0 … 4 (0 when `total` ≤ 0; a
    /// negative `inside` counts as 0).
    public static func quarters(inside: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        return min(max(maxQuarter * max(inside, 0) / total, 0), maxQuarter)
    }

    /// The tone of `quarters` (clamped to 0 … 4), in hertz: 220 × 2^(3 · q / 12).
    public static func tone(quarters: Int) -> Double {
        let q: Int = min(max(quarters, 0), maxQuarter)
        return baseHertz * pow(2, Double(semitonesPerQuarter * q) / 12)
    }

    /// Whether the next checkpoint passes at `play`'s pose: `StarlightSurveyorsSolver.passes(level, checkpoint:
    /// locks.count, pose:)` while a checkpoint is left to lock; with every checkpoint locked, whether the play's
    /// report wins.
    public static func passes(_ play: StarlightSurveyorsPlay) -> Bool {
        let total: Int = play.level.checkpoints.count
        guard play.locks.count < total else { return play.report.wins }
        return StarlightSurveyorsSolver.passes(play.level, checkpoint: play.locks.count, pose: play.pose)
    }

    /// The required stars of `play`'s next checkpoint inside their lenses (`inside`: the preview's pairs projected,
    /// inside the viewport and inside their lens) and its pairs (`total`); nil with every checkpoint locked (no
    /// preview).
    static func inside(_ play: StarlightSurveyorsPlay) -> (inside: Int, total: Int)? {
        guard let preview = play.report.preview else { return nil }
        var count: Int = 0
        for pair in preview.pairs where pair.projected && pair.insideViewport && pair.insideLens { count += 1 }
        return (count, preview.pairs.count)
    }

    /// The audition of `quarters` (clamped to 0 … 4): its tone (``tone(quarters:)``) and, when `passes`, the tone ×
    /// ``fifthRatio``; when not, a partial ``beatHertz`` above the tone; each at ``toneGain``.
    public static func of(quarters: Int, passes: Bool) -> StarlightSurveyorsAudition {
        let hertz: Double = tone(quarters: quarters)
        let own: StarlightSurveyorsPartial = StarlightSurveyorsPartial(frequency: hertz, gain: toneGain)
        let second: Double = passes ? hertz * fifthRatio : hertz + beatHertz
        let partner: StarlightSurveyorsPartial = StarlightSurveyorsPartial(frequency: second, gain: toneGain)
        return StarlightSurveyorsAudition(partials: [own, partner])
    }

    /// The audition of `play`: q = ``quarters(inside:total:)`` of the next checkpoint's required stars inside their
    /// lenses (4 with every checkpoint locked) with ``passes(_:)``. A pure function of (q, passes).
    public static func of(play: StarlightSurveyorsPlay) -> StarlightSurveyorsAudition {
        let q: Int
        if let counts = inside(play) {
            q = quarters(inside: counts.inside, total: counts.total)
        } else {
            q = maxQuarter
        }
        return of(quarters: q, passes: passes(play))
    }
}

/// The ambient loop recipe of Starlight Surveyors (presentation only; the presenter builds it when a level opens, when
/// an accepted change alters the root step, the locked quarters, the inside share or the stage, and when the Sound
/// choice turns on — never per frame).
public enum StarlightSurveyorsSoundRecipe {
    /// An exact frequency ratio or frequency, `numerator / denominator` (denominator ≥ 1).
    struct Fraction: Sendable, Equatable {
        /// The numerator.
        let numerator: Int
        /// The denominator (≥ 1).
        let denominator: Int

        /// The product of this fraction and `other` (not reduced; only divisibility and equality are asked of it).
        func times(_ other: Fraction) -> Fraction {
            Fraction(numerator: numerator * other.numerator, denominator: denominator * other.denominator)
        }

        /// The value as a `Double`.
        var value: Double { Double(numerator) / Double(denominator) }

        /// Whether `seconds` × this frequency is a whole number of cycles.
        func isWhole(seconds: Int) -> Bool { (numerator * seconds) % denominator == 0 }

        /// The cycles in `seconds` seconds, rounded down (exact when ``isWhole(seconds:)``).
        func cycles(seconds: Int) -> Int { numerator * seconds / denominator }

        /// Whether this fraction and `other` are the same number (cross-multiplied in integers).
        func sameValue(as other: Fraction) -> Bool { numerator * other.denominator == other.numerator * denominator }
    }

    /// One partial of the recipe before the loop length is chosen: an exact frequency and an amplitude.
    struct Voice: Sendable, Equatable {
        /// The exact frequency, in hertz.
        var frequency: Fraction
        /// The amplitude, 0 … 1.
        var amplitude: Double
    }

    /// The root frequency at root step 0, in hertz (A2).
    public static let rootHertz = 110
    /// The amplitude of the root, of every quarter partial and of the won octave; the share partial's at share 1.
    public static let baseAmplitude = 0.6
    /// The loop gain in every stage but `failed`.
    public static let baseGain = 0.2
    /// The swell cycles per loop in every stage but `won`.
    public static let baseSwellCycles = 1
    /// The swell cycles per loop when won.
    public static let wonSwellCycles = 2
    /// The root steps the recipe distinguishes (0: more than three quarters of the actions left … 3: a quarter or
    /// less); others are clamped into it.
    public static let rootSteps: ClosedRange<Int> = 0...3
    /// The most quarter partials that sound (one per quarter of the checkpoints locked).
    public static let maxQuarterPartials = 4

    /// The exact ratio of the root to ``rootHertz`` for root step 0 … 3: 1, 9/8, 5/4 and 4/3.
    static let stepFractions: [Fraction] = [Fraction(numerator: 1, denominator: 1),
                                            Fraction(numerator: 9, denominator: 8),
                                            Fraction(numerator: 5, denominator: 4),
                                            Fraction(numerator: 4, denominator: 3)]
    /// The exact ratio to the root of the q-th quarter partial, q = 1 … 4: 5/4, 3/2, 2 and 5/2.
    static let quarterFractions: [Fraction] = [Fraction(numerator: 5, denominator: 4),
                                               Fraction(numerator: 3, denominator: 2),
                                               Fraction(numerator: 2, denominator: 1),
                                               Fraction(numerator: 5, denominator: 2)]
    /// The exact ratio of the share partial to the root.
    static let shareFraction: Fraction = Fraction(numerator: 3, denominator: 1)
    /// The exact ratio of the won octave to the root.
    static let octaveFraction: Fraction = Fraction(numerator: 2, denominator: 1)

    /// The ratio of the root to ``rootHertz`` for root step 0 … 3: 1, 9/8, 5/4 and 4/3.
    public static var stepRatios: [Double] {
        var ratios: [Double] = []
        for fraction in stepFractions { ratios.append(fraction.value) }
        return ratios
    }
    /// The ratio to the root of the q-th quarter partial, q = 1 … 4: 5/4, 3/2, 2 and 5/2.
    public static var quarterRatios: [Double] {
        var ratios: [Double] = []
        for fraction in quarterFractions { ratios.append(fraction.value) }
        return ratios
    }
    /// The ratio of the share partial to the root: 3.
    public static var shareRatio: Double { shareFraction.value }

    /// The root step of `actionsLeft` of a budget `budget` (a budget below 1 counts as 1; integer comparisons only):
    /// 0 when more than three quarters is left (4·left > 3·budget), 1 when more than half (2·left > budget), 2 when
    /// more than a quarter (4·left > budget), else 3.
    public static func rootStep(actionsLeft: Int, budget: Int) -> Int {
        let whole: Int = max(budget, 1)
        if 4 * actionsLeft > 3 * whole { return 0 }
        if 2 * actionsLeft > whole { return 1 }
        if 4 * actionsLeft > whole { return 2 }
        return 3
    }

    /// `step` clamped to ``rootSteps``.
    static func clampedStep(_ step: Int) -> Int { min(max(step, rootSteps.lowerBound), rootSteps.upperBound) }

    /// The number of quarter partials: `quarters` clamped to 0 … ``maxQuarterPartials``.
    static func quarterPartials(quarters: Int) -> Int { min(max(quarters, 0), maxQuarterPartials) }

    /// `share` clamped to 0 … 1 (a non-finite value counts as 0).
    static func clampedShare(_ share: Double) -> Double {
        share.isFinite ? min(max(share, 0), 1) : 0
    }

    /// The quarters of `locked` checkpoints out of `total`: ⌊4 × locked / total⌋ clamped to 0 … 4 (0 when there are no
    /// checkpoints; a negative count counts as 0).
    static func quarters(locked: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        return quarterPartials(quarters: 4 * max(locked, 0) / total)
    }

    /// The locked quarters of `play`: ⌊4 · c / K⌋ clamped to 0 … 4, c the checkpoints locked and K the level's
    /// checkpoints.
    public static func lockedQuarters(_ play: StarlightSurveyorsPlay) -> Int {
        quarters(locked: play.locks.count, total: play.level.checkpoints.count)
    }

    /// The share of `inside` stars out of `total`: inside / total clamped to 0 … 1; 0 when `inside` ≤ 0 or `total` ≤ 0.
    static func share(inside: Int, total: Int) -> Double {
        guard total > 0, inside > 0 else { return 0 }
        return clampedShare(Double(min(inside, total)) / Double(total))
    }

    /// The inside share of `play`: i / n of the next checkpoint's required stars inside their lenses (as the progress
    /// tail counts them); 0 with every checkpoint locked (no checkpoint next) or n 0. 0 … 1.
    public static func insideShare(_ play: StarlightSurveyorsPlay) -> Double {
        guard let counts = StarlightSurveyorsAudition.inside(play) else { return 0 }
        return share(inside: counts.inside, total: counts.total)
    }

    /// The voices of the recipe for `rootStep`, `quarters`, `share` and `stage`, in order: the root, one per quarter
    /// partial, the share partial when the share is above 0, and the octave when won; every amplitude
    /// ``baseAmplitude`` (the share partial's × the share), halved when failed; voices at the same exact frequency
    /// merged into the first of them, their amplitudes summed and capped at 1.
    static func voices(rootStep: Int, quarters: Int, share: Double, stage: StarlightSurveyorsStage) -> [Voice] {
        let scale: Double = stage == .failed ? 0.5 : 1
        let amplitude: Double = baseAmplitude * scale
        let root: Fraction = Fraction(numerator: rootHertz, denominator: 1)
            .times(stepFractions[clampedStep(rootStep) - rootSteps.lowerBound])
        var wanted: [Voice] = [Voice(frequency: root, amplitude: amplitude)]
        for index in 0..<quarterPartials(quarters: quarters) {
            wanted.append(Voice(frequency: root.times(quarterFractions[index]), amplitude: amplitude))
        }
        let part: Double = clampedShare(share)
        if part > 0 {
            wanted.append(Voice(frequency: root.times(shareFraction), amplitude: amplitude * part))
        }
        if stage == .won { wanted.append(Voice(frequency: root.times(octaveFraction), amplitude: amplitude)) }
        var merged: [Voice] = []
        for voice in wanted {
            var found: Bool = false
            for index in merged.indices where merged[index].frequency.sameValue(as: voice.frequency) {
                merged[index].amplitude = min(merged[index].amplitude + voice.amplitude, 1)
                found = true
            }
            if !found { merged.append(voice) }
        }
        return merged
    }

    /// The longest loop length in `AmbientLoopRecipe.secondsRange` at which every frequency of `voices` has a whole
    /// number of cycles; nil when none does.
    static func longestWholeSeconds(_ voices: [Voice]) -> Int? {
        let range: ClosedRange<Int> = AmbientLoopRecipe.secondsRange
        for seconds in stride(from: range.upperBound, through: range.lowerBound, by: -1) {
            var whole: Bool = true
            for voice in voices where !voice.frequency.isWhole(seconds: seconds) { whole = false }
            if whole { return seconds }
        }
        return nil
    }

    /// The frequencies, in hertz, of the recipe for `rootStep`, `quarters`, `share` and `stage`, in order (see
    /// ``voices(rootStep:quarters:share:stage:)``).
    static func frequencies(rootStep: Int, quarters: Int, share: Double, stage: StarlightSurveyorsStage) -> [Double] {
        var result: [Double] = []
        for voice in voices(rootStep: rootStep, quarters: quarters, share: share, stage: stage) {
            result.append(voice.frequency.value)
        }
        return result
    }

    /// The root step of `play`: ``rootStep(actionsLeft:budget:)`` of its actions left against its level's budget.
    static func rootStep(_ play: StarlightSurveyorsPlay) -> Int {
        rootStep(actionsLeft: play.actionsLeft, budget: play.level.budget)
    }

    /// The loop length of `play`'s recipe, in seconds: the longest the shared player accepts (16 s at most) at which
    /// every partial has a whole number of cycles — 16 s for root steps 0 … 2 and 15 s for step 3.
    public static func loopSeconds(play: StarlightSurveyorsPlay) -> Int {
        longestWholeSeconds(voices(rootStep: rootStep(play), quarters: lockedQuarters(play),
                                   share: insideShare(play), stage: play.stage))
            ?? AmbientLoopRecipe.secondsRange.upperBound
    }

    /// The recipe for root step `rootStep` with `quarters` locked quarters, the inside share `share` and `stage`: the
    /// partials of ``voices(rootStep:quarters:share:stage:)`` over the longest whole-cycle loop length; every partial
    /// at ``baseAmplitude`` (the share partial × the share, the won octave merged into the root × 2 partial) and the
    /// gain ``baseGain``, both halved when failed; one swell (``wonSwellCycles`` when won). Always valid.
    static func recipe(rootStep: Int, quarters: Int, share: Double,
                       stage: StarlightSurveyorsStage) -> AmbientLoopRecipe {
        let scale: Double = stage == .failed ? 0.5 : 1
        let exact: [Voice] = voices(rootStep: rootStep, quarters: quarters, share: share, stage: stage)
        let seconds: Int = longestWholeSeconds(exact) ?? AmbientLoopRecipe.secondsRange.upperBound
        var partials: [AmbientLoopPartial] = []
        for voice in exact {
            partials.append(AmbientLoopPartial(cyclesPerLoop: voice.frequency.cycles(seconds: seconds),
                                               amplitude: voice.amplitude))
        }
        let swell: Int = stage == .won ? wonSwellCycles : baseSwellCycles
        return AmbientLoopRecipe(seconds: seconds, partials: partials, swellCycles: swell, gain: baseGain * scale)
    }

    /// The recipe of `play`: the root step of the actions left against the level's budget
    /// (``rootStep(actionsLeft:budget:)``), the locked quarters (``lockedQuarters(_:)``), the inside share
    /// (``insideShare(_:)``) and the play's stage (see the header). Always a valid recipe of the shared player.
    public static func recipe(play: StarlightSurveyorsPlay) -> AmbientLoopRecipe {
        recipe(rootStep: rootStep(play), quarters: lockedQuarters(play), share: insideShare(play), stage: play.stage)
    }
}
