// SnowflakeFoundryCurriculumPinSetTests — feature R03-G24-03 T-R03G2403-030 (agent F) (User Story 2;
// FR-R03G2403-010; SC-R03G2403-004; research D10; tasks.md §Conventions, the RECORD rule). The pin set of the Snowflake
// Foundry curriculum: it fails while `SnowflakeFoundryCurriculumTests.pinnedDigest` reads "RECORD", so no sealed run
// passes with an unpinned digest. The two RECORD runs (`host-core`, `host-core-r2`) skip it; the `pin-set` run-check
// runs it alone. No resource is read here.
import Testing
@testable import SnowflakeFoundryCore

/// Fails while the curriculum digest pin still reads "RECORD".
@Suite struct SnowflakeFoundryCurriculumPinSetTests {
    /// The pin is recorded, has 64 lowercase hex digits and equals the model's catalog digest.
    @Test func noDigestIsRecord() {
        let pin: String = SnowflakeFoundryCurriculumTests.pinnedDigest
        #expect(pin != "RECORD", "the curriculum digest is not pinned yet")
        var hex: Bool = pin.utf8.count == 64
        for character in pin where !"0123456789abcdef".contains(character) { hex = false }
        #expect(hex, "the curriculum digest pin is not 64 lowercase hex digits")
        #expect(pin == SnowflakeFoundryCurriculumTests.modelDigest, "the pin differs from the model's digest")
    }
}
