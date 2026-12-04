// GuidePanelNoteTests — feature R03-G03-07 T-R03G0307-006 (FR-R03G0307-008; spec clarification 5; research D3;
// contracts/guide.md §VisualCoreUI): the guide panel's note line. The note label exists with identifier
// "ps.guide.note" and is hidden while `note` is nil; a non-nil note shows, wraps (numberOfLines 0, Dynamic Type) and
// is announced once; the same note set again announces nothing; `show(instruction:card:feedback:)` leaves the note in
// place; with a nil note the shown text and the announcements are those of the panel without a note.
#if os(iOS)
import UIKit
import XCTest
@testable import VisualCoreUI

@MainActor
final class GuidePanelNoteTests: XCTestCase {
    private let notice: String = "Clues are drawn flat on this device; the shapes stay the same."

    /// A Prism-prefixed panel whose announcements are appended to `spoken`.
    private func panel(_ spoken: SpokenLog) -> GuidePanelView {
        let view: GuidePanelView = GuidePanelView(identifierPrefix: "ps")
        view.announcer = { (text: String) in
            spoken.texts.append(text)
        }
        return view
    }

    func testNoteLabelExistsAndIsHiddenWhileNil() {
        let spoken: SpokenLog = SpokenLog()
        let view: GuidePanelView = panel(spoken)
        XCTAssertEqual(view.noteLabel.accessibilityIdentifier, "ps.guide.note")
        XCTAssertNil(view.note)
        XCTAssertTrue(view.noteLabel.isHidden)
        XCTAssertEqual(spoken.texts, [])
    }

    func testNoteShowsWrapsAndIsAnnouncedOnce() {
        let spoken: SpokenLog = SpokenLog()
        let view: GuidePanelView = panel(spoken)
        view.note = notice
        XCTAssertFalse(view.noteLabel.isHidden)
        XCTAssertEqual(view.noteLabel.text, notice)
        XCTAssertEqual(view.noteLabel.numberOfLines, 0)
        XCTAssertTrue(view.noteLabel.adjustsFontForContentSizeCategory)
        XCTAssertEqual(spoken.texts, [notice])
        view.note = notice
        XCTAssertEqual(spoken.texts, [notice], "the same note is not announced again")
        XCTAssertFalse(view.noteLabel.isHidden)
    }

    func testClearingTheNoteHidesItWithoutAnnouncing() {
        let spoken: SpokenLog = SpokenLog()
        let view: GuidePanelView = panel(spoken)
        view.note = notice
        view.note = nil
        XCTAssertTrue(view.noteLabel.isHidden)
        XCTAssertEqual(spoken.texts, [notice])
    }

    func testShowLeavesTheNoteInPlace() {
        let spoken: SpokenLog = SpokenLog()
        let view: GuidePanelView = panel(spoken)
        view.note = notice
        view.show(instruction: "Turn a prism.", card: nil, feedback: nil)
        view.show(instruction: "Turn a prism.", card: "A shared prism moves two rings.", feedback: nil)
        view.show(instruction: nil, card: nil, feedback: nil)
        XCTAssertEqual(view.note, notice)
        XCTAssertEqual(view.noteLabel.text, notice)
        XCTAssertFalse(view.noteLabel.isHidden)
        XCTAssertNil(view.shownText)
        XCTAssertEqual(spoken.texts, [notice, "Turn a prism.", "A shared prism moves two rings."])
    }

    func testNilNoteKeepsShownTextAndAnnouncementsUnchanged() {
        let spoken: SpokenLog = SpokenLog()
        let view: GuidePanelView = panel(spoken)
        view.show(instruction: "Turn a prism.", card: nil, feedback: nil)
        view.show(instruction: "Turn a prism.", card: nil, feedback: nil)
        view.show(instruction: "Turn a prism.", card: nil, feedback: "Solved.")
        XCTAssertNil(view.note)
        XCTAssertTrue(view.noteLabel.isHidden)
        XCTAssertEqual(view.shownText, "Solved.")
        XCTAssertEqual(view.label.text, "Solved.")
        XCTAssertEqual(spoken.texts, ["Turn a prism.", "Solved."])
    }
}

/// The announcements a test panel made, in order.
@MainActor
private final class SpokenLog {
    var texts: [String] = []
}
#endif
