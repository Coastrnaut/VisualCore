// PrismSymphonyInputMap — feature R03-G03-06 T-R03G0306-011, T-R03G0306-016, T-R03G0306-018 (agent C)
// (FR-R03G0306-004, 007 … 010; SC-R03G0306-004, 005; clarifications 1, 8; research D6, D7; data-model.md
// §PrismKeyCommand, §Accessibility elements, §PrismFeedback; contract
// specs/r03-g03-06-touch-and-spatial-interaction/contracts/interaction.md). The non-touch paths of the controller and
// its fixed English text table:
//   - `PrismKeyCommand`, the closed set of keyboard and accessibility commands, and its key table as plain data
//     (`SceneKeyBinding` rows; the iOS input view maps them to `UIKeyCommand`s): Tab / ⇧Tab next or previous
//     adjustable prism, R / ⇧R next or previous ring, → / ← pending ±1, digits 1 … 9 place d, Return apply, Escape
//     clear, ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset view (14 command kinds, 22 rows);
//   - the command handling: every path ends in the same commit mapping as a twist (clarification 1), so a keyboard
//     or VoiceOver intent costs the moves of the same touch intent; place d sets the pending count to (d − 1) − i
//     (nothing for d − 1 = i, nothing for d above the prism's allowed count n);
//   - `controls(level:state:pending:)`: one adjustable control per adjustable prism, one static control per fixed
//     prism and per ring, ids equal to the pickable ids (prism p → p, ring j → 100 + j);
//   - `rejected(_:action:state:)` and the refusal table of research D7 on the shared `SceneAnnouncements`
//     (`staleTick`: cue `none`, no text).
// Spoken numbers are 1-based: prism p is "Prism <p + 1>", ring j is "Ring <j + 1>", place i is "place <i + 1> of n".
// R03-G06-06 T-R03G0606-037 (agent P2): the four action names, their lookup and the five history key rows come from the
// shared `SceneHistoryCommand` through ``PrismSymphonyInputMap/history`` (same names, keys and order); →, ← and the
// digits use `SteppedDrag.nudge` and `SteppedDrag.place`.
// R03-G07-06 T-R03G0706-009 (research D8, lift L3): the minus sign and the signed pending count are the shared
// `SceneAnnouncements.minusSign` and `SceneAnnouncements.signed(_:)` (byte-equal); the local copies are gone.
// R03-G08-06 T-R03G0806-007 (research D8, lifts M2, M3): reset view takes "had the orbit moved" from the shared
// `TwistControlGesture.resetView()`, and the accessibility reset-view and named arms are
// `SceneHistoryCommandMap.command(for:)` over ``PrismSymphonyInputMap/history`` (same commands).
// Pure and deterministic: no clock, no randomness, no UIKit.
import PrismSymphonyCore
import VisualCoreMath
import VisualCoreScenes

/// The keyboard and accessibility commands of Prism Symphony (research D6, data-model.md §PrismKeyCommand).
///
/// Range: fourteen kinds; `place(d)` carries a digit 1 … 9 from the table (any value is accepted and refused with no
/// effect when it names no place). Cost: O(1). Deterministic.
public enum PrismKeyCommand: Sendable, Equatable, Hashable {
    /// Select the next adjustable prism in level order (Tab), wrapping; from no prism selected, the first.
    case nextPrism
    /// Select the previous adjustable prism (Shift-Tab), wrapping; from no prism selected, the last.
    case previousPrism
    /// Select and read the next chord ring (R), wrapping; from no ring selected, the first.
    case nextRing
    /// Select and read the previous chord ring (Shift-R), wrapping; from no ring selected, the last.
    case previousRing
    /// Pending count of the selected prism + 1, clamped to n − 1 (→, accessibility increment).
    case pendingUp
    /// Pending count of the selected prism − 1, clamped to −(n − 1) (←, accessibility decrement).
    case pendingDown
    /// The pending count that brings the selected prism to place d (digit d, 1-based): (d − 1) − i.
    case place(Int)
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

/// The key table, the accessibility controls and the fixed texts of Prism Symphony (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform.
public enum PrismSymphonyInputMap {
    /// The named action of an adjustable prism's control that sends undo: "Undo".
    public static let undoAction: String = SceneHistoryCommand.undoAction
    /// The named action of an adjustable prism's control that sends redo: "Redo".
    public static let redoAction: String = SceneHistoryCommand.redoAction
    /// The named action of an adjustable prism's control that sends restart: "Restart".
    public static let restartAction: String = SceneHistoryCommand.restartAction
    /// The named action of an adjustable prism's control that sends commit: "Check".
    public static let checkAction: String = SceneHistoryCommand.checkAction

    /// The key table (data-model.md §PrismKeyCommand), 22 rows: Tab, ⇧Tab, R, ⇧R, →, ←, 1 … 9, Return, Escape, ⌘Z,
    /// ⇧⌘Z, ⌘R, Space, 0. Inputs are "\t", "r", `SceneKeyInput.rightArrow`, `SceneKeyInput.leftArrow`, "1" … "9",
    /// "\r", `SceneKeyInput.escape`, "z", " " and "0".
    ///
    /// Range: 22 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<PrismKeyCommand>] = {
        var rows: [SceneKeyBinding<PrismKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextPrism),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousPrism),
            SceneKeyBinding(input: "r", modifiers: [], command: .nextRing),
            SceneKeyBinding(input: "r", modifiers: [.shift], command: .previousRing),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .pendingUp),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .pendingDown),
        ]
        for digit in 1...9 {
            rows.append(SceneKeyBinding(input: String(digit), modifiers: [], command: .place(digit)))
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
    static let history: SceneHistoryCommandMap<PrismKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)`).
    ///
    /// Range: any input. Cost: O(table rows) = O(22). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> PrismKeyCommand? {
        SceneKeyBinding<PrismKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    /// The command of a control's named action ("Undo", "Redo", "Restart", "Check"), or nil for any other name.
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public static func command(action name: String) -> PrismKeyCommand? {
        history.command(action: name) // R03-G06-06 T-R03G0606-037: `SceneHistoryCommand.named`
    }

    // MARK: - Accessibility controls

    /// The accessibility controls (FR-R03G0306-008): every prism in level order, then every ring in junction order.
    ///   - adjustable prism p: id p, label "Prism <p + 1>", value "transfer +δ, place <i + 1> of n" plus ", pending
    ///     +k, transfer +δ′" (−k with U+2212) while `pending` names it, kind `.adjustable`, actions "Undo", "Redo",
    ///     "Restart", "Check";
    ///   - fixed prism p: id p, label "Prism <p + 1>, fixed", value "transfer +δ", kind `.staticElement`, no
    ///     action (activating it announces its fixed text);
    ///   - ring j: id 100 + j, label ``ringLabel(_:level:)``, value "sounding" or "silent" plus ", at pending setting
    ///     sounding|silent" while a count is pending, kind `.staticElement`, no action (activating it reads
    ///     it).
    /// A state of another level gives the values of the level's start settings.
    /// R03-G03-07 (T-R03G0307-017; FR-R03G0307-009; clarification 4; analyze A1): after the current-state words and
    /// before any pending clause, a prism adds ", voice X to <HueStep.name>" for each voice through it in voice order
    /// (the hue that voice carries after this prism), and a ring adds ", hues a (glyph), b (glyph), c (glyph)" (the
    /// three arriving hues in voice order A, B, C), all for the current settings (``hueClause(prism:level:judgement:)``,
    /// ``hueClause(ring:level:judgement:)``).
    ///
    /// Range: prisms + rings controls (≤ 30). Cost: O(prisms) plus two judgements. Deterministic.
    public static func controls(level: PrismSymphonyLevel, state: PrismSymphonyState,
                                pending: PrismPendingStep?) -> [ObjectControl] {
        let shown: PrismSettings = settings(level: level, state: state)
        var preview: PrismSettings? = nil
        if let pending, let index = place(level: level, settings: shown, prism: pending.prism,
                                          steps: pending.steps) {
            var shifted: PrismSettings = shown
            shifted.indices[pending.prism] = index
            preview = shifted
        }
        let transfers: [Int] = PrismSymphonyField.transfers(level, shown)
        let judged: PrismJudgement = PrismSymphonyField.judge(level, shown)
        let shared: [String] = SceneHistoryCommand.actionNames // R03-G06-06 T-R03G0606-037
        var list: [ObjectControl] = []
        for (prism, spec) in level.prisms.enumerated() {
            let control: ObjectControl?
            if spec.isAdjustable {
                var value: String = "transfer +\(transfers[prism]), place \(shown.indices[prism] + 1) of "
                    + "\(spec.allowed.count)" + hueClause(prism: prism, level: level, judgement: judged)
                if let pending, pending.prism == prism, let preview {
                    value += ", pending " + SceneAnnouncements.signed(pending.steps)
                        + ", transfer +\(spec.allowed[preview.indices[prism]])"
                }
                control = try? ObjectControl(id: prism, label: prismLabel(prism, level: level), value: value,
                                             kind: .adjustable, actions: shared)
            } else {
                control = try? ObjectControl(id: prism, label: prismLabel(prism, level: level),
                                             value: "transfer +\(transfers[prism])"
                                                + hueClause(prism: prism, level: level, judgement: judged),
                                             kind: .staticElement)
            }
            if let control { list.append(control) }
        }
        let previewJudged: PrismJudgement? = preview.map { (settings: PrismSettings) -> PrismJudgement in
            PrismSymphonyField.judge(level, settings)
        }
        for ring in level.junctions.indices {
            var value: String = soundWord(judged, ring) + hueClause(ring: ring, level: level, judgement: judged)
            if let previewJudged { value += ", at pending setting " + soundWord(previewJudged, ring) }
            if let control = try? ObjectControl(id: PrismSymphonyPicking.ringBase + ring,
                                                label: ringLabel(ring, level: level), value: value,
                                                kind: .staticElement) {
                list.append(control)
            }
        }
        return list
    }

    // MARK: - Texts

    /// The spoken label of prism `prism`: "Prism <prism + 1>", plus ", fixed" for a fixed prism.
    ///
    /// Range: any index (outside the level: no "fixed"). Cost: O(1). Deterministic.
    public static func prismLabel(_ prism: Int, level: PrismSymphonyLevel) -> String {
        let fixed: Bool = prism >= 0 && prism < level.prisms.count && !level.prisms[prism].isAdjustable
        return "Prism \(prism + 1)" + (fixed ? ", fixed" : "")
    }

    /// The spoken label of ring `junction`: "Ring <junction + 1>, <kind>" plus " on <HueStep.name>" for a fixed root
    /// (clarification 8; the kind is `ChordKind`'s case name). An index outside the level gives "Ring <junction + 1>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func ringLabel(_ junction: Int, level: PrismSymphonyLevel) -> String {
        let name: String = "Ring \(junction + 1)"
        guard let chord = chordText(junction, level: level) else { return name }
        return name + ", " + chord
    }

    /// The announced reading of ring `junction` (spec US2 AC1, clarification 8): "Ring <junction + 1>: wants <kind>"
    /// plus " on <HueStep.name>" for a fixed root, then ", sounding" or ", silent" from `PrismSymphonyField.judge` at
    /// the state's settings (the level's start settings for a state of another level). An index outside the level
    /// gives "Ring <junction + 1>".
    ///
    /// Range: any index and state. Cost: one judgement. Deterministic.
    public static func ringReading(_ junction: Int, level: PrismSymphonyLevel, state: PrismSymphonyState) -> String {
        ringReading(junction, level: level, settings: settings(level: level, state: state))
    }

    /// ``ringReading(_:level:state:)`` at explicit `settings` (which must hold one in-range index per prism).
    /// Cost: one judgement. Deterministic.
    static func ringReading(_ junction: Int, level: PrismSymphonyLevel, settings: PrismSettings) -> String {
        let name: String = "Ring \(junction + 1)"
        guard let chord = chordText(junction, level: level) else { return name }
        return name + ": wants " + chord + ", " + soundWord(PrismSymphonyField.judge(level, settings), junction)
    }

    /// The text of a fixed prism (US5 AC2): "Prism <prism + 1> is fixed: transfer +δ" with δ its one transfer; the
    /// shared "not possible" text for an index outside the level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func fixedText(_ prism: Int, level: PrismSymphonyLevel) -> String {
        guard prism >= 0, prism < level.prisms.count, let delta = level.prisms[prism].allowed.first else {
            return SceneAnnouncements.notPossible
        }
        return "Prism \(prism + 1) is fixed: transfer +\(delta)"
    }

    /// The announcement of a refusal (research D7), or nil for `staleTick` (a caller timing fault): fixedPrism
    /// ``fixedText(_:level:)`` of `prism`; budgetExhausted the shared no-moves text; levelEnded ``levelEndedText(_:)``
    /// of `status`; nothingToUndo and nothingToRedo the shared texts; unknownControl, indexOutOfRange and
    /// invalidAmount the shared "not possible" text.
    ///
    /// Range: every reason. Cost: O(1). Deterministic.
    public static func refusalText(_ reason: RejectReason, prism: Int?, level: PrismSymphonyLevel,
                                   status: PrismStatus) -> String? {
        switch reason {
        case .fixedPrism: prism.map { (index: Int) -> String in fixedText(index, level: level) }
            ?? SceneAnnouncements.notPossible
        case .budgetExhausted: SceneAnnouncements.noMovesLeft
        case .levelEnded: levelEndedText(status)
        case .nothingToUndo: SceneAnnouncements.nothingToUndo
        case .nothingToRedo: SceneAnnouncements.nothingToRedo
        case .staleTick: nil
        case .unknownControl, .indexOutOfRange, .invalidAmount: SceneAnnouncements.notPossible
        }
    }

    /// The level-ended text: the shared out-of-moves text for any failed status, else the shared solved text.
    ///
    /// Range: any status. Cost: O(1). Deterministic.
    public static func levelEndedText(_ status: PrismStatus) -> String {
        // R03-G06-06 T-011 (lift L4): the shared level-ended text.
        if case .failed = status { return SceneAnnouncements.levelEnded(failed: true) }
        return SceneAnnouncements.levelEnded(failed: false)
    }

    /// The cue of a refusal reason, as `PrismSymphonyPlay` gives it: shakePrism (unknown control, index out of range,
    /// invalid amount), lockPrism (fixed prism), flashBudget (budget exhausted), none otherwise.
    ///
    /// Range: every reason. Cost: O(1). Deterministic.
    public static func cue(_ reason: RejectReason) -> RejectCue {
        switch reason {
        case .unknownControl, .indexOutOfRange, .invalidAmount: .shakePrism
        case .fixedPrism: .lockPrism
        case .budgetExhausted: .flashBudget
        case .levelEnded, .staleTick, .nothingToUndo, .nothingToRedo: .none
        }
    }

    // MARK: - Helpers

    /// "<kind>" plus " on <HueStep.name>" for a fixed root, or nil for an index outside the level. Cost: O(1).
    static func chordText(_ junction: Int, level: PrismSymphonyLevel) -> String? {
        guard junction >= 0, junction < level.junctions.count else { return nil }
        let spec: ChordJunction = level.junctions[junction]
        var text: String = spec.kind.rawValue
        if let root = spec.root { text += " on " + HueStep(wrapping: root).name }
        return text
    }

    /// "sounding" when junction `junction` of `judgement` sounds, else "silent". Cost: O(1).
    static func soundWord(_ judgement: PrismJudgement, _ junction: Int) -> String {
        junction >= 0 && junction < judgement.junctionRoots.count && !judgement.junctionRoots[junction].isEmpty
            ? "sounding" : "silent"
    }

    /// The hue clause of prism `prism` (R03-G03-07): ", voice X to <HueStep.name>" for each voice whose path passes
    /// it, in voice order A, B, C, the hue after this prism in `judgement`; "" for a prism no voice passes.
    ///
    /// Range: any index (outside the level: ""). Cost: O(path lengths). Deterministic.
    static func hueClause(prism: Int, level: PrismSymphonyLevel, judgement: PrismJudgement) -> String {
        var text: String = ""
        for (voice, spec) in level.voices.enumerated() {
            guard let index = spec.path.firstIndex(of: prism), voice < judgement.hues.count,
                  index + 1 < judgement.hues[voice].count else { continue }
            text += ", voice \(voiceName(voice)) to " + judgement.hues[voice][index + 1].name
        }
        return text
    }

    /// The hue clause of ring `ring` (R03-G03-07): ", hues a (glyph), b (glyph), c (glyph)", the hues arriving at the
    /// junction in voice order A, B, C in `judgement`; "" for an index outside the level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    static func hueClause(ring: Int, level: PrismSymphonyLevel, judgement: PrismJudgement) -> String {
        guard ring >= 0, ring < level.junctions.count else { return "" }
        var parts: [String] = []
        for (voice, k) in level.junctions[ring].at.enumerated() {
            guard voice < judgement.hues.count, k >= 0, k < judgement.hues[voice].count else { return "" }
            let hue: HueStep = judgement.hues[voice][k]
            parts.append("\(hue.rawValue) (\(hue.glyph.text))")
        }
        return ", hues " + parts.joined(separator: ", ")
    }

    /// The spoken voice name of voice index `voice`: "A", "B", "C" (any other index: its number + 1). Cost: O(1).
    static func voiceName(_ voice: Int) -> String {
        switch voice {
        case 0: "A"
        case 1: "B"
        case 2: "C"
        default: "\(voice + 1)"
        }
    }

    /// The state's settings when they belong to `level` (fingerprint and one in-range index per prism), else the
    /// level's start settings. Cost: O(prisms).
    static func settings(level: PrismSymphonyLevel, state: PrismSymphonyState) -> PrismSettings {
        let indices: [Int] = state.settings.indices
        guard state.levelFingerprint == level.fingerprint, indices.count == level.prisms.count else {
            return level.startSettings
        }
        for (prism, index) in indices.enumerated() where index < 0 || index >= level.prisms[prism].allowed.count {
            return level.startSettings
        }
        return state.settings
    }

    /// The index `steps` places from `prism`'s index in `settings` (wrapped), or nil when out of range.
    /// Every prism of a level has 1 … 11 allowed transfers (the level's checked init), so the count is never 0.
    /// Cost: O(1).
    static func place(level: PrismSymphonyLevel, settings: PrismSettings, prism: Int, steps: Int) -> Int? {
        guard prism >= 0, prism < level.prisms.count, prism < settings.indices.count else { return nil }
        let count: Int = level.prisms[prism].allowed.count
        return SteppedCommit.wrap(settings.indices[prism] + steps, places: count) // R03-G06-06 T-011 (lift L2)
    }
}

extension PrismSymphonyInteraction {
    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play state and the caller's tick for any action.
    ///
    /// Prism and ring commands need a state of this level (another state changes nothing). While the level is solved
    /// or failed, →, ← and the digits announce the level-ended text instead of starting a pending count; undo, redo,
    /// restart and check still pass (the rules judge them). →, ← and digits without a selected adjustable prism do
    /// nothing; a digit above the prism's allowed count does nothing; a digit naming the current place clears the
    /// pending count. Return with nothing pending sends nothing. Undo, redo, restart and check clear the pending count
    /// first. Ring selection announces the ring's reading.
    ///
    /// Every command first ends a sweep or press in progress (`TwistControlSession.endForCommand()`): its pending
    /// count is discarded and the finger's release sends nothing; a camera drag or pinch goes on. A count set by key
    /// stays until a command applies or clears it, so Return sends it even while a finger rests on another part, and
    /// Return during a sweep sends nothing.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(prisms) plus one judgement for a ring. Deterministic.
    public mutating func command(_ command: PrismKeyCommand, state: PrismSymphonyState,
                                 tick: Int) -> PrismInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: a command ends the sweep; its release sends nothing
        lastState = state
        lastTick = tick
        let usable: Bool = consistent(state)
        switch command {
        case .nextPrism, .previousPrism:
            // R03-G06-06 T-011 (lift L3): the shared list cycle over the adjustable prisms.
            var current: Int? = nil
            if case .prism(let prism) = selection { current = prism }
            guard usable, let next = SceneSelectionCycle.next(in: level.adjustablePrisms, current: current,
                                                              forward: command == .nextPrism) else { return output() }
            choose(.prism(next))
            return output()
        case .nextRing, .previousRing:
            // R03-G06-06 T-011 (lift L3): the shared range cycle over the junctions.
            var current: Int? = nil
            if case .ring(let ring) = selection { current = ring }
            guard usable, let next = SceneSelectionCycle.next(count: level.junctions.count, current: current,
                                                              forward: command == .nextRing) else { return output() }
            choose(.ring(next))
            return output(feedback: [.announce(PrismSymphonyInputMap.ringReading(next, level: level,
                                                                                 settings: state.settings))])
        case .pendingUp, .pendingDown, .place:
            guard usable, case .prism(let prism) = selection, isAdjustable(prism) else { return output() }
            if Self.hasEnded(state.status) {
                return output(feedback: [.announce(PrismSymphonyInputMap.levelEndedText(state.status))])
            }
            let count: Int = level.prisms[prism].allowed.count
            let limit: Int = count - 1
            let steps: Int
            switch command {
            case .place(let digit):
                // R03-G06-06 T-R03G0606-037: the shared digit place, nil outside 1 … count.
                guard let placed = SteppedDrag.place(digit: digit, current: state.settings.indices[prism],
                                                     places: count) else { return output() }
                steps = placed
            default:
                let current: Int = pending?.prism == prism ? (pending?.steps ?? 0) : 0
                steps = SteppedDrag.nudge(current, by: command == .pendingUp ? 1 : -1, limit: limit)
            }
            pending = steps == 0 ? nil : PrismPendingStep(prism: prism, steps: steps)
            return output()
        case .apply:
            guard let step = pending else { return output() }
            pending = nil
            guard usable, let action = commitAction(prism: step.prism, steps: step.steps, settings: state.settings,
                                                    tick: tick) else { return output() }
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
            let moved: Bool = gesture.resetView() // R03-G08-06 lift M2: whether the orbit had moved
            return output(cameraChanged: moved)
        }
    }

    // MARK: - Accessibility

    /// The command an accessibility action on control `id` sends (data-model.md §Accessibility elements): on an
    /// adjustable prism increment → `pendingUp`, decrement → `pendingDown`, activate → `apply`; a named action →
    /// ``PrismSymphonyInputMap/command(action:)``; the container's reset view → `resetView`. Nil for increment,
    /// decrement or activate on a fixed prism, a ring or an unknown id, and for an unknown name.
    ///
    /// Range: any action and id. Cost: O(1). Deterministic.
    public func accessibilityCommand(_ action: ControlAction, control id: Int) -> PrismKeyCommand? {
        switch action {
        case .resetView, .named: return PrismSymphonyInputMap.history.command(for: action) // R03-G08-06 lift M3
        case .activate: return isAdjustable(id) ? .apply : nil
        case .increment: return isAdjustable(id) ? .pendingUp : nil
        case .decrement: return isAdjustable(id) ? .pendingDown : nil
        }
    }

    /// Performs an accessibility action on control `id` (a prism id p or a ring id 100 + j): an adjustable prism is
    /// selected first when it is not the selection (``select(prism:state:)``), then
    /// ``accessibilityCommand(_:control:)`` goes through ``command(_:state:tick:)``; activating a fixed prism
    /// announces ``PrismSymphonyInputMap/fixedText(_:level:)``; activating a ring selects it and announces its reading.
    ///
    /// The action first ends a sweep or press in progress, as every command does.
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: PrismSymphonyState,
                                       tick: Int) -> PrismInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: before anything is selected; again in `command`: no effect
        lastState = state
        let ringBase: Int = PrismSymphonyPicking.ringBase
        if action == .activate, consistent(state) {
            if id >= ringBase, id - ringBase < level.junctions.count {
                choose(.ring(id - ringBase))
                return output(feedback: [.announce(PrismSymphonyInputMap.ringReading(
                    id - ringBase, level: level, settings: state.settings))])
            }
            if id >= 0, id < level.prisms.count, !isAdjustable(id) {
                return output(feedback: [.announce(PrismSymphonyInputMap.fixedText(id, level: level))])
            }
        }
        guard let next = accessibilityCommand(action, control: id) else { return output() }
        if isAdjustable(id), selection != .prism(id), next != .resetView { _ = select(prism: id, state: state) }
        return command(next, state: state, tick: tick)
    }

    // MARK: - Refusals

    /// The feedback for an action the rules refused (research D7): the reason's cue
    /// (``PrismSymphonyInputMap/cue(_:)``; `none` for staleTick) with the action's prism (nil for undo, redo, restart,
    /// commit and a prism outside the level), then the announcement when the reason has one
    /// (``PrismSymphonyInputMap/refusalText(_:prism:level:status:)`` with `state`'s status). Nothing is retried and
    /// nothing changes: the selection and the pending count stay.
    ///
    /// Range: any reason, action and state. Cost: O(1). Deterministic.
    public func rejected(_ reason: RejectReason, action: PrismSymphonyAction,
                         state: PrismSymphonyState) -> [PrismFeedback] {
        var prism: Int? = nil
        switch action {
        case .turn(let index, _, _), .set(let index, _, _):
            prism = index >= 0 && index < level.prisms.count ? index : nil
        case .undo, .redo, .restart, .commit:
            prism = nil
        }
        var feedback: [PrismFeedback] = [.cue(PrismSymphonyInputMap.cue(reason), prism: prism)]
        if let text = PrismSymphonyInputMap.refusalText(reason, prism: prism, level: level, status: state.status) {
            feedback.append(.announce(text))
        }
        return feedback
    }
}
