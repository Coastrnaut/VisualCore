// QuarterTurnOptics — feature R03-G08-01 T-R03G0801-004 (FR-R03G0801-004, FR-R03G0801-006; contract
// specs/r03-g08-01-domain-rules-normalized-action-cont/contracts/phase-prism-core.md). Exact light propagation through
// a crystal of quarter-turn couplers: amplitudes are Gaussian integers on a doubled scale, so layer k carries
// amplitudes over 2^k and intensities over 4^k with no rounding anywhere. A coupler of phase p (q = i^p) joins lanes
// l and l + 1 with the unitary a' = ((1 + q)a + (1 − q)b) / 2, b' = ((1 − q)a + (1 + q)b) / 2; the kernel applies
// twice that matrix, and doubles every lane outside a coupler, so the common denominator stays a power of two.
// Game-free and pure; integers only, no floating point; Foundation is not needed.

/// A Gaussian integer re + im·i: an exact complex amplitude on an integer lattice.
///
/// Range: any `re` and `im` whose results fit an `Int` (overflow traps, as integer arithmetic does). Every member is
/// pure, deterministic and allocation-free; cost O(1). Coded as `{"im":…,"re":…}` by the synthesized `Codable`.
public struct GaussianInt: Hashable, Sendable, Codable {
    /// The real part.
    public var re: Int
    /// The imaginary part.
    public var im: Int

    /// The Gaussian integer `re` + `im`·i.
    ///
    /// Range: any two `Int`s. Exact and deterministic; cost O(1).
    public init(_ re: Int, _ im: Int) {
        self.re = re
        self.im = im
    }

    /// 0 + 0i, the additive identity.
    public static let zero: GaussianInt = GaussianInt(0, 0)

    /// 1 + 0i, the multiplicative identity.
    public static let one: GaussianInt = GaussianInt(1, 0)

    /// The exact sum (re₁ + re₂) + (im₁ + im₂)i.
    ///
    /// Range: parts whose sums fit an `Int`. Deterministic; cost O(1).
    public static func + (lhs: GaussianInt, rhs: GaussianInt) -> GaussianInt {
        GaussianInt(lhs.re + rhs.re, lhs.im + rhs.im)
    }

    /// The exact difference (re₁ − re₂) + (im₁ − im₂)i.
    ///
    /// Range: parts whose differences fit an `Int`. Deterministic; cost O(1).
    public static func - (lhs: GaussianInt, rhs: GaussianInt) -> GaussianInt {
        GaussianInt(lhs.re - rhs.re, lhs.im - rhs.im)
    }

    /// The exact product (re₁re₂ − im₁im₂) + (re₁im₂ + im₁re₂)i.
    ///
    /// Range: parts whose products and sums fit an `Int`. Deterministic; cost O(1).
    public static func * (lhs: GaussianInt, rhs: GaussianInt) -> GaussianInt {
        GaussianInt(lhs.re * rhs.re - lhs.im * rhs.im, lhs.re * rhs.im + lhs.im * rhs.re)
    }

    /// This value multiplied by i^`power`: a rotation by a whole number of quarter turns.
    ///
    /// `power` may be any `Int`; it is reduced modulo 4 with a non-negative remainder, so −1 means i³ and 5 means i.
    /// Range: any value whose negated parts fit an `Int`. Exact and deterministic; cost O(1).
    public func timesI(power: Int) -> GaussianInt {
        switch QuarterTurnOptics.reducedPhase(power) {
        case 0: return self
        case 1: return GaussianInt(-im, re)
        case 2: return GaussianInt(-re, -im)
        default: return GaussianInt(im, -re)
        }
    }

    /// The squared magnitude re·re + im·im (the intensity of this amplitude).
    ///
    /// Range: non-negative whenever the squares and their sum fit an `Int`. Exact and deterministic; cost O(1).
    public var normSquared: Int { re * re + im * im }
}

/// One quarter-turn coupler of a crystal layer: it joins lane `lane` and lane `lane` + 1 with phase `phase`.
///
/// The phase is stored reduced modulo 4 with a non-negative remainder (0 … 3); any `Int` is accepted. The lane is
/// stored as given and is checked by ``QuarterTurnOptics/propagate(lanes:source:layers:)``. Pure value; cost O(1).
public struct Coupling: Hashable, Sendable {
    /// The lower of the two joined lanes (the other is `lane` + 1).
    public let lane: Int
    /// The coupler phase p in 0 … 3; the coupler applies q = i^p.
    public let phase: Int

    /// A coupler joining `lane` and `lane` + 1 with phase `phase` reduced modulo 4 (non-negative remainder).
    ///
    /// Range: any `lane` (validated on propagation) and any `phase`. Deterministic; cost O(1).
    public init(lane: Int, phase: Int) {
        self.lane = lane
        self.phase = QuarterTurnOptics.reducedPhase(phase)
    }
}

/// The exact intensities of every lane after every layer of one propagation: layer k's intensities are the
/// `numerators` of row k − 1 over the common denominator 4^k, and each row sums to 4^k.
///
/// Every member is pure and deterministic; the accessors cost O(1) and never trap.
public struct OpticsReadout: Hashable, Sendable {
    /// The number of lanes, 1 … ``QuarterTurnOptics/maxLanes``.
    public let lanes: Int
    /// The number of layers, 0 … ``QuarterTurnOptics/maxLayers``.
    public let layers: Int
    /// `numerators[layer − 1][lane]` for layer 1 … `layers` and lane 0 … `lanes` − 1: each entry is the squared
    /// magnitude of the doubled-scale amplitude, in 0 … 4^layer.
    public let numerators: [[Int]]

    /// The readout of `lanes` lanes and `numerators.count` layers (internal: built only by propagation and tests).
    init(lanes: Int, numerators: [[Int]]) {
        self.lanes = lanes
        self.layers = numerators.count
        self.numerators = numerators
    }

    /// The intensity numerator of `lane` after `layer`, over ``denominator(layer:)``.
    ///
    /// Range: any `layer` and `lane`; 0 outside layer 1 … `layers` or lane 0 … `lanes` − 1 (layer 0, the source, is
    /// outside and also gives 0). Never traps. Deterministic; cost O(1).
    public func numerator(layer: Int, lane: Int) -> Int {
        guard layer >= 1, layer <= numerators.count else { return 0 }
        let row: [Int] = numerators[layer - 1]
        guard lane >= 0, lane < row.count else { return 0 }
        return row[lane]
    }

    /// The common denominator 4^`layer` of layer `layer` (1 for layer 0).
    ///
    /// Range: any `layer`; a layer below 0 gives 1 and a layer above ``QuarterTurnOptics/maxLayers`` is clamped to it,
    /// so the result lies in 1 … 4^16 and never overflows. Deterministic; cost O(1).
    public func denominator(layer: Int) -> Int {
        let clamped: Int = min(max(layer, 0), QuarterTurnOptics.maxLayers)
        return 1 << (2 * clamped)
    }

    /// Whether all the light of layer `layer` sits in `lane`: numerator equals denominator.
    ///
    /// Range: any `layer` and `lane`; false outside the readout. Deterministic; cost O(1).
    public func isFull(layer: Int, lane: Int) -> Bool {
        numerator(layer: layer, lane: lane) == denominator(layer: layer)
    }

    /// Whether `lane` carries no light after layer `layer`: numerator 0.
    ///
    /// Range: any `layer` and `lane`; true outside the readout (its numerator is 0). Deterministic; cost O(1).
    public func isDark(layer: Int, lane: Int) -> Bool {
        numerator(layer: layer, lane: lane) == 0
    }
}

/// Exact propagation of light through layered quarter-turn couplers on a doubled Gaussian-integer scale.
///
/// Every member is pure and deterministic (same inputs, same output, on every platform); integers only.
public enum QuarterTurnOptics {
    /// The largest number of lanes ``propagate(lanes:source:layers:)`` accepts.
    public static let maxLanes: Int = 64

    /// The largest number of layers ``propagate(lanes:source:layers:)`` accepts; 4^16 = 2^32 keeps every numerator
    /// and denominator well inside an `Int`.
    public static let maxLayers: Int = 16

    /// `phase` reduced modulo 4 with a non-negative remainder (0 … 3), for any `Int`.
    static func reducedPhase(_ phase: Int) -> Int {
        let remainder: Int = phase % 4
        return remainder < 0 ? remainder + 4 : remainder
    }

    /// Twice the unitary quarter-turn coupler: with q = i^`phase`, returns ((1 + q)a + (1 − q)b, (1 − q)a + (1 + q)b),
    /// which is 2a' and 2b' for a' = ((1 + q)a + (1 − q)b) / 2, b' = ((1 − q)a + (1 + q)b) / 2.
    ///
    /// Phase 0 gives (2a, 2b), phase 2 gives (2b, 2a); for every phase |2a'|² + |2b'|² = 4(|a|² + |b|²).
    /// Range: any `phase` (reduced modulo 4, non-negative remainder); parts whose results fit an `Int`. Exact, no
    /// division; deterministic; cost O(1).
    public static func couple(_ a: GaussianInt, _ b: GaussianInt, phase: Int) -> (GaussianInt, GaussianInt) {
        let q: GaussianInt = GaussianInt.one.timesI(power: phase)
        let plus: GaussianInt = GaussianInt.one + q
        let minus: GaussianInt = GaussianInt.one - q
        return (plus * a + minus * b, minus * a + plus * b)
    }

    /// The intensities of every lane after every layer of a crystal of `lanes` lanes.
    ///
    /// `layers[k]` lists the couplers of layer k + 1. Layer 0 has amplitude 1 at `source` and 0 elsewhere. Each layer
    /// doubles every lane in no coupler and applies ``couple(_:_:phase:)`` to each coupled pair, so layer k's
    /// amplitudes are over 2^k and the readout's numerators are their squared magnitudes over 4^k; each row sums to
    /// 4^k. The order of couplers inside a layer does not matter.
    ///
    /// Nil when `lanes` is outside 1 … ``maxLanes``, `layers.count` exceeds ``maxLayers``, `source` is outside
    /// 0 ..< `lanes`, a coupler's lane is below 0 or its lane + 1 is not below `lanes`, or two couplers of one layer
    /// share a lane. An empty `layers` gives a readout of 0 layers.
    ///
    /// Cost: O(layers · lanes) time and memory. Exact and deterministic.
    public static func propagate(lanes: Int, source: Int, layers: [[Coupling]]) -> OpticsReadout? {
        guard lanes >= 1, lanes <= maxLanes, layers.count <= maxLayers else { return nil }
        guard source >= 0, source < lanes else { return nil }
        for layer in layers {
            var used: [Bool] = Array(repeating: false, count: lanes)
            for coupling in layer {
                guard coupling.lane >= 0, coupling.lane + 1 < lanes else { return nil }
                guard !used[coupling.lane], !used[coupling.lane + 1] else { return nil }
                used[coupling.lane] = true
                used[coupling.lane + 1] = true
            }
        }
        var amplitudes: [GaussianInt] = Array(repeating: GaussianInt.zero, count: lanes)
        amplitudes[source] = GaussianInt.one
        var rows: [[Int]] = []
        rows.reserveCapacity(layers.count)
        for layer in layers {
            var next: [GaussianInt] = []
            next.reserveCapacity(lanes)
            for amplitude in amplitudes {
                next.append(GaussianInt(2 * amplitude.re, 2 * amplitude.im))
            }
            for coupling in layer {
                let pair: (GaussianInt, GaussianInt) = couple(amplitudes[coupling.lane], amplitudes[coupling.lane + 1],
                                                              phase: coupling.phase)
                next[coupling.lane] = pair.0
                next[coupling.lane + 1] = pair.1
            }
            amplitudes = next
            var row: [Int] = []
            row.reserveCapacity(lanes)
            for amplitude in amplitudes {
                row.append(amplitude.normSquared)
            }
            rows.append(row)
        }
        return OpticsReadout(lanes: lanes, numerators: rows)
    }
}
