// FaultChecks+Keyboard — feature R03-G06-10 T-R03G0610-004 (agent C) (FR-R03G0610-012; research R2, lift S7;
// contracts/api.md). The prologue and epilogue of F024/F049, the keyboard focus handoff that the five round-three
// scene games repeated (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy
// Spires): open a shell, an off-screen host and one frame; then, after the game's own focus step, find each wanted
// command in the view's key table ("the key table has <command>"), resolve it and perform it; then check that exactly
// the expected control went through the forwarder and was accepted, that the shell's digest equals a bare engine's
// after that control ("the key <unit> differs from <reference>") and close the shell with label "F024". The tail is
// the one `accessibilityTurn` (F011) uses, without its frame check, as the games' F024 had none. The game keeps
// building its input view, moving the focus and checking the selection with its own texts, its key table and its
// wanted commands. Issues go to the kit's `record` with the games' texts; no test framework is imported. No PROBE
// line. No sleep, no clock, no random source.
import Foundation
import UIKit
import VisualCoreExperience
import VisualCoreRendering
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION
#if os(iOS)

/// What a game's focus step of F024/F049 hands to ``FaultChecks/keyboardHandoff(_:unit:resolve:lookup:focus:)``:
/// the forwarder its input view sends through, the view's key table, the commands to press in order, the control
/// they must send, the reference named in the digest issue and how a resolved command is performed (test support).
///
/// Cost: O(1) to make. Deterministic.
@MainActor
public struct KeyboardHandoff<Action, Command> {
    /// One control and its values (the kit's `Control`).
    public typealias Control = (control: String, values: [Double])

    /// The forwarder the game's input view delivers its actions through.
    public let forwarder: ExperiencePortForwarder<Action>
    /// The view's key table (`view.keyCommands ?? []`).
    public let keys: [UIKeyCommand]
    /// The commands pressed in order (for example "pending up" then "apply").
    public let commands: [Command]
    /// The one control the commands must send.
    public let control: Control
    /// What the digest issue names ("dial.turn [0, 1]"); nil names the control's name.
    public let reference: String?
    /// Performs a resolved command on the view (`view.perform(_:)`).
    public let perform: @MainActor (Command) -> Void

    /// A handoff over `forwarder` and `keys` pressing `commands` with `perform`, expecting `control`; the digest
    /// issue names `reference` (nil: the control's name). Cost: O(1).
    public init(forwarder: ExperiencePortForwarder<Action>, keys: [UIKeyCommand], commands: [Command],
                control: Control, reference: String? = nil, perform: @escaping @MainActor (Command) -> Void) {
        self.forwarder = forwarder
        self.keys = keys
        self.commands = commands
        self.control = control
        self.reference = reference
        self.perform = perform
    }
}

extension FaultChecks {
    // MARK: - F024/F049 keyboard focus handoff

    /// The last key of `keys` that `resolve` maps to `command`, nil when none does (the inline search of Harmonic
    /// Helix and Ripple Clockwork). Cost: O(keys). Deterministic.
    public static func key<Command: Equatable>(for command: Command, in keys: [UIKeyCommand],
                                               resolve: (UIKeyCommand) -> Command?) -> UIKeyCommand? {
        var found: UIKeyCommand?
        for candidate in keys where resolve(candidate) == command { found = candidate }
        return found
    }

    /// F024/F049: opens a shell with an off-screen host and draws one frame; `focus(shell)` builds the game's input
    /// view, moves the focus, checks the selection with the game's texts and returns the handoff; then each wanted
    /// command is found in the key table (`lookup`, nil is ``key(for:in:resolve:)``; else throws "the key table has
    /// <command>"), resolved by `resolve` (else throws "the key for <command> resolves to no command") and performed.
    /// Then the forwarder sent exactly the handoff's control ("sent <list>"), the port accepted it ("results <list>")
    /// and the shell's digest equals a bare engine's after it ("the key <unit> differs from <reference>"); the shell
    /// is closed (label "F024"). `unit` names the action ("turn", "tune", "move"). Prints nothing.
    ///
    /// Cost: one shell, one small frame, the key handlers and one bare engine with one action. Deterministic.
    public static func keyboardHandoff<P, Action, Command: Equatable>(
        _ kit: ExperienceShellKit<P>, unit: String = "turn", resolve: (UIKeyCommand) -> Command?,
        lookup: ((Command, [UIKeyCommand]) -> UIKeyCommand?)? = nil,
        focus: @MainActor (ExperienceShell<P>) throws -> KeyboardHandoff<Action, Command>) async throws {
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)
        let handoff: KeyboardHandoff<Action, Command> = try focus(shell)
        for command in handoff.commands {
            let candidate: UIKeyCommand?
            if let lookup {
                candidate = lookup(command, handoff.keys)
            } else {
                candidate = key(for: command, in: handoff.keys, resolve: resolve)
            }
            guard let found: UIKeyCommand = candidate else {
                throw ExperienceShellKitFailure("the key table has \(command)")
            }
            guard let resolved: Command = resolve(found) else {
                throw ExperienceShellKitFailure("the key for \(command) resolves to no command")
            }
            handoff.perform(resolved)
        }
        try await forwardedTail(kit, shell: shell, host: host, forwarder: handoff.forwarder,
                                control: handoff.control,
                                differs: "the key \(unit) differs from \(handoff.reference ?? handoff.control.control)",
                                blankFrame: nil, label: "F024")
    }

    /// The shared tail of F011 (``accessibilityTurn(_:shell:host:element:forwarder:control:unit:reference:perform:)``)
    /// and F024 (``keyboardHandoff(_:unit:resolve:lookup:focus:)``): the forwarder sent exactly `control` ("sent
    /// <list>") and the port accepted it ("results <list>"); the shell's digest equals a bare engine's after
    /// `control` (else `differs`); when `blankFrame` is given, the next frame is non-blank (else `blankFrame`); then
    /// the shell and the host are closed with `label`. Cost: one bare engine with one action and at most one small
    /// frame. Deterministic.
    static func forwardedTail<P, Action>(_ kit: ExperienceShellKit<P>, shell: ExperienceShell<P>, host: RenderHost,
                                         forwarder: ExperiencePortForwarder<Action>,
                                         control: ExperienceShellKit<P>.Control, differs: String,
                                         blankFrame: String?, label: String) async throws {
        let expected: String = ExperiencePortForwarder<Action>.text(control)
        kit.expect(forwarder.sent == [expected], "sent \(forwarder.sent)")
        kit.expect(forwarder.results == [.accepted], "results \(forwarder.results)")
        let bare: String = try await kit.bareDigest([control])
        kit.expect(try kit.digest(shell) == bare, differs)
        if let blankFrame {
            kit.expect(kit.nonBlank(try kit.still(host)), blankFrame)
        }
        try kit.close(shell, host, label: label)
    }
}

#endif
#endif
