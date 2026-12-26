// TimeLockLabyrinthCurriculumPinSetTests — feature R03-G20-03 T-R03G2003-016 (agent D) (FR-R03G2003-010;
// SC-R03G2003-004; spec Q9 RECORD rule; research D2; checklist F1). The pin set of the Time-Lock Labyrinth curriculum:
// it fails while the catalog digest pin `TimeLockLabyrinthCurriculumTests.pinnedDigest` reads "RECORD", so no sealed
// run can pass with an unpinned digest. The two RECORD runs (`host-core`, `host-core-r2`) skip it with `--skip
// TimeLockLabyrinthCurriculumPinSetTests`; the `pin-set` run-check runs it alone ("Test run with 1 test in 1 suite").
// Same shape as `PhotonOrchardPinSetTests` (R03-G18-04) and the R03-G19-04 pin set. No resource is read here.
import Testing
@testable import TimeLockLabyrinthCore

/// Fails while the curriculum digest pin still reads "RECORD" (tasks.md §Fixtures, the RECORD rule).
@Suite struct TimeLockLabyrinthCurriculumPinSetTests {
    @Test func noDigestIsRecord() {
        let pin: String = TimeLockLabyrinthCurriculumTests.pinnedDigest
        #expect(pin != "RECORD", "the curriculum digest is not pinned yet")
        var hex: Bool = pin.count == 64
        for character in pin where !"0123456789abcdef".contains(character) { hex = false }
        #expect(hex, "the curriculum digest pin is 64 lowercase hex digits")
    }
}
