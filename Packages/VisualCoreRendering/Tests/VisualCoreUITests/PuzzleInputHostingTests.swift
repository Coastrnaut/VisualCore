// PuzzleInputHostingTests — feature R03-G06-10 (T-R03G0610-002, research R2 Q3; contracts/api.md §VisualCoreUI).
// `SingleViewHost.installInput(_:deliver:)` reproduces the input-view swap of Prism Symphony, Harmonic Archipelago and
// Color Alchemy Spires: the new view's `onOutput` is the delivery closure; on a later install the old view's
// `onOutput` is cleared before its gesture is cancelled (so the old level's cancel output is not delivered), then it
// is removed; the first install cancels nothing. Every `SceneInteractionView` is a `PuzzleInputHosting`. The views are
// the fake scene input views of `SceneInteractionViewTests` (a driver exists after `update`, so `cancelGesture()`
// produces a cancel output). A legacy copy of the games' swap runs the same script and must deliver the same outputs.
#if os(iOS)
import Testing
import UIKit
@testable import VisualCoreUI

/// The outputs delivered to the presenter side, in order, tagged with the view they came from.
@MainActor
final class HostingLog {
    var items: [String] = []
}

@Suite("PuzzleInputHosting and SingleViewHost.installInput")
@MainActor
struct PuzzleInputHostingTests {
    /// A fake input view at level `level` with a driver (so a cancel produces an output).
    static func makeView(level: Int) -> FakeSceneInputView {
        let view: FakeSceneInputView = FakeSceneInputView()
        view.frame = CGRect(x: 0, y: 0, width: 200, height: 120)
        view.update(level: level, snapshot: 1, state: 0)
        return view
    }

    /// The games' swap, copied verbatim (Prism Symphony's `refreshScene` part), game types replaced.
    static func legacyInstall(_ host: SingleViewHost, level: Int, log: HostingLog) -> FakeSceneInputView {
        let view: FakeSceneInputView = makeView(level: level)
        view.onOutput = { (output: FakeSceneOutput) in
            log.items.append("level \(level): \(output.actions)")
        }
        host.install(view, cancel: { (old: UIView) in
            guard let old = old as? FakeSceneInputView else { return }
            // The old view's cancel belongs to the level left: it is not delivered.
            old.onOutput = nil
            old.cancelGesture()
        })
        return view
    }

    /// The same swap through the shared piece.
    static func sharedInstall(_ host: SingleViewHost, level: Int, log: HostingLog) -> FakeSceneInputView {
        let view: FakeSceneInputView = makeView(level: level)
        host.installInput(view) { (output: FakeSceneOutput) in
            log.items.append("level \(level): \(output.actions)")
        }
        return view
    }

    @Test("every scene interaction view is a puzzle input host")
    func sceneViewsConform() {
        let view: FakeSceneInputView = FakeSceneInputView()
        let hosting: any PuzzleInputHosting = view
        #expect(hosting is FakeSceneInputView)
    }

    @Test("the first install wires the delivery and cancels nothing")
    func firstInstall() {
        let host: SingleViewHost = SingleViewHost(identifier: "test.input.host")
        host.frame = CGRect(x: 0, y: 0, width: 200, height: 120)
        let log: HostingLog = HostingLog()
        let view: FakeSceneInputView = Self.sharedInstall(host, level: 1, log: log)
        #expect(host.shown === view)
        #expect(view.superview === host)
        #expect(view.frame == host.bounds)
        #expect(log.items.isEmpty, "nothing cancelled, nothing delivered")
        #expect(view.driver?.log.contains("cancel") == false)
        view.perform(.apply)
        #expect(log.items == ["level 1: []"], "the view's outputs reach the delivery closure")
    }

    @Test("a swap clears the old view's delivery, cancels its gesture and removes it")
    func swapClearsOld() {
        let host: SingleViewHost = SingleViewHost(identifier: "test.input.host")
        let log: HostingLog = HostingLog()
        let first: FakeSceneInputView = Self.sharedInstall(host, level: 1, log: log)
        let second: FakeSceneInputView = Self.sharedInstall(host, level: 2, log: log)
        #expect(first.onOutput == nil, "the old view's delivery is cleared")
        #expect(first.driver?.log.last == "cancel", "the old view's gesture was cancelled")
        #expect(first.superview == nil)
        #expect(host.shown === second)
        #expect(log.items.isEmpty, "the old level's cancel output is not delivered")
        second.cancelGesture()
        #expect(log.items == ["level 2: []"], "the new view delivers")
    }

    @Test("the shared swap delivers exactly what the games' swap delivered")
    func matchesLegacySwap() {
        let legacyHost: SingleViewHost = SingleViewHost(identifier: "test.legacy")
        let sharedHost: SingleViewHost = SingleViewHost(identifier: "test.shared")
        let legacyLog: HostingLog = HostingLog()
        let sharedLog: HostingLog = HostingLog()
        var legacyViews: [FakeSceneInputView] = []
        var sharedViews: [FakeSceneInputView] = []
        for level in [1, 2, 2, 3] {
            legacyViews.append(Self.legacyInstall(legacyHost, level: level, log: legacyLog))
            sharedViews.append(Self.sharedInstall(sharedHost, level: level, log: sharedLog))
            legacyViews[legacyViews.count - 1].perform(.apply)
            sharedViews[sharedViews.count - 1].perform(.apply)
            legacyViews[legacyViews.count - 1].cancelGesture()
            sharedViews[sharedViews.count - 1].cancelGesture()
        }
        #expect(sharedLog.items == legacyLog.items)
        #expect(sharedLog.items.count == 8)
        for (old, new) in zip(legacyViews, sharedViews) {
            #expect(old.driver?.log == new.driver?.log)
            #expect((old.onOutput == nil) == (new.onOutput == nil))
            #expect((old.superview == nil) == (new.superview == nil))
        }
    }
}
#endif
