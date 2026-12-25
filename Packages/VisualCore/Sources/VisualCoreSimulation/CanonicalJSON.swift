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

// R03-G10-03 T-R03G1003-005 (US5; research D1; contracts/curriculum-lifts.md): the least key of a level's images,
// lifted from Polar Waveglass's `geometryKey` (and Gradient Locksmith's and Phase Prism's copies). The game builds its
// images (rotations, reflections, sorted items); the key is the smallest fingerprint.
extension CanonicalJSON {
    /// The smallest, by `String` `<`, of ``fingerprint(_:)`` over `images`; nil when `images` is empty.
    ///
    /// Range: any images. Deterministic and independent of the order of `images` (the minimum of a set of strings).
    /// Cost: one encoding and SHA-256 per image, O(total encoded size), plus one string comparison per image.
    /// - Parameter images: The encodable images of one value.
    /// - Returns: The least fingerprint (64 lowercase hex characters), or nil.
    public static func leastFingerprint<Value: Encodable>(_ images: [Value]) -> String? {
        var best: String? = nil
        for image in images {
            let text: String = fingerprint(image)
            if let current = best, current <= text { continue }
            best = text
        }
        return best
    }
}
