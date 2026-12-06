// FaultChecksAccessibilityTurnTests — feature R03-G06-06 T-R03G0606-053 (convergence round 3; FR-R03G0510-012).
// Proves `FaultChecks.incrementAndActivate` and `FaultChecks.accessibilityTurn` on the kit presenter of
// `ExperienceShellKitTests` and a test accessibility element whose increment forwards one "move" through an
// `ExperiencePortForwarder`: the passing path records nothing and closes the shell, a turn that sends nothing is
// recorded with the games' texts (the unit and the reference named), and a game's own `perform` replaces the default
// increment-then-activate. Seed 0; small frames; no sleep, no clock.
#if os(iOS)
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreTestSupport

/// An accessibility element that logs its increment and activate and runs `onIncrement` on increment (test only).
final class AccessibilityTurnTestElement: UIAccessibilityElement {
    /// The handlers called so far, in order ("increment", "activate").
    var calls: [String] = []
    /// Runs on every increment (for example a forwarder's delivery).
    var onIncrement: () -> Void = {}

    override func accessibilityIncrement() {
        calls.append("increment")
        onIncrement()
    }

    override func accessibilityActivate() -> Bool {
        calls.append("activate")
        return true
    }
}

@Suite(.serialized) @MainActor struct FaultChecksAccessibilityTurnTests {
    typealias Kit = ExperienceShellKit<KitPresenter>
    typealias Shell = ExperienceShell<KitPresenter>

    /// The control the element's turn stands for: the marker one step left.
    static let move: Kit.Control = (control: "move", values: [-1, 0])

    /// A kit over `KitPresenter` whose issues go to `log`.
    func makeKit(_ log: KitIssueLog) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", levelID: { _ in "sample-1" }, record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> Shell in
                ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    /// A forwarder to `shell`'s port that turns a step into "move [step, 0]".
    static func forwarder(_ shell: Shell) -> ExperiencePortForwarder<Int> {
        ExperiencePortForwarder(port: shell.port, map: { (step: Int) -> ExperiencePortForwarder<Int>.Control in
            (control: "move", values: [Double(step), 0])
        })
    }

    @Test func incrementThenActivateDrivesTheElementInOrder() {
        let element: AccessibilityTurnTestElement = AccessibilityTurnTestElement(accessibilityContainer: UIView())
        FaultChecks.incrementAndActivate(element)
        #expect(element.calls == ["increment", "activate"])
    }

    @Test func theTurnPassesWhenTheElementSendsTheControl() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let forwarder: ExperiencePortForwarder<Int> = Self.forwarder(shell)
        let element: AccessibilityTurnTestElement = AccessibilityTurnTestElement(accessibilityContainer: UIView())
        element.onIncrement = { forwarder.deliver([-1]) }
        try await FaultChecks.accessibilityTurn(kit, shell: shell, host: host, element: element,
                                                forwarder: forwarder, control: Self.move)
        #expect(log.texts == [])
        #expect(element.calls == ["increment", "activate"], "the default drive increments, then activates")
        #expect(forwarder.sent == ["move [-1.0, 0.0]"])
        #expect(shell.state == .inactive, "the body closes the shell")
    }

    @Test func aTurnThatSendsNothingIsRecordedWithTheGamesTexts() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let element: AccessibilityTurnTestElement = AccessibilityTurnTestElement(accessibilityContainer: UIView())
        try await FaultChecks.accessibilityTurn(kit, shell: shell, host: host, element: element,
                                                forwarder: Self.forwarder(shell), control: Self.move)
        #expect(log.texts == ["sent []", "results []", "the accessibility turn differs from move"])

        let named: KitIssueLog = KitIssueLog()
        let namedKit: Kit = makeKit(named)
        let other: Shell = try await namedKit.open()
        let otherHost: RenderHost = try namedKit.offscreenHost(other)
        try await FaultChecks.accessibilityTurn(namedKit, shell: other, host: otherHost, element: element,
                                                forwarder: Self.forwarder(other), control: Self.move, unit: "tune",
                                                reference: "dial.turn [0, 1]")
        #expect(named.texts == ["sent []", "results []", "the accessibility tune differs from dial.turn [0, 1]"])
    }

    @Test func aGamesOwnDriveReplacesTheDefault() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let forwarder: ExperiencePortForwarder<Int> = Self.forwarder(shell)
        let element: AccessibilityTurnTestElement = AccessibilityTurnTestElement(accessibilityContainer: UIView())
        var driven: Int = 0
        try await FaultChecks.accessibilityTurn(kit, shell: shell, host: host, element: element,
                                                forwarder: forwarder, control: Self.move, unit: "move",
                                                perform: { (_: UIAccessibilityElement) in
                                                    driven += 1
                                                    forwarder.deliver([-1])
                                                })
        #expect(log.texts == [])
        #expect(driven == 1)
        #expect(element.calls == [], "the default increment and activate are not called")
    }
}
#endif
