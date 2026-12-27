// SnowflakeFoundryScenePinSetTests — feature R03-G24-04 T-R03G2404-027 (agent B) (SC-R03G2404-005; tasks.md
// §Conventions). The guard of the five scene pins; the two RECORD runs skip this suite.
import Testing

/// Fails while a pinned scene digest of `SnowflakeFoundrySceneTests` still reads "RECORD".
@Suite struct SnowflakeFoundryScenePinSetTests {
    /// Five pins, each 64 lowercase hexadecimal digits, no two equal.
    @Test func noDigestIsRecord() {
        let pins: [String: String] = SnowflakeFoundrySceneTests.pinnedDigests
        #expect(pins.keys.sorted() == ["sf-001", "sf-021", "sf-041", "sf-061", "sf-081"])
        for (id, pin) in pins.sorted(by: { $0.key < $1.key }) {
            #expect(pin != "RECORD", "\(id) is not pinned")
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id): 64 lowercase hex digits")
        }
        #expect(Set(pins.values).count == 5, "distinct scenes have distinct digests")
    }
}
