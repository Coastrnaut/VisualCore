// SessionTranscript.swift — feature R03-G02-09 T-R03G0209-004 (agent B): the pinned transcript of a scripted
// session, lifted from Harmonic Helix's HarmonicHelixSessionTests (R03-G01-09) so every round-three game shares it.
// Test-only (rule R5). The JSON shape and every comparison message are byte-equal to Helix's, so Helix behaves the
// same after adopting them. No clock, no random source, no file access.
import Foundation

/// One checkpoint of a session transcript: what the player has, sees and hears at a named point of the script.
public struct SessionCheckpoint: Codable, Equatable, Sendable {
    /// The status label and the interactive elements as VoiceOver reads them.
    public var accessibility: String
    /// The core's state digest, 64 hex digits.
    public var core: String
    /// The SHA-256 of the checkpoint frame's RGBA bytes, 64 hex digits.
    public var frame: String
    /// The checkpoint name.
    public var name: String

    /// A checkpoint named `name` with its core digest, frame digest and accessibility text. Cost: O(1).
    public init(name: String, core: String, frame: String, accessibility: String) {
        self.accessibility = accessibility
        self.core = core
        self.frame = frame
        self.name = name
    }
}

/// The session transcript fixture: `{"checkpoints": [{accessibility, core, frame, name}], "schema": 1}`, pretty,
/// sorted keys, slashes unescaped, one LF at the end. Deterministic encoding (sorted keys).
public struct SessionTranscript: Codable, Equatable, Sendable {
    /// The transcript schema: 1.
    public static let currentSchema: Int = 1

    /// The checkpoints in script order.
    public var checkpoints: [SessionCheckpoint]
    /// The schema of this transcript.
    public var schema: Int

    /// A transcript of `checkpoints` at `schema` (default 1). Cost: O(1).
    public init(checkpoints: [SessionCheckpoint], schema: Int = 1) {
        self.checkpoints = checkpoints
        self.schema = schema
    }

    /// The transcript in `data` (a fixture's bytes). Throws the decoder's error. Cost: O(n) in the data size.
    public static func decode(_ data: Data) throws -> SessionTranscript {
        try JSONDecoder().decode(SessionTranscript.self, from: data)
    }

    /// The fixture bytes: `[.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]` JSON (`"key" : value`, two-space
    /// indent) and one LF at the end, as Helix's `write` stores it. Cost: O(n) in the checkpoint count.
    public func encoded() throws -> Data {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        var data: Data = try encoder.encode(self)
        data.append(contentsOf: Array("\n".utf8))
        return data
    }

    /// The failing comparisons of `session` with `pinned`, as Helix's `compare` words them, in its order: the schema
    /// ("the pinned transcript has schema <s>, not 1"), the count ("the pinned transcript holds <n> checkpoints, not
    /// <names.count> (generate it with VC_WRITE_GOLDENS=1)"), then per session checkpoint "<name>: missing from the
    /// pinned transcript" or its name ("checkpoint <i>: pinned <p>, session <s>"), core ("<name>: core digest <g>,
    /// pinned <w>"), frame ("<name>: frame digest <g>, pinned <w>") and accessibility ("<name>: accessibility
    /// \"<g>\", pinned \"<w>\""). Empty when everything matches. Cost: O(c) in the checkpoint count.
    public static func differences(_ session: [SessionCheckpoint], pinned: SessionTranscript,
                                   names: [String]) -> [String] {
        var messages: [String] = []
        if pinned.schema != currentSchema {
            messages.append("the pinned transcript has schema \(pinned.schema), not \(currentSchema)")
        }
        if pinned.checkpoints.count != names.count {
            let countNote: String = "the pinned transcript holds \(pinned.checkpoints.count) checkpoints, not "
                + "\(names.count) (generate it with VC_WRITE_GOLDENS=1)"
            messages.append(countNote)
        }
        for index in 0..<session.count {
            let got: SessionCheckpoint = session[index]
            guard index < pinned.checkpoints.count else {
                messages.append("\(got.name): missing from the pinned transcript")
                continue
            }
            let want: SessionCheckpoint = pinned.checkpoints[index]
            if want.name != got.name {
                messages.append("checkpoint \(index + 1): pinned \(want.name), session \(got.name)")
            }
            if got.core != want.core {
                messages.append("\(got.name): core digest \(got.core), pinned \(want.core)")
            }
            if got.frame != want.frame {
                messages.append("\(got.name): frame digest \(got.frame), pinned \(want.frame)")
            }
            if got.accessibility != want.accessibility {
                messages.append("\(got.name): accessibility \"\(got.accessibility)\", pinned \"\(want.accessibility)\"")
            }
        }
        return messages
    }
}
