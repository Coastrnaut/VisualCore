// RippleClockworkInputMap — feature R03-G02-06 T-R03G0206-012, T-R03G0206-017, T-R03G0206-019 (agent C)
// (FR-R03G0206-004, 007 … 011; SC-R03G0206-004, 005; research D5, D8, D9; data-model.md §ClockKeyCommand,
// §Accessibility element of gear g, §ClockFeedback; contract
// specs/r03-g02-06-touch-and-spatial-interaction/contracts/interaction.md). The non-touch paths of the controller:
//   - `ClockKeyCommand`, the closed set of keyboard and accessibility commands, and its key table as plain data
//     (`SceneKeyBinding` rows of an input string and modifier flags; the iOS input view maps them to `UIKeyCommand`s);
//   - the command handling: Tab / Shift-Tab choose the next or previous controllable gear, → / ← move the pending
//     turn of the selected gear's dial by ±1 (clamped to ±(steps − 1)), Return applies it as one `.turn`, Escape
//     clears it, ↑ / ↓ send Faster and Slower as one `.shift(selector:by: ±1)` of the selected gear's selector (the
//     pending turn is kept), ⌘Z, ⇧⌘Z, ⌘R and Space send undo, redo, restart and commit (each clears the pending turn
//     first), 0 resets the view; choosing another gear discards the pending turn without spending a move;
//   - `controls(state:)`: one adjustable `ObjectControl` per controllable gear (id = gear index = the ring's pickable
//     id) with the named actions Faster and Slower (selector gears), Undo, Redo, Restart and Check, and
//     `accessibilityCommand(_:gear:)`: increment and decrement adjust the pending turn on dial gears and shift the
//     ratio on selector-only gears;
//   - `rejected(_:action:state:)` and the fixed announcement table of research D9 (`staleTick`: cue `none`, no
//     announcement), built on the shared `SceneAnnouncements` texts.
// R03-G06-06 T-R03G0606-037 (agent P2): the four history action names, their lookup and the five history key rows
// come from the shared `SceneHistoryCommand` through ``ClockKeyCommand/history`` (same names, keys and order); → and
// ← use `SteppedDrag.nudge`.
// R03-G07-06 T-R03G0706-009 (research D8, lift L3): the minus sign of a negative pending turn is the shared
// `SceneAnnouncements.minusSign` (the local copy is removed; same U+2212, same texts).
// Pure and deterministic: no clock, no randomness, no UIKit.
// R03-G08-06 T-R03G0806-007 (research D8, lift M2): reset view takes "had the orbit moved" from the shared
// `TwistControlGesture.resetView()` (same value as reading `orbit.isMoved` first).
import RippleClockworkCore
import VisualCoreMath
import VisualCoreScenes

/// The keyboard and accessibility commands of Ripple Clockwork (research D8). The raw value is the case name.
///
/// Range: thirteen cases. Cost: O(1). Deterministic.
public enum ClockKeyCommand: String, Sendable, CaseIterable {
    /// Select the next controllable gear (Tab), wrapping; from no selection, the first.
    case nextGear
    /// Select the previous controllable gear (Shift-Tab), wrapping; from no selection, the last.
    case previousGear
    /// Pending turn of the selected gear's dial + 1 (→, accessibility increment on a dial gear).
    case pendingUp
    /// Pending turn of the selected gear's dial − 1 (←, accessibility decrement on a dial gear).
    case pendingDown
    /// Apply the pending turn as one `.turn` (Return, accessibility activate).
    case apply
    /// Clear the pending turn (Escape).
    case clearPending
    /// Shift the selected gear's ratio selector by +1 (↑, the "Faster" action).
    case faster
    /// Shift the selected gear's ratio selector by −1 (↓, the "Slower" action).
    case slower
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

    /// The key table, one row per command in `allCases` order: Tab, ⇧Tab, →, ←, Return, Escape, ↑, ↓, ⌘Z, ⇧⌘Z, ⌘R,
    /// Space, 0 (data-model.md §ClockKeyCommand).
    ///
    /// Range: 13 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let table: [SceneKeyBinding<ClockKeyCommand>] = {
        let rows: [SceneKeyBinding<ClockKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextGear),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousGear),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .pendingUp),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .pendingDown),
            SceneKeyBinding(input: "\r", modifiers: [], command: .apply),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearPending),
            SceneKeyBinding(input: SceneKeyInput.upArrow, modifiers: [], command: .faster),
            SceneKeyBinding(input: SceneKeyInput.downArrow, modifiers: [], command: .slower),
        ]
        return rows + history.bindings
    }()

    /// The five history commands of the shared kit (R03-G06-06 T-R03G0606-037): undo, redo, restart, check and reset
    /// view; their key rows ⌘Z, ⇧⌘Z, ⌘R, Space and 0 end ``table``.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    static let history: SceneHistoryCommandMap<ClockKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)`).
    ///
    /// Range: any input. Cost: O(table rows) = O(13). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> ClockKeyCommand? {
        SceneKeyBinding<ClockKeyCommand>.command(in: table, input: input, modifiers: modifiers)
    }

    /// The command of a control's named action ("Faster", "Slower", "Undo", "Redo", "Restart", "Check"), or nil for
    /// any other name.
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public static func command(action name: String) -> ClockKeyCommand? {
        switch name {
        case RippleClockworkInteraction.fasterAction: .faster
        case RippleClockworkInteraction.slowerAction: .slower
        default: history.command(action: name) // R03-G06-06 T-R03G0606-037: `SceneHistoryCommand.named`
        }
    }
}

extension RippleClockworkInteraction {
    /// The named action of a selector gear's control that shifts its ratio up: "Faster".
    public static let fasterAction: String = "Faster"
    /// The named action of a selector gear's control that shifts its ratio down: "Slower".
    public static let slowerAction: String = "Slower"
    /// The named action of a gear control that sends undo: "Undo".
    public static let undoAction: String = SceneHistoryCommand.undoAction
    /// The named action of a gear control that sends redo: "Redo".
    public static let redoAction: String = SceneHistoryCommand.redoAction
    /// The named action of a gear control that sends restart: "Restart".
    public static let restartAction: String = SceneHistoryCommand.restartAction
    /// The named action of a gear control that sends commit: "Check".
    public static let checkAction: String = SceneHistoryCommand.checkAction
    /// The refusal text of a Faster press at the last allowed ratio: "No faster ratio".
    public static let noFasterRatio: String = "No faster ratio"
    /// The refusal text of a Slower press at the first allowed ratio: "No slower ratio".
    public static let noSlowerRatio: String = "No slower ratio"

    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play state and the caller's tick for any action.
    ///
    /// Gear commands need a state of this level (another state changes nothing). While the level is solved or
    /// failed, → and ← announce the level-ended text instead of starting a pending turn; Faster and Slower still send
    /// their shift (the rules refuse it as `levelEnded`), and undo, redo and restart still pass. → and ← without a
    /// selected dial gear, and ↑ and ↓ without a selected selector gear, do nothing. Return with no pending turn sends
    /// nothing.
    ///
    /// Every command first ends a twist or press in progress: the finger's release sends nothing, while a camera
    /// drag or pinch goes on. The count of the twist stays a visible, spoken pending turn like one set by key: Return
    /// sends it exactly once; Escape, undo, redo, restart and check clear it.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(gears). Deterministic.
    public mutating func handle(_ command: ClockKeyCommand, state: RippleClockworkState,
                                tick: Int) -> ClockInteractionOutput {
        flow.makeInert() // R03-G17-06: a command ends the twist; its release sends nothing, its count stays
        lastStatus = state.status
        switch command {
        case .nextGear, .previousGear:
            // R03-G06-06 T-011 (lift L3): the shared list cycle over the controllable gears.
            guard consistent(state), let next = SceneSelectionCycle.next(in: controllableGears, current: selection,
                                                                         forward: command == .nextGear) else {
                return output()
            }
            choose(next)
            return output()
        case .pendingUp, .pendingDown:
            guard consistent(state), let gear = selection, let target = dial(ofGear: gear) else { return output() }
            if Self.hasEnded(state.status) {
                return output(feedback: [.announce(Self.levelEndedText(state.status))])
            }
            let current: Int = pending?.dial == target ? (pending?.steps ?? 0) : 0
            let limit: Int = level.dials[target].steps - 1
            let steps: Int = SteppedDrag.nudge(current, by: command == .pendingUp ? 1 : -1, limit: limit)
            pending = steps == 0 ? nil : ClockPendingTurn(dial: target, steps: steps)
            return output()
        case .apply:
            guard let turn = pending else { return output() }
            pending = nil
            return output(actions: [.turn(dial: turn.dial, by: turn.steps, tick: tick)])
        case .clearPending:
            pending = nil
            return output()
        case .faster, .slower:
            // Research D5: a shift is sent at once; a pending turn on the same gear is kept.
            guard consistent(state), let gear = selection, let shifted = selector(ofGear: gear) else {
                return output()
            }
            return output(actions: [.shift(selector: shifted, by: command == .faster ? 1 : -1, tick: tick)])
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
            let moved: Bool = flow.resetView() // R03-G08-06 lift M2: whether the orbit had moved
            return output(cameraChanged: moved)
        }
    }

    // MARK: - Accessibility

    /// The command an accessibility action on the element of gear `gear` sends (data-model.md §Accessibility element
    /// of gear g): increment → `pendingUp` on a dial gear, `faster` on a selector-only gear; decrement → `pendingDown`
    /// or `slower`; activate → `apply`; a named action → ``ClockKeyCommand/command(action:)``; the container's reset
    /// view → `resetView`. Nil for increment, decrement or activate on a gear without controls, or an unknown name.
    /// The caller selects the gear first (``select(gear:state:)``) when it is not the selection, then sends the command
    /// through ``handle(_:state:tick:)``.
    ///
    /// Range: any action and gear. Cost: O(1). Deterministic.
    public func accessibilityCommand(_ action: ControlAction, gear: Int) -> ClockKeyCommand? {
        switch action {
        case .resetView:
            return .resetView
        case .named(let name):
            return ClockKeyCommand.command(action: name)
        case .activate:
            return isControllable(gear) ? .apply : nil
        case .increment:
            if dial(ofGear: gear) != nil { return .pendingUp }
            return selector(ofGear: gear) != nil ? .faster : nil
        case .decrement:
            if dial(ofGear: gear) != nil { return .pendingDown }
            return selector(ofGear: gear) != nil ? .slower : nil
        }
    }

    /// One adjustable control per controllable gear (ids = gear index = the ring's pickable id, in gear order) for
    /// VoiceOver and Switch Control.
    ///
    /// Label ``gearLabel(level:gear:)`` (R03-G02-07: the control numbers and the dial's clue shape; every ring
    /// shares the one gear colour role, so no colour is named). Value, the parts that
    /// apply joined with ", ": "phase step <s> of <N>" (s = the dial's step + 1, N its steps), "ratio <q>"
    /// (q = allowed[index]), and "pending +k" or "pending −k" (U+2212) while a turn is pending on the gear's dial.
    /// Actions "Faster", "Slower" (selector gears), then "Undo", "Redo", "Restart", "Check". A state of another level
    /// gives the values of the level's start settings.
    ///
    /// Range: 1 … 8 controls (every level has a control). Cost: O(gears). Deterministic.
    public func controls(state: RippleClockworkState) -> SceneControls {
        let settings: ClockSettings = consistent(state) ? state.settings : level.startSettings
        let shared: [String] = SceneHistoryCommand.actionNames // R03-G06-06 T-R03G0606-037
        var list: [ObjectControl] = []
        for gear in controllableGears {
            let dialIndex: Int? = dial(ofGear: gear)
            let selectorIndex: Int? = selector(ofGear: gear)
            var parts: [String] = []
            var actions: [String] = shared
            if let dialIndex {
                parts.append("phase step \(settings.dialSteps[dialIndex] + 1) of \(level.dials[dialIndex].steps)")
            }
            if let selectorIndex {
                let allowed: [Int] = level.ratios[selectorIndex].allowed
                let index: Int = settings.ratioIndices[selectorIndex]
                if index >= 0, index < allowed.count { parts.append("ratio \(allowed[index])") }
                actions = [Self.fasterAction, Self.slowerAction] + shared
            }
            if let dialIndex, let turn = pending, turn.dial == dialIndex {
                parts.append(turn.steps > 0 ? "pending +\(turn.steps)"
                                            : "pending \(SceneAnnouncements.minusSign)\(-turn.steps)")
            }
            if let control = try? ObjectControl(id: gear, label: Self.gearLabel(level: level, gear: gear),
                                                value: parts.joined(separator: ", "), kind: .adjustable,
                                                actions: actions) {
                list.append(control)
            }
        }
        return (try? SceneControls(list)) ?? Self.noControls
    }

    // MARK: - Labels (R03-G02-07 T-R03G0207-021, FR-R03G0207-009; spec US4 scenario 3)

    /// The spoken label of gear `gear` (n = gear + 1, d = its dial + 1, k = its selector + 1, shape the dial's clue
    /// name from ``ClockClueSet/gear(dial:)``): "Gear n, phase dial d, shape", "Gear n, phase dial d and ratio
    /// selector k, shape", "Gear n, ratio selector k" or, for a gear with no control, "Gear n".
    ///
    /// Range: any gear index (no control found gives "Gear n"). Cost: O(dials + selectors). Deterministic.
    public static func gearLabel(level: RippleClockworkLevel, gear: Int) -> String {
        var dial: Int?
        for (index, candidate) in level.dials.enumerated() where candidate.gear == gear { dial = index }
        var selector: Int?
        for (index, candidate) in level.ratios.enumerated() where candidate.gear == gear { selector = index }
        var text: String = "Gear \(gear + 1)"
        switch (dial, selector) {
        case (let d?, let k?): text += ", phase dial \(d + 1) and ratio selector \(k + 1)"
        case (let d?, nil): text += ", phase dial \(d + 1)"
        case (nil, let k?): text += ", ratio selector \(k + 1)"
        case (nil, nil): break
        }
        if let d = dial, let clue = ClockClueSet.gear(dial: d) { text += ", " + clue.name }
        return text
    }

    /// The spoken label of node `node` (an index into `level.nodes`): "Node k of n, shape, tick t" with k = its
    /// order + 1, n the node count, shape its clue name (``ClockClueSet/node(order:)``) and t its scheduled tick.
    ///
    /// Range: a node index outside the level gives "Node". Cost: O(1). Deterministic.
    public static func nodeLabel(level: RippleClockworkLevel, node: Int) -> String {
        guard node >= 0, node < level.nodes.count else { return "Node" }
        let spec: ClockNode = level.nodes[node]
        var text: String = "Node \(spec.order + 1) of \(level.nodes.count)"
        if let clue = ClockClueSet.node(order: spec.order) { text += ", " + clue.name }
        return text + ", tick \(spec.tick)"
    }

    /// The spoken label of capsule `volume` (an index into `level.volumes`): "Capsule v, crosses" (v = volume + 1,
    /// the capsule clue's name ``ClockClueSet/capsule``).
    ///
    /// Range: any index (no bounds are needed for the text). Cost: O(1). Deterministic.
    public static func capsuleLabel(level: RippleClockworkLevel, volume: Int) -> String {
        "Capsule \(volume + 1), " + ClockClueSet.capsule.name
    }

    /// An empty control set; the force-try cannot trap (no control, no duplicate).
    static let noControls: SceneControls = try! SceneControls([])

    // MARK: - Refusals

    /// The feedback for an action the rules refused (research D9): the refusal's cue with the gear of the action's
    /// dial or selector (nil for undo, redo, restart, commit and an unknown control), then the announcement when the
    /// reason has one. `staleTick` is a caller timing fault: cue `none` and no announcement. `levelEnded` uses the
    /// failed text when `state` (the state the action was refused on; when nil, the last state this controller saw)
    /// has failed, else the solved text. `ratioOutOfRange` says "No faster ratio" for a shift by a positive amount and
    /// "No slower ratio" otherwise. Nothing is retried and nothing changes: the selection and pending turn stay.
    ///
    /// Range: any refusal and action. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: RippleClockworkAction,
                         state: RippleClockworkState? = nil) -> ClockInteractionOutput {
        let gear: Int?
        switch action {
        case .turn(let index, _, _), .set(let index, _, _):
            gear = index >= 0 && index < level.dials.count ? level.dials[index].gear : nil
        case .shift(let index, _, _):
            gear = index >= 0 && index < level.ratios.count ? level.ratios[index].gear : nil
        case .undo, .redo, .restart, .commit:
            gear = nil
        }
        let cue: RejectCue = rejection.reason == .staleTick ? .none : rejection.cue
        var feedback: [ClockFeedback] = [.cue(cue, gear: gear)]
        if let text = Self.announcement(rejection.reason, action: action, status: state?.status ?? lastStatus) {
            feedback.append(.announce(text))
        }
        return output(feedback: feedback)
    }

    /// The announcement of a refusal reason (research D9), or nil for `staleTick` (a caller timing fault, never a
    /// player's move). `action` picks the faster or slower text of `ratioOutOfRange`; `status` the solved or failed
    /// text of `levelEnded`.
    ///
    /// Range: every reason. Cost: O(1). Deterministic.
    static func announcement(_ reason: RejectReason, action: RippleClockworkAction, status: ClockStatus) -> String? {
        switch reason {
        case .budgetExhausted: SceneAnnouncements.noMovesLeft
        case .levelEnded: levelEndedText(status)
        case .nothingToUndo: SceneAnnouncements.nothingToUndo
        case .nothingToRedo: SceneAnnouncements.nothingToRedo
        case .staleTick: nil
        case .unknownControl, .stepOutOfRange, .invalidAmount: SceneAnnouncements.notPossible
        case .ratioOutOfRange: ratioText(action)
        }
    }

    /// The `ratioOutOfRange` text: "No faster ratio" for a shift by a positive amount, "No slower ratio" for a shift
    /// by a negative one, the shared "not possible" text for any other action. Cost: O(1). Deterministic.
    static func ratioText(_ action: RippleClockworkAction) -> String {
        guard case .shift(_, let by, _) = action, by != 0 else { return SceneAnnouncements.notPossible }
        return by > 0 ? noFasterRatio : noSlowerRatio
    }

    /// The level-ended text: the shared out-of-moves text for any failed status (no moves left, or an impossible
    /// level), else the shared solved text.
    ///
    /// Range: any status. Cost: O(1). Deterministic.
    static func levelEndedText(_ status: ClockStatus) -> String {
        // R03-G06-06 T-011 (lift L4): the shared level-ended text.
        if case .failed = status { return SceneAnnouncements.levelEnded(failed: true) }
        return SceneAnnouncements.levelEnded(failed: false)
    }
}
