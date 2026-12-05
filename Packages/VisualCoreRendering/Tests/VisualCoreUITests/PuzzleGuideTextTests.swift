// PuzzleGuideTextTests — feature R03-G05-10 (T-R03G0510-005, research R2 P7 UI part): `PuzzleGuideText.show` leaves
// a guide panel exactly as each game's `showGuide` did. A run of successive refreshes (message, hint, watching,
// status, idea card and tutorial in turn, "" sentences, notes coming and going) is applied to two panels with the
// same prefix: one through the game's update copied verbatim (Harmonic Helix with its non-optional status and its own
// hint level, Ripple Clockwork without a note, Prism Symphony and Harmonic Archipelago with the note), one through
// `PuzzleGuideText`; after every refresh the shown sentence, the label, the hint level and its accessibility value,
// the note and every announcement in order must agree. The feedback choice is also checked literally.
#if os(iOS)
import UIKit
#endif
import XCTest
@testable import VisualCoreUI

final class PuzzleGuideTextFeedbackTests: XCTestCase {
    func testFeedbackOrder() {
        XCTAssertEqual(PuzzleGuideText.feedback(status: "s", message: "m", hint: "h", watch: "w"), "m")
        XCTAssertEqual(PuzzleGuideText.feedback(status: "s", message: nil, hint: "h", watch: "w"), "h")
        XCTAssertEqual(PuzzleGuideText.feedback(status: "s", message: nil, hint: nil, watch: "w"), "w")
        XCTAssertEqual(PuzzleGuideText.feedback(status: "s", message: nil, hint: nil, watch: nil), "s")
        XCTAssertNil(PuzzleGuideText.feedback(status: nil, message: nil, hint: nil, watch: nil))
        XCTAssertEqual(PuzzleGuideText.feedback(status: "s", message: "", hint: "h", watch: nil), "",
                       "an empty message still wins, as with ??")
    }
}

#if os(iOS)
@MainActor
final class PuzzleGuideTextTests: XCTestCase {
    /// One refresh's inputs.
    private struct Refresh {
        var tutorial: String?
        var card: String?
        var status: String?
        var message: String?
        var hint: String?
        var watch: String?
        var hintLevel: Int
        var note: String?
    }

    /// A run touching every branch: tutorial only, a card over it, a status sentence, "" sentences, watching, a hint,
    /// a message, the same sentence again, levels out of range and notes coming, repeating and going.
    private static let run: [Refresh] = [
        Refresh(tutorial: "Turn a dial.", card: nil, status: nil, message: nil, hint: nil, watch: nil, hintLevel: 0,
                note: nil),
        Refresh(tutorial: "Turn a dial.", card: "Dials ripple to their neighbours.", status: "", message: nil,
                hint: nil, watch: nil, hintLevel: 0, note: "Clue marks are drawn flat."),
        Refresh(tutorial: "Turn a dial.", card: nil, status: "", message: nil, hint: nil, watch: nil, hintLevel: 0,
                note: "Clue marks are drawn flat."),
        Refresh(tutorial: nil, card: nil, status: "Two dials still differ.", message: nil, hint: nil, watch: nil,
                hintLevel: 0, note: nil),
        Refresh(tutorial: nil, card: nil, status: "Two dials still differ.", message: nil, hint: "Try dial 2.",
                watch: nil, hintLevel: 1, note: nil),
        Refresh(tutorial: nil, card: nil, status: "Two dials still differ.", message: nil, hint: "Try dial 2.",
                watch: "Step 1 of 3", hintLevel: 2, note: ""),
        Refresh(tutorial: nil, card: nil, status: "Two dials still differ.", message: nil, hint: nil,
                watch: "Step 1 of 3", hintLevel: 2, note: nil),
        Refresh(tutorial: nil, card: "Dials ripple.", status: "", message: "Stop watching first.", hint: nil,
                watch: "Step 2 of 3", hintLevel: 5, note: "Clue marks are drawn flat."),
        Refresh(tutorial: nil, card: "Dials ripple.", status: "", message: "Stop watching first.", hint: nil,
                watch: nil, hintLevel: -1, note: "Clue marks are drawn flat."),
        Refresh(tutorial: nil, card: nil, status: "", message: nil, hint: nil, watch: nil, hintLevel: 3, note: nil),
        Refresh(tutorial: nil, card: nil, status: nil, message: nil, hint: nil, watch: nil, hintLevel: 0, note: nil),
    ]

    func testHelixUpdateIsReproduced() {
        compare(prefix: "hh", legacy: { (guide: GuidePanelView, item: Refresh) in
            // Harmonic Helix: a non-optional status ("" while playing) and the presenter's own hint level.
            let status: String = item.status ?? ""
            let feedback: String = item.message ?? item.hint ?? item.watch ?? status
            guide.hintLevel = item.hintLevel
            guide.show(instruction: item.tutorial, card: item.card, feedback: feedback)
        }, shared: { (guide: GuidePanelView, item: Refresh) in
            PuzzleGuideText.show(on: guide, tutorial: item.tutorial, card: item.card, status: item.status ?? "",
                                 message: item.message, hint: item.hint, watch: item.watch,
                                 hintLevel: item.hintLevel)
        })
    }

    func testRippleUpdateIsReproduced() {
        compare(prefix: "rc", legacy: { (guide: GuidePanelView, item: Refresh) in
            let feedback: String? = item.message ?? item.hint ?? item.watch ?? item.status
            guide.hintLevel = item.hintLevel
            guide.show(instruction: item.tutorial, card: item.card, feedback: feedback)
        }, shared: { (guide: GuidePanelView, item: Refresh) in
            PuzzleGuideText.show(on: guide, tutorial: item.tutorial, card: item.card, status: item.status,
                                 message: item.message, hint: item.hint, watch: item.watch,
                                 hintLevel: item.hintLevel)
        })
    }

    func testPrismUpdateIsReproduced() {
        compareWithNote(prefix: "ps")
    }

    func testArchipelagoUpdateIsReproduced() {
        compareWithNote(prefix: "ha")
    }

    func testNoteIsAnnouncedBeforeTheSentence() {
        let spoken: Spoken = Spoken()
        let guide: GuidePanelView = panel("ps", spoken)
        PuzzleGuideText.show(on: guide, tutorial: "Turn a prism.", card: nil, status: nil, message: nil, hint: nil,
                             watch: nil, hintLevel: 0, note: "Hue marks need the full renderer.")
        XCTAssertEqual(spoken.texts, ["Hue marks need the full renderer.", "Turn a prism."])
        XCTAssertEqual(guide.label.accessibilityIdentifier, "ps.guide.text")
        XCTAssertEqual(guide.noteLabel.accessibilityIdentifier, "ps.guide.note")
    }

    func testOverloadWithoutNoteLeavesTheNote() {
        let spoken: Spoken = Spoken()
        let guide: GuidePanelView = panel("rc", spoken)
        guide.note = "Kept."
        PuzzleGuideText.show(on: guide, tutorial: nil, card: nil, status: "Playing on.", message: nil, hint: nil,
                             watch: nil, hintLevel: 1)
        XCTAssertEqual(guide.note, "Kept.")
        XCTAssertEqual(guide.shownText, "Playing on.")
        XCTAssertEqual(guide.hintButton.accessibilityValue, "Level 1 of 3")
    }

    // MARK: Helpers

    /// Prism Symphony's and Harmonic Archipelago's update (identical in both), against the shared one.
    private func compareWithNote(prefix: String, file: StaticString = #filePath, line: UInt = #line) {
        compare(prefix: prefix, legacy: { (guide: GuidePanelView, item: Refresh) in
            let feedback: String? = item.message ?? item.hint ?? item.watch ?? item.status
            guide.hintLevel = item.hintLevel
            guide.note = item.note
            guide.show(instruction: item.tutorial, card: item.card, feedback: feedback)
        }, shared: { (guide: GuidePanelView, item: Refresh) in
            PuzzleGuideText.show(on: guide, tutorial: item.tutorial, card: item.card, status: item.status,
                                 message: item.message, hint: item.hint, watch: item.watch,
                                 hintLevel: item.hintLevel, note: item.note)
        }, file: file, line: line)
    }

    /// Applies ``run`` to a legacy and a shared panel and compares them after every refresh.
    private func compare(prefix: String, legacy: (GuidePanelView, Refresh) -> Void,
                         shared: (GuidePanelView, Refresh) -> Void, file: StaticString = #filePath,
                         line: UInt = #line) {
        let legacySpoken: Spoken = Spoken()
        let sharedSpoken: Spoken = Spoken()
        let legacyGuide: GuidePanelView = panel(prefix, legacySpoken)
        let sharedGuide: GuidePanelView = panel(prefix, sharedSpoken)
        for (index, item) in Self.run.enumerated() {
            legacy(legacyGuide, item)
            shared(sharedGuide, item)
            XCTAssertEqual(Self.state(sharedGuide), Self.state(legacyGuide), "refresh \(index)", file: file,
                           line: line)
            XCTAssertEqual(sharedSpoken.texts, legacySpoken.texts, "refresh \(index)", file: file, line: line)
        }
        XCTAssertFalse(legacySpoken.texts.isEmpty, "the run announces something", file: file, line: line)
    }

    /// Everything a refresh can change on a panel, in words.
    private static func state(_ guide: GuidePanelView) -> [String] {
        [guide.shownText ?? "<nil>", guide.label.text ?? "<nil>", String(guide.label.isHidden),
         String(guide.hintLevel), guide.hintButton.accessibilityValue ?? "<nil>", guide.note ?? "<nil>",
         guide.noteLabel.text ?? "<nil>", String(guide.noteLabel.isHidden)]
    }

    /// A panel with `prefix` whose announcements go to `spoken`.
    private func panel(_ prefix: String, _ spoken: Spoken) -> GuidePanelView {
        let guide: GuidePanelView = GuidePanelView(identifierPrefix: prefix)
        guide.announcer = { (text: String) in
            spoken.texts.append(text)
        }
        return guide
    }
}

/// The announcements of one panel, in order.
@MainActor
private final class Spoken {
    var texts: [String] = []
}
#endif
