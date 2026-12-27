// PendulumTimeglassInputMap — feature R03-G19-06 T-R03G1906-015, 020, 029, 035, 040 (agent D) (FR-R03G1906-003, 004,
// 006, 008 … 011; SC-R03G1906-003, 005; spec §Input schema, §Replay, invalid actions, UI and limits; research D12;
// data-model.md §Settings; contract specs/r03-g19-06-touch-and-spatial-interaction/contracts/interaction.md
// §PendulumTimeglassScene). The settings, the key table, the accessibility controls, the content of the slot strip and
// the fixed English texts of the controller:
//   - `TimeglassInputSettings`: the shared `TwistInputSettings` and this game's contrast gain, rest and gap; a refusal
//     is the shared `TwistInputError` under the reason code "r3-g19.input";
//   - `TimeglassKeyCommand`, the closed set of non-touch inputs, and its key table of 15 rows: Tab and ⇧Tab the
//     pendulums, ↑ and ↓ the slots, Return hold or free, → and ← one tick, ⇧→ and ⇧← the last and first tick, Escape
//     clear, then ⌘Z, ⇧⌘Z, ⌘R, Space and 0 of the shared `SceneHistoryCommandMap`;
//   - `controls`: one adjustable element per pendulum and one for time. "Reset view" is the scene container's action;
//   - `strip`: the slots of the selected pendulum. "Next" marks the slot that acts next, t mod L; the slot that led to
//     tick t is (t − 1) mod L (spec §Counterexamples 2);
//   - the readings, from `PendulumTimeglassRun.readout` and the level: pendulums by number, never "p0", never a colour.
//     They state the facts of `PendulumTimeglassRun.describe`. A spoken pendulum is the label, a space and the value;
//   - the texts of refusals and checks, from `SceneAnnouncements` wherever a shared text fits. The rules refuse undo
//     and restart after the end, so the solved text is `SceneAnnouncements.finished`.
// Pure and deterministic: no clock, no random source, no UIKit.
import PendulumTimeglassCore
import VisualCoreMath
import VisualCoreScenes

/// The tag of this game's input settings; its reason code is "r3-g19.input".
///
/// Range: no cases, never made. Cost: none. Deterministic.
public enum TimeglassInputGame: TwistInputGame {
    /// "r3-g19.input". Range: fixed. Cost: O(1). Deterministic.
    public static var inputReasonCode: String { "r3-g19.input" }
}

/// A refused input setting: `setting(name:value:)`, the shared error of the twist settings.
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public typealias TimeglassInputError = TwistInputError<TimeglassInputGame>

/// The checked settings of the input.
///
/// Range: step travel 8 … 64 points, touch radius 22 … 44 points, highlight gain 0 … 1, contrast gain from the
/// highlight gain to 1, turn rest 6 … 60 frames, cut gap 10 … 60 frames; every value finite. Cost: O(1). Deterministic.
public struct TimeglassInputSettings: Sendable, Equatable {
    /// The range of `turnRest` in frames: 6 … 60, the floor of `TickPacer`.
    static let turnRestRange: ClosedRange<Double> = 6...60
    /// The range of `cutGap` in frames: 10 … 60, the floor of `TickPacer`.
    static let cutGapRange: ClosedRange<Double> = 10...60

    /// 24, 22, 0.2, 0.8, 6, 10. Range: fixed. Cost: O(1). Deterministic.
    public static let standard: TimeglassInputSettings = {
        do {
            return try TimeglassInputSettings(stepTravel: 24, touchRadius: 22, highlightGain: 0.2, contrastGain: 0.8,
                                              turnRest: 6, cutGap: 10)
        } catch {
            preconditionFailure("the standard input settings are in range")
        }
    }()

    /// Step travel, touch radius and highlight gain, checked by `TwistInputSettings`. Range: see there. Cost: O(1).
    /// Deterministic.
    public let twist: TwistInputSettings<TimeglassInputGame>
    /// The highlight gain under Increase Contrast. Range: `twist.highlightGain` … 1. Cost: O(1). Deterministic.
    public let contrastGain: Double
    /// Frames of rest before an opposite step. Range: 6 … 60. Cost: O(1). Deterministic.
    public let turnRest: Int
    /// Frames between two cuts. Range: 10 … 60. Cost: O(1). Deterministic.
    public let cutGap: Int

    /// The gain of the selection: `contrastGain` under Increase Contrast, else the highlight gain.
    ///
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public func gain(increaseContrast: Bool) -> Double {
        increaseContrast ? contrastGain : twist.highlightGain
    }

    /// Checked settings; the first bad value in the order of the parameters is named, an integer as a double.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: `TimeglassInputError.setting(name:value:)` for the first value not finite or outside its range.
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double, contrastGain: Double, turnRest: Int,
                cutGap: Int) throws(TimeglassInputError) {
        let twist: TwistInputSettings<TimeglassInputGame> = try TwistInputSettings<TimeglassInputGame>(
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
public enum TimeglassKeyCommand: Sendable, Equatable {
    /// The next or previous pendulum, wrapping, locked ones included.
    case nextPendulum, previousPendulum
    /// Moves the chosen slot of the selected pendulum, wrapping.
    case moveSlot(Int)
    /// Holds or frees the chosen slot.
    case toggleChosen
    /// Chooses this slot of the selected pendulum and holds or frees it (a press on the strip).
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
public struct TimeglassStripSlot: Sendable, Equatable {
    /// The slot index, also the number shown. Range: 0 … L − 1. Cost: O(1). Deterministic.
    public let slot: Int
    /// Whether the schedule holds the pendulum in this slot. Range: Bool. Cost: O(1). Deterministic.
    public let isHeld: Bool
    /// Whether this slot acts next: slot t mod L at a wanted tick t < H. Range: Bool. Cost: O(1). Deterministic.
    public let isNext: Bool
    /// Whether this is the chosen slot. Range: Bool. Cost: O(1). Deterministic.
    public let isChosen: Bool
}

/// The strip of the selected pendulum.
///
/// Range: one button per slot of the loop. Cost: O(1). Deterministic.
public struct TimeglassStrip: Sendable, Equatable {
    /// "Pendulum k", with ", locked" for a locked one. Range: a pendulum of the level. Cost: O(1). Deterministic.
    public let title: String
    /// The slots 0 … L − 1 in order. Range: 2 … 8 entries. Cost: O(1). Deterministic.
    public let slots: [TimeglassStripSlot]
    /// Whether an earlier tick exists. Range: Bool. Cost: O(1). Deterministic.
    public let hasEarlier: Bool
    /// Whether a later tick exists. Range: Bool. Cost: O(1). Deterministic.
    public let hasLater: Bool
}

/// The key table, the accessibility controls, the strip's content and every text: one fixed English table. Pure.
///
/// Range: see each member. Cost: at most one readout per text. Deterministic: equal inputs give equal results on every
/// platform.
public enum PendulumTimeglassInputMap {
    /// "Select a pendulum first". Range: fixed. Cost: O(1). Deterministic.
    public static let selectPendulumFirst: String = "Select a pendulum first"
    /// "No schedule synchronizes this machine". Range: fixed. Cost: O(1). Deterministic.
    public static let impossibleText: String = "No schedule synchronizes this machine"
    /// The label of the time element: "Time". Range: fixed. Cost: O(1). Deterministic.
    static let timeLabel: String = "Time"
    /// After an accepted undo with nothing selected: "Undone". Range: fixed. Cost: O(1). Deterministic.
    static let undoneText: String = "Undone"
    /// After an accepted redo with nothing selected: "Redone". Range: fixed. Cost: O(1). Deterministic.
    static let redoneText: String = "Redone"
    /// After an accepted restart with nothing selected: "Restarted". Range: fixed. Cost: O(1). Deterministic.
    static let restartedText: String = "Restarted"
    /// The head of a failed check's text: "Not solved yet — " (U+2014). Range: fixed. Cost: O(1). Deterministic.
    static let unsolvedHead: String = "Not solved yet \u{2014} "

    /// The shared history map: its rows end ``bindings``, `command(for:)` maps the accessibility actions and
    /// `title(of:)` gives the shared key titles. Range: fixed. Cost: O(1). Deterministic.
    public static let history: SceneHistoryCommandMap<TimeglassKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The key table of FR-R03G1906-009, the shared history rows last.
    ///
    /// Range: 15 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<TimeglassKeyCommand>] = {
        let rows: [SceneKeyBinding<TimeglassKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextPendulum),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousPendulum),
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

    /// One adjustable control per pendulum, id 300 + k, then the time control, id 500 (A3).
    ///
    /// A pendulum's value is its reading and its chosen slot (slot 0 for one that is not selected); its named actions
    /// are "Hold or free slot s" for that slot, Undo, Redo, Restart and Check. The time control has the reading of the
    /// wanted tick and no named action. A play of another level reads as the level's start.
    ///
    /// Range: at most 4 + 1 controls. Cost: O(n · L) and one readout. Deterministic.
    public static func controls(level: PendulumTimeglassLevel, play: PendulumTimeglassPlay,
                                selection: TimeglassSelection?, wantedTick: Int) -> [ObjectControl] {
        let schedule: TimeglassSchedule = shownSchedule(play, level: level)
        var list: [ObjectControl] = []
        func add(_ id: Int, _ label: String, _ value: String, _ actions: [String]) {
            if let control = try? ObjectControl(id: id, label: label, value: value, kind: .adjustable,
                                                actions: actions) {
                list.append(control)
            }
        }
        for pendulum in 0..<level.pendulumCount {
            var slot: Int = 0
            if let selection, selection.pendulum == pendulum { slot = selection.slot }
            let held: Bool = isHeld(pendulum, slot: slot, schedule: schedule)
            let value: String = pendulumValue(pendulum, level: level, schedule: schedule) + ". "
                + slotText(slot, held: held)
            add(PendulumTimeglassPicking.pendulumBase + pendulum, pendulumLabel(pendulum), value,
                [toggleAction(slot)] + SceneHistoryCommand.actionNames)
        }
        add(PendulumTimeglassPicking.timeID, timeLabel, timeValue(wantedTick, level: level, schedule: schedule), [])
        return list
    }

    // MARK: - Strip

    /// The strip of the selected pendulum: one entry per slot, and whether an earlier and a later tick exist. At the
    /// last tick no slot acts next. A play of another level reads as the level's start.
    ///
    /// Range: nil with nothing selected or a pendulum the level does not have. Cost: O(n · L). Deterministic.
    public static func strip(level: PendulumTimeglassLevel, play: PendulumTimeglassPlay,
                             selection: TimeglassSelection?, wantedTick: Int) -> TimeglassStrip? {
        guard let selection, PendulumTimeglassPicking.isPendulum(selection.pendulum, level: level) else { return nil }
        let pendulum: Int = selection.pendulum
        let schedule: TimeglassSchedule = shownSchedule(play, level: level)
        let next: Int? = nextSlot(wantedTick, level: level)
        var slots: [TimeglassStripSlot] = []
        for slot in 0..<level.loop {
            slots.append(TimeglassStripSlot(slot: slot, isHeld: isHeld(pendulum, slot: slot, schedule: schedule),
                                            isNext: slot == next, isChosen: slot == selection.slot))
        }
        let isLocked: Bool = level.locked.contains(pendulum)
        return TimeglassStrip(title: pendulumLabel(pendulum) + (isLocked ? ", locked" : ""), slots: slots,
                              hasEarlier: wantedTick > 0, hasLater: wantedTick < level.horizon)
    }

    // MARK: - Readings

    /// "Pendulum k". Range: any index. Cost: O(1). Deterministic.
    public static func pendulumLabel(_ pendulum: Int) -> String {
        "Pendulum \(pendulum)"
    }

    /// The facts of a pendulum: "pivot 3, amplitude 2, mark 4, free; held in slots 0, 2", with "locked" for a locked
    /// one and "held in slot 1" or "held in no slot".
    ///
    /// Range: "" for a pendulum the level does not have. Cost: O(n · L). Deterministic.
    public static func pendulumValue(_ pendulum: Int, level: PendulumTimeglassLevel,
                                     schedule: TimeglassSchedule) -> String {
        guard PendulumTimeglassPicking.isPendulum(pendulum, level: level) else { return "" }
        var held: [String] = []
        for slot in 0..<level.loop where isHeld(pendulum, slot: slot, schedule: schedule) { held.append("\(slot)") }
        let holds: String
        switch held.count {
        case 0: holds = "held in no slot"
        case 1: holds = "held in slot " + held[0]
        default: holds = "held in slots " + held.joined(separator: ", ")
        }
        let place: String = "pivot \(level.pivots[pendulum]), amplitude \(level.amplitudes[pendulum])"
        let state: String = level.locked.contains(pendulum) ? "locked" : "free"
        return place + ", mark \(level.marks[pendulum]), " + state + "; " + holds
    }

    /// The reading of a tick: "tick 3 of 5, reached by slot 2, next slot 0; pendulum 0 at 2, mark 4, held; no contact".
    ///
    /// Tick 0 has no "reached by" and tick H no "next". Every pendulum has its position and mark, ", held" when the
    /// step into the tick held it and ", on mark" when it stands on its mark. A contact is that tick's own fact:
    /// "contact: pendulums 0 and 1 share position 4" or "… swap places between ticks 0 and 1".
    ///
    /// Range: "" for a tick outside 0 … H. Cost: one readout. Deterministic.
    public static func timeValue(_ tick: Int, level: PendulumTimeglassLevel, schedule: TimeglassSchedule) -> String {
        guard tick >= 0, tick <= level.horizon else { return "" }
        let ticks: [TimeglassTick] = PendulumTimeglassRun.readout(level, schedule).ticks
        guard ticks.indices.contains(tick) else { return "" }
        let shown: TimeglassTick = ticks[tick]
        var head: String = "tick \(tick) of \(level.horizon)"
        if tick > 0 { head += ", reached by slot \((tick - 1) % level.loop)" }
        if let next = nextSlot(tick, level: level) { head += ", next slot \(next)" }
        var parts: [String] = [head]
        for (pendulum, position) in shown.positions.enumerated() {
            var part: String = "pendulum \(pendulum) at \(position), mark \(level.marks[pendulum])"
            if shown.held[pendulum] { part += ", held" }
            if position == level.marks[pendulum] { part += ", on mark" }
            parts.append(part)
        }
        if let contact = shown.contact {
            let pair: String = "contact: " + pairText(contact.first, contact.second)
            if contact.swapped {
                parts.append(pair + " swap places between ticks \(tick - 1) and \(tick)")
            } else {
                parts.append(pair + " share position \(shown.positions[contact.first])")
            }
        } else {
            parts.append("no contact")
        }
        return parts.joined(separator: "; ")
    }

    /// "Slot s held" or "Slot s free". Range: any slot. Cost: O(1). Deterministic.
    public static func slotText(_ slot: Int, held: Bool) -> String {
        "Slot \(slot) " + (held ? "held" : "free")
    }

    /// "Hold or free slot s", the name of the element's action. Range: any slot. Cost: O(1). Deterministic.
    public static func toggleAction(_ slot: Int) -> String {
        "Hold or free slot \(slot)"
    }

    /// "Pendulum k is locked". Range: any index. Cost: O(1). Deterministic.
    public static func lockedText(_ pendulum: Int) -> String {
        pendulumLabel(pendulum) + " is locked"
    }

    // MARK: - Refusals and checks

    /// The text of a refusal, nil for `staleTick` (a caller's timing fault). `play` is the unchanged play:
    ///   - levelEnded: ``impossibleText`` after an impossible play, else the shared `SceneAnnouncements.finished`;
    ///   - unknownPendulum, badSlot: the shared "That move is not possible";
    ///   - lockedPendulum: ``lockedText(_:)`` of the pendulum `action` names, the shared text when it names none;
    ///   - budgetExhausted, nothingToUndo, nothingToRedo: the shared texts.
    ///
    /// Range: every reason. Cost: O(length of the id). Deterministic.
    public static func refusalText(_ reason: ActionRejected.Reason, action: PendulumTimeglassAction?,
                                   play: PendulumTimeglassPlay) -> String? {
        switch reason {
        case .levelEnded:
            if case .impossible = play.outcome { return impossibleText }
            return SceneAnnouncements.finished
        case .staleTick:
            return nil
        case .unknownPendulum, .badSlot:
            return SceneAnnouncements.notPossible
        case .lockedPendulum:
            guard case .toggle(let id, _, _)? = action,
                  let pendulum = PendulumTimeglassRun.pendulum(play.level, id: id) else {
                return SceneAnnouncements.notPossible
            }
            return lockedText(pendulum)
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The text after a check, nil for an open play: the shared `SceneAnnouncements.finished` when solved,
    /// ``impossibleText`` when impossible, else "Not solved yet — pendulums a and b share a position at tick t",
    /// "… swap places at tick t" or "… no tick of the window has every bob on its mark".
    ///
    /// Range: `schedule` is the schedule the check judged; it decides only between "share" and "swap". Cost: one
    /// readout for a contact. Deterministic.
    public static func commitText(_ outcome: PendulumTimeglassPlay.Outcome, level: PendulumTimeglassLevel,
                                  schedule: TimeglassSchedule) -> String? {
        switch outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.synced):
            return SceneAnnouncements.finished
        case .impossible, .failedCommit(.impossible):
            return impossibleText
        case .failedCommit(.unsynced):
            return unsolvedHead + "no tick of the window has every bob on its mark"
        case .failedCommit(.contact(let tick, let first, let second)):
            let ticks: [TimeglassTick] = PendulumTimeglassRun.readout(level, schedule).ticks
            let swapped: Bool = ticks.indices.contains(tick) && ticks[tick].contact?.swapped == true
            return unsolvedHead + pairText(first, second) + (swapped ? " swap places" : " share a position")
                + " at tick \(tick)"
        }
    }

    // MARK: - Helpers

    /// Label and value as one sentence, for example "Pendulum 0 pivot 3, amplitude 2, mark 4, free; held in no slot":
    /// what a tap, a selecting key and `activate` announce.
    ///
    /// Range: nil for a pendulum the level does not have. Cost: O(n · L). Deterministic.
    static func reading(_ pendulum: Int, level: PendulumTimeglassLevel, schedule: TimeglassSchedule) -> String? {
        let value: String = pendulumValue(pendulum, level: level, schedule: schedule)
        return value.isEmpty ? nil : pendulumLabel(pendulum) + " " + value
    }

    /// The slot that acts next at tick `tick`: t mod L, nil at the last tick and outside 0 … H. Cost: O(1).
    /// Deterministic.
    static func nextSlot(_ tick: Int, level: PendulumTimeglassLevel) -> Int? {
        tick >= 0 && tick < level.horizon ? tick % level.loop : nil
    }

    /// Whether `schedule` holds `pendulum` in `slot`; false for a slot it does not have. Cost: O(n). Deterministic.
    static func isHeld(_ pendulum: Int, slot: Int, schedule: TimeglassSchedule) -> Bool {
        schedule.holds.indices.contains(slot) && schedule.holds[slot].contains(pendulum)
    }

    /// The schedule of `play` when it plays `level`, else the level's start. Cost: O(level). Deterministic.
    static func shownSchedule(_ play: PendulumTimeglassPlay?, level: PendulumTimeglassLevel) -> TimeglassSchedule {
        guard let play, play.level == level else { return level.startSchedule }
        return play.schedule
    }

    /// "pendulums a and b". Cost: O(1). Deterministic.
    private static func pairText(_ first: Int, _ second: Int) -> String {
        "pendulums \(first) and \(second)"
    }
}
