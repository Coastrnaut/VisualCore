// HarmonicKernel — feature R03-F03 T-R03F03-003 (FR-R03F03-001 … 004, FR-R03F03-010, FR-R03F03-012; SC-R03F03-001,
// SC-R03F03-002; clarifications 1, 2 and 5; research D1, D2).
// Deterministic harmonic sums on a circle of 65,536 phase units. Sine and cosine come from an integer CORDIC in Int64,
// never from the platform's sin, so every runtime gives the same bits. A phase is reduced to a quadrant (exact sign and
// swap) and a remainder r in 0 … 16,383; r = 0 is answered exactly, any other r is rotated by 30 CORDIC iterations.
// Internally the angle uses 2⁶² units per full circle (a quarter is 2⁶⁰, r maps to r·2⁴⁶) and x, y carry Q60, so the
// truncation of the shifts and the rounding of the constants stay far below the Q30 output; the result is rounded to
// Q30. Measured against Double sin/cos at all 65,536 phases the largest error is 2.48 Q30 units; the stated bound is
// 2⁴ = 16 Q30 units (2⁻²⁶ of full scale). With a 2³²-unit angle and a Q30 datapath the error reached 15.2 units, too
// close to the bound, which is why the internal precision is wider than research D1's 2³² sketch.
//
// How the constants were computed (once, offline, Python 3 `decimal` with 60 significant digits, no floating point):
//   π = 16·atan(1/5) − 4·atan(1/239) (Machin), atan(x) by its Taylor series for |x| ≤ ½;
//   arctangents[i] = round-half-even(atan(2⁻ⁱ) · 2⁶² / (2π)) for i = 0 … 29 (arctangents[0] = π/4 → exactly 2⁵⁹);
//   gainReciprocal = round-half-even(2⁶⁰ / ∏ᵢ₌₀²⁹ √(1 + 2⁻²ⁱ)) (the reciprocal gain 0.60725293500888125652…).
// Hashes cover little-endian Int64 (x, y, z) per sample in tick order (clarification 5). Standard library only (no
// Foundation, no libm).

/// One harmonic term amplitude · sin(2π · (frequency · tick + phase) / 65,536).
///
/// Values are stored as given; they are checked where they are used (``HarmonicKernel/sum(_:tick:)`` and
/// ``HarmonicPath/init(x:y:z:)``): `amplitude` −32,768 … 32,768, `frequency` 0 … 1,024, `phase` 0 … 65,535.
/// Cost: O(1).
public struct Harmonic: Sendable, Equatable {
    /// The amplitude in caller units, valid −32,768 … 32,768 (sign flips the term).
    public let amplitude: Int32
    /// Phase units advanced per tick, valid 0 … 1,024 (0 gives a constant term amplitude · sin(phase)).
    public let frequency: Int32
    /// The phase at tick 0 in 1/65,536 of a turn, valid 0 … 65,535.
    public let phase: Int32

    /// Creates a harmonic without checking its ranges (they are checked on use). Exact; cost O(1).
    public init(amplitude: Int32, frequency: Int32, phase: Int32) {
        self.amplitude = amplitude
        self.frequency = frequency
        self.phase = phase
    }
}

/// Why harmonic input was refused; each case carries the offending value.
public enum HarmonicError: Error, Sendable, Equatable {
    /// A harmonic list has a count outside 1 … 8.
    case count(Int)
    /// An amplitude lies outside −32,768 … 32,768.
    case amplitude(Int32)
    /// A frequency lies outside 0 … 1,024.
    case frequency(Int32)
    /// A phase lies outside 0 … 65,535.
    case phase(Int32)
    /// A tick lies outside 0 … 2³¹ − 1.
    case tick(Int64)
}

/// Integer sine, cosine and harmonic sums in Q30, identical on every platform (no libm).
public enum HarmonicKernel {
    /// Phase units in one full turn: 65,536. Phases are taken modulo this value.
    public static let phaseUnits: Int64 = 65_536
    /// The Q30 unit, 2³⁰: sine and cosine of a phase lie in −``one`` … ``one``.
    public static let one: Int64 = 1 << 30
    /// The most harmonics one sum takes: 8.
    public static let maxCount: Int = 8
    /// The valid amplitudes, −2¹⁵ … 2¹⁵.
    public static let amplitudeRange: ClosedRange<Int32> = -32_768...32_768
    /// The valid frequencies, 0 … 1,024 phase units per tick.
    public static let frequencyRange: ClosedRange<Int32> = 0...1_024
    /// The valid phases, 0 … 65,535.
    public static let phaseRange: ClosedRange<Int32> = 0...65_535
    /// The valid ticks, 0 … 2³¹ − 1.
    public static let tickRange: ClosedRange<Int64> = 0...2_147_483_647
    /// The error of ``sinCos(phase:)`` against the true sine and cosine, in Q30 units: 2⁴ = 16 (2⁻²⁶ of full scale).
    public static let sinCosBound: Int64 = 1 << 4

    /// CORDIC iterations: 30.
    private static let iterations: Int = 30
    /// round(atan(2⁻ⁱ) · 2⁶² / (2π)) for i = 0 … 29; see the file header for how they were computed.
    private static let arctangents: [Int64] = [
        576_460_752_303_423_488, 340_304_653_033_718_298, 179_807_632_645_220_259, 91_273_161_881_380_487,
        45_813_697_873_323_707, 22_929_182_573_009_054, 11_467_389_120_678_282, 5_734_044_481_687_724,
        2_867_065_987_018_958, 1_433_538_461_969_102, 716_769_914_547_871, 358_385_042_719_534,
        179_192_532_040_472, 89_596_267_355_325, 44_798_133_844_548, 22_399_066_943_135,
        11_199_533_474_175, 5_599_766_737_413, 2_799_883_368_747, 1_399_941_684_379,
        699_970_842_190, 349_985_421_095, 174_992_710_548, 87_496_355_274,
        43_748_177_637, 21_874_088_818, 10_937_044_409, 5_468_522_205,
        2_734_261_102, 1_367_130_551,
    ]
    /// round(2⁶⁰ / ∏ᵢ₌₀²⁹ √(1 + 2⁻²ⁱ)): the start vector length that cancels the CORDIC gain, in Q60.
    private static let gainReciprocal: Int64 = 700_114_967_507_363_239

    /// The sine and cosine of `phase` / 65,536 of a turn, in Q30.
    ///
    /// Range: any `phase`; it is taken modulo ``phaseUnits`` (65,536 ≡ 0, −1 ≡ 65,535). Bound: each component lies
    /// within ``sinCosBound`` (16 Q30 units, 2⁻²⁶) of the true value and within −``one`` … ``one``; the quarter turns
    /// 0, 16,384, 32,768 and 49,152 are exact: (0, one), (one, 0), (0, −one), (−one, 0). Cost: O(1), 30 shift-add
    /// iterations in Int64, no allocation.
    public static func sinCos(phase: Int64) -> (sin: Int64, cos: Int64) {
        let reduced: Int64 = phase & (phaseUnits - 1)
        let quadrant: Int64 = reduced >> 14
        let remainder: Int64 = reduced & 16_383
        var s: Int64 = 0
        var c: Int64 = one
        if remainder != 0 {
            var x: Int64 = gainReciprocal
            var y: Int64 = 0
            var z: Int64 = remainder << 46
            for i in 0..<iterations {
                let dx: Int64 = y >> Int64(i)
                let dy: Int64 = x >> Int64(i)
                if z >= 0 {
                    x -= dx
                    y += dy
                    z -= arctangents[i]
                } else {
                    x += dx
                    y -= dy
                    z += arctangents[i]
                }
            }
            let half: Int64 = 1 << 29
            c = min(one, max(-one, (x + half) >> 30))
            s = min(one, max(-one, (y + half) >> 30))
        }
        switch quadrant {
        case 0: return (s, c)
        case 1: return (c, -s)
        case 2: return (-s, -c)
        default: return (-c, s)
        }
    }

    /// Σ amplitudeₖ · sin(2π · (frequencyₖ · tick + phaseₖ) / 65,536) in Q30 units of the amplitude.
    ///
    /// Range: 1 … 8 harmonics with ``amplitudeRange``, ``frequencyRange`` and ``phaseRange``; `tick` in ``tickRange``.
    /// The phase argument is computed as ((frequency · (tick mod 65,536) + phase) mod 65,536) in Int64, so it never
    /// overflows; the sum is at most 8 · 2¹⁵ · 2³⁰ = 2⁴⁸ in magnitude. Bound: within ``errorBound(_:)`` of the true
    /// real sum times 2³⁰. Refuses the first bad value in order count, then per harmonic amplitude, frequency, phase,
    /// then tick. Cost: O(count) CORDIC evaluations, no allocation.
    public static func sum(_ harmonics: [Harmonic], tick: Int64) throws(HarmonicError) -> Int64 {
        try validate(harmonics)
        guard tickRange.contains(tick) else { throw .tick(tick) }
        return unchecked(harmonics, tick: tick)
    }

    /// The bound of ``sum(_:tick:)`` against the real-valued sum, in Q30 units: count · max|amplitude| · 2⁴.
    ///
    /// Each term's error is |amplitude| times the sine's error, at most |amplitude| · ``sinCosBound``; that is
    /// 2⁻²⁶ of the Q30 scale per unit of amplitude. Range: any list (an empty list gives 0); at most
    /// 8 · 2¹⁵ · 2⁴ = 2²² for valid input. Exact integer; cost O(count).
    public static func errorBound(_ harmonics: [Harmonic]) -> Int64 {
        var largest: Int64 = 0
        for harmonic in harmonics {
            largest = max(largest, Int64(harmonic.amplitude.magnitude))
        }
        return Int64(harmonics.count) * largest * sinCosBound
    }

    /// Checks a harmonic list: count 1 … 8, then each harmonic's amplitude, frequency and phase in order.
    static func validate(_ harmonics: [Harmonic]) throws(HarmonicError) {
        guard (1...maxCount).contains(harmonics.count) else { throw .count(harmonics.count) }
        for harmonic in harmonics {
            guard amplitudeRange.contains(harmonic.amplitude) else { throw .amplitude(harmonic.amplitude) }
            guard frequencyRange.contains(harmonic.frequency) else { throw .frequency(harmonic.frequency) }
            guard phaseRange.contains(harmonic.phase) else { throw .phase(harmonic.phase) }
        }
    }

    /// The sum for already validated harmonics and a tick ≥ 0.
    static func unchecked(_ harmonics: [Harmonic], tick: Int64) -> Int64 {
        let tickPhase: Int64 = tick & (phaseUnits - 1)
        var total: Int64 = 0
        for harmonic in harmonics {
            let argument: Int64 = (Int64(harmonic.frequency) * tickPhase + Int64(harmonic.phase)) & (phaseUnits - 1)
            total += Int64(harmonic.amplitude) * sinCos(phase: argument).sin
        }
        return total
    }
}

/// One sample of a ``HarmonicPath``: the three harmonic sums at a tick, in Q30 units of the amplitude.
///
/// Each coordinate is within the axis's ``HarmonicKernel/errorBound(_:)`` of the real value and at most 2⁴⁸ in
/// magnitude. Cost: O(1).
public struct HarmonicSample: Sendable, Equatable {
    /// The tick, 0 … 2³¹ − 1.
    public let tick: Int64
    /// The x sum in Q30.
    public let x: Int64
    /// The y sum in Q30.
    public let y: Int64
    /// The z sum in Q30.
    public let z: Int64

    /// Creates a sample from its tick and coordinates (no checks). Cost: O(1).
    public init(tick: Int64, x: Int64, y: Int64, z: Int64) {
        self.tick = tick
        self.x = x
        self.y = y
        self.z = z
    }
}

/// A 3D path whose coordinates are harmonic sums sampled at integer ticks; identical bits on every platform.
public struct HarmonicPath: Sendable, Equatable {
    /// The harmonics of the x coordinate (1 … 8).
    public let x: [Harmonic]
    /// The harmonics of the y coordinate (1 … 8).
    public let y: [Harmonic]
    /// The harmonics of the z coordinate (1 … 8).
    public let z: [Harmonic]

    /// Creates a path; each axis must hold 1 … 8 harmonics with amplitude −32,768 … 32,768, frequency 0 … 1,024 and
    /// phase 0 … 65,535. Refuses the first bad value (axes in order x, y, z) with its ``HarmonicError``.
    /// Cost: O(total harmonics).
    public init(x: [Harmonic], y: [Harmonic], z: [Harmonic]) throws(HarmonicError) {
        try HarmonicKernel.validate(x)
        try HarmonicKernel.validate(y)
        try HarmonicKernel.validate(z)
        self.x = x
        self.y = y
        self.z = z
    }

    /// The samples at every tick of `ticks`, in tick order.
    ///
    /// Range: ticks within 0 … 2³¹ − 1 (an empty range gives no samples); refuses a negative lower bound with
    /// ``HarmonicError/tick(_:)`` of that bound and an upper bound above 2³¹ with the last tick. Bound: each
    /// coordinate within its axis's ``HarmonicKernel/errorBound(_:)``. Cost: O(ticks · total harmonics) CORDIC
    /// evaluations and one array of `ticks.count` samples.
    public func samples(ticks: Range<Int64>) throws(HarmonicError) -> [HarmonicSample] {
        try Self.validate(ticks)
        var result: [HarmonicSample] = []
        result.reserveCapacity(ticks.count)
        for tick in ticks {
            result.append(HarmonicSample(tick: tick, x: HarmonicKernel.unchecked(x, tick: tick),
                                         y: HarmonicKernel.unchecked(y, tick: tick),
                                         z: HarmonicKernel.unchecked(z, tick: tick)))
        }
        return result
    }

    /// The lower-case hex SHA-256 (``StableHash/sha256Hex(_:)``) of the samples at `ticks`: per sample in tick order
    /// the little-endian Int64 x, y, z (24 bytes each).
    ///
    /// Range and refusals as ``samples(ticks:)``. Exact (integer bytes). Cost: O(ticks · total harmonics) plus
    /// 24 bytes per tick hashed.
    public func hash(ticks: Range<Int64>) throws(HarmonicError) -> String {
        let all: [HarmonicSample] = try samples(ticks: ticks)
        var bytes: [UInt8] = []
        bytes.reserveCapacity(all.count * 24)
        for sample in all {
            Self.appendLittleEndian(sample.x, to: &bytes)
            Self.appendLittleEndian(sample.y, to: &bytes)
            Self.appendLittleEndian(sample.z, to: &bytes)
        }
        return StableHash.sha256Hex(bytes)
    }

    /// Refuses a tick range outside 0 … 2³¹ − 1.
    private static func validate(_ ticks: Range<Int64>) throws(HarmonicError) {
        guard ticks.lowerBound >= HarmonicKernel.tickRange.lowerBound else { throw .tick(ticks.lowerBound) }
        guard ticks.upperBound <= HarmonicKernel.tickRange.upperBound + 1 else { throw .tick(ticks.upperBound - 1) }
    }

    /// Appends the 8 little-endian bytes of `value`.
    private static func appendLittleEndian(_ value: Int64, to bytes: inout [UInt8]) {
        let bits: UInt64 = UInt64(bitPattern: value)
        for index in 0..<8 {
            bytes.append(UInt8(truncatingIfNeeded: bits >> UInt64(index * 8)))
        }
    }
}
