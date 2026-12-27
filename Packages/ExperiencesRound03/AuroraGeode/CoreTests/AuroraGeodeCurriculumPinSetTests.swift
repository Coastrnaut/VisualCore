// AuroraGeodeCurriculumPinSetTests — feature R03-G23-03 T-R03G2303-018 (agent C) (FR-R03G2303-011;
// SC-R03G2303-004; research D9, the RECORD rule). The pin set of the Aurora Geode curriculum: it fails while the
// catalog digest pin `AuroraGeodeCurriculumTests.pinnedCatalogDigest` reads "RECORD" and unless the pin equals the
// independent model's digest, so no sealed run can pass with an unpinned or another digest. The two RECORD runs
// (`host-core`, `host-core-r2`) skip it with `--skip AuroraGeodeCurriculumPinSetTests`; the `pin-set` run-check runs it
// alone ("Test run with 1 test in 1 suite"). No resource is read here.
import Testing
@testable import AuroraGeodeCore

/// Fails while the curriculum digest pin still reads "RECORD" or differs from the model's digest.
@Suite struct AuroraGeodeCurriculumPinSetTests {
    @Test func catalogDigestIsPinnedToTheModel() {
        let pin: String = AuroraGeodeCurriculumTests.pinnedCatalogDigest
        #expect(pin != "RECORD", "the curriculum digest is not pinned yet")
        var hex: Bool = pin.utf8.count == 64
        for character in pin where !"0123456789abcdef".contains(character) { hex = false }
        #expect(hex, "the curriculum digest pin is 64 lowercase hex digits")
        #expect(pin == AuroraGeodeCurriculumTests.modelCatalogDigest, "the pin differs from the model's digest")
    }
}
