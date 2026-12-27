// GradientLocksmithInputMap — feature R03-G06-06 T-R03G0606-021, T-R03G0606-023, T-R03G0606-025 (agent I)
// (FR-R03G0606-004, 007 … 010; SC-R03G0606-003 … 005; clarifications 4, 8, 9; research D7, D10; data-model.md
// §LockKeyCommand, §Accessibility elements; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md §GradientLocksmithScene). The non-touch
// paths of the controller and its fixed English text table:
//   - `LockKeyCommand`, the closed set of keyboard and accessibility commands (research D7), and its key table as
//     plain data (`SceneKeyBinding` rows; the iOS input view maps them to `UIKeyCommand`s): ↑ / ↓ select the next
//     wheel outward or inward (no wrap; from no wheel, the core or the outermost), Tab / ⇧Tab the next or previous
//     free wheel and P / ⇧P the next or previous pin (both wrapping, `SceneSelectionCycle`), → / ← turn the selected
//     wheel +1 / −1, Escape clear, ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset view (13 kinds, 14 rows);
//   - the command handling: a turn goes through the same `SteppedCommit` mapping as a twist, so a keyboard or
//     VoiceOver intent costs the moves of the same touch intent; a turn of a fixed or geared wheel gives the cue and
//     text of a blocked drag and sends nothing; with no wheel selected it announces "Select a wheel first"; while the
//     level is solved or failed it announces the shared level-ended text; undo, redo, restart and check always pass
//     (the rules judge them);
//   - `controls(level:state:)`: one adjustable control per wheel (id w; every kind, so a fixed or geared wheel can
//     answer), one static control per pin (id 1000 + p); the shared "Reset view" is the scene container's (id −1);
//   - the readings of research D10: numbers from 1, hues by `HueStep.name` (number and glyph), never colour names;
//   - `accepted(_:state:)`, `rejected(_:action:state:)`, `refusalText` and `commitText`: the table of the spec's
//     clarifications on the shared `SceneAnnouncements` (`staleTick`: no text).
// R03-G06-06 T-R03G0606-037 (agent P2): the four action names, their lookup and the five history key rows come from
// the shared `SceneHistoryCommand` through ``GradientLocksmithInputMap/history`` (same names, keys and order).
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lifts M2, M3): the reset view's moved flag is the return of the
// shared `TwistControlGesture.resetView()`, and the container's reset view and the named actions of
// `accessibility(_:control:state:tick:)` map to commands through the shared `SceneHistoryCommandMap.command(for:)`.
// Pure and deterministic: no clock, no randomness, no UIKit.
import GradientLocksmithCore
import VisualCoreMath
import VisualCoreScenes

/// The keyboard and accessibility commands of Gradient Locksmith (research D7, data-model.md §LockKeyCommand).
///
/// Range: thirteen kinds; `turn(d)` carries +1 or −1 from the table (any other value sends nothing). Cost: O(1).
/// Deterministic.
public enum LockKeyCommand: Sendable, Equatable, Hashable {
    /// Select the next wheel outward (↑), stopping at the outermost; from no wheel selected, wheel 1 (the core).
    case selectOutward
    /// Select the next wheel inward (↓), stopping at the core; from no wheel selected, the outermost wheel.
    case selectInward
    /// Select the next free wheel in wheel order (Tab), wrapping; from no free wheel selected, the first.
    case nextFree
    /// Select the previous free wheel (Shift-Tab), wrapping; from no free wheel selected, the last.
    case previousFree
    /// Select the next pin in level order (P), wrapping; from no pin selected, pin 1.
    case nextPin
    /// Select the previous pin (Shift-P), wrapping; from no pin selected, the last pin.
    case previousPin
    /// Turn the selected wheel by `direction` sectors (→ +1, ← −1, accessibility increment and decrement).
    case turn(Int)
    /// Clear the selection and any pending turn (Escape).
    case clearSelection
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
}

/// The key table, the accessibility controls and the fixed texts of Gradient Locksmith (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform.
public enum GradientLocksmithInputMap {
    /// The named action of a wheel's control that sends undo: "Undo". Range: fixed. Cost: O(1). Deterministic.
    public static let undoAction: String = SceneHistoryCommand.undoAction
    /// The named action of a wheel's control that sends redo: "Redo". Range: fixed. Cost: O(1). Deterministic.
    public static let redoAction: String = SceneHistoryCommand.redoAction
    /// The named action of a wheel's control that sends restart: "Restart". Range: fixed. Cost: O(1). Deterministic.
    public static let restartAction: String = SceneHistoryCommand.restartAction
    /// The named action of a wheel's control that sends commit: "Check". Range: fixed. Cost: O(1). Deterministic.
    public static let checkAction: String = SceneHistoryCommand.checkAction
    /// The text of a turn with no wheel selected (FR-R03G0606-007): "Select a wheel first".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let selectWheelFirst: String = "Select a wheel first"

    /// The key table (research D7), 14 rows: ↑, ↓, Tab, ⇧Tab, P, ⇧P, →, ←, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0. Inputs are
    /// `SceneKeyInput.upArrow`, `.downArrow`, "\t", "p", `.rightArrow`, `.leftArrow`, `.escape`, "z", "r", " " and "0".
    ///
    /// Range: 14 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<LockKeyCommand>] = {
        let rows: [SceneKeyBinding<LockKeyCommand>] = [
            SceneKeyBinding(input: SceneKeyInput.upArrow, modifiers: [], command: .selectOutward),
            SceneKeyBinding(input: SceneKeyInput.downArrow, modifiers: [], command: .selectInward),
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextFree),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousFree),
            SceneKeyBinding(input: "p", modifiers: [], command: .nextPin),
            SceneKeyBinding(input: "p", modifiers: [.shift], command: .previousPin),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .turn(1)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .turn(-1)),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    /// The five history commands of the shared kit (R03-G06-06 T-R03G0606-037): undo, redo, restart, check and reset
    /// view; their key rows ⌘Z, ⇧⌘Z, ⌘R, Space and 0 end ``bindings``.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    static let history: SceneHistoryCommandMap<LockKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)`).
    ///
    /// Range: any input. Cost: O(table rows) = O(14). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> LockKeyCommand? {
        SceneKeyBinding<LockKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    /// The command of a control's named action ("Undo", "Redo", "Restart", "Check"), or nil for any other name.
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public static func command(action name: String) -> LockKeyCommand? {
        history.command(action: name) // R03-G06-06 T-R03G0606-037: `SceneHistoryCommand.named`
    }

    // MARK: - Accessibility controls

    /// The accessibility controls (FR-R03G0606-008): every wheel in wheel order, then every pin in level order.
    ///   - wheel w: id w, label ``wheelLabel(_:)``, value ``wheelValue(_:level:offsets:)``, kind `.adjustable` (every
    ///     kind: an adjustment of a fixed or geared wheel answers with its cue and text), actions "Undo", "Redo",
    ///     "Restart", "Check";
    ///   - pin p: id 1000 + p, label ``pinLabel(_:)``, value ``pinValue(_:level:offsets:)``, kind `.staticElement`, no
    ///     action (activating it reads it).
    /// The values are those of the state's offsets; a state of another level gives the level's start offsets. The
    /// shared "Reset view" is the scene container's own element (id −1), not listed here.
    ///
    /// Range: wheels + pins controls (≤ 66). Cost: O(W · S + pins) plus one judgement. Deterministic.
    public static func controls(level: GradientLocksmithLevel, state: GradientLocksmithState) -> [ObjectControl] {
        let shown: LockOffsets = offsets(level: level, state: state)
        let judged: LockJudgement = GradientLocksmithLock.judge(level, offsets: shown)
        let shared: [String] = SceneHistoryCommand.actionNames // R03-G06-06 T-R03G0606-037
        var list: [ObjectControl] = []
        list.reserveCapacity(level.wheels.count + level.pins.count)
        for wheel in level.wheels.indices {
            if let control = try? ObjectControl(id: wheel, label: wheelLabel(wheel),
                                                value: wheelValue(wheel, level: level, offsets: shown),
                                                kind: .adjustable, actions: shared) {
                list.append(control)
            }
        }
        for pin in level.pins.indices {
            if let control = try? ObjectControl(id: GradientLocksmithPicking.pinElementBase + pin,
                                                label: pinLabel(pin),
                                                value: pinValue(pin, level: level, judgement: judged),
                                                kind: .staticElement) {
                list.append(control)
            }
        }
        return list
    }

    // MARK: - Readings

    /// The spoken label of wheel `wheel`: "Wheel <wheel + 1>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func wheelLabel(_ wheel: Int) -> String {
        "Wheel \(wheel + 1)"
    }

    /// The value of wheel `wheel` at `offsets` (research D10, FR-R03G0606-004), groups joined by "; ":
    ///   - its kind: "fixed", "free", or "geared on wheel <d + 1>, with it" / "geared on wheel <d + 1>, against it";
    ///   - its offset: "sector <r + 1> of <S>" (r its offset wrapped into 0 … S − 1; a missing offset reads 0);
    ///   - when pins stand on its seams (inner or outer), "shows <HueStep.name> at spoke <q + 1>, …" for each such
    ///     spoke in ascending order, the hue `GradientLocksmithLock.shown` gives at `offsets`;
    ///   - since R03-G06-07, its clash clause ``clashes(_:level:offsets:)`` when that is not empty.
    /// An index outside the level gives "".
    ///
    /// Example: "geared on wheel 2, against it; sector 3 of 6; shows hue 4 (triangle, two marks) at spoke 1".
    ///
    /// Range: any index and offsets. Cost: O(pins + S). Deterministic.
    public static func wheelValue(_ wheel: Int, level: GradientLocksmithLevel, offsets: LockOffsets) -> String {
        guard wheel >= 0, wheel < level.wheels.count else { return "" }
        let lockWheel: LockWheel = level.wheels[wheel]
        let kind: String
        switch lockWheel.kind {
        case .fixed: kind = "fixed"
        case .free: kind = "free"
        case .geared:
            let side: String = lockWheel.sign == -1 ? "against it" : "with it"
            kind = "geared on wheel \((lockWheel.driver ?? 0) + 1), " + side
        }
        let raw: Int = wheel < offsets.wheels.count ? offsets.wheels[wheel] : 0
        let offset: Int = SteppedCommit.wrap(raw, places: level.sectors)
        var groups: [String] = [kind, "sector \(offset + 1) of \(level.sectors)"]
        var spokes: [Int] = []
        for pin in level.pins where (pin.seam == wheel || pin.seam + 1 == wheel) && !spokes.contains(pin.spoke) {
            spokes.append(pin.spoke)
        }
        spokes.sort()
        if !spokes.isEmpty {
            var parts: [String] = []
            for spoke in spokes {
                let hue: HueStep = GradientLocksmithLock.shown(level, offsets: offsets, wheel: wheel, spoke: spoke)
                parts.append(hue.name + " at spoke \(spoke + 1)")
            }
            groups.append("shows " + parts.joined(separator: ", "))
        }
        let clash: String = clashes(wheel, level: level, offsets: offsets)
        if !clash.isEmpty { groups.append(clash) }
        return groups.joined(separator: "; ")
    }

    /// The clash clause of wheel `wheel` at `offsets` (R03-G06-07, clarification 5, research D11): for each neighbour
    /// in wheel order (wheel − 1 across seam wheel − 1, then wheel + 1 across seam wheel) whose shared unpinned seam
    /// places `GradientLocksmithLock.judge(level, offsets:).conflicts` lists, "same hue as wheel <k + 1> at spoke
    /// <q + 1>" or "same hue as wheel <k + 1> at spokes <q1 + 1>, <q2 + 1>, …" with spokes ascending; the clauses
    /// joined by "; ". "" when the wheel clashes with no neighbour or the index is outside the level.
    ///
    /// Example: "same hue as wheel 1 at spoke 3; same hue as wheel 3 at spokes 1, 4".
    ///
    /// Range: any index and offsets. Cost: one judgement, O(pins + W · S). Deterministic.
    public static func clashes(_ wheel: Int, level: GradientLocksmithLevel, offsets: LockOffsets) -> String {
        guard wheel >= 0, wheel < level.wheels.count else { return "" }
        let conflicts: [LockReason] = GradientLocksmithLock.judge(level, offsets: offsets).conflicts
        var clauses: [String] = []
        for (seam, neighbour) in [(wheel - 1, wheel - 1), (wheel, wheel + 1)] {
            var spokes: [Int] = []
            for conflict in conflicts {
                if case .conflict(let conflictSeam, let spoke) = conflict, conflictSeam == seam {
                    spokes.append(spoke)
                }
            }
            guard !spokes.isEmpty else { continue }
            spokes.sort()
            let numbers: String = spokes.map { String($0 + 1) }.joined(separator: ", ")
            let noun: String = spokes.count == 1 ? "spoke" : "spokes"
            clauses.append("same hue as wheel \(neighbour + 1) at \(noun) \(numbers)")
        }
        return clauses.joined(separator: "; ")
    }

    /// The announced reading of wheel `wheel` (FR-R03G0606-004): ``wheelLabel(_:)``, ", ", then
    /// ``wheelValue(_:level:offsets:)``; the label alone for an index outside the level.
    ///
    /// Range: any index and offsets. Cost: as ``wheelValue(_:level:offsets:)``. Deterministic.
    public static func wheelReading(_ wheel: Int, level: GradientLocksmithLevel, offsets: LockOffsets) -> String {
        joined(wheelLabel(wheel), wheelValue(wheel, level: level, offsets: offsets))
    }

    /// The spoken label of pin `pin`: "Pin <pin + 1>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func pinLabel(_ pin: Int) -> String {
        "Pin \(pin + 1)"
    }

    /// The value of pin `pin` at `offsets` (research D10, FR-R03G0606-004), from
    /// `GradientLocksmithLock.judge(level, offsets:).pins[pin]` and the pin's δ: "between wheel <s + 1> and wheel
    /// <s + 2>, spoke <q + 1>: inner <HueStep.name>, needs <HueStep.name>, shows <HueStep.name>, holds" (or
    /// "differs"); the held word is the judgement's `holds`. An index outside the level gives "".
    ///
    /// Range: any index and offsets. Cost: one judgement. Deterministic.
    public static func pinValue(_ pin: Int, level: GradientLocksmithLevel, offsets: LockOffsets) -> String {
        guard pin >= 0, pin < level.pins.count else { return "" }
        return pinValue(pin, level: level, judgement: GradientLocksmithLock.judge(level, offsets: offsets))
    }

    /// The announced reading of pin `pin` (FR-R03G0606-004): ``pinLabel(_:)``, ", ", then
    /// ``pinValue(_:level:offsets:)``; the label alone for an index outside the level.
    ///
    /// Range: any index and offsets. Cost: one judgement. Deterministic.
    public static func pinReading(_ pin: Int, level: GradientLocksmithLevel, offsets: LockOffsets) -> String {
        joined(pinLabel(pin), pinValue(pin, level: level, offsets: offsets))
    }

    // MARK: - Refusal and commit texts

    /// The announcement of a refusal (the spec's clarifications), or nil for `staleTick` (a caller timing fault):
    ///   - levelEnded: `SceneAnnouncements.levelEnded(failed:)` of `state`'s status (out of moves when failed, else
    ///     solved);
    ///   - unknownControl, badDirection: the shared "not possible" text;
    ///   - fixedWheel: "Wheel <w + 1> is fixed";
    ///   - gearedWheel: "Wheel <w + 1> follows wheel <d + 1> — turn wheel <d + 1>" (d its driver);
    ///   - budgetExhausted: the shared no-moves text; nothingToUndo, nothingToRedo: the shared texts.
    /// A fixed or geared reason without such a wheel of the level gives the shared "not possible" text.
    ///
    /// Range: every reason. Cost: O(1). Deterministic.
    public static func refusalText(_ reason: LockRejectReason, wheel: Int?, level: GradientLocksmithLevel,
                                   state: GradientLocksmithState) -> String? {
        switch reason {
        case .levelEnded:
            return SceneAnnouncements.levelEnded(failed: GradientLocksmithInteraction.isFailed(state.status))
        case .staleTick:
            return nil
        case .unknownControl, .badDirection:
            return SceneAnnouncements.notPossible
        case .fixedWheel:
            guard let wheel, wheel >= 0, wheel < level.wheels.count else { return SceneAnnouncements.notPossible }
            return "Wheel \(wheel + 1) is fixed"
        case .gearedWheel:
            guard let wheel, wheel >= 0, wheel < level.wheels.count, level.wheels[wheel].kind == .geared,
                  let driver = level.wheels[wheel].driver else { return SceneAnnouncements.notPossible }
            return "Wheel \(wheel + 1) follows wheel \(driver + 1) \u{2014} turn wheel \(driver + 1)"
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The announcement after an accepted commit (the spec's clarifications): solved → the shared solved text;
    /// blocked by an unmet pin at (s, q) → "Not open yet — the pin at seam <s + 1>, spoke <q + 1> differs"; blocked
    /// by a conflict at (s, q) → "Not open yet — seam <s + 1>, spoke <q + 1> shows one hue on both sides"; failed →
    /// the shared out-of-moves text (`SceneAnnouncements.levelEnded(failed: true)`); playing → nil.
    ///
    /// Range: every status. Cost: O(1). Deterministic.
    public static func commitText(_ status: LockStatus) -> String? {
        switch status {
        case .playing:
            return nil
        case .solved:
            return SceneAnnouncements.solved
        case .blocked(.pinUnmet(let seam, let spoke)):
            return "Not open yet \u{2014} the pin at seam \(seam + 1), spoke \(spoke + 1) differs"
        case .blocked(.conflict(let seam, let spoke)):
            return "Not open yet \u{2014} seam \(seam + 1), spoke \(spoke + 1) shows one hue on both sides"
        case .failed:
            return SceneAnnouncements.levelEnded(failed: true)
        }
    }

    // MARK: - Helpers

    /// ``pinValue(_:level:offsets:)`` from an existing judgement of the level (the controls judge once). An index
    /// outside the judgement gives "". Cost: O(1). Deterministic.
    static func pinValue(_ pin: Int, level: GradientLocksmithLevel, judgement: LockJudgement) -> String {
        guard pin >= 0, pin < level.pins.count, pin < judgement.pins.count else { return "" }
        let lockPin: LockPin = level.pins[pin]
        let state: LockPinState = judgement.pins[pin]
        return "between wheel \(lockPin.seam + 1) and wheel \(lockPin.seam + 2), spoke \(lockPin.spoke + 1): "
            + "inner \(state.inner.name), needs \(lockPin.demand(inner: state.inner).name), "
            + "shows \(state.outer.name), " + (state.holds ? "holds" : "differs")
    }

    /// `label`, then ", " and `value` when `value` is not empty. Cost: O(length).
    static func joined(_ label: String, _ value: String) -> String {
        value.isEmpty ? label : label + ", " + value
    }

    /// The state's offsets when they belong to `level` (fingerprint and one in-range offset per wheel), else the
    /// level's start offsets. Cost: O(W).
    static func offsets(level: GradientLocksmithLevel, state: GradientLocksmithState) -> LockOffsets {
        let wheels: [Int] = state.offsets.wheels
        guard state.levelFingerprint == level.fingerprint, wheels.count == level.wheels.count else {
            return level.startOffsets
        }
        for offset in wheels where offset < 0 || offset >= level.sectors { return level.startOffsets }
        return state.offsets
    }
}

extension GradientLocksmithInteraction {
    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play state and the caller's tick for any action
    /// (FR-R03G0606-007; see ``LockKeyCommand`` for each kind).
    ///
    /// A selection command selects (discarding a pending turn on another wheel) and announces the part's reading at
    /// the state's offsets. `.turn(d)` turns the selected wheel: with no wheel selected it announces "Select a wheel
    /// first"; on a fixed or geared wheel it gives the cue and text of a blocked drag; with a state of another level
    /// it does nothing; while the level is solved or failed it announces the shared level-ended text; otherwise it
    /// sends the one action of `SteppedCommit.resolve` (`.turn` for ±1; any other d sends nothing). Undo, redo,
    /// restart and check clear the pending turn and send their action. Reset view returns the orbit to the authored
    /// view of the framed aspect.
    ///
    /// Every command first ends a sweep or press in progress (`TwistControlSession.endForCommand()`): its pending
    /// count is discarded and the finger's release sends nothing; a camera drag or pinch goes on.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(W + pins) plus a reading (one judgement for a pin).
    /// Deterministic.
    public mutating func command(_ command: LockKeyCommand, state: GradientLocksmithState,
                                 tick: Int) -> LockInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: a command ends the sweep; its release sends nothing
        lastState = state
        lastTick = tick
        let shown: LockOffsets = shownOffsets(state)
        switch command {
        case .selectOutward, .selectInward:
            let count: Int = level.wheels.count
            guard count > 0 else { return output() }
            let outward: Bool = command == .selectOutward
            var next: Int = outward ? 0 : count - 1
            if case .wheel(let current) = selection, current >= 0, current < count {
                next = outward ? min(current + 1, count - 1) : max(current - 1, 0)
            }
            return read(.wheel(next), offsets: shown)
        case .nextFree, .previousFree:
            var current: Int? = nil
            if case .wheel(let wheel) = selection { current = wheel }
            guard let next = SceneSelectionCycle.next(in: level.freeWheels, current: current,
                                                      forward: command == .nextFree) else { return output() }
            return read(.wheel(next), offsets: shown)
        case .nextPin, .previousPin:
            var current: Int? = nil
            if case .pin(let pin) = selection { current = pin }
            guard let next = SceneSelectionCycle.next(count: level.pins.count, current: current,
                                                      forward: command == .nextPin) else { return output() }
            return read(.pin(next), offsets: shown)
        case .turn(let direction):
            guard case .wheel(let wheel) = selection, wheel >= 0, wheel < level.wheels.count else {
                return output(feedback: [.announce(GradientLocksmithInputMap.selectWheelFirst)])
            }
            guard isFree(wheel) else { return output(feedback: blockedFeedback(wheel)) }
            guard consistent(state) else { return output() }
            if Self.hasEnded(state.status) {
                let failed: Bool = Self.isFailed(state.status)
                return output(feedback: [.announce(SceneAnnouncements.levelEnded(failed: failed))])
            }
            pending = nil
            guard let action = commitAction(wheel: wheel, count: direction, offsets: state.offsets,
                                            tick: tick) else { return output() }
            return output(actions: [action])
        case .clearSelection:
            choose(nil)
            pending = nil
            return output()
        case .undo:
            pending = nil
            return output(actions: [.undo(control: "undo", tick: tick)])
        case .redo:
            pending = nil
            return output(actions: [.redo(control: "redo", tick: tick)])
        case .restart:
            pending = nil
            return output(actions: [.restart(control: "restart", tick: tick)])
        case .check:
            pending = nil
            return output(actions: [.commit(control: "commit", tick: tick)])
        case .resetView:
            return output(cameraChanged: gesture.resetView()) // R03-G08-06 lift M2: true when the orbit had moved
        }
    }

    // MARK: - Accessibility

    /// Performs an accessibility action on element `id` (wheel id w, pin element id 1000 + p; data-model.md
    /// §Accessibility elements): increment and decrement on a wheel select it (when it is not the selection) and go
    /// through ``command(_:state:tick:)`` as `.turn(+1)` and `.turn(−1)`, so a fixed or geared wheel answers with its
    /// cue and text; activate on a wheel or a pin selects it and announces its reading; a named action ("Undo",
    /// "Redo", "Restart", "Check") and the container's reset view go through ``command(_:state:tick:)``. Any other
    /// action or id changes nothing.
    ///
    /// The action first ends a sweep or press in progress, as every command does.
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: GradientLocksmithState,
                                       tick: Int) -> LockInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: before anything is selected; again in `command`: no effect
        lastState = state
        lastTick = tick
        let pinBase: Int = GradientLocksmithPicking.pinElementBase
        switch action {
        case .resetView, .named:
            // R03-G08-06 lift M3: reset view → `.resetView`, a named action → its history command, else nothing.
            guard let next = GradientLocksmithInputMap.history.command(for: action) else { return output() }
            return command(next, state: state, tick: tick)
        case .activate:
            if id >= 0, id < level.wheels.count { return read(.wheel(id), offsets: shownOffsets(state)) }
            if id >= pinBase, id - pinBase < level.pins.count {
                return read(.pin(id - pinBase), offsets: shownOffsets(state))
            }
            return output()
        case .increment, .decrement:
            guard id >= 0, id < level.wheels.count else { return output() }
            if selection != .wheel(id) { choose(.wheel(id)) }
            return command(.turn(action == .increment ? 1 : -1), state: state, tick: tick)
        }
    }

    // MARK: - Accepted and refused actions

    /// The feedback after the rules accepted `action` (the spec's clarifications), with `state` the play's new state:
    /// after a turn, the turned wheel's reading (``GradientLocksmithInputMap/wheelReading(_:level:offsets:)``); after
    /// undo, redo or restart, the reading of the selected wheel or pin, or nothing with no selection; after a commit,
    /// ``GradientLocksmithInputMap/commitText(_:)`` of the new status. Readings use the state's offsets (the level's
    /// start offsets for a state of another level). Nothing changes.
    ///
    /// Range: any action and state. Cost: one reading (one judgement for a pin). Deterministic.
    public func accepted(_ action: GradientLocksmithAction, state: GradientLocksmithState) -> [LockFeedback] {
        let shown: LockOffsets = shownOffsets(state)
        switch action {
        case .turn(let wheel, _, _, _):
            guard wheel >= 0, wheel < level.wheels.count else { return [] }
            return [.announce(GradientLocksmithInputMap.wheelReading(wheel, level: level, offsets: shown))]
        case .undo, .redo, .restart:
            switch selection {
            case .wheel(let wheel)? where wheel >= 0 && wheel < level.wheels.count:
                return [.announce(GradientLocksmithInputMap.wheelReading(wheel, level: level, offsets: shown))]
            case .pin(let pin)? where pin >= 0 && pin < level.pins.count:
                return [.announce(GradientLocksmithInputMap.pinReading(pin, level: level, offsets: shown))]
            default:
                return []
            }
        case .commit:
            guard let text = GradientLocksmithInputMap.commitText(state.status) else { return [] }
            return [.announce(text)]
        }
    }

    /// The feedback for an action the rules refused (FR-R03G0606-009): the refusal's own cue (as
    /// `GradientLocksmithPlay` gives it; `none` for staleTick, levelEnded and nothing to undo or redo), then the
    /// announcement when the reason has one (``GradientLocksmithInputMap/refusalText(_:wheel:level:state:)`` with the
    /// turned wheel, nil for undo, redo, restart, commit and a wheel outside the level). Nothing is retried and
    /// nothing changes: the selection and the pending turn stay.
    ///
    /// Range: any refusal, action and state. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: GradientLocksmithAction,
                         state: GradientLocksmithState) -> [LockFeedback] {
        var wheel: Int? = nil
        if case .turn(let index, _, _, _) = action, index >= 0, index < level.wheels.count { wheel = index }
        var feedback: [LockFeedback] = [.cue(rejection.cue)]
        if let text = GradientLocksmithInputMap.refusalText(rejection.reason, wheel: wheel, level: level,
                                                            state: state) {
            feedback.append(.announce(text))
        }
        return feedback
    }

    // MARK: - Helpers

    /// Selects `part` (discarding a pending turn on another wheel) and announces its reading at `offsets`.
    /// Cost: one reading. Deterministic.
    mutating func read(_ part: LockSelection, offsets: LockOffsets) -> LockInteractionOutput {
        choose(part)
        let text: String
        switch part {
        case .wheel(let wheel): text = GradientLocksmithInputMap.wheelReading(wheel, level: level, offsets: offsets)
        case .pin(let pin): text = GradientLocksmithInputMap.pinReading(pin, level: level, offsets: offsets)
        }
        return output(feedback: [.announce(text)])
    }
}
