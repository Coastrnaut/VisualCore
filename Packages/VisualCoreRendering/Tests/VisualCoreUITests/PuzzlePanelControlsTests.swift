// PuzzlePanelControlsTests — feature R03-G03-10, task T-R03G0310-029: the shared panel row stacks exactly at the
// accessibility text sizes, and the panel button keeps its label, identifier and visible title and lays out at least
// 44 by 44 points.
#if os(iOS)
import SwiftUI
import UIKit
import XCTest
@testable import VisualCoreUI

@MainActor
final class PuzzlePanelControlsTests: XCTestCase {
    func testTheRowStacksOnlyAtAccessibilitySizes() {
        for size in DynamicTypeSize.allCases {
            XCTAssertEqual(PuzzlePanelRow<EmptyView>.stacks(at: size), size.isAccessibilitySize, "\(size)")
        }
        XCTAssertFalse(PuzzlePanelRow<EmptyView>.stacks(at: .large))
        XCTAssertTrue(PuzzlePanelRow<EmptyView>.stacks(at: .accessibility1))
    }

    func testTheButtonKeepsItsTexts() {
        let plain: PuzzlePanelButton = PuzzlePanelButton("Undo", identifier: "ps.undo") {}
        XCTAssertEqual(plain.label, "Undo")
        XCTAssertEqual(plain.identifier, "ps.undo")
        XCTAssertNil(plain.title)
        XCTAssertEqual(plain.shownTitle, "Undo")
        let titled: PuzzlePanelButton = PuzzlePanelButton("Turn prism 1 forward", identifier: "ps.prism.0.plus",
                                                          title: "+") {}
        XCTAssertEqual(titled.shownTitle, "+")
        XCTAssertEqual(titled.label, "Turn prism 1 forward")
    }

    func testTheButtonIsAtLeastFortyFourPoints() {
        let host: UIHostingController = UIHostingController(rootView: PuzzlePanelButton("+", identifier: "t") {})
        let size: CGSize = host.sizeThatFits(in: CGSize(width: 400, height: 400))
        XCTAssertGreaterThanOrEqual(size.width, 44)
        XCTAssertGreaterThanOrEqual(size.height, 44)
    }

    func testARowLaysOutBothWays() {
        let row: PuzzlePanelRow = PuzzlePanelRow {
            PuzzlePanelButton("A", identifier: "a") {}
            PuzzlePanelButton("B", identifier: "b") {}
        }
        let wide: UIHostingController = UIHostingController(rootView: row.environment(\.dynamicTypeSize, .large))
        let tall: UIHostingController = UIHostingController(rootView: row.environment(\.dynamicTypeSize,
                                                                                         .accessibility2))
        let bounds: CGSize = CGSize(width: 1_000, height: 1_000)
        let horizontal: CGSize = wide.sizeThatFits(in: bounds)
        let vertical: CGSize = tall.sizeThatFits(in: bounds)
        XCTAssertGreaterThan(horizontal.width, horizontal.height, "side by side")
        XCTAssertGreaterThan(vertical.height, vertical.width * 0.9, "stacked")
    }
}
#endif
