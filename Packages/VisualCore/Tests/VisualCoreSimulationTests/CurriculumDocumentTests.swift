// CurriculumDocumentTests — feature R03-G06-03 T-R03G0603-003 (FR-R03G0603-012; clarification 5; research D1). The
// shared stored-catalog envelope encodes to exactly the earlier games' bytes (sorted keys, then one LF), round-trips
// every field and the seed value, and refuses unreadable bytes, another schema, a missing field and a seed text that
// is not 16 canonical lowercase hex digits, in the earlier games' order. Test data uses explicit types and plain
// loops (CI type-check rule).
import Foundation
import Testing
import VisualCoreSimulation

/// A small stored entry for the envelope tests.
private struct DocumentTestEntry: Codable, Sendable, Equatable {
    let level: Int
    let name: String
}

/// The sorted-keys, no-whitespace encoder every curriculum game uses.
private func sortedEncoder() -> JSONEncoder {
    let encoder: JSONEncoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    return encoder
}

/// The document of `result`, or nil on a refusal.
private func document(
    _ result: Result<CurriculumDocument<DocumentTestEntry>, CurriculumDocumentError>
) -> CurriculumDocument<DocumentTestEntry>? {
    switch result {
    case .success(let value): return value
    case .failure: return nil
    }
}

/// The refusal of `result`, or nil on success.
private func refusal(
    _ result: Result<CurriculumDocument<DocumentTestEntry>, CurriculumDocumentError>
) -> CurriculumDocumentError? {
    switch result {
    case .success: return nil
    case .failure(let error): return error
    }
}

/// Decodes `text` as UTF-8 with expected schema 1.
private func decode(_ text: String) -> Result<CurriculumDocument<DocumentTestEntry>, CurriculumDocumentError> {
    CurriculumDocument<DocumentTestEntry>.decoded(Data(text.utf8), schema: 1)
}

@Suite("CurriculumDocument")
struct CurriculumDocumentTests {
    @Test("encoded writes sorted keys and one LF, byte for byte")
    func encodedBytes() {
        let entries: [DocumentTestEntry] = [DocumentTestEntry(level: 3, name: "a")]
        let rejections: [String: Int] = ["dup": 2]
        let doc: CurriculumDocument<DocumentTestEntry> = CurriculumDocument<DocumentTestEntry>(
            schema: 1, id: "t", seed: 1, entries: entries, rejections: rejections, digest: "d0")
        let expected: String = #"{"digest":"d0","entries":[{"level":3,"name":"a"}],"id":"t","rejections":{"dup":2},"#
            + #""schema":1,"seed":"0000000000000001"}"# + "\n"
        let bytes: Data = doc.encoded(using: sortedEncoder())
        #expect(bytes == Data(expected.utf8))
        #expect(bytes.last == 0x0A)
    }

    @Test("the initializer stores the canonical seed text")
    func seedText() {
        let doc: CurriculumDocument<DocumentTestEntry> = CurriculumDocument<DocumentTestEntry>(
            schema: 1, id: "t", seed: 0xAB, entries: [], rejections: [:], digest: "")
        #expect(doc.seed == "00000000000000ab")
        #expect(doc.seedValue == 0xAB)
    }

    @Test("round trip keeps all six fields and the seed value")
    func roundTrip() {
        let seeds: [UInt64] = [0, 1, UInt64.max]
        let entries: [DocumentTestEntry] = [
            DocumentTestEntry(level: 0, name: "first"),
            DocumentTestEntry(level: -7, name: "second"),
        ]
        var rejections: [String: Int] = [:]
        rejections["dup"] = 4
        rejections["hue.2"] = 1
        for seed in seeds {
            let doc: CurriculumDocument<DocumentTestEntry> = CurriculumDocument<DocumentTestEntry>(
                schema: 1, id: "cas", seed: seed, entries: entries, rejections: rejections, digest: "abc")
            let bytes: Data = doc.encoded(using: sortedEncoder())
            let back: CurriculumDocument<DocumentTestEntry>? = document(
                CurriculumDocument<DocumentTestEntry>.decoded(bytes, schema: 1))
            #expect(back != nil, "\(seed)")
            guard let back else { continue }
            #expect(back == doc, "\(seed)")
            #expect(back.schema == 1)
            #expect(back.id == "cas")
            #expect(back.seed == CurriculumText.seedHex(seed))
            #expect(back.seedValue == seed)
            #expect(back.entries == entries)
            #expect(back.rejections == rejections)
            #expect(back.digest == "abc")
            #expect(back.encoded(using: sortedEncoder()) == bytes)
        }
    }

    @Test("unreadable bytes are refused as resource")
    func refusesUnreadable() {
        let texts: [String] = ["", "not json", "[]", #"{"schema":"1"}"#, "{"]
        for text in texts {
            #expect(refusal(decode(text)) == .resource, "\(text)")
        }
        let bytes: Data = Data([0xFF, 0xFE, 0x00])
        #expect(refusal(CurriculumDocument<DocumentTestEntry>.decoded(bytes, schema: 1)) == .resource)
    }

    @Test("another schema is refused with the value found, before the other fields")
    func refusesSchema() {
        #expect(refusal(decode(#"{"schema":2}"#)) == .schema(2))
        #expect(refusal(decode(#"{"schema":0,"seed":"zz"}"#)) == .schema(0))
    }

    @Test("a missing or mistyped field is refused as resource")
    func refusesMissingField() {
        let missingDigest: String = #"{"entries":[],"id":"t","rejections":{},"schema":1,"seed":"0000000000000001"}"#
        #expect(refusal(decode(missingDigest)) == .resource)
        let badEntry: String = #"{"digest":"d","entries":[{"level":"x","name":"a"}],"id":"t","rejections":{},"#
            + #""schema":1,"seed":"0000000000000001"}"#
        #expect(refusal(decode(badEntry)) == .resource)
    }

    @Test("a seed text that is not canonical lowercase hex is refused as resource")
    func refusesSeed() {
        let seeds: [String] = ["zz", "1", "000000000000000A", "+00000000000000a", "00000000000000001", ""]
        for seed in seeds {
            let text: String = #"{"digest":"d","entries":[],"id":"t","rejections":{},"schema":1,"seed":""#
                + seed + #""}"#
            #expect(refusal(decode(text)) == .resource, "\(seed)")
        }
        let good: String = #"{"digest":"d","entries":[],"id":"t","rejections":{},"schema":1,"#
            + #""seed":"000000000000000a"}"#
        let doc: CurriculumDocument<DocumentTestEntry>? = document(decode(good))
        #expect(doc?.seedValue == 10)
    }
}
