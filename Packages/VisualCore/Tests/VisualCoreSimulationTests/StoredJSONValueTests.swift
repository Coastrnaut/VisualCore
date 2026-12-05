// StoredJSONValueTests — feature R03-G03-03 (FR-R03G0303-012): the shared JSON value of stored curricula decodes each
// kind, re-encodes canonical bytes unchanged and refuses fractional numbers.
import Foundation
import Testing
import VisualCoreSimulation

@Suite("StoredJSONValue")
struct StoredJSONValueTests {
    /// A sorted-key, compact encoder, as the curricula use.
    private static func canonical(_ value: StoredJSONValue) throws -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    @Test("each kind decodes to its case")
    func kinds() throws {
        let text: String = #"{"a":null,"b":true,"c":-7,"d":"x","e":[1,false,[]],"f":{}}"#
        let value: StoredJSONValue = try JSONDecoder().decode(StoredJSONValue.self, from: Data(text.utf8))
        let expected: StoredJSONValue = .object([
            "a": .null, "b": .bool(true), "c": .int(-7), "d": .string("x"),
            "e": .array([.int(1), .bool(false), .array([])]), "f": .object([:])
        ])
        #expect(value == expected)
    }

    @Test("canonical bytes re-encode unchanged")
    func roundTrip() throws {
        let text: String = #"{"budget":12,"id":"ps-001","junctions":[{"kind":"major","root":null}],"ok":true}"#
        let value: StoredJSONValue = try JSONDecoder().decode(StoredJSONValue.self, from: Data(text.utf8))
        #expect(try Self.canonical(value) == text)
    }

    @Test("booleans stay booleans and integers stay integers")
    func noCoercion() throws {
        let text: String = "[true,1,0,false]"
        let value: StoredJSONValue = try JSONDecoder().decode(StoredJSONValue.self, from: Data(text.utf8))
        let expected: StoredJSONValue = .array([.bool(true), .int(1), .int(0), .bool(false)])
        #expect(value == expected)
        #expect(try Self.canonical(value) == text)
    }

    @Test("a fractional number is refused")
    func fractionRefused() {
        let data: Data = Data("[1.5]".utf8)
        let result: Result<StoredJSONValue, any Error> = Result { try JSONDecoder().decode(StoredJSONValue.self,
                                                                                           from: data) }
        switch result {
        case .success: Issue.record("a fractional number was accepted")
        case .failure(let error): #expect(error is DecodingError)
        }
    }

    @Test("trusted JSON gives the decoded value (R03-G06-03 T-R03G0603-027)")
    func trustedJSON() throws {
        let text: String = #"{"id":"gl-001","wheels":[[0,1],[2,-1]],"x":null}"#
        let decoded: StoredJSONValue = try JSONDecoder().decode(StoredJSONValue.self, from: Data(text.utf8))
        #expect(StoredJSONValue(trustedJSON: Data(text.utf8)) == decoded)
        #expect(try Self.canonical(StoredJSONValue(trustedJSON: Data(text.utf8))) == text)
    }
}
