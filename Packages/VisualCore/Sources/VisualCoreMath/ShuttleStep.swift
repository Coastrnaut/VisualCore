// ShuttleStep — feature R03-G19-01 T-R03G1901-004 (FR-R03G1901-004; research S1, contract
// specs/r03-g19-01-domain-rules-normalized-action-cont/contracts/pendulum-timeglass-core.md §VisualCoreMath). An
// integer body that shuttles one step at a time between −amplitude and +amplitude and reverses exactly at the ends:
// the exact triangle wave of period 4 × amplitude that Pendulum Timeglass steps its bobs with and Time-Lock Labyrinth
// (R03-G20) would copy (owner reuse ruling 2026-12-03). Game-free; exact integer arithmetic only; standard library
// only (no Foundation).

/// A body that shuttles one step at a time between −``amplitude`` and +``amplitude`` (an exact triangle wave).
///
/// Invariants, kept by ``init(amplitude:offset:direction:)``, by decoding and by ``stepped()``: ``amplitude`` ≥ 1,
/// −amplitude ≤ ``offset`` ≤ +amplitude, ``direction`` is +1 or −1, and at an end (offset ±amplitude) the direction
/// points inward. Repeated ``stepped()`` traces a triangle wave of period 4 × amplitude. Encodes as
/// {"amplitude": …, "direction": …, "offset": …}. Value type; exact and deterministic.
public struct ShuttleStep: Sendable, Hashable, Codable {
    /// The largest distance from the centre, ≥ 1.
    public let amplitude: Int
    /// The signed distance from the centre, in −``amplitude`` … +``amplitude``.
    public let offset: Int
    /// The direction of the next step, +1 or −1; at an end it points inward.
    public let direction: Int

    /// A shuttle at `offset` moving in `direction`; nil unless `amplitude` ≥ 1, |`offset`| ≤ `amplitude`,
    /// `direction` is +1 or −1 and, at offset ±amplitude, the direction points inward (−1 at +amplitude, +1 at
    /// −amplitude).
    ///
    /// Range: any `Int` arguments; nothing traps (|offset| is checked by comparison, never by `abs`, so `Int.min` is
    /// refused rather than overflowing). Exact and deterministic; cost O(1).
    public init?(amplitude: Int, offset: Int, direction: Int) {
        guard amplitude >= 1, offset >= -amplitude, offset <= amplitude else { return nil }
        guard direction == 1 || direction == -1 else { return nil }
        if offset == amplitude && direction == 1 { return nil }
        if offset == -amplitude && direction == -1 { return nil }
        self.amplitude = amplitude
        self.offset = offset
        self.direction = direction
    }

    /// One step: the offset becomes offset + direction; when the new offset is an end (±amplitude), the direction
    /// reverses, so the next step moves inward again.
    ///
    /// Range: total. The invariants (|offset| ≤ amplitude, inward at an end) keep offset + direction inside
    /// −amplitude … +amplitude, so the sum never overflows, even for amplitude `Int.max`. The result satisfies the
    /// same invariants; 4 × amplitude steps return to the starting value. Exact and deterministic; cost O(1).
    public func stepped() -> ShuttleStep {
        let next: Int = offset + direction
        let atEnd: Bool = next == amplitude || next == -amplitude
        let turned: Int = atEnd ? -direction : direction
        return ShuttleStep(uncheckedAmplitude: amplitude, offset: next, direction: turned)
    }

    /// Stores already valid fields (used by ``stepped()``, which keeps the invariants).
    private init(uncheckedAmplitude amplitude: Int, offset: Int, direction: Int) {
        self.amplitude = amplitude
        self.offset = offset
        self.direction = direction
    }

    private enum CodingKeys: String, CodingKey {
        case amplitude, offset, direction
    }

    /// Decodes {"amplitude": …, "offset": …, "direction": …}; throws `DecodingError.dataCorrupted` for values that
    /// ``init(amplitude:offset:direction:)`` refuses, and the decoder's own error when a key is missing or not an
    /// integer. Deterministic; cost O(1).
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let amplitude: Int = try container.decode(Int.self, forKey: .amplitude)
        let offset: Int = try container.decode(Int.self, forKey: .offset)
        let direction: Int = try container.decode(Int.self, forKey: .direction)
        guard let shuttle = ShuttleStep(amplitude: amplitude, offset: offset, direction: direction) else {
            throw DecodingError.dataCorruptedError(
                forKey: .offset, in: container,
                debugDescription: "amplitude \(amplitude), offset \(offset), direction \(direction) is no shuttle")
        }
        self = shuttle
    }

    /// Encodes the three integers under the keys "amplitude", "offset" and "direction". Deterministic; cost O(1).
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(amplitude, forKey: .amplitude)
        try container.encode(offset, forKey: .offset)
        try container.encode(direction, forKey: .direction)
    }
}
