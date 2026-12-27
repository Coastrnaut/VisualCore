// MoireObservatoryScenePinSetTests — feature R03-G22-04 T-R03G2204-023 (agent C) (SC-R03G2204-005; tasks.md §Pin
// rule). The guard of the five scene pins; the two RECORD runs skip this suite.
import Testing

/// Fails while a pinned scene digest of `MoireObservatorySceneTests` still reads "RECORD".
@Suite struct MoireObservatoryScenePinSetTests {
    /// Five pins, each 64 lowercase hexadecimal digits, no two equal.
    @Test func noDigestIsRecord() {
        let pins: [String: String] = MoireObservatorySceneTests.pinnedDigests
        #expect(pins.keys.sorted() == ["mo-001", "mo-021", "mo-041", "mo-061", "mo-081"])
        for (id, pin) in pins.sorted(by: { $0.key < $1.key }) {
            #expect(pin != "RECORD", "\(id) is not pinned")
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): 64 lowercase hex digits")
        }
        #expect(Set(pins.values).count == 5, "distinct scenes have distinct digests")
    }
}
