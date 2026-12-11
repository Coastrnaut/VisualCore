// SceneHistoryCommand — feature R03-G06-06 T-R03G0606-037 (agent P2) (FR-R03G0606-012, FR-R03G0606-007; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The history commands every stepped
// puzzle scene offers, lifted from the input maps of Gradient Locksmith, Prism Symphony, Harmonic Archipelago, Color
// Alchemy Spires, Ripple Clockwork and Harmonic Helix (six identical copies):
//   - the named accessibility actions "Undo", "Redo", "Restart" and "Check", in that order on every control;
//   - the lookup of a named action (any other name, the container's "Reset view" included, gives nil: that one
//     arrives as `ControlAction.resetView`, never as a name);
//   - the five key rows ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset view, in that order at the end of each
//     game's key table.
// `SceneHistoryCommandMap<Command>` maps the five onto a game's own command enum, so each game keeps its enum, its
// key order and its command handling (the arms build the game's own actions and stay in the game). Pure data; no
// clock, no randomness, no UIKit.
//
// Key titles and the `ControlAction` lookup: feature R03-G08-06 T-R03G0806-004 (agent A) (research D8, lifts M3 and
// M4; contract specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The key
// titles "Undo", "Redo", "Restart level", "Check" and "Reset view" every round-three `*InputView` spelled out,
// and the `.resetView` / `.named` arms of the input maps' `accessibility(_:control:state:tick:)` switches.

/// One of the five history commands of a stepped puzzle scene (undo, redo, restart, check and reset view).
///
/// Range: five cases; the raw value is the case name. Cost: O(1). Deterministic.
public enum SceneHistoryCommand: String, Sendable, Hashable, CaseIterable {
    /// Step back one action (⌘Z, the "Undo" action).
    case undo
    /// Step forward one undone action (⇧⌘Z, the "Redo" action).
    case redo
    /// Return the level to its start (⌘R, the "Restart" action).
    case restart
    /// Judge the current settings (Space, the "Check" action).
    case check
    /// Return the camera to the authored view (0; the container's "Reset view", which has no named action).
    case resetView

    /// The named action that sends undo: "Undo".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let undoAction: String = "Undo"
    /// The named action that sends redo: "Redo".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let redoAction: String = "Redo"
    /// The named action that sends restart: "Restart".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let restartAction: String = "Restart"
    /// The named action that sends check (the commit): "Check".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let checkAction: String = "Check"

    /// The four named actions in the order every control lists them: "Undo", "Redo", "Restart", "Check".
    ///
    /// Range: four fixed, distinct strings. Cost: O(1). Deterministic.
    public static let actionNames: [String] = [undoAction, redoAction, restartAction, checkAction]

    /// The key rows, in table order: ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset view. Inputs are "z", "z",
    /// "r", " " and "0".
    ///
    /// Range: five rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<SceneHistoryCommand>] = [
        SceneKeyBinding(input: "z", modifiers: [.command], command: .undo),
        SceneKeyBinding(input: "z", modifiers: [.shift, .command], command: .redo),
        SceneKeyBinding(input: "r", modifiers: [.command], command: .restart),
        SceneKeyBinding(input: " ", modifiers: [], command: .check),
        SceneKeyBinding(input: "0", modifiers: [], command: .resetView),
    ]

    /// The named action of this command: "Undo", "Redo", "Restart" or "Check"; nil for ``resetView``, which the
    /// container offers as `ControlAction.resetView` rather than as a name.
    ///
    /// Range: one of ``actionNames`` or nil. Cost: O(1). Deterministic.
    public var actionName: String? {
        switch self {
        case .undo: Self.undoAction
        case .redo: Self.redoAction
        case .restart: Self.restartAction
        case .check: Self.checkAction
        case .resetView: nil
        }
    }

    /// The key-command title of the reset-view command: "Reset view" (lift M4).
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let resetViewTitle: String = "Reset view"

    /// The key-command title of this command, as every round-three input view shows it: "Undo", "Redo",
    /// "Restart level", "Check", and ``resetViewTitle`` ("Reset view") for ``resetView`` (lift M4). The restart title
    /// differs from its named action ("Restart").
    ///
    /// Range: five fixed, distinct strings. Cost: O(1). Deterministic.
    public var title: String {
        switch self {
        case .undo: "Undo"
        case .redo: "Redo"
        case .restart: "Restart level"
        case .check: "Check"
        case .resetView: Self.resetViewTitle
        }
    }

    /// The command of a named action ("Undo", "Redo", "Restart", "Check"), or nil for any other name. Matching is
    /// exact and case-sensitive; "Reset view" gives nil.
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public static func named(_ name: String) -> SceneHistoryCommand? {
        switch name {
        case undoAction: .undo
        case redoAction: .redo
        case restartAction: .restart
        case checkAction: .check
        default: nil
        }
    }
}

/// The five history commands of a game's own command enum: which game command each ``SceneHistoryCommand`` is.
///
/// A game declares one map (`SceneHistoryCommandMap(undo: .undo, redo: .redo, restart: .restart, check: .check,
/// resetView: .resetView)`) and builds the tail of its key table and its named-action lookup from it; its command
/// enum, the rest of its key table and its command handling stay its own.
///
/// Range: any five commands; the map is meant to hold five distinct ones (``history(of:)`` gives the first match in
/// undo, redo, restart, check, reset-view order otherwise). Cost: O(1). Deterministic.
public struct SceneHistoryCommandMap<Command: Sendable & Equatable>: Sendable, Equatable {
    /// The game command that sends undo.
    public let undo: Command
    /// The game command that sends redo.
    public let redo: Command
    /// The game command that sends restart.
    public let restart: Command
    /// The game command that sends the commit (check).
    public let check: Command
    /// The game command that resets the camera.
    public let resetView: Command

    /// A map of the five game commands.
    ///
    /// Range: any values. Cost: O(1). Deterministic.
    public init(undo: Command, redo: Command, restart: Command, check: Command, resetView: Command) {
        self.undo = undo
        self.redo = redo
        self.restart = restart
        self.check = check
        self.resetView = resetView
    }

    /// The game command of `history`.
    ///
    /// Range: every case. Cost: O(1). Deterministic.
    public func command(_ history: SceneHistoryCommand) -> Command {
        switch history {
        case .undo: undo
        case .redo: redo
        case .restart: restart
        case .check: check
        case .resetView: resetView
        }
    }

    /// The game command of a named action ("Undo", "Redo", "Restart", "Check"), or nil for any other name
    /// (``SceneHistoryCommand/named(_:)``).
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public func command(action name: String) -> Command? {
        SceneHistoryCommand.named(name).map { (history: SceneHistoryCommand) -> Command in command(history) }
    }

    /// The game command of an accessibility action (lift M3): ``ControlAction/resetView`` gives ``resetView``,
    /// ``ControlAction/named(_:)`` gives ``command(action:)`` of its name ("Undo", "Redo", "Restart", "Check"; any
    /// other name nil), and ``ControlAction/activate``, ``ControlAction/increment`` and ``ControlAction/decrement``
    /// give nil (the game handles those itself).
    ///
    /// Range: any action. Cost: O(1). Deterministic.
    public func command(for action: ControlAction) -> Command? {
        switch action {
        case .resetView: resetView
        case .named(let name): command(action: name)
        case .activate, .increment, .decrement: nil
        }
    }

    /// The key-command title of `command` (lift M4): ``SceneHistoryCommand/title`` of the history command it is
    /// ("Undo", "Redo", "Restart level", "Check", "Reset view"), or nil when it is none of the five (the game titles
    /// its own commands).
    ///
    /// Range: any command. Cost: O(1). Deterministic.
    public func title(of command: Command) -> String? {
        history(of: command)?.title
    }

    /// The history command `command` is, or nil when it is none of the five.
    ///
    /// Range: any command. Cost: O(1). Deterministic.
    public func history(of command: Command) -> SceneHistoryCommand? {
        for history in SceneHistoryCommand.allCases where self.command(history) == command {
            return history
        }
        return nil
    }

    /// The five key rows of ``SceneHistoryCommand/bindings`` with the game's commands, in the same order with the
    /// same inputs and modifiers: ⌘Z, ⇧⌘Z, ⌘R, Space, 0.
    ///
    /// Range: five rows. Cost: O(1). Deterministic.
    public var bindings: [SceneKeyBinding<Command>] {
        var rows: [SceneKeyBinding<Command>] = []
        rows.reserveCapacity(SceneHistoryCommand.bindings.count)
        for row in SceneHistoryCommand.bindings {
            rows.append(SceneKeyBinding(input: row.input, modifiers: row.modifiers, command: command(row.command)))
        }
        return rows
    }
}
