// PhotonOrchardInputMap — feature R03-G17-06 T-R03G1706-022, 032, 042, 048 (agent C) (FR-R03G1706-004, 006 … 010;
// SC-R03G1706-004, 005; spec §Readings, §Input schema, §Replay, invalid actions, UI and limits; data-model.md
// §Elements, §Readings, §State transitions; contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md §Commands, elements, readings and settings).
// The settings, the key table, the accessibility controls and the fixed English texts of the controller:
//   - `OrchardInputSettings` and `OrchardInputError`: the shared `TwistInputSettings` and `TwistInputError` under the
//     reason code "r3-g17.input";
//   - `OrchardKeyCommand`, the closed set of thirteen command kinds, and its key table of 14 rows as plain data: Tab
//     and ⇧Tab the next and previous prism, F and ⇧F the fruits, L and ⇧L the lanterns, → and ← a turn of +1 and −1,
//     Escape clear, then ⌘Z, ⇧⌘Z, ⌘R, Space and 0 of the shared `SceneHistoryCommandMap`;
//   - `controls(level:play:)`: one adjustable control per prism (a pinned one too, so that an adjustment can answer),
//     then one static control per fruit and per lantern, each with Undo, Redo, Restart and Check. "Reset view" is the
//     scene container's action;
//   - the readings of prisms, fruits, lanterns and leaves from one `PhotonOrchardField.readout`, parts joined by ", ".
//     The spoken reading is the label, a space and the value. Hues are named by number, glyph and marks;
//   - the texts of refusals, checks and ended levels, from `SceneAnnouncements` wherever a shared text fits.
// The extension at the end is the controller's one path for keys, buttons and accessibility actions. Both functions
// first end a sweep or a press on an object (`TwistControlSession.endForCommand()`), so the release then sends and
// selects nothing. A press on empty space or on a part that only blocks is not ended: its lift still clears the
// selection.
// Pure and deterministic: no clock, no random source, no UIKit.
import PhotonOrchardCore
import VisualCoreMath
import VisualCoreScenes

/// Photon Orchard's tag of the shared twist input settings. Range: never instantiated. Cost: O(1). Deterministic.
public enum OrchardInputGame: TwistInputGame {
    /// "r3-g17.input". Range: fixed. Cost: O(1). Deterministic.
    public static var inputReasonCode: String { "r3-g17.input" }
}

/// Why an input setting was refused (the shared error with the reason code "r3-g17.input"). Range: one case naming the
/// setting and its value. Cost: O(1). Deterministic.
public typealias OrchardInputError = TwistInputError<OrchardInputGame>

/// The tunable values of the interaction (the shared settings; standard 24, 22 and 0.5). Range: step travel 8 … 64
/// points, touch radius 22 … 44 points, highlight gain 0 … 1. Cost: O(1). Deterministic.
public typealias OrchardInputSettings = TwistInputSettings<OrchardInputGame>

/// The keyboard, button and accessibility commands of Photon Orchard.
///
/// Range: thirteen kinds; `turn(direction:)` carries +1 or −1 (another direction sends nothing). Cost: O(1).
/// Deterministic.
public enum OrchardKeyCommand: Sendable, Equatable {
    /// Select the next prism (Tab), wrapping, pinned included.
    case nextPrism
    /// Select the previous prism (Shift-Tab), wrapping.
    case previousPrism
    /// Select the next fruit (F), wrapping.
    case nextFruit
    /// Select the previous fruit (Shift-F), wrapping.
    case previousFruit
    /// Select the next lantern (L), wrapping.
    case nextLantern
    /// Select the previous lantern (Shift-L), wrapping.
    case previousLantern
    /// Turn the selected prism by +1 (→) or −1 (←).
    case turn(direction: Int)
    /// Clear the selection and the pending turn (Escape).
    case clearSelection
    /// Undo (⌘Z).
    case undo
    /// Redo (⇧⌘Z).
    case redo
    /// Restart (⌘R).
    case restart
    /// Check, the rules' commit (Space).
    case check
    /// Return to the authored view (0).
    case resetView
}

/// Keys, elements, readings and texts of Photon Orchard.
///
/// Range: see each member. Cost: at most one readout per call. Deterministic: equal inputs give equal results on every
/// platform.
public enum PhotonOrchardInputMap {
    /// "Select a prism first". Range: fixed. Cost: O(1). Deterministic.
    public static let selectPrismFirst: String = "Select a prism first"
    /// "No setting ripens this orchard". Range: fixed. Cost: O(1). Deterministic.
    public static let impossibleText: String = "No setting ripens this orchard"
    /// What joins the parts of a reading: ", ". Range: fixed. Cost: O(1). Deterministic.
    static let separator: String = ", "
    /// The head of the text of a failed check: "Not solved yet — " (U+2014). Range: fixed. Cost: O(1). Deterministic.
    static let unsolvedHead: String = "Not solved yet \u{2014} "

    /// The five shared history commands mapped onto ``OrchardKeyCommand``. Range: fixed. Cost: O(1). Deterministic.
    public static let history: SceneHistoryCommandMap<OrchardKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The key table: Tab, ⇧Tab, F, ⇧F, L, ⇧L, →, ←, Escape, then the five rows of ``history``; 14 rows.
    ///
    /// Range: 14 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<OrchardKeyCommand>] = {
        let rows: [SceneKeyBinding<OrchardKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextPrism),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousPrism),
            SceneKeyBinding(input: "f", modifiers: [], command: .nextFruit),
            SceneKeyBinding(input: "f", modifiers: [.shift], command: .previousFruit),
            SceneKeyBinding(input: "l", modifiers: [], command: .nextLantern),
            SceneKeyBinding(input: "l", modifiers: [.shift], command: .previousLantern),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .turn(direction: 1)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .turn(direction: -1)),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    /// The command of a key press, nil when the table has no such row. Input and modifiers must both be equal.
    ///
    /// Range: any input. Cost: O(14). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> OrchardKeyCommand? {
        SceneKeyBinding<OrchardKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    // MARK: - Accessibility controls

    /// The accessibility controls: prisms (adjustable), fruits, lanterns (static), each with Undo, Redo, Restart and
    /// Check. Ids are the pickable ids, labels ``label(_:)`` and values ``value(_:level:setting:)`` at the play's
    /// setting (the level's start for a play of another level).
    ///
    /// Range: at most 18. Cost: one readout. Deterministic.
    public static func controls(level: PhotonOrchardLevel, play: PhotonOrchardPlay) -> [ObjectControl] {
        let ofLevel: Bool = play.level == level && PhotonOrchardPuzzle(level: level).isBoard(play.setting)
        let setting: PhotonSetting = ofLevel ? play.setting : level.startSetting
        let readout: PhotonReadout = PhotonOrchardField.readout(level, setting)
        var parts: [OrchardSelection] = []
        for prism in level.prismCells.indices { parts.append(.prism(prism)) }
        for fruit in level.fruitCells.indices { parts.append(.fruit(fruit)) }
        for lantern in level.emitterCells.indices { parts.append(.lantern(lantern)) }
        var list: [ObjectControl] = []
        for part in parts {
            guard let id = PhotonOrchardPicking.id(control(of: part), level: level) else { continue }
            var kind: ControlKind = .staticElement
            if case .prism = part { kind = .adjustable }
            if let control = try? ObjectControl(id: id, label: label(part),
                                                value: value(part, level: level, readout: readout), kind: kind,
                                                actions: SceneHistoryCommand.actionNames) {
                list.append(control)
            }
        }
        return list
    }

    // MARK: - Readings

    /// "Prism k", "Fruit i" or "Lantern e". Range: any index. Cost: O(1). Deterministic.
    public static func label(_ part: OrchardSelection) -> String {
        switch part {
        case .prism(let prism): return "Prism \(prism)"
        case .fruit(let fruit): return "Fruit \(fruit)"
        case .lantern(let lantern): return "Lantern \(lantern)"
        }
    }

    /// The reading without its label (spec §Readings), parts joined by ", ":
    ///   - prism: "at (x, y, z)", "pointing <direction>", "shift <s>", "light enters" or "no light enters",
    ///     "turnable" or "pinned";
    ///   - fruit: "at (x, y, z)", "target <hue name>", "ripe", "dark" or "bruised", "no light arrives" or "arriving
    ///     <hue names joined by " and ">" in lantern order;
    ///   - lantern: "at (x, y, z)", "sends <hue name> toward <direction>", its beam's end, "final <hue name>".
    ///
    /// Range: "" outside the level. Cost: one readout. Deterministic.
    public static func value(_ part: OrchardSelection, level: PhotonOrchardLevel,
                             setting: PhotonSetting) -> String {
        value(part, level: level, readout: PhotonOrchardField.readout(level, setting))
    }

    /// Label and value as one sentence, for example "Prism 0 at (1, 0, 0), pointing +z, shift 0, light enters,
    /// turnable".
    ///
    /// Range: nil outside the level. Cost: one readout. Deterministic.
    public static func reading(_ part: OrchardSelection, level: PhotonOrchardLevel,
                               setting: PhotonSetting) -> String? {
        guard PhotonOrchardPicking.contains(control(of: part), level: level) else { return nil }
        return label(part) + " " + value(part, level: level, setting: setting)
    }

    /// "Leaf at (x, y, z), blocks light". Range: nil outside the level. Cost: O(1). Deterministic.
    public static func leafText(_ leaf: Int, level: PhotonOrchardLevel) -> String? {
        guard PhotonOrchardPicking.contains(.leaf(leaf), level: level) else { return nil }
        return "Leaf " + position(level.leafCells[leaf]) + separator + "blocks light"
    }

    // MARK: - Refusal, check and ended texts

    /// "Prism k is pinned". Range: any index. Cost: O(1). Deterministic.
    public static func blockedText(_ prism: Int) -> String {
        label(.prism(prism)) + " is pinned"
    }

    /// The text of a refusal (spec §Replay table): the ended-level text; the shared "not possible" text for an unknown
    /// prism or a bad direction; ``blockedText(_:)`` of the action's prism; the shared texts for a spent budget and an
    /// empty undo or redo list.
    ///
    /// Range: nil for `staleTick`; `pinnedPrism` without a prism of the play's level gives the "not possible" text.
    /// Cost: O(1). Deterministic.
    public static func refusalText(_ reason: ActionRejected.Reason, action: PhotonOrchardAction?,
                                   play: PhotonOrchardPlay) -> String? {
        switch reason {
        case .levelEnded:
            return endedText(play.outcome)
        case .staleTick:
            return nil
        case .unknownPrism, .badDirection:
            return SceneAnnouncements.notPossible
        case .pinnedPrism:
            guard case .turn(let id, _, _)? = action,
                  let prism = PhotonOrchardField.control(play.level, id: id) else {
                return SceneAnnouncements.notPossible
            }
            return blockedText(prism)
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The text after a check: the shared solved text, ``impossibleText``, or "Not solved yet — " with the first entry
    /// of the first list of the judgement that is not empty: "fruit i is dark", "fruit i is bruised", "the beam of
    /// lantern e is lost".
    ///
    /// Range: nil while the outcome is open, and for a failed check that names nothing (which the rules never give).
    /// Cost: O(fruits + lanterns). Deterministic.
    public static func commitText(_ outcome: PhotonOrchardPlay.Outcome) -> String? {
        switch outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.solved):
            return SceneAnnouncements.solved
        case .impossible, .failedCommit(.impossible):
            return impossibleText
        case .failedCommit(.unripe(let dark, let bruised, let lost)):
            if let fruit = dark.first { return unsolvedHead + "fruit \(fruit) is dark" }
            if let fruit = bruised.first { return unsolvedHead + "fruit \(fruit) is bruised" }
            if let lantern = lost.first { return unsolvedHead + "the beam of lantern \(lantern) is lost" }
            return nil
        }
    }

    /// The text of a sweep on an ended level: ``impossibleText`` for an impossible play, else the shared
    /// `SceneAnnouncements.levelEnded(failed: false)`.
    ///
    /// Range: every outcome. Cost: O(1). Deterministic.
    public static func endedText(_ outcome: PhotonOrchardPlay.Outcome) -> String {
        switch outcome {
        case .impossible: return impossibleText
        case .open, .failedCommit, .solved: return SceneAnnouncements.levelEnded(failed: false)
        }
    }

    /// The highlight gain to draw: 1.0 with Increase Contrast, else the setting's. Range: 0 … 1. Cost: O(1).
    /// Deterministic.
    public static func highlightGain(_ settings: OrchardInputSettings, increaseContrast: Bool) -> Double {
        increaseContrast ? 1.0 : settings.highlightGain
    }

    // MARK: - Helpers

    /// The control a selection names. Cost: O(1). Deterministic.
    static func control(of part: OrchardSelection) -> OrchardControl {
        switch part {
        case .prism(let prism): return .prism(prism)
        case .fruit(let fruit): return .fruit(fruit)
        case .lantern(let lantern): return .lantern(lantern)
        }
    }

    /// ``value(_:level:setting:)`` from a readout of `level` already made (the controls make one for all). Range: ""
    /// outside the level. Cost: O(cells walked) for a prism, else O(arrivals). Deterministic.
    static func value(_ part: OrchardSelection, level: PhotonOrchardLevel, readout: PhotonReadout) -> String {
        guard PhotonOrchardPicking.contains(control(of: part), level: level) else { return "" }
        let parts: [String]
        switch part {
        case .prism(let prism): parts = prismParts(prism, level: level, readout: readout)
        case .fruit(let fruit): parts = fruitParts(fruit, level: level, readout: readout)
        case .lantern(let lantern): parts = lanternParts(lantern, level: level, readout: readout)
        }
        return parts.joined(separator: separator)
    }

    /// The parts of prism `prism`'s value; light enters when any beam's path holds its cell. Range: a prism of the
    /// level. Cost: O(cells walked). Deterministic.
    static func prismParts(_ prism: Int, level: PhotonOrchardLevel, readout: PhotonReadout) -> [String] {
        let shown: PrismReadout = readout.prisms[prism]
        let cell: GridPoint = PhotonOrchardSceneCompiler.gridPoint(level.prismCells[prism])
        var entered: Bool = false
        for beam in readout.beams where beam.path.contains(cell) { entered = true }
        var parts: [String] = [position(level.prismCells[prism])]
        parts.append("pointing " + shown.direction.name)
        parts.append("shift \(shown.shift)")
        parts.append(entered ? "light enters" : "no light enters")
        parts.append(shown.isPinned ? "pinned" : "turnable")
        return parts
    }

    /// The parts of fruit `fruit`'s value. Range: a fruit of the level. Cost: O(arrivals). Deterministic.
    static func fruitParts(_ fruit: Int, level: PhotonOrchardLevel, readout: PhotonReadout) -> [String] {
        let shown: FruitReadout = readout.fruits[fruit]
        var parts: [String] = [position(level.fruitCells[fruit])]
        parts.append("target " + shown.target.name)
        switch shown.state {
        case .ripe: parts.append("ripe")
        case .dark: parts.append("dark")
        case .bruised: parts.append("bruised")
        }
        var names: [String] = []
        for hue in shown.arrivals { names.append(hue.name) }
        parts.append(names.isEmpty ? "no light arrives" : "arriving " + names.joined(separator: " and "))
        return parts
    }

    /// The parts of lantern `lantern`'s value. Range: a lantern of the level. Cost: O(1). Deterministic.
    static func lanternParts(_ lantern: Int, level: PhotonOrchardLevel, readout: PhotonReadout) -> [String] {
        let beam: BeamReadout = readout.beams[lantern]
        let hue: HueStep = HueStep(wrapping: level.emitterHues[lantern])
        let axis: LatticeAxis = PhotonOrchardSceneCompiler.axis(level.emitterDirections[lantern])
        var parts: [String] = [position(level.emitterCells[lantern])]
        parts.append("sends " + hue.name + " toward " + axis.name)
        switch beam.end {
        case .fruit(let fruit): parts.append("arrives at fruit \(fruit)")
        case .out: parts.append("lost out of the orchard")
        case .leaf: parts.append("lost at a leaf")
        case .emitter: parts.append("lost at an emitter")
        case .loop: parts.append("lost in a loop")
        }
        parts.append("final " + beam.finalHue.name)
        return parts
    }

    /// A stored cell as "at (x, y, z)". Range: any list. Cost: O(1). Deterministic.
    static func position(_ cell: [Int]) -> String {
        var numbers: [String] = []
        for value in cell { numbers.append(String(value)) }
        return "at (" + numbers.joined(separator: ", ") + ")"
    }
}

extension PhotonOrchardInteraction {
    // MARK: - Commands

    /// Runs one key or button command. A running sweep or a press on an object ends first: its pending turn is
    /// discarded and the rest of that touch sends, selects and orbits nothing; a camera drag or pinch goes on.
    ///
    /// A selecting command cycles through its kind (from nothing of the kind, the first or the last), selects and
    /// announces the reading. A turn needs a selected prism ("Select a prism first"); a pinned one answers with its
    /// cue and text, also on an ended level; a turnable one on an ended level gets the ended-level text; otherwise one
    /// action is sent. Undo, redo, restart and check send their action at `tick`. Reset view returns to the authored
    /// view of the framed aspect.
    ///
    /// Range: any command; at most one action; a turn with a play of another level or a direction other than ±1 sends
    /// nothing. Cost: O(prisms) besides the level comparison, or one readout. Deterministic.
    public mutating func command(_ command: OrchardKeyCommand, play: PhotonOrchardPlay,
                                 tick: Int) -> OrchardInteractionOutput {
        session.endForCommand()
        lastState = play
        lastTick = tick
        switch command {
        case .nextPrism, .previousPrism:
            var current: Int? = nil
            if case .prism(let prism)? = selection { current = prism }
            guard let next = SceneSelectionCycle.next(count: level.prismCells.count, current: current,
                                                      forward: command == .nextPrism) else { return output() }
            return read(.prism(next), setting: shownSetting(play))
        case .nextFruit, .previousFruit:
            var current: Int? = nil
            if case .fruit(let fruit)? = selection { current = fruit }
            guard let next = SceneSelectionCycle.next(count: level.fruitCells.count, current: current,
                                                      forward: command == .nextFruit) else { return output() }
            return read(.fruit(next), setting: shownSetting(play))
        case .nextLantern, .previousLantern:
            var current: Int? = nil
            if case .lantern(let lantern)? = selection { current = lantern }
            guard let next = SceneSelectionCycle.next(count: level.emitterCells.count, current: current,
                                                      forward: command == .nextLantern) else { return output() }
            return read(.lantern(next), setting: shownSetting(play))
        case .turn(let direction):
            return turnSelected(direction, play: play, tick: tick)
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

    /// The turn command on the selected prism (see ``command(_:play:tick:)``). The pinned check comes before the ended
    /// check. Range: any direction; only ±1 sends. Cost: O(prisms) besides the level comparison. Deterministic.
    mutating func turnSelected(_ direction: Int, play: PhotonOrchardPlay, tick: Int) -> OrchardInteractionOutput {
        guard case .prism(let prism)? = selection,
              PhotonOrchardPicking.contains(.prism(prism), level: level) else {
            return output(feedback: [.announce(PhotonOrchardInputMap.selectPrismFirst)])
        }
        if level.pinned.contains(prism) { return output(feedback: blockedFeedback(prism)) }
        guard consistent(play) else { return output() }
        if play.outcome.hasEnded {
            return output(feedback: [.announce(PhotonOrchardInputMap.endedText(play.outcome))])
        }
        pending = nil
        guard let action = Self.commitAction(prism: prism, count: direction, level: level, setting: play.setting,
                                             tick: tick) else { return output() }
        return output(actions: [action])
    }

    // MARK: - Accessibility

    /// Runs one accessibility action on element `id`: activate selects and reads, an adjustment selects its prism and
    /// turns it, a named action and the container's reset view run their command. A running sweep or a press on an
    /// object ends first.
    ///
    /// Range: any action and id; an adjustment of a fruit or lantern, an unknown name and an id without a prism, fruit
    /// or lantern of the level change nothing else. Cost: as ``command(_:play:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: PhotonOrchardPlay,
                                       tick: Int) -> OrchardInteractionOutput {
        session.endForCommand()
        lastState = play
        lastTick = tick
        if let next = PhotonOrchardInputMap.history.command(for: action) {
            return command(next, play: play, tick: tick)
        }
        guard let control = PhotonOrchardPicking.control(id: id, level: level),
              let part = Self.selection(of: control) else { return output() }
        switch action {
        case .activate:
            return read(part, setting: shownSetting(play))
        case .increment, .decrement:
            guard case .prism = part else { return output() }
            if selection != part { choose(part) }
            return command(.turn(direction: action == .increment ? 1 : -1), play: play, tick: tick)
        case .named, .resetView:
            return output()
        }
    }
}
