// PuzzleSlotStripTests — feature R03-G19-06, task T-R03G1906-009 (FR-R03G1906-004, SC-003; contracts/shared.md §3): the
// shared slot strip breaks its rows as the contract's table says, every button is at least 44 by 44 points and overlaps
// no other, one press runs the action once, the texts are the caller's, an accessibility text size gives one column,
// and symbols change neither the cell nor the words.
#if os(iOS)
import SwiftUI
import UIKit
import XCTest
@testable import VisualCoreUI

@MainActor
final class PuzzleSlotStripTests: XCTestCase {
    /// The width that `PuzzlePanelScaffold` leaves on a 390-point window.
    private static let usable: CGFloat = 366

    /// The frames that hosted buttons reported, by slot index.
    @MainActor private final class Frames {
        var bySlot: [Int: CGRect] = [:]
    }

    private func slots(_ count: Int, symbols: [Int: [String]] = [:]) -> [PuzzleSlot] {
        (0..<count).map { (index: Int) -> PuzzleSlot in
            let held: Bool = index.isMultiple(of: 2)
            return PuzzleSlot(id: index, title: "\(index)", state: held ? "held" : "free", isOn: held,
                              isMarked: index == 1, isFocused: index == 0, label: "Slot \(index)",
                              value: held ? "held" : "free, next", symbols: symbols[index] ?? [])
        }
    }

    /// The size of the real strip in the usable width at a text size.
    private func size(of slots: [PuzzleSlot], at typeSize: DynamicTypeSize = .large) -> CGSize {
        let strip: PuzzleSlotStrip = PuzzleSlotStrip(slots: slots, identifier: "t") { _ in }
        let host: UIHostingController = UIHostingController(rootView: strip.dynamicTypeSize(typeSize))
        return host.sizeThatFits(in: CGSize(width: Self.usable, height: 4_000))
    }

    /// The frames of the strip's own buttons in its own arrangement, hosted in a window of the usable width. The strip
    /// cannot report frames itself, so the test puts the same two pieces together that `body` does.
    private func frames(of slots: [PuzzleSlot], at typeSize: DynamicTypeSize = .large) throws -> [CGRect] {
        let strip: PuzzleSlotStrip = PuzzleSlotStrip(slots: slots, identifier: "t") { _ in }
        let stacks: Bool = PuzzlePanelRow<EmptyView>.stacks(at: typeSize)
        let layout: AnyLayout = PuzzleSlotStrip.arrangement(stacks: stacks, grid: PuzzleSlotGrid(cell: 44))
        let seen: Frames = Frames()
        let content: some View = layout {
            ForEach(slots) { slot in
                strip.button(slot, edge: 44, stacks: stacks)
                    .onGeometryChange(for: CGRect.self) { (proxy: GeometryProxy) -> CGRect in
                        proxy.frame(in: .global)
                    } action: { (frame: CGRect) in
                        seen.bySlot[slot.id] = frame
                    }
            }
        }
        .dynamicTypeSize(typeSize)
        let host: UIHostingController = UIHostingController(rootView: content)
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: Self.usable, height: 1_200))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        host.view.layoutIfNeeded()
        // The reports arrive after the layout, on a later turn of the run loop: a bounded number of turns.
        for _ in 0..<100 where seen.bySlot.count < slots.count {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01))
        }
        return try slots.map { (slot: PuzzleSlot) -> CGRect in
            try XCTUnwrap(seen.bySlot[slot.id], "slot \(slot.id) of \(slots.count) reports its frame")
        }
    }

    private func assertLargeAndApart(_ frames: [CGRect], _ name: String) {
        for (index, frame) in frames.enumerated() {
            XCTAssertGreaterThanOrEqual(frame.width, 44, "\(name) slot \(index)")
            XCTAssertGreaterThanOrEqual(frame.height, 44, "\(name) slot \(index)")
            for other in frames[(index + 1)...] {
                let shared: CGRect = frame.intersection(other)
                let area: CGFloat = shared.isNull ? 0 : shared.width * shared.height
                XCTAssertLessThan(area, 0.01, "\(name) slot \(index) overlaps another")
            }
        }
    }

    func testColumnsForEveryCount() {
        // Rows: cell edge and width; values: the columns of 2, 3, … 8 cells, worked out by hand.
        let table: [(cell: CGFloat, width: CGFloat, columns: [Int])] = [
            (44, 296, [2, 3, 4, 5, 6, 4, 4]),
            (44, 351, [2, 3, 4, 5, 6, 7, 4]),
            (44, 366, [2, 3, 4, 5, 6, 7, 8]),
            (52, 296, [2, 3, 4, 5, 3, 4, 4]),
            (52, 351, [2, 3, 4, 5, 6, 4, 4]),
            (52, 366, [2, 3, 4, 5, 6, 7, 4]),
            (60, 296, [2, 3, 4, 3, 3, 4, 4]),
            (60, 351, [2, 3, 4, 5, 3, 4, 4]),
            (60, 366, [2, 3, 4, 5, 6, 4, 4])
        ]
        for row in table {
            for (offset, expected) in row.columns.enumerated() {
                let count: Int = offset + 2
                XCTAssertEqual(PuzzleSlotGrid.columns(count: count, width: row.width, cell: row.cell), expected,
                               "\(count) cells of \(row.cell) in \(row.width)")
            }
        }
        for count in 2...8 {
            XCTAssertEqual(PuzzleSlotGrid.columns(count: count, width: 1, cell: 44), 1, "a tiny width")
            XCTAssertEqual(PuzzleSlotGrid.columns(count: count, width: 0, cell: 44), 1, "no width")
            XCTAssertEqual(PuzzleSlotGrid.columns(count: count, width: .infinity, cell: 44), count, "no limit")
        }
        XCTAssertEqual(PuzzleSlotGrid(cell: 10).cell, 44, "a small cell is raised")
        XCTAssertEqual(PuzzleSlotGrid(cell: 60).cell, 60)
    }

    func testButtonsAreLargeAndDoNotOverlap() throws {
        for count in 2...8 {
            let slots: [PuzzleSlot] = slots(count)
            let strip: CGSize = size(of: slots)
            XCTAssertEqual(strip.width, CGFloat(count) * 44, accuracy: 0.5, "\(count) slots in one row")
            XCTAssertEqual(strip.height, 44, accuracy: 0.5, "\(count) slots in one row")
            let frames: [CGRect] = try frames(of: slots)
            assertLargeAndApart(frames, "L \(count)")
            for (left, right) in zip(frames, frames.dropFirst()) {
                XCTAssertEqual(left.minY, right.minY, accuracy: 0.01, "one row")
                XCTAssertEqual(right.minX - left.minX, 44, accuracy: 0.01, "in order, without gaps")
            }
        }
        XCTAssertEqual(size(of: slots(8)).width, 352, accuracy: 0.5)
    }

    func testOneActionPerPress() {
        var pressed: [Int] = []
        let slots: [PuzzleSlot] = slots(8)
        let strip: PuzzleSlotStrip = PuzzleSlotStrip(slots: slots, identifier: "t") { pressed.append($0) }
        XCTAssertEqual(pressed, [], "nothing runs before a press")
        for slot in slots {
            strip.button(slot, edge: 44, stacks: false).press()
        }
        XCTAssertEqual(pressed, [0, 1, 2, 3, 4, 5, 6, 7])
        strip.button(slots[3], edge: 44, stacks: true).press()
        XCTAssertEqual(pressed, [0, 1, 2, 3, 4, 5, 6, 7, 3], "again once, also in a column")
    }

    func testLabelsValuesAndIdentifiers() {
        let slots: [PuzzleSlot] = slots(3)
        let identifier: String = "experience.r03-g19.pendulum-timeglass.slots"
        let strip: PuzzleSlotStrip = PuzzleSlotStrip(slots: slots, identifier: identifier) { _ in }
        XCTAssertEqual(strip.slots, slots)
        XCTAssertEqual(strip.identifier, identifier)
        XCTAssertFalse(strip.isOutlined, "no outline unless asked for")
        let buttons: [PuzzleSlotButton] = slots.map { strip.button($0, edge: 44, stacks: false) }
        XCTAssertEqual(buttons.map(\.identifier), [identifier + ".slot-0", identifier + ".slot-1",
                                                   identifier + ".slot-2"])
        XCTAssertEqual(buttons.map(\.slot.label), ["Slot 0", "Slot 1", "Slot 2"])
        XCTAssertEqual(buttons.map(\.slot.value), ["held", "free, next", "held"])
        XCTAssertEqual(buttons.map(\.isOutlined), [false, false, false])
        let outlined: PuzzleSlotStrip = PuzzleSlotStrip(slots: slots, identifier: "t", isOutlined: true) { _ in }
        XCTAssertTrue(outlined.isOutlined)
        XCTAssertTrue(outlined.button(slots[0], edge: 44, stacks: false).isOutlined, "the outline reaches a button")
    }

    func testOneColumnAtAnAccessibilitySize() throws {
        let slots: [PuzzleSlot] = slots(8)
        let frames: [CGRect] = try frames(of: slots, at: .accessibility2)
        assertLargeAndApart(frames, "column")
        for (upper, lower) in zip(frames, frames.dropFirst()) {
            XCTAssertEqual(upper.minX, lower.minX, accuracy: 0.01, "one column")
            XCTAssertGreaterThanOrEqual(lower.minY, upper.maxY - 0.01, "in order")
        }
        let strip: CGSize = size(of: slots, at: .accessibility2)
        XCTAssertGreaterThanOrEqual(strip.height, 8 * 44)
        XCTAssertLessThan(strip.height, 4_000, "the column is as high as its buttons, not as the space")
        XCTAssertLessThanOrEqual(strip.width, Self.usable)
    }

    func testSymbolsKeepTheCell() throws {
        XCTAssertEqual(slots(1)[0].symbols, [], "none given")
        let bare: PuzzleSlot = PuzzleSlot(id: 0, title: "0", state: "held", isOn: true, isMarked: false,
                                          isFocused: false, label: "Slot 0", value: "held")
        XCTAssertEqual(bare.symbols, [], "none by default")
        let unknown: String = "no.such.symbol"
        XCTAssertNil(UIImage(systemName: unknown), "the name is unknown")
        XCTAssertNotNil(UIImage(systemName: "lock.fill"))
        XCTAssertNotNil(UIImage(systemName: "star.fill"))
        XCTAssertEqual(PuzzleSlotFace.known(["lock.fill", unknown, "star.fill"]), ["lock.fill", "star.fill"])

        let plain: [PuzzleSlot] = slots(8)
        let marked: [PuzzleSlot] = slots(8, symbols: [2: ["lock.fill", "star.fill"], 5: [unknown]])
        XCTAssertEqual(marked[2].symbols, ["lock.fill", "star.fill"])
        XCTAssertEqual(marked[5].symbols, [unknown])
        let strip: CGSize = size(of: marked)
        XCTAssertEqual(strip.width, 352, accuracy: 0.5, "one row")
        XCTAssertEqual(strip.height, 44, accuracy: 0.5, "one row")
        let frames: [CGRect] = try frames(of: marked)
        for (index, frame) in frames.enumerated() {
            XCTAssertEqual(frame.width, 44, accuracy: 0.01, "slot \(index)")
            XCTAssertEqual(frame.height, 44, accuracy: 0.01, "slot \(index)")
        }
        XCTAssertEqual(marked.map(\.label), plain.map(\.label), "the label stays the caller's")
        XCTAssertEqual(marked.map(\.value), plain.map(\.value), "the value stays the caller's")

        // SwiftUI builds its accessibility tree only while an assistive client runs, so a test host may expose none.
        // The line says which case ran; where the tree exists, the symbols must have added no element to it.
        let exposed: [String] = exposedLabels(of: marked)
        print("PROBE slot-strip-exposed-labels \(exposed.count)")
        if !exposed.isEmpty { XCTAssertEqual(exposed, marked.map(\.label)) }
    }

    /// The labels of the accessibility elements that the hosted strip exposes, in order; empty without a tree.
    private func exposedLabels(of slots: [PuzzleSlot]) -> [String] {
        let strip: PuzzleSlotStrip = PuzzleSlotStrip(slots: slots, identifier: "t") { _ in }
        let host: UIHostingController = UIHostingController(rootView: strip)
        let window: UIWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: Self.usable, height: 200))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        host.view.layoutIfNeeded()
        var found: [String] = []
        func visit(_ object: NSObject) {
            if object.isAccessibilityElement { found.append(object.accessibilityLabel ?? "") }
            let count: Int = object.accessibilityElementCount()
            if count != NSNotFound, count > 0 {
                for index in 0..<count {
                    if let element: NSObject = object.accessibilityElement(at: index) as? NSObject { visit(element) }
                }
            } else if let view: UIView = object as? UIView {
                view.subviews.forEach { visit($0) }
            }
        }
        visit(host.view)
        return found
    }
}
#endif
