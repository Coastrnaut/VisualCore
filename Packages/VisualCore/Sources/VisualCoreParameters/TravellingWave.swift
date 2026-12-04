// TravellingWave — feature R03-G04-05 T-R03G0405-005 (agent B) (research D2; contracts/look.md). The beat-driven
// travelling-wave gain lifted from Prism Symphony's `PrismShading.voiceGain` so a third game does not copy it:
// gain = core · (1 + wave · sin(2π · fract(position ÷ length − b ÷ P)) + rhythm · sin(2π · b ÷ P)), b = beat mod P
// made non-negative. A crest travels one length along the position axis per beat period while the whole value
// breathes once per period. The function is total: a non-finite position counts as 0, and a period below 1, a length
// of 0 or less or a non-finite core, wave, length or rhythm returns `core` unchanged (callers' look validation refuses
// those values first). The GPU twin is vc_travellingGain of vc/wave.glsl (VisualCoreRendering), equal within 2/255
// after a ÷ 4 encode. Foundation only, so VisualCoreParameters keeps no dependency.
import Foundation

/// The beat-driven travelling-wave gain shared by the round-three looks (see the file header).
///
/// Range: any inputs; for valid inputs the result lies in core · (1 ± (|wave| + |rhythm|)).
/// Cost: O(1): two sines and one integer remainder per call.
/// Deterministic: a pure function of its arguments; no time, randomness or global state.
public enum TravellingWave {
    /// Whether the inputs describe a wave; otherwise `gain` returns `core` and `maxStep` returns 0.
    private static func valid(core: Double, wave: Double, length: Double, rhythm: Double, period: Int) -> Bool {
        period >= 1 && core.isFinite && wave.isFinite && length.isFinite && rhythm.isFinite && length > 0
    }

    /// The gain at `position` and `beat`: core · (1 + wave · sin(2π · wavePhase) + rhythm · sin(2π · b ÷ P)), with
    /// b = ((beat mod P) + P) mod P, rhythmPhase = b ÷ P and wavePhase = position ÷ length − rhythmPhase reduced into
    /// 0 ..< 1 by subtracting its floor — the exact arithmetic of Prism Symphony's `voiceGain`.
    ///
    /// Range: any inputs. A non-finite position counts as 0. `period < 1`, `length <= 0` or a non-finite core,
    /// wave, length or rhythm returns `core`. Otherwise the result lies in core · (1 ± (|wave| + |rhythm|)), and it
    /// repeats with period P in `beat` (beat −1 equals beat P − 1) and with period `length` in `position`.
    /// Cost: O(1): two sines. Deterministic.
    public static func gain(core: Double, wave: Double, length: Double, rhythm: Double, position: Double,
                            beat: Int, period: Int) -> Double {
        guard valid(core: core, wave: wave, length: length, rhythm: rhythm, period: period) else { return core }
        let b: Int = reducedBeat(beat, period: period)
        let rhythmPhase: Double = Double(b) / Double(period)
        let x: Double = position.isFinite ? position : 0
        var wavePhase: Double = x / length - rhythmPhase
        wavePhase -= wavePhase.rounded(.down)
        let travelling: Double = wave * sin(2 * Double.pi * wavePhase)
        let breathing: Double = rhythm * sin(2 * Double.pi * rhythmPhase)
        return core * (1 + travelling + breathing)
    }

    /// The largest change of `gain` between two consecutive beats at one position: |core| · 2π · (|wave| +
    /// |rhythm|) ÷ P. Both phases advance by 1 ÷ P per beat and |sin a − sin b| ≤ |a − b|, so the bound holds for
    /// every position and beat, the wrap from beat P − 1 to beat P included.
    ///
    /// Range: 0 or more; 0 for the degenerate inputs `gain` passes through (period < 1, length ≤ 0, non-finite).
    /// The length only gates validity: at a fixed position the wave phase moves 1 ÷ P per beat whatever the length.
    /// Cost: O(1). Deterministic.
    public static func maxStep(core: Double, wave: Double, length: Double, rhythm: Double, period: Int) -> Double {
        guard valid(core: core, wave: wave, length: length, rhythm: rhythm, period: period) else { return 0 }
        return abs(core) * 2 * Double.pi * (abs(wave) + abs(rhythm)) / Double(period)
    }

    /// `beat` reduced into 0 … period − 1 (beat −1 gives period − 1); a period below 1 gives 0.
    ///
    /// The beat a shader receives as a uniform, so the GPU phase stays small and exact. Lifted from Prism Symphony and
    /// Harmonic Archipelago (R03-G04-05). Cost: O(1). Deterministic.
    public static func reducedBeat(_ beat: Int, period: Int) -> Int {
        guard period > 0 else { return 0 }
        let r: Int = beat % period
        return r < 0 ? r + period : r
    }
}
