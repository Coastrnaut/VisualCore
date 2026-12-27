// MoireObservatoryCurriculumPinSetTests — feature R03-G22-03 T-R03G2203-022 (agent E) (User Story 2;
// FR-R03G2203-010; SC-R03G2203-004; research D9, the RECORD rule). The pin set of the Moire Observatory curriculum: it
// fails while the digest pin reads "RECORD" or differs from the model's digest, so no sealed run can pass with an
// unpinned or unexplained catalog. The two RECORD runs (`host-core`, `host-core-r2`) skip this suite; the `pin-set`
// run-check runs it alone ("Test run with 1 test in 1 suite"). No resource is read here.
import Testing
@testable import MoireObservatoryCore

/// Fails until the curriculum digest is pinned to the model's value.
@Suite struct MoireObservatoryCurriculumPinSetTests {
    @Test func digestIsPinnedToTheModel() {
        let pin: String = MoireObservatoryCurriculumTests.pinnedDigest
        #expect(pin != "RECORD", "the curriculum digest is not pinned yet")
        var isHex: Bool = pin.count == 64
        for character in pin where !"0123456789abcdef".contains(character) { isHex = false }
        #expect(isHex, "the curriculum digest pin is 64 lowercase hex digits")
        #expect(pin == MoireObservatoryCurriculumTests.modelDigest, "the pin differs from the model's digest")
    }
}
