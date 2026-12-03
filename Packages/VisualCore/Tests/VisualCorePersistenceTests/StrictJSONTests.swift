// StrictJSONTests — feature R03-G02-08 T-R03G0208-005 (agent B) (FR-R03G0208-001, 002; clarification 2; research
// D5; contract specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/persistence.md §StrictJSON). The shared
// strict JSON readers of VisualCorePersistence, as Harmonic Helix's save used them. Written before the code it proves.
// - `integer` refuses a fraction (1.5), a boolean (`true`), a string and nil, and reads a JSON integer;
// - `boolean` refuses the numbers 1 and 0 and a string, and reads `true` and `false`;
// - `object(_:keys:)` refuses extra and missing keys and a non-object;
// - `canonical` sorts keys at every level (objects inside objects and inside arrays) with no whitespace;
// - `parseObject` refuses 65,537 bytes as `tooLarge` (before parsing), accepts a valid 65,536-byte object (padded with
//   a string), and refuses an array or text that is not JSON as `notObject`.
// Values are read from parsed JSON (as the saves read them) and from Swift literals. Plain loops; no clock.
import Foundation
import Testing
import VisualCorePersistence

@Suite struct StrictJSONTests {
    /// The save size bound of the puzzle saves.
    static let maxBytes: Int = 65_536

    /// The object parsed from `text` by JSONSerialization (the numbers and booleans a save decode sees).
    static func parsed(_ text: String) throws -> [String: Any] {
        let value: Any = try JSONSerialization.jsonObject(with: Data(text.utf8))
        return try #require(value as? [String: Any])
    }

    /// A JSON object `{"p":"xxx…"}` of exactly `bytes` bytes (bytes ≥ 8).
    static func padded(bytes: Int) -> Data {
        let overhead: Int = #"{"p":""}"#.utf8.count
        let text: String = #"{"p":""# + String(repeating: "x", count: bytes - overhead) + #""}"#
        return Data(text.utf8)
    }

    // MARK: Readers

    @Test func integerReadsOnlyWholeNumbers() throws {
        let object: [String: Any] = try Self.parsed(#"{"f":1.5,"t":true,"z":false,"i":7,"n":-3,"s":"1","o":0}"#)
        #expect(StrictJSON.integer(object["f"]) == nil)
        #expect(StrictJSON.integer(object["t"]) == nil)
        #expect(StrictJSON.integer(object["z"]) == nil)
        #expect(StrictJSON.integer(object["s"]) == nil)
        #expect(StrictJSON.integer(object["missing"]) == nil)
        #expect(StrictJSON.integer(object["i"]) == 7)
        #expect(StrictJSON.integer(object["n"]) == -3)
        #expect(StrictJSON.integer(object["o"]) == 0)
        #expect(StrictJSON.integer(nil) == nil)
        #expect(StrictJSON.integer(1.5) == nil)
        #expect(StrictJSON.integer(true) == nil)
        #expect(StrictJSON.integer(42) == 42)
    }

    @Test func booleanReadsOnlyBooleans() throws {
        let object: [String: Any] = try Self.parsed(#"{"one":1,"zero":0,"t":true,"f":false,"s":"true"}"#)
        #expect(StrictJSON.boolean(object["one"]) == nil)
        #expect(StrictJSON.boolean(object["zero"]) == nil)
        #expect(StrictJSON.boolean(object["s"]) == nil)
        #expect(StrictJSON.boolean(object["missing"]) == nil)
        #expect(StrictJSON.boolean(object["t"]) == true)
        #expect(StrictJSON.boolean(object["f"]) == false)
        #expect(StrictJSON.boolean(nil) == nil)
        #expect(StrictJSON.boolean(1) == nil)
        #expect(StrictJSON.boolean(0) == nil)
        #expect(StrictJSON.boolean(true) == true)
    }

    @Test func objectRequiresExactKeys() throws {
        let keys: Set<String> = ["a", "b"]
        let exact: [String: Any] = try Self.parsed(#"{"a":1,"b":2}"#)
        let extra: [String: Any] = try Self.parsed(#"{"a":1,"b":2,"c":3}"#)
        let missing: [String: Any] = try Self.parsed(#"{"a":1}"#)
        let read: [String: Any] = try #require(StrictJSON.object(exact, keys: keys))
        #expect(Set(read.keys) == keys)
        #expect(StrictJSON.integer(read["b"]) == 2)
        #expect(StrictJSON.object(extra, keys: keys) == nil)
        #expect(StrictJSON.object(missing, keys: keys) == nil)
        #expect(StrictJSON.object([1, 2], keys: keys) == nil)
        #expect(StrictJSON.object("a", keys: keys) == nil)
        #expect(StrictJSON.object(nil, keys: keys) == nil)
        let empty: [String: Any] = [:]
        #expect(StrictJSON.object(empty, keys: []) != nil)
    }

    // MARK: Canonical bytes

    @Test func canonicalSortsKeysAtEveryLevelWithoutWhitespace() {
        let inner: [String: Any] = ["d": 1, "c": true]
        let listed: [String: Any] = ["z": 1, "y": "v"]
        let list: [Any] = [listed, 3]
        let object: [String: Any] = ["b": inner, "a": list, "c": "text"]
        let text: String? = String(data: StrictJSON.canonical(object), encoding: .utf8)
        #expect(text == #"{"a":[{"y":"v","z":1},3],"b":{"c":true,"d":1},"c":"text"}"#)
    }

    @Test func canonicalIsStableAcrossParse() throws {
        let source: String = #"{ "m" : { "q" : [ 2 , 1 ] , "p" : false } , "k" : 0 }"#
        let object: [String: Any] = try Self.parsed(source)
        let first: Data = StrictJSON.canonical(object)
        #expect(String(data: first, encoding: .utf8) == #"{"k":0,"m":{"p":false,"q":[2,1]}}"#)
        let again: [String: Any] = try #require(try JSONSerialization.jsonObject(with: first) as? [String: Any])
        #expect(StrictJSON.canonical(again) == first)
    }

    // MARK: Parse

    @Test func parseRefusesOneByteOverTheBound() {
        let data: Data = Self.padded(bytes: Self.maxBytes + 1)
        #expect(data.count == 65_537)
        switch StrictJSON.parseObject(data, maxBytes: Self.maxBytes) {
        case .success: Issue.record("65,537 bytes were accepted")
        case .failure(let failure): #expect(failure == .tooLarge)
        }
    }

    @Test func parseRefusesTooLargeBeforeParsing() {
        // Not JSON at all, but too large: the size check comes first.
        let data: Data = Data(String(repeating: "[", count: Self.maxBytes + 1).utf8)
        switch StrictJSON.parseObject(data, maxBytes: Self.maxBytes) {
        case .success: Issue.record("oversized text was accepted")
        case .failure(let failure): #expect(failure == .tooLarge)
        }
    }

    @Test func parseAcceptsExactlyTheBound() {
        let data: Data = Self.padded(bytes: Self.maxBytes)
        #expect(data.count == 65_536)
        switch StrictJSON.parseObject(data, maxBytes: Self.maxBytes) {
        case .success(let object):
            #expect(Set(object.keys) == ["p"])
            #expect((object["p"] as? String)?.count == Self.maxBytes - 8)
        case .failure(let failure): Issue.record("65,536 bytes were refused: \(failure)")
        }
    }

    @Test func parseRefusesNonObjects() {
        let texts: [String] = ["[1,2]", "[]", "\"text\"", "7", "true", "null", "not json", "{\"a\":", ""]
        for text in texts {
            switch StrictJSON.parseObject(Data(text.utf8), maxBytes: Self.maxBytes) {
            case .success: Issue.record("accepted \(text)")
            case .failure(let failure): #expect(failure == .notObject, "text \(text)")
            }
        }
    }

    @Test func parseReadsAnObject() throws {
        let data: Data = Data(#"{"b":[1],"a":{"c":true}}"#.utf8)
        switch StrictJSON.parseObject(data, maxBytes: Self.maxBytes) {
        case .success(let object):
            #expect(Set(object.keys) == ["a", "b"])
            let inner: [String: Any] = try #require(StrictJSON.object(object["a"], keys: ["c"]))
            #expect(StrictJSON.boolean(inner["c"]) == true)
            #expect(String(data: StrictJSON.canonical(object), encoding: .utf8) == #"{"a":{"c":true},"b":[1]}"#)
        case .failure(let failure): Issue.record("refused: \(failure)")
        }
    }
}
