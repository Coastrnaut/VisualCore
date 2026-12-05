// Tests for CanonicalJSON — feature R03-G06-01 T-R03G0601-024.
import Foundation
import XCTest
import VisualCoreMath
import VisualCoreSimulation

final class CanonicalJSONTests: XCTestCase {
    private struct Sample: Codable, Equatable {
        let zeta: Int
        let alpha: [Int]
        let name: String
        let flag: Bool
        let path: String
    }

    /// Keys sorted, no whitespace, one trailing LF; slashes escaped as Foundation's default.
    func testBytesAreSortedCompactAndLFTerminated() throws {
        let sample: Sample = Sample(zeta: -3, alpha: [2, 0, 11], name: "lock-1", flag: true, path: "a/b")
        let text: String = String(decoding: try CanonicalJSON.data(sample), as: UTF8.self)
        XCTAssertEqual(text, "{\"alpha\":[2,0,11],\"flag\":true,\"name\":\"lock-1\",\"path\":\"a\\/b\",\"zeta\":-3}\n")
    }

    /// The encoder carries exactly `.sortedKeys`, and `data` equals its output plus one LF.
    func testDataIsEncoderOutputPlusLF() throws {
        XCTAssertEqual(CanonicalJSON.encoder.outputFormatting, [.sortedKeys])
        let sample: Sample = Sample(zeta: 0, alpha: [], name: "", flag: false, path: "")
        var expected: Data = try CanonicalJSON.encoder.encode(sample)
        expected.append(0x0A)
        XCTAssertEqual(try CanonicalJSON.data(sample), expected)
    }

    /// Encoding twice gives identical bytes, and the bytes decode back to the value.
    func testDeterministicAndRoundTrips() throws {
        let sample: Sample = Sample(zeta: 7, alpha: [1], name: "x", flag: true, path: "/")
        let first: Data = try CanonicalJSON.data(sample)
        XCTAssertEqual(first, try CanonicalJSON.data(sample))
        XCTAssertEqual(try JSONDecoder().decode(Sample.self, from: first), sample)
    }

    /// A non-finite double is refused with the encoder's error.
    func testNonFiniteThrows() {
        XCTAssertThrowsError(try CanonicalJSON.data([Double.nan]))
    }

    /// The fingerprint is the SHA-256 of the sorted, slash-unescaped encoding without LF.
    func testFingerprintHashesSortedUnescapedBytes() {
        let sample: Sample = Sample(zeta: 1, alpha: [3], name: "n", flag: false, path: "a/b")
        let text: String = "{\"alpha\":[3],\"flag\":false,\"name\":\"n\",\"path\":\"a/b\",\"zeta\":1}"
        XCTAssertEqual(CanonicalJSON.fingerprint(sample), StableHash.sha256Hex(Array(text.utf8)))
        XCTAssertEqual(CanonicalJSON.fingerprint(sample).count, 64)
    }

    /// A value that cannot be encoded gives the digest of no bytes.
    func testFingerprintOfUnencodableIsEmptyDigest() {
        XCTAssertEqual(CanonicalJSON.fingerprint([Double.infinity]), StableHash.sha256Hex([]))
    }
}
