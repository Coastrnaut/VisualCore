// CurriculumText — feature R03-G04-03 T-R03G0403-004 (FR-R03G0403-012; clarification 5; research D1). The game-free
// text helpers of a stored procedural curriculum, lifted from Harmonic Helix, Ripple Clockwork and Prism Symphony:
// the id slug rule, the 16-digit hex seed text and its parsing, decimal lists joined by "," and the catalog digest
// over "<id>\n" followed by one "\n"-terminated line per level. Each helper reproduces the earlier games' private
// helper byte for byte, so their stored curricula and pinned digests stay unchanged when they forward here.
// Feature R03-G05-03 T-R03G0503-004 (clarification 5; research D1) adds the level id, the range containment test and
// the bundled resource read that Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Harmonic Helix each copied.
import Foundation
import VisualCoreMath

/// Text helpers shared by stored procedural curricula: slug ids, hex seeds, joined lists and the catalog digest.
///
/// Every helper is a pure function of its arguments: deterministic on every platform, no state, no allocation beyond
/// its result.
public enum CurriculumText {
    /// Whether `id` is 1 … `maxLength` Unicode scalars, each in [a-z0-9-] (ASCII lowercase letters, digits and the
    /// hyphen). A `maxLength` below 1 refuses every id. Deterministic. Cost: O(length of `id`).
    public static func isSlug(_ id: String, maxLength: Int) -> Bool {
        let scalars: String.UnicodeScalarView = id.unicodeScalars
        guard scalars.count >= 1, scalars.count <= maxLength else { return false }
        for scalar in scalars {
            let v: UInt32 = scalar.value
            let lower: Bool = v >= 0x61 && v <= 0x7A
            let digit: Bool = v >= 0x30 && v <= 0x39
            guard lower || digit || v == 0x2D else { return false }
        }
        return true
    }

    /// The integer of `part` when it is a canonical decimal: ASCII digits only, no sign, no leading zero (except "0"
    /// itself) and within `Int`; nil otherwise. Lifted at R03-G04-08 from Prism Symphony's status parser so Harmonic
    /// Archipelago's parser forwards here instead of copying it. Deterministic. Cost: O(length of `part`).
    public static func canonicalInteger(_ part: Substring) -> Int? {
        guard !part.isEmpty else { return nil }
        for byte in part.utf8 where byte < 0x30 || byte > 0x39 {
            return nil
        }
        if part.utf8.count > 1 && part.first == "0" { return nil }
        return Int(part)
    }

    /// `value` as exactly 16 lowercase hex digits, with leading zeros (any `UInt64`; "0000000000000000" …
    /// "ffffffffffffffff"). Deterministic. Cost: O(1).
    public static func seedHex(_ value: UInt64) -> String {
        let digits: String = String(value, radix: 16)
        return String(repeating: "0", count: 16 - digits.count) + digits
    }

    /// The seed of a 16-character hex text: nil unless `text.utf8.count == 16` and `UInt64(text, radix: 16)` reads it,
    /// exactly the earlier games' rule (so uppercase digits and a leading "+" are read as `UInt64` reads them).
    /// Callers that require the canonical form also compare ``seedHex(_:)`` of the result with `text`.
    /// Deterministic. Cost: O(1).
    public static func seed(hex text: String) -> UInt64? {
        guard text.utf8.count == 16, let value = UInt64(text, radix: 16) else { return nil }
        return value
    }

    /// `values` in decimal (negative values with "-") joined by ","; "" for none. Deterministic.
    /// Cost: O(n) in the number of values.
    public static func joined(_ values: [Int]) -> String {
        var text: String = ""
        for index in 0..<values.count {
            if index > 0 { text += "," }
            text += String(values[index])
        }
        return text
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`, 64 characters) of the UTF-8 of "<id>\n" followed by each
    /// line of `lines` in order and "\n". Lines are used as given (a line holding "\n" is not escaped).
    /// Deterministic on every platform. Cost: O(total length of `id` and `lines`).
    public static func catalogDigest(id: String, lines: [String]) -> String {
        var text: String = id + "\n"
        for line in lines {
            text += line + "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// ``catalogDigest(id:lines:)`` of `line` applied to each of `entries` in order: the catalog digest of the
    /// curriculum games (R03-G06-03 T-R03G0603-024), whose digest property built exactly this line list by hand.
    /// Deterministic when `line` is. Cost: O(entries) calls of `line` plus the hash of the joined text.
    public static func catalogDigest<Entry>(id: String, entries: [Entry], line: (Entry) -> String) -> String {
        var lines: [String] = []
        lines.reserveCapacity(entries.count)
        for entry in entries { lines.append(line(entry)) }
        return catalogDigest(id: id, lines: lines)
    }

    /// "<prefix>-" followed by `index` + 1 in decimal, left-padded with "0" to at least 3 digits: index 0 gives
    /// "<prefix>-001", index 99 "<prefix>-100" and index 999 "<prefix>-1000". Exactly the earlier games' `levelID`
    /// (and `String(format: "<prefix>-%03d", index + 1)` for index 0 … 998). Meant for index ≥ 0 (a negative index
    /// is padded as text, as the earlier helpers did, and is never a stored id). Deterministic.
    /// Cost: O(1) (O(length of `prefix`) for the concatenation).
    public static func levelID(prefix: String, index: Int) -> String {
        let number: String = String(index + 1)
        let padding: String = String(repeating: "0", count: max(0, 3 - number.count))
        return prefix + "-" + padding + number
    }

    /// Whether `range` lies inside `bounds`: `range.lowerBound >= bounds.lowerBound` and
    /// `range.upperBound <= bounds.upperBound` (equal ranges are inside). Any closed ranges. Deterministic. Cost: O(1).
    public static func isWithin(_ range: ClosedRange<Int>, _ bounds: ClosedRange<Int>) -> Bool {
        range.lowerBound >= bounds.lowerBound && range.upperBound <= bounds.upperBound
    }

    /// The bytes of "<name>.json" in `bundle` (`url(forResource: name, withExtension: "json")`, then
    /// `Data(contentsOf:)`), or nil when the resource is missing or cannot be read (for example a directory of that
    /// name). Reads the file once; no caching. Deterministic for unchanged bundle contents.
    /// Cost: O(file size) plus the bundle lookup.
    public static func resourceData(bundle: Bundle, name: String) -> Data? {
        guard let url = bundle.url(forResource: name, withExtension: "json") else { return nil }
        return try? Data(contentsOf: url)
    }
}
