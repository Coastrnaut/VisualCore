// ColorVaultsInputMap — feature R03-G16-06 T-R03G1606-014, 021, 024, 027 (agent C) (FR-R03G1606-004, 007 … 010;
// SC-R03G1606-004, 005; spec §Replay, invalid actions, UI and limits (refusal table, after-accepted texts); research
// D7, D10; data-model.md §VaultInputSettings, §VaultKeyCommand, §Accessibility elements, §Readings; contract
// specs/r03-g16-06-touch-and-spatial-interaction/contracts/interaction.md §ColorVaultsScene). The settings, the
// non-touch key table and the fixed English text table of the controller:
//   - `VaultInputSettings` and `VaultInputError`: step travel, touch radius and highlight gain within the shared
//     `SceneInputRanges`, refused with the reason code "r3-g16.input";
//   - `VaultKeyCommand`, the closed set of keyboard and accessibility commands, and its key table as plain data
//     (`SceneKeyBinding` rows; the iOS input view maps them to `UIKeyCommand`s): Tab / ⇧Tab the next or previous gate
//     (1 … n − 1, pinned included), C / ⇧C the next or previous room (0 … n − 1), → / ← a turn +1 / −1 of the selected
//     gate, Escape clear, ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset view (11 kinds, 12 rows); the five
//     history rows come from the shared `SceneHistoryCommandMap`;
//   - `controls(level:play:)`: one adjustable control per gate (id 200 + k) — pinned gates too, so an adjustment can
//     answer — and one static control per room (id 100 + c, since R03-G16-07 with the hint of its open target), each with the custom actions Undo, Redo, Restart, Check;
//     the shared "Reset view" is the scene container's;
//   - the readings of FR-R03G1606-004 from `ColorVaultsField.readout` and `HueStep.name`, parts joined by ", ": a
//     gate's announced reading is its label, " " and its value; a room's is its label, ", " and its value;
//   - `refusalText`, `blockedText`, `commitText` and `endedText`: the spec's refusal table and after-accepted texts on
//     the shared `SceneAnnouncements` (`staleTick`: no text), with the game's own "No setting lights this vault" for an
//     impossible level.
// The extension at the end holds the controller's one path for keys and accessibility actions (`command`,
// `accessibility`); its touch paths are in ColorVaultsInteraction.swift.
// Pure and deterministic: no clock, no randomness, no UIKit.
import ColorVaultsCore
import VisualCoreMath
import VisualCoreScenes

/// Why an input setting was refused. Every case carries the reason code "r3-g16.input".
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum VaultInputError: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: "r3-g16.input". Range: fixed. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g16.input" }
}

/// The tunable values of the interaction (data-model.md §VaultInputSettings).
///
/// Range: `stepTravel` 8 … 64 points of arc (or screen x) per step, `touchRadius` 22 … 44 points, `highlightGain`
/// 0.0 … 1.0 (the shared `SceneInputRanges`); every value finite. Cost: O(1). Deterministic.
public struct VaultInputSettings: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let standard: VaultInputSettings = VaultInputSettings(unchecked: 24, touchRadius: 22,
                                                                        highlightGain: 0.5)

    /// Sweep travel per step, points of arc round the gate's ring or of screen x. Range: 8 … 64. Cost: O(1).
    /// Deterministic.
    public let stepTravel: Double
    /// The picker's screen fallback radius, the twist's minimum extent and the near-centre radius, points. Range:
    /// 22 … 44. Cost: O(1). Deterministic.
    public let touchRadius: Double
    /// The emission added to the selected gate or room, as a factor of its role colour. Range: 0.0 … 1.0. Cost: O(1).
    /// Deterministic.
    public let highlightGain: Double

    /// Validated settings through the shared `SceneInputRanges.firstRefusal` over the fields stepTravel, touchRadius,
    /// highlightGain in that order.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``VaultInputError/setting(name:value:)`` for the first value that is not finite or outside its range.
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(VaultInputError) {
        let refused: (name: String, value: Double)? = SceneInputRanges.firstRefusal([
            (name: "stepTravel", value: stepTravel, range: SceneInputRanges.stepTravel),
            (name: "touchRadius", value: touchRadius, range: SceneInputRanges.touchRadius),
            (name: "highlightGain", value: highlightGain, range: SceneInputRanges.highlightGain),
        ])
        if let refused { throw .setting(name: refused.name, value: refused.value) }
        self.init(unchecked: stepTravel, touchRadius: touchRadius, highlightGain: highlightGain)
    }

    /// Settings without checks. Range: only constants known to be in range. Cost: O(1). Deterministic.
    private init(unchecked stepTravel: Double, touchRadius: Double, highlightGain: Double) {
        self.stepTravel = stepTravel
        self.touchRadius = touchRadius
        self.highlightGain = highlightGain
    }
}

/// The keyboard and accessibility commands of Color Vaults (research D7, data-model.md §VaultKeyCommand).
///
/// Range: eleven kinds; `turn(direction:)` carries +1 or −1 from the table (any other direction sends nothing).
/// Cost: O(1). Deterministic.
public enum VaultKeyCommand: Sendable, Equatable {
    /// Select the next gate (Tab): chambers 1 … n − 1, pinned gates included, wrapping; from no gate selected, gate 1.
    case nextGate
    /// Select the previous gate (Shift-Tab), wrapping; from no gate selected, the last gate.
    case previousGate
    /// Select the next room (C): chambers 0 … n − 1, wrapping; from no room selected, the outer vault.
    case nextRoom
    /// Select the previous room (Shift-C), wrapping; from no room selected, the last chamber.
    case previousRoom
    /// Turn the selected gate by `direction` (→ +1, ← −1; the accessibility increment and decrement of a gate).
    case turn(direction: Int)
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

/// The key table, the accessibility controls and the fixed texts of Color Vaults (see the file header).
///
/// Range: see each member. Cost: at most one readout, O(chambers²), per text. Deterministic: equal inputs give equal
/// results on every platform.
public enum ColorVaultsInputMap {
    /// The text of a turn with no gate selected (FR-R03G1606-007): "Select a gate first".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let selectGateFirst: String = "Select a gate first"
    /// The ended-level and commit text of an impossible level: "No setting lights this vault".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let impossibleText: String = "No setting lights this vault"
    /// What joins the parts of a reading: ", ". Range: fixed. Cost: O(1). Deterministic.
    static let separator: String = ", "
    /// The head of an unmatched commit's text: "Not solved yet — " (U+2014). Range: fixed. Cost: O(1). Deterministic.
    static let unsolvedHead: String = "Not solved yet \u{2014} "

    /// The five history commands of the shared kit: undo, redo, restart, check and reset view; their key rows ⌘Z,
    /// ⇧⌘Z, ⌘R, Space and 0 end ``bindings``; `command(for:)` maps the accessibility actions and `title(of:)` gives
    /// their shared key titles.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let history: SceneHistoryCommandMap<VaultKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The key table (research D7), 12 rows: Tab, ⇧Tab, C, ⇧C, →, ←, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0. Inputs are "\t",
    /// "c", `SceneKeyInput.rightArrow`, `.leftArrow`, `.escape`, "z", "r", " " and "0".
    ///
    /// Range: 12 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<VaultKeyCommand>] = {
        let rows: [SceneKeyBinding<VaultKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextGate),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousGate),
            SceneKeyBinding(input: "c", modifiers: [], command: .nextRoom),
            SceneKeyBinding(input: "c", modifiers: [.shift], command: .previousRoom),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .turn(direction: 1)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .turn(direction: -1)),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)`).
    ///
    /// Range: any input. Cost: O(table rows) = O(12). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> VaultKeyCommand? {
        SceneKeyBinding<VaultKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    // MARK: - Accessibility controls

    /// The accessibility controls (FR-R03G1606-008, data-model.md §Accessibility elements), in this order:
    ///   - per gate k = 1 … n − 1: id 200 + k, label ``gateLabel(_:)``, value ``gateValue(_:level:setting:)``,
    ///     `.adjustable` (a pinned gate too: an adjustment answers with its cue and text);
    ///   - per room c = 0 … n − 1: id 100 + c, label ``roomLabel(_:)``, value ``roomValue(_:level:setting:)``,
    ///     `.staticElement`.
    /// A room whose target does not hold carries what it needs as its hint (R03-G16-07,
    /// `VaultGuideFeedback.roomHint(_:readout:)`); a gate has none.
    ///
    /// Every control has the actions "Undo", "Redo", "Restart", "Check". The values read the play's setting when the
    /// play is of `level`, else the level's start setting. The shared "Reset view" is the scene container's own
    /// element, not listed here.
    ///
    /// Range: at most 11 + 12 controls. Cost: one readout, O(chambers²), for all of them. Deterministic.
    public static func controls(level: ColorVaultsLevel, play: ColorVaultsPlay) -> [ObjectControl] {
        let shared: [String] = SceneHistoryCommand.actionNames
        let ofLevel: Bool = play.level == level && ColorVaultsPuzzle(level: level).isBoard(play.setting)
        let readout: VaultReadout = ColorVaultsField.readout(level, ofLevel ? play.setting : level.startSetting)
        var list: [ObjectControl] = []
        for record in readout.gates {
            let gate: Int = record.chamber
            if let control = try? ObjectControl(id: ColorVaultsPicking.gateBase + gate, label: gateLabel(gate),
                                                value: gateValue(gate, readout: readout), kind: .adjustable,
                                                actions: shared) {
                list.append(control)
            }
        }
        for chamber in readout.chambers.indices {
            if let control = try? ObjectControl(id: ColorVaultsPicking.floorBase + chamber, label: roomLabel(chamber),
                                                value: roomValue(chamber, readout: readout), kind: .staticElement,
                                                actions: shared,
                                                hint: VaultGuideFeedback.roomHint(chamber, readout: readout)) {
                list.append(control)
            }
        }
        return list
    }

    // MARK: - Readings

    /// The label of gate `gate` (FR-R03G1606-008): "Gate <k>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func gateLabel(_ gate: Int) -> String {
        "Gate \(gate)"
    }

    /// The value of gate `gate` at `setting` (FR-R03G1606-004, research D10), parts joined by ", ":
    ///   - "into chamber <k>: shift <s>";
    ///   - "pointer on <hue name>", the hue chamber k shows;
    ///   - "clear glass" (width 0) or "filter of <w> hues from hue <a>" ("1 hue" for w = 1);
    ///   - "no light reaches it" (the parent room is dark), "passes light" (chamber k is lit) or "absorbs this hue,
    ///     chamber <k> is dark";
    ///   - "turnable" or "pinned".
    /// The announced reading is ``gateLabel(_:)``, " " and this value. A gate the level does not have gives "".
    ///
    /// Example: "into chamber 1: shift 3, pointer on hue 6 (square, one mark), clear glass, passes light, turnable".
    ///
    /// Range: any index and setting. Cost: one readout, O(chambers²). Deterministic.
    public static func gateValue(_ gate: Int, level: ColorVaultsLevel, setting: VaultSetting) -> String {
        gateValue(gate, readout: ColorVaultsField.readout(level, setting))
    }

    /// The label of room `chamber` (FR-R03G1606-008): "Outer vault" for chamber 0, else "Chamber <c>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func roomLabel(_ chamber: Int) -> String {
        chamber == 0 ? "Outer vault" : "Chamber \(chamber)"
    }

    /// The value of room `chamber` at `setting` (FR-R03G1606-004, research D10), parts joined by ", ":
    ///   - "inside chamber <p>" (left out for the outer vault, which has no parent);
    ///   - the hue name, then "lit" or "dark";
    ///   - "no target", or "target <hue name>" then "holds" or "astray", or "target dark" then "holds" or "leaks";
    ///   - "clashes with chamber <b>" for each clashing wall the room is part of, in wall order.
    /// The announced reading is ``roomLabel(_:)``, ", " and this value. A room the level does not have gives "".
    ///
    /// Example: "inside chamber 2, hue 7 (square, two marks), lit, target dark, leaks".
    ///
    /// Range: any index and setting. Cost: one readout, O(chambers²). Deterministic.
    public static func roomValue(_ chamber: Int, level: ColorVaultsLevel, setting: VaultSetting) -> String {
        roomValue(chamber, readout: ColorVaultsField.readout(level, setting))
    }

    /// The reading of a clash bar (FR-R03G1606-004; read, never selected): "Clash: chambers <a> and <b> are both lit
    /// <hue name>", `wall` being the snapshot record [a, b]. "" for a wall that does not clash at `setting`, so the
    /// text can never contradict the judgement.
    ///
    /// Example: "Clash: chambers 0 and 1 are both lit hue 3 (triangle, one mark)".
    ///
    /// Range: any wall and setting. Cost: one readout, O(chambers²). Deterministic.
    public static func clashText(_ wall: [Int], level: ColorVaultsLevel, setting: VaultSetting) -> String {
        guard let words = clashWords(wall, readout: ColorVaultsField.readout(level, setting)) else { return "" }
        return "Clash: " + words
    }

    // MARK: - Refusal, commit and ended texts

    /// The announcement of a refusal (the spec's fixed table), or nil for `staleTick` (a caller timing fault):
    ///   - levelEnded: ``endedText(_:)`` of the play's outcome;
    ///   - unknownGate, badDirection: `SceneAnnouncements.notPossible`;
    ///   - pinnedGate: ``blockedText(_:)`` of the action's gate (without a gate of the play's level, the shared "not
    ///     possible" text);
    ///   - budgetExhausted: `SceneAnnouncements.noMovesLeft`; nothingToUndo, nothingToRedo: the shared texts.
    ///
    /// Range: every reason. Cost: O(length of the gate id). Deterministic.
    public static func refusalText(_ reason: ActionRejected.Reason, action: ColorVaultsAction?,
                                   play: ColorVaultsPlay) -> String? {
        switch reason {
        case .levelEnded:
            return endedText(play.outcome)
        case .staleTick:
            return nil
        case .unknownGate, .badDirection:
            return SceneAnnouncements.notPossible
        case .pinnedGate:
            guard case .turn(let id, _, _)? = action,
                  let gate = ColorVaultsField.control(play.level, id: id) else {
                return SceneAnnouncements.notPossible
            }
            return blockedText(gate)
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The text of a blocked drag or adjustment of a pinned gate, equal to the rules' `pinnedGate` refusal text (User
    /// Story 2): "Gate <k> is pinned".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func blockedText(_ gate: Int) -> String {
        gateLabel(gate) + " is pinned"
    }

    /// The announcement after an accepted commit at `setting` (spec §After an accepted action): solved → the shared
    /// solved text; impossible → "No setting lights this vault"; a failed commit by the first entry of the first list
    /// of its judgement that is not empty:
    ///   - astray: "Not solved yet — chamber <a> shows <hue name>, wants <hue name>", or "Not solved yet — chamber <a>
    ///     is dark, wants <hue name>";
    ///   - leaks: "Not solved yet — chamber <a> is lit, wants dark";
    ///   - clashes: "Not solved yet — chambers <a> and <b> are both lit <hue name>";
    /// open → nil. A failed commit judged solved or impossible (which the rules never give) reads as solved or
    /// impossible; one that names nothing the level shows at `setting` gives nil.
    ///
    /// Range: every outcome; `setting` the setting the commit judged. Cost: one readout, O(chambers²). Deterministic.
    public static func commitText(_ outcome: ColorVaultsPlay.Outcome, level: ColorVaultsLevel,
                                  setting: VaultSetting) -> String? {
        switch outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.solved):
            return SceneAnnouncements.solved
        case .impossible, .failedCommit(.impossible):
            return impossibleText
        case .failedCommit(.unmatched(let astray, let leaks, let clashes)):
            let readout: VaultReadout = ColorVaultsField.readout(level, setting)
            if let chamber = astray.first {
                guard readout.chambers.indices.contains(chamber),
                      case .hue(let wanted) = readout.chambers[chamber].target else { return nil }
                let room: VaultChamberReadout = readout.chambers[chamber]
                let state: String = room.isLit ? "shows " + room.hue.name : "is dark"
                return unsolvedHead + "chamber \(chamber) " + state + ", wants " + wanted.name
            }
            if let chamber = leaks.first {
                guard readout.chambers.indices.contains(chamber), readout.chambers[chamber].isLit else { return nil }
                return unsolvedHead + "chamber \(chamber) is lit, wants dark"
            }
            guard let wall = clashes.first, let words = clashWords(wall, readout: readout) else { return nil }
            return unsolvedHead + words
        }
    }

    /// The ended-level text: "No setting lights this vault" for an impossible play; otherwise the shared
    /// `SceneAnnouncements.levelEnded(failed: false)` (Color Vaults has no failed ending: a spent budget leaves play
    /// open).
    ///
    /// Range: every outcome. Cost: O(1). Deterministic.
    public static func endedText(_ outcome: ColorVaultsPlay.Outcome) -> String {
        switch outcome {
        case .impossible: return impossibleText
        case .open, .failedCommit, .solved: return SceneAnnouncements.levelEnded(failed: false)
        }
    }

    // MARK: - Helpers

    /// ``gateValue(_:level:setting:)`` from a readout already made (the controls make one for all). Range: any index;
    /// "" for a gate the readout does not have. Cost: O(chambers). Deterministic.
    static func gateValue(_ gate: Int, readout: VaultReadout) -> String {
        guard let record = readout.gates.first(where: { (entry: VaultGateReadout) -> Bool in entry.chamber == gate }),
              readout.chambers.indices.contains(gate), let parent = readout.chambers[gate].parent,
              readout.chambers.indices.contains(parent) else { return "" }
        let room: VaultChamberReadout = readout.chambers[gate]
        let noun: String = record.filterWidth == 1 ? "hue" : "hues"
        let filter: String = record.filterWidth == 0
            ? "clear glass" : "filter of \(record.filterWidth) \(noun) from hue \(record.filterStart)"
        let light: String
        if !readout.chambers[parent].isLit {
            light = "no light reaches it"
        } else if room.isLit {
            light = "passes light"
        } else {
            light = "absorbs this hue, chamber \(gate) is dark"
        }
        let parts: [String] = ["into chamber \(gate): shift \(record.shift)", "pointer on " + room.hue.name, filter,
                               light, record.isPinned ? "pinned" : "turnable"]
        return parts.joined(separator: separator)
    }

    /// ``roomValue(_:level:setting:)`` from a readout already made. Range: any index; "" for a room the readout does
    /// not have. Cost: O(clashes). Deterministic.
    static func roomValue(_ chamber: Int, readout: VaultReadout) -> String {
        guard readout.chambers.indices.contains(chamber) else { return "" }
        let room: VaultChamberReadout = readout.chambers[chamber]
        var parts: [String] = []
        if let parent = room.parent { parts.append("inside chamber \(parent)") }
        parts.append(room.hue.name)
        parts.append(room.isLit ? "lit" : "dark")
        let holds: Bool = room.targetHolds == true
        switch room.target {
        case .none:
            parts.append("no target")
        case .hue(let wanted):
            parts.append("target " + wanted.name)
            parts.append(holds ? "holds" : "astray")
        case .dark:
            parts.append("target dark")
            parts.append(holds ? "holds" : "leaks")
        }
        for wall in readout.clashes where wall.contains(chamber) {
            for other in wall where other != chamber { parts.append("clashes with chamber \(other)") }
        }
        return parts.joined(separator: separator)
    }

    /// "chambers <a> and <b> are both lit <hue name>" of the clashing wall `wall` = [a, b], shared by the clash
    /// reading and the commit text. Range: nil for a wall that is not among the readout's clashes. Cost: O(clashes).
    /// Deterministic.
    static func clashWords(_ wall: [Int], readout: VaultReadout) -> String? {
        guard wall.count == 2, readout.clashes.contains(wall),
              readout.chambers.indices.contains(wall[0]) else { return nil }
        return "chambers \(wall[0]) and \(wall[1]) are both lit " + readout.chambers[wall[0]].hue.name
    }
}

extension ColorVaultsInteraction {
    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play and the caller's tick for any action
    /// (FR-R03G1606-007; see ``VaultKeyCommand`` for each kind).
    ///
    /// A selection command selects (discarding a pending turn on another gate) and announces the part's reading: gates
    /// cycle over 1 … n − 1, pinned included, and rooms over 0 … n − 1, through `SceneSelectionCycle` (from nothing of
    /// the kind selected, the first or the last). `.turn(direction:)` turns the selected gate: with no gate selected
    /// it announces "Select a gate first"; on a pinned gate it gives the `lockGate` cue and
    /// ``ColorVaultsInputMap/blockedText(_:)`` and sends nothing; with a play of another level it does nothing; while
    /// the level is solved or impossible it announces the ended-level text; otherwise it sends the one action of
    /// ``commitAction(gate:count:level:setting:tick:)`` (nothing for a direction other than ±1). Undo, redo, restart
    /// and check discard the pending turn and send their action. Reset view returns the orbit to the authored view of
    /// the framed aspect (camera changed when it had moved).
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(level size) for the board checks plus one reading.
    /// Deterministic.
    public mutating func command(_ command: VaultKeyCommand, play: ColorVaultsPlay,
                                 tick: Int) -> VaultInteractionOutput {
        lastState = play
        lastTick = tick
        switch command {
        case .nextGate, .previousGate:
            var current: Int? = nil
            if case .gate(let gate)? = selection { current = gate - 1 }
            guard let next = SceneSelectionCycle.next(count: level.chamberCount - 1, current: current,
                                                      forward: command == .nextGate) else { return output() }
            return read(.gate(next + 1), setting: shownSetting(play))
        case .nextRoom, .previousRoom:
            var current: Int? = nil
            if case .room(let chamber)? = selection { current = chamber }
            guard let next = SceneSelectionCycle.next(count: level.chamberCount, current: current,
                                                      forward: command == .nextRoom) else { return output() }
            return read(.room(next), setting: shownSetting(play))
        case .turn(let direction):
            guard case .gate(let gate)? = selection, ColorVaultsPicking.isGate(gate, level: level) else {
                return output(feedback: [.announce(ColorVaultsInputMap.selectGateFirst)])
            }
            if level.pinned.contains(gate) { return output(feedback: blockedFeedback(gate)) }
            guard consistent(play) else { return output() }
            if play.outcome.hasEnded {
                return output(feedback: [.announce(ColorVaultsInputMap.endedText(play.outcome))])
            }
            pending = nil
            guard let action = Self.commitAction(gate: gate, count: direction, level: level, setting: play.setting,
                                                 tick: tick) else { return output() }
            return output(actions: [action])
        case .clearSelection:
            choose(nil)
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
            let moved: Bool = session.gesture.resetView()
            return output(cameraChanged: moved)
        }
    }

    // MARK: - Accessibility

    /// Performs an accessibility action on element `id` (gate 200 + k, room 100 + c; data-model.md §Accessibility
    /// elements): a named action ("Undo", "Redo", "Restart", "Check") and the container's reset view go through
    /// ``command(_:play:tick:)`` by the shared `SceneHistoryCommandMap.command(for:)`; activate on a gate or room
    /// selects it and announces its reading; increment and decrement on a gate select it and go through
    /// ``command(_:play:tick:)`` as `.turn(direction: +1)` and `−1`, so a pinned gate answers with its cue and text.
    /// Any other action or id changes nothing.
    ///
    /// Range: any action and id. Cost: as ``command(_:play:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: ColorVaultsPlay,
                                       tick: Int) -> VaultInteractionOutput {
        lastState = play
        lastTick = tick
        if let next = ColorVaultsInputMap.history.command(for: action) {
            return command(next, play: play, tick: tick)
        }
        guard let part = elementPart(id) else { return output() }
        switch action {
        case .activate:
            return read(part, setting: shownSetting(play))
        case .increment, .decrement:
            guard case .gate = part else { return output() }
            if selection != part { choose(part) }
            return command(.turn(direction: action == .increment ? 1 : -1), play: play, tick: tick)
        case .named, .resetView:
            return output()
        }
    }

    /// The gate or room of accessibility element `id`: gate k for 200 + k, room c for 100 + c. Range: any id; nil for
    /// one the level has no gate or room for. Cost: O(1). Deterministic.
    func elementPart(_ id: Int) -> VaultSelection? {
        let gates: Int = ColorVaultsPicking.gateBase
        let rooms: Int = ColorVaultsPicking.floorBase
        if (gates..<(gates + ColorVaultsPicking.block)).contains(id) {
            return ColorVaultsPicking.isGate(id - gates, level: level) ? .gate(id - gates) : nil
        }
        if (rooms..<(rooms + ColorVaultsPicking.block)).contains(id) {
            return ColorVaultsPicking.isRoom(id - rooms, level: level) ? .room(id - rooms) : nil
        }
        return nil
    }
}
