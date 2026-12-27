// PhaseGardenInputMap — feature R03-G21-06 T-R03G2106-006, 011, 024, 027, 032 (agent C) (FR-R03G2106-003, 004, 006, 008
// … 011; SC-R03G2106-003, 005; spec §Input schema, §Replay, invalid actions, UI and limits; research D10, D12;
// data-model.md §Settings; contract specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md
// §PhaseGardenScene). The settings, the key table, the accessibility controls, the content of the button rows and the
// fixed English texts of the controller:
//   - `BloomInputSettings`: the shared `TwistInputSettings` and this game's contrast gain, rest and gap; a refusal is
//     the shared `TwistInputError` under the reason code "r3-g21.input";
//   - `BloomKeyCommand`, the closed set of non-touch inputs, and its key table of 17 rows: Tab and ⇧Tab the slots, F
//     and ⇧F the flowers, ↑ and ↓ the candidate wind, Return sets it, → and ← one tick, ⇧→ and ⇧← the last and first
//     tick, Escape clear, then ⌘Z, ⇧⌘Z, ⌘R, Space and 0 of the shared `SceneHistoryCommandMap`;
//   - `controls`: one element per flower, the adjustable "Wind loop" and the adjustable "Time". "Reset view" is the
//     scene container's action;
//   - `strip`: the slot row, and the wind row of the selected slot. "Next" marks the slot that acts next, t mod L; the
//     slot that led to tick t is (t − 1) mod L (spec §Counterexamples 2);
//   - the readings, from `PhaseGardenRun.readout` and the level: numbers, never "f0" and never a colour. They state the
//     facts of `PhaseGardenRun.describe`, but tell two of three blooms from a lone one. A spoken object is its label, a
//     space and its value;
//   - the texts of refusals and checks, from `SceneAnnouncements` wherever a shared text fits. The rules refuse undo
//     and restart after the end, so the solved text is `SceneAnnouncements.finished`.
// Pure and deterministic: no clock, no random source, no UIKit.
import PhaseGardenCore
import VisualCoreMath
import VisualCoreScenes

/// The tag of this game's input settings; its reason code is "r3-g21.input".
///
/// Range: no cases, never made. Cost: none. Deterministic.
public enum BloomInputGame: TwistInputGame {
    /// "r3-g21.input". Range: fixed. Cost: O(1). Deterministic.
    public static var inputReasonCode: String { "r3-g21.input" }
}

/// A refused input setting: `setting(name:value:)`, the shared error of the twist settings.
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public typealias BloomInputError = TwistInputError<BloomInputGame>

/// The checked settings of the input.
///
/// Range: step travel 8 … 64 points, touch radius 22 … 44 points, highlight gain 0 … 1, contrast gain from the
/// highlight gain to 1, turn rest 6 … 60 frames, cut gap 10 … 60 frames; every value finite. Cost: O(1). Deterministic.
public struct BloomInputSettings: Sendable, Equatable {
    /// The range of `turnRest` in frames: 6 … 60, the floor of `TickPacer`.
    static let turnRestRange: ClosedRange<Double> = 6...60
    /// The range of `cutGap` in frames: 10 … 60, the floor of `TickPacer`.
    static let cutGapRange: ClosedRange<Double> = 10...60

    /// 24, 22, 0.2, 0.8, 6, 10. Range: fixed. Cost: O(1). Deterministic.
    public static let standard: BloomInputSettings = {
        do {
            return try BloomInputSettings(stepTravel: 24, touchRadius: 22, highlightGain: 0.2, contrastGain: 0.8,
                                          turnRest: 6, cutGap: 10)
        } catch {
            preconditionFailure("the standard input settings are in range")
        }
    }()

    /// Step travel, touch radius and highlight gain, checked by `TwistInputSettings`. Range: see there. Cost: O(1).
    /// Deterministic.
    public let twist: TwistInputSettings<BloomInputGame>
    /// The highlight gain under Increase Contrast. Range: `twist.highlightGain` … 1. Cost: O(1). Deterministic.
    public let contrastGain: Double
    /// Frames of rest before an opposite step. Range: 6 … 60. Cost: O(1). Deterministic.
    public let turnRest: Int
    /// Frames between two cuts. Range: 10 … 60. Cost: O(1). Deterministic.
    public let cutGap: Int

    /// Checked settings; the first bad value in the order of the parameters is named, an integer as a double.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: `BloomInputError.setting(name:value:)` for the first value not finite or outside its range.
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double, contrastGain: Double, turnRest: Int,
                cutGap: Int) throws(BloomInputError) {
        let twist: TwistInputSettings<BloomInputGame> = try TwistInputSettings<BloomInputGame>(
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

    /// The gain of the selection: `contrastGain` under Increase Contrast, else the highlight gain.
    ///
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public func gain(increaseContrast: Bool) -> Double {
        increaseContrast ? contrastGain : twist.highlightGain
    }
}

/// The closed set of commands of keys, rows and accessibility.
///
/// Range: seventeen kinds; any `Int` is safe. Cost: O(1). Deterministic.
public enum BloomKeyCommand: Sendable, Equatable {
    /// Selects this slot (a press on the slot row); the next or previous slot, wrapping, locked ones included; the next
    /// or previous flower, wrapping.
    case selectSlot(Int), nextSlot, previousSlot, nextFlower, previousFlower
    /// Moves the candidate wind; sets the candidate; sets wind w (0 calm, k + 1 flower k) on the selected slot.
    case moveWind(Int), setChosen, setWind(Int)
    /// Moves the wanted tick, clamped to 0 … H; the first and last tick; clears the selection; the history commands.
    case moveTick(Int), firstTick, lastTick, clearSelection, undo, redo, restart, check, resetView
}

/// One button of a row, before it becomes a `PuzzleSlot` (same fields; that type exists only on iOS).
///
/// Range: a slot or a wind of the level. Cost: O(1). Deterministic.
public struct BloomStripButton: Sendable, Equatable {
    /// The slot s, or the wind w (0 calm, k + 1 flower k). Range: 0 … 7. Cost: O(1). Deterministic.
    public let id: Int
    /// The number or name shown, and the small word below it. Range: short texts. Cost: O(1). Deterministic.
    public let title: String, state: String
    /// System symbols beside the number, decoration only: a flower's shape and the lock. Range: 0 … 2 names. Cost:
    /// O(1). Deterministic.
    public let symbols: [String]
    /// Whether a wind blows or is set; whether the slot acts next; whether it is selected or the candidate. Range:
    /// Bool. Cost: O(1). Deterministic.
    public let isOn: Bool, isMarked: Bool, isFocused: Bool
    /// What assistive technology reads. Range: `label` is never empty. Cost: O(1). Deterministic.
    public let label: String, value: String
}

/// The two button rows and the tick buttons, before they become views.
///
/// Range: one button per slot; `winds` as described. Cost: O(1). Deterministic.
public struct BloomLoopStrip: Sendable, Equatable {
    /// One button per slot. Range: 2 … 8 entries. Cost: O(1). Deterministic.
    public let slots: [BloomStripButton]
    /// "Calm" and one button per flower for the selected slot; nil with no slot selected. Range: 3 … 5 entries. Cost:
    /// O(1). Deterministic.
    public let winds: [BloomStripButton]?
    /// Whether an earlier and a later tick exist. Range: Bool. Cost: O(1). Deterministic.
    public let hasEarlier: Bool, hasLater: Bool
}

/// The key table, the accessibility controls, the rows' content and every text: one fixed English table. Pure.
///
/// Range: see each member. Cost: at most one readout per text. Deterministic: equal inputs give equal results on every
/// platform.
public enum PhaseGardenInputMap {
    /// The element id of the wind loop, 10; a flower's id is its index, 0 … 3. Range: fixed. Cost: O(1). Deterministic.
    public static let loopElementID: Int = 10
    /// The element id of time, 11. Range: fixed. Cost: O(1). Deterministic.
    public static let timeElementID: Int = 11
    /// "Select a slot first". Range: fixed. Cost: O(1). Deterministic.
    public static let selectSlotFirst: String = "Select a slot first"
    /// "No wind loop makes this garden bloom together". Range: fixed. Cost: O(1). Deterministic.
    public static let impossibleText: String = "No wind loop makes this garden bloom together"
    /// The label of the wind loop's element: "Wind loop". Range: fixed. Cost: O(1). Deterministic.
    static let loopLabel: String = "Wind loop"
    /// The label of the time element: "Time". Range: fixed. Cost: O(1). Deterministic.
    static let timeLabel: String = "Time"
    /// The value of the wind loop's element without a selected slot: "no slot selected". Range: fixed. Cost: O(1).
    /// Deterministic.
    static let noSlotText: String = "no slot selected"
    /// After an accepted undo: "Undone". Range: fixed. Cost: O(1). Deterministic.
    static let undoneText: String = "Undone"
    /// After an accepted redo: "Redone". Range: fixed. Cost: O(1). Deterministic.
    static let redoneText: String = "Redone"
    /// After an accepted restart: "Restarted". Range: fixed. Cost: O(1). Deterministic.
    static let restartedText: String = "Restarted"
    /// After a failed check, before its verdict: "Not solved yet". Range: fixed. Cost: O(1). Deterministic.
    static let unsolvedText: String = "Not solved yet"
    /// The symbols of flowers 0 … 3, the shapes of their badges. Range: fixed. Cost: O(1). Deterministic.
    static let shapes: [String] = ["circle.fill", "triangle.fill", "square.fill", "diamond.fill"]
    /// The symbol of a locked slot. Range: fixed. Cost: O(1). Deterministic.
    static let lockSymbol: String = "lock.fill"

    /// The shared history map (undo, redo, restart, check, reset view): its rows end ``bindings``, and it maps the
    /// named accessibility actions. Range: fixed. Cost: O(1). Deterministic.
    public static let history: SceneHistoryCommandMap<BloomKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The key table of FR-R03G2106-009, the shared history rows last.
    ///
    /// Range: 17 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<BloomKeyCommand>] = {
        let rows: [SceneKeyBinding<BloomKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextSlot),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousSlot),
            SceneKeyBinding(input: "f", modifiers: [], command: .nextFlower),
            SceneKeyBinding(input: "f", modifiers: [.shift], command: .previousFlower),
            SceneKeyBinding(input: SceneKeyInput.upArrow, modifiers: [], command: .moveWind(-1)),
            SceneKeyBinding(input: SceneKeyInput.downArrow, modifiers: [], command: .moveWind(1)),
            SceneKeyBinding(input: "\r", modifiers: [], command: .setChosen),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .moveTick(1)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .moveTick(-1)),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [.shift], command: .lastTick),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [.shift], command: .firstTick),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    // MARK: - Accessibility controls

    /// One control per flower (id k), then the adjustable "Wind loop" and the adjustable "Time".
    ///
    /// A flower's value is its reading at the wanted tick. The wind loop has the selected slot with its wind, lock and
    /// "next", or "no slot selected"; its named actions are "Calm", "Blow on flower k", Undo, Redo, Restart and Check.
    /// Time has the reading of the wanted tick and no named action. A play of another level reads as the level's start.
    ///
    /// Range: at most 4 + 2 controls. Cost: one readout per flower and one for time. Deterministic.
    public static func controls(level: PhaseGardenLevel, play: PhaseGardenPlay, selection: BloomSelection?,
                                wantedTick: Int) -> [ObjectControl] {
        let gusts: GustLoop = shownGusts(play, level: level)
        var list: [ObjectControl] = []
        func add(_ id: Int, _ label: String, _ value: String, _ kind: ControlKind, _ actions: [String]) {
            if let control = try? ObjectControl(id: id, label: label, value: value, kind: kind, actions: actions) {
                list.append(control)
            }
        }
        for flower in 0..<level.flowerCount {
            let value: String = flowerValue(flower, level: level, gusts: gusts, wantedTick: wantedTick)
            add(flower, flowerLabel(flower), value, .button, [])
        }
        var winds: [String] = []
        for wind in 0...level.flowerCount { winds.append(windAction(wind)) }
        add(loopElementID, loopLabel, loopValue(selection, level: level, gusts: gusts, wantedTick: wantedTick),
            .adjustable, winds + SceneHistoryCommand.actionNames)
        add(timeElementID, timeLabel, timeValue(wantedTick, level: level, gusts: gusts), .adjustable, [])
        return list
    }

    // MARK: - Rows

    /// The slot row, the wind row of the selected slot, and whether an earlier and a later tick exist. At the last tick
    /// no slot acts next. A play of another level reads as the level's start.
    ///
    /// Range: no wind row with a flower or nothing selected, or for a slot the level does not have. Cost: O(loop).
    /// Deterministic.
    public static func strip(level: PhaseGardenLevel, play: PhaseGardenPlay, selection: BloomSelection?,
                             wantedTick: Int) -> BloomLoopStrip {
        let gusts: GustLoop = shownGusts(play, level: level)
        let next: Int? = nextSlot(tick: wantedTick, level: level)
        var chosen: (slot: Int, candidate: Int)?
        if case .slot(let slot, let candidate)? = selection, PhaseGardenPicking.isSlot(slot, level: level) {
            chosen = (slot: slot, candidate: candidate)
        }
        var slots: [BloomStripButton] = []
        for slot in 0..<level.loop {
            let wind: Int = self.wind(of: slot, level: level, gusts: gusts)
            let lock: [String] = level.locked.contains(slot) ? [lockSymbol] : []
            slots.append(BloomStripButton(
                id: slot, title: "\(slot)", state: windTitle(wind), symbols: symbols(wind) + lock, isOn: wind > 0,
                isMarked: slot == next, isFocused: slot == chosen?.slot, label: slotLabel(slot),
                value: slotValue(slot, level: level, gusts: gusts, wantedTick: wantedTick)))
        }
        var winds: [BloomStripButton]?
        if let chosen {
            let current: Int = self.wind(of: chosen.slot, level: level, gusts: gusts)
            var row: [BloomStripButton] = []
            for wind in 0...level.flowerCount {
                let word: String = wind == current ? "set" : ""
                row.append(BloomStripButton(
                    id: wind, title: windTitle(wind), state: word, symbols: symbols(wind), isOn: wind == current,
                    isMarked: false, isFocused: wind == chosen.candidate, label: windAction(wind), value: word))
            }
            winds = row
        }
        return BloomLoopStrip(slots: slots, winds: winds, hasEarlier: wantedTick > 0,
                              hasLater: wantedTick < level.horizon)
    }

    // MARK: - Readings

    /// The reading of a slot: "calm" or "blows on flower k", then ", locked" and ", next" where they hold.
    ///
    /// Range: "" for a slot the level does not have; no "next" at the last tick. Cost: O(loop). Deterministic.
    public static func slotValue(_ slot: Int, level: PhaseGardenLevel, gusts: GustLoop, wantedTick: Int) -> String {
        guard PhaseGardenPicking.isSlot(slot, level: level) else { return "" }
        let wind: Int = self.wind(of: slot, level: level, gusts: gusts)
        var text: String = wind == 0 ? "calm" : "blows on flower \(wind - 1)"
        if level.locked.contains(slot) { text += ", locked" }
        if nextSlot(tick: wantedTick, level: level) == slot { text += ", next" }
        return text
    }

    /// The reading of a flower at a tick, then the tick, then its pollen links: "phase 0 of 3, blooms alone, wilts,
    /// lone blooms 1 of 0; tick 3 of 4, reached by slot 2, next slot 0; pollen to flower 1 +1".
    ///
    /// A bloom is "blooms alone", "blooms together with every flower" or, with some of them only, "blooms together with
    /// flower 2, but not with every flower". After its wilt the flower reads "wilted at tick t".
    ///
    /// Range: "" for a flower the level does not have or a tick outside 0 … H. Cost: one readout. Deterministic.
    public static func flowerValue(_ flower: Int, level: PhaseGardenLevel, gusts: GustLoop,
                                   wantedTick: Int) -> String {
        guard PhaseGardenPicking.isFlower(flower, level: level), wantedTick >= 0, wantedTick <= level.horizon else {
            return ""
        }
        let readout: BloomReadout = PhaseGardenRun.readout(level, gusts)
        guard readout.ticks.indices.contains(wantedTick) else { return "" }
        let shown: BloomTick = readout.ticks[wantedTick]
        var facts: [String] = ["phase \(shown.phases[flower]) of \(level.periods[flower])"]
        if shown.bloomed.contains(flower) {
            let others: [Int] = shown.bloomed.filter { (other: Int) -> Bool in other != flower }.sorted()
            if shown.bloomed.count == level.flowerCount {
                facts.append("blooms together with every flower")
            } else if others.isEmpty {
                facts.append("blooms alone")
            } else {
                facts.append("blooms together with " + names(others) + ", but not with every flower")
            }
        }
        if case .wilted(let tick, let wilted) = readout.judgement, wilted == flower, tick <= wantedTick {
            facts.append(tick == wantedTick ? "wilts" : "wilted at tick \(tick)")
        }
        facts.append("lone blooms \(shown.lone[flower]) of \(level.stamina[flower])")
        var parts: [String] = [facts.joined(separator: ", "), tickHead(wantedTick, level: level)]
        for link in 0..<level.linkCount {
            let nudge: String = " +\(level.linkNudge[link])"
            if level.linkFrom[link] == flower { parts.append("pollen to flower \(level.linkTo[link])" + nudge) }
            if level.linkTo[link] == flower { parts.append("pollen from flower \(level.linkFrom[link])" + nudge) }
        }
        return parts.joined(separator: "; ")
    }

    /// The reading of a tick: "tick 3 of 5, reached by slot 2, next slot 3; flower 0 blooms alone; flower 0 wilts".
    ///
    /// Tick 0 has no "reached by"; at tick H "no slot acts next". Blooms are "no flower blooms", "flower k blooms
    /// alone", "all flowers bloom together" or "flowers 0 and 2 bloom together, but not with every flower". The wilt is
    /// that of the judgement and stands at its own tick only.
    ///
    /// Range: "" for a tick outside 0 … H. Cost: one readout. Deterministic.
    public static func timeValue(_ tick: Int, level: PhaseGardenLevel, gusts: GustLoop) -> String {
        guard tick >= 0, tick <= level.horizon else { return "" }
        let readout: BloomReadout = PhaseGardenRun.readout(level, gusts)
        guard readout.ticks.indices.contains(tick) else { return "" }
        let bloomed: [Int] = readout.ticks[tick].bloomed.sorted()
        var parts: [String] = [tickHead(tick, level: level)]
        if bloomed.isEmpty {
            parts.append("no flower blooms")
        } else if bloomed.count == level.flowerCount {
            parts.append("all flowers bloom together")
        } else if bloomed.count == 1 {
            parts.append(names(bloomed) + " blooms alone")
        } else {
            parts.append(names(bloomed) + " bloom together, but not with every flower")
        }
        if case .wilted(let wilt, let flower) = readout.judgement, wilt == tick {
            parts.append("flower \(flower) wilts")
        }
        return parts.joined(separator: "; ")
    }

    /// "Calm" for 0, "Blow on flower k" for k + 1: button text and name of the element's action.
    ///
    /// Range: any wind; one below 0 reads as calm. Cost: O(1). Deterministic.
    public static func windAction(_ wind: Int) -> String {
        wind <= 0 ? "Calm" : "Blow on flower \(wind - 1)"
    }

    /// The slot that acts next at `tick`, t mod L. Range: nil at the horizon and outside 0 … H. Cost: O(1).
    /// Deterministic.
    public static func nextSlot(tick: Int, level: PhaseGardenLevel) -> Int? {
        tick >= 0 && tick < level.horizon ? tick % level.loop : nil
    }

    /// The slot that led to `tick`, (t − 1) mod L. Range: nil at 0 and outside 0 … H. Cost: O(1). Deterministic.
    public static func reachedBy(tick: Int, level: PhaseGardenLevel) -> Int? {
        tick > 0 && tick <= level.horizon ? (tick - 1) % level.loop : nil
    }

    /// "All flowers bloom together at tick t", "Flower k wilts at tick t" or "The flowers do not bloom together and
    /// hold in time"; ``impossibleText`` for an impossible judgement.
    ///
    /// Range: any judgement of `level`. Cost: O(1). Deterministic.
    public static func verdictText(_ judgement: BloomJudgement, level: PhaseGardenLevel) -> String {
        switch judgement {
        case .synced(let tick): return "All flowers bloom together at tick \(tick)"
        case .wilted(let tick, let flower): return flowerLabel(flower) + " wilts at tick \(tick)"
        case .unsynced: return "The flowers do not bloom together and hold in time"
        case .impossible: return impossibleText
        }
    }

    // MARK: - Refusals and checks

    /// The text of a refusal, nil for `staleTick` (a caller's timing fault). `play` is the unchanged play:
    ///   - levelEnded: ``impossibleText`` after an impossible play, else the shared `SceneAnnouncements.finished`;
    ///   - unknownSlot, unknownFlower: the shared "That move is not possible";
    ///   - lockedSlot: "Slot s is locked"; unchanged: "Slot s is already calm" or "Slot s already blows on flower k";
    ///     the shared text when `action` names no slot or wind of the level;
    ///   - budgetExhausted, nothingToUndo, nothingToRedo: the shared texts.
    ///
    /// Range: every reason. Cost: O(length of the ids). Deterministic.
    public static func refusalText(_ reason: ActionRejected.Reason, action: PhaseGardenAction?,
                                   play: PhaseGardenPlay) -> String? {
        switch reason {
        case .levelEnded:
            if case .impossible = play.outcome { return impossibleText }
            return SceneAnnouncements.finished
        case .staleTick:
            return nil
        case .unknownSlot, .unknownFlower:
            return SceneAnnouncements.notPossible
        case .lockedSlot:
            guard case .setGust(let id, _, _)? = action, let slot = PhaseGardenRun.slot(play.level, id: id) else {
                return SceneAnnouncements.notPossible
            }
            return slotLabel(slot) + " is locked"
        case .unchanged:
            guard case .setGust(let id, let flower, _)? = action, let slot = PhaseGardenRun.slot(play.level, id: id),
                  let wind = PhaseGardenRun.value(play.level, flowerID: flower) else {
                return SceneAnnouncements.notPossible
            }
            return slotLabel(slot) + (wind == 0 ? " is already calm" : " already blows on flower \(wind - 1)")
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The texts after a check: `SceneAnnouncements.finished` when solved, ``impossibleText`` when impossible, else
    /// "Not solved yet" and the verdict; none for an open play.
    ///
    /// Range: any outcome. Cost: O(1). Deterministic.
    static func checkTexts(_ outcome: PhaseGardenPlay.Outcome, level: PhaseGardenLevel) -> [String] {
        switch outcome {
        case .open: return []
        case .solved: return [SceneAnnouncements.finished]
        case .impossible: return [impossibleText]
        case .failedCommit(let judgement): return [unsolvedText, verdictText(judgement, level: level)]
        }
    }

    /// "Slot s is calm" or "Slot s blows on flower k", after an accepted edit. Range: a slot of the level. Cost:
    /// O(loop). Deterministic.
    static func editText(_ slot: Int, level: PhaseGardenLevel, gusts: GustLoop) -> String {
        let wind: Int = self.wind(of: slot, level: level, gusts: gusts)
        return slotLabel(slot) + (wind == 0 ? " is calm" : " blows on flower \(wind - 1)")
    }

    // MARK: - Helpers

    /// What a tap on slot `slot`, its button and a selecting key announce: label and value, "Slot 0 calm, next".
    ///
    /// Range: nil for a slot the level does not have. Cost: O(loop). Deterministic.
    static func slotReading(_ slot: Int, level: PhaseGardenLevel, gusts: GustLoop, wantedTick: Int) -> String? {
        let value: String = slotValue(slot, level: level, gusts: gusts, wantedTick: wantedTick)
        return value.isEmpty ? nil : slotLabel(slot) + " " + value
    }

    /// What a tap on flower `flower` or one of its beads, F and `activate` announce: label and value.
    ///
    /// Range: nil for a flower the level does not have. Cost: one readout. Deterministic.
    static func flowerReading(_ flower: Int, level: PhaseGardenLevel, gusts: GustLoop, wantedTick: Int) -> String? {
        let value: String = flowerValue(flower, level: level, gusts: gusts, wantedTick: wantedTick)
        return value.isEmpty ? nil : flowerLabel(flower) + " " + value
    }

    /// The value of the wind loop's element: the selected slot's reading, else "no slot selected". Cost: O(loop).
    /// Deterministic.
    static func loopValue(_ selection: BloomSelection?, level: PhaseGardenLevel, gusts: GustLoop,
                          wantedTick: Int) -> String {
        guard case .slot(let slot, _)? = selection else { return noSlotText }
        return slotReading(slot, level: level, gusts: gusts, wantedTick: wantedTick) ?? noSlotText
    }

    /// The wind of slot `slot`: 0 calm, k + 1 flower k; a missing or unknown value counts as calm, as in the run.
    /// Cost: O(1). Deterministic.
    static func wind(of slot: Int, level: PhaseGardenLevel, gusts: GustLoop) -> Int {
        guard gusts.values.indices.contains(slot) else { return 0 }
        let value: Int = gusts.values[slot]
        return value > 0 && value <= level.flowerCount ? value : 0
    }

    /// The loop of `play` when it plays `level`, else the level's start. Cost: O(level). Deterministic.
    static func shownGusts(_ play: PhaseGardenPlay?, level: PhaseGardenLevel) -> GustLoop {
        guard let play, play.level == level else { return level.startGusts }
        return play.gusts
    }

    /// "Slot s". Cost: O(1). Deterministic.
    private static func slotLabel(_ slot: Int) -> String { "Slot \(slot)" }

    /// "Flower k". Cost: O(1). Deterministic.
    private static func flowerLabel(_ flower: Int) -> String { "Flower \(flower)" }

    /// "calm" or "f k", the short name of a wind on a button. Cost: O(1). Deterministic.
    private static func windTitle(_ wind: Int) -> String { wind == 0 ? "calm" : "f \(wind - 1)" }

    /// The shape of the flower a wind blows on; none for calm. Cost: O(1). Deterministic.
    private static func symbols(_ wind: Int) -> [String] {
        shapes.indices.contains(wind - 1) ? [shapes[wind - 1]] : []
    }

    /// "tick 3 of 5, reached by slot 2, next slot 3". Cost: O(1). Deterministic.
    private static func tickHead(_ tick: Int, level: PhaseGardenLevel) -> String {
        var head: String = "tick \(tick) of \(level.horizon)"
        if let slot = reachedBy(tick: tick, level: level) { head += ", reached by slot \(slot)" }
        if let slot = nextSlot(tick: tick, level: level) { return head + ", next slot \(slot)" }
        return head + ", no slot acts next"
    }

    /// "flower 0", "flowers 0 and 2" or "flowers 0, 1 and 3". Range: at least one flower. Cost: O(flowers).
    /// Deterministic.
    private static func names(_ flowers: [Int]) -> String {
        guard let last = flowers.last else { return "" }
        guard flowers.count > 1 else { return "flower \(last)" }
        let head: String = flowers.dropLast().map { (flower: Int) -> String in "\(flower)" }.joined(separator: ", ")
        return "flowers " + head + " and \(last)"
    }
}
