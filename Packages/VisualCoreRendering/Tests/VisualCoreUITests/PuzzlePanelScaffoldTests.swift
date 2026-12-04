// PuzzlePanelScaffoldTests — feature R03-G04-10 (T-R03G0410-005, research R2 L9/L10): the shared status mirror's
// defaults, the shared button rows (names, labels, order and effects, with and without the Hint button), the
// identifiers the scaffold makes per option, its effects reaching the right closure, and the three hosted views
// placed in a window.
#if os(iOS)
import SwiftUI
import UIKit
import XCTest
@testable import VisualCoreUI

@MainActor
final class PuzzlePanelScaffoldTests: XCTestCase {
    private func scaffold(_ mirror: PuzzleStatusMirror, identifier: @escaping (String) -> String, hasHint: Bool,
                          tags: Bool, levelCount: Int, views: [UIView],
                          send: @escaping (String, [Double]) -> Void = { _, _ in },
                          hint: @escaping () -> Void = {}) -> PuzzlePanelScaffold<EmptyView> {
        PuzzlePanelScaffold(mirror: mirror, identifier: identifier, hasHint: hasHint, tagsHostedViews: tags,
                            levelCount: levelCount, send: send, hint: hint, guide: HostedUIView(views[0]),
                            input: HostedUIView(views[1]), levels: HostedUIView(views[2])) { EmptyView() }
    }

    private func views() -> [UIView] {
        [UIView(), UIView(), UIView()]
    }

    func testTheMirrorStartsAtTheDefaults() {
        let mirror: PuzzleStatusMirror = PuzzleStatusMirror()
        XCTAssertEqual(mirror.levelNumber, 1)
        XCTAssertEqual(mirror.levelText, "")
        XCTAssertEqual(mirror.movesText, "")
        XCTAssertEqual(mirror.statusText, "")
        XCTAssertFalse(mirror.solved)
        XCTAssertNil(mirror.message)
        XCTAssertNil(mirror.watchText)
        XCTAssertFalse(mirror.hasKept)
        XCTAssertTrue(mirror.tutorialOn)
        XCTAssertEqual(mirror.clues, 0)
        XCTAssertEqual(mirror.hintLevel, 0)
        XCTAssertEqual(mirror.summary, "")
    }

    func testTheSharedRowsKeepEveryNameAndOrder() {
        let withHint: [[PuzzlePanelCommand]] = PuzzlePanelCommand.sharedRows(levelNumber: 1, tutorialOn: true,
                                                                             clues: 0, hasHint: true, levelCount: 100)
        XCTAssertEqual(withHint.count, 4)
        XCTAssertEqual(withHint[0].map(\.name), ["undo", "redo", "restart", "commit"])
        XCTAssertEqual(withHint[0].map(\.label), ["Undo", "Redo", "Restart", "Check"])
        XCTAssertEqual(withHint[1].map(\.name), ["hint", "previous-level", "next-level"])
        XCTAssertEqual(withHint[1].map(\.label), ["Hint", "Previous level", "Next level"])
        XCTAssertEqual(withHint[2].map(\.name), ["watch", "watch-step", "watch-stop"])
        XCTAssertEqual(withHint[2].map(\.label), ["Watch solution", "Watch step", "Stop watching"])
        XCTAssertEqual(withHint[3].map(\.name), ["tutorial", "clues"])
        XCTAssertEqual(withHint[3].map(\.label), ["Tutorial: on", "Clues: system"])
    }

    func testTheHintIsAbsentWithoutHints() {
        let rows: [[PuzzlePanelCommand]] = PuzzlePanelCommand.sharedRows(levelNumber: 1, tutorialOn: true, clues: 0,
                                                                         hasHint: false, levelCount: 100)
        XCTAssertEqual(rows[1].map(\.name), ["previous-level", "next-level"])
        for row in rows {
            XCTAssertFalse(row.contains { $0.effect == .hint })
            XCTAssertFalse(row.map(\.name).contains("hint"))
        }
        let with: [[PuzzlePanelCommand]] = PuzzlePanelCommand.sharedRows(levelNumber: 1, tutorialOn: true, clues: 0,
                                                                         hasHint: true, levelCount: 100)
        XCTAssertEqual(with[1][0].effect, .hint)
    }

    func testTheEffectsFollowTheState() {
        let first: [[PuzzlePanelCommand]] = PuzzlePanelCommand.sharedRows(levelNumber: 1, tutorialOn: true, clues: 0,
                                                                          hasHint: false, levelCount: 12)
        XCTAssertEqual(first[0][0].effect, .send("play.undo", []))
        XCTAssertEqual(first[0][3].effect, .send("play.commit", []))
        XCTAssertEqual(first[1][0].effect, .send("level.open", [1]), "previous stops at level 1")
        XCTAssertEqual(first[1][1].effect, .send("level.open", [2]))
        XCTAssertEqual(first[2][0].effect, .send("watch.start", [1]))
        XCTAssertEqual(first[3][0].effect, .send("settings.tutorial", [0]))
        XCTAssertEqual(first[3][1].effect, .send("settings.clues", [1]))
        let last: [[PuzzlePanelCommand]] = PuzzlePanelCommand.sharedRows(levelNumber: 12, tutorialOn: false,
                                                                         clues: 2, hasHint: false, levelCount: 12)
        XCTAssertEqual(last[1][0].effect, .send("level.open", [11]))
        XCTAssertEqual(last[1][1].effect, .send("level.open", [12]), "next stops at the level count")
        XCTAssertEqual(last[2][0].effect, .send("watch.start", [12]))
        XCTAssertEqual(last[3][0].label, "Tutorial: off")
        XCTAssertEqual(last[3][0].effect, .send("settings.tutorial", [1]))
        XCTAssertEqual(last[3][1].label, "Clues: off")
        XCTAssertEqual(last[3][1].effect, .send("settings.clues", [0]), "off wraps to system")
        let on: [[PuzzlePanelCommand]] = PuzzlePanelCommand.sharedRows(levelNumber: 5, tutorialOn: true, clues: 1,
                                                                       hasHint: true, levelCount: 100)
        XCTAssertEqual(on[3][1].label, "Clues: on")
        XCTAssertEqual(on[3][1].effect, .send("settings.clues", [2]))
    }

    func testTheScaffoldReadsTheMirror() {
        let mirror: PuzzleStatusMirror = PuzzleStatusMirror()
        mirror.levelNumber = 100
        mirror.tutorialOn = false
        let panel: PuzzlePanelScaffold = scaffold(mirror, identifier: { "rc." + $0 }, hasHint: true, tags: false,
                                                  levelCount: 100, views: views())
        let rows: [[PuzzlePanelCommand]] = panel.commandRows
        XCTAssertEqual(rows[1].map(\.name), ["hint", "previous-level", "next-level"])
        XCTAssertEqual(rows[1][2].effect, .send("level.open", [100]))
        XCTAssertEqual(rows[3][0].label, "Tutorial: off")
    }

    func testTheIdentifiersFollowTheOptions() {
        let prefixed: PuzzlePanelScaffold = scaffold(PuzzleStatusMirror(), identifier: { "ps." + $0 }, hasHint: true,
                                                     tags: false, levelCount: 100, views: views())
        XCTAssertEqual(prefixed.identifier("undo"), "ps.undo")
        XCTAssertEqual(prefixed.hostedViewIdentifiers, [], "untagged hosted views keep their own identifiers")
        let port: (String) -> String = { "experience.r03-g01.harmonic-helix." + $0 }
        let tagged: PuzzlePanelScaffold = scaffold(PuzzleStatusMirror(), identifier: port, hasHint: false, tags: true,
                                                   levelCount: 100, views: views())
        XCTAssertEqual(tagged.hostedViewIdentifiers, ["experience.r03-g01.harmonic-helix.guide",
                                                      "experience.r03-g01.harmonic-helix.input",
                                                      "experience.r03-g01.harmonic-helix.levels"])
        XCTAssertEqual(PuzzlePanelScaffold<EmptyView>.headerNames,
                       ["level", "moves", "status", "watch-position", "message"])
        XCTAssertEqual(PuzzlePanelScaffold<EmptyView>.readableWidth, 520)
    }

    func testEffectsReachTheirClosures() {
        var sent: [String] = []
        var values: [[Double]] = []
        var hints: Int = 0
        let panel: PuzzlePanelScaffold = scaffold(PuzzleStatusMirror(), identifier: { $0 }, hasHint: true,
                                                  tags: false, levelCount: 100, views: views(),
                                                  send: { (control: String, given: [Double]) in
                                                      sent.append(control)
                                                      values.append(given)
                                                  },
                                                  hint: { hints += 1 })
        panel.perform(.send("dial.turn", [0, 1]))
        panel.perform(.hint)
        XCTAssertEqual(sent, ["dial.turn"])
        XCTAssertEqual(values, [[0, 1]])
        XCTAssertEqual(hints, 1)
    }

    func testTheHostedViewsArePlacedInAWindow() {
        let hosted: [UIView] = views()
        let mirror: PuzzleStatusMirror = PuzzleStatusMirror()
        mirror.levelText = "Level 1 of 100"
        mirror.message = "Nothing to undo."
        let controller: UIHostingController = UIHostingController(
            rootView: scaffold(mirror, identifier: { "rc." + $0 }, hasHint: true, tags: true, levelCount: 100,
                               views: hosted))
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 1_200))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        controller.view.layoutIfNeeded()
        for view in hosted {
            XCTAssertTrue(view.isDescendant(of: window), "every hosted view is placed")
        }
        window.isHidden = true
    }
}
#endif
