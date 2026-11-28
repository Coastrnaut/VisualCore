// MyceliumArchitectSoundRecipe — feature 516 (R02-G22-06) T-R02G2206-004 (FR-R02G2206-006, 007; SC-R02G2206-004;
// clarification Q4; research R6, R7). The optional sound of Mycelium Architect: the audition of the panel's cursor cell
// and the ambient loop, both pure, so equal inputs sound equal.
//
// The cursor cell's step is n = 2 × min(column, 7), the column clamped to at least 0 (`step(column:)`, 0, 2 … 14): a
// whole tone per column across the first eight columns, every column from 7 on at the top step. Its tone is
// 220 Hz × 2^(n / 12) (`tone(column:)`): A3 (220 Hz) in column 0 up to 493.883 Hz from column 7. The audition
// (`MyceliumArchitectAudition.of(column:canChange:)`) is a pure function of n and whether a change can be made on the
// cell now (`canChange(_:play:)`: the play is playing and the puzzle's legal moves from the current arrangement and
// actions spent, `MyceliumArchitectPuzzle(level:).moves(in:)`, hold a nutrient, blocker or clear on the cell; seeds and
// unseeds act at the root and do not count): a cell that can change sounds its tone and a second partial at the
// tone × 3/2 (a clean fifth), each at gain 0.04; one that cannot sounds its tone and a second partial 3 Hz above it,
// each at gain 0.04, so it beats audibly three times a second — never silence. It lasts
// ``MyceliumArchitectAudition/duration`` (0.6 s) with a linear decay to silence; the presenter plays it on a cursor move
// and after an accepted change of the cursor cell, a new one replacing the last; never for previews.
//
// The ambient loop (`MyceliumArchitectSoundRecipe.recipe(play:)`) is an `AmbientLoopRecipe`, a pure function of the
// terminals the current arrangement reaches, the network's branch weight against the level's weight limit, the actions
// left against the level's action budget and the stage. The root step is 0 for more than three quarters of the budget
// left, 1 for more than half, 2 for more than a quarter and 3 otherwise (`rootStep(actionsLeft:budget:)`, decided in
// integers: 4·left > 3·budget, 2·left > budget, 4·left > budget, as features 486, 496 and 506), and the root is
// 110 Hz × (1, 9/8, 5/4, 4/3)[step], so the key rises as the actions drain. The reached quarters are ⌊4 × t / n⌋ clamped
// to 0 … 4 (`reachedQuarters(_:)`), with t the terminals the play's report of the current arrangement reaches
// (`play.report.terminalsReached`) and n the level's terminals. Each quarter adds a partial, the q-th at the
// root × (5/4, 3/2, 2, 5/2)[q − 1], every partial at the base amplitude, so the chord opens as the network reaches its
// terminals. The weight share w = min(weight, limit) / limit (`weightShare(_:)`, the report's total branch weight, 0 at
// weight 0 or below and for a limit below 1) adds a partial at the root × 3 with the base amplitude × w when w > 0, so
// the network's weight is heard. A won play adds the octave (the root × 2) at the base amplitude and swells twice per
// loop. A failed play halves every amplitude and the loop gain. Every other stage (loading, tutorial, paused, result)
// sounds as playing.
//
// Partials at the same exact frequency are merged into one, their amplitudes summed and capped at 1: the won octave
// coincides with the third quarter's partial (the root × 2), and a won play always reaches every terminal (a won run
// has no failure, so no terminal is unreached), so a won play with weight would need 1 + 4 + 1 + 1 = 7 partials without
// merging, above the shared player's limit of 6. Merged, at most 1 + 4 + 1 = 6 partials sound; the won swell and the
// merged amplitude keep won recipes distinct from playing ones.
//
// The loop length is the longest the shared player accepts (`AmbientLoopRecipe.secondsRange`, 4 … 16 s) at which every
// partial of this recipe has a whole number of cycles: each frequency is an exact fraction n / d of hertz, so a length
// of L seconds gives n × L / d cycles, whole exactly when d divides n × L; trying 16, 15, … 4 s in integer arithmetic
// gives 16 s for steps 0 … 2 and 15 s for step 3 (the 4/3 root). Bounds: at most 6 partials (limit 6), amplitudes ≤ 1
// (limit 1), gain ≤ 0.2 (limit 0.3), 15 or 16 s (limit 4 … 16), swell 1 or 2 cycles, so every recipe is valid.
// Integers decide the step, the quarters and the length; the Doubles are the recipe's amplitudes and gain only.
// Modelled on `BinaryGardensSoundRecipe` (feature 506).
import Foundation
import VisualCoreAudioDSP

/// One sine partial of an audition: a frequency in hertz and a gain.
public struct MyceliumArchitectPartial: Sendable, Equatable {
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

/// The audition of the panel's cursor cell: its column's tone with a fifth when a change can be made on the cell now, or
/// with a partial 3 Hz above when none can, decaying linearly to silence over ``duration`` (presentation only).
public struct MyceliumArchitectAudition: Sendable, Equatable {
    /// The audition's length, in seconds, with a linear decay to silence.
    public static let duration = 0.6
    /// The tone of step 0 (column 0), in hertz (A3).
    public static let baseHertz = 220.0
    /// The semitones per column (a whole tone).
    public static let semitonesPerColumn = 2
    /// The highest column with its own step; every column from it on sounds the top step.
    public static let maxColumn = 7
    /// The gain of each partial.
    public static let toneGain = 0.04
    /// The ratio of the second partial of a cell that can change to its tone: the fifth.
    public static let fifthRatio = 1.5
    /// The upward offset of the second partial of a cell that cannot change, in hertz (the beat rate).
    public static let beatHertz = 3.0

    /// The partials, in order: the cell's tone, then its fifth or its beating partner.
    public let partials: [MyceliumArchitectPartial]

    /// An audition of `partials`.
    public init(partials: [MyceliumArchitectPartial]) {
        self.partials = partials
    }

    /// The step of column `column`: 2 × min(column, ``maxColumn``), the column clamped to at least 0, so 0, 2 … 14.
    public static func step(column: Int) -> Int {
        semitonesPerColumn * min(max(column, 0), maxColumn)
    }

    /// The tone of column `column`, in hertz: 220 × 2^(n / 12) with n = ``step(column:)``.
    public static func tone(column: Int) -> Double {
        baseHertz * pow(2, Double(step(column: column)) / 12)
    }

    /// Whether a change can be made on `cell` in `play` now: the play is playing and the puzzle's legal moves from its
    /// arrangement and actions spent (`MyceliumArchitectPuzzle(level:).moves(in:)`) hold a nutrient, blocker or clear
    /// on `cell` (seeds and unseeds act at the root and do not count). False with no action left or off the board.
    public static func canChange(_ cell: MyceliumArchitectCell, play: MyceliumArchitectPlay) -> Bool {
        guard play.stage == .playing else { return false }
        let puzzle: MyceliumArchitectPuzzle = MyceliumArchitectPuzzle(level: play.level)
        let position: MyceliumArchitectPuzzle.Position = MyceliumArchitectPuzzle.Position(
            arrangement: play.arrangement, actionsSpent: play.actionsSpent)
        for move in puzzle.moves(in: position) {
            switch move {
            case .nutrient(let target), .blocker(let target), .clear(let target):
                if target == cell { return true }
            case .seed, .unseed, .run:
                continue
            }
        }
        return false
    }

    /// The audition of column `column`: its tone (``tone(column:)``) and, when a change can be made (`canChange`), the
    /// tone × ``fifthRatio``; when none can, a partial ``beatHertz`` above the tone; each at ``toneGain``. A pure
    /// function of (``step(column:)``, `canChange`).
    public static func of(column: Int, canChange: Bool) -> MyceliumArchitectAudition {
        let hertz: Double = tone(column: column)
        let own: MyceliumArchitectPartial = MyceliumArchitectPartial(frequency: hertz, gain: toneGain)
        let second: Double = canChange ? hertz * fifthRatio : hertz + beatHertz
        let partner: MyceliumArchitectPartial = MyceliumArchitectPartial(frequency: second, gain: toneGain)
        return MyceliumArchitectAudition(partials: [own, partner])
    }
}

/// The ambient loop recipe of Mycelium Architect (presentation only; the presenter builds it when a level opens, when an
/// action, undo, redo or the run changes the reached quarters, the weight share, the root step or the stage, and when
/// the Sound toggle turns on — never per frame).
public enum MyceliumArchitectSoundRecipe {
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
    /// The amplitude of the root, of every quarter partial and of the won octave; the weight partial's at share 1.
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
    /// The most quarter partials that sound (one per quarter of the terminals reached).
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
    /// The exact ratio of the weight partial to the root.
    static let weightFraction: Fraction = Fraction(numerator: 3, denominator: 1)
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
    /// The ratio of the weight partial to the root: 3.
    public static var weightRatio: Double { weightFraction.value }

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

    /// The quarters of `reached` terminals out of `terminals`: ⌊4 × reached / terminals⌋ clamped to 0 … 4 (0 when there
    /// are no terminals; a negative count counts as 0).
    static func quarters(reached: Int, terminals: Int) -> Int {
        guard terminals > 0 else { return 0 }
        return quarterPartials(quarters: 4 * max(reached, 0) / terminals)
    }

    /// The reached quarters of `play`: ⌊4 × t / n⌋ clamped to 0 … 4, t the terminals the play's report of the current
    /// arrangement reaches (`play.report.terminalsReached`) and n the level's terminals.
    public static func reachedQuarters(_ play: MyceliumArchitectPlay) -> Int {
        quarters(reached: play.report.terminalsReached, terminals: play.level.terminals.count)
    }

    /// The weight share of `weight` against `limit`: min(weight, limit) / limit, clamped to 0 … 1; 0 at a weight of 0
    /// or below and for a limit below 1.
    static func share(weight: Int, limit: Int) -> Double {
        guard limit > 0, weight > 0 else { return 0 }
        return clampedShare(Double(min(weight, limit)) / Double(limit))
    }

    /// The weight share of `play`: min(weight, limit) / limit for the report's total branch weight and the level's
    /// weight limit; 0 at weight 0. 0 … 1.
    public static func weightShare(_ play: MyceliumArchitectPlay) -> Double {
        share(weight: play.report.totalWeight, limit: play.level.weightLimit)
    }

    /// The voices of the recipe for `rootStep`, `quarters`, `weight` (the share) and `stage`, in order: the root, one
    /// per quarter partial, the weight partial when the share is above 0, and the octave when won; every amplitude
    /// ``baseAmplitude`` (the weight partial's × the share), halved when failed; voices at the same exact frequency
    /// merged into the first of them, their amplitudes summed and capped at 1.
    static func voices(rootStep: Int, quarters: Int, weight: Double, stage: MyceliumArchitectStage) -> [Voice] {
        let scale: Double = stage == .failed ? 0.5 : 1
        let amplitude: Double = baseAmplitude * scale
        let root: Fraction = Fraction(numerator: rootHertz, denominator: 1)
            .times(stepFractions[clampedStep(rootStep) - rootSteps.lowerBound])
        var wanted: [Voice] = [Voice(frequency: root, amplitude: amplitude)]
        for index in 0..<quarterPartials(quarters: quarters) {
            wanted.append(Voice(frequency: root.times(quarterFractions[index]), amplitude: amplitude))
        }
        let share: Double = clampedShare(weight)
        if share > 0 {
            wanted.append(Voice(frequency: root.times(weightFraction), amplitude: amplitude * share))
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

    /// The frequencies, in hertz, of the recipe for `rootStep`, `quarters`, `weight` and `stage`, in order (see
    /// ``voices(rootStep:quarters:weight:stage:)``).
    static func frequencies(rootStep: Int, quarters: Int, weight: Double, stage: MyceliumArchitectStage) -> [Double] {
        var result: [Double] = []
        for voice in voices(rootStep: rootStep, quarters: quarters, weight: weight, stage: stage) {
            result.append(voice.frequency.value)
        }
        return result
    }

    /// The loop length of `play`'s recipe, in seconds: the longest the shared player accepts (16 s at most) at which
    /// every partial has a whole number of cycles — 16 s for root steps 0 … 2 and 15 s for step 3.
    public static func loopSeconds(play: MyceliumArchitectPlay) -> Int {
        longestWholeSeconds(voices(rootStep: rootStep(actionsLeft: play.actionsLeft, budget: play.level.budget),
                                   quarters: reachedQuarters(play), weight: weightShare(play), stage: play.stage))
            ?? AmbientLoopRecipe.secondsRange.upperBound
    }

    /// The recipe for root step `rootStep` with `quarters` reached quarters, the weight share `weight` and `stage`: the
    /// partials of ``voices(rootStep:quarters:weight:stage:)`` over the longest whole-cycle loop length; every partial
    /// at ``baseAmplitude`` (the weight partial × the share, the won octave merged into the root × 2 partial) and the
    /// gain ``baseGain``, both halved when failed; one swell (``wonSwellCycles`` when won). Always valid.
    static func recipe(rootStep: Int, quarters: Int, weight: Double,
                       stage: MyceliumArchitectStage) -> AmbientLoopRecipe {
        let scale: Double = stage == .failed ? 0.5 : 1
        let exact: [Voice] = voices(rootStep: rootStep, quarters: quarters, weight: weight, stage: stage)
        let seconds: Int = longestWholeSeconds(exact) ?? AmbientLoopRecipe.secondsRange.upperBound
        var partials: [AmbientLoopPartial] = []
        for voice in exact {
            partials.append(AmbientLoopPartial(cyclesPerLoop: voice.frequency.cycles(seconds: seconds),
                                               amplitude: voice.amplitude))
        }
        let swell: Int = stage == .won ? wonSwellCycles : baseSwellCycles
        return AmbientLoopRecipe(seconds: seconds, partials: partials, swellCycles: swell, gain: baseGain * scale)
    }

    /// The recipe of `play`: the root step of the actions left against the level's action budget
    /// (``rootStep(actionsLeft:budget:)``), the reached quarters (``reachedQuarters(_:)``), the weight share
    /// (``weightShare(_:)``) and the play's stage (see the header). Always a valid recipe of the shared player.
    public static func recipe(play: MyceliumArchitectPlay) -> AmbientLoopRecipe {
        recipe(rootStep: rootStep(actionsLeft: play.actionsLeft, budget: play.level.budget),
               quarters: reachedQuarters(play), weight: weightShare(play), stage: play.stage)
    }
}
