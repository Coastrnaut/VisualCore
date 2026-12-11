// FaultChecks+HeldDrag — feature R03-G06-06 T-R03G0606-045 (convergence round 2; FR-R03G0510-012; research R2;
// owner ruling 2026-12-03, maximal reuse). The last fault body the five round-three scene games (Harmonic Helix,
// Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires) still repeated word for word:
// F015/F040, a tap of a second pointer while a one-pointer gesture is held, then a double tap after it. Also the three
// helpers around it every fault suite declared:
// - `pureActions(_:driver:viewport:snapshot:state:tick:actions:)`: the play actions the game's pure interaction
//   makes for a run of pointer events, from a fresh copy of the driver;
// - `pointerActions(_:_:viewSize:)`: the actions the shell's canvas accepts for a run of pointer events;
// - `SceneInteractionView.layOutForwarding(to:size:map:actions:)`: lays an input view out at the test viewport and
//   forwards its play actions to the shell's port (the body of each suite's `inputView(for:)`; the game still builds
//   the view, checks its level and calls its own `update`).
// The differences between games are parameters: the gesture's name ("carry", "twist", "drag"), the unit of an action
// ("action", "turn"), the gesture's effect ("place", "action", "turn") and the pure controller's rule for the full
// gesture plus double tap (exactly one action, or at least the accepted one when the pure controller keeps the
// opening state). Issues go to the kit's `record` with the games' texts; no test framework is imported. No PROBE line
// is printed (none of the five bodies printed one). No sleep, no clock, no random source.
import Foundation
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

extension FaultChecks {
    // MARK: - F015/F040 double tap during drag

    /// What the pure controller must make for the full gesture followed by the double tap of F015/F040.
    ///
    /// Range: two cases. Cost: O(1). Deterministic.
    public enum HeldDragPureRule: Sendable, Equatable {
        /// Exactly one action ("the pure controller makes one <unit>"): the gesture's action, the taps none.
        case exactlyOne
        /// At least the accepted actions ("the pure controller proposes at least the accepted <unit>, made <n>"):
        /// a pure controller that keeps the opening state may propose a second action that the core refuses
        /// (Color Alchemy Spires: a tap on the plinth the carry just filled).
        case atLeastAccepted
    }

    /// The pointer events of the first half of F015/F040: `gesture` up to its last event, a tap of pointer 2 at
    /// `tap` (began and ended on the timestamp of the last held event), then the gesture's last event. `gesture` has
    /// at least two events; a shorter one is returned unchanged. Cost: O(n).
    public static func tapDuringHeldEvents(_ gesture: [PointerEvent], tap: Vec2) -> [PointerEvent] {
        guard gesture.count >= 2 else { return gesture }
        let held: Int = gesture.count - 1
        var during: [PointerEvent] = Array(gesture[0..<held])
        let tapTime: Double = gesture[held - 1].timestamp
        during.append(PointerEvent(id: 2, phase: .began, location: tap, timestamp: tapTime))
        during.append(PointerEvent(id: 2, phase: .ended, location: tap, timestamp: tapTime))
        during.append(gesture[held])
        return during
    }

    /// The pointer events of the second half of F015/F040: the whole `gesture`, then two taps at `tap` by pointers
    /// 3 and 4, the first beginning 0.05 s after the gesture's last event and the second 0.05 s later, each ending
    /// 0.01 s after it began (seconds on the event clock). An empty gesture gives the empty list. Cost: O(n).
    public static func doubleTapAfterEvents(_ gesture: [PointerEvent], tap: Vec2) -> [PointerEvent] {
        guard let last = gesture.last else { return gesture }
        let end: Double = last.timestamp
        var sequence: [PointerEvent] = gesture
        for index in 0..<2 {
            let time: Double = end + 0.05 * Double(index + 1)
            sequence.append(PointerEvent(id: 3 + index, phase: .began, location: tap, timestamp: time))
            sequence.append(PointerEvent(id: 3 + index, phase: .ended, location: tap, timestamp: time + 0.01))
        }
        return sequence
    }

    /// F015/F040: a tap of a second pointer at `tap` while the one-pointer `gesture` (pointer 1) is held is accepted
    /// exactly as the game's pure interaction counts it (`pure`) and at most once; after a reset, the full gesture
    /// then a double tap at `tap` is accepted exactly once, the pure interaction obeys `pureRule`, and the digest
    /// differs from the opening one. `pointer` feeds events to the shell and returns the accepted actions (usually
    /// ``pointerActions(_:_:viewSize:)``). The issue texts name the gesture (`name`: "carry", "twist", "drag"), the
    /// unit of an action (`unit`: "action", "turn"; "<unit>s" in the count) and the gesture's effect (`effect`:
    /// "place", …; nil is `unit`). Opens and closes its own shell (label "F015"); prints nothing.
    ///
    /// Cost: one small frame before and one after the reset, and the gesture's events four times (twice through the
    /// shell, twice through `pure`). Deterministic.
    public static func doubleTapDuringDrag<P>(_ kit: ExperienceShellKit<P>, gesture: [PointerEvent], tap: Vec2,
                                              pure: ([PointerEvent]) -> Int,
                                              pointer: (ExperienceShell<P>, [PointerEvent]) -> Int,
                                              name: String = "drag", unit: String = "action", effect: String? = nil,
                                              pureRule: HeldDragPureRule = .exactlyOne) async throws {
        guard gesture.count >= 2 else {
            throw ExperienceShellKitFailure("F015: a gesture of at least two events")
        }
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

        // A tap of a second pointer while the gesture is held: exactly what the pure controller decides, never twice.
        let during: [PointerEvent] = tapDuringHeldEvents(gesture, tap: tap)
        let expected: Int = pure(during)
        let accepted: Int = pointer(shell, during)
        kit.expect(accepted == expected && accepted <= 1, "\(name) + tap: \(accepted) accepted, pure \(expected)")

        // The full gesture, then a double tap on the same point: the gesture's one action, the taps add none.
        try shell.reset()
        _ = try kit.still(host)
        let opening: String = try kit.digest(shell)
        let sequence: [PointerEvent] = doubleTapAfterEvents(gesture, tap: tap)
        let actions: Int = pointer(shell, sequence)
        kit.expect(actions == 1, "\(name) then double tap: \(actions) accepted \(unit)s")
        let pureCount: Int = pure(sequence)
        switch pureRule {
        case .exactlyOne:
            kit.expect(pureCount == 1, "the pure controller makes one \(unit)")
        case .atLeastAccepted:
            kit.expect(pureCount >= actions,
                       "the pure controller proposes at least the accepted \(unit), made \(pureCount)")
        }
        kit.expect(try kit.digest(shell) != opening, "the \(name)'s \(effect ?? unit) changed the digest")
        try kit.close(shell, host, label: "F015")
    }

    // MARK: - Pointer helpers of the fault suites

    /// The number of play actions a fresh copy of `driver` (the game's pure interaction at the case's start) makes
    /// for `events`, each handled with `viewport`, `snapshot`, `state` and `tick`; `actions` counts the actions of
    /// one output (`{ $0.actions.count }`). The pure count F015 and F019 compare the shell with. Cost: O(n) handles.
    /// Deterministic when the driver is.
    public static func pureActions<Driver: SceneInteractionDriving>(
        _ events: [PointerEvent], driver: Driver, viewport: Vec2, snapshot: Driver.Snapshot, state: Driver.State,
        tick: Int, actions: (Driver.Output) -> Int) -> Int {
        var pure: Driver = driver
        var count: Int = 0
        for event in events {
            let output: Driver.Output = pure.handle(event, viewport: viewport, snapshot: snapshot, state: state,
                                                    tick: tick)
            count += actions(output)
        }
        return count
    }

    /// Hands `events` to the shell's canvas (`handlePointer`, view size `viewSize` points) in order, running
    /// `beforeEach` (nil: nothing; a kit's `step`, R03-G08-10 lift C6) before each; the actions the engine accepted
    /// meanwhile (0 when the shell is not active). Cost: O(n) plus the presenter's pointer cost.
    public static func pointerActions<P>(_ shell: ExperienceShell<P>, _ events: [PointerEvent],
                                         viewSize: Vec2, beforeEach: (@MainActor () -> Void)? = nil) -> Int {
        let before: Int = shell.engine.acceptedActions
        for event in events {
            beforeEach?()
            shell.handlePointer(event, viewSize: viewSize)
        }
        return shell.engine.acceptedActions - before
    }
}

#if os(iOS)
extension SceneInteractionView {
    /// Lays the view out at `size` points (frame at the origin, then `layoutIfNeeded()`) and makes its outputs go
    /// to `port`: every delivered output's play actions (`actions`, usually `{ $0.actions }`) are sent through a new
    /// ``ExperiencePortForwarder`` with `map`, which is returned. Replaces `onOutput` (a handler given at init is
    /// dropped). The fault suites' `inputView(for:)` (F011, F024): the game builds the view, calls this, then its own
    /// `update`, exactly as the presenter's panel view forwards its actions. Cost: one layout. Deterministic.
    public func layOutForwarding<Action>(
        to port: ExperienceActionPort, size: Vec2,
        map: @escaping @MainActor (Action) -> ExperiencePortForwarder<Action>.Control,
        actions: @escaping (Driver.Output) -> [Action]) -> ExperiencePortForwarder<Action> {
        let forwarder: ExperiencePortForwarder<Action> = ExperiencePortForwarder(port: port, map: map)
        frame = CGRect(x: 0, y: 0, width: size.x, height: size.y)
        layoutIfNeeded()
        onOutput = { (output: Driver.Output) in
            forwarder.deliver(actions(output))
        }
        return forwarder
    }
}
#endif
#endif
