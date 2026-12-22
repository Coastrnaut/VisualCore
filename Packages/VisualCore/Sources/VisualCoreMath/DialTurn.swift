// DialTurn — feature R03-G13-01 T-R03G1301-005 (contract
// specs/r03-g13-01-domain-rules-normalized-action-cont/contracts/spectrum-garden-core.md, section
// "VisualCoreMath.DialTurn"). One step of an indexed dial: which control turns and in which direction (+1 or −1), the
// action every dial, lamp or ring game records, lifted here so no game declares its own turn value. Encodes as the
// JSON object {"control": …, "direction": …}; decoding refuses a direction other than ±1. Pure value, deterministic.

/// One step of an indexed dial: control `control` turned by `direction`, +1 or −1.
///
/// The control is any `Int` (the game refuses a control it lacks); the direction is always +1 or −1, both through
/// ``init(control:direction:)`` and through decoding. Encodes as {"control": …, "direction": …}. Cost: O(1).
public struct DialTurn: Sendable, Hashable, Codable {
    /// The index of the turned control (unchecked; a game defines its own range, for example a bed index).
    public let control: Int
    /// The direction of the turn: +1 (forward) or −1 (back); never any other value.
    public let direction: Int

    /// The turn of `control` by `direction`; nil unless `direction` is +1 or −1. `control` is not checked (the game
    /// refuses a control it lacks). Deterministic; cost O(1).
    public init?(control: Int, direction: Int) {
        guard direction == 1 || direction == -1 else { return nil }
        self.control = control
        self.direction = direction
    }

    /// The coding keys of the JSON object: `control` and `direction`.
    private enum CodingKeys: String, CodingKey {
        case control
        case direction
    }

    /// Decodes {"control": …, "direction": …}; throws `DecodingError.dataCorrupted` when the direction is not +1 or
    /// −1, and the decoder's own error when a key is missing or not an integer. Deterministic; cost O(1).
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let control: Int = try container.decode(Int.self, forKey: .control)
        let direction: Int = try container.decode(Int.self, forKey: .direction)
        guard direction == 1 || direction == -1 else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(
                    codingPath: container.codingPath + [CodingKeys.direction],
                    debugDescription: "DialTurn direction \(direction) is not +1 or -1"
                )
            )
        }
        self.control = control
        self.direction = direction
    }

    /// Encodes the turn as {"control": …, "direction": …}. Deterministic; cost O(1).
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(control, forKey: .control)
        try container.encode(direction, forKey: .direction)
    }
}
