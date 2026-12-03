// StrictJSON.swift — strict readers and canonical bytes for saves written as plain JSON objects (feature R03-G02-08;
// research D2, D5; clarification 2; contract specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/
// persistence.md). Lifted from Harmonic Helix's save (R03-G01-08) so that every puzzle save shares one reader: the raw
// size is checked before any parsing, an integer is never a boolean or a fraction, a boolean is never a number, an
// object has exactly its keys, and the canonical bytes are `JSONSerialization` with sorted keys, unescaped slashes and
// no whitespace.
//
// `[String: Any]` is not `Sendable`, so nothing here is stored: every member is a plain function.
import Foundation

/// Why ``StrictJSON/parseObject(_:maxBytes:)`` refused its bytes.
///
/// Cost: O(1). Deterministic.
public enum StrictJSONFailure: Error, Sendable, Equatable {
    /// More raw bytes than the caller's limit (checked before parsing).
    case tooLarge
    /// Not valid JSON, or valid JSON whose top level is not an object.
    case notObject
}

/// Strict readers of `JSONSerialization` values and the canonical serialisation of plain JSON objects.
///
/// Cost: as noted per member. Deterministic: no clock, no random source, no file.
public enum StrictJSON {
    /// The top-level JSON object of `data`.
    ///
    /// More than `maxBytes` raw bytes is ``StrictJSONFailure/tooLarge`` before any parsing; bytes that are not JSON or
    /// whose top level is not an object are ``StrictJSONFailure/notObject``.
    ///
    /// Cost: O(1) for a refused size, else O(data size). Deterministic.
    public static func parseObject(_ data: Data, maxBytes: Int) -> Result<[String: Any], StrictJSONFailure> {
        guard data.count <= maxBytes else { return .failure(.tooLarge) }
        guard let object = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String: Any] else {
            return .failure(.notObject)
        }
        return .success(object)
    }

    /// A JSON integer (not a boolean, not a fraction), or nil.
    ///
    /// `JSONSerialization` gives numbers and booleans as `NSNumber`; the number's Objective-C type tells them apart:
    /// "c" and "B" are booleans, "d" and "f" are fractions (even when whole, such as `1.0`), anything else is an
    /// integer. A string is never a number.
    ///
    /// Cost: O(1). Deterministic.
    public static func integer(_ value: Any?) -> Int? {
        guard let value, let number = value as? NSNumber, !(value is String) else { return nil }
        let type: String = String(cString: number.objCType)
        guard type != "c", type != "B", type != "d", type != "f" else { return nil }
        return number.intValue
    }

    /// A JSON boolean (not a number), or nil: an `NSNumber` whose Objective-C type is "c" or "B".
    ///
    /// Cost: O(1). Deterministic.
    public static func boolean(_ value: Any?) -> Bool? {
        guard let value, let number = value as? NSNumber, !(value is String) else { return nil }
        let type: String = String(cString: number.objCType)
        guard type == "c" || type == "B" else { return nil }
        return number.boolValue
    }

    /// `value` as a JSON object whose keys are exactly `keys` (none missing, none extra), or nil.
    ///
    /// Cost: O(key count). Deterministic.
    public static func object(_ value: Any?, keys: Set<String>) -> [String: Any]? {
        guard let object = value as? [String: Any], Set(object.keys) == keys else { return nil }
        return object
    }

    /// The canonical bytes of `object`: `JSONSerialization` with sorted keys, unescaped slashes and no whitespace;
    /// empty data for a value that is not a valid JSON object (never the case for objects built from plain
    /// dictionaries, arrays, strings, integers and booleans).
    ///
    /// Cost: O(object size). Deterministic and identical on every platform.
    public static func canonical(_ object: Any) -> Data {
        guard JSONSerialization.isValidJSONObject(object) else { return Data() }
        return (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes]))
            ?? Data()
    }
}
