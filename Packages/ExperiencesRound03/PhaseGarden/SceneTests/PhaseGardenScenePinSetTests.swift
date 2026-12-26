// PhaseGardenScenePinSetTests — feature R03-G21-04 T-R03G2104-027 (agent C) (SC-R03G2104-005; tasks.md §RECORD rule).
// The guard of the five scene pins; the two RECORD runs skip this suite.
import Testing

/// Fails while a pinned scene digest of `PhaseGardenSceneTests` still reads "RECORD".
@Suite struct PhaseGardenScenePinSetTests {
    /// Five pins, each 64 lowercase hexadecimal digits, no two equal.
    @Test func noDigestIsRecord() {
        let pins: [String: String] = PhaseGardenSceneTests.pinnedDigests
        #expect(pins.keys.sorted() == ["pg-001", "pg-021", "pg-041", "pg-061", "pg-081"])
        for (id, pin) in pins.sorted(by: { $0.key < $1.key }) {
            #expect(pin != "RECORD", "\(id) is not pinned")
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): 64 lowercase hex digits")
        }
        #expect(Set(pins.values).count == 5, "distinct scenes have distinct digests")
    }
}
