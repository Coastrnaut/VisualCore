// TimeLockLabyrinthInputMap — feature R03-G20-06 T-R03G2006-006, 011, 025, 028, 033 (FR-R03G2006-003, 004, 006, 008 …
// 011; SC-R03G2006-003, 005; spec §Input schema, §Replay, invalid actions, UI and limits; data-model.md §Settings;
// contract specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §TimeLockLabyrinthScene). The
// settings, the key table, the accessibility controls, the content of the slot strip and the fixed English texts of the
// controller:
//   - `LabyrinthInputSettings`: the shared `TwistInputSettings` and this game's contrast gain, rest and gap; a refusal
//     is the shared `TwistInputError` under the reason code "r3-g20.input";
//   - `LabyrinthKeyCommand`, the closed set of non-touch inputs, and its key table of 15 rows: Tab and ⇧Tab the gates,
//     ↑ and ↓ the slots, Return open or close, → and ← one tick, ⇧→ and ⇧← the last and first tick, Escape clear, then
//     ⌘Z, ⇧⌘Z, ⌘R, Space and 0 of the shared `SceneHistoryCommandMap`;
//   - `controls`: one adjustable element per gate (id k) and one for time (id 16). "Reset view" is the scene
//     container's action, no element;
//   - `strip`: the slots of the selected gate. "Next" marks the slot that acts next, t mod L; the slot that led to tick
//     t is (t − 1) mod L (spec §Counterexamples 2);
//   - the readings. Places, open slots and contacts are cut from `TimeLockLabyrinthRun.describe`, so they cannot
//     disagree with it; the gates of a tick and the judgement come from `TimeLockLabyrinthRun.readout`. Gates and
//     sentinels are named by number, never "g0" or "s0" and never by a colour;
//   - the texts of refusals and checks, from `SceneAnnouncements` wherever a shared text fits. The rules refuse undo
//     and restart after the end, so the solved text is `SceneAnnouncements.finished`.
// Pure and deterministic: no clock, no random source, no UIKit.
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes

/// The tag of this game's input settings; its reason code is "r3-g20.input".
///
/// Range: no cases, never made. Cost: none. Deterministic.
public enum LabyrinthInputGame: TwistInputGame {
    /// "r3-g20.input". Range: fixed. Cost: O(1). Deterministic.
    public static var inputReasonCode: String { "r3-g20.input" }
}

/// A refused input setting: `setting(name:value:)`, the shared error of the twist settings.
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public typealias LabyrinthInputError = TwistInputError<LabyrinthInputGame>

/// The checked settings of the input.
///
/// Range: step travel 8 … 64 points, touch radius 22 … 44 points, highlight gain 0 … 1, contrast gain from the
/// highlight gain to 1, turn rest 6 … 60 frames, cut gap 10 … 60 frames; every value finite. Cost: O(1). Deterministic.
public struct LabyrinthInputSettings: Sendable, Equatable {
    /// The range of `turnRest` in frames: 6 … 60, the floor of the shared pacer.
    static let turnRestRange: ClosedRange<Double> = 6...60
    /// The range of `cutGap` in frames: 10 … 60, the floor of the shared pacer.
    static let cutGapRange: ClosedRange<Double> = 10...60

    /// 24, 22, 0.16, 0.8, 16, 16. Range: fixed. Cost: O(1). Deterministic.
    public static let standard: LabyrinthInputSettings = {
        do {
            return try LabyrinthInputSettings(stepTravel: 24, touchRadius: 22, highlightGain: 0.16, contrastGain: 0.8,
                                              turnRest: 16, cutGap: 16)
        } catch {
            preconditionFailure("the standard input settings are in range")
        }
    }()

    /// Step travel, touch radius and highlight gain, checked by `TwistInputSettings`. Range: see there. Cost: O(1).
    /// Deterministic.
    public let twist: TwistInputSettings<LabyrinthInputGame>
    /// The highlight gain under Increase Contrast. Range: `twist.highlightGain` … 1. Cost: O(1). Deterministic.
    public let contrastGain: Double
    /// Frames of rest before an opposite step and before a step after a cut (`turnRest`, 6 … 60), and frames between
    /// two cuts (`cutGap`, 10 … 60). Cost: O(1). Deterministic.
    public let turnRest: Int, cutGap: Int

    /// The gain of the selection: `contrastGain` under Increase Contrast, else the highlight gain.
    ///
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public func gain(increaseContrast: Bool) -> Double {
        increaseContrast ? contrastGain : twist.highlightGain
    }

    /// Checked settings; the first bad value in the order of the parameters is named, an integer as a double.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: `LabyrinthInputError.setting(name:value:)` for the first value not finite or outside its range.
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double, contrastGain: Double, turnRest: Int,
                cutGap: Int) throws(LabyrinthInputError) {
        let twist: TwistInputSettings<LabyrinthInputGame> = try TwistInputSettings<LabyrinthInputGame>(
            stepTravel: stepTravel, touchRadius: touchRadius, highlightGain: highlightGain)
        let refused: (name: String, value: Double)? = SceneInputRanges.firstRefusal([
            (name: "contrastGain", value: contrastGain, range: highlightGain...1),
            (name: "turnRest", value: Double(turnRest), range: Self.turnRestRange),
            (name: "cutGap", value: Double(cutGap), range: Self.cutGapRange),
        ])
        if let refused { throw .setting(name: refused.name, value: refused.value) }
        self.twist = twist
        self.contrastGain = contrastGain
        self.turnRest = turnRest
        self.cutGap = cutGap
    }
}

/// The closed set of commands of keys, strip and accessibility.
///
/// Range: fourteen kinds; any `Int` is safe. Cost: O(1). Deterministic.
public enum LabyrinthKeyCommand: Sendable, Equatable {
    /// The next or previous gate, wrapping, locked ones included.
    case nextGate, previousGate
    /// Moves the chosen slot of the selected gate, wrapping.
    case moveSlot(Int)
    /// Opens or closes the chosen slot.
    case toggleChosen
    /// Chooses this slot of the selected gate and opens or closes it (a press on the strip).
    case toggleSlot(Int)
    /// Moves the wanted tick, clamped to 0 … H.
    case moveTick(Int)
    /// The first or last tick.
    case firstTick, lastTick
    /// Clears the selection.
    case clearSelection
    /// The shared history commands.
    case undo, redo, restart, check, resetView
}

/// One button of the strip, before it becomes a view.
///
/// Range: a slot 0 … L − 1 of the level. Cost: O(1). Deterministic.
public struct LabyrinthStripSlot: Sendable, Equatable {
    /// The slot index, also the number shown. Range: 0 … L − 1. Cost: O(1). Deterministic.
    public let slot: Int
    /// Whether the gate is open in this slot, whether the slot acts next (t mod L at a wanted tick t < H), and whether
    /// it is the chosen one. Range: Bool. Cost: O(1). Deterministic.
    public let isOpen: Bool, isNext: Bool, isChosen: Bool
}

/// The strip of the selected gate and the two tick buttons.
///
/// Range: one button per slot of the loop, or none with nothing selected. Cost: O(1). Deterministic.
public struct LabyrinthStrip: Sendable, Equatable {
    /// "Gate k", with ", locked" for a locked one; nil with nothing selected. Cost: O(1). Deterministic.
    public let title: String?
    /// The slots 0 … L − 1 of the selected gate in order; empty with nothing selected. Range: 0 or 2 … 8 entries. Cost:
    /// O(1). Deterministic.
    public let slots: [LabyrinthStripSlot]
    /// Whether an earlier and a later tick exist. Range: Bool. Cost: O(1). Deterministic.
    public let hasEarlier: Bool, hasLater: Bool
}

/// The key table, the accessibility controls, the strip's content and every text: one fixed English table. Pure.
///
/// Range: see each member. Cost: at most two readouts per text. Deterministic: equal inputs give equal results on every
/// platform.
public enum TimeLockLabyrinthInputMap {
    /// "Select a gate first" and "No schedule leads out of this labyrinth". Range: fixed. Cost: O(1). Deterministic.
    public static let selectGateFirst: String = "Select a gate first",
                      impossibleText: String = "No schedule leads out of this labyrinth"
    /// The element id of time, 16: more than any gate index. Range: fixed. Cost: O(1). Deterministic.
    static let timeElementID: Int = 16
    /// The label of the time element: "Time". Range: fixed. Cost: O(1). Deterministic.
    static let timeLabel: String = "Time"
    /// After an accepted undo with nothing selected: "Undone". Range: fixed. Cost: O(1). Deterministic.
    static let undoneText: String = "Undone"
    /// After an accepted redo with nothing selected: "Redone". Range: fixed. Cost: O(1). Deterministic.
    static let redoneText: String = "Redone"
    /// After an accepted restart with nothing selected: "Restarted". Range: fixed. Cost: O(1). Deterministic.
    static let restartedText: String = "Restarted"
    /// The last text after a toggle that changes nothing above the board. Range: fixed. Cost: O(1). Deterministic.
    static let unchangedRunText: String = "the run is unchanged"
    /// The head of a failed check's text: "Not solved yet — " (U+2014). Range: fixed. Cost: O(1). Deterministic.
    static let unsolvedHead: String = "Not solved yet \u{2014} "

    /// The shared history map: its rows end ``bindings``, `command(action:)` maps the named accessibility actions.
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let history: SceneHistoryCommandMap<LabyrinthKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The key table of FR-R03G2006-009, the shared history rows last.
    ///
    /// Range: 15 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<LabyrinthKeyCommand>] = {
        let rows: [SceneKeyBinding<LabyrinthKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextGate),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousGate),
            SceneKeyBinding(input: SceneKeyInput.upArrow, modifiers: [], command: .moveSlot(1)),
            SceneKeyBinding(input: SceneKeyInput.downArrow, modifiers: [], command: .moveSlot(-1)),
            SceneKeyBinding(input: "\r", modifiers: [], command: .toggleChosen),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .moveTick(1)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .moveTick(-1)),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [.shift], command: .lastTick),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [.shift], command: .firstTick),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    // MARK: - Accessibility controls

    /// One adjustable control per gate, id k, then the time control, id 16.
    ///
    /// A gate's value is its reading and its chosen slot (slot 0 for one that is not selected); its named actions are
    /// "Open or close slot s" for that slot, Undo, Redo, Restart and Check. The time control has the reading of the
    /// wanted tick and no named action. A play of another level reads as the level's start.
    ///
    /// Range: at most 6 + 1 controls. Cost: O(gates · L) and two readouts. Deterministic.
    public static func controls(level: TimeLockLabyrinthLevel, play: TimeLockLabyrinthPlay,
                                selection: LabyrinthSelection?, wantedTick: Int) -> [ObjectControl] {
        let patterns: LabyrinthPatterns = shownPatterns(play, level: level)
        var list: [ObjectControl] = []
        func add(_ id: Int, _ label: String, _ value: String, _ actions: [String]) {
            if let control = try? ObjectControl(id: id, label: label, value: value, kind: .adjustable,
                                                actions: actions) {
                list.append(control)
            }
        }
        for gate in 0..<level.gateCount {
            var slot: Int = 0
            if let selection, selection.gate == gate { slot = selection.slot }
            let open: Bool = isOpen(gate, slot: slot, level: level, patterns: patterns)
            let value: String = gateValue(gate, level: level, patterns: patterns) + ". " + slotText(slot, open: open)
            add(gate, gateLabel(gate), value, [toggleAction(slot)] + SceneHistoryCommand.actionNames)
        }
        add(timeElementID, timeLabel, timeValue(wantedTick, level: level, patterns: patterns), [])
        return list
    }

    // MARK: - Strip

    /// The strip of the selected gate: one entry per slot, and whether an earlier and a later tick exist. At the last
    /// tick no slot acts next. A play of another level reads as the level's start.
    ///
    /// Range: no title and no slots with nothing selected or a gate the level does not have. Cost: O(L). Deterministic.
    public static func strip(level: TimeLockLabyrinthLevel, play: TimeLockLabyrinthPlay,
                             selection: LabyrinthSelection?, wantedTick: Int) -> LabyrinthStrip {
        let hasEarlier: Bool = wantedTick > 0
        let hasLater: Bool = wantedTick < level.horizon
        guard let selection, TimeLockLabyrinthPicking.isGate(selection.gate, level: level) else {
            return LabyrinthStrip(title: nil, slots: [], hasEarlier: hasEarlier, hasLater: hasLater)
        }
        let gate: Int = selection.gate
        let patterns: LabyrinthPatterns = shownPatterns(play, level: level)
        let next: Int? = nextSlot(wantedTick, level: level)
        var slots: [LabyrinthStripSlot] = []
        for slot in 0..<level.loop {
            slots.append(LabyrinthStripSlot(slot: slot,
                                            isOpen: isOpen(gate, slot: slot, level: level, patterns: patterns),
                                            isNext: slot == next, isChosen: slot == selection.slot))
        }
        let lock: String = level.locked.contains(gate) ? ", locked" : ""
        return LabyrinthStrip(title: gateLabel(gate) + lock, slots: slots, hasEarlier: hasEarlier, hasLater: hasLater)
    }

    // MARK: - Readings

    /// "Gate k". Range: any index. Cost: O(1). Deterministic.
    public static func gateLabel(_ gate: Int) -> String {
        "Gate \(gate)"
    }

    /// The facts of a gate as `TimeLockLabyrinthRun.describe(_:_:gate:)` states them, without its id: "route index 2,
    /// cell 5 (column 1, row 1), free; open in slots 0, 2", with "locked" for a locked one and "open in no slot".
    ///
    /// Range: "" for a gate the level does not have. Cost: O(gates · L). Deterministic.
    public static func gateValue(_ gate: Int, level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns) -> String {
        let text: String = TimeLockLabyrinthRun.describe(level, patterns, gate: gate)
        return tail(text, after: ": ")
    }

    /// The reading of a tick, its parts joined by "; ":
    ///   - "tick 5, entered gate 0 through slot 1, next slot 2". A step that entered no gate says "after slot 1", one
    ///     that a closed gate stopped "gate 0 closed in slot 1"; tick 0 has no step into it and tick H no next slot;
    ///   - every body as ``bodyValue(_:tick:level:patterns:)`` gives it, the traveler first;
    ///   - "no contact", "contact: traveler and sentinel 0 share cell 7" or "… swap cells between ticks 4 and 5";
    ///   - from the tick of the judgement on "outcome decided at tick 6: escaped" or "…: caught by sentinel 0"; at the
    ///     last tick of a run without one "the traveler does not escape".
    ///
    /// Range: "" for a tick outside 0 … H. Cost: two readouts. Deterministic.
    public static func timeValue(_ tick: Int, level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns) -> String {
        guard tick >= 0, tick <= level.horizon else { return "" }
        let readout: LabyrinthReadout = TimeLockLabyrinthRun.readout(level, patterns)
        guard readout.ticks.indices.contains(tick) else { return "" }
        let facts: [String] = parts(tick, level: level, patterns: patterns)
        var list: [String] = [stepText(tick, level: level, ticks: readout.ticks)]
        for body in 0...level.sentinelCount {
            list.append(bodyText(body, facts: facts, shown: readout.ticks[tick], level: level))
        }
        list.append(contactText(facts.last ?? "", shown: readout.ticks[tick]))
        if let outcome = outcomeText(tick, level: level, judgement: readout.judgement) { list.append(outcome) }
        return list.joined(separator: "; ")
    }

    /// The traveler (0) or sentinel j (1 + j) at `tick`, its place as `TimeLockLabyrinthRun.describe(_:_:tick:)` states
    /// it: "traveler at route index 2, cell 5 (column 1, row 1), at gate 0", also ", waited before gate 0" and ", on
    /// the exit", or "sentinel 0 at cell 9 (column 1, row 2)".
    ///
    /// Range: "" for a body the level does not have or a tick outside 0 … H. Cost: two readouts. Deterministic.
    public static func bodyValue(_ body: Int, tick: Int, level: TimeLockLabyrinthLevel,
                                 patterns: LabyrinthPatterns) -> String {
        guard body >= 0, body <= level.sentinelCount, tick >= 0, tick <= level.horizon else { return "" }
        let ticks: [LabyrinthTick] = TimeLockLabyrinthRun.readout(level, patterns).ticks
        guard ticks.indices.contains(tick) else { return "" }
        return bodyText(body, facts: parts(tick, level: level, patterns: patterns), shown: ticks[tick], level: level)
    }

    /// "Slot s open" or "Slot s closed". Range: any slot. Cost: O(1). Deterministic.
    public static func slotText(_ slot: Int, open: Bool) -> String {
        "Slot \(slot) " + (open ? "open" : "closed")
    }

    /// "Open or close slot s", the name of the element's action. Range: any slot. Cost: O(1). Deterministic.
    public static func toggleAction(_ slot: Int) -> String {
        "Open or close slot \(slot)"
    }

    /// "Gate k is locked". Range: any index. Cost: O(1). Deterministic.
    public static func lockedText(_ gate: Int) -> String {
        gateLabel(gate) + " is locked"
    }

    // MARK: - Refusals and checks

    /// The text of a refusal, nil for `staleTick` (a caller's timing fault). `play` is the unchanged play:
    ///   - levelEnded: ``impossibleText`` after an impossible play, else the shared `SceneAnnouncements.finished`;
    ///   - unknownGate, badSlot: the shared "That move is not possible";
    ///   - lockedGate: ``lockedText(_:)`` of the gate `action` names, the shared text when it names none;
    ///   - budgetExhausted, nothingToUndo, nothingToRedo: the shared texts.
    ///
    /// Range: every reason. Cost: O(length of the id). Deterministic.
    public static func refusalText(_ reason: ActionRejected.Reason, action: TimeLockLabyrinthAction?,
                                   play: TimeLockLabyrinthPlay) -> String? {
        switch reason {
        case .levelEnded:
            if case .impossible = play.outcome { return impossibleText }
            return SceneAnnouncements.finished
        case .staleTick:
            return nil
        case .unknownGate, .badSlot:
            return SceneAnnouncements.notPossible
        case .lockedGate:
            guard case .toggle(let id, _, _)? = action,
                  let gate = TimeLockLabyrinthRun.gate(play.level, id: id) else {
                return SceneAnnouncements.notPossible
            }
            return lockedText(gate)
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The text after a check, nil for an open play: the shared `SceneAnnouncements.finished` when solved,
    /// ``impossibleText`` when impossible, else "Not solved yet — " and "the traveler and sentinel j share a cell at
    /// tick t", "… swap places at tick t", "the traveler does not reach the exit by tick H" or "the traveler reaches
    /// the exit at tick a, too late to hold it".
    ///
    /// Range: `patterns` are those the check judged; they decide only between "share" and "swap" and between never and
    /// too late. Cost: one readout for a failed check. Deterministic.
    public static func commitText(_ outcome: TimeLockLabyrinthPlay.Outcome, level: TimeLockLabyrinthLevel,
                                  patterns: LabyrinthPatterns) -> String? {
        switch outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.escaped):
            return SceneAnnouncements.finished
        case .impossible, .failedCommit(.impossible):
            return impossibleText
        case .failedCommit(.caught(let tick, let sentinel)):
            let ticks: [LabyrinthTick] = TimeLockLabyrinthRun.readout(level, patterns).ticks
            let swapped: Bool = ticks.indices.contains(tick) && ticks[tick].contact?.swapped == true
            return unsolvedHead + "the traveler and sentinel \(sentinel) " + (swapped ? "swap places" : "share a cell")
                + " at tick \(tick)"
        case .failedCommit(.stranded):
            let ticks: [LabyrinthTick] = TimeLockLabyrinthRun.readout(level, patterns).ticks
            let exit: Int = level.route.count - 1
            guard let arrival = ticks.first(where: { (row: LabyrinthTick) -> Bool in row.routeIndex == exit }) else {
                return unsolvedHead + "the traveler does not reach the exit by tick \(level.horizon)"
            }
            return unsolvedHead + "the traveler reaches the exit at tick \(arrival.tick), too late to hold it"
        }
    }

    // MARK: - Helpers

    /// Label and value as one sentence, for example "Gate 0 route index 2, cell 5 (column 1, row 1), free; open in no
    /// slot": what a tap, a selecting key and `activate` announce.
    ///
    /// Range: nil for a gate the level does not have. Cost: O(gates · L). Deterministic.
    static func reading(_ gate: Int, level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns) -> String? {
        let value: String = gateValue(gate, level: level, patterns: patterns)
        return value.isEmpty ? nil : gateLabel(gate) + " " + value
    }

    /// The slot that acts next at tick `tick`: t mod L, nil at the last tick and outside 0 … H. Cost: O(1).
    /// Deterministic.
    static func nextSlot(_ tick: Int, level: TimeLockLabyrinthLevel) -> Int? {
        tick >= 0 && tick < level.horizon ? tick % level.loop : nil
    }

    /// Whether `gate` is open in `slot`; false for a slot the loop does not have. Cost: O(1). Deterministic.
    static func isOpen(_ gate: Int, slot: Int, level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns) -> Bool {
        slot >= 0 && slot < level.loop && patterns.isOpen(gate, atTick: slot, loop: level.loop)
    }

    /// The patterns of `play` when it plays `level`, else the level's start. Cost: O(level). Deterministic.
    static func shownPatterns(_ play: TimeLockLabyrinthPlay?, level: TimeLockLabyrinthLevel) -> LabyrinthPatterns {
        guard let play, play.level == level else { return level.startPatterns }
        return play.patterns
    }

    /// The parts of `TimeLockLabyrinthRun.describe(_:_:tick:)` between its semicolons: the traveler without "tick t: ",
    /// every sentinel, the contact. Cost: one readout. Deterministic.
    private static func parts(_ tick: Int, level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns) -> [String] {
        let text: String = tail(TimeLockLabyrinthRun.describe(level, patterns, tick: tick), after: ": ")
        return text.split(separator: "; ").map { (part: Substring) -> String in String(part) }
    }

    /// What follows the first `mark` in `text`, or `text` without one. Cost: O(text). Deterministic.
    private static func tail(_ text: String, after mark: String) -> String {
        guard let found = text.firstRange(of: mark) else { return text }
        return String(text[found.upperBound...])
    }

    /// The first part of a tick's reading: the tick, what the slot before it did and the slot that acts next. `tick` is
    /// a row of `ticks`. Cost: O(gates). Deterministic.
    private static func stepText(_ tick: Int, level: TimeLockLabyrinthLevel, ticks: [LabyrinthTick]) -> String {
        var text: String = "tick \(tick)"
        if tick > 0 {
            let used: Int = (tick - 1) % level.loop
            let shown: LabyrinthTick = ticks[tick]
            if shown.waited, let gate = level.gateIndices.firstIndex(of: shown.routeIndex + 1) {
                text += ", gate \(gate) closed in slot \(used)"
            } else if shown.routeIndex != ticks[tick - 1].routeIndex,
                      let gate = level.gateIndices.firstIndex(of: shown.routeIndex) {
                text += ", entered gate \(gate) through slot \(used)"
            } else {
                text += ", after slot \(used)"
            }
        }
        if let next = nextSlot(tick, level: level) { text += ", next slot \(next)" }
        return text
    }

    /// Body `body` from the parts of the description, with the gates the traveler waits before or stands at. Cost:
    /// O(gates). Deterministic.
    private static func bodyText(_ body: Int, facts: [String], shown: LabyrinthTick,
                                 level: TimeLockLabyrinthLevel) -> String {
        guard facts.indices.contains(body) else { return "" }
        guard body == 0 else { return "sentinel \(body - 1) " + tail(facts[body], after: " ") }
        // The description closes the traveler's place with a bracket; its own remarks name no gate.
        let place: Substring = facts[0].prefix(through: facts[0].lastIndex(of: ")") ?? facts[0].startIndex)
        var text: String = String(place)
        if let gate = level.gateIndices.firstIndex(of: shown.routeIndex) { text += ", at gate \(gate)" }
        if shown.waited, let gate = level.gateIndices.firstIndex(of: shown.routeIndex + 1) {
            text += ", waited before gate \(gate)"
        }
        if shown.routeIndex == level.route.count - 1 { text += ", on the exit" }
        return text
    }

    /// The contact part with the sentinel by number: "s0" becomes "sentinel 0". Cost: O(text). Deterministic.
    private static func contactText(_ fact: String, shown: LabyrinthTick) -> String {
        guard let contact = shown.contact else { return fact }
        let sentinel: Int = contact.second - 1
        return fact.replacing("and s\(sentinel) ", with: "and sentinel \(sentinel) ", maxReplacements: 1)
    }

    /// The outcome once it is decided: at the contact, or at the end of the hold; "the traveler does not escape" at the
    /// last tick of a stranded run; else nil. Cost: O(1). Deterministic.
    private static func outcomeText(_ tick: Int, level: TimeLockLabyrinthLevel,
                                    judgement: LabyrinthJudgement) -> String? {
        switch judgement {
        case .escaped(let arrival):
            let decided: Int = arrival + level.hold
            return tick >= decided ? "outcome decided at tick \(decided): escaped" : nil
        case .caught(let decided, let sentinel):
            return tick >= decided ? "outcome decided at tick \(decided): caught by sentinel \(sentinel)" : nil
        case .stranded, .impossible:
            return tick == level.horizon ? "the traveler does not escape" : nil
        }
    }
}
