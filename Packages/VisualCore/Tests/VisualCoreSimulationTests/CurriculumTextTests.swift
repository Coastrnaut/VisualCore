// CurriculumTextTests — feature R03-G04-03 T-R03G0403-003 (FR-R03G0403-012; clarification 5; research D1). The
// shared curriculum text helpers accept and refuse slugs at the length bound, write and read 16-digit hex seeds with
// the same answers as `UInt64(_, radix: 16)`, join decimal lists by "," and digest "<id>\n" plus one line per level
// exactly as the earlier games do. Test data uses explicit types and plain loops (CI type-check rule).
import Testing
import VisualCoreMath
import VisualCoreSimulation

@Suite("CurriculumText")
struct CurriculumTextTests {
    @Test("isSlug accepts lowercase, digit and hyphen ids up to the bound")
    func slugAccepts() {
        let long: String = String(repeating: "a", count: 64)
        let accepted: [String] = ["a", "ha-001", long, "0", "-"]
        for id in accepted {
            #expect(CurriculumText.isSlug(id, maxLength: 64), "\(id)")
        }
    }

    @Test("isSlug refuses empty, too long and foreign characters")
    func slugRefuses() {
        let tooLong: String = String(repeating: "a", count: 65)
        let refused: [String] = ["", tooLong, "A", "a_b", "\u{E9}", "a b", "a.b", "e\u{301}"]
        for id in refused {
            #expect(!CurriculumText.isSlug(id, maxLength: 64), "\(id)")
        }
    }

    @Test("isSlug counts Unicode scalars against maxLength")
    func slugBound() {
        #expect(CurriculumText.isSlug("abc", maxLength: 3))
        #expect(!CurriculumText.isSlug("abcd", maxLength: 3))
        #expect(!CurriculumText.isSlug("a", maxLength: 0))
    }

    @Test("seedHex writes 16 lowercase digits with leading zeros")
    func seedHexWrites() {
        #expect(CurriculumText.seedHex(0) == String(repeating: "0", count: 16))
        #expect(CurriculumText.seedHex(UInt64.max) == String(repeating: "f", count: 16))
        #expect(CurriculumText.seedHex(0xAB) == "00000000000000ab")
        #expect(CurriculumText.seedHex(0x0123_4567_89AB_CDEF) == "0123456789abcdef")
    }

    @Test("seed(hex:) reads seedHex back")
    func seedRoundTrip() {
        let values: [UInt64] = [0, 1, 0xAB, 0x0123_4567_89AB_CDEF, UInt64.max]
        for value in values {
            #expect(CurriculumText.seed(hex: CurriculumText.seedHex(value)) == value, "\(value)")
        }
    }

    @Test("seed(hex:) refuses 15 or 17 characters and non-hex text")
    func seedRefuses() {
        let refused: [String] = [
            String(repeating: "0", count: 15), String(repeating: "0", count: 17), "", "000000000000000g",
            "0000 00000000000", "zzzzzzzzzzzzzzzz",
        ]
        for text in refused {
            #expect(CurriculumText.seed(hex: text) == nil, "\(text)")
        }
    }

    @Test("seed(hex:) answers as UInt64(_, radix: 16) on 16-character inputs")
    func seedMatchesUInt64() {
        let inputs: [String] = [
            "0000000000000000", "ffffffffffffffff", "FFFFFFFFFFFFFFFF", "0123456789abcdef", "+00000000000000a",
            "+fffffffffffffff", "-000000000000000", "-00000000000000a", "000000000000000g", "0x0000000000000a",
        ]
        for text in inputs {
            #expect(text.utf8.count == 16, "\(text)")
            let expected: UInt64? = UInt64(text, radix: 16)
            #expect(CurriculumText.seed(hex: text) == expected, "\(text)")
        }
        #expect(CurriculumText.seed(hex: "+00000000000000a") == 10)
    }

    @Test("joined writes decimals separated by commas")
    func joinedWrites() {
        #expect(CurriculumText.joined([]) == "")
        #expect(CurriculumText.joined([7]) == "7")
        #expect(CurriculumText.joined([3, -1, 20]) == "3,-1,20")
    }

    @Test("catalogDigest hashes the id line and each line with a newline")
    func digestText() {
        let one: String = CurriculumText.catalogDigest(id: "x", lines: ["a b"])
        #expect(one == StableHash.sha256Hex(Array("x\na b\n".utf8)))
        let none: String = CurriculumText.catalogDigest(id: "x", lines: [])
        #expect(none == StableHash.sha256Hex(Array("x\n".utf8)))
        let two: String = CurriculumText.catalogDigest(id: "cat", lines: ["f1 3 0,1", "f2 4 2"])
        #expect(two == StableHash.sha256Hex(Array("cat\nf1 3 0,1\nf2 4 2\n".utf8)))
        #expect(one != none)
    }

    @Test("catalogDigest is pinned to a literal SHA-256")
    func digestPinned() {
        let digest: String = CurriculumText.catalogDigest(id: "x", lines: ["a b"])
        #expect(digest == "f814bf346080404435c46bcb6f6ac03149e80b6c502342ff2ff097b1297c9a48")
        #expect(digest.utf8.count == 64)
    }

    @Test("canonicalInteger reads canonical decimals only (R03-G04-08)")
    func canonicalInteger() {
        let accepted: [(String, Int)] = [("0", 0), ("7", 7), ("10", 10), ("123456", 123_456)]
        for (text, value) in accepted {
            #expect(CurriculumText.canonicalInteger(Substring(text)) == value)
        }
        let refused: [String] = ["", "01", "00", "-1", "+1", "1 ", " 1", "1a", "\u{0661}", "99999999999999999999"]
        for text in refused {
            #expect(CurriculumText.canonicalInteger(Substring(text)) == nil)
        }
    }
}
