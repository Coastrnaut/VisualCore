// PuzzleTimeStripTests — feature R03-G19-06, second lift (FR-R03G1906-004; contracts/shared.md §5): the strip shows the
// slots, the name and the two tick buttons it is given, each press calls the caller once with the slot or with −1 or 1,
// and it fits the usable width with rows of at least 44 points. SwiftUI exposes no view tree to a test, so the pieces
// are read from `body` by reflection.
#if os(iOS)
import SwiftUI
import UIKit
import XCTest
@testable import VisualCoreUI

@MainActor
final class PuzzleTimeStripTests: XCTestCase {
    /// The shown pieces of a strip's body, in order.
    @MainActor private struct Pieces {
        var strips: [PuzzleSlotStrip] = []
        var buttons: [PuzzlePanelButton] = []
        var texts: Int = 0

        init(of strip: PuzzleTimeStrip) { collect(strip.body, depth: 0) }

        private mutating func collect(_ value: Any, depth: Int) {
            if let strip = value as? PuzzleSlotStrip { strips.append(strip); return }
            if let button = value as? PuzzlePanelButton { buttons.append(button); return }
            if value is Text { texts += 1; return }
            guard depth < 40 else { return }
            for child in Mirror(reflecting: value).children { collect(child.value, depth: depth + 1) }
        }

        func press(_ index: Int) throws {
            let action: Any? = Mirror(reflecting: buttons[index]).descendant("action")
            try XCTUnwrap(action as? () -> Void, "the action of button \(index)")()
        }
    }

    /// What a strip called, in order: "slot 2" or "tick -1".
    @MainActor private final class Calls { var made: [String] = [] }

    private func strip(title: String?, slots count: Int, earlier: Bool = true, later: Bool = true,
                       calls: Calls = Calls()) -> PuzzleTimeStrip {
        let slots: [PuzzleSlot] = (0..<count).map { (index: Int) -> PuzzleSlot in
            PuzzleSlot(id: index, title: "\(index)", state: "free", isOn: false, isMarked: false, isFocused: false,
                       label: "Slot \(index)", value: "free")
        }
        return PuzzleTimeStrip(title: title, slots: slots, hasEarlier: earlier, hasLater: later, identifier: "t",
                               isOutlined: true, toggle: { calls.made.append("slot \($0)") },
                               moveTick: { calls.made.append("tick \($0)") })
    }

    private func size(_ strip: PuzzleTimeStrip, at typeSize: DynamicTypeSize = .large) -> CGSize {
        let host: UIHostingController = UIHostingController(rootView: strip.dynamicTypeSize(typeSize))
        return host.sizeThatFits(in: CGSize(width: 366, height: 4_000))
    }

    func testItShowsWhatItIsGiven() throws {
        let full: Pieces = Pieces(of: strip(title: "Pendulum 0", slots: 5))
        XCTAssertEqual(full.strips.count, 1)
        XCTAssertEqual(full.strips.first?.slots.map(\.id), [0, 1, 2, 3, 4])
        XCTAssertEqual(full.strips.first?.identifier, "t")
        XCTAssertEqual(full.strips.first?.isOutlined, true, "the outline is handed on")
        XCTAssertEqual(full.texts, 1, "the name")
        XCTAssertEqual(full.buttons.map(\.label), ["Earlier", "Later"])
        XCTAssertEqual(full.buttons.map(\.identifier), ["t.earlier", "t.later"])
        let bare: Pieces = Pieces(of: strip(title: nil, slots: 0))
        XCTAssertEqual(bare.strips.count, 0, "no strip without slots")
        XCTAssertEqual(bare.texts, 0, "no name")
        XCTAssertEqual(bare.buttons.map(\.label), ["Earlier", "Later"], "the tick buttons stay")
    }

    func testEachPressCallsOnce() throws {
        let calls: Calls = Calls()
        let pieces: Pieces = Pieces(of: strip(title: "Pendulum 0", slots: 3, calls: calls))
        XCTAssertEqual(calls.made, [], "nothing runs before a press")
        let slots: PuzzleSlotStrip = try XCTUnwrap(pieces.strips.first)
        slots.button(slots.slots[2], edge: 44, stacks: false).press()
        try pieces.press(0)
        try pieces.press(1)
        XCTAssertEqual(calls.made, ["slot 2", "tick -1", "tick 1"])
    }

    func testItFitsThePanelAndStacks() {
        for count in 2...8 {
            let shown: CGSize = size(strip(title: "Pendulum 0", slots: count))
            XCTAssertLessThanOrEqual(shown.width, 366, "\(count) slots")
            XCTAssertGreaterThanOrEqual(shown.height, 44 + 6 + 44, "\(count) slots: two rows")
        }
        let row: CGSize = size(strip(title: nil, slots: 0))
        XCTAssertGreaterThanOrEqual(row.height, 44)
        XCTAssertLessThan(row.height, 44 + 6 + 44, "one row without slots")
        let column: CGSize = size(strip(title: "Pendulum 0", slots: 8), at: .accessibility2)
        XCTAssertGreaterThanOrEqual(column.height, 10 * 44, "eight slots and two buttons in one column")
        XCTAssertLessThanOrEqual(column.width, 366)
    }
}
#endif
