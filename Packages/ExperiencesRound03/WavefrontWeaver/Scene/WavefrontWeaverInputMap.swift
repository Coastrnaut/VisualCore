// WavefrontWeaverInputMap — feature R03-G18-06 T-R03G1806-016, 031, 039, 043 (agent E) (FR-R03G1806-005, 007 … 009,
// 012; SC-R03G1806-003, 005; spec §Input schema, §Replay, invalid actions, UI and limits; research D10; data-model.md
// §WeaveInputSettings, §Accessibility elements; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §Input map). The settings, the key table,
// the accessibility controls and the fixed English texts of the controller:
//   - `WeaveInputSettings`: the game's own `moveFraction` round the shared `TwistInputSettings`, plus the caller's
//     increased-contrast flag; a refusal is the shared `TwistInputError` under the reason code "r3-g18.input";
//   - `WeaveKeyCommand`, the closed set of non-touch inputs, and its key table of 18 rows as plain data: Tab and ⇧Tab
//     the sources, C and ⇧C the marks, the arrows ±x and ±y, ] and [ ±z, . and , a turn of +1 and −1, Escape clear,
//     then ⌘Z, ⇧⌘Z, ⌘R, Space and 0 of the shared `SceneHistoryCommandMap`. Keys name lattice axes, so the camera does
//     not matter to them;
//   - `controls(level:play:)`: one control per source, target and forbidden cell, with the named moves of the lattice
//     where the source moves, then Undo, Redo, Restart and Check. "Reset view" is the scene container's action;
//   - the readings, from `WavefrontWeaverField` alone, parts joined by ", ", numbers and cells counted from 0 as in
//     the Core's texts, never a colour. The spoken reading is the label, a space and the value;
//   - the texts of refusals, checks and ended plays, from `SceneAnnouncements` wherever a shared text fits. The rules
//     refuse undo and restart after the end, so the solved text is `SceneAnnouncements.finished`.
// The extension at the end is the controller's one path for keys, buttons and accessibility actions. Both functions
// first end a carry or a press on an object (`CarrySession.forget()`), so the rest of that touch sends, selects,
// clears and announces nothing; a camera drag goes on.
// Pure and deterministic: no clock, no random source, no UIKit.
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore

/// The tag of this game's input settings; its reason code is "r3-g18.input".
///
/// Range: no cases, never made. Cost: none. Deterministic.
public enum WeaveInputGame: TwistInputGame {
    /// "r3-g18.input". Range: fixed. Cost: O(1). Deterministic.
    public static var inputReasonCode: String { "r3-g18.input" }
}

/// A refused input setting: `setting(name:value:)`, the shared error of the twist settings.
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public typealias WeaveInputError = TwistInputError<WeaveInputGame>

/// The checked input settings.
///
/// Range: `moveFraction` 0.25 … 1, step travel 8 … 64 points, touch radius 22 … 44 points, highlight gain 0 … 1; every
/// value finite. Cost: O(1). Deterministic.
public struct WeaveInputSettings: Sendable, Equatable {
    /// The range of `moveFraction`: 0.25 … 1. Cost: O(1). Deterministic.
    public static let moveFractionRange: ClosedRange<Double> = 0.25...1
    /// 0.5, 24, 22, 0.5, no increased contrast. Range: fixed. Cost: O(1). Deterministic.
    public static let standard: WeaveInputSettings = WeaveInputSettings(unchecked: 0.5, twist: .standard,
                                                                        increasedContrast: false)
    /// The share of the drawn step a drag must cover. Range: 0.25 … 1. Cost: O(1).
    public let moveFraction: Double
    /// The three shared values, checked by `TwistInputSettings`. Range: see there. Cost: O(1).
    public let twist: TwistInputSettings<WeaveInputGame>
    /// Points of arc or of screen x per dial step; read from `twist`. Range: 8 … 64. Cost: O(1).
    public var stepTravel: Double { twist.stepTravel }
    /// Points of the near-miss fallback; read from `twist`. Range: 22 … 44. Cost: O(1).
    public var touchRadius: Double { twist.touchRadius }
    /// The highlight gain without increased contrast; read from `twist`. Range: 0 … 1. Cost: O(1).
    public var highlightGain: Double { twist.highlightGain }
    /// The caller's increased-contrast flag. Range: Bool. Cost: O(1).
    public let increasedContrast: Bool

    /// Checked settings; the first refused field, in this order, is named (`moveFraction`, then those of `twist`).
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: `WeaveInputError.setting(name:value:)` for the first value not finite or outside its range.
    public init(moveFraction: Double = 0.5, stepTravel: Double = 24, touchRadius: Double = 22,
                highlightGain: Double = 0.5, increasedContrast: Bool = false) throws(WeaveInputError) {
        let refused: (name: String, value: Double)? = SceneInputRanges.firstRefusal([
            (name: "moveFraction", value: moveFraction, range: Self.moveFractionRange),
        ])
        if let refused { throw .setting(name: refused.name, value: refused.value) }
        let twist: TwistInputSettings<WeaveInputGame> = try TwistInputSettings<WeaveInputGame>(
            stepTravel: stepTravel, touchRadius: touchRadius, highlightGain: highlightGain)
        self.init(unchecked: moveFraction, twist: twist, increasedContrast: increasedContrast)
    }

    /// Settings whose `moveFraction` is known to be in range. Cost: O(1).
    private init(unchecked moveFraction: Double, twist: TwistInputSettings<WeaveInputGame>,
                 increasedContrast: Bool) {
        self.moveFraction = moveFraction
        self.twist = twist
        self.increasedContrast = increasedContrast
    }

    /// The gain to draw with: 1 with increased contrast, else `highlightGain`. Range: 0 … 1. Cost: O(1).
    /// Deterministic.
    public var drawnGain: Double { increasedContrast ? 1 : highlightGain }
}

/// The closed set of non-touch inputs.
///
/// Range: twelve kinds; `turn(direction:)` carries +1 or −1 (another direction sends nothing). Cost: O(1).
/// Deterministic.
public enum WeaveKeyCommand: Sendable, Equatable {
    /// The next or previous source, wrapping, fixed ones included.
    case nextSource, previousSource
    /// The next or previous mark, targets first.
    case nextMark, previousMark
    /// Moves the selected source one cell along the axis.
    case move(LatticeAxis)
    /// Turns the selected source's dial by ±1.
    case turn(direction: Int)
    /// Clears the selection and any pending step.
    case clearSelection
    /// The shared history commands.
    case undo, redo, restart, check, resetView
}

/// Keys, accessibility controls, readings and texts: one fixed English table. Pure.
///
/// Range: see each member. Cost: at most one judgement per call. Deterministic: equal inputs give equal results on
/// every platform.
public enum WavefrontWeaverInputMap {
    /// "Select a source first". Range: fixed. Cost: O(1). Deterministic.
    public static let selectSourceFirst: String = "Select a source first"
    /// "This lattice has one layer". Range: fixed. Cost: O(1). Deterministic.
    public static let oneLayer: String = "This lattice has one layer"
    /// "No arrangement draws this contour". Range: fixed. Cost: O(1). Deterministic.
    public static let impossibleText: String = "No arrangement draws this contour"
    /// What joins the parts of a reading: ", ". Range: fixed. Cost: O(1). Deterministic.
    static let separator: String = ", "
    /// The head of a failed check's text: "Not solved yet — " (U+2014). Range: fixed. Cost: O(1). Deterministic.
    static let unsolvedHead: String = "Not solved yet \u{2014} "

    /// The shared history map: its rows end ``bindings``, `command(for:)` maps the accessibility actions and
    /// `title(of:)` gives the shared key titles. Range: fixed. Cost: O(1). Deterministic.
    public static let history: SceneHistoryCommandMap<WeaveKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The key table of FR-R03G1806-008, the shared history rows last.
    ///
    /// Range: 18 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<WeaveKeyCommand>] = {
        let rows: [SceneKeyBinding<WeaveKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextSource),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousSource),
            SceneKeyBinding(input: "c", modifiers: [], command: .nextMark),
            SceneKeyBinding(input: "c", modifiers: [.shift], command: .previousMark),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .move(.plusX)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .move(.minusX)),
            SceneKeyBinding(input: SceneKeyInput.upArrow, modifiers: [], command: .move(.plusY)),
            SceneKeyBinding(input: SceneKeyInput.downArrow, modifiers: [], command: .move(.minusY)),
            SceneKeyBinding(input: "]", modifiers: [], command: .move(.plusZ)),
            SceneKeyBinding(input: "[", modifiers: [], command: .move(.minusZ)),
            SceneKeyBinding(input: ".", modifiers: [], command: .turn(direction: 1)),
            SceneKeyBinding(input: ",", modifiers: [], command: .turn(direction: -1)),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    /// The command of a key press, or nil. Matching is exact: `input` and every modifier flag must equal a row.
    ///
    /// Range: any input. Cost: O(keys) = O(18). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> WeaveKeyCommand? {
        SceneKeyBinding<WeaveKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    /// The name of a move: "Move right", "Move left", "Move back", "Move forward", "Move up", "Move down" for +x, −x,
    /// +y, −y, +z, −z. Range: every axis. Cost: O(1). Deterministic.
    public static func moveName(_ axis: LatticeAxis) -> String {
        switch axis {
        case .plusX: return "Move right"
        case .minusX: return "Move left"
        case .plusY: return "Move back"
        case .minusY: return "Move forward"
        case .plusZ: return "Move up"
        case .minusZ: return "Move down"
        }
    }

    /// The directions the lattice has: both of every axis longer than one cell, +x, −x, +y, −y, +z, −z.
    ///
    /// Range: 2, 4 or 6 axes. Cost: O(1). Deterministic.
    public static func directions(_ level: WavefrontWeaverLevel) -> [LatticeAxis] {
        let box: GridPoint = level.latticeSize
        var axes: [LatticeAxis] = []
        if box.x > 1 { axes += [.plusX, .minusX] }
        if box.y > 1 { axes += [.plusY, .minusY] }
        if box.z > 1 { axes += [.plusZ, .minusZ] }
        return axes
    }

    // MARK: - Accessibility controls

    /// One element per source (100 + k), target (400 + i) and forbidden cell (500 + i) with its reading, in this order.
    /// A source whose dial turns is `.adjustable`, another source a `.button`, a mark a `.staticElement`. A movable
    /// source offers the named moves of ``directions(_:)``; every element then offers Undo, Redo, Restart and Check.
    /// The values read the play's state when the play is of `level`, else the level's start.
    ///
    /// Range: at most 4 + 16 controls. Cost: O(objects · sources). Deterministic.
    public static func controls(level: WavefrontWeaverLevel, play: WavefrontWeaverPlay) -> [ObjectControl] {
        let shared: [String] = SceneHistoryCommand.actionNames
        let moves: [String] = directions(level).map(moveName)
        let state: WeaveState = play.level == level ? play.state : level.startState
        var list: [ObjectControl] = []
        func add(_ id: Int, _ part: WeaveSelection, _ kind: ControlKind, _ actions: [String]) {
            let text: String = value(part, level: level, state: state)
            if let control = try? ObjectControl(id: id, label: label(part), value: text, kind: kind,
                                                actions: actions) {
                list.append(control)
            }
        }
        for source in level.sourceCells.indices {
            add(WavefrontWeaverPicking.bodyBase + source, .source(source),
                level.locked.contains(source) ? .button : .adjustable,
                level.anchored.contains(source) ? shared : moves + shared)
        }
        for target in level.targetCells.indices {
            add(WavefrontWeaverPicking.targetBase + target, .mark(.target(target)), .staticElement, shared)
        }
        for cell in level.forbiddenCells.indices {
            add(WavefrontWeaverPicking.forbiddenBase + cell, .mark(.forbidden(cell)), .staticElement, shared)
        }
        return list
    }

    // MARK: - Readings

    /// The label of a selection: "Source k", "Target k", "Forbidden cell k". Range: any index. Cost: O(1).
    /// Deterministic.
    public static func label(_ selection: WeaveSelection) -> String {
        switch selection {
        case .source(let source): return "Source \(source)"
        case .mark(.target(let target)): return "Target \(target)"
        case .mark(.forbidden(let cell)): return "Forbidden cell \(cell)"
        }
    }

    /// The reading of a selection at `state`; numbers count from 0 as in the Core's texts; "" for an unknown part:
    ///   - source: "at (x, y, z)", "phase p of 12", "movable" or "anchored", "turns" or "locked";
    ///   - target: "at (x, y, z)", "bright node" or "dark", then per source "source k arrives at a of 12";
    ///   - forbidden cell: the same with "burning" or "quiet".
    /// Parts are joined by ", ".
    ///
    /// Range: any part and state. Cost: O(sources). Deterministic.
    public static func value(_ selection: WeaveSelection, level: WavefrontWeaverLevel, state: WeaveState) -> String {
        switch selection {
        case .source(let source):
            guard level.sourceCells.indices.contains(source), state.positions.indices.contains(source),
                  state.phases.indices.contains(source) else { return "" }
            let parts: [String] = [place(state.positions[source]),
                                   "phase \(state.phases[source]) of \(WavefrontWeaverLevel.steps)",
                                   level.anchored.contains(source) ? "anchored" : "movable",
                                   level.locked.contains(source) ? "locked" : "turns"]
            return parts.joined(separator: separator)
        case .mark(let mark):
            guard let cell = WavefrontWeaverPicking.cell(of: mark, level: level) else { return "" }
            let readout: WeaveCellReadout = WavefrontWeaverField.cell(level, state, at: cell)
            var parts: [String] = [place(cell)]
            switch mark {
            case .target: parts.append(readout.isNode ? "bright node" : "dark")
            case .forbidden: parts.append(readout.isNode ? "burning" : "quiet")
            }
            for (source, arrival) in readout.arrivals.enumerated() {
                parts.append("source \(source) arrives at \(arrival) of \(WavefrontWeaverLevel.steps)")
            }
            return parts.joined(separator: separator)
        }
    }

    /// Label and value as one sentence, for example "Source 0 at (3, 2, 0), phase 11 of 12, movable, locked": what a
    /// tap, a selecting key and `activate` announce.
    ///
    /// Range: nil for an unknown part. Cost: O(sources). Deterministic.
    static func reading(_ selection: WeaveSelection, level: WavefrontWeaverLevel, state: WeaveState) -> String? {
        let text: String = value(selection, level: level, state: state)
        return text.isEmpty ? nil : label(selection) + " " + text
    }

    /// "n of m targets bright" and, if any, ", f forbidden cells burning" ("1 forbidden cell burning").
    ///
    /// Range: any state. Cost: one judgement. Deterministic.
    public static func boardText(level: WavefrontWeaverLevel, state: WeaveState) -> String {
        var dark: Int = 0
        var burning: Int = 0
        if case .unwoven(let missing, let lit) = WavefrontWeaverField.physicalJudge(level, state) {
            dark = missing.count
            burning = lit.count
        }
        let total: Int = level.targetCells.count
        let head: String = "\(total - dark) of \(total) targets bright"
        if burning == 0 { return head }
        return head + separator + "\(burning) forbidden " + (burning == 1 ? "cell" : "cells") + " burning"
    }

    // MARK: - Refusal, check and ended texts

    /// "Source k is anchored and its dial is locked". Range: any index. Cost: O(1). Deterministic.
    public static func fixedText(_ source: Int) -> String {
        anchoredText(source) + " and its dial is locked"
    }

    /// The text of a refusal, or nil for `staleTick` (a caller's timing fault). `play` is the unchanged play:
    ///   - levelEnded: ``endedText(_:)``;
    ///   - unknownSource, badDirection: the shared "That move is not possible";
    ///   - anchoredSource: "Source k is anchored"; lockedPhase: "The dial of source k is locked";
    ///   - blockedCell: "The lattice ends there" when the neighbour lies outside, else "That cell is taken";
    ///   - budgetExhausted, nothingToUndo, nothingToRedo: the shared texts.
    /// A reason that names a source reads as "not possible" when `action` names none of the play's level.
    ///
    /// Range: every reason. Cost: O(1). Deterministic.
    public static func refusalText(_ reason: ActionRejected.Reason, action: WavefrontWeaverAction?,
                                   play: WavefrontWeaverPlay) -> String? {
        switch reason {
        case .levelEnded:
            return endedText(play.outcome)
        case .staleTick:
            return nil
        case .unknownSource, .badDirection:
            return SceneAnnouncements.notPossible
        case .anchoredSource:
            return source(of: action, level: play.level).map(anchoredText) ?? SceneAnnouncements.notPossible
        case .lockedPhase:
            return source(of: action, level: play.level).map(lockedText) ?? SceneAnnouncements.notPossible
        case .blockedCell:
            guard case .move(_, let raw, _)? = action, let axis = LatticeAxis(rawValue: raw),
                  let source = source(of: action, level: play.level),
                  play.state.positions.indices.contains(source) else { return SceneAnnouncements.notPossible }
            let next: GridPoint? = play.state.positions[source].stepped(along: axis)
            let inside: Bool = next?.isInside(size: play.level.latticeSize) ?? false
            return inside ? "That cell is taken" : "The lattice ends there"
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The text after a check, or nil for an open play: solved and impossible as ``endedText(_:)``; a failed check
    /// names the first dark target or, if none is dark, the first burning cell: "Not solved yet — target i at
    /// (x, y, z) is dark", "Not solved yet — forbidden cell i at (x, y, z) is burning".
    ///
    /// Range: `state` is the state the check judged; nil when the outcome names nothing that `state` shows. Cost:
    /// O(sources). Deterministic.
    public static func commitText(_ outcome: WavefrontWeaverPlay.Outcome, level: WavefrontWeaverLevel,
                                  state: WeaveState) -> String? {
        switch outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.woven):
            return endedText(.solved)
        case .impossible, .failedCommit(.impossible):
            return endedText(.impossible)
        case .failedCommit(.unwoven(let missing, let burning)):
            if let target = missing.first {
                return failure("target \(target)", mark: .target(target), burns: false, level: level, state: state)
            }
            guard let cell = burning.first else { return nil }
            return failure("forbidden cell \(cell)", mark: .forbidden(cell), burns: true, level: level, state: state)
        }
    }

    /// The text of a play that has ended: "No arrangement draws this contour" for an impossible play, otherwise
    /// `SceneAnnouncements.finished`, because the rules refuse undo and restart then.
    ///
    /// Range: every outcome; one that has not ended reads as solved. Cost: O(1). Deterministic.
    public static func endedText(_ outcome: WavefrontWeaverPlay.Outcome) -> String {
        switch outcome {
        case .impossible: return impossibleText
        case .open, .failedCommit, .solved: return SceneAnnouncements.finished
        }
    }

    // MARK: - Helpers

    /// "at (x, y, z)". Range: any cell. Cost: O(1). Deterministic.
    static func place(_ cell: GridPoint) -> String {
        "at (\(cell.x), \(cell.y), \(cell.z))"
    }

    /// "Source k is anchored". Range: any index. Cost: O(1). Deterministic.
    static func anchoredText(_ source: Int) -> String {
        "Source \(source) is anchored"
    }

    /// "The dial of source k is locked". Range: any index. Cost: O(1). Deterministic.
    static func lockedText(_ source: Int) -> String {
        "The dial of source \(source) is locked"
    }

    /// The source a move or turn names, nil for another action or an id of no source of `level`. Cost: O(length of
    /// the id). Deterministic.
    static func source(of action: WavefrontWeaverAction?, level: WavefrontWeaverLevel) -> Int? {
        switch action {
        case .move(let id, _, _)?, .turn(let id, _, _)?: return WavefrontWeaverField.source(level, id: id)
        case .undo?, .redo?, .restart?, .commit?, nil: return nil
        }
    }

    /// The failed-check text of `mark` called `name`, nil when the level has no such mark or `state` does not show it
    /// burning (`burns`) or dark. Cost: O(sources). Deterministic.
    private static func failure(_ name: String, mark: WeaveMark, burns: Bool, level: WavefrontWeaverLevel,
                                state: WeaveState) -> String? {
        guard let cell = WavefrontWeaverPicking.cell(of: mark, level: level),
              WavefrontWeaverField.cell(level, state, at: cell).isNode == burns else { return nil }
        return unsolvedHead + name + " " + place(cell) + (burns ? " is burning" : " is dark")
    }
}

extension WavefrontWeaverInteraction {
    // MARK: - Commands

    /// Applies one key command: at most one action. A carry or a press on an object ends first (`session.forget()`). A
    /// selecting command reads what it selects.
    ///
    /// A move or turn answers in this order: nothing or a mark selected, "Select a source first"; a layer key with one
    /// layer, "This lattice has one layer"; an ended play, the ended text; an anchored source or a locked dial,
    /// `lockSource` and the reason's text; else its action, which the rules judge. With a play of another level, or a
    /// turn other than ±1, nothing is sent. Undo, redo, restart and check send their action. Reset view returns the
    /// orbit to the authored view. Escape clears silently.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: at most one reading. Deterministic.
    public mutating func command(_ command: WeaveKeyCommand, play: WavefrontWeaverPlay,
                                 tick: Int) -> WeaveInteractionOutput {
        session.forget()
        lastPlay = play
        lastTick = tick
        switch command {
        case .nextSource, .previousSource:
            var current: Int?
            if case .source(let source)? = selection { current = source }
            guard let next = SceneSelectionCycle.next(count: level.sourceCells.count, current: current,
                                                      forward: command == .nextSource) else { return output() }
            return read(.source(next), play: play)
        case .nextMark, .previousMark:
            let targets: Int = level.targetCells.count
            var current: Int?
            switch selection {
            case .mark(.target(let target))?: current = target
            case .mark(.forbidden(let cell))?: current = targets + cell
            case .source?, nil: break
            }
            guard let next = SceneSelectionCycle.next(count: targets + level.forbiddenCells.count, current: current,
                                                      forward: command == .nextMark) else { return output() }
            return read(.mark(next < targets ? .target(next) : .forbidden(next - targets)), play: play)
        case .move(let axis):
            return step(.move(axis), play: play, tick: tick)
        case .turn(let direction):
            return step(.turn(direction), play: play, tick: tick)
        case .clearSelection:
            selection = nil
            return output()
        case .undo:
            return output(actions: [.undo(tick: tick)])
        case .redo:
            return output(actions: [.redo(tick: tick)])
        case .restart:
            return output(actions: [.restart(tick: tick)])
        case .check:
            return output(actions: [.commit(tick: tick)])
        case .resetView:
            let moved: Bool = session.gesture.resetView()
            return output(cameraChanged: moved)
        }
    }

    /// Performs an accessibility action on element `id`. `activate` selects and reads; an adjustment or a named move
    /// selects the source of `id`, then goes through `command(_:play:tick:)`. A carry ends first.
    ///
    /// Increment and decrement turn by +1 and −1. The history names and the container's reset view need no element.
    /// Any other name, an adjustment or move of a mark, or an unknown element changes nothing else.
    ///
    /// Range: any action and id. Cost: as ``command(_:play:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: WavefrontWeaverPlay,
                                       tick: Int) -> WeaveInteractionOutput {
        session.forget()
        lastPlay = play
        lastTick = tick
        if let shared = WavefrontWeaverInputMap.history.command(for: action) {
            return command(shared, play: play, tick: tick)
        }
        guard let part = elementPart(id) else { return output() }
        let next: WeaveKeyCommand
        switch action {
        case .activate:
            return read(part, play: play)
        case .increment:
            next = .turn(direction: 1)
        case .decrement:
            next = .turn(direction: -1)
        case .named(let name):
            let axis: LatticeAxis? = LatticeAxis.allCases.first { (axis: LatticeAxis) -> Bool in
                WavefrontWeaverInputMap.moveName(axis) == name
            }
            guard let axis else { return output() }
            next = .move(axis)
        case .resetView:
            return output()
        }
        guard case .source = part else { return output() }
        selection = part
        return command(next, play: play, tick: tick)
    }

    // MARK: - Helpers of the commands

    /// Selects `part` and announces its reading at the play's state. Range: a part of the level. Cost: one reading.
    /// Deterministic.
    mutating func read(_ part: WeaveSelection, play: WavefrontWeaverPlay) -> WeaveInteractionOutput {
        selection = part
        return output(feedback: announced(part, state: shownState(play)))
    }

    /// The answer to a move or turn command for the selected source, in the order of ``command(_:play:tick:)``.
    /// Range: any step. Cost: O(level). Deterministic.
    func step(_ step: WeaveStep, play: WavefrontWeaverPlay, tick: Int) -> WeaveInteractionOutput {
        guard case .source(let source)? = selection else {
            return output(feedback: [.announce(WavefrontWeaverInputMap.selectSourceFirst)])
        }
        let refusal: String?
        switch step {
        case .move(let axis):
            if axis.unit.z != 0, level.latticeSize.z <= 1 {
                return output(feedback: [.announce(WavefrontWeaverInputMap.oneLayer)])
            }
            refusal = level.anchored.contains(source) ? WavefrontWeaverInputMap.anchoredText(source) : nil
        case .turn(let direction):
            guard direction == 1 || direction == -1 else { return output() }
            refusal = level.locked.contains(source) ? WavefrontWeaverInputMap.lockedText(source) : nil
        }
        guard consistent(play) else { return output() }
        if play.outcome.hasEnded {
            return output(feedback: [.announce(WavefrontWeaverInputMap.endedText(play.outcome))])
        }
        if let refusal { return output(feedback: [.cue(.lockSource), .announce(refusal)]) }
        guard let action = Self.action(source: source, step: step, level: level, tick: tick) else { return output() }
        return output(actions: [action])
    }

    /// The object of accessibility element `id`: source k for 100 + k, target i for 400 + i, forbidden cell i for
    /// 500 + i. Range: any id; nil for one the level has no object for. Cost: O(1). Deterministic.
    func elementPart(_ id: Int) -> WeaveSelection? {
        let bases: (source: Int, target: Int, forbidden: Int) = (WavefrontWeaverPicking.bodyBase,
                                                                 WavefrontWeaverPicking.targetBase,
                                                                 WavefrontWeaverPicking.forbiddenBase)
        if id >= bases.source, id < bases.source + level.sourceCells.count { return .source(id - bases.source) }
        if id >= bases.target, id < bases.target + level.targetCells.count {
            return .mark(.target(id - bases.target))
        }
        if id >= bases.forbidden, id < bases.forbidden + level.forbiddenCells.count {
            return .mark(.forbidden(id - bases.forbidden))
        }
        return nil
    }
}
