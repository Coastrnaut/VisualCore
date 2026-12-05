// SceneInputHostTests — feature R03-G05-06 T-R03G0506-007 (agent C) (research D9; contracts/interaction.md, section
// "VisualCoreUI"): pointer ids are the smallest free ≥ 1 and released on end or cancel; events carry view points and
// the touch timestamps, oldest first (synthetic touches through the internal entry
// `events(locations:phase:timestamps:keys:)`, keyed by plain `NSObject`s); `refresh` updates the elements in place
// (same objects) when ids, kinds and actions are unchanged and rebuilds them otherwise; the container's "Reset view"
// follows `showsResetView`; trailing elements are republished only when they change; `elementID(for:)` maps an
// element identity to its id and nil otherwise; `start`/`stop` add and remove both observers (on a private centre).
#if os(iOS)
import CoreGraphics
import UIKit
import VisualCoreMath
import VisualCoreScenes
import XCTest
@testable import VisualCoreUI

@MainActor
final class SceneInputHostTests: XCTestCase {
    // MARK: Fixtures

    /// One element of a test model.
    private func entry(_ id: Int, label: String = "Item", value: String = "0", kind: ControlKind = .adjustable,
                       actions: [String] = [], hidden: Bool = false, x: Double = 10) -> SceneElement {
        SceneElement(id: id, label: label, value: value, kind: kind, actions: actions, hint: nil,
                     frame: hidden ? SceneFrame(x: 0, y: 0, width: 0, height: 0)
                                   : SceneFrame(x: x, y: 20, width: 44, height: 44),
                     isHidden: hidden)
    }

    /// A container view of 320 × 480 points.
    private func makeView() -> UIView {
        UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
    }

    /// The events of synthetic touches `keys` at `points` with `times`.
    private func events(_ host: SceneInputHost, _ phase: PointerPhase, _ keys: [NSObject], _ points: [CGPoint],
                        _ times: [Double]) -> [PointerEvent] {
        host.events(locations: points, phase: phase, timestamps: times, keys: keys.map { ObjectIdentifier($0) })
    }

    // MARK: Touches

    func testPointerIDsAreSmallestFreeAndReleasedOnEnd() {
        let host = SceneInputHost()
        let a = NSObject(), b = NSObject(), c = NSObject()
        let p = CGPoint(x: 5, y: 5), q = CGPoint(x: 50, y: 5)
        XCTAssertFalse(host.hasTouches)
        XCTAssertEqual(events(host, .began, [a, b], [p, q], [1, 2]).map(\.id), [1, 2])
        XCTAssertEqual(host.touchCount, 2)
        XCTAssertEqual(events(host, .moved, [a], [q], [3]).map(\.id), [1], "an id is stable for the touch's life")
        XCTAssertEqual(events(host, .ended, [a], [q], [4]).map(\.id), [1], "the end event still carries the id")
        XCTAssertEqual(host.touchCount, 1)
        XCTAssertEqual(events(host, .began, [c], [p], [5]).map(\.id), [1], "the freed id 1 goes to the new touch")
        XCTAssertEqual(events(host, .cancelled, [b, c], [q, p], [6, 6]).map(\.id), [1, 2])
        XCTAssertFalse(host.hasTouches, "cancel frees the ids")
    }

    func testUnknownTouchGivesNoEventUnlessItBegins() {
        let host = SceneInputHost()
        let a = NSObject()
        let p = CGPoint(x: 1, y: 1)
        XCTAssertTrue(events(host, .moved, [a], [p], [1]).isEmpty)
        XCTAssertTrue(events(host, .ended, [a], [p], [1]).isEmpty)
        XCTAssertTrue(events(host, .cancelled, [a], [p], [1]).isEmpty)
        XCTAssertFalse(host.hasTouches)
        XCTAssertEqual(events(host, .began, [a], [p], [2]).map(\.id), [1])
        XCTAssertEqual(events(host, .began, [a], [p], [3]).map(\.id), [1], "a second began keeps the id")
        host.removeAllTouches()
        XCTAssertFalse(host.hasTouches)
        XCTAssertTrue(events(host, .moved, [a], [p], [4]).isEmpty, "a forgotten touch gives no event")
    }

    func testEventsCarryViewPointsAndTimestampsOldestFirst() {
        let host = SceneInputHost()
        let a = NSObject(), b = NSObject()
        let result: [PointerEvent] = events(host, .began, [a, b], [CGPoint(x: 30.5, y: 40), CGPoint(x: 7, y: 9.25)],
                                            [12.5, 12.25])
        XCTAssertEqual(result, [
            PointerEvent(id: 1, phase: .began, location: Vec2(7, 9.25), timestamp: 12.25),
            PointerEvent(id: 2, phase: .began, location: Vec2(30.5, 40), timestamp: 12.5),
        ], "the older touch comes first and gets id 1")
    }

    func testTiesOrderByHeldIDThenPosition() {
        let host = SceneInputHost()
        let a = NSObject(), b = NSObject(), c = NSObject()
        let left = CGPoint(x: 10, y: 50), right = CGPoint(x: 90, y: 50), lower = CGPoint(x: 10, y: 80)
        // Same timestamp, no ids yet: x, then y.
        XCTAssertEqual(events(host, .began, [c, b, a], [lower, right, left], [1, 1, 1]).map(\.location),
                       [Vec2(10, 50), Vec2(10, 80), Vec2(90, 50)])
        // a holds 1, c holds 2, b holds 3; at one timestamp the held ids order the events whatever the positions.
        XCTAssertEqual(events(host, .moved, [b, c, a], [left, left, right], [2, 2, 2]).map(\.id), [1, 2, 3])
    }

    func testRealTouchEntryWithNoTouchesGivesNothing() {
        let host = SceneInputHost()
        XCTAssertTrue(host.events(for: [], phase: .began, in: makeView()).isEmpty)
        XCTAssertFalse(host.hasTouches)
    }

    // MARK: Accessibility refresh

    func testRefreshBuildsVisibleElementsAndReturnsTheirIDs() {
        let host = SceneInputHost()
        let view = makeView()
        let model: [SceneElement] = [entry(0), entry(1, hidden: true), entry(2, x: 80)]
        let ids: [Int] = host.refresh(model: model, showsResetView: false, in: view) { _, _ in }
        XCTAssertEqual(ids, [0, 2], "hidden entries are left out")
        XCTAssertEqual(host.elementIDs, [0, 2])
        XCTAssertEqual(host.elementModel, model)
        XCTAssertEqual(host.objectElements.count, 2)
        XCTAssertEqual(view.accessibilityElements?.count, 2)
        XCTAssertEqual(host.objectElements[1].accessibilityFrameInContainerSpace,
                       CGRect(x: 80, y: 20, width: 44, height: 44))
    }

    func testSameShapeUpdatesInPlace() {
        let host = SceneInputHost()
        let view = makeView()
        host.refresh(model: [entry(0), entry(1, x: 80)], showsResetView: false, in: view) { _, _ in }
        let before: [ObjectIdentifier] = host.objectElements.map { ObjectIdentifier($0) }
        let changed: [SceneElement] = [entry(0, label: "Dial", value: "3", x: 15), entry(1, x: 80)]
        XCTAssertEqual(host.refresh(model: changed, showsResetView: false, in: view) { _, _ in }, [0, 1])
        XCTAssertEqual(host.objectElements.map { ObjectIdentifier($0) }, before, "the same objects, updated")
        XCTAssertEqual(host.objectElements[0].accessibilityLabel, "Dial")
        XCTAssertEqual(host.objectElements[0].accessibilityValue, "3")
        XCTAssertEqual(host.objectElements[0].accessibilityFrameInContainerSpace,
                       CGRect(x: 15, y: 20, width: 44, height: 44))
        XCTAssertEqual(host.elementModel, changed)
    }

    func testChangedIDsKindsOrActionsRebuild() {
        let host = SceneInputHost()
        let view = makeView()
        host.refresh(model: [entry(0), entry(1)], showsResetView: false, in: view) { _, _ in }
        let variants: [[SceneElement]] = [
            [entry(0), entry(2)],                                   // another id
            [entry(0), entry(2, kind: .button)],                    // another kind
            [entry(0), entry(2, kind: .button, actions: ["Undo"])], // other actions
            [entry(0)],                                             // fewer elements
        ]
        for (index, model) in variants.enumerated() {
            let before: [UIAccessibilityElement] = host.objectElements   // held, so no address is reused
            host.refresh(model: model, showsResetView: false, in: view) { _, _ in }
            let reused: Bool = host.objectElements.contains { (new: UIAccessibilityElement) -> Bool in
                before.contains { $0 === new }
            }
            XCTAssertFalse(reused, "variant \(index) makes new elements")
            XCTAssertEqual(host.elementIDs, model.map(\.id), "variant \(index)")
            XCTAssertEqual(view.accessibilityElements?.count, model.count, "variant \(index)")
        }
    }

    func testElementActionsReachPerform() throws {
        let host = SceneInputHost()
        let view = makeView()
        var calls: [String] = []
        host.refresh(model: [entry(4)], showsResetView: false, in: view) { (id: Int, action: ControlAction) in
            calls.append("\(id) \(action)")
        }
        let element: UIAccessibilityElement = try XCTUnwrap(host.objectElements.first)
        element.accessibilityIncrement()
        XCTAssertTrue(element.accessibilityActivate())
        XCTAssertEqual(calls, ["4 increment", "4 activate"])
    }

    func testResetViewFollowsShowsResetView() throws {
        let host = SceneInputHost()
        let view = makeView()
        var calls: [String] = []
        let perform: @MainActor (Int, ControlAction) -> Void = { (id: Int, action: ControlAction) in
            calls.append("\(id) \(action)")
        }
        host.refresh(model: [entry(0)], showsResetView: false, in: view, perform: perform)
        XCTAssertTrue((view.accessibilityCustomActions ?? []).isEmpty, "no reset view at the authored view")
        XCTAssertFalse(host.showsResetView)
        host.refresh(model: [entry(0)], showsResetView: true, in: view, perform: perform)
        let action: UIAccessibilityCustomAction = try XCTUnwrap(view.accessibilityCustomActions?.first)
        XCTAssertEqual(action.name, SceneAccessibility.resetViewName)
        XCTAssertTrue(host.showsResetView)
        XCTAssertEqual(action.actionHandler?(action), true)
        XCTAssertEqual(calls, ["\(SceneAccessibility.resetViewID) resetView"])
        host.refresh(model: [entry(0)], showsResetView: false, in: view, perform: perform)
        XCTAssertTrue((view.accessibilityCustomActions ?? []).isEmpty)
    }

    func testTrailingElementsFollowAndRepublishOnlyWhenChanged() throws {
        let host = SceneInputHost()
        let view = makeView()
        let parts: [UIAccessibilityElement] = SceneInputHost.staticTextElements(
            for: [entry(100, label: "Node 1")], in: view)
        XCTAssertEqual(parts.first?.accessibilityLabel, "Node 1")
        XCTAssertEqual(parts.first?.accessibilityTraits, .staticText)
        host.refresh(model: [entry(0)], showsResetView: false, in: view, trailing: parts) { _, _ in }
        let published: [Any] = try XCTUnwrap(view.accessibilityElements)
        XCTAssertEqual(published.count, 2)
        XCTAssertTrue(published[0] as AnyObject === host.objectElements[0])
        XCTAssertTrue(published[1] as AnyObject === parts[0])
        // Unchanged model and the same trailing objects: nothing is republished.
        view.accessibilityElements = []
        host.refresh(model: [entry(0)], showsResetView: false, in: view, trailing: parts) { _, _ in }
        XCTAssertEqual(view.accessibilityElements?.count, 0)
        // Unchanged model, new trailing objects: republished.
        let rebuilt: [UIAccessibilityElement] = SceneInputHost.staticTextElements(
            for: [entry(100, label: "Node 1"), entry(101, label: "Node 2")], in: view)
        host.refresh(model: [entry(0)], showsResetView: false, in: view, trailing: rebuilt) { _, _ in }
        XCTAssertEqual(view.accessibilityElements?.count, 3)
    }

    func testElementIDMapsIdentityAndNilOtherwise() {
        let host = SceneInputHost()
        let view = makeView()
        host.refresh(model: [entry(3), entry(7, x: 80)], showsResetView: false, in: view) { _, _ in }
        XCTAssertEqual(host.elementID(for: ObjectIdentifier(host.objectElements[0])), 3)
        XCTAssertEqual(host.elementID(for: ObjectIdentifier(host.objectElements[1])), 7)
        XCTAssertNil(host.elementID(for: nil))
        XCTAssertNil(host.elementID(for: ObjectIdentifier(NSObject())))
    }

    // MARK: Observers

    func testStartAndStopAddAndRemoveBothObservers() {
        let center = NotificationCenter()
        let host = SceneInputHost(center: center)
        var focused: [ObjectIdentifier?] = []
        var resigned: Int = 0
        XCTAssertFalse(host.isObserving)
        host.start(onFocus: { focused.append($0) }, onResign: { resigned += 1 })
        XCTAssertTrue(host.isObserving)
        let element = NSObject()
        center.post(name: UIAccessibility.elementFocusedNotification, object: nil,
                    userInfo: [UIAccessibility.focusedElementUserInfoKey: element])
        center.post(name: UIAccessibility.elementFocusedNotification, object: nil, userInfo: nil)
        XCTAssertEqual(focused, [ObjectIdentifier(element), nil])
        center.post(name: UIApplication.willResignActiveNotification, object: nil)
        XCTAssertEqual(resigned, 0, "no touch down: nothing to cancel")
        _ = events(host, .began, [NSObject()], [CGPoint(x: 1, y: 1)], [1])
        center.post(name: UIApplication.willResignActiveNotification, object: nil)
        XCTAssertEqual(resigned, 1)
        host.start(onFocus: { focused.append($0) }, onResign: { resigned += 1 })   // a second start: one observer
        center.post(name: UIApplication.willResignActiveNotification, object: nil)
        XCTAssertEqual(resigned, 2)
        host.stop()
        XCTAssertFalse(host.isObserving)
        center.post(name: UIAccessibility.elementFocusedNotification, object: nil,
                    userInfo: [UIAccessibility.focusedElementUserInfoKey: element])
        center.post(name: UIApplication.willResignActiveNotification, object: nil)
        XCTAssertEqual(focused.count, 2, "stopped: no focus callback")
        XCTAssertEqual(resigned, 2, "stopped: no resign callback")
        host.stop()   // stopping twice changes nothing
        XCTAssertFalse(host.isObserving)
    }
}
#endif
