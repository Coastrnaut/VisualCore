// StandingMode — feature R03-G04-01 T-R03G0401-004 (FR-R03G0401-004; research D1; clarification 2; contract
// specs/r03-g04-01-domain-rules-normalized-action-cont/contracts/harmonic-archipelago-core.md). A standing wave
// A · sin(π n k / M) · cos(θ_t) on a string of M segments, written as two `HarmonicKernel` terms so the existing
// integer kernel evaluates it exactly on every platform:
//   A · sin(πnk/M) · cos(θ_t) = (A/2) · sin(πnk/M + θ_t) + (A/2) · sin(πnk/M − θ_t),
// with θ_t = (θ + n · Ω · t) mod 65,536 (Ω the drift in phase units per tick and mode number, t the tick). At the
// kernel tick k · 32,768 / M a term of frequency n has the argument 2π · n · k · 32,768 / (M · 65,536) = π n k / M,
// and the second phase (65,536 − θ_t) mod 65,536 is −θ_t on the circle. M is 8, 16 or 32, so the kernel tick is an
// integer in 0 … 32,768 for k = 0 … M. The amplitude A is in the caller's units (grid units); the kernel sum is
// in Q30 of those units, to be rounded with `GridPoint.roundedQuotient(_, 2³⁰)`. Pure, deterministic.
import Foundation

/// One standing mode A · sin(π n k / M) · cos(θ + n · Ω · t) of a string of M segments.
///
/// Ranges (checked by ``init(mode:amplitude:phase:)`` and by decoding): mode n 1 … 8, amplitude A even 2 … 32,768
/// grid units, phase θ 0 … 65,535 of 65,536 per turn. Stored as the JSON object {"amplitude", "mode", "phase"}.
/// Value type; cost O(1); exact.
public struct StandingMode: Sendable, Hashable, Codable {
    /// The valid mode numbers, 1 … 8 (half-wavelengths along the string).
    public static let modeRange: ClosedRange<Int> = 1...8
    /// The valid segment counts M of a string: 8, 16 and 32 (each divides 32,768).
    public static let segmentCounts: [Int] = [8, 16, 32]
    /// The valid amplitudes, 2 … 32,768 grid units (and even, so A/2 is whole).
    private static let amplitudeRange: ClosedRange<Int> = 2...32_768
    /// The valid phases, 0 … 65,535.
    private static let phaseRange: ClosedRange<Int> = 0...65_535
    /// Phase units in one turn, 65,536 (a power of two: `& mask` is the non-negative remainder).
    private static let phaseMask: Int = 65_535
    /// Half a turn in kernel ticks per segment count: the kernel tick of sample M is 32,768.
    private static let halfTurn: Int = 32_768

    /// The mode number n, 1 … 8.
    public let mode: Int
    /// The amplitude A in grid units, even, 2 … 32,768.
    public let amplitude: Int
    /// The phase θ at tick 0, 0 … 65,535 (1/65,536 of a turn).
    public let phase: Int

    /// The mode n with amplitude A and phase θ, or nil when n is outside 1 … 8, A is odd or outside 2 … 32,768, or
    /// θ is outside 0 … 65,535.
    ///
    /// Deterministic; cost O(1).
    public init?(mode: Int, amplitude: Int, phase: Int) {
        guard Self.isValid(mode: mode, amplitude: amplitude, phase: phase) else { return nil }
        self.mode = mode
        self.amplitude = amplitude
        self.phase = phase
    }

    /// Decodes {"amplitude", "mode", "phase"} and refuses values outside the ranges of
    /// ``init(mode:amplitude:phase:)`` with `DecodingError.dataCorrupted`.
    ///
    /// Deterministic; cost O(1) plus the decoder's work.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let mode: Int = try container.decode(Int.self, forKey: .mode)
        let amplitude: Int = try container.decode(Int.self, forKey: .amplitude)
        let phase: Int = try container.decode(Int.self, forKey: .phase)
        guard Self.isValid(mode: mode, amplitude: amplitude, phase: phase) else {
            throw DecodingError.dataCorrupted(DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "standing mode outside mode 1 … 8, even amplitude 2 … 32,768, phase 0 … 65,535"))
        }
        self.mode = mode
        self.amplitude = amplitude
        self.phase = phase
    }

    /// The stored keys.
    private enum CodingKeys: String, CodingKey {
        case amplitude
        case mode
        case phase
    }

    /// The two kernel terms of this mode at `tick` with `drift`: both of frequency n and amplitude A/2 (grid units),
    /// with phases θ_t and (65,536 − θ_t) mod 65,536, where θ_t = (θ + n · drift · tick) mod 65,536.
    ///
    /// `HarmonicKernel.sum(terms, tick: StandingMode.kernelTick(sample: k, segments: M))` is then A · sin(πnk/M) ·
    /// cos(2π θ_t / 65,536) in Q30 grid units, within `HarmonicKernel.errorBound(terms)` (= 16 · A) of the real value.
    /// Range: any `tick` and `drift` (negative values included); the product is reduced modulo 65,536 factor by
    /// factor, so it never overflows and θ_t is the non-negative remainder of the exact product. Every term is inside
    /// the kernel's ranges (amplitude 1 … 16,384, frequency 1 … 8, phase 0 … 65,535). Deterministic; cost O(1), one
    /// array of two terms.
    public func terms(tick: Int, drift: Int) -> [Harmonic] {
        let mask: Int = Self.phaseMask
        let perTick: Int = (mode * (drift & mask)) & mask
        let advance: Int = (perTick * (tick & mask)) & mask
        let current: Int = (phase + advance) & mask
        let mirrored: Int = (mask + 1 - current) & mask
        let half: Int32 = Int32(amplitude / 2)
        let frequency: Int32 = Int32(mode)
        return [Harmonic(amplitude: half, frequency: frequency, phase: Int32(current)),
                Harmonic(amplitude: half, frequency: frequency, phase: Int32(mirrored))]
    }

    /// The kernel tick of sample k of a string of M segments: k · 32,768 / M, so a term of frequency n reads the
    /// angle π n k / M.
    ///
    /// Range: `m` one of ``segmentCounts`` (8, 16, 32) and `k` 0 … M (preconditions); the result is 0 … 32,768 and
    /// exact (32,768 / M is whole). Deterministic; cost O(1).
    public static func kernelTick(sample k: Int, segments m: Int) -> Int64 {
        precondition(segmentCounts.contains(m), "segment count \(m) is not 8, 16 or 32")
        precondition(k >= 0 && k <= m, "sample \(k) outside 0 … \(m)")
        return Int64(k * (halfTurn / m))
    }

    /// Whether the three values are inside the ranges and the amplitude is even.
    private static func isValid(mode: Int, amplitude: Int, phase: Int) -> Bool {
        modeRange.contains(mode) && amplitudeRange.contains(amplitude) && amplitude % 2 == 0
            && phaseRange.contains(phase)
    }
}
