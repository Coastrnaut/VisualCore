// HarmonicArchipelagoInputMap — feature R03-G04-06 T-R03G0406-014, T-R03G0406-016, T-R03G0406-018 (agent C)
// (FR-R03G0406-004, 007 … 010; SC-R03G0406-004, 005; clarification 1; research D6, D7; data-model.md
// §ArchipelagoKeyCommand, §Accessibility elements, §ArchipelagoFeedback; contract
// specs/r03-g04-06-touch-and-spatial-interaction/contracts/interaction.md). The non-touch paths of the controller and
// its fixed English text table:
//   - `ArchipelagoKeyCommand`, the closed set of keyboard and accessibility commands, and its key table as plain data
//     (`SceneKeyBinding` rows; the iOS input view maps them to `UIKeyCommand`s): Tab / ⇧Tab next or previous island
//     with an adjustable control, B / ⇧B next or previous bridge, → / ← pending phase ±1, ↑ / ↓ pending mode ±1,
//     digits 1 … 8 mode place d, Return apply, Escape clear, ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset
//     view (16 command kinds, 23 rows);
//   - the command handling: every path ends in the same `SteppedCommit` mapping as a gesture (research D4), so a
//     keyboard or VoiceOver intent costs the moves of the same touch intent; place d sets the pending mode count to
//     (d − 1) − a (nothing pending for d − 1 = a, nothing at all for d above the island's allowed mode count n); a
//     count pending on one control of the island is replaced, without a move, by input on its other control; input
//     on a fixed control gives the cue `lockIsland` and the fixed text;
//   - `controls(level:state:pending:)`: per island in level order one adjustable element per adjustable control
//     (mode id i, phase id 400 + i) or one static element (id i) when the island is fixed in both, then one static
//     element per bridge (id 100 + b);
//   - the bridge reading of clarification 1: the state word "holds" or "unsafe" from
//     `ArchipelagoMembraneStates(level:settings:).held[b]`, then ", misses stone s", ", touches storm v" or ", crosses
//     bridge c" when the judgement's first reason (`HarmonicArchipelagoField.judge(_:settings:).reason`) names b;
//   - `rejected(_:action:state:)` and the refusal table of research D7 on the shared `SceneAnnouncements`
//     (`staleTick`: cue `none`, no text).
// Spoken numbers are 1-based: island i is "Island <i + 1>", bridge b "Bridge <b + 1>", stone s (its order on the
// bridge) "stone <s + 1>", volume v "storm <v + 1>", step s "step <s + 1>", place a "place <a + 1> of n"; a mode m is
// the island's mode number itself (its lobe count). Pure and deterministic: no clock, no randomness, no UIKit.
// R03-G06-06 T-R03G0606-011 (research D8): the level-ended text, the wrapped preview place and the island and bridge
// cycling are the shared `SceneAnnouncements.levelEnded(failed:)`, `SteppedCommit.wrap(_:places:)` and
// `SceneSelectionCycle` (lifts L4, L2, L3).
// R03-G06-06 T-R03G0606-037 (agent P2): the four action names, their lookup and the five history key rows come from
// the shared `SceneHistoryCommand` through ``HarmonicArchipelagoInputMap/history`` (same names, keys and order); the
// pending counts use `SteppedDrag.nudge` and `SteppedDrag.place`.
// R03-G07-06 T-R03G0706-009 (research D8, lift L3): the minus sign and the signed pending count are the shared
// `SceneAnnouncements.minusSign` and `SceneAnnouncements.signed(_:)` (byte-equal); the local copies are gone.
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lifts M2, M3): the reset view's moved flag is the return of the
// shared `TwistControlGesture.resetView()`, and the container's reset view and the named actions of
// `accessibilityCommand(_:control:)` map to commands through the shared `SceneHistoryCommandMap.command(for:)`.
import HarmonicArchipelagoCore
import VisualCoreMath
import VisualCoreScenes

/// The keyboard and accessibility commands of Harmonic Archipelago (research D6, data-model.md
/// §ArchipelagoKeyCommand).
///
/// Range: sixteen kinds; `modePlace(d)` carries a digit 1 … 8 from the table (any value is accepted and does nothing
/// when it names no place). Cost: O(1). Deterministic.
public enum ArchipelagoKeyCommand: Sendable, Equatable, Hashable {
    /// Select the next island with an adjustable control in level order (Tab), wrapping; from none, the first.
    case nextIsland
    /// Select the previous island with an adjustable control (Shift-Tab), wrapping; from none, the last.
    case previousIsland
    /// Select and read the next bridge (B), wrapping; from no bridge selected, the first.
    case nextBridge
    /// Select and read the previous bridge (Shift-B), wrapping; from no bridge selected, the last.
    case previousBridge
    /// Pending phase count of the selected island + 1, clamped to S − 1 (→, phase element increment).
    case phaseUp
    /// Pending phase count of the selected island − 1, clamped to −(S − 1) (←, phase element decrement).
    case phaseDown
    /// Pending mode count of the selected island + 1, clamped to n − 1 (↑, mode element increment).
    case modeUp
    /// Pending mode count of the selected island − 1, clamped to −(n − 1) (↓, mode element decrement).
    case modeDown
    /// The pending mode count that brings the selected island to place d (digit d, 1-based): (d − 1) − a.
    case modePlace(Int)
    /// Apply the pending count as one action (Return, accessibility activate).
    case apply
    /// Clear the pending count (Escape).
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
}

/// The key table, the accessibility controls and the fixed texts of Harmonic Archipelago (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform.
public enum HarmonicArchipelagoInputMap {
    /// The named action of an adjustable element that sends undo: "Undo".
    public static let undoAction: String = SceneHistoryCommand.undoAction
    /// The named action of an adjustable element that sends redo: "Redo".
    public static let redoAction: String = SceneHistoryCommand.redoAction
    /// The named action of an adjustable element that sends restart: "Restart".
    public static let restartAction: String = SceneHistoryCommand.restartAction
    /// The named action of an adjustable element that sends commit: "Check".
    public static let checkAction: String = SceneHistoryCommand.checkAction
    /// The highest mode-place digit: 8 (an island allows at most 8 modes).
    static let maxDigit: Int = 8

    /// The key table (data-model.md §ArchipelagoKeyCommand), 23 rows: Tab, ⇧Tab, B, ⇧B, →, ←, ↑, ↓, 1 … 8, Return,
    /// Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0. Inputs are "\t", "b", the four `SceneKeyInput` arrows, "1" … "8", "\r",
    /// `SceneKeyInput.escape`, "z", "r", " " and "0".
    ///
    /// Range: 23 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<ArchipelagoKeyCommand>] = {
        var rows: [SceneKeyBinding<ArchipelagoKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextIsland),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousIsland),
            SceneKeyBinding(input: "b", modifiers: [], command: .nextBridge),
            SceneKeyBinding(input: "b", modifiers: [.shift], command: .previousBridge),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .phaseUp),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .phaseDown),
            SceneKeyBinding(input: SceneKeyInput.upArrow, modifiers: [], command: .modeUp),
            SceneKeyBinding(input: SceneKeyInput.downArrow, modifiers: [], command: .modeDown),
        ]
        for digit in 1...maxDigit {
            rows.append(SceneKeyBinding(input: String(digit), modifiers: [], command: .modePlace(digit)))
        }
        rows += [
            SceneKeyBinding(input: "\r", modifiers: [], command: .apply),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearPending),
        ]
        return rows + history.bindings
    }()

    /// The five history commands of the shared kit (R03-G06-06 T-R03G0606-037): undo, redo, restart, check and reset
    /// view; their key rows ⌘Z, ⇧⌘Z, ⌘R, Space and 0 end ``bindings``.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    static let history: SceneHistoryCommandMap<ArchipelagoKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)`).
    ///
    /// Range: any input. Cost: O(table rows) = O(23). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> ArchipelagoKeyCommand? {
        SceneKeyBinding<ArchipelagoKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    /// The command of an element's named action ("Undo", "Redo", "Restart", "Check"), or nil for any other name.
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public static func command(action name: String) -> ArchipelagoKeyCommand? {
        history.command(action: name) // R03-G06-06 T-R03G0606-037: `SceneHistoryCommand.named`
    }

    // MARK: - Accessibility controls

    /// The accessibility controls (FR-R03G0406-008): per island in level order, then every bridge in level order.
    ///   - adjustable mode of island i: id i, label "Island <i + 1> mode", value "mode m, place <a + 1> of n" plus
    ///     ", pending +k, mode m′" (−k with U+2212) while `pending` names it, kind `.adjustable`, actions "Undo",
    ///     "Redo", "Restart", "Check";
    ///   - adjustable phase of island i: id 400 + i (``HarmonicArchipelagoPicking/phaseElementBase``), label "Island
    ///     <i + 1> phase", value "step <s + 1> of S" plus ", pending +k, step <s′ + 1>", kind `.adjustable`, the same
    ///     actions;
    ///   - island i fixed in both: id i, label "Island <i + 1>, fixed", value "mode m, step <s + 1>", kind
    ///     `.staticElement`, no action (activating it announces its fixed text);
    ///   - bridge b: id 100 + b, label ``bridgeLabel(_:level:)``, value ``bridgeState(_:level:settings:)`` at the
    ///     shown setting (the pending preview while a count is pending, as the drawing shows it), kind
    ///     `.staticElement`, no action (activating it reads it).
    /// Every island value (adjustable or fixed) then adds the bridge clause of R03-G04-07 (clarification 4,
    /// FR-R03G0407-009): "; bridges: " and, for each bridge touching the island in bridge order, "<b + 1> " and its
    /// state words (``bridgeState(_:level:settings:)``'s), joined by "; ", at the same shown setting as the bridge
    /// elements; an island on no bridge adds nothing.
    /// A state of another level gives the values of the level's start settings. The frames come from
    /// `SceneControls.elements` over ``HarmonicArchipelagoPicking/elementPickables(_:)``.
    ///
    /// Range: at most 2 · 8 + 8 = 24 controls. Cost: O(islands) plus one membrane-state pass and one judgement.
    /// Deterministic.
    public static func controls(level: HarmonicArchipelagoLevel, state: HarmonicArchipelagoState,
                                pending: ArchipelagoPendingStep?) -> [ObjectControl] {
        let shown: ArchipelagoSettings = settings(level: level, state: state)
        let preview: ArchipelagoSettings? = pending.flatMap { (step: ArchipelagoPendingStep) -> ArchipelagoSettings? in
            Self.preview(level: level, settings: shown, pending: step)
        }
        let shared: [String] = SceneHistoryCommand.actionNames // R03-G06-06 T-R03G0606-037
        let bridgeSettings: ArchipelagoSettings = preview ?? shown
        let held: [Bool] = ArchipelagoMembraneStates(level: level, settings: bridgeSettings).held
        let judged: ArchipelagoJudgement = HarmonicArchipelagoField.judge(level, settings: bridgeSettings)
        var list: [ObjectControl] = []
        for (island, spec) in level.islands.enumerated() {
            let modeIndex: Int = shown.modes[island]
            let step: Int = shown.steps[island]
            let clause: String = bridgeClause(island, level: level, held: held, judgement: judged)
            guard spec.isAdjustable else {
                if let control = try? ObjectControl(id: island, label: "Island \(island + 1), fixed",
                                                    value: "mode \(spec.modes[modeIndex]), step \(step + 1)"
                                                        + clause,
                                                    kind: .staticElement) {
                    list.append(control)
                }
                continue
            }
            if spec.hasModeControl {
                var value: String = "mode \(spec.modes[modeIndex]), place \(modeIndex + 1) of \(spec.modes.count)"
                if let pending, pending.control == ArchipelagoControl(island: island, kind: .mode), let preview {
                    value += ", pending " + SceneAnnouncements.signed(pending.steps)
                        + ", mode \(spec.modes[preview.modes[island]])"
                }
                value += clause
                if let control = try? ObjectControl(id: island, label: "Island \(island + 1) mode", value: value,
                                                    kind: .adjustable, actions: shared) {
                    list.append(control)
                }
            }
            if spec.hasPhaseControl {
                var value: String = "step \(step + 1) of \(spec.steps)"
                if let pending, pending.control == ArchipelagoControl(island: island, kind: .phase), let preview {
                    value += ", pending " + SceneAnnouncements.signed(pending.steps)
                        + ", step \(preview.steps[island] + 1)"
                }
                value += clause
                if let control = try? ObjectControl(id: HarmonicArchipelagoPicking.phaseElementBase + island,
                                                    label: "Island \(island + 1) phase", value: value,
                                                    kind: .adjustable, actions: shared) {
                    list.append(control)
                }
            }
        }
        for bridge in level.bridges.indices {
            if let control = try? ObjectControl(id: HarmonicArchipelagoPicking.bridgeBase + bridge,
                                                label: bridgeLabel(bridge, level: level),
                                                value: stateWords(bridge, held: held, judgement: judged),
                                                kind: .staticElement) {
                list.append(control)
            }
        }
        return list
    }

    // MARK: - Texts

    /// The spoken label of bridge `bridge`: "Bridge <b + 1>, island <x + 1> to island <y + 1>" with x and y its two
    /// islands in stored order; "Bridge <b + 1>" for an index outside the level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func bridgeLabel(_ bridge: Int, level: HarmonicArchipelagoLevel) -> String {
        guard bridge >= 0, bridge < level.bridges.count else { return "Bridge \(bridge + 1)" }
        let shape: ArchipelagoBridge = level.bridges[bridge]
        return "Bridge \(bridge + 1), island \(shape.from + 1) to island \(shape.to + 1)"
    }

    /// The state words of bridge `bridge` at `settings` (clarification 1): "holds" or "unsafe" from
    /// `ArchipelagoMembraneStates(level:settings:).held[bridge]`, then ", misses stone <s + 1>", ", touches storm
    /// <v + 1>" or ", crosses bridge <c + 1>" when the judgement's first reason names this bridge (for a crossing, c
    /// is the other bridge of the pair). Settings that do not fit the level are replaced by its start settings; an
    /// index outside the level gives "".
    ///
    /// Range: any index. Cost: one membrane-state pass and one judgement. Deterministic.
    public static func bridgeState(_ bridge: Int, level: HarmonicArchipelagoLevel,
                                   settings: ArchipelagoSettings) -> String {
        guard bridge >= 0, bridge < level.bridges.count else { return "" }
        let used: ArchipelagoSettings = valid(settings, level: level) ? settings : level.startSettings
        return stateWords(bridge, held: ArchipelagoMembraneStates(level: level, settings: used).held,
                          judgement: HarmonicArchipelagoField.judge(level, settings: used))
    }

    /// The announced reading of bridge `bridge` (spec US3 AC1): ``bridgeLabel(_:level:)``, ": ", then
    /// ``bridgeState(_:level:settings:)``, for example "Bridge 2, island 1 to island 3: unsafe, misses stone 1".
    /// An index outside the level gives "Bridge <b + 1>".
    ///
    /// Range: any index. Cost: one membrane-state pass and one judgement. Deterministic.
    public static func bridgeReading(_ bridge: Int, level: HarmonicArchipelagoLevel,
                                     settings: ArchipelagoSettings) -> String {
        guard bridge >= 0, bridge < level.bridges.count else { return "Bridge \(bridge + 1)" }
        return bridgeLabel(bridge, level: level) + ": " + bridgeState(bridge, level: level, settings: settings)
    }

    /// The fixed text of island `island` (research D7): "Island <i + 1> is fixed: mode m, step <s + 1>" with m its
    /// mode number and s its step at `settings` (the level's start settings when they do not fit); the shared "not
    /// possible" text for an index outside the level.
    ///
    /// Range: any index. Cost: O(islands). Deterministic.
    public static func fixedText(_ island: Int, level: HarmonicArchipelagoLevel,
                                 settings: ArchipelagoSettings) -> String {
        guard island >= 0, island < level.islands.count else { return SceneAnnouncements.notPossible }
        let used: ArchipelagoSettings = valid(settings, level: level) ? settings : level.startSettings
        let mode: Int = level.islands[island].modes[used.modes[island]]
        return "Island \(island + 1) is fixed: mode \(mode), step \(used.steps[island] + 1)"
    }

    /// The announcement of a refusal (research D7), or nil for `staleTick` (a caller timing fault): fixedIsland
    /// ``fixedText(_:level:settings:)`` of `island` at the state's settings (the shared "not possible" text without an
    /// island); budgetExhausted the shared no-moves text; levelEnded ``levelEndedText(_:)`` of the state's status;
    /// nothingToUndo and nothingToRedo the shared texts; unknownControl, amount, indexOutOfRange and stepOutOfRange
    /// the shared "not possible" text.
    ///
    /// Range: every reason. Cost: O(islands). Deterministic.
    public static func refusalText(_ reason: ArchipelagoRejection, island: Int?, level: HarmonicArchipelagoLevel,
                                   state: HarmonicArchipelagoState) -> String? {
        switch reason {
        case .fixedIsland:
            guard let island else { return SceneAnnouncements.notPossible }
            return fixedText(island, level: level, settings: settings(level: level, state: state))
        case .budgetExhausted: return SceneAnnouncements.noMovesLeft
        case .levelEnded: return levelEndedText(state.status)
        case .nothingToUndo: return SceneAnnouncements.nothingToUndo
        case .nothingToRedo: return SceneAnnouncements.nothingToRedo
        case .staleTick: return nil
        case .unknownControl, .amount, .indexOutOfRange, .stepOutOfRange: return SceneAnnouncements.notPossible
        }
    }

    /// The level-ended text: the shared out-of-moves text for any failed status, else the shared solved text
    /// (`SceneAnnouncements.levelEnded(failed:)`).
    ///
    /// Range: any status. Cost: O(1). Deterministic.
    public static func levelEndedText(_ status: ArchipelagoStatus) -> String {
        if case .failed = status { return SceneAnnouncements.levelEnded(failed: true) }
        return SceneAnnouncements.levelEnded(failed: false)
    }

    // MARK: - Helpers

    /// "holds" or "unsafe" for `held[bridge]`, plus the judgement's detail when its reason names `bridge`.
    /// Cost: O(1).
    /// The bridge clause of island `island` (R03-G04-07 clarification 4): "; bridges: " then "<b + 1> <state words>"
    /// for every bridge with `from` or `to` equal to the island, in bridge order, joined by "; "; "" for an island on
    /// no bridge. Cost: O(bridges). Deterministic.
    static func bridgeClause(_ island: Int, level: HarmonicArchipelagoLevel, held: [Bool],
                             judgement: ArchipelagoJudgement) -> String {
        var parts: [String] = []
        for (bridge, shape) in level.bridges.enumerated() where shape.from == island || shape.to == island {
            parts.append("\(bridge + 1) " + stateWords(bridge, held: held, judgement: judgement))
        }
        return parts.isEmpty ? "" : "; bridges: " + parts.joined(separator: "; ")
    }

    static func stateWords(_ bridge: Int, held: [Bool], judgement: ArchipelagoJudgement) -> String {
        let word: String = bridge < held.count && held[bridge] ? "holds" : "unsafe"
        guard let detail = detail(bridge, judgement: judgement) else { return word }
        return word + ", " + detail
    }

    /// The judgement's first reason as words when it names `bridge`: "misses stone <s + 1>", "touches storm <v + 1>"
    /// or "crosses bridge <c + 1>"; nil otherwise (solved, or another bridge). Cost: O(1).
    static func detail(_ bridge: Int, judgement: ArchipelagoJudgement) -> String? {
        switch judgement.reason {
        case .missedStone(let named, let stone)? where named == bridge:
            return "misses stone \(stone + 1)"
        case .touchedVolume(let named, let volume)? where named == bridge:
            return "touches storm \(volume + 1)"
        case .crossing(let first, let second)? where first == bridge:
            return "crosses bridge \(second + 1)"
        case .crossing(let first, let second)? where second == bridge:
            return "crosses bridge \(first + 1)"
        default:
            return nil
        }
    }

    /// True when `settings` holds one mode index and one step per island, each within the island's lists.
    /// Cost: O(islands).
    static func valid(_ settings: ArchipelagoSettings, level: HarmonicArchipelagoLevel) -> Bool {
        guard settings.modes.count == level.islands.count, settings.steps.count == level.islands.count else {
            return false
        }
        for (island, spec) in level.islands.enumerated() {
            let mode: Int = settings.modes[island]
            let step: Int = settings.steps[island]
            if mode < 0 || mode >= spec.modes.count || step < 0 || step >= spec.steps { return false }
        }
        return true
    }

    /// The state's settings when they belong to `level` (fingerprint and in-range values), else the level's start
    /// settings. Cost: O(islands).
    static func settings(level: HarmonicArchipelagoLevel, state: HarmonicArchipelagoState) -> ArchipelagoSettings {
        guard state.levelFingerprint == level.fingerprint, valid(state.settings, level: level) else {
            return level.startSettings
        }
        return state.settings
    }

    /// `settings` with `pending`'s island at the pending place, ((v + k) mod places + places) mod places of its mode
    /// index or step (`SteppedCommit.wrap(_:places:)`); nil when the control is not adjustable or `settings` does not
    /// fit the level. Cost: O(islands).
    static func preview(level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings,
                        pending: ArchipelagoPendingStep) -> ArchipelagoSettings? {
        let control: ArchipelagoControl = pending.control
        guard control.isAdjustable(in: level), valid(settings, level: level) else { return nil }
        let places: Int = control.places(in: level)
        var shifted: ArchipelagoSettings = settings
        switch control.kind {
        case .mode:
            let current: Int = settings.modes[control.island]
            shifted.modes[control.island] = SteppedCommit.wrap(current + pending.steps, places: places)
        case .phase:
            let current: Int = settings.steps[control.island]
            shifted.steps[control.island] = SteppedCommit.wrap(current + pending.steps, places: places)
        }
        return shifted
    }
}

extension HarmonicArchipelagoInteraction {
    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play state and the caller's tick for any action.
    ///
    /// Island and bridge commands need a state of this level (another state changes nothing). The pending commands
    /// (→, ←, ↑, ↓, digits) act on the selected island: without one they do nothing; while the level is solved or
    /// failed they announce the level-ended text; on a fixed control they give the cue `lockIsland` and the fixed
    /// text; a count pending on the island's other control is replaced without a move; a digit above the island's
    /// allowed mode count does nothing and a digit naming the current place clears the pending count. Return with
    /// nothing pending sends nothing. Undo, redo, restart and check clear the pending count first. Bridge selection
    /// announces the bridge's reading.
    ///
    /// Every command first ends a sweep or press in progress (`TwistControlSession.endForCommand()`): its pending
    /// count is discarded and the finger's release sends nothing; a camera drag or pinch goes on. A count set by key
    /// stays until a command applies or clears it, so Return sends it even while a finger rests on another part, and
    /// Return during a sweep sends nothing.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(islands) plus one membrane-state pass and one judgement
    /// for a bridge. Deterministic.
    public mutating func command(_ command: ArchipelagoKeyCommand, state: HarmonicArchipelagoState,
                                 tick: Int) -> ArchipelagoInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: a command ends the sweep; its release sends nothing
        lastState = state
        lastTick = tick
        let usable: Bool = consistent(state)
        switch command {
        case .nextIsland, .previousIsland:
            var current: Int?
            if case .island(let island) = selection { current = island }
            guard usable, let next = SceneSelectionCycle.next(in: level.adjustableIslands, current: current,
                                                              forward: command == .nextIsland) else {
                return output()
            }
            choose(.island(next))
            return output()
        case .nextBridge, .previousBridge:
            var current: Int?
            if case .bridge(let bridge) = selection { current = bridge }
            guard usable, let next = SceneSelectionCycle.next(count: level.bridges.count, current: current,
                                                              forward: command == .nextBridge) else {
                return output()
            }
            choose(.bridge(next))
            return output(feedback: [.announce(HarmonicArchipelagoInputMap.bridgeReading(next, level: level,
                                                                                         settings: state.settings))])
        case .phaseUp, .phaseDown, .modeUp, .modeDown, .modePlace:
            return pendingCommand(command, state: state, usable: usable)
        case .apply:
            guard let step = pending else { return output() }
            pending = nil
            guard usable, let action = commitAction(control: step.control, steps: step.steps,
                                                    settings: state.settings, tick: tick) else { return output() }
            return output(actions: [action])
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
            return output(cameraChanged: gesture.resetView()) // R03-G08-06 lift M2: true when the orbit had moved
        }
    }

    /// The pending commands of ``command(_:state:tick:)``: →, ← (phase), ↑, ↓ and digits (mode) on the selected
    /// island. Cost: O(islands). Deterministic.
    mutating func pendingCommand(_ command: ArchipelagoKeyCommand, state: HarmonicArchipelagoState,
                                 usable: Bool) -> ArchipelagoInteractionOutput {
        guard usable, case .island(let island) = selection, island >= 0, island < level.islands.count else {
            return output()
        }
        if Self.hasEnded(state.status) {
            return output(feedback: [.announce(HarmonicArchipelagoInputMap.levelEndedText(state.status))])
        }
        let kind: ArchipelagoControlKind
        switch command {
        case .phaseUp, .phaseDown: kind = .phase
        default: kind = .mode
        }
        let control: ArchipelagoControl = ArchipelagoControl(island: island, kind: kind)
        let places: Int = control.places(in: level)
        if case .modePlace(let digit) = command, digit < 1 || digit > places { return output() }
        guard places >= 2 else {
            pending = nil
            return output(feedback: [.cue(.lockIsland, island: island),
                                     .announce(HarmonicArchipelagoInputMap.fixedText(island, level: level,
                                                                                     settings: state.settings))])
        }
        let limit: Int = places - 1
        let steps: Int
        switch command {
        case .modePlace(let digit):
            // R03-G06-06 T-R03G0606-037: the shared digit place (the range was checked above, so never nil here).
            guard let placed = SteppedDrag.place(digit: digit, current: state.settings.modes[island],
                                                 places: places) else { return output() }
            steps = placed
        case .phaseUp, .modeUp, .phaseDown, .modeDown:
            let current: Int = pending?.control == control ? (pending?.steps ?? 0) : 0
            let delta: Int = command == .phaseUp || command == .modeUp ? 1 : -1
            steps = SteppedDrag.nudge(current, by: delta, limit: limit)
        default:
            return output()
        }
        pending = steps == 0 ? nil : ArchipelagoPendingStep(control: control, steps: steps)
        return output()
    }

    // MARK: - Accessibility

    /// The control and command an accessibility action on element `id` sends (data-model.md §Accessibility
    /// elements): on an adjustable mode element (id i) increment → `modeUp`, decrement → `modeDown`, activate →
    /// `apply`; on an adjustable phase element (id 400 + i) increment → `phaseUp`, decrement → `phaseDown`, activate
    /// → `apply`; a named action → ``HarmonicArchipelagoInputMap/command(action:)``; the container's reset view →
    /// `resetView`. Nil for increment, decrement or activate on a fixed island, a bridge or an unknown id, and for an
    /// unknown name.
    ///
    /// Range: any action and id. Cost: O(1). Deterministic.
    public func accessibilityCommand(_ action: ControlAction, control id: Int) -> ArchipelagoKeyCommand? {
        switch action {
        case .resetView, .named:
            // R03-G08-06 lift M3: reset view → `.resetView`, a named action → its history command, else nil.
            return HarmonicArchipelagoInputMap.history.command(for: action)
        case .activate, .increment, .decrement:
            guard let control = elementControl(id) else { return nil }
            switch (action, control.kind) {
            case (.increment, .mode): return .modeUp
            case (.decrement, .mode): return .modeDown
            case (.increment, .phase): return .phaseUp
            case (.decrement, .phase): return .phaseDown
            default: return .apply
            }
        }
    }

    /// Performs an accessibility action on element `id` (mode id i, phase id 400 + i, fixed island id i, bridge id
    /// 100 + b): the element's island is selected first when it is not the selection (``select(island:state:)``),
    /// then ``accessibilityCommand(_:control:)`` goes through ``command(_:state:tick:)``; activating an element
    /// applies only a count pending on that element's own control; activating a fixed island selects it and announces
    /// ``HarmonicArchipelagoInputMap/fixedText(_:level:settings:)``; activating a bridge selects it and announces its
    /// reading.
    ///
    /// The action first ends a sweep or press in progress, as every command does.
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: HarmonicArchipelagoState,
                                       tick: Int) -> ArchipelagoInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: before anything is selected; again in `command`: no effect
        lastState = state
        let bridgeBase: Int = HarmonicArchipelagoPicking.bridgeBase
        if action == .activate, consistent(state) {
            if id >= bridgeBase, id - bridgeBase < level.bridges.count {
                choose(.bridge(id - bridgeBase))
                return output(feedback: [.announce(HarmonicArchipelagoInputMap.bridgeReading(
                    id - bridgeBase, level: level, settings: state.settings))])
            }
            if id >= 0, id < level.islands.count, !level.islands[id].isAdjustable {
                choose(.island(id))
                return output(feedback: [.announce(HarmonicArchipelagoInputMap.fixedText(
                    id, level: level, settings: state.settings))])
            }
        }
        guard let next = accessibilityCommand(action, control: id) else { return output() }
        if let control = elementControl(id), next != .resetView {
            if selection != .island(control.island) { _ = select(island: control.island, state: state) }
            if next == .apply, pending?.control != control { return output() }
        }
        return command(next, state: state, tick: tick)
    }

    /// The adjustable control of element `id`: the mode of island i for id i, the phase of island i for id 400 + i;
    /// nil for a fixed control, a bridge or an unknown id. Cost: O(1).
    func elementControl(_ id: Int) -> ArchipelagoControl? {
        let phaseBase: Int = HarmonicArchipelagoPicking.phaseElementBase
        let control: ArchipelagoControl
        if id >= 0, id < level.islands.count {
            control = ArchipelagoControl(island: id, kind: .mode)
        } else if id >= phaseBase, id - phaseBase < level.islands.count {
            control = ArchipelagoControl(island: id - phaseBase, kind: .phase)
        } else {
            return nil
        }
        return control.isAdjustable(in: level) ? control : nil
    }

    // MARK: - Refusals

    /// The feedback for an action the rules refused (research D7): the refusal's cue (as `HarmonicArchipelagoPlay`
    /// gives it; `none` for staleTick) with the action's island (nil for undo, redo, restart, commit and an island
    /// outside the level), then the announcement when the reason has one
    /// (``HarmonicArchipelagoInputMap/refusalText(_:island:level:state:)`` with `state`). Nothing is retried and
    /// nothing changes: the selection and the pending count stay.
    ///
    /// Range: any refusal, action and state. Cost: O(islands). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: HarmonicArchipelagoAction,
                         state: HarmonicArchipelagoState) -> [ArchipelagoFeedback] {
        var island: Int? = nil
        switch action {
        case .tuneMode(let index, _, _), .tunePhase(let index, _, _), .setMode(let index, _, _),
             .setPhase(let index, _, _):
            island = index >= 0 && index < level.islands.count ? index : nil
        case .undo, .redo, .restart, .commit:
            island = nil
        }
        var feedback: [ArchipelagoFeedback] = [.cue(rejection.cue, island: island)]
        if let text = HarmonicArchipelagoInputMap.refusalText(rejection.reason, island: island, level: level,
                                                             state: state) {
            feedback.append(.announce(text))
        }
        return feedback
    }
}
