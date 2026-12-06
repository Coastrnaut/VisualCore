// FaultChecks+AccessibilityTurn — feature R03-G06-06 T-R03G0606-053 (convergence round 3; FR-R03G0510-012;
// research R2; owner ruling 2026-12-03, maximal reuse). The F011/F036 screen-reader body the round-three scene games
// repeated word for word after finding their input view's accessibility element (Harmonic Helix, Ripple Clockwork;
// Prism Symphony, Harmonic Archipelago and Color Alchemy Spires have the same tail): increment and activate the
// element, check that exactly the expected control went through the forwarder and was accepted, that the shell's
// digest equals a bare engine's after that control, that the next frame is non-blank, and close the shell with label
// "F011". The game keeps opening the shell, building its input view and finding (and requiring) the element, so its
// own `#require` text stays; the differences between games are parameters: the unit of the action ("turn", "tune",
// "move"), the reference the digest is compared with ("dial.turn [0, 1]", or the control's name) and how the element
// is driven (increment then activate by default). Issues go to the kit's `record` with the games' texts; no test
// framework is imported. No PROBE line is printed (none of the bodies printed one). No sleep, no clock, no random
// source.
import Foundation
import UIKit
import VisualCoreExperience
import VisualCoreRendering
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION
#if os(iOS)

extension FaultChecks {
    // MARK: - F011/F036 screen reader focus

    /// The screen reader's turn of an adjustable element: `accessibilityIncrement()`, then `accessibilityActivate()`
    /// (its answer ignored). The default way F011 drives the element. Cost: the element's two handlers.
    public static func incrementAndActivate(_ element: UIAccessibilityElement) {
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
    }

    /// F011/F036, after the game opened `shell` (with `host`, one frame drawn), built its input view forwarding to
    /// `forwarder` and found `element`: drives the element with `perform` (nil is ``incrementAndActivate(_:)``),
    /// then checks that the forwarder sent exactly `control` ("sent <list>") and the port accepted it
    /// ("results <list>"), that the shell's digest equals a bare engine's after `control` ("the accessibility
    /// <unit> differs from <reference>"; nil `reference` is the control's name), and that the next frame is
    /// non-blank ("the frame after the <unit> is blank"); then closes the shell and the host (label "F011").
    /// `unit` names the action ("turn", "tune", "move"). Prints nothing.
    ///
    /// Cost: the element's handlers, one bare engine with one action and one small frame. Deterministic.
    public static func accessibilityTurn<P, Action>(_ kit: ExperienceShellKit<P>, shell: ExperienceShell<P>,
                                                    host: RenderHost, element: UIAccessibilityElement,
                                                    forwarder: ExperiencePortForwarder<Action>,
                                                    control: ExperienceShellKit<P>.Control, unit: String = "turn",
                                                    reference: String? = nil,
                                                    perform: ((UIAccessibilityElement) -> Void)? = nil) async throws {
        if let perform {
            perform(element)
        } else {
            incrementAndActivate(element)
        }
        let expected: String = ExperiencePortForwarder<Action>.text(control)
        kit.expect(forwarder.sent == [expected], "sent \(forwarder.sent)")
        kit.expect(forwarder.results == [.accepted], "results \(forwarder.results)")
        let bare: String = try await kit.bareDigest([control])
        kit.expect(try kit.digest(shell) == bare,
                   "the accessibility \(unit) differs from \(reference ?? control.control)")
        kit.expect(kit.nonBlank(try kit.still(host)), "the frame after the \(unit) is blank")
        try kit.close(shell, host, label: "F011")
    }
}

#endif
#endif
