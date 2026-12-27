// HarmonicHelixInputMap — feature R03-G01-06 T-R03G0106-013, T-R03G0106-015 (agent A) (FR-R03G0106-006 … 009;
// SC-R03G0106-004, 005; research D5, D8, D9; data-model.md §HelixKeyCommand, §HelixFeedback; contract
// specs/r03-g01-06-touch-and-spatial-interaction/contracts/interaction.md). The non-touch paths of the controller:
//   - `HelixKeyCommand`, the closed set of keyboard and accessibility commands, and its key table as plain data (an
//     input string and modifier flags; the iOS input view maps them to `UIKeyCommand`s);
//   - the command handling: Tab / Shift-Tab choose the next or previous dial, → / ← move the pending turn by ±1
//     (clamped to ±(steps − 1)), Return applies it as one `.turn`, Escape clears it, ⌘Z, ⇧⌘Z, ⌘R and Space send undo,
//     redo, restart and commit (each clears the pending turn first), 0 resets the view; choosing another dial
//     discards the pending turn without spending a move (research D5);
//   - `controls(state:)`: one adjustable `ObjectControl` per dial (ids 0 … dials − 1) with the named actions Undo,
//     Redo, Restart and Check;
//   - `rejected(_:action:)` and the fixed announcement table of data-model.md §HelixFeedback (`staleTick`: cue
//     `none`, no announcement), built on the shared `SceneAnnouncements` texts.
// Shared kit (R03-G02-06 T-R03G0206-024, research D1): `HelixKeyModifiers` is `SceneKeyModifiers`, the key table's
// special keys are `SceneKeyInput` constants and a key press is matched by `SceneKeyBinding.command(in:input:
// modifiers:)` over `HelixKeyBinding.sceneTable`. R03-G06-06 T-R03G0606-011 (research D8): dial cycling is
// `SceneSelectionCycle.next(count:current:forward:)` (lift L3) and the level-ended text
// `SceneAnnouncements.levelEnded(failed:)` (lift L4).
// R03-G06-06 T-R03G0606-037 (agent P2): the four action names, their lookup and the five history key rows come from
// the shared `SceneHistoryCommand` through ``HelixKeyCommand/history`` (same names, keys and order); → and ← use
// `SteppedDrag.nudge`.
// R03-G07-06 T-R03G0706-009 (research D8, lift L3): the minus sign of a negative pending turn is the shared
// `SceneAnnouncements.minusSign` (the local copy is removed; same U+2212, same texts).
// Pure and deterministic: no clock, no randomness, no UIKit.
import HarmonicHelixCore
import VisualCoreMath
import VisualCoreScenes

/// The keyboard and accessibility commands of Harmonic Helix (research D8). The raw value is the case name.
///
/// Range: eleven cases. Cost: O(1). Deterministic.
public enum HelixKeyCommand: String, Sendable, CaseIterable {
    /// Select the next dial (Tab), wrapping; from no selection, dial 0.
    case nextDial
    /// Select the previous dial (Shift-Tab), wrapping; from no selection, the last dial.
    case previousDial
    /// Pending turn of the selected dial + 1 (→, accessibility increment).
    case pendingUp
    /// Pending turn of the selected dial − 1 (←, accessibility decrement).
    case pendingDown
    /// Apply the pending turn as one `.turn` (Return, accessibility activate).
    case apply
    /// Clear the pending turn (Escape).
    case clearPending
    /// Send `.undo` (⌘Z, the "Undo" action).
    case undo
    /// Send `.redo` (⇧⌘Z, the "Redo" action).
    case redo
    /// Send `.restart` (⌘R, the "Restart" action).
    case restart
    /// Send `.commit` (Space, the "Check" action).
    case check
    /// Reset the camera to the authored view (0, the shared "Reset view" action).
    case resetView

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)` over
    /// `HelixKeyBinding.sceneTable`).
    ///
    /// Range: any input. Cost: O(table rows) = O(11). Deterministic.
    public static func command(input: String, modifiers: HelixKeyModifiers) -> HelixKeyCommand? {
        SceneKeyBinding<HelixKeyCommand>.command(in: HelixKeyBinding.sceneTable, input: input, modifiers: modifiers)
    }

    /// The command of a control's named action ("Undo", "Redo", "Restart", "Check"), or nil for any other name.
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public static func command(action name: String) -> HelixKeyCommand? {
        history.command(action: name) // R03-G06-06 T-R03G0606-037: `SceneHistoryCommand.named`
    }

    /// The five history commands of the shared kit (R03-G06-06 T-R03G0606-037): undo, redo, restart, check and reset
    /// view; their key rows ⌘Z, ⇧⌘Z, ⌘R, Space and 0 end ``HelixKeyBinding/table``.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    static let history: SceneHistoryCommandMap<HelixKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)
}

/// The modifier keys of a key binding, as plain flags: the shared `SceneKeyModifiers` (raw bits 1 shift, 2 command,
/// as before; the iOS view maps them to `UIKeyModifierFlags`).
///
/// Range: any combination of shift and command. Cost: O(1). Deterministic.
public typealias HelixKeyModifiers = SceneKeyModifiers

/// One row of the key table: an input string, its modifiers and the command it sends (data-model.md
/// §HelixKeyCommand).
///
/// Range: the inputs are the UIKit key input strings ("\t", "\r", " ", "z", "r", "0", and the UIKit names of the
/// arrow and escape keys). Cost: O(1). Deterministic.
public struct HelixKeyBinding: Sendable, Equatable {
    /// The UIKit input string of the right arrow key (`UIKeyCommand.inputRightArrow`): `SceneKeyInput.rightArrow`.
    public static let rightArrow: String = SceneKeyInput.rightArrow
    /// The UIKit input string of the left arrow key (`UIKeyCommand.inputLeftArrow`): `SceneKeyInput.leftArrow`.
    public static let leftArrow: String = SceneKeyInput.leftArrow
    /// The UIKit input string of the Escape key (`UIKeyCommand.inputEscape`): `SceneKeyInput.escape`.
    public static let escape: String = SceneKeyInput.escape

    /// The key's input string.
    public let input: String
    /// The modifier keys held with it.
    public let modifiers: HelixKeyModifiers
    /// The command the key sends.
    public let command: HelixKeyCommand

    /// A binding. Cost: O(1).
    public init(input: String, modifiers: HelixKeyModifiers, command: HelixKeyCommand) {
        self.input = input
        self.modifiers = modifiers
        self.command = command
    }

    /// The key table, one row per command in `HelixKeyCommand.allCases` order: Tab, ⇧Tab, →, ←, Return, Escape,
    /// ⌘Z, ⇧⌘Z, ⌘R, Space, 0.
    ///
    /// Range: 11 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let table: [HelixKeyBinding] = {
        var rows: [HelixKeyBinding] = [
            HelixKeyBinding(input: "\t", modifiers: [], command: .nextDial),
            HelixKeyBinding(input: "\t", modifiers: [.shift], command: .previousDial),
            HelixKeyBinding(input: HelixKeyBinding.rightArrow, modifiers: [], command: .pendingUp),
            HelixKeyBinding(input: HelixKeyBinding.leftArrow, modifiers: [], command: .pendingDown),
            HelixKeyBinding(input: "\r", modifiers: [], command: .apply),
            HelixKeyBinding(input: HelixKeyBinding.escape, modifiers: [], command: .clearPending),
        ]
        // R03-G06-06 T-R03G0606-037: ⌘Z, ⇧⌘Z, ⌘R, Space and 0 from the shared history rows.
        for row in HelixKeyCommand.history.bindings {
            rows.append(HelixKeyBinding(input: row.input, modifiers: row.modifiers, command: row.command))
        }
        return rows
    }()

    /// ``table`` as shared `SceneKeyBinding` rows, in the same order with the same inputs, modifiers and commands
    /// (the iOS input view builds its `UIKeyCommand`s from it with `SceneKeyCommands.make`).
    ///
    /// Range: 11 rows. Cost: O(1). Deterministic.
    public static let sceneTable: [SceneKeyBinding<HelixKeyCommand>] = table.map {
        (binding: HelixKeyBinding) -> SceneKeyBinding<HelixKeyCommand> in
        SceneKeyBinding(input: binding.input, modifiers: binding.modifiers, command: binding.command)
    }
}

extension HarmonicHelixInteraction {
    /// The named action of a dial control that sends undo: "Undo".
    public static let undoAction: String = SceneHistoryCommand.undoAction
    /// The named action of a dial control that sends redo: "Redo".
    public static let redoAction: String = SceneHistoryCommand.redoAction
    /// The named action of a dial control that sends restart: "Restart".
    public static let restartAction: String = SceneHistoryCommand.restartAction
    /// The named action of a dial control that sends commit: "Check".
    public static let checkAction: String = SceneHistoryCommand.checkAction
    /// The colour names of the spiral roles of R03-G01-04, by spiral index: cyan, magenta, gold.
    static let colourNames: [String] = ["Cyan", "Magenta", "Gold"]

    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play state and the caller's tick for any action.
    ///
    /// Dial commands need a state of this level (another state changes nothing). While the level is solved or
    /// failed, → and ← announce the level-ended text instead of starting a pending turn; undo, redo and restart still
    /// pass. → and ← with no selection do nothing. Return with no pending turn sends nothing.
    ///
    /// Every command first ends a dial drag or press in progress: the finger's release sends nothing, while a camera
    /// drag or pinch goes on. The count of the drag stays a visible, spoken pending turn like one set by key: Return
    /// sends it exactly once; Escape, undo, redo, restart and check clear it.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(1). Deterministic.
    public mutating func handle(_ command: HelixKeyCommand, state: HarmonicHelixState,
                                tick: Int) -> HelixInteractionOutput {
        switch phase { // R03-G17-06: a command ends the drag; its release sends nothing, its count stays
        case .spiralPress, .dialDrag: phase = .inert
        default: break
        }
        lastStatus = state.status
        let dials: Int = level.dials.count
        switch command {
        case .nextDial, .previousDial:
            guard consistent(state), let next = SceneSelectionCycle.next(count: dials, current: selection,
                                                                         forward: command == .nextDial) else {
                return output()
            }
            choose(next)
            return output()
        case .pendingUp, .pendingDown:
            guard consistent(state), let dial = selection, dial >= 0, dial < dials else { return output() }
            if Self.hasEnded(state.status) {
                return output(feedback: [.announce(Self.levelEndedText(state.status))])
            }
            let current: Int = pending?.dial == dial ? (pending?.steps ?? 0) : 0
            let limit: Int = level.dials[dial].steps - 1
            let steps: Int = SteppedDrag.nudge(current, by: command == .pendingUp ? 1 : -1, limit: limit)
            pending = steps == 0 ? nil : HelixPendingTurn(dial: dial, steps: steps)
            return output()
        case .apply:
            guard let turn = pending else { return output() }
            pending = nil
            return output(actions: [.turn(dial: turn.dial, by: turn.steps, tick: tick)])
        case .clearPending:
            pending = nil
            return output()
        case .undo:
            pending = nil
            return output(actions: [.undo(tick: tick)])
        case .redo:
            pending = nil
            return output(actions: [.redo(tick: tick)])
        case .restart:
            pending = nil
            return output(actions: [.restart(tick: tick)])
        case .check:
            pending = nil
            return output(actions: [.commit(tick: tick)])
        case .resetView:
            let moved: Bool = orbit.isMoved
            orbit.reset()
            return output(cameraChanged: moved)
        }
    }

    // MARK: - Accessibility

    /// One adjustable control per dial (ids 0 … dials − 1, in dial order) for VoiceOver and Switch Control.
    ///
    /// Label "<colour> spiral <n>, <shape>" (the colour of the dial's spiral role, n = spiral index + 1, the shape
    /// name of its R03-G01-07 clue: circles, triangles or diamonds), followed by ", dial <k>" (k = 1 … the spiral's
    /// dial count) only when the spiral has more than one dial. Value
    /// "step <s> of <n>" with s = the dial's step + 1 and n its steps, plus ", pending +k" or ", pending −k" (U+2212)
    /// while a turn is pending on it. Actions "Undo", "Redo", "Restart", "Check". A state of another level gives
    /// the values of the level's start steps.
    ///
    /// Range: 1 … 8 controls. Cost: O(dials²) (dial counts per spiral, at most 64 steps). Deterministic.
    public func controls(state: HarmonicHelixState) -> SceneControls {
        let actions: [String] = SceneHistoryCommand.actionNames // R03-G06-06 T-R03G0606-037
        let usable: Bool = consistent(state)
        var list: [ObjectControl] = []
        for (index, dial) in level.dials.enumerated() {
            let siblings: [Int] = level.dials.indices.filter { (other: Int) -> Bool in
                level.dials[other].spiral == dial.spiral
            }
            var label: String = "\(Self.colourName(spiral: dial.spiral)) spiral \(dial.spiral + 1)"
            if let clue = HelixClueSet.clue(spiral: dial.spiral) { label += ", \(clue.name)" }
            if siblings.count > 1, let at = siblings.firstIndex(of: index) { label += ", dial \(at + 1)" }
            let step: Int = usable ? state.steps[index] : dial.start
            var value: String = "step \(step + 1) of \(dial.steps)"
            if let turn = pending, turn.dial == index {
                value += turn.steps > 0 ? ", pending +\(turn.steps)"
                                        : ", pending \(SceneAnnouncements.minusSign)\(-turn.steps)"
            }
            if let control = try? ObjectControl(id: index, label: label, value: value, kind: .adjustable,
                                                actions: actions) {
                list.append(control)
            }
        }
        return (try? SceneControls(list)) ?? Self.noControls
    }

    /// The spoken label of ring `ring` of `level` (R03-G01-07 FR-009): "ring <k> of spiral <n>, <shape>", k = the
    /// ring's order + 1 (rings are threaded from the bottom up), n = its spiral + 1, shape the spiral's clue name.
    ///
    /// Range: `ring` within the level's rings, else nil. Cost: O(1). Deterministic.
    public static func ringLabel(level: HarmonicHelixLevel, ring: Int) -> String? {
        guard ring >= 0, ring < level.rings.count else { return nil }
        let item: HelixRing = level.rings[ring]
        var text: String = "ring \(item.order + 1) of spiral \(item.spiral + 1)"
        if let clue = HelixClueSet.clue(spiral: item.spiral) { text += ", \(clue.name)" }
        return text
    }

    /// One read-only control per ring of `level` (R03-G01-07 FR-009, US4 scenario 3): id = the ring's pickable id
    /// (100 + r, as in `HarmonicHelixPicking`), label = ``ringLabel(level:ring:)``, no actions. Frame them with
    /// `SceneControls.elements(pickables:viewProjection:viewport:)` over the snapshot's pickables.
    ///
    /// Range: any level (an empty set without rings). Cost: O(rings). Deterministic.
    public static func ringControls(level: HarmonicHelixLevel) -> SceneControls {
        var list: [ObjectControl] = []
        for r in level.rings.indices {
            guard let label = ringLabel(level: level, ring: r),
                  let control = try? ObjectControl(id: HarmonicHelixPicking.ringBase + r, label: label) else {
                continue
            }
            list.append(control)
        }
        return (try? SceneControls(list)) ?? noControls
    }

    /// The spoken colour name of spiral `spiral`'s role (cyan, magenta, gold), or "Spiral" beyond the three roles.
    static func colourName(spiral: Int) -> String {
        spiral >= 0 && spiral < colourNames.count ? colourNames[spiral] : "Spiral"
    }

    /// An empty control set; the force-try cannot trap (no control, no duplicate).
    static let noControls: SceneControls = try! SceneControls([])

    // MARK: - Refusals

    /// The feedback for an action the rules refused (research D9): the refusal's cue with the action's dial (nil for
    /// undo, redo, restart and commit), then the announcement of data-model.md §HelixFeedback when the reason has
    /// one (`staleTick` has none). `levelEnded` uses the failed text when `state` (the state the action was refused
    /// on; when nil, the last state this controller saw) has failed, else the solved text. Nothing is retried and
    /// nothing changes: the selection and pending turn stay as they are.
    ///
    /// Range: any refusal and action. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: HarmonicHelixAction,
                         state: HarmonicHelixState? = nil) -> HelixInteractionOutput {
        let dial: Int?
        switch action {
        case .turn(let index, _, _), .set(let index, _, _): dial = index
        case .undo, .redo, .restart, .commit: dial = nil
        }
        var feedback: [HelixFeedback] = [.cue(rejection.cue, dial: dial)]
        if let text = Self.announcement(rejection.reason, status: state?.status ?? lastStatus) {
            feedback.append(.announce(text))
        }
        return output(feedback: feedback)
    }

    /// The announcement of a refusal reason (data-model.md §HelixFeedback), or nil for `staleTick` (a caller timing
    /// fault, never a player's move). `status` picks the solved or failed text of `levelEnded`.
    ///
    /// Range: every reason. Cost: O(1). Deterministic.
    static func announcement(_ reason: RejectReason, status: HelixStatus) -> String? {
        switch reason {
        case .budgetExhausted: SceneAnnouncements.noMovesLeft
        case .levelEnded: levelEndedText(status)
        case .nothingToUndo: SceneAnnouncements.nothingToUndo
        case .nothingToRedo: SceneAnnouncements.nothingToRedo
        case .staleTick: nil
        case .unknownDial, .stepOutOfRange, .invalidAmount: SceneAnnouncements.notPossible
        }
    }

    /// The level-ended text: "Out of moves — undo or restart to keep playing" for a failed status, else
    /// "Solved — undo or restart to keep playing" (`SceneAnnouncements.levelEnded(failed:)`).
    ///
    /// Range: any status. Cost: O(1). Deterministic.
    static func levelEndedText(_ status: HelixStatus) -> String {
        if case .failed = status { return SceneAnnouncements.levelEnded(failed: true) }
        return SceneAnnouncements.levelEnded(failed: false)
    }
}
