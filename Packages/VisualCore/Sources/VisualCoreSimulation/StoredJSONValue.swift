// StoredJSONValue — feature R03-G03-03 (FR-R03G0303-012; constitution XIII; plan §Analysis amendments). The JSON value
// that puzzle curricula use to embed a level's own stored form inside a catalog entry and re-encode it byte for byte:
// null, booleans, integers, strings, arrays and objects; no floating-point numbers. Lifted from the identical private
// copies in Harmonic Helix and Ripple Clockwork, whose stored curricula stay byte-identical.
import Foundation

/// A JSON value made of null, booleans, integers, strings, arrays and objects, so a stored form produced by one
/// `JSONEncoder` can be embedded in another document and re-encoded unchanged with the same encoder settings.
///
/// Decoding tries null, then `Bool`, `Int`, `String`, array and object, and refuses anything else (a fractional or
/// out-of-range number) with `DecodingError.dataCorrupted`. Encoding writes the same kind back. Cost is linear in the
/// size of the value; the result is deterministic and depends only on the value and the encoder's settings.
public indirect enum StoredJSONValue: Codable, Sendable, Equatable {
    /// JSON `null`.
    case null
    /// JSON `true` or `false`.
    case bool(Bool)
    /// A JSON integer within `Int`'s range.
    case int(Int)
    /// A JSON string.
    case string(String)
    /// A JSON array, in order.
    case array([StoredJSONValue])
    /// A JSON object; key order on output follows the encoder (sorted keys for canonical forms).
    case object([String: StoredJSONValue])

    /// Decodes one value. Throws `DecodingError.dataCorrupted` for a value of no listed kind.
    public init(from decoder: any Decoder) throws {
        let container: any SingleValueDecodingContainer = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([StoredJSONValue].self) {
            self = .array(value)
        } else if let value = try? container.decode([String: StoredJSONValue].self) {
            self = .object(value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "not a stored JSON value")
        }
    }

    /// Encodes the value as its own kind.
    public func encode(to encoder: any Encoder) throws {
        var container: any SingleValueEncodingContainer = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .int(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }
}

extension StoredJSONValue {
    /// The value of `data`, JSON the caller produced itself and knows to hold only listed kinds (a level's own
    /// canonical form): the stored-entry conversion the six round-three curricula each wrote (R03-G06-03
    /// T-R03G0603-027). Deterministic. Cost: one JSON parse, O(size of `data`).
    /// Bytes that do not decode are a programming error and stop with `preconditionFailure`.
    public init(trustedJSON data: Data) {
        do {
            self = try JSONDecoder().decode(StoredJSONValue.self, from: data)
        } catch {
            preconditionFailure("a level's own JSON always reads back: \(error)")
        }
    }
}
