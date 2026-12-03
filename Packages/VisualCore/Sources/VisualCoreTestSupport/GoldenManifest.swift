// GoldenManifest.swift — feature R03-G02-09 T-R03G0209-004 (agent B): the golden-frame manifest and the shader source
// pins of a game's regression tests, lifted from Harmonic Helix's HarmonicHelixGoldenFrameTests (R03-G01-09) so every
// round-three game shares them. Test-only (rule R5). Every message and text is byte-equal to Helix's helpers, so Helix
// behaves the same after adopting them. No clock, no random source, no file access except `sourceURL`'s path math.
import Foundation
import VisualCoreMath

/// A golden manifest that cannot be used, with the reason as Harmonic Helix words it.
public enum GoldenManifestError: Error, Equatable, Sendable, CustomStringConvertible {
    /// The manifest is not JSON, not an object, of another schema or without a frames object.
    case unreadable(String)

    /// The reason alone, for "golden manifest: <reason>" issues. Cost: O(1).
    public var description: String {
        switch self {
        case .unreadable(let reason): return reason
        }
    }
}

/// The golden-frame manifest: `{"frames": {key: 64 lowercase hex}, "schema": 1}`, keys sorted, one LF at the end.
/// Pure functions on in-memory values; deterministic (sorted keys, frame order kept).
public enum GoldenManifest {
    /// The manifest's schema: 1.
    public static let schema: Int = 1

    /// Whether `text` is 64 lowercase hexadecimal digits. Cost: O(n) in the UTF-8 length.
    public static func isDigest(_ text: String) -> Bool {
        guard text.utf8.count == 64 else { return false }
        for byte in text.utf8 {
            let digit: Bool = byte >= 0x30 && byte <= 0x39
            let letter: Bool = byte >= 0x61 && byte <= 0x66
            if !digit && !letter { return false }
        }
        return true
    }

    /// The frames object of the manifest `data` as raw JSON values, or the reason it is unusable: "unreadable
    /// manifest: <error>" (not JSON), "not a JSON object", "schema <Optional(value)> is not 1" or "no frames object".
    /// Cost: O(n) in the data size.
    public static func parse(_ data: Data) -> Result<[String: Any], GoldenManifestError> {
        let object: Any
        do {
            object = try JSONSerialization.jsonObject(with: data)
        } catch {
            return .failure(.unreadable("unreadable manifest: \(error)"))
        }
        guard let root = object as? [String: Any] else { return .failure(.unreadable("not a JSON object")) }
        guard let found = root["schema"] as? Int, found == schema else {
            return .failure(.unreadable("schema \(String(describing: root["schema"])) is not \(schema)"))
        }
        guard let frames = root["frames"] as? [String: Any] else {
            return .failure(.unreadable("no frames object"))
        }
        return .success(frames)
    }

    /// The string values of a frames object by key; any other value is left out. Cost: O(k) in the key count.
    public static func pins(_ raw: [String: Any]) -> [String: String] {
        var pins: [String: String] = [:]
        for (key, value) in raw {
            if let text = value as? String { pins[key] = text }
        }
        return pins
    }

    /// The problems of a frames object against the wanted keys: "missing key <k>" (wanted keys sorted), then
    /// "extra key <k>", then "malformed key <k> (<Optional(value)>)" for a value that is not 64 lowercase hex
    /// (present keys sorted). Empty when the manifest is exactly right. Cost: O(k log k).
    public static func problems(_ raw: [String: Any], wanted: Set<String>) -> [String] {
        var problems: [String] = []
        for key in wanted.sorted() where raw[key] == nil {
            problems.append("missing key \(key)")
        }
        for key in raw.keys.sorted() where !wanted.contains(key) {
            problems.append("extra key \(key)")
        }
        for key in raw.keys.sorted() where wanted.contains(key) {
            let text: String? = raw[key] as? String
            if text == nil || !isDigest(text ?? "") {
                problems.append("malformed key \(key) (\(String(describing: raw[key])))")
            }
        }
        return problems
    }

    /// Each drawn frame whose digest differs from its pin ("<key> tier <t>: sha256 <d>, pinned <p>") or has no pin
    /// ("<key> tier <t>: no pin in the golden manifest"), in frame order; a frame not drawn is skipped.
    /// Cost: O(f) in the frame count.
    public static func mismatches(frames: [(key: String, tier: Int)], digests: [String: String],
                                  pins: [String: String]) -> [String] {
        var mismatches: [String] = []
        for frame in frames {
            let label: String = "\(frame.key) tier \(frame.tier)"
            guard let digest = digests[frame.key] else { continue }
            if let pin = pins[frame.key] {
                if digest != pin { mismatches.append("\(label): sha256 \(digest), pinned \(pin)") }
            } else {
                mismatches.append("\(label): no pin in the golden manifest")
            }
        }
        return mismatches
    }

    /// The manifest text of `digests`: two-space indented, `"key": "value"`, keys sorted, schema 1, one LF at the
    /// end (byte-equal to Helix's `manifestText`). Cost: O(k log k).
    public static func text(_ digests: [String: String]) -> String {
        var lines: [String] = []
        for key in digests.keys.sorted() {
            lines.append("    \"\(key)\": \"\(digests[key] ?? "")\"")
        }
        var text: String = "{\n  \"frames\": {\n"
        text += lines.joined(separator: ",\n")
        text += "\n  },\n  \"schema\": \(schema)\n}\n"
        return text
    }

    /// The source path of a fixture next to a test file: <directory of `testFile`>/<folder>/<name>.json. Pass
    /// `#filePath` as `testFile` for the write switch. Path math only; nothing is read. Cost: O(path length).
    public static func sourceURL(testFile: String, folder: String, name: String) -> URL {
        URL(fileURLWithPath: testFile).deletingLastPathComponent()
            .appendingPathComponent(folder, isDirectory: true)
            .appendingPathComponent(name + ".json")
    }
}

/// The SHA-256 pins of a game's shader sources (the UTF-8 bytes of each source, includes resolved). A pin "RECORD"
/// means not pinned yet: it is skipped by `mismatches` and listed by `unrecorded`. Pure and deterministic.
public enum ShaderSourcePins {
    /// The placeholder pin of a source whose digest is still to be recorded.
    public static let record: String = "RECORD"

    /// The SHA-256 of the UTF-8 bytes of `text`, 64 lowercase hex digits (`StableHash.sha256Hex`).
    /// Cost: O(n) in the UTF-8 length.
    public static func digest(_ text: String) -> String {
        StableHash.sha256Hex([UInt8](text.utf8))
    }

    /// Each source whose digest differs from its pin, "shader <name>: sha256 <d>, pinned <p>", in source order; a
    /// missing or "RECORD" pin is skipped. Cost: O(total source length).
    public static func mismatches(_ sources: [(name: String, text: String)], pins: [String: String]) -> [String] {
        var mismatches: [String] = []
        for source in sources {
            let digest: String = Self.digest(source.text)
            let pin: String = pins[source.name] ?? record
            if pin != record && digest != pin {
                mismatches.append("shader \(source.name): sha256 \(digest), pinned \(pin)")
            }
        }
        return mismatches
    }

    /// The sources whose pin is missing or "RECORD", with the digest to record, in source order (Helix prints
    /// `PROBE shader-digest <name> <hex>` and records "shader <name> not pinned yet; record this value: <hex>").
    /// Cost: O(total source length).
    public static func unrecorded(_ sources: [(name: String, text: String)],
                                  pins: [String: String]) -> [(name: String, digest: String)] {
        var result: [(name: String, digest: String)] = []
        for source in sources where (pins[source.name] ?? record) == record {
            result.append((source.name, Self.digest(source.text)))
        }
        return result
    }
}
