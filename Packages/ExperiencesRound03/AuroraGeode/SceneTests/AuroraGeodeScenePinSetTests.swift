// AuroraGeodeScenePinSetTests — feature R03-G23-04 T-R03G2304-018 (agent B) (SC-R03G2304-005; tasks.md §Pin rule).
// The guard of the five scene pins; the two RECORD runs skip this suite.
import Testing

/// Fails while a pinned scene digest of `AuroraGeodeSceneTests` still reads "RECORD".
@Suite struct AuroraGeodeScenePinSetTests {
    /// Five pins, each 64 lowercase hexadecimal digits, no two equal.
    @Test func noDigestIsRecord() {
        let pins: [String: String] = AuroraGeodeSceneTests.pinnedDigests
        #expect(pins.keys.sorted() == ["ag-001", "ag-021", "ag-041", "ag-061", "ag-081"])
        for (id, pin) in pins.sorted(by: { $0.key < $1.key }) {
            #expect(pin != "RECORD", "\(id) is not pinned")
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): 64 lowercase hex digits")
        }
        #expect(Set(pins.values).count == 5, "distinct scenes have distinct digests")
    }
}
