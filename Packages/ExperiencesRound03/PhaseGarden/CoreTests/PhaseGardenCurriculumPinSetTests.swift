// PhaseGardenCurriculumPinSetTests — feature R03-G21-03 T-R03G2103-017 (agent F) (FR-R03G2103-002, FR-R03G2103-010;
// SC-R03G2103-004; research D9, the RECORD rule; checklist CHK039 … CHK044). The pin set of the Phase Garden
// curriculum: it fails while the catalog digest pin `PhaseGardenCurriculumTests.pinnedDigest` reads "RECORD", so no
// sealed run can pass with an unpinned digest. The two RECORD runs (`host-core`, `host-core-r2`) skip it with `--skip
// PhaseGardenCurriculumPinSetTests`; the `pin-set` run-check runs it alone ("Test run with 1 test in 1 suite"). Same
// shape as `TimeLockLabyrinthCurriculumPinSetTests` (R03-G20-03). No resource is read here.
import Testing
@testable import PhaseGardenCore

/// Fails while the curriculum digest pin still reads "RECORD" (tasks.md §Fixtures, the RECORD rule).
@Suite struct PhaseGardenCurriculumPinSetTests {
    @Test func noDigestIsRecord() {
        let pin: String = PhaseGardenCurriculumTests.pinnedDigest
        #expect(pin != "RECORD", "the curriculum digest is not pinned yet")
        var hex: Bool = pin.count == 64
        for character in pin where !"0123456789abcdef".contains(character) { hex = false }
        #expect(hex, "the curriculum digest pin is 64 lowercase hex digits")
    }
}
