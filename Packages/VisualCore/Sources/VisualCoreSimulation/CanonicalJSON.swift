// CanonicalJSON — feature R03-G06-01 T-R03G0601-024 (convergence round 1; plan: maximal reuse). The canonical stored
// form that Color Alchemy Spires, Harmonic Archipelago, Harmonic Helix, Prism Symphony, Ripple Clockwork and Gradient
// Locksmith each wrote with a private encoder: `JSONEncoder` with `.sortedKeys` only (no whitespace, slashes escaped as
// Foundation does), followed by one LF. A game that forwards here keeps its stored bytes and pinned digests unchanged.
// Convergence round 2 (T-R03G0601-026) adds the state digest the six games' plays copied: the SHA-256 hex of the
// encoding with sorted keys and unescaped slashes, no LF.
import Foundation
import VisualCoreMath

/// The canonical stored form of a `Codable` value: sorted keys, no whitespace, one trailing LF.
///
/// Deterministic for values made of integers, booleans, ASCII strings, arrays and keyed containers, which is what the
/// games store. Stateless.
public enum CanonicalJSON {
    /// A fresh encoder with `outputFormatting` exactly `[.sortedKeys]`. Cost: O(1).
    public static var encoder: JSONEncoder {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    /// `value` encoded by ``encoder`` followed by one LF (0x0A). Cost: O(size of the encoding).
    /// - Throws: the `EncodingError` of `JSONEncoder` (for example a non-finite floating-point value).
    public static func data<Value: Encodable>(_ value: Value) throws -> Data {
        var data: Data = try encoder.encode(value)
        data.append(0x0A)
        return data
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`, 64 characters) of `value` encoded by a `JSONEncoder` with
    /// `outputFormatting` exactly `[.sortedKeys, .withoutEscapingSlashes]` and no trailing LF; if encoding fails, the
    /// digest of no bytes. This is the state fingerprint of the round-three plays. Deterministic. Cost: O(size).
    public static func fingerprint<Value: Encodable>(_ value: Value) -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let data: Data = (try? encoder.encode(value)) ?? Data()
        return StableHash.sha256Hex(Array(data))
    }
}
