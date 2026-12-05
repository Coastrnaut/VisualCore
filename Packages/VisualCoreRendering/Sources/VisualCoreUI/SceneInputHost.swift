// SceneInputHost.swift — feature R03-G05-06 T-R03G0506-007/008 (agent C) (research D9; contracts/interaction.md,
// section "VisualCoreUI"). The UIKit plumbing the scene games' input views repeated, lifted so no game copies it
// (owner ruling 2026-12-03). It serves `HarmonicArchipelagoInputView`, `PrismSymphonyInputView`,
// `RippleClockworkInputView` and `HarmonicHelixInputView` (and Color Alchemy Spires' view of this feature):
//
// - Touches: `events(for:phase:in:)` turns `UITouch`es into `PointerEvent`s in view points with `UITouch.timestamp`
//   (never a clock read), oldest first (ties by pointer id, then position). A new touch gets the smallest id ≥ 1 not
//   held by another live touch (`ScenePointerIDs`), stable for its life and freed on end or cancel; a move, end or
//   cancel of a touch never seen began gives no event.
// - Observers: `start(onFocus:onResign:)` and `stop()` own the accessibility-focus and resign-active observers; only
//   the focused element's identity crosses into the main-actor block, and resigning active is reported only while a
//   touch is down.
// - Accessibility: `refresh(model:showsResetView:in:trailing:perform:)` applies a `[SceneElement]` model to the view:
//   the container's "Reset view" custom action follows `showsResetView`; an unchanged model changes nothing; a model
//   whose visible ids, kinds and named actions are unchanged updates the existing UIKit elements in place (labels,
//   values, hints, frames; VoiceOver keeps its focus); any other model makes new elements, sets the view's
//   `accessibilityElements` (the object elements, then `trailing`) and posts a layout change. `elementID(for:)` maps a
//   focused element's identity to its control id.
//
// Each game's view keeps its command dispatch, key titles, element model and outputs.
#if os(iOS)
import CoreGraphics
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreScenes

/// The touch, observer and accessibility plumbing of one scene input view (see the file header). The view owns one
/// host, hands it its touches, starts it on entering a window and stops it on leaving, and refreshes it with its
/// element model.
///
/// Cost: O(t log t) per touch batch of t touches; O(n + a) per accessibility refresh for n elements and a named
/// actions. Deterministic: the same touches, models and calls give the same events, ids, elements and callbacks, in
/// the same order.
@MainActor
public final class SceneInputHost {
    /// Live touches (by an opaque key: the touch's identity) and their pointer ids.
    private var pointerIDs: ScenePointerIDs = ScenePointerIDs()

    /// The notification centre the observers are added to (`.default`; tests pass their own).
    private let center: NotificationCenter
    /// The accessibility-focus observer, nil while stopped.
    private var focusToken: (any NSObjectProtocol)?
    /// The resign-active observer, nil while stopped.
    private var resignToken: (any NSObjectProtocol)?
    /// Called with the focused element's identity (nil when none) while started.
    private var onFocus: ((ObjectIdentifier?) -> Void)?
    /// Called when the app resigns active while a touch is down, while started.
    private var onResign: (() -> Void)?

    /// The element model of the last applied refresh: one entry per control, hidden entries included, in model
    /// order; empty before the first.
    ///
    /// Range: any model. Cost: O(1). Deterministic.
    public private(set) var elementModel: [SceneElement] = []

    /// The UIKit elements of the visible entries of `elementModel`, in model order.
    ///
    /// Range: one per visible entry. Cost: O(1). Deterministic.
    public private(set) var objectElements: [UIAccessibilityElement] = []

    /// The control id of each element of `objectElements`, in the same order.
    ///
    /// Range: the visible ids of `elementModel`. Cost: O(1). Deterministic.
    public private(set) var elementIDs: [Int] = []

    /// Whether the container offers "Reset view" (the `showsResetView` of the last refresh; false before the first).
    ///
    /// Range: true or false. Cost: O(1). Deterministic.
    public private(set) var showsResetView: Bool = false

    /// The elements that follow `objectElements` in the view's `accessibilityElements` (the last refresh's
    /// `trailing`).
    private var trailingElements: [UIAccessibilityElement] = []

    /// A host with no live touch, no observer and no element, observing `NotificationCenter.default` once started.
    ///
    /// Cost: O(1). Deterministic.
    public init() {
        self.center = .default
    }

    /// A host observing `center` once started (internal; tests post to their own centre).
    init(center: NotificationCenter) {
        self.center = center
    }

    // MARK: Touches

    /// True while at least one touch holds a pointer id.
    ///
    /// Range: true or false. Cost: O(1). Deterministic.
    public var hasTouches: Bool { !pointerIDs.isEmpty }

    /// The number of touches holding a pointer id.
    ///
    /// Range: ≥ 0. Cost: O(1). Deterministic.
    public var touchCount: Int { pointerIDs.count }

    /// Forgets every live touch (the whole gesture was cancelled, or a new level starts); the next touch gets id 1.
    ///
    /// Cost: O(n) for n live touches. Deterministic.
    public func removeAllTouches() {
        if !pointerIDs.isEmpty { pointerIDs.removeAll() }
    }

    /// The pointer events of `touches` in `phase`, locations in `view`'s points and timestamps the touches'
    /// `timestamp`s, oldest first (ties by the id a touch already holds, then x, then y).
    ///
    /// - `began`: a touch without an id gets the smallest free id ≥ 1; a touch that holds one keeps it.
    /// - `moved`, `ended`, `cancelled`: a touch that holds no id gives no event.
    /// - `ended`, `cancelled`: the touch's id is freed after its event is made.
    ///
    /// The caller sends the events in order. Range: at most `touches.count` events. Cost: O(t log t) for t touches.
    /// Deterministic for the same touches and live ids.
    public func events(for touches: Set<UITouch>, phase: PointerPhase, in view: UIView) -> [PointerEvent] {
        let samples: [Sample] = touches.map { (touch: UITouch) -> Sample in
            Sample(key: ObjectIdentifier(touch), location: touch.location(in: view), timestamp: touch.timestamp)
        }
        return events(samples, phase: phase)
    }

    /// `events(for:phase:in:)` for synthetic touches (internal; tests): touch i is identified by `keys[i]` (any
    /// object's identity), at `locations[i]` (view points) with timestamp `timestamps[i]`. Entries past the shortest
    /// of the three arrays are ignored. Cost: O(t log t). Deterministic.
    func events(locations: [CGPoint], phase: PointerPhase, timestamps: [Double],
                keys: [ObjectIdentifier]) -> [PointerEvent] {
        let count: Int = min(locations.count, timestamps.count, keys.count)
        let samples: [Sample] = (0..<count).map { (i: Int) -> Sample in
            Sample(key: keys[i], location: locations[i], timestamp: timestamps[i])
        }
        return events(samples, phase: phase)
    }

    /// One touch as the host reads it: its identity, location in view points and event timestamp.
    private struct Sample {
        let key: ObjectIdentifier
        let location: CGPoint
        let timestamp: Double
    }

    /// Orders `samples` and turns them into events (the shared body of both entry points).
    private func events(_ samples: [Sample], phase: PointerPhase) -> [PointerEvent] {
        let ids: ScenePointerIDs = pointerIDs
        let ordered: [Sample] = samples.sorted { (a: Sample, b: Sample) -> Bool in
            if a.timestamp != b.timestamp { return a.timestamp < b.timestamp }
            let ia: Int = ids.existingID(for: a.key) ?? Int.max
            let ib: Int = ids.existingID(for: b.key) ?? Int.max
            if ia != ib { return ia < ib }
            return a.location.x != b.location.x ? a.location.x < b.location.x : a.location.y < b.location.y
        }
        var result: [PointerEvent] = []
        result.reserveCapacity(ordered.count)
        for sample in ordered {
            let id: Int
            if let known = pointerIDs.existingID(for: sample.key) {
                id = known
            } else {
                guard phase == .began else { continue }   // a move or end of a touch never seen began
                id = pointerIDs.id(for: sample.key)
            }
            if phase == .ended || phase == .cancelled { pointerIDs.release(sample.key) }
            result.append(PointerEvent(id: id, phase: phase,
                                       location: Vec2(Double(sample.location.x), Double(sample.location.y)),
                                       timestamp: sample.timestamp))
        }
        return result
    }

    // MARK: Observers

    /// Starts observing accessibility focus and app deactivation (the view entered a window). `onFocus` receives the
    /// identity of the newly focused accessibility element (nil when the notification names none; map it with
    /// `elementID(for:)`); `onResign` is called when the app resigns active while a touch is down (the view cancels
    /// its gesture). A second call replaces the callbacks and keeps one observer of each kind.
    ///
    /// Cost: O(1). Deterministic: callbacks run on the main actor, in notification order.
    public func start(onFocus: @escaping (ObjectIdentifier?) -> Void, onResign: @escaping () -> Void) {
        self.onFocus = onFocus
        self.onResign = onResign
        if focusToken == nil {
            focusToken = center.addObserver(forName: UIAccessibility.elementFocusedNotification, object: nil,
                                            queue: .main) { [weak self] (note: Notification) in
                // Only the element's identity crosses into the main-actor block (Sendable).
                let focused: AnyObject? = note.userInfo?[UIAccessibility.focusedElementUserInfoKey] as AnyObject?
                let identity: ObjectIdentifier? = focused.map { ObjectIdentifier($0) }
                MainActor.assumeIsolated {
                    self?.onFocus?(identity)
                }
            }
        }
        if resignToken == nil {
            resignToken = center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil,
                                             queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.hasTouches else { return }
                    self.onResign?()
                }
            }
        }
    }

    /// Stops both observers and drops the callbacks (the view left its window); nothing happens when stopped.
    ///
    /// Cost: O(1). Deterministic.
    public func stop() {
        if let focusToken { center.removeObserver(focusToken) }
        if let resignToken { center.removeObserver(resignToken) }
        focusToken = nil
        resignToken = nil
        onFocus = nil
        onResign = nil
    }

    /// True while both observers are installed (internal; tests).
    var isObserving: Bool { focusToken != nil && resignToken != nil }

    /// The control id of the object element whose identity is `identity`, nil for nil or any other element.
    ///
    /// Range: nil or one of `elementIDs`. Cost: O(n) for n elements. Deterministic.
    public func elementID(for identity: ObjectIdentifier?) -> Int? {
        guard let identity,
              let index = objectElements.firstIndex(where: { ObjectIdentifier($0) == identity }) else { return nil }
        return elementIDs[index]
    }

    // MARK: Accessibility

    /// Applies `model` to `view` and returns the visible control ids, in model order.
    ///
    /// - "Reset view": when `showsResetView` differs from the last refresh, or the view has no custom actions yet,
    ///   the view's `accessibilityCustomActions` become `SceneAccessibility.containerActions(showsResetView:handler:)`
    ///   with `perform`.
    /// - A model equal to the last one changes no element; the view's `accessibilityElements` are set again (with a
    ///   layout change) only when `trailing` holds other objects than last time.
    /// - A model whose visible entries have the same ids, kinds and named actions in the same order updates the
    ///   existing elements in place (label, value, hint, frame), so VoiceOver keeps its focus; `trailing` as above.
    /// - Any other model makes new elements with `SceneAccessibility.elements(for:in:showsResetView:handler:)`, sets
    ///   the view's `accessibilityElements` to them followed by `trailing`, and posts a layout change.
    ///
    /// `trailing` are elements the view builds itself (read-only parts such as Ripple's nodes or Helix's rings); the
    /// host compares them by identity, so the view passes the same objects while they are unchanged.
    /// Range: any model. Cost: O(n + a) for n entries and a named actions. Must run on the main actor. Deterministic.
    @discardableResult
    public func refresh(model: [SceneElement], showsResetView: Bool, in view: UIView,
                        trailing: [UIAccessibilityElement] = [],
                        perform: @escaping @MainActor (Int, ControlAction) -> Void) -> [Int] {
        if showsResetView != self.showsResetView || view.accessibilityCustomActions == nil {
            self.showsResetView = showsResetView
            view.accessibilityCustomActions = SceneAccessibility.containerActions(showsResetView: showsResetView,
                                                                                  handler: perform)
        }
        let trailingChanged: Bool = !Self.sameObjects(trailing, trailingElements)
        trailingElements = trailing
        guard model != elementModel else {
            if trailingChanged { publish(in: view) }
            return elementIDs
        }
        let visible: [SceneElement] = model.filter { !$0.isHidden }
        let old: [SceneElement] = elementModel.filter { !$0.isHidden }
        elementModel = model
        if Self.sameShape(visible, old), objectElements.count == visible.count {
            for (element, entry) in zip(objectElements, visible) {
                element.accessibilityLabel = entry.label
                element.accessibilityValue = entry.value
                element.accessibilityHint = entry.hint
                element.accessibilityFrameInContainerSpace = Self.rect(entry.frame)
            }
            if trailingChanged { publish(in: view) }
            return elementIDs
        }
        objectElements = SceneAccessibility.elements(for: model, in: view, showsResetView: showsResetView,
                                                     handler: perform)
        elementIDs = visible.map(\.id)
        publish(in: view)
        return elementIDs
    }

    /// One read-only element (trait `.staticText`, label and frame of the entry) per entry of `entries`, in order,
    /// contained in `container`: the part elements Ripple Clockwork and Harmonic Helix pass as `trailing`.
    ///
    /// Range: `entries.count` elements. Cost: O(n). Must run on the main actor. Deterministic.
    public static func staticTextElements(for entries: [SceneElement], in container: Any)
                                          -> [UIAccessibilityElement] {
        entries.map { (entry: SceneElement) -> UIAccessibilityElement in
            let element: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: container)
            element.accessibilityLabel = entry.label
            element.accessibilityTraits = .staticText
            element.accessibilityFrameInContainerSpace = rect(entry.frame)
            return element
        }
    }

    /// Sets the view's elements to the object elements followed by the trailing ones and posts a layout change.
    private func publish(in view: UIView) {
        view.accessibilityElements = objectElements + trailingElements
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    /// The UIKit rectangle of `frame`. Cost: O(1). Deterministic.
    private static func rect(_ frame: SceneFrame) -> CGRect {
        CGRect(x: frame.x, y: frame.y, width: frame.width, height: frame.height)
    }

    /// True when both lists hold the same ids, kinds and named actions in the same order.
    static func sameShape(_ a: [SceneElement], _ b: [SceneElement]) -> Bool {
        guard a.count == b.count else { return false }
        for (x, y) in zip(a, b) where x.id != y.id || x.kind != y.kind || x.actions != y.actions { return false }
        return true
    }

    /// True when both lists hold the same objects in the same order.
    private static func sameObjects(_ a: [UIAccessibilityElement], _ b: [UIAccessibilityElement]) -> Bool {
        guard a.count == b.count else { return false }
        for (x, y) in zip(a, b) where x !== y { return false }
        return true
    }
}
#endif
