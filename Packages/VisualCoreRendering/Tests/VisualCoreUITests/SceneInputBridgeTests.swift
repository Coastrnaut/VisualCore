// SceneInputBridgeTests — feature R03-G02-06 T-R03G0206-005 (agent B) (research D1; contracts/interaction.md, section
// "VisualCoreUI (iOS)"): two touches get pointer ids 1 and 2; releasing 1 gives the next touch 1; an id is stable
// for a touch's life; `SceneKeyCommands.make` gives one key command per table row with the row's input, modifier
// flags and title, arrows not mirrored, and `index(of:)` returns the row; `SceneAccessibility.grownFrame` grows a
// 10 × 10 frame to 44 × 44 about its centre and leaves a larger frame unchanged. Touch keys are plain `NSObject`s.
#if os(iOS)
import CoreGraphics
import UIKit
import VisualCoreExperience
import VisualCoreScenes
import XCTest
@testable import VisualCoreUI

/// A key-command target whose selector the tests name with `#selector` (no runtime string dispatch).
final class KeyCommandTarget: NSObject {
    /// Receives a key command; the tests only build commands that name it.
    @objc func handleKeyCommand(_ command: UIKeyCommand) {}
}

@MainActor
final class SceneInputBridgeTests: XCTestCase {
    /// The commands of the test key table.
    private enum Command: String, Sendable, Equatable {
        case next, previous, up, down, apply, undo, redo
    }

    /// A seven-row table covering no modifier, Shift, Command and Shift + Command.
    private let table: [SceneKeyBinding<Command>] = [
        SceneKeyBinding(input: "\t", modifiers: [], command: .next),
        SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previous),
        SceneKeyBinding(input: UIKeyCommand.inputRightArrow, modifiers: [], command: .up),
        SceneKeyBinding(input: UIKeyCommand.inputLeftArrow, modifiers: [], command: .down),
        SceneKeyBinding(input: "\r", modifiers: [], command: .apply),
        SceneKeyBinding(input: "z", modifiers: [.command], command: .undo),
        SceneKeyBinding(input: "z", modifiers: [.command, .shift], command: .redo),
    ]

    // MARK: ScenePointerIDs

    func testTwoTouchesGetOneAndTwo() {
        var ids = ScenePointerIDs()
        let a = NSObject(), b = NSObject()
        XCTAssertTrue(ids.isEmpty)
        XCTAssertEqual(ids.id(for: ObjectIdentifier(a)), 1)
        XCTAssertEqual(ids.id(for: ObjectIdentifier(b)), 2)
        XCTAssertEqual(ids.count, 2)
    }

    func testReleasedIDIsReusedBySmallestFirst() {
        var ids = ScenePointerIDs()
        let a = NSObject(), b = NSObject(), c = NSObject(), d = NSObject()
        _ = ids.id(for: ObjectIdentifier(a))
        _ = ids.id(for: ObjectIdentifier(b))
        ids.release(ObjectIdentifier(a))
        XCTAssertNil(ids.existingID(for: ObjectIdentifier(a)))
        XCTAssertEqual(ids.id(for: ObjectIdentifier(c)), 1, "the freed id 1 goes to the new touch")
        XCTAssertEqual(ids.id(for: ObjectIdentifier(d)), 3)
        XCTAssertEqual(ids.existingID(for: ObjectIdentifier(b)), 2, "the other touch keeps its id")
    }

    func testIDIsStableForTheTouchsLife() {
        var ids = ScenePointerIDs()
        let a = NSObject(), b = NSObject()
        let first: Int = ids.id(for: ObjectIdentifier(a))
        _ = ids.id(for: ObjectIdentifier(b))
        for _ in 0..<3 {
            XCTAssertEqual(ids.id(for: ObjectIdentifier(a)), first)
            XCTAssertEqual(ids.existingID(for: ObjectIdentifier(a)), first)
        }
        ids.release(ObjectIdentifier(NSObject()))   // releasing an unknown touch changes nothing
        XCTAssertEqual(ids.count, 2)
        ids.removeAll()
        XCTAssertTrue(ids.isEmpty)
        XCTAssertNil(ids.existingID(for: ObjectIdentifier(b)))
    }

    func testSmallestFreeID() {
        XCTAssertEqual(ScenePointerIDs.smallestFreeID([]), 1)
        XCTAssertEqual(ScenePointerIDs.smallestFreeID([1, 2, 3]), 4)
        XCTAssertEqual(ScenePointerIDs.smallestFreeID([2, 3]), 1)
        XCTAssertEqual(ScenePointerIDs.smallestFreeID([1, 3]), 2)
    }

    // MARK: SceneKeyCommands

    func testMakeGivesOneCommandPerRow() throws {
        let action: Selector = #selector(KeyCommandTarget.handleKeyCommand(_:))
        let keys: [UIKeyCommand] = SceneKeyCommands.make(table: table, action: action) { $0.rawValue }
        XCTAssertEqual(keys.count, table.count)
        for (row, key) in keys.enumerated() {
            let binding: SceneKeyBinding<Command> = table[row]
            XCTAssertEqual(key.input, binding.input, "row \(row)")
            XCTAssertEqual(key.modifierFlags, SceneKeyCommands.modifierFlags(binding.modifiers), "row \(row)")
            XCTAssertEqual(key.title, binding.command.rawValue, "row \(row)")
            XCTAssertEqual(key.action, action, "row \(row)")
            XCTAssertFalse(key.allowsAutomaticMirroring, "row \(row) is never mirrored")
            XCTAssertEqual(key.wantsPriorityOverSystemBehavior, binding.modifiers.isEmpty || binding.input == "\t",
                           "row \(row)")
            XCTAssertEqual(SceneKeyCommands.index(of: key), row)
            XCTAssertEqual(SceneKeyCommands.command(of: key, in: table), binding.command)
        }
        XCTAssertTrue(keys[2].wantsPriorityOverSystemBehavior, "arrows take priority")
        XCTAssertFalse(keys[5].wantsPriorityOverSystemBehavior, "command shortcuts keep the system's behaviour")
    }

    func testModifierFlags() {
        XCTAssertEqual(SceneKeyCommands.modifierFlags([]), [])
        XCTAssertEqual(SceneKeyCommands.modifierFlags([.shift]), [.shift])
        XCTAssertEqual(SceneKeyCommands.modifierFlags([.command]), [.command])
        XCTAssertEqual(SceneKeyCommands.modifierFlags([.shift, .command]), [.shift, .command])
    }

    func testIndexOfForeignCommandIsNil() {
        let action: Selector = #selector(KeyCommandTarget.handleKeyCommand(_:))
        let named = UIKeyCommand(title: "Other", action: action, input: "x", modifierFlags: [],
                                 propertyList: "next")
        XCTAssertNil(SceneKeyCommands.index(of: named))
        let negative = UIKeyCommand(title: "Other", action: action, input: "x", modifierFlags: [],
                                    propertyList: NSNumber(value: -1))
        XCTAssertNil(SceneKeyCommands.index(of: negative))
        let outside = UIKeyCommand(title: "Other", action: action, input: "x", modifierFlags: [],
                                   propertyList: NSNumber(value: table.count))
        XCTAssertEqual(SceneKeyCommands.index(of: outside), table.count)
        XCTAssertNil(SceneKeyCommands.command(of: outside, in: table), "a row outside the table has no command")
    }

    // MARK: grownFrame

    func testSmallFrameGrowsAboutItsCentre() {
        let grown: CGRect = SceneAccessibility.grownFrame(CGRect(x: 100, y: 200, width: 10, height: 10), minimum: 44)
        XCTAssertEqual(grown, CGRect(x: 83, y: 183, width: 44, height: 44))
        XCTAssertEqual(grown.midX, 105)
        XCTAssertEqual(grown.midY, 205)
    }

    func testLargeFrameIsUnchanged() {
        let large = CGRect(x: 5, y: 6, width: 60, height: 50)
        XCTAssertEqual(SceneAccessibility.grownFrame(large, minimum: 44), large)
        let exact = CGRect(x: 0, y: 0, width: 44, height: 44)
        XCTAssertEqual(SceneAccessibility.grownFrame(exact, minimum: 44), exact)
    }

    func testOneShortSideGrowsAlone() {
        let grown: CGRect = SceneAccessibility.grownFrame(CGRect(x: 0, y: 0, width: 100, height: 20), minimum: 44)
        XCTAssertEqual(grown, CGRect(x: 0, y: -12, width: 100, height: 44))
    }

    func testNonFiniteFramesAreUnchanged() {
        XCTAssertTrue(SceneAccessibility.grownFrame(.null, minimum: 44).isNull)
        XCTAssertTrue(SceneAccessibility.grownFrame(.infinite, minimum: 44).isInfinite)
        let nan = CGRect(x: CGFloat.nan, y: 0, width: 10, height: 10)
        XCTAssertTrue(SceneAccessibility.grownFrame(nan, minimum: 44).origin.x.isNaN)
        let small = CGRect(x: 0, y: 0, width: 10, height: 10)
        XCTAssertEqual(SceneAccessibility.grownFrame(small, minimum: .infinity), small)
        XCTAssertEqual(SceneAccessibility.grownFrame(small, minimum: 0), small)
    }

    func testGrownFrameWithinBoundsShiftsInside() {
        let bounds = CGSize(width: 400, height: 300)
        let corner: CGRect = SceneAccessibility.grownFrame(CGRect(x: 0, y: 0, width: 10, height: 10), minimum: 44,
                                                           within: bounds)
        XCTAssertEqual(corner, CGRect(x: 0, y: 0, width: 44, height: 44))
        let farCorner: CGRect = SceneAccessibility.grownFrame(CGRect(x: 395, y: 295, width: 5, height: 5),
                                                              minimum: 44, within: bounds)
        XCTAssertEqual(farCorner, CGRect(x: 356, y: 256, width: 44, height: 44))
        let middle: CGRect = SceneAccessibility.grownFrame(CGRect(x: 100, y: 200, width: 10, height: 10),
                                                           minimum: 44, within: bounds)
        XCTAssertEqual(middle, CGRect(x: 83, y: 183, width: 44, height: 44))
        let tiny: CGRect = SceneAccessibility.grownFrame(CGRect(x: 10, y: 10, width: 10, height: 10), minimum: 44,
                                                         within: CGSize(width: 30, height: 30))
        XCTAssertEqual(tiny, CGRect(x: -7, y: -7, width: 44, height: 44), "a view smaller than the target keeps centre")
    }
}
#endif

#if os(iOS)
/// `SceneTextSize` reads the shared HUD scale (R03-G02-06 T-005).
final class SceneTextSizeTests: XCTestCase {
    func testStepsAndTargetsFollowTheHUDScale() {
        XCTAssertEqual(SceneTextSize.step(.extraSmall), -3)
        XCTAssertEqual(SceneTextSize.step(.large), 0)
        XCTAssertEqual(SceneTextSize.step(.accessibilityExtraExtraExtraLarge), 8)
        XCTAssertEqual(SceneTextSize.step(.unspecified), 0)
        XCTAssertEqual(SceneTextSize.minimumTarget(for: .large), HUDScale.minimumTarget)
        XCTAssertGreaterThan(SceneTextSize.minimumTarget(for: .accessibilityExtraExtraExtraLarge),
                             HUDScale.minimumTarget)
    }
}
#endif
